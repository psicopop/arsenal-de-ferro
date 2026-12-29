extends SceneTree
## Fotografa o aviso e o ataque do perigo de cada fase. godot --path . -s res://testes/perigos.gd -- PASTA
func _initialize() -> void:
	Opcoes.arquivo = "user://teste_%d.cfg" % OS.get_process_id()
	Controles.arquivo = Opcoes.arquivo
	var pasta := OS.get_cmdline_user_args()[0]
	for f in range(1, Fases.TABELA.size()):
		var d: Dictionary = Perigos.TIPOS[Fases.TABELA[f].perigo.tipo]
		var p: Array = Perigos.lista(f, 0)[0]
		for quando in ["aviso", "ativo"]:
			var s := Simulacao.new(["rifle", "espada", "", "", "padrao"], ["rifle", "", "", "", "aranha"], 2, f)
			for k in 2:
				s.e.mechas[k].x = [(p[2] + p[4]) / 2 - 60 * 256, (p[2] + p[4]) / 2 + 40 * 256][k]
				s.e.mechas[k].y = p[5]
			var v := Vista.new()
			v.tela.y = 360
			root.add_child(v)
			s.e.tick = d.ciclo - d.ativo + (-36 if quando == "aviso" else (82 if p[0] == "trem" else 30))
			v.iniciar(s)
			for i in 10:
				s.passo(0, 0)
				v.atualizar(s.eventos)
			for i in 3: await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/perigo_%s_%s.png" % [pasta, p[0], quando])
			v.free()
	quit()
