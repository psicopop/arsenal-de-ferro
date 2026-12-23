extends SceneTree
## Gera os PNGs de res://arte. Rodar de novo SOBRESCREVE as imagens:
## godot --headless --path . -s res://ferramentas/gerar_arte.gd
## Com nomes no fim (-- laser gancho), gera so essas pecas.
const COR := {
	"p1": {"a": "5a9cf5", "b": "3a66c4", "v": "ffd24a", "c": "e6e2d6"},
	"p2": {"a": "f5664c", "b": "b8343e", "v": "7dffd0", "c": "f0dcb4"},
	"p3": {"a": "5fc46a", "b": "2f8048", "v": "ffb0e0", "c": "e8ecd0"},
	"p4": {"a": "f2c23e", "b": "b5741f", "v": "6ad0ff", "c": "fbf1d0"},
	"p0": {"a": "a0ab8c", "b": "6e7a62", "v": "5a6070", "c": "b8b8a8"}}
const FIXO := {"g": "98a3b6", "d": "626b80", "k": "33374a", "w": "c9d2d9", "y": "d9a441", "e": "8be9ff", "r": "e0503c"}
const FORA := "14141f"

## Seis tons por cor: sombras puxam para o azul, luzes para o amarelo
func _rampa(c: Color) -> Array:
	var o := []
	for k in 6:
		var x: Color = Color(c.r, c.g, c.b) * [.34, .52, .76, 1.0, 1.2, 1.42][k]
		x = x.lerp(Color("1c1548"), [.42, .28, .12, 0, 0, 0][k]).lerp(Color("fff3cf"), [0, 0, 0, 0, .2, .55][k])
		x.a = 1
		o.append(x.clamp())
	return o

