class_name Robo extends RefCounted
## Adversario. So le o estado e devolve os mesmos botoes de um jogador.
## atraso = ticks ate perceber o que o rival fez; gatilho = chance de atirar a cada tick
const NIVEIS := [
	{"nome": "RECRUTA", "preve": 0, "desc": "LENTO PARA REAGIR, ATIRA POUCO", "atraso": 30, "gatilho": .05, "folga": 1.5, "esquiva": .0, "escudo": .25, "especial": .008, "corte": .04, "esperto": false},
	{"nome": "VETERANO", "preve": 40, "desc": "EQUILIBRADO", "atraso": 14, "gatilho": .3, "folga": 1.0, "esquiva": .25, "escudo": .7, "especial": .03, "corte": .15, "esperto": true},
	{"nome": "ÁS", "preve": 60, "desc": "REAGE RÁPIDO E MONTA CONTRA VOCÊ", "atraso": 5, "gatilho": .95, "folga": .8, "esquiva": .65, "escudo": 1.0, "especial": .12, "corte": .5, "esperto": true},
]
const U := Simulacao.U
const T := Simulacao.T

var rng := RandomNumberGenerator.new()
var nivel: Dictionary
var _hist := []
var _rota := PackedVector2Array()
var _rota_t := 0
var _atravessa := false    # o caminho desce por dentro da plataforma
var _reto := false         # o caminho segue na vertical, sem virar
var _mov := 0
var _mov_t := 0
var _preso_t := 0
var _preso_em := Vector2i.ZERO
var _soltar := 0
var _soltar_lado := 1
var _recarrega := false
var _escudo := 0
var _pular := 0
var _larguei := -1        # robo avariado que nao vale a pena retomar

func _init(semente := 7, dificuldade := 1) -> void:
	rng.seed = semente
	nivel = NIVEIS[dificuldade]

# ---------- garagem

func montar() -> Array:
	# escolhe o chassi primeiro, para os leves aparecerem tanto quanto os outros
	var tipos: Array = Chassis.TABELA.keys()
	var ch: String = tipos[rng.randi_range(0, tipos.size() - 1)]
	while true:
		var m := []
		for s in 4:
			var o := Armas.opcoes(s)
			m.append(o[rng.randi_range(0 if s == 3 or (s > 0 and ch == "aereo") else 1, o.size() - 1)])
		m.append(ch)
		if Armas.valida(m): return m
	return []

## Entre rounds. O nivel mais alto procura a troca que melhor responde ao rival.
func trocar(atual: Array, rival := []) -> Array:
	var melhor := atual
	var nota := -999.0
	for k in 40:
		var n := atual.duplicate()
		var s := rng.randi_range(0, 4)
		var o := Armas.opcoes(s)
		n[s] = o[rng.randi_range(0, o.size() - 1)]
		if n == atual or not Armas.valida(n) or (n[0] == "" and n[2] == ""): continue
		if nivel != NIVEIS[2] or rival.is_empty(): return n
		var v := _vantagem(n, rival) + rng.randf() * .5
		if v > nota:
			nota = v
			melhor = n
	return melhor

static func _vantagem(meu: Array, rival: Array) -> float:
	const VENCE := {"CURTA": "ARTILHARIA", "ARTILHARIA": "CONTROLE", "CONTROLE": "CURTA"}
	var v := Armas.soma(meu, "custo") / 40.0
	for a in meu:
		for b in rival:
			if not Armas.TABELA.has(a) or not Armas.TABELA.has(b): continue
			if VENCE.get(Armas.TABELA[a].estilo, "") == Armas.TABELA[b].estilo: v += 1
			if VENCE.get(Armas.TABELA[b].estilo, "") == Armas.TABELA[a].estilo: v -= 1
	return v

# ---------- luta

