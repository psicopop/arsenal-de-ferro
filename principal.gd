extends Node2D
## Fluxo da partida: menu > garagem > luta > resultado > ajuste > luta ...
enum {MENU, GARAGEM, CONTAGEM, LUTA, FIM_ROUND, FIM_PARTIDA, FASE, CONTROLES, OPCOES, ONLINE, CODIGO, ESPERA, AJUDA, NOMES, TREINO, CAMPEONATO, LOJA}
const S := preload("res://sim/simulacao.gd")
# cor das letras de cada paleta (p1 a p4 em arte/)
const COR_TXT := [Color("7fb0ff"), Color("ff8a70"), Color("86e08e"), Color("ffd860")]
const COR_NOME := ["AZUL", "VERMELHO", "VERDE", "AMARELO"]
const LINHAS := [4, 0, 1, 2, 3, 5]   # ordem na garagem: chassi, armas e cor
# teclas fixas dos menus, para nunca ficar preso ao mudar os controles
const MENU_TECLAS := {KEY_LEFT: S.ESQ, KEY_RIGHT: S.DIR, KEY_UP: S.CIMA, KEY_DOWN: S.BAIXO, KEY_ENTER: S.PULO, KEY_KP_ENTER: S.PULO}

var estado := MENU
var contra_robo := true
var pausa := false
var ajuste := false       # garagem entre rounds: so uma peca
var opcao := 0
var itens := ["robo", "campeonato", "dois", "treino", "ajuda", "controles", "opcoes", "nomes", "sair"]
const ITENS := {"robo": "1 JOGADOR CONTRA ROBÔ", "campeonato": "CAMPEONATO", "online": "JOGAR ONLINE", "dois": "2 JOGADORES", "treino": "TREINO", "ajuda": "COMO JOGAR", "controles": "CONTROLES", "opcoes": "OPÇÕES", "nomes": "NOMES", "sair": "SAIR DO JOGO"}
var fase: int = Fases.TABELA.size()   # esse valor = aleatoria
var fase_atual := 0
var menu_novo := 0        # teclas fixas apertadas neste passo
var lin := 0              # tela de controles
var col := 0
var ouvindo := false
var ouvir_eixo := false
var minis := {}
var montagem := [["rifle", "espada", "misseis", "minas", "padrao"], ["rifle", "espada", "misseis", "minas", "padrao"]]
var anterior := [[], []]
var montagem_j2 := ["rifle", "espada", "misseis", "minas", "padrao"]
var cursor := [4, 4]
var pronto := [false, false]
var placar := [0, 0]
var round_n := 1
var relogio := 0
var ultimo := 0
var ant := [0, 0]
var t := 0
var sim: Simulacao
var robo: Robo
var treino: Treino         # preenchido so durante o treino
var modo_treino := ""     # "aprender", "livre" ou nada
var camp: Campeonato      # preenchido so durante o campeonato
var montando := 0         # garagem do campeonato, antes da luta: 1 = no comeco, 2 = aberta pela loja
var recado := 0           # loja: pisca quando falta dinheiro
var apagar := false       # confirmacao para recomecar o campeonato
var som: Som
var vistas: Array[Vista] = []
var caixas: Array[SubViewportContainer] = []
var topo: Node2D
var lupa: Node2D
var lupa_rival: Node2D
var depois := ""          # para onde a tela de nomes leva
var perguntou := {}       # so pede o nome uma vez por modo
var nome_rival := ""
var cor_rival := 1
var cor_robo := 1
var auto := [-1, -1]      # comandos forcados pelos testes
# luta pela internet (rede/): cada um no seu computador, com as teclas do jogador 1
var rede: Rede
var online := false       # ligado a um rival
var eu := 0               # lado deste computador na luta online
var amigo := false        # sala com codigo; se nao, rival da fila
var codigo := ""
var aviso := ""           # por que a conexao acabou
var duelo: Duelo
var rodada := 0           # conta garagens, para nao misturar mensagens
var prontos := {}         # rodada -> montagem que o rival confirmou
var revanche := [false, false]
var guardada := []        # montagens de antes do online
var musica_luta := "posto"
var _sacos := {}          # sorteios em andamento: so repete depois de sair tudo
# mouse: mira e atira por quem usa as teclas do jogador 1
var mouse := false        # liga ao mexer ou clicar; desliga ao atirar por tecla ou botao
var mouse_pos := Vector2(320, 90)
var mouse_arma := 1       # arma do clique direito; a rodinha troca
var _mouse_dir := 0
var _mouse_andou := 0.0
var _mouse_quieto := 0
var _clique := 0          # cliques mais curtos que um passo do jogo

func _ready() -> void:
	if OS.has_feature("web"):
		# nao ha "sair do jogo" numa pagina
		itens = ["robo", "campeonato", "online", "dois", "treino", "ajuda", "controles", "opcoes", "nomes"]
		# aproveita a janela inteira do navegador, mesmo sem ser multiplo exato
		get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	Controles.carregar()
	Opcoes.carregar()
	som = Som.new()
	add_child(som)
	robo = Robo.new(randi())
	for i in 2:
		var c := SubViewportContainer.new()
		c.position = Vector2(0, i * 181)
		c.size = Vector2(640, 179)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := SubViewport.new()
		v.size = Vector2i(640, 179)
		v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		var a := Vista.new()
		a.eu = i
		v.add_child(a)
		c.add_child(v)
		add_child(c)
		vistas.append(a)
		caixas.append(c)
	topo = Node2D.new()
	topo.draw.connect(_desenhar)
	add_child(topo)
	# robo ampliado da tela de ajuda
	lupa = Node2D.new()
	lupa.position = Ajuda.PES
	lupa.scale = Vector2.ONE * Ajuda.ZOOM
	lupa.visible = false
	lupa.draw.connect(func(): DesenhoMecha.desenhar(lupa, _boneco(0, camp.montagem if camp else Ajuda.MONTAGEM), Vector2.ZERO, t))
	topo.add_child(lupa)
	# o proximo rival, na loja
	lupa_rival = Node2D.new()
	lupa_rival.position = Loja.PES_RIVAL
	lupa_rival.visible = false
	lupa_rival.draw.connect(func(): if camp: DesenhoMecha.desenhar(lupa_rival, _boneco(1, camp.atual().montagem), Vector2.ZERO, t))
	topo.add_child(lupa_rival)
	if Rede.existe():
		rede = Rede.new()
		if rede.convite().length() == 5:
			codigo = rede.convite()
			if Opcoes.v.nome1 == "": _pedir_nomes("convite")
			else: _entrar_sala(codigo)

func _ler(j: int) -> int:
	if auto[j] >= 0: return auto[j]
	var c := 0
	if online:
		if j != eu: return 0
	var q := 0 if online else j
	for i in Controles.ACOES.size():
		if Input.is_physical_key_pressed(Controles.teclas[q][i]): c |= 1 << i
	var d := _controle(j)
	if d >= 0:
		var x := Input.get_joy_axis(d, JOY_AXIS_LEFT_X)
		var y := Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)
		# o analogico esquerdo sempre move, alem dos botoes escolhidos
		if x < -.4: c |= S.ESQ
		if x > .4: c |= S.DIR
		if y < -.4: c |= S.CIMA
		if y > .4: c |= S.BAIXO
		for i in Controles.ACOES.size():
			if Controles.ativo(d, Controles.botoes[q][i]): c |= 1 << i
	if j == eu and estado in [CONTAGEM, LUTA, FIM_ROUND]: c |= _ler_mouse(c)
	return c

## Botoes e direcao que vem do mouse. A direcao sai do ombro do robo ate o ponteiro.
func _ler_mouse(c: int) -> int:
	_mouse_quieto += 1
	# quem voltou a atirar pelo teclado ou pelo controle nao quer mais a mira do mouse
	if c & (S.TIRO[0] | S.TIRO[1] | S.TIRO[2] | S.TIRO[3]) and _mouse_quieto > 120:
		mouse = false
		_mouse_andou = 0
	var b := sim.corpo(eu)
	if mouse_arma > 1 and (sim.a_pe(eu) or b.armas[mouse_arma].id == ""): mouse_arma = 1
	var v := vistas[eu]
	v.mouse = mouse
	v.mouse_em = mouse_pos - caixas[eu].position
	v.mouse_arma = mouse_arma
	var toque := _clique
	_clique = 0
	if not mouse: return 0
	var d := v.mouse_em - (Vector2(sim.ombro(b)) / S.U - v.cam)
	if d.length() > 5: _mouse_dir = posmod(roundi(d.angle() / TAU * S.VOLTA), S.VOLTA)
	var r := S.MIRAR | _mouse_dir << S.MIRA_BIT
	if toque & 1 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): r |= S.TIRO[0]
	if toque & 2 or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): r |= S.TIRO[mouse_arma]
	return r

