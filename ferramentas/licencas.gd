extends SceneTree
## Grava as licencas do Godot, que precisam ir junto com o jogo. -- ARQUIVO
func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("Este jogo usa o Godot Engine (godotengine.org).\n\n" + Engine.get_license_text() + "\n\nCOMPONENTES DE TERCEIROS\n")
	for c in Engine.get_copyright_info():
		f.store_string("\n" + c.name + "\n")
		for p in c.parts: f.store_string("  (c) %s\n  Licenca: %s\n" % ["\n  (c) ".join(p.copyright), p.license])
	var l := Engine.get_license_info()
	for k in l: f.store_string("\n==== %s\n%s\n" % [k, l[k]])
	quit()