func pensar(sim: Simulacao, eu: int) -> int:
	if sim.e.pausa > 0: return 0
	var r := sim.corpo(1 - eu)
	_hist.append([r.x, r.y - r.alt / 2, r.alt, r.vx])
	if _hist.size() > nivel.atraso + 1: _hist.pop_front()
	_rota_t -= 1
	if sim.a_pe(eu): return _a_pe(sim, eu)
	var m := sim.corpo(eu)
	var v: Array = _hist[0]
	var dx: int = (v[0] - m.x) / U
	var dy: int = (v[1] - m.y + m.alt / 2) / U
	var dist := maxi(absi(dx), absi(dy))
	var ids := []
	for a in m.armas: ids.append(a.id if a.mun != 0 else "")
	var desarmado: bool = ids[0] == "" and ids[2] == ""
	var alvo := _objetivo(sim, eu, m, ids)
	# sem a arma do braco, atira com a do chassi, mas continua atras de municao
	var reserva := Armas.reserva_de(m)
	if reserva != "": ids[0] = reserva
	var barreira := _barreira(sim, m.x, m.y - m.alt / 2, v[0], v[1])
	var d := Simulacao.direcao_para(dx, dy, 16)
	var w := Simulacao.vetor(d)
	var erro := absi(dx * w.y - dy * w.x) / 256
	# o tiro reto da reserva sai do casco, e nao do meio do robo
	if reserva != "" and w.y == 0: erro = absi(v[1] - m.y + Simulacao.CASCO) / U
	var folga: float = maxf(9, v[2] / U * .42) * nivel.folga
	var alinhado := barreira != 1 and erro < folga and dist < (300 if reserva != "" else 420)

	# ---- para onde ir
	_atravessa = false
	_reto = false
	var dir := Vector2i.ZERO
	var curto: bool = ids[0] in ["", "escopeta"] and ids[2] == ""
	if ids[1] == "chamas" and ids[0] != "canhao" and ids[0] != "laser" and ids[2] != "morteiro": curto = true
	var ideal := 30 if ids[0] == "" and ids[2] == "" else (75 if curto else (210 if ids[0] in ["canhao", "laser"] or ids[2] == "morteiro" else 140))
	if alvo.is_empty() and barreira == 0 and alinhado and dist < ideal + 70:
		dir = _duelar(dx, dist, ideal)
	else:
		if alvo.is_empty(): alvo = [v[0], v[1] + v[2] / 2]
		dir = _seguir(sim, m, Rotas.tipo_de(m.ch), alvo)
	if nivel.esperto and (desarmado or m.vida < m.vida_max / 6) and not (m.ant & Simulacao.SAIR):
		var k := _vazio(sim, m, 2)
		if k >= 0 and sim.e.mechas[k].vida > m.vida and _armado(sim.e.mechas[k]):
			_larguei = sim.e.pilotos[eu].dentro
			return Simulacao.SAIR
	_destravar(m, dir)
	if _soltar > 0:
		_soltar -= 1
		dir = Vector2i(_soltar_lado, -1 if _soltar > 12 else 0)

	var foge := _fugir(sim, m)
	if foge >= 0: return foge
	if dir.x != 0 and _soltar <= 0 and _espera(sim, m, dir.x): dir.x = 0
	if _atravessa and dir.y > 0 and _soltar <= 0 and m.prep == 0 and sim.pode_descer(m): return _atravessar(m)
	# a Aranha so agarra a parede se empurrar contra ela
	if m.ch == "aranha" and _reto and dir.y < 0 and _soltar <= 0 and m.agarra == 0:
		for l in [-1, 1]:
			if sim.solido(m.x + l * (m.ml + 14 * U), m.y - m.alt / 2) or sim.solido(m.x + l * (m.ml + 14 * U), m.y - m.alt - 20 * U): dir.x = l

	# ---- mover
	var c := 0
	if dir.x: c |= Simulacao.DIR if dir.x > 0 else Simulacao.ESQ
	c |= _subir(m, dir)
	# esquiva de tiro que se aproxima
	if _pular > 0: _pular -= 1
	elif nivel.esquiva > 0 and _perigo(sim, eu, m) and rng.randf() < nivel.esquiva * .12: _pular = 16
	if _pular > 0 and m.ch != "aereo" and m.energia > 250 and not (m.chao and m.ant & Simulacao.PULO): c |= Simulacao.PULO

	# ---- habilidade
	if m.ant & Simulacao.ESPECIAL == 0 or m.ch == "tanque":
		var h := _habilidade(sim, eu, m, r, dx, dy, dist, alinhado and barreira == 0, ids)
		if h and m.ch == "tanque":
			# fincado: so mira e atira
			return _mirar(w) | h | (Simulacao.TIRO[0] if ids[0] != "" else 0) | (Simulacao.TIRO[2] if ids[2] == "misseis" else 0)
		if h: return (_virar(c, dx) if m.ch == "aereo" else (_mirar(w) if m.ch == "aranha" else c)) | h

	# ---- abrir caminho em caixotes
	if m.ch == "esfera":
		# rola para viajar; levanta para lutar
		if dist > 200 and dir.x and dir.y >= 0 and not alinhado: return (c & ~Simulacao.PULO) | Simulacao.TRAVA
	var abre := _caixote(sim, m, dir)
	# agarrada, a Aranha olha para fora da parede: so abre o que estiver acima
	if abre and (abre == 2 or absi(m.agarra) != 1) and (barreira != 0 or not alinhado):
		c &= ~(Simulacao.CIMA | Simulacao.BAIXO)
		if abre == 2: c = (c & ~(Simulacao.ESQ | Simulacao.DIR)) | Simulacao.CIMA
		if ids[0] != "": return c | Simulacao.TIRO[0]
		if ids[1] in ["espada", ""] and sim.e.tick % 24 < 3: return c | Simulacao.TIRO[1]
		if sim.e.tick % 24 < 3: return c | Simulacao.TIRO[0]

	# ---- atacar
	var perto_v := absi(dy) < 38
	var atirar := false
	if alinhado and ids[0] != "" and (ids[0] != "escopeta" or dist < 125) and (ids[0] != "laser" or (m.energia > 380 and erro < folga * .6)) and rng.randf() < nivel.gatilho:
		c |= Simulacao.TIRO[0]
		atirar = true
	if alinhado and barreira == 0 and ids[1] == "chamas" and dist < 88 and rng.randf() < nivel.gatilho * 2:
		c |= Simulacao.TIRO[1]
		atirar = true
	if alinhado and barreira == 0 and ids[1] == "gancho" and dist > 70 and dist < 185 and m.energia > 350 and rng.randf() < nivel.especial * 2:
		c |= Simulacao.TIRO[1]
		atirar = true
	if m.prep > 0 and m.prep_slot == 0: atirar = barreira != 1
	if barreira == 0 and perto_v and ids[1] == "espada" and absi(dx) < 62 and not m.pane and rng.randf() < nivel.corte:
		return _virar(c, dx) | Simulacao.TIRO[1]
	if barreira == 0 and perto_v and absi(dx) < 46 and m.energia > 300 and (ids[0] == "" or (ids[1] == "" and (reserva == "" or m.armas[1].id == ""))) and rng.randf() < nivel.corte * .3:
		if m.ant & (Simulacao.TIRO[0] | Simulacao.TIRO[1]) == 0: return _virar(c, dx) | Simulacao.TIRO[0 if m.armas[0].id == "" and reserva == "" else 1]
	if ids[1] == "escudo" and m.energia > 220:
		if _escudo > 0:
			_escudo -= 1
			c |= Simulacao.TIRO[1]
		elif _perigo(sim, eu, m) and rng.randf() < nivel.escudo * .3: _escudo = 20
	if ids[2] == "misseis" and barreira == 0 and dist < 380 and rng.randf() < nivel.especial: c |= Simulacao.TIRO[2]
	if ids[2] == "morteiro" and absi(dx) > 100 and absi(dx) < 330 and absi(dy) < 110 and rng.randf() < nivel.especial:
		c = _virar(c, dx) | Simulacao.TIRO[2]
	if ids[3] == "minas" and m.chao and dist < 170 and rng.randf() < nivel.especial * .3: c |= Simulacao.TIRO[3]
	if atirar and m.agarra == 0:
		# mirar usa o direcional; se ele discorda do movimento, trava os pes
		c &= ~15
		if w.x > 60: c |= Simulacao.DIR
		elif w.x < -60: c |= Simulacao.ESQ
		if w.y > 60: c |= Simulacao.BAIXO
		elif w.y < -60: c |= Simulacao.CIMA
		if dir.x != signi(w.x) and m.ch != "esfera" or curto and dist < 40: c |= Simulacao.TRAVA
	return c

