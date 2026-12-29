extends SceneTree
## Duas copias do jogo ligadas por uma internet falsa, com atraso, perda e ordem trocada.
## godot --headless --path . -s res://testes/online.gd -- PARTE   (0 = sincronizacao, 1 = telas; sem nada, tudo)
class Falsa extends Rede:
	var par: Falsa
	var agora := 0
	var atraso := 6       # quadros de ida
	var treme := 3        # variacao
	var perda := 0.1
	var fio := []         # [quando chega, texto]
	var g := RandomNumberGenerator.new()
	func _init() -> void: pass
	func convite() -> String: return ""
	func criar(_c: String) -> void: lado = 0; estado = "esperando"
	func entrar(_c: String) -> void:
		lado = 1
		estado = "ligado"
		par.estado = "ligado"
	func procurar(_v: String) -> void: criar("")
	func copiar(_c: String) -> void: copiado = true
	func enviar(m: Dictionary) -> void:
		# confiavel: nunca some nem troca de ordem
		var quando := agora + atraso + treme
		par.fio.append([quando, JSON.stringify(m)])
	func rapido(txt: String) -> void:
		if g.randf() >= perda: par.fio.append([agora + atraso + g.randi_range(-treme, treme), txt])
	func fechar() -> void:
		estado = "parado"
		recebidas = []
		fio = []
		if par.estado == "ligado": par.estado = "caiu"
	func atualizar() -> void:
		agora += 1
		recebidas = []
		var resto := []
		for p in fio:
			if p[0] <= agora: recebidas.append(p[1])
			else: resto.append(p)
		fio = resto

const S := preload("res://sim/simulacao.gd")
var falhas := 0
var js := []

func ok(c: bool, nome: String) -> void:
	print(("ok     " if c else "FALHOU ") + nome)
	if not c: falhas += 1

func espera(n: int) -> void:
	for i in n: await physics_frame

func toque(i: int, lado: int, b: int) -> void:
	js[i].auto[lado] = b
	await espera(3)
	js[i].auto[lado] = 0
	await espera(3)

func _initialize() -> void:
	Controles.arquivo = "user://teste_online_c.cfg"
	Opcoes.arquivo = "user://teste_online_o.cfg"
	Engine.physics_ticks_per_second = 2000
	Engine.max_physics_steps_per_frame = 60
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] == "0": _duelo_puro()
	if a.is_empty() or a[0] == "1": _roteiro()
	else: _acabar()

## So a sincronizacao, com botoes sorteados: os dois lados terminam identicos
func _duelo_puro() -> void:
	var a := ["rifle", "espada", "misseis", "minas", "padrao"]
	var b := ["escopeta", "", "", "", "esfera"]
	for caso in [[1, 0, 0.0], [4, 2, .05], [9, 4, .2], [15, 6, .3]]:
		var g := RandomNumberGenerator.new()
		g.seed = 7
		var d := [Duelo.new(S.new(a, b, 9, 1), 0, 1), Duelo.new(S.new(a, b, 9, 1), 1, 1)]
		# comeca com o tempo quase no fim, para a zona fechar logo
		for x in d: x.sim.e.tick = 6600
		var fio := [[], []]
		var bot := [0, 0]
		var q := 0
		var parado := 0
		while q < 7000 and (d[0].fim() < 0 or d[1].fim() < 0):
			for i in 2:
				# o segundo comeca atrasado, como na largada de verdade
				if i == 1 and q < caso[0]: continue
				var resto := []
				for p in fio[i]:
					if p[0] <= q: d[i].receber(p[1])
					else: resto.append(p)
				fio[i] = resto
				if (q + i * 5) % 11 == 0: bot[i] = g.randi() & 0xffbff
				d[i].passo(bot[i])
				if d[i].esperando > 0: parado += 1
				if g.randf() >= caso[2]: fio[1 - i].append([q + caso[0] + g.randi_range(-caso[1], caso[1]), d[i].pacote()])
			q += 1
		var igual: bool = d[0].sim.resumo() == d[1].sim.resumo()
		print("       atraso %d quadros, perda %d%%: %d passos em %d quadros, %d refeitos, %d parados" % [caso[0], caso[2] * 100, d[0].atual, q, d[0].refeitos, parado])
		ok(igual and d[0].fim() >= 0 and d[0].fim() == d[1].fim() and not d[0].diferente and not d[1].diferente, "os dois lados terminam iguais")
	# pacote estragado nao derruba nem muda nada
	var x := Duelo.new(S.new(a, b, 9, 1), 0, 1)
	for lixo in ["b", "b1;2", "b1;0;0;0;0;0;zz,,-1", "b9;0;0;0;0;0;1", "b1;-5;99999;x;y;z;fff", "b1;2;0;0;0;0;ffffff"]: x.receber(lixo)
	for i in 5: x.passo(0)
	ok(x.deles[-1] <= S.TUDO and x.atual == 5, "pacote estragado e ignorado")

## Botoes sorteados ate o round acabar nos dois jogos
func _luta_toda() -> void:
	var g := RandomNumberGenerator.new()
	g.seed = js[0].rodada
	var q := 0
	while (js[0].estado == 3 or js[1].estado == 3) and q < 6000:
		if q % 9 == 0:
			for i in 2: js[i].auto[js[i].eu] = g.randi() & 0xffbef   # sem pulo, que pularia o fim do round
		q += 1
		await espera(1)
	for i in 2: js[i].auto[js[i].eu] = 0
	await espera(10)

