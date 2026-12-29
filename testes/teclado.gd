extends SceneTree
## Dois jogadores usando teclas simuladas, do menu ao ajuste entre rounds.
## godot --headless --path . -s res://testes/teclado.gd
var j: Node
var falhas := 0
const ARQ := "user://teste_controles.cfg"

func ok(c: bool, nome: String) -> void:
	print(("ok     " if c else "FALHOU ") + nome)
	if not c: falhas += 1

func tecla(k: int, baixo: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = baixo
	Input.parse_input_event(ev)

## arquivos proprios: o teste nunca toca nos ajustes de quem joga
func limpar() -> void:
	for arq in [Controles.arquivo, Opcoes.arquivo, ARQ]:
		if FileAccess.file_exists(arq): DirAccess.remove_absolute(arq)

func letra(k: int, l: String) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.unicode = l.unicode_at(0) if l != "" else 0
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	tecla(k, false)
	await process_frame
	await process_frame
	await espera(3)

func espera(n: int) -> void:
	for i in n: await physics_frame

func toque(k: int) -> void:
	# a Godot entrega as teclas por quadro: esperar quadro e fisica
	for baixo in [true, false]:
		tecla(k, baixo)
		await process_frame
		await process_frame
		await espera(3)

func _initialize() -> void:
	Controles.arquivo = "user://teste_c.cfg"
	Opcoes.arquivo = "user://teste_o.cfg"
	limpar()
	Engine.physics_ticks_per_second = 240
	j = load("res://principal.tscn").instantiate()
	root.add_child(j)
	Controles.restaurar()
	Opcoes.v = Opcoes.PADRAO.duplicate()
	_roteiro()

func _roteiro() -> void:
	await espera(5)
	for k in 4: await toque(KEY_S)
	await toque(KEY_ENTER)
	ok(j.estado == 12 and j.lin == 0, "menu abre o como jogar")
	await toque(KEY_D)
	await toque(KEY_RIGHT)
	ok(j.lin == 2, "vira as paginas")
	await toque(KEY_ESCAPE)
	await toque(KEY_S)
	await toque(KEY_ENTER)
	ok(j.estado == 7, "menu abre os controles")
	await toque(KEY_ENTER)
	await toque(KEY_Z)
	ok(Controles.teclas[0][0] == KEY_Z, "muda a tecla de andar")
	await toque(KEY_ENTER)
	await toque(KEY_D)
	ok(Controles.teclas[0][0] == KEY_D and Controles.teclas[0][1] == KEY_Z, "tecla repetida troca com a antiga")
	await toque(KEY_RIGHT)
	await toque(KEY_ENTER)
	var bt := InputEventJoypadButton.new()
	bt.button_index = JOY_BUTTON_Y
	bt.pressed = true
	Input.parse_input_event(bt)
	await espera(6)
	ok(Controles.botoes[0][0] == JOY_BUTTON_Y and Controles.botoes[0][7] == JOY_BUTTON_DPAD_LEFT, "muda o botao do controle")
	Controles.salvar(ARQ)
	var guardado := Controles.teclas.duplicate(true)
	Controles.restaurar()
	Controles.carregar(ARQ)
	ok(Controles.teclas == guardado, "controles sao salvos e lidos")
	# arquivo da versao antiga, com 11 acoes: escolhas mantidas e habilidade em tecla livre
	Controles.restaurar()
	for k in 2:
		Controles.teclas[k].pop_back()
		Controles.botoes[k].pop_back()
	Controles.teclas[0][10] = KEY_O
	Controles.salvar(ARQ)
	Controles.carregar(ARQ)
	ok(Controles.teclas[0][10] == KEY_O and Controles.teclas[0][11] == KEY_E and Controles.teclas[1][11] == KEY_C and Controles.botoes[0].size() == 12, "controles antigos ganham a habilidade")
	Controles.teclas = guardado
	await toque(KEY_UP)
	await toque(KEY_UP)
	await toque(KEY_ENTER)
	ok(Controles.teclas[0][0] == KEY_A and Controles.botoes[0][0] == JOY_BUTTON_DPAD_LEFT, "restaura o padrao")
	await toque(KEY_ESCAPE)
	await toque(KEY_S)
	await toque(KEY_ENTER)
	ok(j.estado == 8, "menu abre as opcoes")
	var vol: int = Opcoes.v.musica
	await toque(KEY_LEFT)
	ok(Opcoes.v.musica == vol - 1, "volume da musica muda")
	for k in 11: await toque(KEY_LEFT)
	ok(Opcoes.v.musica == 0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Musica")), "volume zero silencia")
	ok(Opcoes.v.perigos, "perigos ligados de fabrica")
	for k in 5: await toque(KEY_S)
	await toque(KEY_ENTER)
	ok(not Opcoes.v.perigos, "perigos das fases desligam nas opcoes")
	await toque(KEY_LEFT)
	ok(Opcoes.v.perigos, "e ligam de novo")
	await toque(KEY_ESCAPE)
	ok(j.som.tocando == "menu", "musica do menu")
	for k in 6: await toque(KEY_W)
	await toque(KEY_SPACE)
	await toque(KEY_UP)
	ok(j.estado == 6 and Opcoes.v.dificuldade == 2, "escolhe a dificuldade do robo")
	await toque(KEY_ENTER)
	ok(j.robo.nivel == Robo.NIVEIS[2], "robo usa a dificuldade escolhida")
	ok(j._ativas().size() == 1 and j._nome(1) == "ROBÔ" and j._cor(0) != j._cor(1), "sozinho, so uma tela e cores diferentes")
	await toque(KEY_ESCAPE)
	for k in 2: await toque(KEY_S)
	await toque(KEY_SPACE)
	ok(j.estado == 13 and j.lin == 0, "em dupla, pergunta os nomes")
	for k in [[KEY_W, "w"], [KEY_SPACE, " "], [KEY_S, "ã"], [KEY_X, "$"], [KEY_M, "m"], [KEY_BACKSPACE, ""]]: await letra(k[0], k[1])
	ok(Opcoes.v.nome1 == "W Ã" and j.estado == 13, "letras escrevem, sem mexer no menu")
	await toque(KEY_ENTER)
	for k in 14: await letra(KEY_B, "b")
	ok(Opcoes.v.nome2 == "BBBBBBBBBB", "nome tem limite de tamanho")
	await toque(KEY_ENTER)
	ok(j.estado == 6, "jogar abre a escolha de fase")
	ok(j._nome(0) == "W Ã" and j._ativas().size() == 2, "nomes valem na luta, com a tela dividida")
	Opcoes.v = Opcoes.PADRAO.duplicate()
	Opcoes.carregar()
	ok(Opcoes.v.nome1 == "W Ã" and Opcoes.v.nome2 == "BBBBBBBBBB", "nomes sao salvos e lidos")
	ok(Opcoes.limpar_nome(" <b>é#\n") == "<B>É" and Opcoes.limpar_nome(5) == "", "nome estranho e limpo")
	ok(j.fase == Fases.TABELA.size(), "fase aleatoria e o padrao")
	await toque(KEY_D)
	await toque(KEY_D)
	await toque(KEY_SPACE)
	ok(j.estado == 1 and not j.contra_robo, "menu abre garagem para dois")
	ok(j.cursor == [4, 4], "garagem comeca pelo chassi")
	await toque(KEY_W)
	ok(j.cursor[0] == 5 and j._cor(0) == 0 and j._cor(1) == 1, "linha da cor na garagem")
	await toque(KEY_D)
	ok(j._cor(0) == 2, "a cor do outro jogador e pulada")
	await toque(KEY_A)
	ok(j._cor(0) == 0, "cor volta")
	await toque(KEY_S)
	await toque(KEY_D)
	ok(j.montagem[0][4] == "tanque", "troca de chassi")
	await toque(KEY_A)
	await toque(KEY_S)
	await toque(KEY_DOWN)
	await toque(KEY_D)
	await toque(KEY_LEFT)
	ok(j.montagem[0][0] == "escopeta" and j.montagem[1][0] == "", "cada jogador troca a sua arma")
	await toque(KEY_D)
	await toque(KEY_SPACE)
	ok(not j.pronto[0], "montagem acima do limite nao confirma")
	await toque(KEY_A)
	await toque(KEY_SPACE)
	await toque(KEY_M)
	ok(j.estado == 2, "os dois prontos comecam a contagem")
	await espera(190)
	ok(j.estado == 3 and j.sim.e.fase == 1, "luta comeca na fase escolhida")
	ok(j.som.tocando in Som.DE_LUTA and j.som.tocando == j.musica_luta, "musica de luta sorteada")
	for lista in [Som.DE_LUTA, range(Fases.TABELA.size())]:
		var saiu := []
		for k in 40: saiu.append(j._sortear("teste%d" % lista.size() + str(lista[0]), lista))
		var bom := true
		for k in range(1, 40): bom = bom and saiu[k] != saiu[k - 1]
		for x in lista: bom = bom and saiu.count(x) == 40 / lista.size()
		ok(bom, "sorteio passa por todos e nao repete em seguida")
	var x0: int = j.sim.e.mechas[0].x
	var x1: int = j.sim.e.mechas[1].x
	tecla(KEY_D, true); tecla(KEY_LEFT, true); tecla(KEY_F, true); tecla(KEY_J, true)
	await espera(30)
	ok(j.sim.e.mechas[0].x > x0 and j.sim.e.mechas[1].x < x1, "os dois andam ao mesmo tempo")
	ok(j.sim.e.mechas[0].armas[0].mun < 18 and j.sim.e.mechas[1].rec[0] > 0, "os dois atacam")
	await toque(KEY_E)
	ok(j.sim.e.mechas[0].energia < 1000, "tecla da habilidade funciona")
	tecla(KEY_D, false); tecla(KEY_LEFT, false); tecla(KEY_F, false); tecla(KEY_J, false)
	await toque(KEY_ESCAPE)
	var tk: int = j.sim.e.tick
	await espera(20)
	ok(j.pausa and j.sim.e.tick == tk, "ESC pausa a luta")
	await toque(KEY_ESCAPE)
	for b in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
		await botao(b)
		tk = j.sim.e.tick
		await espera(20)
		ok(j.pausa and j.sim.e.tick == tk, "botao %d do controle pausa" % b)
		await botao(b)
		ok(not j.pausa, "botao %d do controle continua" % b)
	Controles.botoes[0][11] = JOY_BUTTON_BACK
	await botao(JOY_BUTTON_BACK)
	ok(not j.pausa, "botao com outra funcao nao pausa")
	Controles.botoes[0][11] = Controles.BOTOES_PADRAO[11]
	await _mouse()
	await toque(KEY_T)
	await toque(KEY_I)
	ok(j.sim.a_pe(0) and j.sim.a_pe(1), "os dois saem dos robos")
	j.sim.e.pilotos[1].vida = 0
	await espera(215)
	ok(j.estado == 1 and j.ajuste and j.placar == [1, 0], "round pontua e abre o ajuste")
	var antes: Array = j.anterior[0]
	await toque(KEY_A)
	await toque(KEY_S)
	await toque(KEY_D)
	var dif := 0
	for s in 5: dif += int(j.montagem[0][s] != antes[s])
	ok(dif == 1, "ajuste permite so uma peca")
	print("FALHAS: %d" % falhas)
	limpar()
	quit(falhas)

func botao(b: int) -> void:
	for baixo in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = b
		ev.pressed = baixo
		Input.parse_input_event(ev)
		await process_frame
		await process_frame
		await espera(3)

## Poe o ponteiro a uma distancia do ombro do robo, como se ve na tela
func aponta(d: Vector2, anda := 60.0) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * (Vector2(j.sim.ombro(j.sim.corpo(0))) / 256 - j.vistas[0].cam + j.caixas[0].position + d)
	ev.relative = root.get_final_transform().basis_xform(Vector2(anda, 0))
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	await espera(3)

func clica(b: int, segura := 3) -> void:
	for baixo in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = b
		ev.pressed = baixo
		ev.position = root.get_final_transform() * j.mouse_pos
		Input.parse_input_event(ev)
		await process_frame
		await process_frame
		await espera(segura)

func _mouse() -> void:
	var m: Dictionary = j.sim.e.mechas[0]
	m.vida = 1200
	m.energia = 1000
	m.vx = 0
	m.armas = [{"id": "rifle", "mun": 90}, {"id": "gancho", "mun": -1}, {"id": "", "mun": 0}, {"id": "minas", "mun": 6}]
	m.rec = [0, 0, 0, 0]
	j._mouse_andou = 0
	await aponta(Vector2(-60, -60), 5)
	ok(not j.mouse, "esbarrao no mouse nao liga a mira")
	await aponta(Vector2(-60, -60))
	ok(j.mouse and absi(m.mira - 80) <= 4 and m.face == -1, "robo mira onde esta o ponteiro (%d)" % m.mira)
	await aponta(Vector2(100, 0))
	ok(m.face == 1 and (m.mira <= 6 or m.mira >= 122), "e vira para o outro lado (%d)" % m.mira)
	await clica(MOUSE_BUTTON_LEFT)
	ok(m.armas[0].mun < 90, "clique esquerdo atira com o braco direito")
	await clica(MOUSE_BUTTON_RIGHT)
	ok(m.rec[1] > 0, "clique direito usa o braco esquerdo")
	await clica(MOUSE_BUTTON_WHEEL_DOWN)
	ok(j.mouse_arma == 3, "rodinha pula o que esta vazio")
	await clica(MOUSE_BUTTON_RIGHT)
	ok(m.armas[3].mun == 5, "clique direito usa a arma escolhida")
	await clica(MOUSE_BUTTON_WHEEL_UP)
	ok(j.mouse_arma == 1, "rodinha volta")
	await espera(130)
	await toque(KEY_F)
	ok(not j.mouse, "atirar pelo teclado devolve a mira ao teclado")
