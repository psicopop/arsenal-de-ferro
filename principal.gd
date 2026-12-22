extends Node2D
## Fluxo da partida: menu > garagem > luta > resultado > ajuste > luta ...
enum {MENU, GARAGEM, CONTAGEM, LUTA, FIM_ROUND, FIM_PARTIDA, FASE, CONTROLES, OPCOES}
const S := preload("res://sim/simulacao.gd")
const COR_J := [Color("7fb0ff"), Color("ff8a70")]
# teclas fixas dos menus, para nunca ficar preso ao mudar os controles
const MENU_TECLAS := {KEY_LEFT: S.ESQ, KEY_RIGHT: S.DIR, KEY_UP: S.CIMA, KEY_DOWN: S.BAIXO, KEY_ENTER: S.PULO, KEY_KP_ENTER: S.PULO}

var estado := MENU
var contra_robo := true
var pausa := false
var ajuste := false       # garagem entre rounds: so uma peca
var opcao := 0
var opcoes_menu := 5       # no navegador nao ha "sair do jogo"
var fase := 0             # Fases.TABELA.size() = aleatoria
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
var som: Som
var vistas: Array[Vista] = []
var caixas: Array[SubViewportContainer] = []
var topo: Node2D
var auto := [-1, -1]      # comandos forcados pelos testes

func _ready() -> void:
	if OS.has_feature("web"):
		opcoes_menu = 4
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

func _ler(j: int) -> int:
	if auto[j] >= 0: return auto[j]
	var c := 0
	for i in Controles.ACOES.size():
		if Input.is_physical_key_pressed(Controles.teclas[j][i]): c |= 1 << i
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
			if Controles.ativo(d, Controles.botoes[j][i]): c |= 1 << i
	return c

## Um so controle: J1 contra o robo, J2 em dupla
func _controle(j: int) -> int:
	var ctl := Input.get_connected_joypads()
	if ctl.size() >= 2: return ctl[j]
	return ctl[0] if ctl.size() == 1 and j == (0 if contra_robo else 1) else -1

func _botao(j: int, acao: int) -> String:
	return Controles.nome_botao(Controles.botoes[j][acao]) if _controle(j) >= 0 else Controles.nome_tecla(Controles.teclas[j][acao])

func _input(ev: InputEvent) -> void:
	if ouvindo:
		_ouvir(ev)
		return
	if ev is InputEventJoypadButton and ev.pressed and estado in [CONTROLES, OPCOES]:
		var m := {JOY_BUTTON_DPAD_LEFT: S.ESQ, JOY_BUTTON_DPAD_RIGHT: S.DIR, JOY_BUTTON_DPAD_UP: S.CIMA, JOY_BUTTON_DPAD_DOWN: S.BAIXO, JOY_BUTTON_A: S.PULO}
		menu_novo |= m.get(ev.button_index, 0)
		if ev.button_index == JOY_BUTTON_B: _ir_menu()
	if not (ev is InputEventKey) or not ev.pressed or ev.echo: return
	menu_novo |= MENU_TECLAS.get(ev.physical_keycode, 0)
	if ev.physical_keycode == KEY_ESCAPE:
		if estado in [CONTAGEM, LUTA]: pausa = not pausa
		elif estado != MENU: _ir_menu()
	elif ev.physical_keycode == KEY_BACKSPACE and pausa: _ir_menu()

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
	pausa = false
	estado = MENU

func _physics_process(_d: float) -> void:
	t += 1
	var c := [_ler(0), _ler(1)]
	var novo := [c[0] & ~ant[0], c[1] & ~ant[1]]
	ant = c
	var geral: int = novo[0] | novo[1] | menu_novo
	if contra_robo: novo[0] |= menu_novo
	var fixo := menu_novo
	menu_novo = 0
	if not pausa:
		match estado:
			MENU: _menu(geral)
			FASE: _escolher_fase(geral)
			CONTROLES: _controles(fixo)
			OPCOES: _opcoes(geral)
			GARAGEM: _garagem(novo)
			CONTAGEM:
				relogio -= 1
				if relogio % 60 == 0: som.tocar("ok" if relogio == 0 else "bipe")
				for v in vistas: v.atualizar([])
				if relogio <= 0: estado = LUTA
			LUTA, FIM_ROUND: _luta(c, novo)
			FIM_PARTIDA:
				if geral & (S.PULO | S.TIRO[0]): _ir_menu()
	_ambiente()
	for k in caixas: k.visible = estado in [CONTAGEM, LUTA, FIM_ROUND, FIM_PARTIDA]
	topo.queue_redraw()