func _mexer_mouse(ev: InputEventMouse) -> void:
	mouse_pos = ev.position
	if not estado in [CONTAGEM, LUTA, FIM_ROUND] or pausa: return
	if ev is InputEventMouseMotion:
		# um esbarrao no mouse nao tira a mira de quem joga no teclado
		_mouse_andou += ev.relative.length()
		if _mouse_andou > 40: mouse = true
	elif ev is InputEventMouseButton and ev.pressed:
		mouse = true
		match ev.button_index:
			MOUSE_BUTTON_LEFT: _clique |= 1
			MOUSE_BUTTON_RIGHT: _clique |= 2
			MOUSE_BUTTON_WHEEL_UP: _girar_arma(-1)
			MOUSE_BUTTON_WHEEL_DOWN: _girar_arma(1)
	_mouse_quieto = 0

## Rodinha: escolhe a arma do clique direito, pulando o que o robo nao tem
func _girar_arma(d: int) -> void:
	if sim.a_pe(eu): return
	var m := sim.corpo(eu)
	for k in 3:
		mouse_arma = posmod(mouse_arma - 1 + d, 3) + 1
		if mouse_arma == 1 or m.armas[mouse_arma].id != "": break
	som.tocar("menu")

## Tira um item do saco; o saco so enche de novo quando esvazia, e nunca repete em seguida
func _sortear(nome: String, opcoes: Array) -> Variant:
	var s: Array = _sacos.get(nome, [])
	if s.is_empty():
		s = opcoes.duplicate()
		s.shuffle()
		if s.size() > 1 and _sacos.has(nome + "!") and s.back() == _sacos[nome + "!"]: s.reverse()
	var x: Variant = s.pop_back()
	_sacos[nome] = s
	_sacos[nome + "!"] = x
	return x

func _fase_da_vez() -> int:
	if camp: return camp.atual().fase
	return fase if fase < Fases.TABELA.size() else int(_sortear("fase", range(Fases.TABELA.size())))

## Um so controle: J1 contra o robo, J2 em dupla
func _controle(j: int) -> int:
	var ctl := Input.get_connected_joypads()
	if online: return ctl[0] if j == eu and not ctl.is_empty() else -1
	if ctl.size() >= 2: return ctl[j]
	return ctl[0] if ctl.size() == 1 and j == (0 if contra_robo else 1) else -1

func _botao(j: int, acao: int) -> String:
	var q := 0 if online else j
	return Controles.nome_botao(Controles.botoes[q][acao]) if _controle(j) >= 0 else Controles.nome_tecla(Controles.teclas[q][acao])

## START e SELECT pausam, menos se o jogador deu outra funcao a eles
func _pausar_no_controle(b: int) -> void:
	if not estado in [CONTAGEM, LUTA]: return
	if pausa and b == JOY_BUTTON_Y: _ir_menu()
	elif pausa and b == JOY_BUTTON_X and modo_treino == "livre": _abrir_garagem()
	elif b in [JOY_BUTTON_START, JOY_BUTTON_BACK] and not Controles.botoes[0].has(b) and (online or not Controles.botoes[1].has(b)): pausa = not pausa

func _input(ev: InputEvent) -> void:
	if ouvindo:
		_ouvir(ev)
		return
	if ev is InputEventMouse: _mexer_mouse(ev)
	if ev is InputEventJoypadButton and ev.pressed: _pausar_no_controle(ev.button_index)
	if ev is InputEventJoypadButton and ev.pressed and estado in [CONTROLES, OPCOES, ONLINE, CODIGO, ESPERA, AJUDA, NOMES, TREINO, CAMPEONATO, LOJA]:
		var m := {JOY_BUTTON_DPAD_LEFT: S.ESQ, JOY_BUTTON_DPAD_RIGHT: S.DIR, JOY_BUTTON_DPAD_UP: S.CIMA, JOY_BUTTON_DPAD_DOWN: S.BAIXO, JOY_BUTTON_A: S.PULO}
		menu_novo |= m.get(ev.button_index, 0)
		if ev.button_index == JOY_BUTTON_B: _ir_menu()
	if not (ev is InputEventKey) or not ev.pressed or ev.echo: return
	menu_novo |= MENU_TECLAS.get(ev.physical_keycode, 0)
	if estado == CODIGO:
		var letra := char(ev.unicode).to_upper() if ev.unicode > 0 else ""
		if ev.physical_keycode == KEY_BACKSPACE: codigo = codigo.left(-1)
		elif letra.length() == 1 and letra >= "A" and letra <= "Z" and codigo.length() < 5: codigo += letra
	elif estado == NOMES:
		var k := "nome%d" % (lin + 1)
		var letra := char(ev.unicode).to_upper() if ev.unicode > 31 else ""
		if ev.physical_keycode == KEY_BACKSPACE: Opcoes.v[k] = Opcoes.v[k].left(-1)
		elif letra.length() == 1 and Letras.tem(letra) and Opcoes.v[k].length() < Opcoes.NOME_MAX: Opcoes.v[k] += letra
	if ev.physical_keycode == KEY_ESCAPE:
		if estado in [CONTAGEM, LUTA]: pausa = not pausa
		elif estado == GARAGEM and montando == 2: _abrir_loja(Loja.TROCAR)
		elif estado != MENU: _ir_menu()
	elif ev.physical_keycode == KEY_BACKSPACE and pausa: _ir_menu()
	elif ev.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and pausa and modo_treino == "livre":
		menu_novo = 0
		_abrir_garagem()

func _ouvir(ev: InputEvent) -> void:
	var j := col / 2
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_ESCAPE:
			ouvindo = false
			return
		if col % 2 == 0 and ev.physical_keycode != 0:
			Controles.mudar_tecla(j, lin, ev.physical_keycode)
			_gravou()
	elif col % 2 == 1 and ev is InputEventJoypadButton and ev.pressed:
		Controles.mudar_botao(j, lin, ev.button_index)
		_gravou()
	elif col % 2 == 1 and ev is InputEventJoypadMotion:
		# exige soltar antes, para um gatilho ja apertado nao valer
		if absf(ev.axis_value) > .7:
			Controles.mudar_botao(j, lin, 100 + ev.axis * 2 + int(ev.axis_value > 0))
			_gravou()

func _gravou() -> void:
	ouvindo = false
	Controles.salvar()
	som.tocar("ok")

func _ir_menu() -> void:
	if estado == NOMES: _gravar_nomes()
	_desligar()
	pausa = false
	treino = null
	modo_treino = ""
	camp = null
	montando = 0
	estado = MENU

func _physics_process(_d: float) -> void:
	t += 1
	_rede()
	var c := [_ler(0), _ler(1)]
	var novo := [c[0] & ~ant[0], c[1] & ~ant[1]]
	ant = c
	var geral: int = novo[0] | novo[1] | menu_novo
	if online: novo[eu] |= menu_novo
	elif contra_robo: novo[0] |= menu_novo
	var fixo := menu_novo
	menu_novo = 0
	if not pausa or online:
		match estado:
			MENU: _menu(geral)
			FASE: _escolher_fase(geral)
			CONTROLES: _controles(fixo)
			OPCOES: _opcoes(geral)
			AJUDA: _ajuda(geral)
			ONLINE: _online(geral)
			CODIGO:
				if fixo & S.PULO and codigo.length() == 5: _entrar_sala(codigo)
			ESPERA: _espera(geral)
			NOMES: _nomes(fixo)
			TREINO: _menu_treino(geral)
			CAMPEONATO: _campeonato(geral)
			LOJA: _loja(geral)
			GARAGEM: _garagem(novo)
			CONTAGEM:
				relogio -= 1
				if relogio % 60 == 0: som.tocar("ok" if relogio == 0 else "bipe")
				for v in _ativas(): v.atualizar([])
				if relogio <= 0: estado = LUTA
			LUTA when treino: _treinar(c[0], fixo)
			LUTA, FIM_ROUND: _luta(c, novo)
			FIM_PARTIDA:
				if geral & (S.PULO | S.TIRO[0]):
					if online: _pedir_revanche()
					elif camp: _voltar_do_premio()
					else: _ir_menu()
	_ambiente()
	DesenhoMecha.cores = [_cor(0), _cor(1)]
	for k in 2: caixas[k].visible = estado in [CONTAGEM, LUTA, FIM_ROUND, FIM_PARTIDA] and (not _inteira() or k == eu)
	lupa.visible = estado == AJUDA and lin == 0 or estado == LOJA
	lupa.position = Loja.PES if estado == LOJA else Ajuda.PES
	lupa.scale = Vector2.ONE * (Loja.ZOOM if estado == LOJA else Ajuda.ZOOM)
	lupa.queue_redraw()
	lupa_rival.visible = estado == LOJA
	lupa_rival.queue_redraw()
	topo.queue_redraw()
	# na luta, o ponteiro vira a mira desenhada pelo jogo
	var modo := Input.MOUSE_MODE_HIDDEN if _mirando() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != modo: Input.mouse_mode = modo

func _mirando() -> bool:
	return mouse and not pausa and estado in [CONTAGEM, LUTA, FIM_ROUND]

func _ajuda(n: int) -> void:
	var d := int(n & (S.DIR | S.PULO | S.TIRO[0]) != 0) - int(n & S.ESQ != 0)
	if d == 0: return
	som.tocar("menu")
	if n & (S.PULO | S.TIRO[0]) and lin == Ajuda.PAGINAS - 1: _ir_menu()
	else: lin = posmod(lin + d, Ajuda.PAGINAS)

