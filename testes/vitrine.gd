extends SceneTree
## Uma imagem com cada chassi em acao. godot --path . -s res://testes/vitrine.gd -- PASTA
func _initialize() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0]
	var casos := [["tanque", 40, 2], ["aereo", 60, 4], ["aereo", 60, 2], ["aranha", 150, 5], ["aranha", 330, 5], ["esfera", 45, 512 + 2], ["esfera", 30, 2], ["padrao", 80, -1],
		# armas novas: [chassi, ticks, comando, armas, distancia ate o rival, botao segurado]
		["padrao", 16, 0, ["laser", "", "", ""], 190, 32], ["padrao", 27, 0, ["laser", "", "", ""], 190, 32],
		["aranha", 45, 0, ["", "chamas", "", ""], 75, 64], ["padrao", 9, 0, ["", "gancho", "", ""], 120, 64], ["tanque", 14, 4, ["", "gancho", "", ""], 400, 64]]
	var vistas := []
	for k in casos.size():
		var c := SubViewportContainer.new()
		c.position = Vector2(k % 2 * 320, k / 2 * 90)
		c.scale = Vector2(.5, .5)
		var v := SubViewport.new()
		v.size = Vector2i(640, 180)
		v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		var a := Vista.new()
		v.add_child(a)
		c.add_child(v)
		root.add_child(c)
		var s := Simulacao.new((casos[k][3] if casos[k].size() > 3 else ["rifle", "espada", "", ""]) + [casos[k][0]], ["rifle", "", "", "", "tanque"], k + 1, k % 4)
		if casos[k].size() > 3:
			if casos[k][2] == 4: s.e.mechas[0].x = 14 * Simulacao.T
			s.e.mechas[1].x = s.e.mechas[0].x + casos[k][4] * 256
		a.iniciar(s)
		for i in casos[k][1]:
			var cmd: int = casos[k][2]
			if cmd < 0: cmd = 1024 if i == 5 else (2 if i > 20 else 0)
			elif casos[k][0] == "aereo" and i == 0: cmd = 16
			if casos[k].size() > 3 and (i > 2): cmd |= casos[k][5]
			s.passo(cmd, 0)
			a.atualizar(s.eventos)
		vistas.append(v)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	for k in vistas.size(): vistas[k].get_texture().get_image().save_png("%s/v%d.png" % [pasta, k])
	quit()
