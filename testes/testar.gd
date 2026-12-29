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
		if i % 9 == 0: c = [g.randi() & Simulacao.TUDO, g.randi() & Simulacao.TUDO]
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
	# colado no rival, nos dois sentidos, toda arma de tiro acerta
	for arma in ["rifle", "escopeta", "canhao", "laser", "chamas", "gancho", "teia"]:
		var errou := []
		for ch in Chassis.TABELA:
			for d in [-30, -20, -12, -8, -4, 0, 4, 8, 12, 20, 30]:
				var mont := ["", "", "", "", "aranha" if arma == "teia" else "padrao"]
				var sl: int = maxi(0, Armas.TABELA[arma].slot)
				if arma != "teia": mont[sl] = arma
				s = Simulacao.new(mont, ["", "", "", "", ch], 1)
				var eu: Dictionary = s.e.mechas[0]
				var ele: Dictionary = s.e.mechas[1]
				eu.x += 60 * 256
				ele.x = eu.x + d * 256
				eu.face = 1 if d >= 0 else -1
				var cheia: int = ele.vida
				for i in 40: s.passo(Simulacao.ESPECIAL if arma == "teia" else Simulacao.TIRO[sl], 0)
				if ele.vida == cheia: errou.append([ch, d])
		ok(errou.is_empty(), "colado, acerta com %s %s" % [arma, errou])
	_perigos(a)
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
	ok(s.e.mechas[1].vida < antes, "sem o braco direito ainda ha como atacar")
	_reserva(a)
	_corpo_a_corpo(a)
	_mira_livre(a)
	_vazios(a)
	# parede destrutivel
	s = Simulacao.new(["canhao", "", "", ""], a, 1)
	s.e.mechas[0].x = 24 * Simulacao.T
	var n0 := s.e.tiles.count(2) as int
	for i in 60: s.passo(Simulacao.TIRO[0], 0)
	ok(s.e.tiles.count(2) < n0, "canhao abre a parede")
	ok(s.solido(27 * Simulacao.T, 43 * Simulacao.T) == false, "arena livre antes da parede")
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
	ok(alto < 34 * Simulacao.T and absi(s.e.mechas[0].y - alto) < 40 * 256, "aereo sobe e paira")
	s = Simulacao.new(["rifle", "", "", "", "aranha"], a, 1)
	for i in 400: s.passo(Simulacao.ESQ | Simulacao.CIMA, 0)
	ok(s.e.mechas[0].y < 34 * Simulacao.T and s.e.mechas[0].agarra != 0, "aranha escala a parede")
	s = Simulacao.new(["rifle", "", "", "", "tanque"], a, 1)
	# tanque: sobe um andar (10 blocos) mesmo no peso maximo, nunca dois, e so de novo depois de recarregar
	for armas_t in [["rifle", "", "", ""], ["canhao", "escudo", "", ""], ["canhao", "espada", "", "minas"], ["", "", "", ""], ["canhao", "escudo", "morteiro", ""]]:
		s = Simulacao.new(armas_t + ["tanque"], a, 1)
		s.e.mechas[0].x = 24 * Simulacao.T
		s.e.mechas[0].y = 60 * Simulacao.T
		s.e.tiles.fill(0)
		for x in 96: s.e.tiles[60 * 96 + x] = 1
		alto = 60 * Simulacao.T
		var tempo_t := 0
		for i in 400:
			s.passo(Simulacao.PULO if i > 0 else 0, 0)
			if s.e.mechas[0].y < alto:
				alto = s.e.mechas[0].y
				tempo_t = i
		var sobe_t: float = 60 - float(alto) / Simulacao.T
		print("       tanque peso %d: %.1f blocos em %d ticks" % [s.peso_de(s.e.mechas[0]), sobe_t, tempo_t])
		ok(sobe_t > 10.3 and sobe_t < 16, "tanque sobe um andar e so um")
	# o jato dos outros alcanca o que as rotas prometem
	for ch in ["padrao", "esfera"]:
		s = Simulacao.new(["canhao", "escudo", "", "", ch], a, 1)
		s.e.mechas[0].y = 60 * Simulacao.T
		s.e.tiles.fill(0)
		for x in 96: s.e.tiles[60 * 96 + x] = 1
		alto = 60 * Simulacao.T
		for i in 400:
			s.passo(Simulacao.PULO if i > 0 else 0, 0)
			alto = mini(alto, s.e.mechas[0].y)
		print("       %s: %.1f blocos" % [ch, 60 - float(alto) / Simulacao.T])
		ok(alto < 45 * Simulacao.T, "%s sobe 15 blocos carregado" % ch)
	# BAIXO + PULO: todo chassi e o piloto descem pela plataforma; piso grosso nao deixa
	for ch in Chassis.TABELA.keys() + ["piloto"]:
		s = Simulacao.new(["rifle", "", "", "", ch if ch != "piloto" else "padrao"], a, 1)
		if ch == "piloto":
			s.passo(Simulacao.SAIR, 0)
			for i in 60: s.passo(0, 0)
		var b := s.corpo(0)
		b.x = 26 * Simulacao.T
		b.y = 27 * Simulacao.T
		b.vx = 0
		b.vy = 0
		s.passo(0, 0)
		var no_alto: bool = b.chao and b.y == 27 * Simulacao.T
		s.passo(Simulacao.BAIXO | Simulacao.PULO, 0)
		# andar para o lado no meio da plataforma nao pode prender ninguem
		for i in 90: s.passo(Simulacao.DIR if i < 20 else 0, 0)
		ok(no_alto and b.chao and b.passa < 0 and b.y == 44 * Simulacao.T and s._livre(b, b.x, b.y), "%s desce pela plataforma" % ch)
		b.x = 26 * Simulacao.T
		b.y = 60 * Simulacao.T
		b.vx = 0
		for i in 3: s.passo(0, 0)
		s.passo(Simulacao.BAIXO | Simulacao.PULO, 0)
		for i in 200: s.passo(0, 0)
		ok(b.y == 60 * Simulacao.T and b.passa < 0, "%s nao atravessa o fundo" % ch)
	# sair do robo no meio da plataforma nao prende nem o piloto nem o robo
	var livres := true
	for espera in range(1, 24):
		s = Simulacao.new(a, a, 1)
		var b := s.corpo(0)
		b.x = 26 * Simulacao.T
		b.y = 27 * Simulacao.T
		s.passo(0, 0)
		s.passo(Simulacao.BAIXO | Simulacao.PULO, 0)
		for i in espera: s.passo(0, 0)
		s.passo(Simulacao.SAIR, 0)
		for i in 120: s.passo(0, 0)
		var p: Dictionary = s.e.pilotos[0]
		livres = livres and p.chao and p.passa < 0 and b.passa < 0 and b.chao and s._livre(p, p.x, p.y) and s._livre(b, b.x, b.y)
	ok(livres, "sair do robo dentro da plataforma nao prende ninguem")
	# habilidades
	var esp := Simulacao.ESPECIAL
	s = Simulacao.new(["rifle", "", "", "", "padrao"], a, 1)
	var x_ini: int = s.e.mechas[0].x
	s.passo(esp, 0)
	s._tiro(1, "rifle", s.e.mechas[0].x, s.e.mechas[0].y - 5000, 0, 0)
	s._explodir(s.e.mechas[0].x, s.e.mechas[0].y - 5000, 40, 150, 1)
	for i in 5: s.passo(0, 0)
	ok(s.e.mechas[0].vida == 1200, "arrancada escapa de tiro e explosao")
	for i in 20: s.passo(0, 0)
	ok(s.e.mechas[0].x > x_ini + 60 * 256 and s.e.mechas[0].esp_t == 0, "arrancada leva para a frente e termina")
	s._ferir(s.e.mechas[0], 10, 0, 0, 1, "bala")
	ok(s.e.mechas[0].vida == 1190, "depois da arrancada volta a levar dano")
	var danos := []
	for segura in [0, esp]:
		s = Simulacao.new(["canhao", "", "", "", "tanque"], a, 1)
		s.e.mechas[1].x = s.e.mechas[0].x + 110 * 256
		for i in 20: s.passo(segura, 0)
		x_ini = s.e.mechas[0].x
		for i in 45: s.passo(segura | Simulacao.TIRO[0], 0)
		danos.append(1200 - int(s.e.mechas[1].vida))
		if segura: ok(s.e.mechas[0].x == x_ini and s.firme(s.e.mechas[0]), "fincado nao recua")
		var antes_t: int = s.e.mechas[0].vida
		s._ferir(s.e.mechas[0], 90, 0, 0, 1, "bala")
		danos.append(antes_t - int(s.e.mechas[0].vida))
	ok(danos[2] > danos[0] and danos[0] > 0 and danos[3] == 60 and danos[1] == 90, "fincado bate mais e apanha menos")
	for i in 5: s.passo(Simulacao.DIR, 0)
	ok(s.e.mechas[0].esp_t == 0, "soltar o botao tira as garras")
	var andou := []
	for solta in [0, esp]:
		s = Simulacao.new(["", "", "", "", "aranha"], a, 1)
		s.e.mechas[1].x = s.e.mechas[0].x + 110 * 256
		for i in 25: s.passo(solta, 0)
		if solta: ok(s.e.mechas[1].lento > 100, "teia prende o rival")
		x_ini = s.e.mechas[1].x
		for i in 25: s.passo(0, Simulacao.DIR)
		andou.append(s.e.mechas[1].x - x_ini)
	ok(andou[1] < andou[0] * 2 / 3, "rival na teia anda devagar")
	for i in 170: s.passo(0, 0)
	ok(s.e.mechas[1].lento == 0, "a teia acaba")
	s = Simulacao.new(["rifle", "", "", "", "esfera"], a, 1)
	s.e.mechas[1].x = s.e.mechas[0].x + 60 * 256
	s._tiro(1, "minas", s.e.mechas[0].x + 5000, s.e.mechas[0].y - 2000, 0, 0)
	x_ini = s.e.mechas[1].x
	s.passo(esp, 0)
	ok(s.e.tiros.is_empty(), "pulso apaga tiros e minas")
	for i in 20: s.passo(0, 0)
	ok(s.e.mechas[1].x > x_ini + 40 * 256 and s.e.mechas[1].vida < 1200, "pulso empurra o rival")
	s = Simulacao.new(["rifle", "", "", "", "aereo"], a, 1)
	s.e.mechas[0].y -= 50 * 256   # abaixo da plataforma
	s.e.mechas[0].voo = true
	s.e.mechas[0].chao = false
	s.e.mechas[1].x = s.e.mechas[0].x + 70 * 256
	s.passo(esp, 0)
	for i in 30: s.passo(0, 0)
	ok(s.e.mechas[1].vida <= 1090 and s.e.mechas[0].voo and s.e.mechas[0].esp_t == 0, "rasante acerta e volta a voar")
	s.e.mechas[0].energia = 50
	s.e.mechas[0].esp = 0
	s.passo(esp, 0)
	ok(s.e.mechas[0].esp_t == 0, "sem energia nao ha habilidade")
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
	s = Simulacao.new(a, a, 1)
	for campo in ["x", "y"]: s.e.mechas[2][campo] = s.e.mechas[0][campo]
	for i in 6: s.passo(Simulacao.SAIR if i in [0, 4] else 0, 0)
	ok(s.e.pilotos[0].dentro == 2, "com dois robos juntos, entra no outro")
	# laser: atravessa caixote e dois alvos, e para na parede
	s = Simulacao.new(["laser", "", "", "", "padrao"], a, 1)
	s.e.mechas[0].x = 22 * Simulacao.T
	s.e.mechas[1].x = 32 * Simulacao.T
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
	ok(topo_t < 42 * Simulacao.T, "gancho ergue o tanque")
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
		bom = bom and not s.solido(48 * Simulacao.T, Simulacao.CAIXA_Y * Simulacao.T)
		ok(bom, "fase %s esta correta" % Fases.TABELA[f].nome)
	# rotas: jato e piloto chegam a qualquer robo vazio; todo chassi alcanca o rival no chao
	for f in Fases.TABELA.size():
		s = Simulacao.new(a, a, 1, f)
		var bom := true
		for tipo in ["jato", "piloto", "aranha", "tanque"]:
			var g2 := Rotas.de(f, tipo)
			var m0: Dictionary = s.e.mechas[0]
			var destinos := [[s.e.mechas[1].x, s.e.mechas[1].y]]
			if tipo in ["jato", "piloto"]:
				# todo lugar onde um robo vazio pode aparecer, dos dois lados
				for p in Simulacao.pisos_livres(s.e.tiles, Fases.TABELA[f].chao):
					for x in [p[0], p[1], 96 - p[0], 96 - p[1]]: destinos.append([x * Simulacao.T, p[2] * Simulacao.T])
			for o in destinos:
				bom = bom and not g2.get_id_path(Rotas.ponto(g2, m0.x, m0.y), Rotas.ponto(g2, o[0], o[1])).is_empty()
		ok(bom, "rotas da fase %s" % Fases.TABELA[f].nome)
		# todo chassi vai do inicio a qualquer piso e volta: ninguem fica preso embaixo
		for tipo in ["jato", "piloto", "aranha", "tanque"]:
			var g3 := Rotas.de(f, tipo)
			var ini := Rotas.ponto(g3, s.e.mechas[0].x, s.e.mechas[0].y)
			var ruins := []
			for id in g3.get_point_ids():
				if id % 96 > 48 or g3.get_point_weight_scale(id) > 1 or s.e.tiles[id + 96] != 1: continue   # so piso firme: caixote quebra
				if g3.get_id_path(ini, id).is_empty() or g3.get_id_path(id, ini).is_empty(): ruins.append(Vector2i(id % 96, id / 96))
			ok(ruins.is_empty(), "%s alcanca todos os pisos de %s %s" % [tipo, Fases.TABELA[f].nome, ruins.slice(0, 12)])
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