func _ambiente() -> void:
	var em_luta := estado in [CONTAGEM, LUTA, FIM_ROUND, FIM_PARTIDA]
	if em_luta or (estado == GARAGEM and ajuste): som.musica(musica_luta)
	else: som.musica("menu")
	som.baixa = pausa and not online or estado in [GARAGEM, FIM_PARTIDA] and ajuste
	for j in 2: som.jato[j] = estado == LUTA and (online or not pausa) and sim.corpo(j).jato

func _menu(n: int) -> void:
	if n & (S.CIMA | S.BAIXO):
		opcao = posmod(opcao + (1 if n & S.BAIXO else -1), itens.size())
		som.tocar("menu")
	if n & (S.PULO | S.TIRO[0]):
		som.tocar("ok")
		var item: String = itens[opcao]
		match item:
			"controles":
				estado = CONTROLES
				lin = 0
				col = 0
			"opcoes":
				estado = OPCOES
				lin = 0
			"ajuda":
				estado = AJUDA
				lin = 0
			"online":
				estado = ONLINE
				lin = 0
				if Opcoes.v.nome1 == "" and not perguntou.has(item): _pedir_nomes(item)
			"nomes": _pedir_nomes("")
			"treino":
				estado = TREINO
				lin = 0
			"campeonato":
				camp = Campeonato.carregar()
				estado = CAMPEONATO
				lin = 0
				apagar = false
			"sair": get_tree().quit()
			_:
				_preparar(item == "robo")
				cor_robo = randi() % 4
				estado = FASE
				if item == "dois" and (Opcoes.v.nome1 == "" or Opcoes.v.nome2 == "") and not perguntou.has(item): _pedir_nomes(item)

func _preparar(sozinho: bool) -> void:
	# o jogador 2 nao herda a montagem que o robo sorteou
	if contra_robo and not sozinho: montagem[1] = montagem_j2.duplicate()
	elif not contra_robo and sozinho: montagem_j2 = montagem[1].duplicate()
	contra_robo = sozinho
	_zerar()

# ---------- campeonato: lista de rivais > garagem (so no comeco) > loja > luta > premio > loja

func _opcoes_campeonato() -> Array:
	if not Campeonato.existe(): return ["COMEÇAR", "VOLTAR"]
	var novo := "APAGAR TUDO E RECOMEÇAR? ENTER: SIM" if apagar else "NOVO CAMPEONATO"
	return [novo, "VOLTAR"] if camp.campeao() else ["CONTINUAR", novo, "VOLTAR"]

func _campeonato(n: int) -> void:
	var op := _opcoes_campeonato()
	if n & (S.CIMA | S.BAIXO):
		lin = posmod(lin + (1 if n & S.BAIXO else -1), op.size())
		apagar = false
		som.tocar("menu")
	if not n & (S.PULO | S.TIRO[0]): return
	som.tocar("ok")
	if lin == op.size() - 1:
		_ir_menu()
		return
	if op[lin] == "NOVO CAMPEONATO":
		apagar = true
		return
	apagar = false
	if op[lin] == "CONTINUAR": _abrir_loja()
	else:
		camp = Campeonato.new()
		camp.salvar()
		_montar_robo(1)

## Escolher o robo fora da luta: antes da primeira loja ou pelo TROCAR ROBO
func _montar_robo(de_onde: int) -> void:
	_preparar(true)
	montagem[0] = camp.montagem.duplicate()
	cor_robo = camp.atual().cor
	cursor[0] = 4
	montando = de_onde
	_abrir_garagem()

func _abrir_loja(onde := 0) -> void:
	estado = LOJA
	montando = 0
	lin = onde
	recado = 0
	_preparar(true)
	cor_robo = camp.atual().cor

## Tres pecas de cada lado; embaixo, TROCAR ROBO na esquerda e LUTAR na direita
func _loja(n: int) -> void:
	recado = maxi(0, recado - 1)
	var antes := lin
	var lado := int(lin >= 3 and lin != Loja.TROCAR)
	var linha := 3 if lin >= Loja.LUTAR else lin % 3
	if n & (S.ESQ | S.DIR): lado = 1 - lado
	if n & S.BAIXO: linha = (linha + 1) % 4
	if n & S.CIMA: linha = (linha + 3) % 4
	lin = lado * 3 + linha if linha < 3 else (Loja.LUTAR if lado else Loja.TROCAR)
	if lin != antes:
		recado = 0
		som.tocar("menu")
	if not n & (S.PULO | S.TIRO[0]): return
	if lin == Loja.LUTAR: _lutar_campeonato()
	elif lin == Loja.TROCAR: _montar_robo(2)
	elif camp.comprar(lin): som.tocar("pegou")
	else:
		recado = 50 if camp.preco(lin) >= 0 else 0
		som.tocar("vazio")

func _lutar_campeonato() -> void:
	_preparar(true)
	montagem = [camp.montagem.duplicate(), camp.atual().montagem.duplicate()]
	cor_robo = camp.atual().cor
	robo = Robo.new(randi(), camp.atual().nivel)
	camp.comecar_luta()
	som.tocar("ok")
	_comecar()

func _voltar_do_premio() -> void:
	som.tocar("ok")
	if camp.campeao():
		estado = CAMPEONATO
		lin = 0
		apagar = false
	else: _abrir_loja()

func _melhorias(j: int) -> Array:
	if camp == null: return []
	return camp.mel if j == 0 else camp.atual().mel

func _menu_treino(n: int) -> void:
	if n & S.CIMA: lin = posmod(lin - 1, 3)
	if n & S.BAIXO: lin = posmod(lin + 1, 3)
	if n & 12: som.tocar("menu")
	if not n & (S.PULO | S.TIRO[0]): return
	som.tocar("ok")
	if lin == 2:
		_ir_menu()
		return
	_preparar(true)
	modo_treino = ["aprender", "livre"][lin]
	if lin == 0: _abrir_treino()
	else: _abrir_garagem()

func _abrir_treino() -> void:
	musica_luta = _sortear("musica", Som.DE_LUTA)
	treino = Treino.new(Treino.MONTAGEM if modo_treino == "aprender" else montagem[0], modo_treino == "livre")
	sim = treino.sim
	_por_vistas()
	estado = LUTA

func _treinar(c: int, fixo: int) -> void:
	# ENTER pula o passo; PULO nao pode, porque faz parte da licao
	if fixo & S.PULO: treino.pular()
	var antes := treino.festa
	treino.passo(c)
	if treino.festa > antes: som.tocar("pegou")
	if treino.terminou:
		treino.terminou = false
		modo_treino = "livre"
		Opcoes.v.treinou = true
		Opcoes.salvar()
		som.tocar("ok")
	som.eventos(sim.eventos)
	_sentir(sim.eventos)
	for v in _ativas(): v.atualizar(sim.eventos)

func _desenhar_menu_treino() -> void:
	_fundo("ind", .6)
	_txt("TREINO", 320, 40, Color("ffd24a"), 3)
	for i in 3:
		var y := 130 + i * 46
		var sel := i == lin
		if sel: topo.draw_rect(Rect2(130, y - 10, 380, 36), Color(1, .82, .29, .14))
		_txt(["APRENDER A JOGAR", "TESTAR ARMAS E ROBÔS", "VOLTAR"][i], 320, y if i < 2 else y + 5, Color("ffef9a") if sel else Color("c9d2d9"))
		_txt(["%d PASSOS CURTOS, COM UM ALVO QUE NÃO ATIRA" % Treino.PASSOS.size(), "MONTE NA GARAGEM E ATIRE À VONTADE", ""][i], 320, y + 13, Color("8a8fa8"))
	_txt("CIMA/BAIXO: ESCOLHER   ENTER: CONFIRMAR   ESC: VOLTAR", 320, 336)

func _desenhar_treino() -> void:
	if treino.livre:
		topo.draw_rect(Rect2(150, 2, 340, 28), Color(.03, .03, .08, .75))
		_txt("TREINO COMPLETO! AGORA É SÓ PRATICAR" if treino.atual > 0 else "TESTE DE ARMAS", 320, 7, Color("ffd24a"))
		_txt("ESC: TROCAR ARMAS OU SAIR", 320, 19, Color("c9d2d9"))
		return
	var p: Array = Treino.PASSOS[treino.atual]
	topo.draw_rect(Rect2(90, 2, 460, 64), Color(.03, .03, .08, .8))
	topo.draw_rect(Rect2(90, 2, 460, 64), Color(1, .82, .29, .5), false, 1)
	for k in Treino.PASSOS.size():
		topo.draw_rect(Rect2(320 - Treino.PASSOS.size() * 5 + k * 10, 60, 7, 3), Color("7dffd0") if k < treino.atual else (Color("ffd24a") if k == treino.atual else Color("474d5c")))
	if treino.festa > 0:
		_txt("MUITO BEM!", 320, 24, Color("7dffd0"), 2)
		return
	_txt(p[1], 320, 10, Color("ffd24a"), 2)
	var frase: String = p[2]
	for i in range(Controles.ACOES.size() - 1, -1, -1): frase = frase.replace("{%d}" % i, _botao(0, i))
	_txt(frase, 320, 33)
	_txt(p[3], 320, 46, Color("8a8fa8"))
	_txt("ENTER: PULAR ESTE PASSO", 320, 71, Color("8a8fa8"))