func _ambiente() -> void:
	var em_luta := estado in [CONTAGEM, LUTA, FIM_ROUND, FIM_PARTIDA]
	if em_luta or (estado == GARAGEM and ajuste): som.musica(Fases.TABELA[fase_atual].tema)
	else: som.musica("menu")
	som.baixa = pausa or estado in [GARAGEM, FIM_PARTIDA] and ajuste
	for j in 2: som.jato[j] = estado == LUTA and not pausa and sim.corpo(j).jato

func _menu(n: int) -> void:
	if n & (S.CIMA | S.BAIXO):
		opcao = posmod(opcao + (1 if n & S.BAIXO else -1), opcoes_menu)
		som.tocar("menu")
	if n & (S.PULO | S.TIRO[0]):
		som.tocar("ok")
		match opcao:
			2:
				estado = CONTROLES
				lin = 0
				col = 0
			3:
				estado = OPCOES
				lin = 0
			4: get_tree().quit()
			_:
				# o jogador 2 nao herda a montagem que o robo sorteou
				if contra_robo and opcao == 1: montagem[1] = montagem_j2.duplicate()
				elif not contra_robo and opcao == 0: montagem_j2 = montagem[1].duplicate()
				contra_robo = opcao == 0
				placar = [0, 0]
				round_n = 1
				ajuste = false
				estado = FASE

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
	if n & S.CIMA: lin = posmod(lin - 1, 6)
	if n & S.BAIXO: lin = posmod(lin + 1, 6)
	var d := int(n & S.DIR != 0) - int(n & S.ESQ != 0)
	var ok := n & (S.PULO | S.TIRO[0])
	if lin == 5:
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
			if ev[0] == "tiro": f = {"canhao": [.5, 1.0, .22], "escopeta": [.4, .7, .14], "morteiro": [.3, .5, .12], "rifle": [.2, 0.0, .05], "laser": [.8, .4, .22], "chamas": [.25, .1, .12]}.get(ev[3], [])
			if f.is_empty() or absi(ev[1] - b.x) > 45 * S.U or absi(ev[2] - b.y + b.alt / 2) > 55 * S.U: continue
			for k in 3: melhor[k] = maxf(melhor[k], f[k])
		if melhor[2] > 0: _vibrar(j, melhor[0], melhor[1], melhor[2])

func _abrir_garagem() -> void:
	som.tocar("ok")
	estado = GARAGEM
	pronto = [false, false]
	anterior = montagem.duplicate(true)
	if contra_robo:
		montagem[1] = robo.trocar(montagem[1], montagem[0]) if ajuste else robo.montar()
		pronto[1] = true

func _garagem(novo: Array) -> void:
	for j in 2:
		if j == 1 and contra_robo: continue
		var n: int = novo[j]
		if n & (S.PULO | S.TIRO[0]):
			if pronto[j]: pronto[j] = false
			elif Armas.valida(montagem[j]): pronto[j] = true
			som.tocar("ok" if pronto[j] else "vazio")
		if pronto[j]: continue
		if n & S.CIMA: cursor[j] = posmod(cursor[j] - 1, 5)
		if n & S.BAIXO: cursor[j] = posmod(cursor[j] + 1, 5)
		var d := int(n & S.DIR != 0) - int(n & S.ESQ != 0)
		if d:
			var s: int = cursor[j]
			var o := Armas.opcoes(s)
			var id: String = o[posmod(o.find(montagem[j][s]) + d, o.size())]
			if ajuste: montagem[j] = anterior[j].duplicate()
			montagem[j][s] = id
		if n & 15: som.tocar("menu")
	if pronto[0] and pronto[1]: _comecar()

func _comecar() -> void:
	fase_atual = fase if fase < Fases.TABELA.size() else randi() % Fases.TABELA.size()
	sim = S.new(montagem[0], montagem[1], randi() & 0xffffff, fase_atual)
	for v in vistas:
		v.rotulo = _botao(v.eu, 10)
		v.rotulo_esp = _botao(v.eu, 11)
		v.iniciar(sim)
	estado = CONTAGEM
	relogio = 180
	som.tocar("bipe")