## Arena vazia, so com o fundo e as paredes, para medir movimento
func _plana(m1: Array, m2: Array, dist: int, x := 40) -> Simulacao:
	var s := Simulacao.new(m1, m2, 1)
	s.e.tiles.fill(0)
	for i in 96: s.e.tiles[60 * 96 + i] = 1
	for i in 64:
		s.e.tiles[i * 96 + 1] = 1
		s.e.tiles[i * 96 + 94] = 1
	s.e.mechas.resize(2)
	for k in 2:
		s.e.mechas[k].x = x * Simulacao.T + k * dist * 256
		s.e.mechas[k].y = 60 * Simulacao.T
	return s

## Arma de reserva: aparece sem bala, sem arma ou sem braco; pega o piloto; some com a chave desligada
func _reserva(a: Array) -> void:
	var S := Simulacao
	for ch in Chassis.TABELA:
		var id := "casco_" + String(ch)
		var nome: String = ch + ": reserva "
		for caso in ["sem bala", "sem arma", "sem braco"]:
			var s := _plana(["" if caso == "sem arma" else "rifle", "", "", "", ch], a, 150)
			var m: Dictionary = s.e.mechas[0]
			if caso == "sem bala": m.armas[0].mun = 0
			if caso == "sem braco": s._ferir_braco(m, 0, 9999)
			for i in 120: s.passo(S.TIRO[0], 0)
			ok(s.e.mechas[1].vida < s.e.mechas[1].vida_max, nome + caso)
		# tiro reto no piloto em pe no chao, de perto e de longe
		for d in [40, 150, 280]:
			var s := _plana(["", "", "", "", ch], a, d)
			s.e.pilotos[1].dentro = -1
			s.e.pilotos[1].x = s.e.mechas[1].x
			s.e.pilotos[1].y = s.e.mechas[1].y
			s.e.mechas[1].morto = true
			for i in 90: s.passo(S.TIRO[0], 0)
			ok(s.e.pilotos[1].vida <= 0, nome + "acerta o piloto a %d px" % d)
		var r: Dictionary = Armas.TABELA[id]
		var f: Dictionary = Armas.TABELA.rifle
		ok(int(r.dano) * int(f.recarga) < int(f.dano) * int(r.recarga) * 3 / 4, nome + "e mais fraca que o rifle")
	# com bala, vale a arma do braco
	var s := _plana(["rifle", "", "", "", "tanque"], a, 150)
	s.passo(S.TIRO[0], 0)
	ok(s.e.tiros[0].id == "rifle", "com bala, atira com o rifle")
	# braco esquerdo sem bala soca; com bala de novo, volta a arma
	for ch in Chassis.TABELA:
		s = _plana(["rifle", "chamas", "", "", ch], a, 48)
		s.e.mechas[0].armas[1].mun = 0
		var golpes := 0
		for i in 45:
			s.passo(S.TIRO[1] if i == 1 else 0, 0)
			for ev in s.eventos: golpes += int(ev[0] == "golpe")
		ok(golpes == 1 and s.e.mechas[0].armas[1].id == "chamas", ch + ": lanca-chamas sem bala vira soco e continua na mao")
	for i in 60: s.passo(0, 0)
	s.e.mechas[0].armas[1].mun = 5
	s.passo(S.TIRO[1], 0)
	ok(s.e.mechas[0].soco == 0 and s.e.mechas[0].armas[1].mun == 4, "com municao, o lanca-chamas volta")
	s = _plana(["rifle", "chamas", "", "", "padrao"], a, 48)
	s.e.mechas[0].armas[1].mun = 1
	for i in 60: s.passo(S.TIRO[1], 0)
	ok(s.e.mechas[0].armas[1].mun == 0 and s.e.mechas[0].rec[1] == 0, "segurar o botao quando a bala acaba nao solta soco sem querer")
	Armas.reserva_ligada = false
	s = _plana(["rifle", "chamas", "", "", "padrao"], a, 48)
	s.e.mechas[0].armas[1].mun = 0
	s.passo(S.TIRO[1], 0)
	ok(s.e.mechas[0].soco == 0, "chave desligada: lanca-chamas sem bala nao soca")
	s = _plana(["rifle", "", "", "", "tanque"], a, 150)
	s.e.mechas[0].armas[0].mun = 0
	for i in 60: s.passo(S.TIRO[0], 0)
	ok(s.e.tiros.is_empty(), "chave desligada: sem bala, nao atira")
	s = _plana(["", "", "", "", "tanque"], a, 150)
	s.passo(S.TIRO[0], 0)
	ok(s.e.mechas[0].soco > 0, "chave desligada: braco vazio volta ao soco")
	Armas.reserva_ligada = true

