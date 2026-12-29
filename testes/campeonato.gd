extends SceneTree
## Confere melhorias, dinheiro, progresso salvo e as telas do campeonato.
## godot --headless --path . -s res://testes/campeonato.gd
## Dificuldade: acrescente  -- medir RIVAL NIVEL_DE_QUEM_JOGA LUTAS [seis niveis de melhoria]
## Fotos das telas (sem --headless): acrescente  -- fotos PASTA
const S := preload("res://sim/simulacao.gd")
var j: Node
var falhas := 0
var pasta := ""

func ok(c: bool, nome: String) -> void:
	print(("ok     " if c else "FALHOU ") + nome)
	if not c: falhas += 1

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] == "medir":
		_medir(a)
		quit()
		return
	if a.size() > 1 and a[0] == "fotos": pasta = a[1]
	Controles.arquivo = "user://teste_camp_%d_c.cfg" % OS.get_process_id()
	Opcoes.arquivo = "user://teste_camp_%d_o.cfg" % OS.get_process_id()
	_limpar()
	_regras()
	_dinheiro()
	_limpar()
	j = load("res://principal.tscn").instantiate()
	root.add_child(j)
	AudioServer.set_bus_mute(0, true)
	_telas()

func _limpar() -> void:
	for arq in [Controles.arquivo, Opcoes.arquivo, Campeonato.arquivo()]:
		if FileAccess.file_exists(arq): DirAccess.remove_absolute(arq)

func _duelo(mel: Array, mont := ["rifle", "espada", "misseis", "minas", "padrao"], dele := []) -> Simulacao:
	var s := Simulacao.new(mont, ["rifle", "", "", "", "tanque"], 1, 0, false, [mel, dele])
	s.e.mechas[1].x = s.e.mechas[0].x + 100 * S.U
	return s

func _regras() -> void:
	var zero := _duelo([0, 0, 0, 0, 0, 0])
	var nada := _duelo([])
	var todas := []
	for k in 6:
		var m := [0, 0, 0, 0, 0, 0]
		m[k] = 3
		todas.append(_duelo(m))
	for i in 200:
		var c := S.DIR if i < 20 else (S.TIRO[0] if i % 60 < 40 else S.PULO)
		zero.passo(c, 0)
		nada.passo(c, 0)
	for s in [zero, nada]:
		for m in s.e.mechas: m.erase("mel")
	ok(zero.resumo() == nada.resumo(), "nivel zero e igual ao robo normal")
	var n: Dictionary = _duelo([]).e.mechas[0]
	ok(todas[0].e.mechas[0].armas.map(func(x): return x.mun) == [144, -1, 13, 10], "municao: mais tiros, e espada continua sem")
	ok(todas[1].e.mechas[0].vida == 1488 and todas[1].e.mechas[0].vida_max == 1488 and todas[1].e.mechas[0].braco[0] > n.braco[0], "blindagem: mais vida")
	ok(todas[0].e.mechas[1].vida == 1450 and todas[1].e.mechas[2].mel == [], "rival e robos vazios nao mudam")
	# motor, reator, potencia e habilidade, medidos na luta
	var anda := func(s: Simulacao) -> int:
		s.e.mechas[1].x += 600 * S.U
		var x: int = s.e.mechas[0].x
		for i in 50: s.passo(S.DIR, 0)
		return s.e.mechas[0].x - x
	ok(anda.call(todas[2]) > anda.call(_duelo([])) * 108 / 100, "motor: anda mais")
	for no_ar in [false, true]:
		var volta := []
		for q in 4:
			var s := _duelo([0, 0, 0, q, 0, 0])
			var b: Dictionary = s.e.mechas[0].duplicate(true)
			b.energia = 0
			b.chao = not no_ar
			for i in 60:
				s.e.tick += 1
				s._recarregar(b, 20)
			volta.append(b.energia)
		ok(volta[0] < volta[1] and volta[1] < volta[2] and volta[2] < volta[3], "reator: todo nivel ajuda, %s %s" % ["no ar" if no_ar else "no chao", volta])
	var dano := func(s: Simulacao) -> int:
		for i in 60: s.passo(S.TIRO[0], 0)
		return s.e.mechas[1].vida_max - s.e.mechas[1].vida
	ok(dano.call(todas[4]) > dano.call(_duelo([])) * 115 / 100, "potencia: mais dano")
	for ch in Chassis.TABELA:
		var x := Melhorias.espera(ch, [0, 0, 0, 0, 0, 3])
		if ch != "tanque": ok(x > 60 and x < int(Chassis.TABELA[ch].esp.recarga), "habilidade volta mais cedo: %s %d" % [ch, x])
	var finca := func(q: int) -> int:
		var s := Simulacao.new(["canhao", "", "", "", "tanque"], ["rifle", "", "", "", "tanque"], 1, 0, false, [[0, 0, 0, 0, 0, q], []])
		s.e.mechas[1].x = s.e.mechas[0].x + 100 * S.U
		for i in 90: s.passo(S.ESPECIAL | (S.TIRO[0] if i > 20 else 0), 0)
		return s.e.mechas[1].vida
	ok(finca.call(3) < finca.call(0), "habilidade do tanque: fincado bate mais forte")
	# salvar e restaurar tambem vale com melhorias
	var s1 := _duelo([1, 2, 3, 1, 2, 3], ["rifle", "espada", "misseis", "", "aereo"], [3, 0, 1, 2, 0, 1])
	var copia := s1.salvar()
	for i in 300: s1.passo(i * 7919 & S.BOTOES, i * 104729 & S.BOTOES)
	var r1 := s1.resumo()
	s1.restaurar(copia)
	for i in 300: s1.passo(i * 7919 & S.BOTOES, i * 104729 & S.BOTOES)
	ok(s1.resumo() == r1, "com melhorias, a luta repete igual")