func _mirar(w: Vector2i) -> int:
	return (Simulacao.DIR if w.x > 60 else (Simulacao.ESQ if w.x < -60 else 0)) | (Simulacao.BAIXO if w.y > 60 else (Simulacao.CIMA if w.y < -60 else 0))

## Devolve o botao ESPECIAL na hora em que a habilidade deste chassi ajuda
func _habilidade(sim: Simulacao, eu: int, m: Dictionary, r: Dictionary, dx: int, dy: int, dist: int, vendo: bool, ids: Array) -> int:
	if m.pane or m.esp > 0 or m.energia < int(Chassis.TABELA[m.ch].esp.energia) + 100: return 0
	var sorte: float = nivel.especial
	var usa := false
	match m.ch:
		"padrao": usa = nivel.esquiva > 0 and _perigo(sim, eu, m) and rng.randf() < nivel.esquiva * .1
		"tanque":
			# finca quando esta mirando de longe; solta se perder a mira
			usa = vendo and m.chao and dist > 80 and (ids[0] in ["rifle", "canhao", "laser", "casco_tanque"] or ids[2] == "misseis") and (m.esp_t > 0 or (m.energia > 600 and rng.randf() < sorte * 2))
		"aranha": usa = vendo and dist < 220 and r.get("lento", 1) == 0 and rng.randf() < sorte * 2
		"esfera": usa = dist < 75 and rng.randf() < sorte * 2 or nivel.esquiva > 0 and _perigo(sim, eu, m) and rng.randf() < nivel.esquiva * .04
		"aereo": usa = vendo and not m.chao and dy > 15 and dy < 110 and absi(dx) > 30 and absi(dx) < 150 and absi(absi(dx) - dy * 13 / 10) < 45 and rng.randf() < sorte * 4
	return Simulacao.ESPECIAL if usa else 0