## So divide a tela quando ha duas pessoas neste computador
func _inteira() -> bool:
	return online or contra_robo

## So as vistas que aparecem: na tela inteira, a do rival fica desligada
func _ativas() -> Array[Vista]:
	return [vistas[eu]] if _inteira() else vistas

## Tela de nomes. `d` diz para onde ir depois: "dois", "online", "convite" ou "" (menu)
func _pedir_nomes(d: String) -> void:
	depois = d
	perguntou[d] = true
	lin = 0
	estado = NOMES

func _gravar_nomes() -> void:
	for k in ["nome1", "nome2"]: Opcoes.v[k] = Opcoes.limpar_nome(Opcoes.v[k])
	Opcoes.salvar()

## So setas e ENTER: as outras teclas escrevem
func _nomes(n: int) -> void:
	var total := 1 if depois in ["online", "convite"] else 2
	if n & (S.CIMA | S.BAIXO):
		lin = posmod(lin + 1, total)
		som.tocar("menu")
	if not n & S.PULO: return
	som.tocar("ok")
	if lin < total - 1:
		lin += 1
		return
	_gravar_nomes()
	lin = 0
	match depois:
		"dois": estado = FASE
		"online": estado = ONLINE
		"convite": _entrar_sala(codigo)
		_: estado = MENU

## Paleta de cada jogador. Os dois nunca ficam iguais: quem muda e o outro, nunca voce.
## Online cada computador resolve sozinho, porque a cor nao faz parte da luta.
func _cor(j: int) -> int:
	var minha: int = Opcoes.v.cor1
	if j == eu: return minha
	var dele: int = cor_rival if online else (cor_robo if contra_robo else Opcoes.v.cor2)
	return dele if dele != minha else (dele + 1) % 4

func _cor_txt(j: int) -> Color:
	return COR_TXT[_cor(j)]

func _online(n: int) -> void:
	if n & S.CIMA: lin = posmod(lin - 1, 4)
	if n & S.BAIXO: lin = posmod(lin + 1, 4)
	if n & 12: som.tocar("menu")
	if not n & (S.PULO | S.TIRO[0]): return
	som.tocar("ok")
	aviso = ""
	match lin:
		0:
			amigo = false
			codigo = ""
			estado = ESPERA
			rede.procurar(_versao())
		1:
			amigo = true
			codigo = ""
			for i in 5: codigo += "ABCDEFGHJKLMNPQRSTUVWXYZ"[randi() % 24]
			estado = ESPERA
			rede.criar(codigo)
			rede.copiar(codigo)
		2:
			codigo = ""
			estado = CODIGO
		3: _ir_menu()

func _entrar_sala(c: String) -> void:
	som.tocar("ok")
	amigo = true
	codigo = c
	aviso = ""
	estado = ESPERA
	rede.entrar(c)

func _espera(n: int) -> void:
	if not n & (S.PULO | S.TIRO[0]): return
	if aviso != "":
		estado = ONLINE
		lin = 0
	elif amigo and rede.estado == "esperando": rede.copiar(codigo)

func _versao() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))

## Volta tudo ao normal: serve para sair, para a queda e para trocar de rival
func _desligar() -> void:
	if online:
		var minha: Array = montagem[eu]
		montagem = guardada[0]
		contra_robo = guardada[1]
		fase = guardada[2]
		montagem[0] = minha
		online = false
		eu = 0
		duelo = null
		prontos.clear()
		pronto = [false, false]
		cursor = [4, 4]
		pausa = false
		ajuste = false
	if rede and rede.estado != "parado": rede.fechar()

func _cair(motivo: String) -> void:
	_desligar()
	aviso = motivo
	estado = ESPERA
	som.tocar("vazio")

func _rede() -> void:
	if rede == null or rede.estado == "parado" and estado != ESPERA: return
	rede.atualizar()
	if rede.estado == "erro":
		_cair({"sem_sala": "ESSA SALA NÃO EXISTE MAIS", "cheia": "ESSA SALA JÁ ESTÁ CHEIA", "falhou": "NÃO DEU PARA LIGAR OS DOIS COMPUTADORES", "ocupado": "CÓDIGO JÁ EM USO, TENTE DE NOVO"}.get(rede.erro, "SEM CONEXÃO COM O SERVIÇO DE SALAS"))
		return
	if rede.estado == "ligado" and not online and estado == ESPERA and aviso == "": _ligou()
	for m in rede.recebidas.duplicate():
		if not online: break
		if not m is String or m == "": continue
		if m[0] == "b":
			if duelo: duelo.receber(m)
		elif m[0] == "{":
			var d = JSON.parse_string(m)
			if d is Dictionary: _mensagem(d)
	if online and rede.estado == "caiu": _cair("O RIVAL SAIU OU A CONEXÃO CAIU")
	elif online and duelo:
		if duelo.diferente: _cair("AS DUAS LUTAS FICARAM DIFERENTES")
		# continua mandando depois do fim, ate o rival ter todos os botoes
		else: rede.rapido(duelo.pacote())

func _ligou() -> void:
	online = true
	eu = rede.lado
	guardada = [montagem.duplicate(true), contra_robo, fase]
	contra_robo = false
	var minha: Array = montagem[0].duplicate()
	montagem = [["rifle", "espada", "misseis", "minas", "padrao"], ["rifle", "espada", "misseis", "minas", "padrao"]]
	montagem[eu] = minha
	duelo = null
	rodada = 0
	nome_rival = ""
	prontos.clear()
	revanche = [false, false]
	_zerar()
	som.tocar("pegou")
	rede.enviar({"t": "ola", "v": _versao(), "n": Opcoes.v.nome1, "c": Opcoes.v.cor1})

func _zerar() -> void:
	placar = [0, 0]
	round_n = 1
	ajuste = false

func _pedir_revanche() -> void:
	if revanche[eu]: return
	revanche[eu] = true
	som.tocar("ok")
	rede.enviar({"t": "revanche"})
	_ver_revanche()

func _ver_revanche() -> void:
	if estado != FIM_PARTIDA or not (revanche[0] and revanche[1]): return
	revanche = [false, false]
	_zerar()
	_abrir_garagem()

## O que vem do outro computador nunca e aceito sem conferir
func _mensagem(d: Dictionary) -> void:
	if d.has("c"): cor_rival = clampi(_num(d, "c"), 0, 3)
	match str(d.get("t", "")):
		"ola":
			nome_rival = Opcoes.limpar_nome(d.get("n"))
			if str(d.get("v", "")) != _versao(): _cair("VERSÕES DIFERENTES: OS DOIS DEVEM RECARREGAR A PÁGINA")
			elif estado != ESPERA: return
			elif not amigo:
				fase = Fases.TABELA.size()
				_abrir_garagem()
			elif eu == 0: estado = FASE
		"fase":
			if eu == 1 and estado == ESPERA:
				fase = clampi(_num(d, "f"), 0, Fases.TABELA.size())
				_abrir_garagem()
		"pronto":
			var r := _num(d, "r")
			if r < rodada or r > rodada + 1: return
			if _montagem_boa(d.get("m")): prontos[r] = d.m
			else: _cair("O RIVAL MANDOU UMA MONTAGEM INVÁLIDA")
		"inicio":
			if eu == 1 and estado == GARAGEM and pronto[1] and _num(d, "r") == rodada and prontos.has(rodada):
				_comecar_online(clampi(_num(d, "f"), 0, Fases.TABELA.size() - 1), _num(d, "s") & 0xffffff, _num(d, "p") != 0)
		"revanche":
			revanche[1 - eu] = true
			_ver_revanche()

func _num(d: Dictionary, k: String) -> int:
	var v = d.get(k)
	return int(v) if v is float or v is int else -1

func _montagem_boa(m) -> bool:
	if not m is Array or m.size() != 5: return false
	for s in 5:
		if not m[s] is String or not m[s] in Armas.opcoes(s): return false
	return Armas.valida(m)

