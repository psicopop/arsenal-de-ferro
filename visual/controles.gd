class_name Controles extends RefCounted
## Teclas e botoes de cada jogador, salvos em user://controles.cfg.
## Controle: 0-99 = botao; 100 + eixo * 2 (+1 se positivo) = gatilho ou analogico.
static var arquivo := "user://controles.cfg"
const ACOES := ["ESQUERDA", "DIREITA", "CIMA", "BAIXO", "PULO / JATO", "ARMA DIREITA", "ARMA ESQUERDA", "ARMA COSTAS", "UTILITÁRIO", "TRAVAR / BOLA", "SAIR / ENTRAR", "ESPECIAL"]
const TECLAS_PADRAO := [
	[KEY_A, KEY_D, KEY_W, KEY_S, KEY_SPACE, KEY_F, KEY_G, KEY_H, KEY_R, KEY_Q, KEY_T, KEY_E],
	[KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_M, KEY_J, KEY_K, KEY_L, KEY_U, KEY_N, KEY_I, KEY_O]]
const BOTOES_PADRAO := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A,
	JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER, 100 + JOY_AXIS_TRIGGER_LEFT * 2 + 1, 100 + JOY_AXIS_TRIGGER_RIGHT * 2 + 1]
const NOMES := {"SPACE": "ESPAÇO", "LEFT": "SETA ESQ.", "RIGHT": "SETA DIR.", "UP": "SETA CIMA", "DOWN": "SETA BAIXO", "BACKSPACE": "APAGAR", "COMMA": "VÍRGULA", "PERIOD": "PONTO", "SEMICOLON": "PONTO E VÍRG.", "SLASH": "BARRA"}
const BOTOES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "SELECT", 6: "START", 7: "ANALÓG. ESQ.", 8: "ANALÓG. DIR.", 9: "LB", 10: "RB", 11: "CRUZ CIMA", 12: "CRUZ BAIXO", 13: "CRUZ ESQ.", 14: "CRUZ DIR."}

static var teclas := TECLAS_PADRAO.duplicate(true)
static var botoes := [BOTOES_PADRAO.duplicate(), BOTOES_PADRAO.duplicate()]

static func restaurar() -> void:
	teclas = TECLAS_PADRAO.duplicate(true)
	botoes = [BOTOES_PADRAO.duplicate(), BOTOES_PADRAO.duplicate()]

static func salvar(arq := arquivo) -> void:
	var c := ConfigFile.new()
	for j in 2:
		c.set_value("jogador%d" % (j + 1), "teclas", teclas[j])
		c.set_value("jogador%d" % (j + 1), "botoes", botoes[j])
	c.save(arq)

static func carregar(arq := arquivo) -> void:
	restaurar()
	var c := ConfigFile.new()
	if c.load(arq) != OK: return
	var usadas := []
	for j in 2: usadas.append_array(c.get_value("jogador%d" % (j + 1), "teclas", []))
	for j in 2:
		var t = c.get_value("jogador%d" % (j + 1), "teclas", [])
		var b = c.get_value("jogador%d" % (j + 1), "botoes", [])
		# arquivo da versao 0.1.0, sem a habilidade: mantem as escolhas e acrescenta um botao livre
		if t is Array and t.size() == ACOES.size() - 1:
			t.append(_livre([TECLAS_PADRAO[j][-1], KEY_C, KEY_V, KEY_B, KEY_P, KEY_Y], usadas))
			usadas.append(t[-1])
		if b is Array and b.size() == ACOES.size() - 1: b.append(_livre([BOTOES_PADRAO[-1], JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_SHOULDER], b))
		# arquivo estragado: fica o padrao
		if _ok(t): teclas[j] = t
		if _ok(b): botoes[j] = b

static func _livre(opcoes: Array, usadas: Array) -> int:
	for x in opcoes:
		if not x in usadas: return x
	return opcoes[0]

static func _ok(v) -> bool:
	return v is Array and v.size() == ACOES.size() and v.all(func(x): return x is int)

## Se a tecla ja tinha uso, as duas acoes trocam entre si, sem deixar nada vazio.
static func mudar_tecla(j: int, acao: int, tecla: int) -> void:
	for k in 2:
		var i: int = teclas[k].find(tecla)
		if i >= 0: teclas[k][i] = teclas[j][acao]
	teclas[j][acao] = tecla

static func mudar_botao(j: int, acao: int, botao: int) -> void:
	var i: int = botoes[j].find(botao)
	if i >= 0: botoes[j][i] = botoes[j][acao]
	botoes[j][acao] = botao

static func ativo(dispositivo: int, botao: int) -> bool:
	if botao < 100: return Input.is_joy_button_pressed(dispositivo, botao)
	var v := Input.get_joy_axis(dispositivo, (botao - 100) / 2)
	return v > .5 if botao % 2 else v < -.5

static func nome_tecla(k: int) -> String:
	# o navegador nao sabe traduzir a posicao da tecla
	var traduz := DisplayServer.get_name() != "headless" and not OS.has_feature("web")
	var real := DisplayServer.keyboard_get_keycode_from_physical(k) if traduz else k
	var n := OS.get_keycode_string(real if real else k).to_upper()
	if NOMES.has(n): return NOMES[n]
	return n if n != "" and Letras.tem(n) else "TECLA %d" % (k & 0xffff)

static func nome_botao(b: int) -> String:
	if b < 100: return BOTOES.get(b, "BOTÃO %d" % b)
	var e := (b - 100) / 2
	if e == JOY_AXIS_TRIGGER_LEFT: return "LT"
	if e == JOY_AXIS_TRIGGER_RIGHT: return "RT"
	return "EIXO %d%s" % [e, "+" if b % 2 else "-"]