func _virar(c: int, dx: int) -> int:
	return (c & ~15) | (Simulacao.DIR if dx > 0 else Simulacao.ESQ)

func _duelar(dx: int, dist: int, ideal: int) -> Vector2i:
	_mov_t -= 1
	if _mov_t <= 0:
		_mov_t = rng.randi_range(14, 34)
		var lado := 1 if dx > 0 else -1
		if dist > ideal + 25: _mov = lado
		elif dist < ideal - 35: _mov = -lado
		else: _mov = rng.randi_range(-1, 1)
	return Vector2i(_mov, 0)

## Algo mais urgente que o rival: zona fechando, municao, braco livre, robo melhor
func _objetivo(sim: Simulacao, eu: int, m: Dictionary, ids: Array) -> Array:
	var meio := Simulacao.LARG * T / 2
	if sim.e.tick > Simulacao.TEMPO - 400 and absi(m.x - meio) > 90 * U: return [meio, m.y]
	if not nivel.esperto: return []
	var desarmado: bool = ids[0] == "" and ids[2] == ""
	if desarmado or m.vida < m.vida_max / 6:
		var k := _vazio(sim, m, 40)
		if k >= 0 and sim.e.mechas[k].vida > m.vida and _armado(sim.e.mechas[k]): return [sim.e.mechas[k].x, sim.e.mechas[k].y]
	var livre := false
	for b in 2: livre = livre or (m.braco[b] > 0 and m.armas[b].id == "")
	var seco := false
	for s in [0, 2]:
		if m.armas[s].id != "" and m.armas[s].mun * 4 < int(Armas.TABELA[m.armas[s].id].municao): seco = true
	for it in sim.e.itens:
		if it.id == "" or (it.id == "caixa" and not seco) or (it.id != "caixa" and not livre): continue
		if (absi(it.x - m.x) + absi(it.y - m.y)) / T < (60 if desarmado else 22): return [it.x, it.y]
	return []

## Robo sem municao nao serve: trocar por ele fazia entrar e sair sem parar
func _armado(m: Dictionary) -> bool:
	return m.armas[0].id != "" and m.armas[0].mun != 0

func _vazio(sim: Simulacao, b: Dictionary, limite: int) -> int:
	var melhor := -1
	var perto := limite * T
	for k in sim.e.mechas.size():
		var o: Dictionary = sim.e.mechas[k]
		if o.morto or o.piloto >= 0 or k == _larguei: continue
		var d: int = absi(o.x - b.x) + absi(o.y - b.y)
		if d < perto:
			perto = d
			melhor = k
	return melhor

