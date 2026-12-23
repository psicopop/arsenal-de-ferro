extends SceneTree
## Percorre as telas com comandos automaticos e salva imagens.
## godot --path . -s res://testes/captura.gd -- PASTA
var n := 0
var j: Node
var pasta := ""
var r1 := Robo.new(5)
var vistos := {}
var marca := {}

func _initialize() -> void:
	pasta = OS.get_cmdline_user_args()[0]
	seed(9)
	Engine.physics_ticks_per_second = 240  # acelera 4x

	Controles.arquivo = "user://teste_%d.cfg" % OS.get_process_id()
	Opcoes.arquivo = Controles.arquivo
	j = load("res://principal.tscn").instantiate()
	root.add_child(j)
	AudioServer.set_bus_mute(0, true)  # captura em silencio
	physics_frame.connect(_passo)

func _foto(nome: String) -> void:
	if vistos.has(nome): return
	vistos[nome] = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
	print(nome, " fps=", Engine.get_frames_per_second(), " tick=", j.sim.e.tick if j.sim else 0)

func _passo() -> void:
	n += 1
	if j.get("auto") == null:
		quit(1)
		return
	j.auto[0] = 0
	for k in marca:
		if marca[k] == n: _foto(k)
	if n == 5: _foto("menu")
	if n < 10: return
	match j.estado:
		0:
			if vistos.has("fim"): quit()
			elif n == 20:
				j.estado = 7
			elif n > 100 and n % 10 == 0: j.auto[0] = 16
		7:
			_foto("controles")
			if n == 38: j.estado = 8
		8:
			_foto("opcoes")
			if n == 60: j.estado = 12
		12:
			j.lin = clampi((n - 61) / 10, 0, 2)
			if n % 10 == 9: _foto("ajuda%d" % (j.lin + 1))
			if n == 92: j._pedir_nomes("")
		13:
			_foto("nomes")
			if n == 100: j.estado = 0
		6:
			j.fase = OS.get_cmdline_user_args()[1].to_int()
			_foto("fase")
			if n % 40 == 0: j.auto[0] = 16
		1:
			var nome := "ajuste" if j.ajuste else "garagem"
			_foto(nome)
			if n % 30 == 0: j.auto[0] = 16
		2: _foto("contagem")
		3:
			j.auto[0] = r1.pensar(j.sim, 0)
			# mostra a mira do mouse em cima do rival, so no segundo round
			if j.round_n == 2:
				var v: Vista = j.vistas[0]
				var r: Dictionary = j.sim.corpo(1)
				j.mouse = true
				j.mouse_pos = Vector2(r.x, r.y - r.alt / 2) / 256 - v.cam
				v.mouse = true
				v.mouse_em = j.mouse_pos
			for k in [150, 400, 700, 1000, 1300]:
				if j.sim.e.tick == k: _foto("luta%d_%d" % [j.round_n, k])
			for ev in j.sim.eventos:
				if ev[0] == "explosao": _foto("explosao")
				if ev[0] in ["golpe", "destruido"]: marca[ev[0]] = n + 6
				if ev[0] == "braco": _foto("braco")
				if ev[0] == "saiu": _foto("saiu")
				if ev[0] == "entrou": _foto("entrou")
		4: _foto("fim_round")
		5:
			_foto("fim")
			if n % 60 == 0: j.auto[0] = 16
	if n > 5000: quit()