func _corpo_a_corpo(a: Array) -> void:
	for ch in Chassis.TABELA:
		for caso in [["espada", Simulacao.TIRO[1]], ["", Simulacao.TIRO[1]]]:
			var nome := "%s %s" % [ch, "espada" if caso[0] else "soco"]
			var meu := ["", caso[0], "", "", ch]
			# parado e atacando sem parar: nao sai do lugar
			var s := _plana(meu, a, 400)
			var x0: int = s.e.mechas[0].x
			for i in 180: s.passo(caso[1] if i % 2 else 0, 0)
			ok(absi(s.e.mechas[0].x - x0) < 256, nome + ": atacar parado nao avanca")
			# acertou: os dois se afastam e o golpe seguinte ja nao alcanca
			s = _plana(meu, a, 48)
			var d0: int = s.e.mechas[1].x - s.e.mechas[0].x
			for i in 45: s.passo(caso[1] if i == 1 else 0, 0)
			var d1: int = s.e.mechas[1].x - s.e.mechas[0].x
			ok(s.e.mechas[1].vida < 1200 and s.e.mechas[0].x < x0 and d1 > d0 + 25 * 256, nome + ": o golpe afasta os dois (%d para %d px)" % [d0 / 256, d1 / 256])
			# perseguindo e batendo contra quem foge, e contra quem esta no canto sem reagir
			var golpes := [0, 0]
			for canto in 2:
				s = _plana(meu, a, 48, 40 if canto == 0 else 89)
				for i in 300:
					s.passo(Simulacao.DIR | (caso[1] if i % 2 else 0), Simulacao.DIR if canto == 0 else 0)
					for ev in s.eventos: golpes[canto] += int(ev[0] == "golpe")
			ok(golpes[0] <= (2 if caso[0] else 4) and golpes[1] <= 5, nome + ": quem foge escapa (%d golpes em 5 s; no canto, parado, %d)" % [golpes[0], golpes[1]])
	# piloto: mais lento que qualquer robo, mesmo com o peso maximo
	var lento := 9999
	for ch in Chassis.TABELA:
		var d: Dictionary = Chassis.TABELA[ch]
		lento = mini(lento, int(d.vel) - int(d.peso) * (2 if ch == "tanque" else 4))
	ok(Simulacao.VEL_PILOTO < lento, "piloto e mais lento que qualquer robo (%d x %d)" % [Simulacao.VEL_PILOTO, lento])
	var s := _plana(a, a, 400)
	s.passo(Simulacao.SAIR, 0)
	for i in 60: s.passo(0, 0)
	var alto: int = s.e.pilotos[0].y
	for i in 400:
		s.passo(Simulacao.PULO if i else 0, 0)
		alto = mini(alto, s.e.pilotos[0].y)
	ok(60 * Simulacao.T - alto > 14 * Simulacao.T, "piloto ainda sobe os 14 blocos que as rotas prometem (%.1f)" % (60 - float(alto) / Simulacao.T))