func _dinheiro() -> void:
	for r in Campeonato.RIVAIS:
		ok(Armas.valida(r.montagem) and r.mel.size() == 6 and Letras.tem(r.nome + r.fala) and r.nome.length() <= 10 and r.fala.length() < 60, "rival valido: " + r.nome)
	for m in Melhorias.TABELA: ok(Letras.tem(m.nome + m.desc) and m.precos.size() == Melhorias.NIVEL_MAX, "melhoria valida: " + m.nome)
	ok(not Campeonato.existe(), "comeca sem progresso salvo")
	var c := Campeonato.new()
	ok(not c.comprar(Melhorias.POTENCIA) and c.dinheiro == 1000, "sem dinheiro, nao compra")
	ok(c.comprar(Melhorias.MUNICAO) and c.dinheiro == 300 and c.mel[0] == 1, "compra desconta e melhora")
	c.comecar_luta()
	c.venceu_round(1200, 1200)
	c.venceu_round(600, 1200)
	c.terminar(true)
	ok(c.ganhos.premio == 2000 and c.ganhos.bonus == 600 and c.dinheiro == 2900 and c.rival == 1, "vitoria paga premio e bonus de vida")
	c.comecar_luta()
	c.terminar(false)
	ok(c.dinheiro == 3950 and c.rival == 1 and c.derrotas == 1, "derrota paga um pouco e repete o rival")
	c.dinheiro = 999999
	for k in 5: c.comprar(0)
	ok(c.mel[0] == 3 and c.preco(0) == -1, "melhoria tem limite")
	c.montagem = ["canhao", "", "", "", "tanque"]
	c.salvar()
	var d := Campeonato.carregar()
	ok(d.dinheiro == c.dinheiro and d.mel == c.mel and d.rival == 1 and d.montagem == c.montagem and d.derrotas == 1, "progresso salvo e lido")
	var f := ConfigFile.new()
	for x in [["dinheiro", -50], ["rival", 99], ["mel", [9, "a", -3, 1, 1, 1]], ["montagem", ["canhao", "escudo", "morteiro", "minas", "aereo"]], ["vitorias", "x"]]: f.set_value("campeonato", x[0], x[1])
	f.save(Campeonato.arquivo())
	d = Campeonato.carregar()
	ok(d.dinheiro == 0 and d.rival == Campeonato.RIVAIS.size() and d.mel == [3, 0, 0, 1, 1, 1] and d.montagem == Campeonato.MONTAGEM and d.vitorias == 0, "arquivo estranho nao quebra o jogo")

