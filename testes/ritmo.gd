extends SceneTree
## Duracao, origem do dano e tempo parado por chassi (espelho: os dois iguais).
## godot --headless --path . -s res://testes/ritmo.gd -- CHASSI
func _init() -> void:
	var ch: String = OS.get_cmdline_user_args()[0]
	var dur := 0
	var dist := 0
	var dalt := 0
	var tiros := 0
	var acertos := 0
	var n := 14
	var zona := 0
	for k in n:
		var r1 := Robo.new(k * 2 + 1)
		var r2 := Robo.new(k * 2 + 2)
		var m := ["rifle", "espada", "", ""]
		m.append(ch)
		var s := Simulacao.new(m, m, k + 1)
		while s.resultado() < 0 and s.e.tick < 12000:
			s.passo(r1.pensar(s, 0), r2.pensar(s, 1))
			for ev in s.eventos:
				if ev[0] == "tiro": tiros += 1
				if ev[0] == "acerto": acertos += 1
			dist += absi(s.corpo(0).x - s.corpo(1).x) / 256
			dalt += absi(s.corpo(0).y - s.corpo(1).y) / 256
		dur += int(s.e.tick)
		zona += int(s.e.tick > Simulacao.TEMPO)
	print("%-7s %4.0fs  na zona %d/%d  distancia %d,%d  tiros %d  acertos %d" % [ch, dur / 60.0 / n, zona, n, dist / dur, dalt / dur, tiros / n, acertos / n])
	quit()
