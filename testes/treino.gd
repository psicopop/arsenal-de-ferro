extends SceneTree
## Joga o treino inteiro, do menu ao treino livre. godot --headless --path . -s res://testes/treino.gd
const S := preload("res://sim/simulacao.gd")
var falhas := 0
var j: Node

func ok(c: bool, nome: String) -> void:
	print(("ok     " if c else "FALHOU ") + nome)
	if not c: falhas += 1

func _initialize() -> void:
	Controles.arquivo = "user://teste_treino_c.cfg"
	Opcoes.arquivo = "user://teste_treino_o.cfg"
	_passos()
	_livre()
	_telas()

## Botoes de quem segue as instrucoes ao pe da letra
func _aluno(t: Treino, q: int) -> int:
	var m := t.sim.corpo(0)
	var r := t.sim.corpo(1)
	var ate: int = S.DIR if r.x > m.x else S.ESQ
	var pisca := q % 20 < 3
	match t.id():
		"andar": return S.DIR
		"atirar": return (ate if m.face != (1 if ate == S.DIR else -1) else 0) | S.TIRO[0]
		"subir":
			var meio := 29 * S.T
			if m.y > 36 * S.T and absi(m.x - meio) < 6 * S.T and m.chao: return S.ESQ
			if m.y > 35 * S.T: return S.PULO if q % 90 > 1 else 0
			return (S.DIR if m.x < meio else S.ESQ) | (S.PULO if m.y > 34 * S.T else 0)
		"descer": return S.BAIXO | (S.PULO if pisca else 0)
		"espada": return S.TIRO[1] if absi(r.x - m.x) < 40 * S.U and m.face == (1 if ate == S.DIR else -1) else ate
		"costas": return S.TIRO[2]
		"mina": return S.TIRO[3]
		"especial": return S.ESPECIAL
		"destruir": return (ate if m.face != (1 if ate == S.DIR else -1) else 0) | S.TIRO[0]
		"piloto": return S.TIRO[1] if absi(r.x - m.x) < 30 * S.U and pisca else (ate if absi(r.x - m.x) > 20 * S.U else 0)
		"sair": return S.SAIR if pisca else 0
		"entrar":
			var v: Dictionary = t.sim.e.mechas[2]
			if absi(v.x - m.x) > 4 * S.U: return S.DIR if v.x > m.x else S.ESQ
			return S.SAIR if pisca else 0
	return 0

func _passos() -> void:
	var t := Treino.new(Treino.MONTAGEM)
	var total := 0
	for k in Treino.PASSOS.size():
		var nome := t.id()
		var q := 0
		while not t.livre and t.id() == nome and q < 1500:
			t.passo(_aluno(t, q) if t.festa == 0 else 0)
			q += 1
		total += q
		if nome == "especial": ok(absi(t.sim.corpo(1).x - t.sim.corpo(0).x) in range(6 * S.T, 19 * S.T), "alvo reaparece a vista")
		ok(q < 1500, "passo %s feito em %.1f s" % [nome, q / 60.0])
		if q >= 1500: t.pular()
	ok(t.livre, "treino termina no modo livre (%d s jogando sem parar)" % (total / 60))
	# quem pula tudo tambem chega ao fim, sem travar
	t = Treino.new(Treino.MONTAGEM)
	for k in Treino.PASSOS.size():
		t.pular()
		for i in 5: t.passo(0)
	ok(t.livre, "da para pular todos os passos")
	# parado nao passa sozinho, e o tempo nao acaba
	t = Treino.new(Treino.MONTAGEM)
	for i in 12000: t.passo(0)
	ok(t.atual == 0 and t.sim.e.zona_e == 0 and t.sim.e.itens.is_empty(), "sem fazer nada, o treino espera")
	for p in Treino.PASSOS:
		for k in [1, 2, 3]: ok(Letras.tem(p[k].replace("{", "").replace("}", "")) and p[k].length() < 72, "texto cabe e a fonte tem: " + p[k])

func _livre() -> void:
	# botoes sorteados com cada robo: alvo e jogador sempre voltam, municao nao acaba
	for ch in Chassis.TABELA:
		var g := RandomNumberGenerator.new()
		g.seed = 4
		var t := Treino.new(["rifle", "", "misseis", "minas", ch], true)
		var c := 0
		var caiu := 0
		var pior := 0
		var fora := 0
		for i in 9000:
			if i % 12 == 0: c = g.randi() & S.TUDO
			t.passo(c)
			fora = fora + 1 if t.sim.e.pilotos[0].vida <= 0 or t.sim.e.pilotos[1].vida <= 0 else 0
			pior = maxi(pior, fora)
			if t.sim.e.pilotos[1].vida <= 0: caiu += 1
		t.sim.e.mechas[1].vida = 0
		for i in 5: t.passo(0)
		t.sim.e.pilotos[1].vida = 0
		for i in 70: t.passo(0)
		ok(t.sim.e.pilotos[1].vida > 0 and t.sim.corpo(1).vida == 1200, "livre com %s: alvo destruido volta inteiro" % ch)
		ok(pior <= 120 and t.sim.e.zona_e == 0, "livre com %s: ninguem fica fora por muito tempo (%d ticks, alvo caido %d)" % [ch, pior, caiu])

func _espera(n: int) -> void:
	for i in n: await physics_frame

func _toque(b: int) -> void:
	for v in [b, 0]:
		j.auto[0] = v
		await _espera(3)

func _telas() -> void:
	j = load("res://principal.tscn").instantiate()
	root.add_child(j)
	j.auto = [0, 0]
	await _espera(3)
	var antes: Array = j.montagem[0].duplicate()
	j.contra_robo = false
	j.montagem[1] = ["", "", "", "", "aranha"]
	j.opcao = j.itens.find("treino")
	await _toque(S.PULO)
	ok(j.estado == 14, "menu abre o treino")
	await _toque(S.PULO)
	ok(j.estado == 3 and j.treino and j._inteira() and not Opcoes.v.treinou, "aprender comeca direto, em tela inteira")
	j.pausa = true
	var tk: int = j.treino.sim.e.pilotos[0].ant
	await _espera(5)
	j.pausa = false
	for k in Treino.PASSOS.size():
		j.menu_novo = S.PULO
		await _espera(4)
	ok(j.treino.livre and Opcoes.v.treinou and j.modo_treino == "livre", "ENTER pula os passos e o treino fica marcado")
	j._abrir_garagem()
	await _espera(2)
	ok(j.estado == 1 and j.pronto == [false, true], "troca de armas abre a garagem")
	await _toque(S.PULO)
	ok(j.estado == 3 and j.treino.livre and j.sim.e.mechas[0].ch == antes[4], "volta ao treino com a propria montagem")
	j._ir_menu()
	await _espera(2)
	ok(j.treino == null and j.modo_treino == "" and j.montagem_j2[4] == "aranha", "sair limpa o treino e guarda a montagem do jogador 2")
	j.opcao = 0
	await _toque(S.PULO)
	await _toque(S.PULO)
	await _toque(S.PULO)
	ok(j.estado == 2 and j.treino == null and j._nome(1) == "ROBÔ", "luta normal funciona depois do treino")
	print("FALHAS: %d" % falhas)
	for arq in [Controles.arquivo, Opcoes.arquivo]:
		if FileAccess.file_exists(arq): DirAccess.remove_absolute(arq)
	quit(falhas)
