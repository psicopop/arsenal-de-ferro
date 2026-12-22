extends SceneTree
## Volume real de musica e efeitos durante uma luta entre bots, em silencio (driver Dummy).
## godot --headless --audio-driver Dummy --path . -s res://testes/mistura.gd -- FASE
var j: Node
var n := 0
var pico := {"Musica": [], "Efeitos": [], "Master": []}
var r1 := Robo.new(5)

func _initialize() -> void:
	Controles.arquivo = "user://teste_%d.cfg" % OS.get_process_id()
	Opcoes.arquivo = Controles.arquivo
	j = load("res://principal.tscn").instantiate()
	root.add_child(j)
	Opcoes.v = Opcoes.PADRAO.duplicate()
	Opcoes.aplicar()
	physics_frame.connect(_passo)

func _passo() -> void:
	n += 1
	if n == 2:
		j.fase = OS.get_cmdline_user_args()[0].to_int()
		j._comecar()
		j.relogio = 2
	if n < 5: return
	j.auto[0] = r1.pensar(j.sim, 0)
	if n > 60:
		for b in pico: pico[b].append(AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(b), 0))
	if n > 1200 or j.estado != 3:
		for b in pico:
			pico[b].sort()
			var t: int = pico[b].size()
			print("%s %-8s mediana %6.1f dB  90%% %6.1f dB  maximo %6.1f dB" % [j.som.tocando, b, pico[b][t / 2], pico[b][t * 9 / 10], pico[b][t - 1]])
		quit()
