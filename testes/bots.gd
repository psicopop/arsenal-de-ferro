extends SceneTree
## Mede os bots. godot --headless --path . -s res://testes/bots.gd -- FASE NIVEL1 NIVEL2 [LUTAS] [sem]
## "sem" desliga a arma de reserva dos chassis, para comparar.
## "caca" = segundos ate o primeiro dano; "arrasto" = parte do tempo sem linha de tiro.
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	Armas.reserva_ligada = not "sem" in a
	var fase := a[0].to_int()
	var lutas := a[3].to_int() if a.size() > 3 else 24
	var res := [0, 0, 0]
	var dur := 0
	var caca := 0
	var entradas := 0
	var zona := 0
	var longe := 0
	var usec := 0
	var pior := 0
	var ch := {}
	var ar := {}
	var a2 := {}
	for k in lutas:
		# alterna os lados para nao medir vantagem de posicao
		var troca := k % 2
		var b := [Robo.new(k * 2 + 1, a[1 + troca].to_int()), Robo.new(k * 2 + 2, a[2 - troca].to_int())]
		var m := [b[0].montar(), b[1].montar()]
		var s := Simulacao.new(m[0], m[1], k + 1, fase)
		var viu := false
		while s.resultado() < 0 and s.e.tick < 13000:
			var t0 := Time.get_ticks_usec()
			var c0: int = b[0].pensar(s, 0)
			var t1 := Time.get_ticks_usec()
			if s.e.tick > 60: pior = maxi(pior, t1 - t0)
			usec += t1 - t0
			s.passo(c0, b[1].pensar(s, 1))
			for ev in s.eventos:
				if ev[0] == "entrou": entradas += 1
				if ev[0] == "acerto" and not viu:
					viu = true
					caca += int(s.e.tick)
			longe += int(b[0]._barreira(s, s.corpo(0).x, s.corpo(0).y - s.corpo(0).alt / 2, s.corpo(1).x, s.corpo(1).y - s.corpo(1).alt / 2) == 1)
		var r := s.resultado()
		if r == 2 or r < 0: res[2] += 1
		else: res[r if troca == 0 else 1 - r] += 1
		for l in 2:
			if not ch.has(m[l][4]): ch[m[l][4]] = [0, 0]
			ch[m[l][4]][1] += 1
			for w in m[l].slice(0, 4):
				if w == "": continue
				if not ar.has(w): ar[w] = [0, 0]
				ar[w][1] += 1
				if r == l: ar[w][0] += 1
				# so o segundo nivel pedido
				if l == 1 - troca:
					if not a2.has(w): a2[w] = [0, 0]
					a2[w][1] += 1
					if r == l: a2[w][0] += 1
			if r == l: ch[m[l][4]][0] += 1
		dur += int(s.e.tick)
		zona += int(s.e.tick > Simulacao.TEMPO)
	print("fase %d nivel %s x %s: vitorias %s  duracao %3ds  caca %.1fs  arrasto %d%%  zona %d/%d  entradas %.1f  cpu %dus (pior %d) %s" % [fase, a[1], a[2], res, dur / 60 / lutas, caca / 60.0 / lutas, 100 * longe / dur, zona, lutas, float(entradas) / lutas, usec / dur, pior, ch])
	print("nivel2 ", JSON.stringify(a2))
	print("armas ", JSON.stringify(ar))
	quit()