## Formas: [cor, x, y, x, y...] = poligono; ["/", x, y, x, y...] = friso entalhado;
## ["*", x, y, x, y...] = rebites. O volume vem da distancia ate a borda de cada cor.
func _peca(nome: String, w: int, h: int, formas: Array, pal := {}) -> void:
	var so := OS.get_cmdline_user_args()
	if not so.is_empty() and not nome in so: return
	var cores := FIXO.duplicate()
	cores.merge(pal, true)
	var mapa := {}
	for f in formas:
		if f[0] in ["/", "*"]: continue
		var pol := PackedVector2Array()
		for i in range(1, f.size(), 2): pol.append(Vector2(f[i], f[i + 1]))
		for y in h:
			for x in w:
				if Geometry2D.is_point_in_polygon(Vector2(x + .5, y + .5), pol): mapa[Vector2i(x, y)] = f[0]
	var alt := {}
	for p in mapa:
		var d := 5.0
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				if mapa.get(p + Vector2i(dx, dy)) != mapa[p]: d = minf(d, Vector2(dx, dy).length())
		alt[p] = sqrt(1 - pow(1 - minf(d / 5.0, 1), 2)) * 4.2
	var tom := {}
	for p in mapa:
		var k: String = mapa[p]
		var z := func(q: Vector2i) -> float: return alt[q] if mapa.get(q) == k else 0.0
		var n := Vector3(z.call(p + Vector2i.LEFT) - z.call(p + Vector2i.RIGHT), z.call(p + Vector2i.UP) - z.call(p + Vector2i.DOWN), 2.0).normalized()
		var luz: float = n.dot(Vector3(.3, -.72, .62).normalized())
		# luz geral: peca mais clara em cima
		var v: float = .75 + luz * 3.9 - float(p.y) / h * .7
		tom[p] = clampi(roundi(v), 0, 5)
	for f in formas:
		if f[0] == "/":
			for i in range(1, f.size() - 3, 2):
				var a := Vector2(f[i], f[i + 1])
				var b := Vector2(f[i + 2], f[i + 3])
				for q in int(a.distance_to(b)) + 1:
					var p := Vector2i(a.move_toward(b, q))
					if tom.has(p): tom[p] = maxi(0, tom[p] - 1)
					if tom.has(p + Vector2i.DOWN): tom[p + Vector2i.DOWN] = mini(5, tom[p + Vector2i.DOWN] + 1)
		elif f[0] == "*":
			for i in range(1, f.size(), 2):
				var p := Vector2i(f[i], f[i + 1])
				if tom.has(p): tom[p] = 5
				if tom.has(p + Vector2i.DOWN): tom[p + Vector2i.DOWN] = maxi(0, tom[p + Vector2i.DOWN] - 2)
	var rampas := {}
	for k in cores: rampas[k] = _rampa(Color(cores[k]))
	var img := Image.create_empty(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	for y in range(-1, h + 1):
		for x in range(-1, w + 1):
			var p := Vector2i(x, y)
			var c := Color.TRANSPARENT
			if mapa.has(p): c = rampas[mapa[p]][maxi(tom[p], 2) if mapa[p] in ["v", "e"] else tom[p]]
			else:
				# contorno: preto embaixo, tom escuro da propria peca onde bate luz
				if mapa.has(p + Vector2i.DOWN): c = rampas[mapa[p + Vector2i.DOWN]][0].darkened(.35)
				for v in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
					if mapa.has(p + v): c = Color(FORA)
			img.set_pixel(x + 1, y + 1, c)
	img.save_png("res://arte/%s.png" % nome)

func _r(c: String, x: float, y: float, w: float, h: float) -> Array:
	return [c, x, y, x + w, y, x + w, y + h, x, y + h]

func _init() -> void:
	for j in COR:
		var p: Dictionary = COR[j]
		_peca(j + "_tronco", 28, 23, [["b", 3,3, 20,0, 27,6, 26,14, 19,22, 7,22, 1,14],
			["a", 9,1, 21,1, 27,7, 25,13, 15,13], _r("d", 8,15,11,3), _r("k", 9,18,9,4), ["v", 19,4, 25,7, 24,10, 18,8], _r("y", 4,8,3,3), _r("e", 10,19,1,2), _r("e", 13,19,1,2), ["c", 10,2, 16,2, 18,8, 15,12, 11,9], ["*", 12,4]], p)
		_peca(j + "_cabeca", 13, 10, [["a", 1,3, 5,0, 10,1, 12,5, 11,9, 1,9], _r("v", 7,4,5,2), _r("d", 2,7,8,2), _r("g", 1,0,2,4)], p)
		_peca(j + "_ombro", 13, 12, [["a", 1,3, 5,0, 11,2, 12,8, 8,11, 2,10], _r("b", 2,7,9,3), _r("y", 5,3,3,2), ["c", 3,1, 10,2, 11,5, 3,5]], p)
		_peca(j + "_braco", 15, 8, [_r("d", 0,2,6,4), ["b", 4,0, 13,1, 14,6, 5,7], _r("a", 6,1,6,3), _r("g", 1,3,2,2)], p)
		_peca(j + "_coxa", 9, 13, [["b", 1,0, 8,0, 7,12, 2,12], _r("a", 2,2,4,7)], p)
		_peca(j + "_canela", 10, 13, [["a", 1,0, 8,1, 9,11, 2,12], _r("b", 2,8,6,3), _r("y", 6,1,2,3), _r("g", 2,0,5,2), ["c", 3,1, 8,1, 8,6, 5,7]], p)
		_peca(j + "_pe", 16, 6, [["b", 2,0, 9,0, 15,3, 15,5, 0,5], _r("d", 0,4,15,1), ["a", 5,0, 9,0, 13,3, 6,3]], p)
		_peca(j + "_mochila", 11, 18, [["b", 3,0, 10,1, 10,15, 2,13, 0,5], _r("d", 2,13,6,4), _r("g", 4,3,4,7), ["/", 4,5, 7,5], ["/", 4,8, 7,8], _r("r", 8,3,1,3)], p)
		# tanque
		_peca(j + "_tronco_tanque", 36, 24, [["b", 3,2, 27,0, 35,6, 34,17, 28,23, 5,23, 0,16], ["a", 9,1, 28,1, 34,7, 32,15, 14,15], _r("d", 8,17,19,4), ["v", 25,4, 33,7, 32,10, 24,8], _r("y", 4,7,3,7), _r("k", 13,4,8,2), _r("k", 13,8,8,2), ["/", 18,2, 17,9, 21,14], ["/", 3,16, 32,17], ["*", 5,5, 11,4, 23,5, 30,13, 24,20, 7,20], _r("e", 10,18,3,1), ["c", 20,2, 27,2, 31,6, 23,7]], p)
		_peca(j + "_esteira", 46, 16, [["d", 6,0, 40,0, 45,6, 42,15, 4,15, 0,6], ["b", 8,1, 38,1, 41,5, 4,5], _r("a", 14,1,14,3), ["/", 5,4, 40,4], ["*", 10,2, 32,2, 37,2]], p)
		# aranha
		_peca(j + "_tronco_aranha", 34, 18, [["b", 2,5, 12,0, 27,1, 33,7, 30,14, 20,17, 7,16, 0,11], ["a", 10,1, 26,2, 31,7, 22,11, 8,9], ["v", 25,5, 32,7, 30,11, 23,9], _r("y", 9,4,8,2), _r("d", 9,12,11,3), ["/", 16,1, 14,9], ["/", 5,11, 28,11], ["*", 5,7, 20,4, 24,12], _r("e", 12,13,2,1), ["c", 13,1, 22,2, 21,6, 12,5]], p)
		_peca(j + "_pata1", 15, 6, [["b", 0,1, 12,0, 14,2, 12,5, 0,5], _r("a", 3,1,8,2)], p)
		_peca(j + "_pata2", 19, 5, [["a", 0,0, 8,0, 18,2, 18,3, 8,5, 0,5], ["g", 10,1, 18,2, 18,3, 10,4]], p)
		# esfera
		var circ := ["b"]
		var meia := ["a"]
		for k in 16:
			circ.append_array([14 + cos(k * TAU / 16) * 13.6, 14 + sin(k * TAU / 16) * 13.6])
			meia.append_array([14 + cos(k * TAU / 16) * 10, 12 + sin(k * TAU / 16) * 9])
		_peca(j + "_tronco_esfera", 28, 28, [circ, meia, ["v", 17,8, 26,10, 25,15, 16,13], _r("d", 7,19,13,3), _r("y", 6,10,3,4), ["/", 13,3, 11,11, 14,19], _r("e", 9,20,2,1), _r("e", 13,20,2,1), ["c", 9,3, 19,3, 21,7, 8,7]], p)
		_peca(j + "_bola", 28, 28, [circ, _r("a", 11,1,6,26), _r("a", 1,11,26,6), _r("d", 9,9,10,10), _r("y", 12,12,4,4), _r("v", 13,3,2,3), _r("v", 13,22,2,3)], p)
		# aereo
		_peca(j + "_tronco_aereo", 28, 21, [["b", 2,3, 16,0, 25,4, 27,9, 20,15, 12,20, 6,18, 3,11], ["a", 9,1, 17,1, 25,6, 22,11, 12,12], ["v", 17,3, 25,7, 22,10, 15,7], _r("k", 9,14,7,3), _r("e", 10,15,1,1), _r("e", 13,15,1,1), ["c", 9,2, 15,2, 15,8, 11,9]], p)
		_peca(j + "_asa", 34, 16, [["b", 33,4, 24,1, 8,0, 0,5, 12,8, 20,15, 27,13, 32,9], ["a", 30,4, 22,2, 9,1, 5,4, 18,7, 26,8], ["y", 0,5, 8,2, 9,5], ["/", 28,3, 10,2], ["/", 24,8, 12,5], ["c", 30,5, 20,4, 12,3, 20,7, 29,8]], p)
		# piloto
		_peca(j + "_piloto", 9, 14, [["a", 1,5, 7,5, 8,10, 1,10], _r("a", 2,0,6,5), _r("v", 4,1,4,2), _r("d", 0,5,2,5)], p)
	_peca("rifle", 24, 7, [_r("d",0,1,12,4), _r("g",4,0,10,3), _r("g",12,1,12,2), _r("k",6,4,3,3), _r("e",6,1,3,1)])
	_peca("escopeta", 20, 9, [_r("d",0,2,10,5), _r("g",6,0,13,3), _r("g",6,4,13,3), _r("y",3,3,4,2), _r("k",18,0,2,7)])
	_peca("canhao", 30, 12, [_r("d",0,1,15,10), _r("g",3,0,10,5), _r("g",13,3,14,6), _r("k",26,1,4,10), _r("r",5,7,6,2)])
	_peca("espada", 34, 7, [_r("d",0,2,6,3), _r("y",6,0,2,7), ["e", 8,1, 28,1, 33,3, 28,6, 8,6], _r("w",9,3,20,1)])
	_peca("escudo", 9, 34, [["g", 2,0, 7,3, 8,17, 7,31, 2,33, 0,28, 0,5], _r("y",2,8,4,3), _r("d",2,14,4,6), _r("y",2,23,4,3)])
	_peca("misseis", 16, 12, [_r("d",0,0,15,11), _r("g",1,1,9,4), _r("r",11,1,4,3), _r("r",11,5,4,3), _r("r",11,8,4,2)])
	_peca("morteiro", 22, 9, [_r("d",0,1,9,7), _r("g",7,1,13,6), _r("k",19,0,3,8), _r("y",3,3,3,2)])
	_peca("minas", 9, 7, [_r("d",0,1,8,5), _r("r",1,2,2,2), _r("r",5,2,2,2)])
	_peca("laser", 32, 10, [_r("d",0,2,14,6), _r("g",3,0,12,4), _r("e",5,5,8,2), _r("g",14,1,14,2), _r("g",14,6,14,2), _r("e",14,3,13,3), _r("k",27,0,4,9)])
	_peca("chamas", 24, 12, [_r("d",0,1,11,5), _r("r",3,6,8,5), _r("y",5,6,2,5), _r("g",10,1,9,4), _r("k",18,0,5,6), _r("y",21,2,3,2)])
	_peca("gancho", 22, 9, [_r("d",0,1,11,6), _r("y",3,2,5,4), _r("g",10,2,5,4), ["w", 14,3, 17,0, 21,1, 18,3, 18,5, 21,7, 17,8, 14,5]])
	_peca("t_gancho", 11, 9, [_r("g",0,3,5,3), ["w", 3,3, 6,0, 10,1, 7,3, 7,5, 10,7, 6,8, 3,5]])
	_peca("t_minas", 11, 5, [["d", 0,4, 2,1, 9,1, 11,4, 11,5, 0,5], _r("r",4,0,3,2)])
	_peca("t_misseis", 9, 3, [_r("w",0,0,7,3), _r("r",6,0,3,3)])
	_peca("t_morteiro", 7, 7, [["d", 2,0, 5,0, 7,3, 5,7, 2,7, 0,3], _r("r",2,2,3,2)])
	_peca("t_canhao", 9, 4, [_r("y",0,0,9,4), _r("w",4,1,5,2)])
	_peca("caixa", 16, 12, [_r("y",0,0,16,12), _r("k",2,4,12,4), _r("w",3,5,2,2), _r("w",7,5,2,2), _r("w",11,5,2,2)])
	if OS.get_cmdline_user_args().is_empty(): _fundo()
	print("arte gerada")
	quit()

func _fundo() -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 11
	var ceu := Image.create_empty(640, 256, false, Image.FORMAT_RGBA8)
	var tons := [Color("151327"), Color("221a38"), Color("38213f"), Color("5a2c45"), Color("853f45"), Color("b0593f")]
	const B := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	for y in 256:
		for px in 640:
			var v: float = y / 256.0 * 5.0 + (B[(y % 4) * 4 + px % 4] / 16.0 - .5)
			ceu.set_pixel(px, y, tons[clampi(int(v), 0, 5)])
	for k in 90: ceu.set_pixel(g.randi_range(0, 639), g.randi_range(0, 90), Color("8a83b8"))
	ceu.save_png("res://arte/ceu.png")
	var cid := Image.create_empty(640, 256, false, Image.FORMAT_RGBA8)
	for camada in 2:
		var cor: Color = [Color("33213a"), Color("1d1830")][camada]
		var bx := 0
		while bx < 640:
			var w := g.randi_range(22, 60)
			var h := g.randi_range(60, 150) - camada * 30
			cid.fill_rect(Rect2i(bx, 256 - h, w, h), cor)
			cid.fill_rect(Rect2i(bx, 256 - h, w, 1), cor.lightened(.2))
			if g.randf() < .5: cid.fill_rect(Rect2i(bx + w / 2, 256 - h - 16, 2, 16), cor)
			for wy in range(256 - h + 6, 256, 8):
				for wx in range(bx + 4, bx + w - 4, 7):
					if g.randf() < .16: cid.fill_rect(Rect2i(wx, wy, 3, 2), Color("d98b4a") if camada else Color("7a4550"))
			bx += w + g.randi_range(0, 14)
	cid.save_png("res://arte/cidade.png")