func _desenhar_online() -> void:
	_fundo("city", .6)
	_txt("JOGAR ONLINE", 320, 40, Color("ffd24a"), 3)
	if estado == ONLINE:
		for i in 4:
			var y := 120 + i * 40
			var sel := i == lin
			if sel: topo.draw_rect(Rect2(130, y - 10, 380, 36), Color(1, .82, .29, .14))
			_txt(["PROCURAR ADVERSÁRIO", "CRIAR SALA PARA UM AMIGO", "ENTRAR COM CÓDIGO", "VOLTAR"][i], 320, y if i < 3 else y + 5, Color("ffef9a") if sel else Color("c9d2d9"))
			_txt(["LUTA COM QUEM TAMBÉM ESTIVER PROCURANDO", "GERA UM LINK PARA VOCÊ MANDAR", "DIGITE AS 5 LETRAS DA SALA", ""][i], 320, y + 13, Color("8a8fa8"))
		_txt("CIMA/BAIXO: ESCOLHER   ENTER: CONFIRMAR   ESC: VOLTAR", 320, 336)
		return
	var pontos := ".".repeat(t / 20 % 4)
	if estado == CODIGO:
		_txt("DIGITE O CÓDIGO DA SALA", 320, 120)
		_txt(codigo + "-".repeat(5 - codigo.length()), 320, 160, Color("ffef9a"), 5)
		_txt("ENTER: ENTRAR   ESC: VOLTAR", 320, 336)
	elif aviso != "":
		_txt(aviso, 320, 160, Color("ff8a70"))
		_txt("ENTER: CONTINUAR   ESC: MENU", 320, 336)
	else:
		if online: _txt(("O RIVAL ESTÁ ESCOLHENDO A FASE" if amigo and eu == 1 else "RIVAL ENCONTRADO" + (": " + nome_rival if nome_rival != "" else "")) + pontos, 320, 160, Color("7dffd0"))
		elif rede.estado == "ligando": _txt("LIGANDO OS DOIS COMPUTADORES" + pontos, 320, 160, Color("7dffd0"))
		elif not amigo:
			_txt("PROCURANDO ADVERSÁRIO" + pontos, 320, 140, Color("7dffd0"))
			_txt("PODE TROCAR DE ABA: O TÍTULO DESTA PÁGINA", 320, 190, Color("c9d2d9"))
			_txt("AVISA QUANDO ALGUÉM CHEGAR", 320, 204, Color("c9d2d9"))
			_txt("NINGUÉM APARECEU? CRIE UMA SALA E CHAME UM AMIGO", 320, 236, Color("8a8fa8"))
		elif rede.estado == "esperando":
			_txt("CÓDIGO DA SALA", 320, 100)
			_txt(codigo, 320, 122, Color("ffef9a"), 5)
			_txt("LINK COPIADO! COLE NA CONVERSA COM SEU AMIGO" if rede.copiado else "ENTER: COPIAR O LINK DO CONVITE", 320, 186, Color("7dffd0"))
			_txt("ESPERANDO SEU AMIGO" + pontos, 320, 220)
			_txt("PODE TROCAR DE ABA, MAS NÃO FECHE ESTA", 320, 240, Color("8a8fa8"))
		else: _txt("ENTRANDO NA SALA" + pontos if lin != 1 else "CRIANDO A SALA" + pontos, 320, 160, Color("7dffd0"))
		_txt("ESC: CANCELAR", 320, 336)

func _desenhar_sinal() -> void:
	_txt("%d MS" % rede.ms, 634, 6, Color("7dffd0") if rede.ms < 100 else (Color("ffd24a") if rede.ms < 200 else Color("ff6a4a")), 1, 2)
	if estado == LUTA and duelo.esperando > 20: _txt("ESPERANDO O RIVAL...", 320, 110, Color("ffd24a"), 2)

func _escolher_fase(n: int) -> void:
	var total := Fases.TABELA.size() + 1
	if n & (S.ESQ | S.DIR):
		fase = posmod(fase + (1 if n & S.DIR else -1), total)
		som.tocar("menu")
	if contra_robo and n & (S.CIMA | S.BAIXO):
		Opcoes.v.dificuldade = posmod(Opcoes.v.dificuldade + (1 if n & S.CIMA else -1), 3)
		Opcoes.salvar()
		som.tocar("menu")
	if n & (S.PULO | S.TIRO[0]):
		if contra_robo: robo = Robo.new(randi(), Opcoes.v.dificuldade)
		if online: rede.enviar({"t": "fase", "f": fase})
		_abrir_garagem()

func _controles(n: int) -> void:
	if ouvindo: return
	if n & S.CIMA: lin = posmod(lin - 1, 14)
	if n & S.BAIXO: lin = posmod(lin + 1, 14)
	if n & S.ESQ: col = posmod(col - 1, 4)
	if n & S.DIR: col = posmod(col + 1, 4)
	if n & 15: som.tocar("menu")
	if n & S.PULO:
		if lin < 12: ouvindo = true
		elif lin == 12:
			Controles.restaurar()
			Controles.salvar()
			som.tocar("ok")
		else: _ir_menu()

func _opcoes(n: int) -> void:
	var chaves: Array = Opcoes.PADRAO.keys()
	if n & S.CIMA: lin = posmod(lin - 1, 7)
	if n & S.BAIXO: lin = posmod(lin + 1, 7)
	var d := int(n & S.DIR != 0) - int(n & S.ESQ != 0)
	var ok := n & (S.PULO | S.TIRO[0])
	if lin == 6:
		if ok: _ir_menu()
	elif d != 0 or (ok and not Opcoes.v[chaves[lin]] is int):
		Opcoes.mudar(chaves[lin], d)
		Opcoes.aplicar()
		Opcoes.salvar()
		if chaves[lin] == "vibracao": _vibrar(0, .5, .8, .25)
	if n: som.tocar("golpe" if d and lin == 1 else "menu")

func _vibrar(j: int, fraco: float, forte: float, dur: float) -> void:
	var d := _controle(j)
	if d >= 0 and Opcoes.v.vibracao: Input.start_joy_vibration(d, fraco, forte, dur)

## Vibra o controle de quem esta perto de cada acontecimento
func _sentir(lista: Array) -> void:
	const FORCA := {"golpe": [.6, .9, .2], "braco": [.8, 1.0, .35], "destruido": [1.0, 1.0, .6], "explosao": [.5, .6, .2], "acerto": [.3, .15, .08], "pouso": [.2, .3, .08], "bloqueio": [.4, .1, .08], "prendeu": [.5, .5, .15], "pulso": [.6, .8, .2], "enroscou": [.4, .2, .15]}
	for j in 2:
		var b := sim.corpo(j)
		var melhor := [0.0, 0.0, 0.0]
		for ev in lista:
			var f: Array = FORCA.get(ev[0], [])
			if ev[0] == "tiro": f = {"canhao": [.5, 1.0, .22], "escopeta": [.4, .7, .14], "morteiro": [.3, .5, .12], "rifle": [.2, 0.0, .05], "casco_tanque": [.4, .3, .1], "casco_esfera": [.3, .1, .07], "laser": [.8, .4, .22], "chamas": [.25, .1, .12]}.get(ev[3], [])
			if f.is_empty() or absi(ev[1] - b.x) > 45 * S.U or absi(ev[2] - b.y + b.alt / 2) > 55 * S.U: continue
			for k in 3: melhor[k] = maxf(melhor[k], f[k])
		if melhor[2] > 0: _vibrar(j, melhor[0], melhor[1], melhor[2])

func _abrir_garagem() -> void:
	som.tocar("ok")
	estado = GARAGEM
	pausa = false
	rodada += 1
	pronto = [false, false]
	anterior = montagem.duplicate(true)
	if contra_robo:
		if camp: montagem[1] = camp.atual().montagem.duplicate()
		else: montagem[1] = robo.trocar(montagem[1], montagem[0]) if ajuste else robo.montar()
		pronto[1] = true

func _garagem(novo: Array) -> void:
	for j in 2:
		if j == 1 and contra_robo or online and j != eu: continue
		var n: int = novo[j]
		if n & (S.PULO | S.TIRO[0]):
			if pronto[j]: pronto[j] = online   # online nao volta atras: o rival ja sabe
			elif Armas.valida(montagem[j]):
				pronto[j] = true
				if online: rede.enviar({"t": "pronto", "r": rodada, "m": montagem[j], "c": Opcoes.v.cor1})
			som.tocar("ok" if pronto[j] else "vazio")
		if pronto[j]: continue
		if n & S.CIMA: cursor[j] = LINHAS[posmod(LINHAS.find(cursor[j]) - 1, 6)]
		if n & S.BAIXO: cursor[j] = LINHAS[posmod(LINHAS.find(cursor[j]) + 1, 6)]
		var d := int(n & S.DIR != 0) - int(n & S.ESQ != 0)
		if d and cursor[j] == 5: _mudar_cor(j, d)
		elif d:
			var s: int = cursor[j]
			var o := Armas.opcoes(s)
			var id: String = o[posmod(o.find(montagem[j][s]) + d, o.size())]
			if ajuste: montagem[j] = anterior[j].duplicate()
			montagem[j][s] = id
		if n & 15: som.tocar("menu")
	if online:
		pronto[1 - eu] = prontos.has(rodada)
		# quem criou a sala sorteia e da a largada; o outro comeca ao receber
		if eu == 0 and pronto[0] and pronto[1]:
			var f := _fase_da_vez()
			var semente := randi() & 0xffffff
			rede.enviar({"t": "inicio", "r": rodada, "f": f, "s": semente, "p": int(Opcoes.v.perigos), "m": montagem[0]})
			_comecar_online(f, semente, Opcoes.v.perigos)
	elif pronto[0] and pronto[1]: _comecar()

func _mudar_cor(j: int, d: int) -> void:
	var k := "cor2" if j == 1 and not online else "cor1"
	var nova := posmod(_cor(j) + d, 4)
	# dois no mesmo computador: pula a cor que o outro ja usa
	if not _inteira() and nova == _cor(1 - j): nova = posmod(nova + d, 4)
	Opcoes.v[k] = nova
	Opcoes.salvar()

