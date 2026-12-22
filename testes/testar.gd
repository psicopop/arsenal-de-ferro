extends SceneTree
## godot --headless --path . -s res://testes/testar.gd
## Para dividir as lutas em processos: acrescente  -- 0 4  (parte 0 de 4)
var falhas := 0

func ok(cond: bool, nome: String) -> void:
	print(("ok     " if cond else "FALHOU ") + nome)
	if not cond: falhas += 1

func _init() -> void:
	var a := ["rifle", "espada", "misseis", "minas"]
	ok(Armas.valida(a), "montagem padrao e valida")
	ok(not Armas.valida(["canhao", "escudo", "morteiro", ""]), "peso acima do limite e recusado")
	# mesmo resultado com os mesmos comandos, inclusive apos salvar e restaurar
	var s1 := Simulacao.new(a, ["canhao", "escudo", "", "minas"], 5)
	var s2 := Simulacao.new(a, ["canhao", "escudo", "", "minas"], 5)
	var g := RandomNumberGenerator.new()
	g.seed = 3
	var com := []
	var c := [0, 0]
	for i in 1200:
		if i % 9 == 0: c = [g.randi() & 1023, g.randi() & 1023]
		com.append(c.duplicate())
	for x in com: s1.passo(x[0], x[1])
	for i in 600: s2.passo(com[i][0], com[i][1])
	var copia := s2.salvar()
	for i in 90: s2.passo(0, 0)
	s2.restaurar(copia)
	for i in range(600, 1200): s2.passo(com[i][0], com[i][1])
	ok(s1.resumo() == s2.resumo(), "simulacao repete igual apos restaurar")
	# tiro atinge
	var s := Simulacao.new(a, a, 1)
	s.e.mechas[1].x = s.e.mechas[0].x + 100 * 256
	for i in 60: s.passo(Simulacao.TIRO[0], 0)
	ok(s.e.mechas[1].vida < 1200, "rifle causa dano")
	# escudo reduz
	var sem := 1200 - int(s.e.mechas[1].vida)
	s = Simulacao.new(a, ["rifle", "escudo", "", ""], 1)
	s.e.mechas[1].x = s.e.mechas[0].x + 100 * 256
	for i in 60: s.passo(Simulacao.TIRO[0], Simulacao.TIRO[1])
	ok(1200 - int(s.e.mechas[1].vida) < sem / 3, "escudo bloqueia pela frente")
	# braco, coleta e investida
	s = Simulacao.new(["", "espada", "", ""], a, 1)
	s._ferir_braco(s.e.mechas[1], 0, 999)
	ok(s.e.itens.size() == 1 and s.e.mechas[1].armas[0].id == "", "braco perdido derruba a arma")
	s.e.mechas[0].x = s.e.itens[0].x
	s.e.itens[0].vx = 0
	for i in 60: s.passo(0, 0)
	ok(s.e.mechas[0].armas[0].id == "rifle", "rival recolhe a arma")
	s.e.mechas[0].x = s.e.mechas[1].x - 50 * 256
	s.e.mechas[1].face = -1
	s._ferir_braco(s.e.mechas[0], 0, 999)
	var antes: int = s.e.mechas[1].vida
	s.passo(Simulacao.TIRO[0], 0)
	for i in 20: s.passo(0, 0)
	ok(s.e.mechas[1].vida < antes, "sem braco ainda ha investida")
	# parede destrutivel
	s = Simulacao.new(["canhao", "", "", ""], a, 1)
	s.e.mechas[0].x = 24 * Simulacao.T
	var n0 := s.e.tiles.count(2) as int
	for i in 60: s.passo(Simulacao.TIRO[0], 0)
	ok(s.e.tiles.count(2) < n0, "canhao abre a parede")
	ok(s.solido(27 * Simulacao.T, 29 * Simulacao.T) == false, "arena livre antes da parede")
	# paredes: rifle abre passagem em 3 tiros, tanque atropela, bola fura
	for caso in [["rifle", "padrao", 45, Simulacao.TIRO[0] | Simulacao.TRAVA], ["", "tanque", 60, Simulacao.DIR], ["", "esfera", 60, Simulacao.DIR | Simulacao.TRAVA]]:
		s = Simulacao.new([caso[0], "", "", "", caso[1]], a, 1)
		s.e.mechas[0].x = 24 * Simulacao.T
		for i in caso[2]: s.passo(caso[3], 0)
		for i in 80: s.passo(Simulacao.DIR | (Simulacao.TRAVA if caso[1] == "esfera" else 0), 0)
		ok(s.e.mechas[0].x > 30 * Simulacao.T, "%s atravessa a parede" % caso[1])
	# movimentos proprios
	s = Simulacao.new(["rifle", "", "", "", "aereo"], a, 1)
	s.passo(Simulacao.PULO, 0)
	for i in 100: s.passo(Simulacao.CIMA, 0)
	var alto: int = s.e.mechas[0].y
	for i in 60: s.passo(0, 0)
	ok(alto < 20 * Simulacao.T and absi(s.e.mechas[0].y - alto) < 40 * 256, "aereo sobe e paira")
	s = Simulacao.new(["rifle", "", "", "", "aranha"], a, 1)
	for i in 400: s.passo(Simulacao.ESQ | Simulacao.CIMA, 0)
	ok(s.e.mechas[0].y < 20 * Simulacao.T and s.e.mechas[0].agarra != 0, "aranha escala a parede")
	s = Simulacao.new(["rifle", "", "", "", "tanque"], a, 1)
	alto = 9999999
	for i in 200:
		s.passo(Simulacao.PULO if i > 0 else 0, 0)
		alto = mini(alto, s.e.mechas[0].y)
	ok(alto > 26 * Simulacao.T, "tanque nao voa")
	# piloto: sai, rouba outro robo, sobrevive a explosao e so perde ao morrer
	s = Simulacao.new(a, a, 1)
	s.passo(Simulacao.SAIR, 0)
	ok(s.a_pe(0) and s.e.mechas[0].piloto == -1, "piloto sai do robo")
	for i in 40: s.passo(0, 0)
	s.e.pilotos[0].x = s.e.mechas[2].x
	s.e.pilotos[0].y = s.e.mechas[2].y
	s.passo(Simulacao.SAIR, 0)
	ok(s.e.pilotos[0].dentro == 2 and s.corpo(0) == s.e.mechas[2], "piloto entra em outro robo")
	s.passo(0, 0)
	s.e.mechas[2].vida = 0
	s.passo(0, 0)
	ok(s.a_pe(0) and s.e.mechas[2].morto and s.resultado() == -1, "robo destruido ejeta o piloto")
	s._ferir(s.e.pilotos[0], 999, 0, 0, 1, "bala")
	ok(s.e.pilotos[0].vida == Simulacao.VIDA_PILOTO, "ejecao protege por um instante")
	for i in 100: s.passo(0, 0)
	s._ferir(s.e.pilotos[0], 12, 0, 0, 1, "bala")
	ok(s.resultado() == 1, "um tiro mata o piloto a pe")
	# laser: atravessa caixote e dois alvos, e para na parede
	s = Simulacao.new(["laser", "", "", "", "padrao"], a, 1)
	s.e.mechas[0].x = 22 * Simulacao.T
	s.e.mechas[1].x = 36 * Simulacao.T
	for i in 45: s.passo(Simulacao.TIRO[0], 0)
	ok(s.e.mechas[1].vida < 1200 - 100, "laser atravessa caixote")
	ok(s.e.mechas[0].energia < 1000 and s.e.mechas[0].armas[0].mun == -1, "laser gasta energia, nao municao")
	# lanca-chamas queima mesmo depois de parar
	s = Simulacao.new(["", "chamas", "", "", "padrao"], a, 1)
	s.e.mechas[1].x = s.e.mechas[0].x + 60 * 256
	for i in 30: s.passo(Simulacao.TIRO[1], 0)
	for i in 25: s.passo(0, 0)
	var quente: int = s.e.mechas[1].vida
	for i in 60: s.passo(0, 0)
	ok(quente < 1200 and s.e.mechas[1].vida < quente, "chamas continuam queimando")
	# gancho puxa o rival e leva o robo ate a parede
	s = Simulacao.new(["", "gancho", "", "", "padrao"], a, 1)
	s.e.mechas[1].x = s.e.mechas[0].x + 150 * 256
	for i in 45: s.passo(Simulacao.TIRO[1] if i == 0 else 0, 0)
	ok(s.e.mechas[1].x - s.e.mechas[0].x < 100 * 256, "gancho puxa o rival")
	s = Simulacao.new(["", "gancho", "", "", "tanque"], a, 1)
	s.e.mechas[0].x = 14 * Simulacao.T
	var topo_t: int = s.e.mechas[0].y
	for i in 60:
		s.passo(Simulacao.CIMA | (Simulacao.TIRO[1] if i == 2 else 0), 0)
		topo_t = mini(topo_t, s.e.mechas[0].y)
	ok(topo_t < 28 * Simulacao.T, "gancho ergue o tanque")
	# pausa de impacto: congela, e um toque durante ela nao se perde
	s = Simulacao.new(["", "espada", "", ""], a, 1)
	s.e.mechas[1].x = s.e.mechas[0].x + 50 * 256
	while s.e.pausa == 0 and s.e.tick < 60: s.passo(Simulacao.TIRO[1], 0)
	var tk: int = s.e.tick
	ok(s.e.pausa >= 5, "golpe forte congela a luta")
	s.passo(0, Simulacao.SAIR)
	while s.e.pausa > 0: s.passo(0, 0)
	ok(s.e.tick == tk, "tempo parado durante o impacto")
	s.passo(0, 0)
	ok(s.a_pe(1), "botao apertado na pausa ainda vale")
	# fases: lugares livres, simetria e fundo espelhado
	for f in Fases.TABELA.size():
		s = Simulacao.new(a, a, 1, f)
		var bom := true
		for m in s.e.mechas: bom = bom and s._livre(m, m.x, m.y) and not s._livre(m, m.x, m.y + 256)
		for y in Simulacao.ALT:
			for x in 48: bom = bom and s.e.tiles[y * 96 + x] == s.e.tiles[y * 96 + 95 - x]
		bom = bom and not s.solido(48 * Simulacao.T, 10 * Simulacao.T)
		ok(bom, "fase %s esta correta" % Fases.TABELA[f].nome)
	# rotas: jato e piloto chegam a qualquer robo vazio; todo chassi alcanca o rival no chao
	for f in Fases.TABELA.size():
		s = Simulacao.new(a, a, 1, f)
		var bom := true
		for tipo in ["jato", "piloto", "aranha", "tanque"]:
			var g2 := Rotas.de(f, tipo)
			var m0: Dictionary = s.e.mechas[0]
			for k in ([1, 2, 3] if tipo in ["jato", "piloto"] else [1]):
				var o: Dictionary = s.e.mechas[k]
				bom = bom and not g2.get_id_path(Rotas.ponto(g2, m0.x, m0.y), Rotas.ponto(g2, o.x, o.y)).is_empty()
		ok(bom, "rotas da fase %s" % Fases.TABELA[f].nome)
	ok(Robo.new(1, 2)._vantagem(["escopeta", "", "", "", "padrao"], ["canhao", "", "", "", "padrao"]) > Robo._vantagem(["", "escudo", "", "", "padrao"], ["canhao", "", "", "", "padrao"]), "robo sabe o que responde a artilharia")
	# lutas entre robos: sempre terminam; mede equilibrio
	var pts := {}
	var res := [0, 0, 0]
	var dur := 0
	var bracos := 0
	var entradas := 0
	var longa := 0
	var args := OS.get_cmdline_user_args()
	var parte := int(args[0]) if args.size() == 2 else 0
	var partes := int(args[1]) if args.size() == 2 else 1
	var lutas := 120 / partes
	for q in lutas:
		var k := q * partes + parte
		var r1 := Robo.new(k * 2 + 1)
		var r2 := Robo.new(k * 2 + 2)
		var m1 := r1.montar()
		var m2 := r2.montar()
		s = Simulacao.new(m1, m2, k + 1, k % Fases.TABELA.size())
		while s.resultado() < 0 and s.e.tick < 20000:
			s.passo(r1.pensar(s, 0), r2.pensar(s, 1))
			for ev in s.eventos: 
				if ev[0] == "braco": bracos += 1
				if ev[0] == "entrou": entradas += 1
		var r := s.resultado()
		if r < 0:
			ok(false, "luta %d nao terminou" % k)
			continue
		res[r] += 1
		dur += int(s.e.tick)
		longa = maxi(longa, s.e.tick)
		for lado in 2:
			for id in [m1, m2][lado]:
				if id == "": continue
				if not pts.has(id): pts[id] = [0, 0]
				pts[id][1] += 1
				if r == lado: pts[id][0] += 1
	print("lutas=%d vitorias=%s duracao media=%.0fs bracos/luta=%.1f entradas/luta=%.1f mais longa=%ds" % [lutas, res, dur / 60.0 / lutas, float(bracos) / lutas, float(entradas) / lutas, longa / 60])
	for id in pts: print("  %-9s %3d%% de %d" % [id, 100 * pts[id][0] / pts[id][1], pts[id][1]])
	print("FALHAS: %d" % falhas)
	quit(1 if falhas else 0)