func _seguir(sim: Simulacao, b: Dictionary, tipo: String, alvo: Array) -> Vector2i:
	var aqui := Vector2(float(b.x) / T - .5, float(b.y) / T - 1)
	if _rota_t <= 0 or _rota.is_empty():
		_rota_t = 14
		_rota = Rotas.caminho(Rotas.de(sim.e.fase, tipo), b.x, b.y, alvo[0], alvo[1])
	# ponto mais proximo do caminho e, dele, alguns blocos adiante
	var i := 0
	var perto := 1e9
	for k in mini(_rota.size(), 14):
		var q := _rota[k].distance_squared_to(aqui)
		if q < perto:
			perto = q
			i = k
	_reto = false
	_atravessa = false
	if _rota.is_empty(): return Vector2i(signi(alvo[0] - b.x), 0)
	var p := _rota[mini(i + 1, _rota.size() - 1)]
	_atravessa = p.x == _rota[i].x and p.y > _rota[i].y + 1
	var longe := _rota[mini(i + 3, _rota.size() - 1)]
	_reto = absf(longe.x - p.x) < 1 or longe.y < p.y - 1
	var dir := Vector2i.ZERO
	# numa subida reta, fica na coluna; so vira quando o caminho virar
	var ex := (p.x if _reto else longe.x) - aqui.x
	if absf(ex) > .3: dir.x = 1 if ex > 0 else -1
	if minf(p.y, longe.y) < aqui.y - .4: dir.y = -1
	elif longe.y > aqui.y + .9: dir.y = 1
	return dir

## Traduz "subir/descer" para o jeito de cada chassi
func _subir(m: Dictionary, dir: Vector2i) -> int:
	var c := 0
	match m.ch:
		"aereo":
			if not m.voo:
				if m.energia < 500: _recarrega = true
				if m.energia > 850: _recarrega = false
				if dir.y < 0 and not _recarrega and not (m.ant & Simulacao.PULO): c |= Simulacao.PULO
			elif dir.y < 0: c |= Simulacao.CIMA
			elif dir.y > 0 or m.energia < 180: c |= Simulacao.BAIXO
		"aranha":
			if dir.y < 0:
				c |= Simulacao.CIMA
				if m.chao and not (m.ant & Simulacao.PULO): c |= Simulacao.PULO
			elif absi(m.agarra) == 1 and dir.x == -m.agarra:
				# o caminho sai da parede: solta
				if not (m.ant & Simulacao.PULO): c |= Simulacao.PULO
			elif absi(m.agarra) == 1 and dir.x == m.agarra and dir.y == 0: c |= Simulacao.CIMA   # falta passar da beirada
			elif dir.y > 0:
				if absi(m.agarra) == 1: c |= Simulacao.BAIXO
				elif m.agarra == 2 and not (m.ant & Simulacao.PULO): c |= Simulacao.PULO
		_:
			# espera juntar energia antes de uma subida
			if m.chao: _recarrega = int(Chassis.TABELA[m.ch].jato) > 0 and m.energia < (950 if m.ch == "tanque" else 650)
			if dir.y < 0 and not _recarrega and not (m.chao and m.ant & Simulacao.PULO): c |= Simulacao.PULO
	return c

## BAIXO + PULO, soltando o botao antes se ele ja estava apertado
func _atravessar(b: Dictionary) -> int:
	return Simulacao.BAIXO | (0 if b.ant & Simulacao.PULO else Simulacao.PULO)

func _destravar(b: Dictionary, dir: Vector2i) -> void:
	_preso_t += 1
	if _preso_t < 70: return
	_preso_t = 0
	var p := Vector2i(b.x, b.y) / U
	if (p - _preso_em).length() < 14 and dir != Vector2i.ZERO and not _recarrega and _soltar <= 0:
		_soltar = 28
		_soltar_lado = [-1, 1][rng.randi_range(0, 1)]
		_rota_t = 0
	_preso_em = p

## Sai de cima do perigo da fase. -1 = nao ha do que fugir.
func _fugir(sim: Simulacao, m: Dictionary) -> int:
	if not sim.e.perigos: return -1
	var p := Perigos.perto(sim.e.fase, sim.e.tick, m, nivel.preve, 4 * U)
	if p.is_empty(): return -1
	var sobe := _subir(m, Vector2i(0, -1)) if m.ch in ["aereo", "aranha"] else (0 if m.chao and m.ant & Simulacao.PULO else Simulacao.PULO)
	match p[0]:
		"trem":
			# desce pela plataforma ou pula por cima; no ar, segue subindo
			if m.passa > 0: return 0
			if sim.pode_descer(m): return _atravessar(m)
			return sobe
		"choque": return sobe if p[1] == Perigos.ATIVO or p[7] > Perigos.TIPOS.choque.aviso - 15 else -1
	return Simulacao.DIR if m.x >= (p[2] + p[4]) / 2 else Simulacao.ESQ