func espera(n: int) -> void:
	for i in n: await physics_frame

func aperta(b: int) -> void:
	j.auto[0] = b
	await espera(2)
	j.auto[0] = 0
	await espera(2)

func foto(nome: String) -> void:
	if pasta == "": return
	await espera(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")

## Decide a luta por fora: o que se testa aqui e o caminho entre as telas
func lutar(ganha: bool) -> void:
	for k in 2:
		if k == 1: await aperta(S.PULO)   # so entre os rounds passa pela garagem
		j.relogio = 1
		await espera(4)
		ok(j.estado == 3, "luta comecou")
		if k == 0: await foto("camp_luta%d" % j.camp.rival)
		j.sim.e.pilotos[1 if ganha else 0].vida = 0
		await espera(3)
		j.relogio = 1
		await espera(4)

func _telas() -> void:
	await espera(5)
	j.auto = [0, 0]
	await foto("camp_menu")
	j.montagem[1] = ["escopeta", "", "", "", "aranha"]
	j.contra_robo = false
	await aperta(S.BAIXO)
	await aperta(S.PULO)
	ok(j.estado == 15 and j._opcoes_campeonato()[0] == "COMEÇAR", "menu abre o campeonato")
	await foto("camp_lista")
	await aperta(S.PULO)
	ok(j.estado == 1 and j.montando == 1 and j.cursor[0] == 4 and Campeonato.existe(), "comecar abre a garagem no chassi e ja salva")
	ok(j.montagem[1] == Campeonato.RIVAIS[0].montagem and j._nome(1) == "FERRUGEM", "garagem mostra o rival")
	await foto("camp_garagem")
	await aperta(S.DIR)
	await aperta(S.PULO)
	ok(j.estado == 16 and j.camp.dinheiro == 1000 and j.camp.montagem[4] == "tanque" and Campeonato.carregar().montagem[4] == "tanque", "da garagem vai para a loja com o robo escolhido")
	await foto("camp_loja")
	await aperta(S.PULO)
	ok(j.camp.mel[0] == 1 and j.camp.dinheiro == 300, "compra na loja")
	await aperta(S.PULO)
	ok(j.camp.mel[0] == 1 and j.recado > 0, "avisa que falta dinheiro")
	await foto("camp_sem_dinheiro")
	await aperta(S.DIR)
	ok(j.lin == 3, "lados trocam de coluna")
	for k in 3: await aperta(S.BAIXO)
	ok(j.lin == 6, "baixo chega em LUTAR")
	await foto("camp_lutar")
	await aperta(S.ESQ)
	ok(j.lin == 7, "esquerda chega em TROCAR ROBO")
	await foto("camp_trocar")
	await aperta(S.PULO)
	ok(j.estado == 1 and j.montando == 2 and j.montagem[0][4] == "tanque", "trocar abre a garagem com o robo atual")
	await foto("camp_garagem_troca")
	await aperta(S.DIR)
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	j._input(esc)
	await espera(2)
	ok(j.estado == 16 and j.lin == 7 and j.camp.montagem[4] == "tanque", "esc volta para a loja sem trocar")
	await aperta(S.PULO)
	await aperta(S.DIR)
	await aperta(S.PULO)
	ok(j.estado == 16 and j.lin == 6 and j.camp.montagem[4] == "aranha" and j.camp.mel[0] == 1 and j.camp.dinheiro == 300, "troca o robo e guarda as melhorias")
	await aperta(S.PULO)
	ok(j.estado == 2 and j.sim.e.mechas[0].ch == "aranha" and j.montagem[1] == Campeonato.RIVAIS[0].montagem, "lutar vai direto para a luta")
	await lutar(true)
	ok(j.estado == 5 and j.camp.rival == 1 and j.camp.dinheiro == 3100 and j._nome(1) == "FERRUGEM", "vitoria paga: %d" % j.camp.dinheiro)
	ok(j.fase_atual == Campeonato.RIVAIS[0].fase and j.sim.e.mechas[0].mel[0] == 1, "luta na fase do rival, com as melhorias")
	await foto("camp_premio")
	await aperta(S.PULO)
	ok(j.estado == 16, "do premio volta para a loja")
	await foto("camp_loja2")
	await aperta(S.CIMA)
	await aperta(S.DIR)
	await aperta(S.PULO)
	await lutar(false)
	ok(j.estado == 5 and j.camp.rival == 1 and j.camp.derrotas == 1, "derrota repete o rival")
	await foto("camp_derrota")
	j._ir_menu()
	ok(j.camp == null and j._melhorias(0) == [], "fora do campeonato, sem melhorias")
	await espera(3)
	await aperta(S.PULO)
	ok(j.estado == 15 and j._opcoes_campeonato()[0] == "CONTINUAR", "progresso continua depois de sair")
	await aperta(S.PULO)
	for k in 2:
		await aperta(S.CIMA)
		await aperta(S.DIR)
		await aperta(S.PULO)
		await lutar(true)
		if k == 0:
			await aperta(S.PULO)
			await foto("camp_chefe")
	ok(j.camp.campeao() and j.estado == 5, "vence o chefe")
	await foto("camp_final")
	await aperta(S.PULO)
	ok(j.estado == 15 and j._opcoes_campeonato().size() == 2, "campeao volta para a lista")
	await foto("camp_campeao")
	await aperta(S.PULO)
	ok(j.apagar and j.camp.campeao(), "recomecar pede confirmacao")
	await aperta(S.PULO)
	ok(j.estado == 1 and j.montando == 1 and j.camp.rival == 0 and j.camp.mel == [0, 0, 0, 0, 0, 0], "recomeca do zero")
	j._ir_menu()
	await espera(3)
	j._preparar(false)
	ok(j.montagem[1] == ["escopeta", "", "", "", "aranha"], "a montagem do jogador 2 nao se perde")
	_limpar()
	print("FALHAS: %d" % falhas)
	quit(falhas)

func _medir(a: PackedStringArray) -> void:
	var r: Dictionary = Campeonato.RIVAIS[a[1].to_int()]
	var mel := []
	for k in 6: mel.append(a[4 + k].to_int() if a.size() > 4 + k else 0)
	var res := [0, 0, 0]
	var dur := 0
	var vida := 0
	for k in a[3].to_int():
		var b := [Robo.new(k * 2 + 1, a[2].to_int()), Robo.new(k * 2 + 2, r.nivel)]
		var s := Simulacao.new(b[0].montar(), r.montagem, k + 1, r.fase, true, [mel, r.mel])
		while s.resultado() < 0 and s.e.tick < 13000: s.passo(b[0].pensar(s, 0), b[1].pensar(s, 1))
		var q := s.resultado()
		res[q if q >= 0 else 2] += 1
		dur += int(s.e.tick)
		if q == 0 and not s.a_pe(0): vida += int(s.corpo(0).vida) * 100 / int(s.corpo(0).vida_max)
	print("%s contra nivel %s com %s: quem joga vence %d%%  (%s)  %ds  vida que sobra %d%%" % [r.nome, a[2], mel, 100 * res[0] / a[3].to_int(), res, dur / 60 / a[3].to_int(), vida / maxi(1, res[0])])