func _comecar() -> void:
	if modo_treino == "livre":
		_abrir_treino()
		return
	if camp:
		camp.montagem = montagem[0].duplicate()
		camp.salvar()
	if montando:
		_abrir_loja(Loja.LUTAR if montando == 2 else 0)
		return
	_abrir_luta(_fase_da_vez(), randi() & 0xffffff, Opcoes.v.perigos)

## Os perigos seguem a escolha de quem criou a sala
func _comecar_online(f: int, semente: int, perigos: bool) -> void:
	montagem[1 - eu] = prontos[rodada]
	prontos.clear()
	revanche = [false, false]
	_abrir_luta(f, semente, perigos)
	duelo = Duelo.new(sim, eu, rodada)

func _abrir_luta(f: int, semente: int, perigos: bool) -> void:
	fase_atual = f
	musica_luta = _sortear("musica", Som.DE_LUTA)
	sim = S.new(montagem[0], montagem[1], semente, fase_atual, perigos, [_melhorias(0), _melhorias(1)])
	_por_vistas()
	estado = CONTAGEM
	relogio = 180
	som.tocar("bipe")

## Os perigos soam o tempo todo: so conta o que acontece perto de quem joga aqui
func _da_para_ouvir(ev: Array) -> bool:
	if not ev[0].begins_with("perigo_"): return true
	for v in _ativas():
		var b := sim.corpo(v.eu)
		if absi(ev[2] - b.y) < 170 * S.U and (ev[3] == "trem" or absi(ev[1] - b.x) < 340 * S.U): return true
	return false

func _por_vistas() -> void:
	mouse_arma = 1
	for v in vistas: v.mouse = false
	for i in 2:
		var alt := 360 if _inteira() else 179
		caixas[i].position.y = 0 if _inteira() else i * 181
		caixas[i].size = Vector2(640, alt)
		caixas[i].get_child(0).size = Vector2i(640, alt)
		vistas[i].tela.y = 360 if _inteira() else 180
	for v in _ativas():
		v.rotulo = _botao(v.eu, 10)
		v.rotulo_esp = _botao(v.eu, 11)
		v.nomes = [_nome(0), _nome(1)]
		v.cor_nome = [_cor_txt(0), _cor_txt(1)]
		v.iniciar(sim)

func _luta(c: Array, novo: Array) -> void:
	if estado == LUTA:
		var r := -1
		if online:
			duelo.passo(0 if pausa else c[eu])
			r = duelo.fim()
			sim.eventos = duelo.eventos
		else:
			sim.passo(c[0], robo.pensar(sim, 1) if contra_robo and auto[1] < 0 else c[1])
			r = sim.resultado()
		if r >= 0:
			ultimo = r
			if r < 2: placar[r] += 1
			# a pe, venceu sem robo: nao ha vida para contar
			if camp and r == 0: camp.venceu_round(0 if sim.a_pe(0) else int(sim.corpo(0).vida), int(sim.corpo(0).get("vida_max", 1)))
			for k in 2:
				var m: Dictionary = sim.e.pilotos[k]
				if m.vida <= 0: sim.eventos.append(["explosao", m.x, m.y - 6 * S.U, 24])
			estado = FIM_ROUND
			relogio = 200
		som.eventos(sim.eventos.filter(_da_para_ouvir))
		_sentir(sim.eventos)
		# na pausa de impacto so o tremor continua
		for v in _ativas(): v.atualizar(sim.eventos)
	else:
		# fim do round em camera lenta
		if relogio < 140 or relogio % 4 == 0:
			for v in _ativas(): v.atualizar([])
		relogio -= 1
		if relogio <= 0 or (relogio < 130 and (novo[0] | novo[1]) & S.PULO):
			if placar.max() >= 2:
				estado = FIM_PARTIDA
				if camp:
					cor_robo = camp.atual().cor
					nome_rival = camp.atual().nome
					camp.terminar(placar[0] > placar[1])
			else:
				round_n += 1
				ajuste = true
				_abrir_garagem()

func _txt(s: String, x: float, y: float, cor := Color.WHITE, esc := 1, al := 1) -> void:
	Letras.escrever(topo, s, Vector2(x, y), cor, esc, al)

func _nome(j: int) -> String:
	var meu: String = Opcoes.v.nome1
	if online:
		if j == eu: return meu if meu != "" else "VOCÊ"
		return nome_rival if not nome_rival in ["", meu] else "RIVAL"
	# depois da luta o campeonato ja aponta para o proximo: vale o nome guardado
	if j == 1 and camp: return nome_rival if estado == FIM_PARTIDA else String(camp.atual().nome)
	if j == 1 and contra_robo: return "ROBÔ" if modo_treino == "" else "ALVO"
	var n: String = Opcoes.v["nome%d" % (j + 1)]
	return n if n != "" else "JOGADOR %d" % (j + 1)

func _desenhar_nomes() -> void:
	_fundo("city", .6)
	var total := 1 if depois in ["online", "convite"] else 2
	_txt("QUEM VAI JOGAR?" if depois != "" else "NOMES", 320, 40, Color("ffd24a"), 3)
	for j in total:
		var y := 118 + j * 78 if total == 2 else 150
		if j == lin: topo.draw_rect(Rect2(130, y - 10, 380, 62), Color(1, .82, .29, .14))
		_txt("SEU NOME" if total == 1 else "JOGADOR %d" % (j + 1), 320, y, _cor_txt(j))
		var n: String = Opcoes.v["nome%d" % (j + 1)]
		var fim := "-".repeat(Opcoes.NOME_MAX - n.length())
		if j == lin and t / 20 % 2 and fim != "": fim = " " + fim.substr(1)
		_txt(n + fim, 320, y + 24, Color("ffef9a") if j == lin else Color("c9d2d9"), 3)
	_txt("ESCREVA NO TECLADO. PODE DEIXAR EM BRANCO", 320, 290, Color("8a8fa8"))
	_txt("ENTER: CONTINUAR   ESC: MENU" if total == 1 else "ENTER: CONTINUAR   SETAS: ESCOLHER   ESC: MENU", 320, 336)

func _fundo(tema := "city", escuro := .5) -> void:
	Vista.fundo(topo, tema, Vector2(t * .25, 440), Rect2(0, 0, 640, 360))
	topo.draw_rect(Rect2(0, 0, 640, 360), Color(.03, .03, .08, escuro))

## Miniatura da arena: um ponto de 3 px por bloco
func _mini(f: int) -> ImageTexture:
	if not minis.has(f):
		var img := Image.create_empty(S.LARG, S.ALT, false, Image.FORMAT_RGBA8)
		var tl := S._arena(Fases.TABELA[f])
		var tx := DesenhoMecha.tex("fases/blocos_" + Fases.TABELA[f].tema).get_image()
		for i in tl.size():
			var p := Vector2i(i % S.LARG, i / S.LARG)
			if tl[i] == 1: img.set_pixelv(p, tx.get_pixel(9, 1) if p.y > 0 and tl[i - S.LARG] != 1 else tx.get_pixel(9, 27))
			elif tl[i] == 2: img.set_pixelv(p, tx.get_pixel(5, 90))
		minis[f] = ImageTexture.create_from_image(img)
	return minis[f]

func _desenhar_fase() -> void:
	var sorteio := fase == Fases.TABELA.size()
	var f := t / 40 % Fases.TABELA.size() if sorteio else fase
	_fundo(Fases.TABELA[f].tema, .25)
	_txt("ESCOLHA A FASE", 320, 20, Color("ffd24a"), 3)
	var q := Rect2(176, 48, 288, 192)
	topo.draw_rect(q.grow(4), Color("0d0d15"))
	topo.draw_rect(q.grow(4), Color("ffd24a"), false, 1)
	topo.draw_rect(q, Color("1c1f33"))
	topo.draw_texture_rect(_mini(f), q, false)
	_txt("<", 100, 144, Color("ffef9a"), 3)
	_txt(">", 540, 144, Color("ffef9a"), 3)
	topo.draw_rect(Rect2(128, 248, 384, 42), Color(.03, .03, .08, .75))
	_txt("ALEATÓRIA" if sorteio else Fases.TABELA[f].nome, 320, 251, Color.WHITE, 2)
	_txt("UMA FASE DIFERENTE POR ROUND" if sorteio else Fases.TABELA[f].desc, 320, 269, Color("c9d2d9"))
	var perigo := Perigos.nome(f)
	if not Opcoes.v.perigos: _txt("PERIGOS DESLIGADOS NAS OPÇÕES", 320, 281, Color("8a8fa8"))
	elif sorteio: _txt("ALGUMAS TÊM PERIGO PRÓPRIO", 320, 281, Color("ff9a4c"))
	else: _txt("PERIGO: " + perigo if perigo != "" else "SEM PERIGOS, SÓ O DUELO", 320, 281, Color("ff9a4c") if perigo != "" else Color("7dffd0"))
	for k in Fases.TABELA.size() + 1: topo.draw_rect(Rect2(296 + k * 10, 296, 6, 4), Color("ffd24a") if k == fase else Color("474d5c"))
	if contra_robo:
		var d: Dictionary = Robo.NIVEIS[Opcoes.v.dificuldade]
		_txt("ROBÔ: " + d.nome, 320, 308, [Color("7dffd0"), Color("ffd24a"), Color("ff6a4a")][Opcoes.v.dificuldade], 1)
		_txt(d.desc, 320, 321, Color("c9d2d9"))
	_txt("LADOS: FASE   " + ("CIMA/BAIXO: DIFICULDADE   " if contra_robo else "") + "PULO: CONFIRMAR   ESC: VOLTAR", 320, 342)