## Jato de fogo aceso logo a frente: espera apagar
func _espera(sim: Simulacao, m: Dictionary, lado: int) -> bool:
	if not sim.e.perigos or nivel.preve == 0: return false
	for p in Perigos.lista(sim.e.fase, sim.e.tick):
		if p[0] != "fogo" or p[1] == Perigos.QUIETO or m.y <= p[3] or m.y - m.alt >= p[5]: continue
		var falta: int = p[2] - m.x - m.ml if lado > 0 else m.x - m.ml - p[4]
		if falta >= 0 and falta < 16 * U: return true
	return false

## 0 = caminho de tiro livre, 1 = parede, 2 = so caixote
func _barreira(sim: Simulacao, x0: int, y0: int, x1: int, y1: int) -> int:
	var n := maxi(absi(x1 - x0), absi(y1 - y0)) / (8 * U) + 1
	var r := 0
	for k in range(1, n):
		var b: int = sim.e.tiles[(y0 + (y1 - y0) * k / n) / T * Simulacao.LARG + (x0 + (x1 - x0) * k / n) / T]
		if b == 1: return 1
		if b == 2: r = 2
	return r

## 1 = caixote na frente, 2 = caixote acima
func _caixote(sim: Simulacao, m: Dictionary, dir: Vector2i) -> int:
	if dir.x:
		for h in [6, 20, 34]:
			for a in [4, 14, 24]:
				var x: int = m.x + dir.x * (m.ml + a * U)
				if x > 0 and x < Simulacao.LARG * T and sim.e.tiles[(m.y - h * U) / T * Simulacao.LARG + x / T] == 2: return 1
	if dir.y < 0:
		for a in [6, 20, 34]:
			if sim.e.tiles[maxi(0, (m.y - m.alt - a * U) / T) * Simulacao.LARG + m.x / T] == 2: return 2
	return 0

func _perigo(sim: Simulacao, eu: int, m: Dictionary) -> bool:
	for p in sim.e.tiros:
		if p.dono == eu or p.id == "minas": continue
		var dx: int = m.x - p.x
		if absi(dx) < 110 * U and absi(m.y - m.alt / 2 - p.y) < 60 * U and signi(dx) == signi(p.vx): return true
	return false

# ---------- a pe

## Sem robo: corre para o vazio mais proximo; se nao houver, foge atirando
func _a_pe(sim: Simulacao, eu: int) -> int:
	var p: Dictionary = sim.e.pilotos[eu]
	var ali := sim.vazio_perto(eu)
	if ali >= 0 and ali != _larguei: return 0 if p.ant & Simulacao.SAIR else Simulacao.SAIR
	var r := sim.corpo(1 - eu)
	var k := _vazio(sim, p, 999)
	var c := 0
	var dir: Vector2i
	_atravessa = false
	if k < 0: _larguei = -1
	if k >= 0 and ali >= 0:
		# dois robos juntos: passa para o lado do que interessa
		dir = Vector2i(signi(sim.e.mechas[k].x - sim.e.mechas[ali].x), 0)
		if dir.x == 0: _larguei = -1
	elif k >= 0: dir = _seguir(sim, p, "piloto", [sim.e.mechas[k].x, sim.e.mechas[k].y])
	else:
		dir = Vector2i(1 if p.x > r.x else -1, -1 if p.energia > 500 else 0)
		if rng.randf() < nivel.gatilho * .5: c |= Simulacao.TIRO[0]
	_destravar(p, dir)
	if _soltar > 0:
		_soltar -= 1
		dir = Vector2i(_soltar_lado, -1)
	if _atravessa and dir.y > 0 and _soltar <= 0 and sim.pode_descer(p): return _atravessar(p)
	# caixote ou piso quebravel no caminho: abre com a pistola
	var abre := _caixote(sim, p, dir)
	if abre == 2: return Simulacao.CIMA | Simulacao.TIRO[0]
	if abre == 1: c |= Simulacao.TIRO[0]
	if dir.x: c |= Simulacao.DIR if dir.x > 0 else Simulacao.ESQ
	if p.chao: _recarrega = p.energia < 700
	if dir.y < 0 and not _recarrega and not p.pane and not (p.chao and p.ant & Simulacao.PULO): c |= Simulacao.PULO
	return c
