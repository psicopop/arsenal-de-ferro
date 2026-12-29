class_name Treino extends RefCounted
## Treino: a mesma luta, com um alvo parado, municao que volta e passos para aprender.
## So existe fora do online, por isso pode arrumar o estado entre um passo e outro.
const S := preload("res://sim/simulacao.gd")
const MONTAGEM := ["rifle", "espada", "misseis", "minas", "padrao"]
const CHAO := 44
const INICIO := 20        # coluna onde o jogador comeca
const POSTO := 38         # e onde fica o alvo
const ARENA := {"blocos": [[2, CHAO, 46, 4, 1], [25, 36, 8, 2, 1]]}
const FASE := 1           # so para o cenario de fundo
const FESTA := 70         # ticks do MUITO BEM antes do passo seguinte
# id, titulo, explicacao, dica. {n} vira a tecla da acao n de Controles.ACOES
const PASSOS := [
	["andar", "ANDE", "{0} E {1} ANDAM PARA OS LADOS", ""],
	["atirar", "ATIRE NO ALVO", "{5} USA A ARMA DO BRAÇO DIREITO", "VIRE PARA ELE, OU APONTE COM O MOUSE E CLIQUE"],
	["subir", "SUBA NA PLATAFORMA", "SEGURE {4} PARA PULAR E LIGAR O JATO", "O JATO GASTA A BARRA AZUL. NO CHÃO ELA VOLTA"],
	["descer", "DESÇA ATRAVESSANDO", "EM CIMA DA PLATAFORMA, SEGURE {3} E APERTE {4}", ""],
	["espada", "ACERTE COM A ESPADA", "CHEGUE BEM PERTO DO ALVO E APERTE {6}", "O GOLPE NÃO AVANÇA E AFASTA OS DOIS"],
	["costas", "USE A ARMA DAS COSTAS", "{7} SOLTA MÍSSEIS QUE PERSEGUEM O ALVO", ""],
	["mina", "SOLTE UMA MINA", "{8} DEIXA UMA MINA NO CHÃO", "ELA EXPLODE QUANDO O RIVAL PASSA PERTO"],
	["especial", "USE A HABILIDADE", "{11} FAZ A ARRANCADA, QUE ESCAPA DOS TIROS", "CADA ROBÔ TEM A SUA"],
	["destruir", "DESTRUA O ROBÔ", "ELE ESTÁ FRACO. USE A ARMA QUE QUISER", ""],
	["piloto", "ACERTE O PILOTO", "SÓ ASSIM SE GANHA O ROUND. UM TIRO BASTA", "ELE É BAIXINHO: ESPADA DE PERTO OU MÍSSEIS DE LONGE"],
	["sair", "SAIA DO SEU ROBÔ", "{10} FAZ O PILOTO PULAR PARA FORA", "A PÉ VOCÊ É LENTO, E UM TIRO MATA"],
	["entrar", "ROUBE O OUTRO ROBÔ", "VÁ ATÉ O ROBÔ CINZA E APERTE {10}", "SERVE PARA QUANDO O SEU FOR DESTRUÍDO"]]

var sim: Simulacao
var livre := false        # sem passos: so testar armas
var atual := 0
var festa := 0            # contando o MUITO BEM
var terminou := false     # completou o ultimo passo; quem le, apaga
var _montagem: Array
var _x0 := 0
var _sumiu := [0, 0]      # ha quantos ticks cada um esta fora de combate

func _init(montagem: Array, so_livre := false) -> void:
	livre = so_livre
	_montagem = montagem.duplicate()
	sim = S.new(_montagem, MONTAGEM, 7, FASE, false)
	sim.e.tiles = S._arena(ARENA)
	sim.e.mechas.resize(2)
	_repor(0)
	_repor(1)
	if livre: _por_vazio()
	else: _comecar_passo()

func id() -> String:
	return "" if livre else PASSOS[atual][0]

func passo(c: int) -> void:
	sim.passo(c, 0)
	_arrumar()
	if livre: return
	if festa > 0:
		festa -= 1
		if festa == 0: _seguinte()
	elif _feito(): festa = FESTA

## Pula o passo, para quem ja sabe
func pular() -> void:
	if not livre: _seguinte()

func _seguinte() -> void:
	festa = 0
	if atual == PASSOS.size() - 1:
		livre = true
		terminou = true
		if sim.e.mechas.size() < 3: _por_vazio()
		return
	atual += 1
	_comecar_passo()