func _luta(c: Array, novo: Array) -> void:
	if estado == LUTA:
		sim.passo(c[0], robo.pensar(sim, 1) if contra_robo and auto[1] < 0 else c[1])
		var r := sim.resultado()
		if r >= 0:
			ultimo = r
			if r < 2: placar[r] += 1
			for k in 2:
				var m: Dictionary = sim.e.pilotos[k]
				if m.vida <= 0: sim.eventos.append(["explosao", m.x, m.y - 6 * S.U, 24])
			estado = FIM_ROUND
			relogio = 200
		som.eventos(sim.eventos)
		_sentir(sim.eventos)
		# na pausa de impacto so o tremor continua
		for v in vistas: v.atualizar(sim.eventos)
	else:
		# fim do round em camera lenta
		if relogio < 140 or relogio % 4 == 0:
			for v in vistas: v.atualizar([])
		relogio -= 1
		if relogio <= 0 or (relogio < 130 and (novo[0] | novo[1]) & S.PULO):
			if placar.max() >= 2: estado = FIM_PARTIDA
			else:
				round_n += 1
				ajuste = true
				_abrir_garagem()

func _txt(s: String, x: float, y: float, cor := Color.WHITE, esc := 1, al := 1) -> void:
	Letras.escrever(topo, s, Vector2(x, y), cor, esc, al)

func _nome(j: int) -> String:
	return "ROBÔ" if j == 1 and contra_robo else "JOGADOR %d" % (j + 1)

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
	_txt("ALEATÓRIA" if sorteio else Fases.TABELA[f].nome, 320, 253, Color.WHITE, 2)
	_txt("UMA FASE DIFERENTE POR ROUND" if sorteio else Fases.TABELA[f].desc, 320, 274, Color("c9d2d9"))
	for k in Fases.TABELA.size() + 1: topo.draw_rect(Rect2(296 + k * 10, 296, 6, 4), Color("ffd24a") if k == fase else Color("474d5c"))
	if contra_robo:
		var d: Dictionary = Robo.NIVEIS[Opcoes.v.dificuldade]
		_txt("ROBÔ: " + d.nome, 320, 308, [Color("7dffd0"), Color("ffd24a"), Color("ff6a4a")][Opcoes.v.dificuldade], 1)
		_txt(d.desc, 320, 321, Color("c9d2d9"))
	_txt("LADOS: FASE   " + ("CIMA/BAIXO: DIFICULDADE   " if contra_robo else "") + "PULO: CONFIRMAR   ESC: VOLTAR", 320, 342)

func _desenhar_opcoes() -> void:
	_fundo("city2", .6)
	_txt("OPÇÕES", 320, 40, Color("ffd24a"), 3)
	var nomes := ["MÚSICA", "EFEITOS", "VIBRAÇÃO DO CONTROLE", "TREMOR DA TELA", "TELA CHEIA", "VOLTAR"]
	var chaves: Array = Opcoes.PADRAO.keys()
	for i in 6:
		var y := 110 + i * 28
		var sel := i == lin
		if sel: topo.draw_rect(Rect2(130, y - 8, 380, 23), Color(1, .82, .29, .14))
		if i == 5:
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
		if k % 2 == 0: _txt("JOGADOR %d" % (k / 2 + 1), x + 53, 38, COR_J[k / 2])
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
			if sel: topo.draw_rect(Rect2(x - 50, y - 4, 100, 15), COR_J[k / 2].darkened(.45))
			if sel and ouvindo: nome = "APERTE..." if t / 15 % 2 else ""
			_txt(nome, x, y, Color("ffef9a") if sel else Color.WHITE)
	_txt(("APERTE A NOVA TECLA   ESC: CANCELAR" if col % 2 == 0 else "APERTE O BOTÃO NO CONTROLE   ESC: CANCELAR") if ouvindo else "SETAS: ESCOLHER   ENTER: MUDAR   ESC: VOLTAR", 320, 340)

func _boneco(j: int, mont: Array) -> Dictionary:
	return S._mecha(mont, 0, 0, 1 - 2 * j, j)