func _mira_livre(a: Array) -> void:
	var S := Simulacao
	var s := _plana(a, a, 400)
	var bom := true
	for d in 128:
		s.passo(S.MIRAR | d << S.MIRA_BIT, 0)
		var v := S.vetor(d)
		bom = bom and s.e.mechas[0].mira == d and (v.x == 0 or s.e.mechas[0].face == signi(v.x))
		bom = bom and absf(Vector2(v).length() - 256) < 2 and posmod(S.direcao_para(v.x, v.y) - d + 1, 128) < 3
	ok(bom, "mira livre aponta nas 128 direcoes")
	var x0: int = s.e.mechas[0].x
	for i in 30: s.passo(S.MIRAR | S.ESQ, 0)
	ok(s.e.mechas[0].x < x0 and s.e.mechas[0].face == 1, "anda para tras sem deixar de mirar")
	s.e.tiros.clear()
	s.passo(S.MIRAR | 100 << S.MIRA_BIT | S.TIRO[0], 0)
	ok(s.e.tiros.size() == 1 and s.e.tiros[0].vy < 0 and s.e.tiros[0].vx > 0, "o tiro sai para onde se mira")
	# na pausa de impacto os botoes somam, mas a direcao nao pode misturar
	s.e.pausa = 2
	s.passo(S.MIRAR | 3 << S.MIRA_BIT | S.PULO, 0)
	s.passo(S.MIRAR | 12 << S.MIRA_BIT, 0)
	s.passo(S.MIRAR | 16 << S.MIRA_BIT, 0)
	ok(s.e.mechas[0].mira == 16 and s.e.mechas[0].vy < 0, "pausa de impacto nao estraga a mira")
	s = _plana(["rifle", "", "", "", "padrao"], a, 400)
	x0 = s.e.mechas[0].x
	for i in 12: s.passo(S.MIRAR | S.ESQ | S.ESPECIAL, 0)
	ok(s.e.mechas[0].x < x0 - 40 * 256, "arrancada vai para onde se anda, nao para a mira")
	s.passo(S.SAIR, 0)
	s.passo(S.MIRAR | 64 << S.MIRA_BIT, 0)
	ok(s.e.pilotos[0].mira == 64 and s.e.pilotos[0].face == -1, "piloto tambem mira com o mouse")

