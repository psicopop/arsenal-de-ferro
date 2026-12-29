class_name Opcoes extends RefCounted
## Preferencias do jogador, salvas em user://opcoes.cfg. Volumes de 0 a 10.
static var arquivo := "user://opcoes.cfg"
const PADRAO := {"musica": 6, "efeitos": 8, "vibracao": true, "tremor": true, "tela_cheia": false, "perigos": true, "dificuldade": 1,
	"nome1": "", "nome2": "", "cor1": 0, "cor2": 1, "treinou": false}
const TETO := {"dificuldade": 2, "cor1": 3, "cor2": 3}
const NOME_MAX := 10
static var v := PADRAO.duplicate()

static func carregar(arq := arquivo) -> void:
	v = PADRAO.duplicate()
	var c := ConfigFile.new()
	if c.load(arq) != OK: return
	for k in PADRAO:
		var x = c.get_value("opcoes", k, PADRAO[k])
		if typeof(x) != typeof(PADRAO[k]): continue
		if x is int: v[k] = clampi(x, 0, TETO.get(k, 10))
		elif x is String: v[k] = limpar_nome(x)
		else: v[k] = x

## Nome so com o que a fonte sabe desenhar. Serve tambem para o que vem do rival.
static func limpar_nome(x) -> String:
	if not x is String: return ""
	var r := ""
	for l in x.left(40).to_upper():
		if Letras.tem(l): r += l
	return r.strip_edges().left(NOME_MAX).strip_edges()

static func salvar(arq := arquivo) -> void:
	var c := ConfigFile.new()
	for k in v: c.set_value("opcoes", k, v[k])
	c.save(arq)

static func mudar(k: String, d: int) -> void:
	v[k] = clampi(v[k] + d, 0, 10) if v[k] is int else not v[k]

static func aplicar() -> void:
	for b in [["Musica", "musica", 10.0], ["Efeitos", "efeitos", 0.0]]:
		var i := AudioServer.get_bus_index(b[0])
		if i < 0: continue
		AudioServer.set_bus_mute(i, v[b[1]] == 0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(.001, pow(v[b[1]] / 10.0, 1.6))) + b[2])
	if DisplayServer.get_name() == "headless": return
	var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if v.tela_cheia != cheia: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v.tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)