func _desenhar() -> void:
	match estado:
		MENU:
			_fundo()
			_txt("ARSENAL DE FERRO", 320, 50, Color("ffd24a"), 4)
			_txt("DUELO DE MECHAS", 320, 92, Color("c9d2d9"), 2)
			var tipos: Array = Chassis.TABELA.keys()
			for k in 5:
				var mont: Array = [["rifle", "espada", "misseis", ""], ["canhao", "escudo", "morteiro", ""], ["laser", "", "", "minas"], ["rifle", "chamas", "", ""], ["rifle", "espada", "", ""]][k].duplicate()
				mont.append(tipos[k])
				var b := _boneco(k % 2, mont)
				b.face = 1 if k < 3 else -1
				b.mira = 0 if k < 3 else 16
				DesenhoMecha.desenhar(topo, b, Vector2(80 + k * 120, 252), t)
				_txt(Chassis.TABELA[tipos[k]].nome, 80 + k * 120, 259, Color("c9d2d9"))
			for i in opcoes_menu:
				var s := opcao == i
				_txt(["1 JOGADOR CONTRA ROBÔ", "2 JOGADORES", "CONTROLES", "OPÇÕES", "SAIR DO JOGO"][i], 320, 113 + i * 14, Color("ffef9a") if s else Color("8a8fa8"))
				if s: _txt(">", 242, 113 + i * 14, Color("ffef9a"))
			for j in 2:
				var n := func(k: int) -> String: return Controles.nome_tecla(Controles.teclas[j][k])
				var x := 165 + j * 310
				_txt("JOGADOR %d" % (j + 1), x, 282, COR_J[j])
				_txt("MOVER: %s %s %s %s" % [n.call(2), n.call(0), n.call(3), n.call(1)] if j == 0 else "MOVER: SETAS" if Controles.teclas[1][0] == KEY_LEFT else "MOVER: %s %s" % [n.call(0), n.call(1)], x, 296)
				_txt("PULO: %s   ARMAS: %s %s %s %s" % [n.call(4), n.call(5), n.call(6), n.call(7), n.call(8)], x, 309)
				_txt("ESPECIAL: %s   TRAVAR: %s   SAIR: %s" % [n.call(11), n.call(9), n.call(10)], x, 322)
			_txt("SETAS E ENTER TAMBÉM FUNCIONAM NOS MENUS", 320, 342, Color("8a8fa8"))
			_txt("V" + str(ProjectSettings.get_setting("application/config/version")), 634, 346, Color("8a8fa8"), 1, 2)
		FASE: _desenhar_fase()
		CONTROLES: _desenhar_controles()
		OPCOES: _desenhar_opcoes()
		GARAGEM:
			_fundo(Fases.TABELA[fase % Fases.TABELA.size()].tema)
			_txt("TROQUE ATÉ UMA PEÇA" if ajuste else "GARAGEM", 320, 14, Color("ffd24a"), 2)
			_txt("ROUND %d     %d - %d" % [round_n, placar[0], placar[1]], 320, 36)
			for j in 2: _painel_garagem(j)
			_txt("CIMA/BAIXO: PEÇA   LADOS: TROCAR   PULO: PRONTO   ESC: MENU", 320, 346, Color("8a8fa8"))
		_:
			topo.draw_rect(Rect2(0, 179, 640, 2), Color("0d0d15"))
			var falta := maxi(0, (S.TEMPO - int(sim.e.tick)) / 60)
			topo.draw_rect(Rect2(270, 172, 100, 15), Color("0d0d15"))
			_txt("%d" % placar[0], 282, 176, COR_J[0])
			_txt("%d:%02d" % [falta / 60, falta % 60] if falta > 0 else "FECHANDO", 320, 176, Color.WHITE if falta > 0 else Color("ff6a4a"))
			_txt("%d" % placar[1], 358, 176, COR_J[1])
			if estado == CONTAGEM:
				_txt("%d" % ceili(relogio / 60.0), 320, 78, Color("ffd24a"), 4)
				_txt("BAIXO + PULO: DESCER DA PLATAFORMA", 320, 122, Color("ffef9a"))
			elif estado == LUTA and sim.e.tick < 45: _txt("LUTEM!", 320, 78, Color("ffd24a"), 4)
			elif estado == FIM_ROUND:
				_txt("EMPATE" if ultimo == 2 else "ROUND: " + _nome(ultimo), 320, 80, Color.WHITE if ultimo == 2 else COR_J[ultimo], 3)
			elif estado == FIM_PARTIDA:
				topo.draw_rect(Rect2(0, 0, 640, 360), Color(0, 0, 0, .55))
				var v := 0 if placar[0] > placar[1] else 1
				_txt("VITÓRIA: " + _nome(v), 320, 130, COR_J[v], 4)
				_txt("%d - %d" % [placar[0], placar[1]], 320, 195, Color.WHITE, 3)
				_txt("PULO: VOLTAR AO MENU", 320, 240)
	if pausa:
		topo.draw_rect(Rect2(0, 0, 640, 360), Color(0, 0, 0, .6))
		_txt("PAUSA", 320, 140, Color("ffd24a"), 4)
		_txt("ESC: CONTINUAR     BACKSPACE: MENU", 320, 200)
		_txt("BAIXO + PULO: DESCER DA PLATAFORMA", 320, 220, Color("c9d2d9"))

