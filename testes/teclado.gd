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
	await toque(KEY_S)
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
	await toque(KEY_ESCAPE)
	ok(j.som.tocando == "menu", "musica do menu")
	for k in 3: await toque(KEY_W)
	await toque(KEY_SPACE)
	await toque(KEY_UP)
	ok(j.estado == 6 and Opcoes.v.dificuldade == 2, "escolhe a dificuldade do robo")
	await toque(KEY_ENTER)
	ok(j.robo.nivel == Robo.NIVEIS[2], "robo usa a dificuldade escolhida")
	await toque(KEY_ESCAPE)
	await toque(KEY_S)
	await toque(KEY_SPACE)
	ok(j.estado == 6, "jogar abre a escolha de fase")
	await toque(KEY_D)
	await toque(KEY_SPACE)
	ok(j.estado == 1 and not j.contra_robo, "menu abre garagem para dois")
	ok(j.cursor == [4, 4], "garagem comeca pelo chassi")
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
	ok(j.som.tocando == "ind", "musica da fase")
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