func _roteiro() -> void:
	for i in 2:
		var j = load("res://principal.tscn").instantiate()
		j.rede = Falsa.new()
		j.itens = ["robo", "online", "dois", "ajuda", "controles", "opcoes"]
		js.append(j)
	js[0].rede.par = js[1].rede
	js[1].rede.par = js[0].rede
	for j in js: root.add_child(j)
	for i in 2: js[i].auto = [0, 0]
	await espera(3)
	js[1].montagem[0] = ["escopeta", "", "", "", "esfera"]
	Opcoes.v.nome1 = "ANA"
	Opcoes.v.cor1 = 2
	js[1].montagem_j2 = ["", "", "", "", "aranha"]
	await toque(0, 0, S.BAIXO)
	await toque(0, 0, S.PULO)
	ok(js[0].estado == 9, "menu abre o online")
	await toque(0, 0, S.BAIXO)
	await toque(0, 0, S.PULO)
	ok(js[0].estado == 11 and js[0].codigo.length() == 5 and js[0].rede.copiado, "cria sala com codigo e copia o link")
	js[1]._entrar_sala(js[0].codigo)
	await espera(40)
	ok(js[0].online and js[1].online and js[0].eu == 0 and js[1].eu == 1, "os dois se ligam")
	ok(js[0].nome_rival == "ANA" and js[1].nome_rival == "ANA" and js[0].cor_rival == 2, "nome e cor chegam ao outro lado")
	ok(js[0]._cor(0) == 2 and js[0]._cor(1) == 3 and js[1]._cor(1) == 2 and js[1]._cor(0) == 3, "cores iguais: cada um ve a sua, e a do rival muda")
	js[0].nome_rival = "BIA"
	ok(js[0]._nome(1) == "BIA" and js[0]._nome(0) == "ANA", "nome do rival aparece")
	js[0]._mensagem({"t": "x", "c": 99})
	ok(js[0].cor_rival == 3, "cor invalida do rival e corrigida")
	ok(js[0].estado == 6 and js[1].estado == 11, "quem criou escolhe a fase")
	await toque(0, 0, S.DIR)
	await toque(0, 0, S.DIR)
	await toque(0, 0, S.PULO)
	await espera(30)
	ok(js[0].estado == 1 and js[1].estado == 1, "os dois na garagem")
	ok(js[1].montagem[1][4] == "esfera", "cada um leva a propria montagem")
	await toque(1, 1, S.PULO)
	await espera(20)
	ok(js[0].pronto == [false, true] and js[0].estado == 1, "aviso de rival pronto")
	await toque(0, 0, S.PULO)
	await espera(30)
	ok(js[0].estado == 2 and js[1].estado == 2 and js[0].sim.e.mechas[1].ch == "esfera", "a contagem comeca nos dois")
	ok(js[0].fase_atual == 1 and js[1].fase_atual == 1, "mesma fase nos dois")
	ok(js[0].sim.e.perigos and js[1].sim.e.perigos, "perigos iguais nos dois")
	for j in js: j.sim.e.tick = 6600
	await espera(200)
	ok(js[0].estado == 3 and js[1].estado == 3, "luta comeca")
	js[0].pausa = true
	var tk: int = js[0].duelo.atual
	await espera(30)
	ok(js[0].duelo.atual > tk + 15, "ESC nao para a luta online")
	js[0].pausa = false
	for r in 9:
		await _luta_toda()
		ok(js[0].placar == js[1].placar and js[0].sim.resumo() == js[1].sim.resumo(), "round %d termina identico nos dois: %s" % [r + 1, js[0].placar])
		await espera(230)
		if js[0].estado == 5: break
		await toque(0, 0, S.PULO)
		await toque(1, 1, S.PULO)
		await espera(20)
		for j in js: j.sim.e.tick = 6600   # zona ja quase fechando
		await espera(210)
	ok(js[0].estado == 5 and js[1].estado == 5, "partida termina nos dois")
	await toque(0, 0, S.PULO)
	await espera(20)
	ok(js[0].estado == 5 and js[1].revanche[0], "pedido de revanche chega")
	await toque(1, 1, S.PULO)
	await espera(20)
	ok(js[0].estado == 1 and js[1].estado == 1 and js[0].placar == [0, 0] and not js[1].ajuste, "revanche volta a garagem")
	# montagem trapaceira
	js[1].rede.enviar({"t": "pronto", "r": js[1].rodada, "m": ["canhao", "escudo", "morteiro", "minas", "aereo"]})
	await espera(20)
	ok(js[0].estado == 11 and js[0].aviso != "" and not js[0].online, "montagem invalida e recusada")
	await espera(5)
	ok(js[1].estado == 11 and js[1].aviso != "" and not js[1].online, "o outro lado e avisado da queda")
	ok(js[1].montagem[0][4] == "esfera" and js[1].contra_robo and js[1].montagem_j2[4] == "aranha", "montagens locais voltam ao normal")
	await toque(1, 0, S.PULO)
	ok(js[1].estado == 9, "depois da queda volta ao menu online")
	_acabar()

func _acabar() -> void:
	print("FALHAS: %d" % falhas)
	for arq in [Controles.arquivo, Opcoes.arquivo]:
		if FileAccess.file_exists(arq): DirAccess.remove_absolute(arq)
	quit(falhas)