func _painel_garagem(j: int) -> void:
	var x := 12 + j * 314
	topo.draw_rect(Rect2(x, 52, 302, 284), Color(.07, .08, .14, .88))
	topo.draw_rect(Rect2(x, 52, 302, 284), COR_J[j].darkened(.4), false, 1)
	_txt(_nome(j) + (" - " + Robo.NIVEIS[Opcoes.v.dificuldade].nome if j == 1 and contra_robo else ""), x + 10, 62, COR_J[j], 1, 0)
	if j == 1 and contra_robo and not ajuste:
		_txt("MONTAGEM SECRETA", x + 151, 180, Color("8a8fa8"))
		return
	var base := Vector2(x + 151, 142)
	topo.draw_rect(Rect2(x + 91, 142, 120, 3), Color("474d5c"))
	DesenhoMecha.desenhar(topo, _boneco(j, montagem[j]), base, t)
	for linha in 5:
		# o chassi aparece primeiro
		var s := posmod(linha - 1, 5)
		var y := 154 + linha * 18
		var sel: bool = cursor[j] == s and not (j == 1 and contra_robo)
		var id: String = montagem[j][s]
		if sel: topo.draw_rect(Rect2(x + 4, y - 5, 294, 17), Color(COR_J[j], .22))
		_txt(Armas.SLOTS[s], x + 10, y, Color("8a8fa8"), 1, 0)
		var mudou: bool = ajuste and id != anterior[j][s]
		_txt(("< %s >" if sel and not pronto[j] else "%s") % Armas.nome(id), x + 140, y, Color("7dffd0") if mudou else Color.WHITE)
		if s == 4: _txt(Chassis.TABELA[id].resumo, x + 232, y, Color("7dffd0"))
		elif id != "":
			_txt(Armas.TABELA[id].estilo, x + 232, y, Color("ffd24a"))
			_txt("%d" % Armas.TABELA[id].custo, x + 292, y, Color.WHITE, 1, 2)
	var atual: String = montagem[j][cursor[j]]
	if not (j == 1 and contra_robo):
		_txt(Chassis.TABELA[atual].desc if cursor[j] == 4 else Armas.TABELA[atual].desc if atual != "" else ("BRAÇO LIVRE: INVESTIDA E COLETA" if cursor[j] < 2 else "SEM EQUIPAMENTO"), x + 151, 240 if cursor[j] == 4 else 248, Color("c9d2d9"))
		if cursor[j] == 4: _txt(Chassis.TABELA[atual].esp.nome + ": " + Chassis.TABELA[atual].esp.desc, x + 151, 251, Color("7dffd0"))
	var k := 0
	for b in [["PONTOS", Armas.soma(montagem[j], "custo"), Armas.ORCAMENTO], ["PESO", Armas.soma(montagem[j], "peso"), int(Chassis.TABELA[montagem[j][4]].peso)], ["RECARGA DE ENERGIA", 100 - Armas.soma(montagem[j], "carga"), 100], ["BLINDAGEM", int(Chassis.TABELA[montagem[j][4]].vida), 1450]]:
		var y := 265 + k * 13
		var passou: bool = b[1] > b[2]
		_txt(b[0], x + 10, y, Color("8a8fa8"), 1, 0)
		topo.draw_rect(Rect2(x + 128, y, 100, 6), Color("33364a"))
		topo.draw_rect(Rect2(x + 128, y, 100 * minf(1, float(b[1]) / b[2]), 6), Color("e0503c") if passou else Color("6ac8ff"))
		_txt("%d/%d" % [b[1], b[2]], x + 292, y, Color("ff6a4a") if passou else Color.WHITE, 1, 2)
		k += 1
	var ok := Armas.valida(montagem[j])
	_txt("PRONTO!" if pronto[j] else ("PULO PARA CONFIRMAR" if ok else "ACIMA DO LIMITE"), x + 151, 322, Color("7dffd0") if pronto[j] else (Color("ffef9a") if ok else Color("ff6a4a")), 1)