## Perigos das fases: aviso antes, dano com limite, piloto nunca morre, os dois lados iguais
func _perigos(a: Array) -> void:
	ok(Perigos.lista(0, 500).is_empty(), "posto avancado nao tem perigo")
	for f in range(1, Fases.TABELA.size()):
		var nome: String = Fases.TABELA[f].nome
		var tipo: String = Fases.TABELA[f].perigo.tipo
		var d: Dictionary = Perigos.TIPOS[tipo]
		var antes := {}
		var avisa := true
		var igual := true
		for t in d.ciclo * 2:
			var ps := Perigos.lista(f, t)
			for k in ps.size():
				if ps[k][1] == Perigos.ATIVO and antes.get(k, 2) == Perigos.QUIETO: avisa = false
				antes[k] = ps[k][1]
			if tipo != "trem":
				var soma := 0
				for p in ps: soma += p[2] + p[4] - Perigos.LARG * Perigos.T
				igual = igual and soma == 0
		ok(avisa and d.aviso >= 45, "%s avisa antes" % nome)
		ok(igual, "%s igual dos dois lados" % nome)
		var ps := Perigos.lista(f, 0)
		for p in ps:
			for ch in ["padrao", "tanque", "aranha", "esfera", "aereo", "piloto", "vazio", "desligado"]:
				var s := Simulacao.new(["rifle", "escudo", "", "", ch if Chassis.TABELA.has(ch) else "padrao"], a, 1, f, ch != "desligado")
				var b: Dictionary = s.e.mechas[0]
				b.x = (p[2] + p[4]) / 2
				b.y = p[5]
				if ch in ["piloto", "vazio"]: s._ejetar(0, 0)
				if ch == "vazio":
					s.e.pilotos[0].x = 7 * Simulacao.T
					s.e.pilotos[0].y = Fases.TABELA[f].chao * Simulacao.T
				if ch == "piloto":
					s.e.mechas[0].x = 5 * Simulacao.T
					b = s.e.pilotos[0]
					b.y = p[5]
				var vida: int = b.vida
				var moveu := false
				for i in d.ciclo:
					var x0: int = b.x
					s.passo(0, 0)
					moveu = moveu or absi(b.x - x0) > 600
				if ch in ["piloto", "vazio", "desligado"]: ok(b.vida == vida, "%s: %s nao perde vida" % [nome, ch])
				else: ok(b.vida < vida and vida - b.vida <= 260, "%s: %s perde %d" % [nome, ch, vida - b.vida])
				if tipo == "trem" and ch != "desligado": ok(moveu, "trem arremessa %s" % ch)
	# o robo esperto sai de cima; o recruta apanha mais
	for f in range(1, Fases.TABELA.size()):
		var perdas := []
		for n in 3:
			var perdeu := 0
			for p in Perigos.lista(f, 0):
				for ch in Chassis.TABELA:
					var s := Simulacao.new(["", "espada", "", "", ch], a, 1, f)
					var bot := Robo.new(3, n)
					var m: Dictionary = s.e.mechas[0]
					m.x = (p[2] + p[4]) / 2
					m.y = p[5]
					s.e.mechas[1].x = m.x + 40 * 256
					s.e.mechas[1].y = m.y
					for i in Perigos.TIPOS[p[0]].ciclo:
						s.passo(bot.pensar(s, 0), 0)
						perdeu += int(s.eventos.any(func(ev): return ev[0] == "acerto" and absi(ev[1] - m.x) < 256 and ev[3] in [14, 16, 150]))
			perdas.append(perdeu)
		print("  robo no perigo de %s, acertos por nivel: %s" % [Fases.TABELA[f].nome, perdas])

func _vazios(a: Array) -> void:
	for f in Fases.TABELA.size():
		var onde := {}
		var tipos := {}
		var bom := true
		for k in 200:
			var s := Simulacao.new(a, a, k * 7919 + 1, f)
			var m: Dictionary = s.e.mechas[2]
			var n: Dictionary = s.e.mechas[3]
			for r in [m, n]:
				bom = bom and s._livre(r, r.x, r.y) and not s._livre(r, r.x, r.y + 256) and r.armas[0].id != ""
				tipos[r.ch] = true
			bom = bom and m.ch != n.ch and m.x + n.x == 96 * Simulacao.T and m.y == n.y
			onde[Vector2i(m.x, m.y)] = true
		ok(bom and onde.size() > 40 and tipos.size() == 5, "robos vazios mudam de tipo e de lugar em %s (%d lugares)" % [Fases.TABELA[f].nome, onde.size()])
