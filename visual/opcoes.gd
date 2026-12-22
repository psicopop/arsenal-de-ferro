class_name Opcoes extends RefCounted
## Preferencias do jogador, salvas em user://opcoes.cfg. Volumes de 0 a 10.
static var arquivo := "user://opcoes.cfg"
const PADRAO := {"musica": 6, "efeitos": 8, "vibracao": true, "tremor": true, "tela_cheia": false, "dificuldade": 1}
static var v := PADRAO.duplicate()

static func carregar(arq := arquivo) -> void:
	v = PADRAO.duplicate()
	var c := ConfigFile.new()
	if c.load(arq) != OK: return
	for k in PADRAO:
		var x = c.get_value("opcoes", k, PADRAO[k])
		if typeof(x) == typeof(PADRAO[k]): v[k] = clampi(x, 0, 2 if k == "dificuldade" else 10) if x is int else x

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