func _desenhar_opcoes() -> void:
	_fundo("city2", .6)
	_txt("OPÇÕES", 320, 40, Color("ffd24a"), 3)
	var nomes := ["MÚSICA", "EFEITOS", "VIBRAÇÃO DO CONTROLE", "TREMOR DA TELA", "TELA CHEIA", "PERIGOS DAS FASES", "VOLTAR"]
	var chaves: Array = Opcoes.PADRAO.keys()
	for i in 7:
		var y := 110 + i * 28
		var sel := i == lin
		if sel: topo.draw_rect(Rect2(130, y - 8, 380, 23), Color(1, .82, .29, .14))
		if i == 6:
			_txt(nomes[i], 320, y, Color("ffef9a") if sel else Color("c9d2d9"))
			continue
		_txt(nomes[i], 146, y, Color.WHITE if sel else Color("c9d2d9"), 1, 0)
		var val = Opcoes.v[chaves[i]]
		if val is int:
			for k in 10: topo.draw_rect(Rect2(340 + k * 13, y - 1, 10, 9), Color("ffd24a") if k < val else Color("33364a"))
			_txt("%d" % val, 494, y, Color.WHITE, 1, 2)
		else: _txt("< %s >" % ("LIGADO" if val else "DESLIGADO"), 404, y, Color("7dffd0") if val else Color("8a8fa8"))
	_txt("CIMA/BAIXO: ESCOLHER   LADOS: MUDAR   ESC: VOLTAR", 320, 336)

func _desenhar_controles() -> void:
	_fundo("ind", .72)
	_txt("CONTROLES", 320, 12, Color("ffd24a"), 2)
	for k in 4:
		var x := 236 + k * 106
		if k % 2 == 0: _txt("JOGADOR %d" % (k / 2 + 1), x + 53, 38, COR_TXT[k / 2])
		_txt(["TECLADO", "CONTROLE"][k % 2], x, 52, Color("8a8fa8"))
	for i in 14:
		var y := 68 + i * 19 + (6 if i > 11 else 0)
		if i == lin: topo.draw_rect(Rect2(24, y - 5, 592, 17), Color(1, .82, .29, .14))
		if i > 11:
			_txt(["RESTAURAR PADRÃO", "VOLTAR"][i - 12], 320, y, Color("ffef9a") if i == lin else Color("c9d2d9"))
			continue
		_txt(Controles.ACOES[i], 34, y, Color.WHITE if i == lin else Color("c9d2d9"), 1, 0)
		for k in 4:
			var x := 236 + k * 106
			var sel: bool = i == lin and k == col
			var nome: String = Controles.nome_tecla(Controles.teclas[k / 2][i]) if k % 2 == 0 else Controles.nome_botao(Controles.botoes[k / 2][i])
			if sel: topo.draw_rect(Rect2(x - 50, y - 4, 100, 15), COR_TXT[k / 2].darkened(.45))
			if sel and ouvindo: nome = "APERTE..." if t / 15 % 2 else ""
			_txt(nome, x, y, Color("ffef9a") if sel else Color.WHITE)
	_txt(("APERTE A NOVA TECLA   ESC: CANCELAR" if col % 2 == 0 else "APERTE O BOTÃO NO CONTROLE   ESC: CANCELAR") if ouvindo else "SETAS: ESCOLHER   ENTER: MUDAR   ESC: VOLTAR", 320, 340)

func _boneco(j: int, mont: Array) -> Dictionary:
	return S._mecha(mont, 0, 0, 1 - 2 * j, j)

func _desenhar() -> void:
	match estado:
		MENU:
			_fundo()
			_txt("ARSENAL DE FERRO", 320, 40, Color("ffd24a"), 4)
			_txt("DUELO DE MECHAS", 320, 80, Color("c9d2d9"), 2)
			var tipos: Array = Chassis.TABELA.keys()
			for k in 5:
				var mont: Array = [["rifle", "espada", "misseis", ""], ["canhao", "escudo", "morteiro", ""], ["laser", "", "", "minas"], ["rifle", "chamas", "", ""], ["rifle", "espada", "", ""]][k].duplicate()
				mont.append(tipos[k])
				var b := _boneco(k % 2, mont)
				b.face = 1 if k < 3 else -1
				b.mira = 0 if k < 3 else 64
				DesenhoMecha.desenhar(topo, b, Vector2(80 + k * 120, 252), t)
				_txt(Chassis.TABELA[tipos[k]].nome, 80 + k * 120, 259, Color("c9d2d9"))
			for i in itens.size():
				var s := opcao == i
				_txt(ITENS[itens[i]], 320, 108 + i * 11, Color("ffef9a") if s else Color("8a8fa8"))
				if s: _txt(">", 242, 108 + i * 11, Color("ffef9a"))
				if itens[i] == "treino" and not Opcoes.v.treinou: _txt("< COMECE AQUI", 350, 108 + i * 11, Color("7dffd0"), 1, 0)
			for j in 2:
				var n := func(k: int) -> String: return Controles.nome_tecla(Controles.teclas[j][k])
				var x := 165 + j * 310
				_txt("JOGADOR %d" % (j + 1), x, 282, COR_TXT[j])
				_txt("MOVER: %s %s %s %s" % [n.call(2), n.call(0), n.call(3), n.call(1)] if j == 0 else "MOVER: SETAS" if Controles.teclas[1][0] == KEY_LEFT else "MOVER: %s %s" % [n.call(0), n.call(1)], x, 296)
				_txt("PULO: %s   ARMAS: %s %s %s %s" % [n.call(4), n.call(5), n.call(6), n.call(7), n.call(8)], x, 309)
				_txt("ESPECIAL: %s   TRAVAR: %s   SAIR: %s" % [n.call(11), n.call(9), n.call(10)], x, 322)
			_txt("SETAS E ENTER TAMBÉM FUNCIONAM NOS MENUS", 320, 342, Color("8a8fa8"))
			_txt("V" + str(ProjectSettings.get_setting("application/config/version")), 634, 346, Color("8a8fa8"), 1, 2)
		FASE: _desenhar_fase()
		CONTROLES: _desenhar_controles()
		OPCOES: _desenhar_opcoes()
		AJUDA:
			_fundo("ind", .78)
			Ajuda.desenhar(topo, lin, t)
		ONLINE, CODIGO, ESPERA: _desenhar_online()
		NOMES: _desenhar_nomes()
		TREINO: _desenhar_menu_treino()
		CAMPEONATO:
			_fundo("city2", .6)
			Loja.lista(topo, camp, _opcoes_campeonato(), lin, COR_TXT)
		LOJA:
			_fundo("ind", .55)
			Loja.loja(topo, camp, lin, t, recado, _cor_txt(1))
		GARAGEM:
			_fundo(Fases.TABELA[camp.atual().fase if camp else fase % Fases.TABELA.size()].tema)
			_txt("TROQUE ATÉ UMA PEÇA" if ajuste else ("MONTE SEU ROBÔ" if montando else "GARAGEM"), 320, 14, Color("ffd24a"), 2)
			_txt("DEPOIS VÊM AS MELHORIAS" if montando == 1 else "AS MELHORIAS COMPRADAS CONTINUAM" if montando else "ROUND %d     %d - %d" % [round_n, placar[0], placar[1]] if modo_treino == "" else "ESCOLHA O QUE QUER TESTAR", 320, 36)
			for j in 2: _painel_garagem(j)
			_txt("CIMA/BAIXO: PEÇA   LADOS: TROCAR   PULO: PRONTO   ESC: " + ("VOLTAR" if montando == 2 else "MENU"), 320, 346, Color("8a8fa8"))
		LUTA when treino:
			_desenhar_treino()
			if _mirando(): _desenhar_mira()
		_:
			var py := 6 if _inteira() else 176
			if not _inteira(): topo.draw_rect(Rect2(0, 179, 640, 2), Color("0d0d15"))
			var falta := maxi(0, (S.TEMPO - int(sim.e.tick)) / 60)
			topo.draw_rect(Rect2(270, py - 4, 100, 15), Color("0d0d15"))
			_txt("%d" % placar[0], 282, py, _cor_txt(0))
			for k in 2:
				# tela inteira: um de cada lado do placar; dividida: cada um no seu canto
				if _inteira(): _txt(_nome(k), 264 + k * 112, py, _cor_txt(k), 1, 2 - k * 2)
				else: _txt(_nome(k), 8, 6 + k * 181, _cor_txt(k), 1, 0)
			_txt("%d:%02d" % [falta / 60, falta % 60] if falta > 0 else "FECHANDO", 320, py, Color.WHITE if falta > 0 else Color("ff6a4a"))
			_txt("%d" % placar[1], 358, py, _cor_txt(1))
			if estado == CONTAGEM:
				_txt("%d" % ceili(relogio / 60.0), 320, 78, Color("ffd24a"), 4)
				_txt("BAIXO + PULO: DESCER DA PLATAFORMA", 320, 122, Color("ffef9a"))
			elif estado == LUTA and sim.e.tick < 45: _txt("LUTEM!", 320, 78, Color("ffd24a"), 4)
			elif estado == FIM_ROUND:
				_txt("EMPATE" if ultimo == 2 else "ROUND: " + _nome(ultimo), 320, 80, Color.WHITE if ultimo == 2 else _cor_txt(ultimo), 3)
			elif estado == FIM_PARTIDA:
				topo.draw_rect(Rect2(0, 0, 640, 360), Color(0, 0, 0, .55))
				var v := 0 if placar[0] > placar[1] else 1
				_txt("VITÓRIA: " + _nome(v), 320, 130, _cor_txt(v), 4)
				_txt("%d - %d" % [placar[0], placar[1]], 320, 195, Color.WHITE, 3)
				if camp: Loja.premio(topo, camp, v == 0)
				else: _txt(("ESPERANDO O RIVAL ACEITAR..." if revanche[eu] else ("O RIVAL QUER REVANCHE!   PULO: ACEITAR" if revanche[1 - eu] else "PULO: REVANCHE")) if online else "PULO: VOLTAR AO MENU", 320, 240)
				if online: _txt("ESC: SAIR", 320, 258, Color("c9d2d9"))
			if online: _desenhar_sinal()
			if _mirando(): _desenhar_mira()
	if pausa:
		if modo_treino == "livre": _pausa_livre()
		else: _pausa_normal()