func _comecar_passo() -> void:
	_x0 = sim.corpo(0).x
	var alvo: Dictionary = sim.e.mechas[1]
	match id():
		"destruir":
			# colado no alvo nao da para ver o que acontece: recomeca de longe
			if alvo.morto or absi(alvo.x - _x0) < 6 * S.T: _repor(1)
			sim.e.mechas[1].vida = 130
		"piloto":
			# quem pulou o passo anterior encontra o piloto ja no chao
			if not alvo.morto: alvo.vida = 0
		"sair":
			if sim.a_pe(0): _repor(0)
			if sim.e.mechas.size() < 3: _por_vazio()
		"entrar":
			if not sim.a_pe(0): sim._ejetar(0, -900)

func _feito() -> bool:
	var m := sim.corpo(0)
	if id() == "sair": return sim.a_pe(0)
	if id() == "entrar": return sim.e.pilotos[0].dentro == 2
	if id() == "destruir": return sim.e.mechas[1].morto
	if id() == "piloto": return sim.e.pilotos[1].vida <= 0
	if sim.a_pe(0): return false
	match id():
		"andar": return absi(m.x - _x0) > 4 * S.T
		"atirar": return m.rec[0] > 0 and _houve("acerto")
		"subir": return m.chao and m.y <= 36 * S.T
		"descer": return m.passa > 0
		"espada": return _houve("golpe")
		"costas": return m.rec[2] > 0
		"mina": return m.rec[3] > 0
		"especial": return m.esp > 0
	return false

func _houve(nome: String) -> bool:
	for ev in sim.eventos:
		if ev[0] == nome: return true
	return false

## Sem relogio, sem caixa, municao e vida que voltam, e quem cai reaparece
func _arrumar() -> void:
	var e := sim.e
	e.tick = mini(e.tick, 600)
	e.caixa = 600
	for m in e.mechas:
		for a in m.armas:
			if a.id != "" and a.mun == 0: a.mun = int(Armas.TABELA[a.id].municao)
	var eu := sim.corpo(0)
	if not sim.a_pe(0):
		eu.vida = mini(eu.vida_max, eu.vida + 4)
		_consertar(eu)
	var alvo: Dictionary = e.mechas[1]
	if not livre and not id() in ["destruir", "piloto"] and not alvo.morto:
		alvo.vida = maxi(alvo.vida, alvo.vida_max / 2)
		_consertar(alvo)
	# quem perdeu o piloto volta inteiro
	for j in 2:
		_sumiu[j] = _sumiu[j] + 1 if e.pilotos[j].vida <= 0 else 0
		if _sumiu[j] == 60 and (j == 0 or livre or id() != "piloto"): _repor(j)
	# o robo vazio destruido tambem volta
	if e.mechas.size() > 2 and e.mechas[2].morto and e.pilotos[0].vida > 0 and e.pilotos[0].dentro != 2: _por_vazio()

func _consertar(m: Dictionary) -> void:
	var cheio: int = Chassis.TABELA[m.ch].braco
	for b in 2:
		if m.braco[b] > 0: m.braco[b] = cheio

## Poe o jogador (0) ou o alvo (1) de volta, inteiro, sempre com espaco entre os dois
func _repor(j: int) -> void:
	_sumiu[j] = 0
	var col := INICIO if j == 0 else POSTO
	if j == 1:
		# sempre a vista: 10 blocos a frente do jogador, ou atras se nao couber
		var eu := sim.corpo(0)
		var perto: int = eu.x / S.T
		if absi(perto - POSTO) < 8 or absi(perto - POSTO) > 18:
			col = perto + 10 * eu.face
			if col < 5 or col > S.LARG - 6: col = perto - 10 * eu.face
	var m := sim._mecha(_montagem if j == 0 else MONTAGEM, col * S.T, CHAO * S.T, 1, j)
	if j == 1:
		m.face = 1 if sim.corpo(0).x > m.x else -1
		m.mira = 0 if m.face > 0 else 64
	sim.e.mechas[j] = m
	sim.e.pilotos[j] = sim._piloto(j)

func _por_vazio() -> void:
	# perto do jogador, do lado oposto ao do alvo
	var x: int = sim.corpo(0).x
	var lado := -1 if sim.e.mechas[1].x > x else 1
	var col := clampi(x / S.T + lado * 9, 5, S.LARG - 6)
	var m := sim._mecha(["escopeta", "chamas", "", "", "aranha"], col * S.T, CHAO * S.T, -lado, -1)
	if sim.e.mechas.size() < 3: sim.e.mechas.append(m)
	else: sim.e.mechas[2] = m