func _pausa_livre() -> void:
	topo.draw_rect(Rect2(0, 0, 640, 360), Color(0, 0, 0, .6))
	_txt("PAUSA", 320, 120, Color("ffd24a"), 4)
	for k in 3: _txt(["ESC: CONTINUAR", "ENTER: TROCAR ARMAS E ROBÔ", "BACKSPACE: MENU"][k], 320, 180 + k * 16)
	if not Input.get_connected_joypads().is_empty(): _txt("NO CONTROLE:   START: CONTINUAR     X: TROCAR     Y: MENU", 320, 240, Color("c9d2d9"))

func _pausa_normal() -> void:
	topo.draw_rect(Rect2(0, 0, 640, 360), Color(0, 0, 0, .6))
	_txt("SAIR DA LUTA?" if online else "PAUSA", 320, 140, Color("ffd24a"), 4)
	_txt("ESC: CONTINUAR     BACKSPACE: " + ("SAIR" if online else "MENU"), 320, 200)
	if not Input.get_connected_joypads().is_empty(): _txt("NO CONTROLE:   START: CONTINUAR     Y: " + ("SAIR" if online else "MENU"), 320, 240, Color("c9d2d9"))
	if online: _txt("A LUTA NÃO PARA!", 320, 180, Color("ff6a4a"))
	_txt("BAIXO + PULO: DESCER DA PLATAFORMA", 320, 220, Color("c9d2d9"))

func _desenhar_mira() -> void:
	var p := mouse_pos.round()
	for k in 2:
		var cor: Color = [Color("0d0d15"), Color("ffef9a")][k]
		topo.draw_arc(p, 7, 0, TAU, 20, cor, 3 - k * 2)
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: topo.draw_line(p + d * 5, p + d * 11, cor, 3 - k * 2)
	topo.draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), Color("ff6a4a"))

func _painel_garagem(j: int) -> void:
	var x := 12 + j * 314
	topo.draw_rect(Rect2(x, 52, 302, 284), Color(.07, .08, .14, .88))
	topo.draw_rect(Rect2(x, 52, 302, 284), _cor_txt(j).darkened(.4), false, 1)
	_txt(_nome(j) + (" - " + Chassis.TABELA[montagem[1][4]].nome if j == 1 and camp else " - " + Robo.NIVEIS[Opcoes.v.dificuldade].nome if j == 1 and contra_robo and modo_treino == "" else ""), x + 10, 62, _cor_txt(j), 1, 0)
	if (j == 1 and contra_robo or online and j != eu) and not ajuste and not camp:
		_txt("MONTAGEM SECRETA" if modo_treino == "" else "FICA PARADO, NÃO ATIRA E SEMPRE VOLTA", x + 151, 180, Color("8a8fa8"))
		if online: _txt("PRONTO!" if pronto[j] else "ESCOLHENDO...", x + 151, 322, Color("7dffd0") if pronto[j] else Color("ffef9a"))
		return
	var base := Vector2(x + 151, 142)
	topo.draw_rect(Rect2(x + 91, 142, 120, 3), Color("474d5c"))
	DesenhoMecha.desenhar(topo, _boneco(j, montagem[j]), base, t)
	for linha in 6:
		var s: int = LINHAS[linha]
		var y := 153 + linha * 15
		var sel: bool = cursor[j] == s and not (j == 1 and contra_robo or online and j != eu)
		if sel: topo.draw_rect(Rect2(x + 4, y - 4, 294, 15), Color(_cor_txt(j), .22))
		if s == 5:
			_txt("COR", x + 10, y, Color("8a8fa8"), 1, 0)
			_txt(("< %s >" if sel and not pronto[j] else "%s") % COR_NOME[_cor(j)], x + 140, y)
			for k in 4:
				var q := Rect2(x + 204 + k * 16, y - 1, 10, 9)
				if k == _cor(j): topo.draw_rect(q.grow(2), Color.WHITE)
				topo.draw_rect(q, COR_TXT[k])
			continue
		var id: String = montagem[j][s]
		_txt(Armas.SLOTS[s], x + 10, y, Color("8a8fa8"), 1, 0)
		var mudou: bool = ajuste and id != anterior[j][s]
		_txt(("< %s >" if sel and not pronto[j] else "%s") % Armas.nome(id), x + 140, y, Color("7dffd0") if mudou else Color.WHITE)
		if s == 4: _txt(Chassis.TABELA[id].resumo, x + 232, y, Color("7dffd0"))
		elif id != "":
			_txt(Armas.TABELA[id].estilo, x + 232, y, Color("ffd24a"))
			_txt("%d" % Armas.TABELA[id].custo, x + 292, y, Color.WHITE, 1, 2)
	var atual: String = montagem[j][cursor[j]] if cursor[j] < 5 else ""
	if online and j != eu: _txt("MONTAGEM DO ROUND ANTERIOR", x + 151, 248, Color("8a8fa8"))
	elif cursor[j] == 5: _txt("SÓ MUDA O VISUAL. NÃO CONTA COMO TROCA DE PEÇA", x + 151, 248, Color("c9d2d9"))
	elif not (j == 1 and contra_robo):
		_txt(Chassis.TABELA[atual].desc if cursor[j] == 4 else Armas.TABELA[atual].desc if atual != "" else ("SEM ARMA: ATIRA COM A RESERVA, " + Armas.nome(Armas.reserva(montagem[j][4])) if cursor[j] == 0 and Armas.reserva_ligada else "BRAÇO LIVRE: INVESTIDA E COLETA" if cursor[j] < 2 else "SEM EQUIPAMENTO"), x + 151, 240 if cursor[j] == 4 else 248, Color("c9d2d9"))
		if cursor[j] == 4: _txt(Chassis.TABELA[atual].esp.nome + ": " + Chassis.TABELA[atual].esp.desc, x + 151, 251, Color("7dffd0"))
	var k := 0
	for b in [["PONTOS", Armas.soma(montagem[j], "custo"), Armas.ORCAMENTO], ["PESO", Armas.soma(montagem[j], "peso"), int(Chassis.TABELA[montagem[j][4]].peso)], ["RECARGA DE ENERGIA", 100 - Armas.soma(montagem[j], "carga"), 100], ["BLINDAGEM", Melhorias.mais(int(Chassis.TABELA[montagem[j][4]].vida), _melhorias(j), Melhorias.BLINDAGEM), 1800 if camp else 1450]]:
		var y := 265 + k * 13
		var passou: bool = b[1] > b[2]
		_txt(b[0], x + 10, y, Color("8a8fa8"), 1, 0)
		topo.draw_rect(Rect2(x + 128, y, 100, 6), Color("33364a"))
		topo.draw_rect(Rect2(x + 128, y, 100 * minf(1, float(b[1]) / b[2]), 6), Color("e0503c") if passou else Color("6ac8ff"))
		_txt("%d/%d" % [b[1], b[2]], x + 292, y, Color("ff6a4a") if passou else Color.WHITE, 1, 2)
		k += 1
	var ok := Armas.valida(montagem[j])
	_txt("PRONTO!" if pronto[j] else "ESCOLHENDO..." if online and j != eu else ("PULO PARA CONFIRMAR" if ok else "ACIMA DO LIMITE"), x + 151, 322, Color("7dffd0") if pronto[j] else (Color("ffef9a") if ok else Color("ff6a4a")), 1)
