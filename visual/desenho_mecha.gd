class_name DesenhoMecha extends RefCounted
## Monta o mecha com pecas separadas. Arma nova = um PNG com o mesmo id em arte/.
static var _cache := {}

static func tex(nome: String) -> Texture2D:
	if not _cache.has(nome): _cache[nome] = load("res://arte/%s.png" % nome)
	return _cache[nome]

static var _raiz := Transform2D.IDENTITY

## `pivo` em pixels dentro da peca; `p` relativo aos pes, olhando para a direita
static func _peca(ci: CanvasItem, nome: String, p: Vector2, pivo: Vector2, ang := 0.0, cor := Color.WHITE) -> void:
	ci.draw_set_transform_matrix(_raiz * Transform2D(ang, p))
	ci.draw_texture(tex(nome), -pivo - Vector2.ONE, cor)

static func _perna(ci: CanvasItem, j: String, quadril: Vector2, pe: Vector2, cor: Color) -> void:
	var alvo := pe - Vector2(0, 4)
	var d := alvo - quadril
	var a := d.angle() - acos(clampf(d.length(), 6, 21.5) / 22.0)
	var joelho := quadril + Vector2.from_angle(a) * 11
	_peca(ci, j + "_coxa", quadril, Vector2(4.5, 1), a - PI / 2, cor)
	_peca(ci, j + "_canela", joelho, Vector2(5, 1), (alvo - joelho).angle() - PI / 2, cor)
	_peca(ci, j + "_pe", pe, Vector2(6, 6), 0, cor)

static func _pata(ci: CanvasItem, j: String, quadril: Vector2, pe: Vector2, cor: Color) -> void:
	var lado := signf(pe.x - quadril.x)
	var joelho := Vector2((quadril.x + pe.x) / 2 + lado * 3, minf(quadril.y, pe.y) - 7)
	_peca(ci, j + "_pata1", quadril, Vector2(1, 3), (joelho - quadril).angle(), cor)
	_peca(ci, j + "_pata2", joelho, Vector2(1, 2), (pe - joelho).angle(), cor)

static func _propulsor(ci: CanvasItem, p: Vector2, t: int) -> void:
	var c := 8.0 + t % 3 * 4
	ci.draw_set_transform_matrix(_raiz)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 0), p + Vector2(4, 0), p + Vector2(-2, c + 6)]), Color("ff8a3c"))
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-2, 0), p + Vector2(2, 0), p + Vector2(-1, c)]), Color("fff2b0"))

## Cor de cada jogador: numero da paleta (p1 a p4 em arte/). So visual, nunca entra na luta.
static var cores := [0, 1]

static func paleta(m: Dictionary) -> String:
	var j: int = m.piloto if m.piloto >= 0 else m.ultimo
	return "p%d" % (cores[j] + 1) if j >= 0 else "p0"

static func piloto(ci: CanvasItem, p: Dictionary, base: Vector2, jogador: int, t: int) -> void:
	if p.inv > 0 and t / 3 % 2: return
	var f: int = p.face
	var j := "p%d" % (cores[jogador] + 1)
	_raiz = Transform2D(0, Vector2(f, 1), 0, base)
	var passo := sin(p.x / 256.0 / 3.0) * 3 if p.chao and absi(p.vx) > 40 else 1.5
	if p.jato: _propulsor(ci, Vector2(-4, -6), t)
	ci.draw_set_transform_matrix(_raiz)
	for k in [-1, 1]: ci.draw_rect(Rect2(roundf(k * passo) - 1, -5, 3, 5), Color("14141f"))
	_peca(ci, j + "_piloto", Vector2(0, -10), Vector2(4, 6), 0, Color(2.2, 2.2, 2.2) if p.piscar > 3 else Color.WHITE)
	var v := _raiz.basis_xform_inv(Vector2(Simulacao.vetor(p.mira)) / 256.0)
	ci.draw_set_transform_matrix(_raiz)
	ci.draw_line(Vector2(1, -8), Vector2(1, -8) + v * 7, Color("c9d2d9"), 2)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

static func desenhar(ci: CanvasItem, m: Dictionary, base: Vector2, t: int) -> void:
	var j := paleta(m)
	var f: int = m.face
	var vazio: bool = m.piloto < 0
	var cor := Color(2.2, 2.2, 2.2) if m.piscar > 3 else (Color(.72, .72, .78) if vazio else Color.WHITE)
	var sombra := Color(.62, .62, .72) * cor
	sombra.a = 1
	var alt: float = m.alt / 256.0
	_raiz = Transform2D(0, Vector2(f, 1), 0, base)
	if m.agarra != 0:
		# escalando: gira o corpo em torno do centro; pes na parede ou no teto
		var g: int = m.agarra
		var virado: int = -f if g == 2 else g
		var meio := base - Vector2(0, alt / 2)
		var apoio: float = alt / 2 if g == 2 else m.ml / 256.0
		_raiz = Transform2D(PI if g == 2 else -g * PI / 2, meio) * Transform2D(0, Vector2(virado, 1), 0, Vector2(0, apoio))
	if m.bola:
		_peca(ci, j + "_bola", Vector2(0, -13), Vector2(14, 14), m.x / 256.0 / 14.0 * f, cor)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var andando: bool = m.chao and absi(m.vx) > 60 or m.agarra != 0
	var fase: float = (m.x * f if absi(m.agarra) != 1 else -m.y) / 256.0 / 8.5
	var by := 0.0
	var pe1 := Vector2(5, 0)
	var pe2 := Vector2(-7, 0)
	if andando:
		pe1 = Vector2(cos(fase) * 12 - 1, minf(0, sin(fase) * 6))
		pe2 = Vector2(cos(fase + PI) * 12 - 1, minf(0, sin(fase + PI) * 6))
		by = roundf(absf(sin(fase)) * 2) if m.ch != "tanque" else float(int(absf(fase)) % 2)
	elif m.voo:
		pe1 = Vector2(-3, 2)
		pe2 = Vector2(-11, 0)
	elif not m.chao:
		var s := clampf(m.vy / 500.0, -2, 3)
		pe1 = Vector2(6, -3 - s)
		pe2 = Vector2(-9, -s)
	elif not vazio: by = 1.0 if t / 40 % 2 == 0 else 0.0
	if m.prep > 0: by = 3
	if vazio: by = 3
	# as pecas foram posicionadas para um robo de 46 px de altura
	var o := Vector2(0, by + 46 - alt)
	var incl := .22 if m.soco > 0 or m.corte > 0 or (m.voo and m.vx * f > 200) else 0.0
	var v := Vector2(Simulacao.vetor(m.mira))
	var ang := _raiz.basis_xform_inv(v).angle()
	match m.ch:
		"aranha":
			for k in 2:
				var d := [pe1, pe2][k] as Vector2
				var solta := 0.0 if m.chao or m.agarra != 0 else 5.0
				_pata(ci, j, Vector2(-4 + k * 8, -23) + o, Vector2(-19 + k * 34 + d.x * .5, d.y + solta), sombra)
		"tanque": pass
		_: _perna(ci, j, Vector2(-3, -21) + o, pe2, sombra)
	if m.ch == "aereo": _peca(ci, j + "_asa", Vector2(-3, -42) + o, Vector2(28, 6), .5 if not m.voo else sin(t * .5) * .08 - .1, sombra)
	# braco esquerdo, atras do corpo
	if m.braco[1] > 0:
		var id: String = m.armas[1].id
		var ae := .55
		# com a arma de reserva ligada, quem soca e sempre o esquerdo
		var soca: bool = m.soco > 0 and Armas.reserva_ligada
		if m.escudo or soca: ae = 0.0
		elif id == "" and m.soco > 0 and m.armas[0].id != "": ae = 0.0
		elif id == "espada":
			ae = -.9
			if m.prep > 0 and m.prep_slot == 1: ae = -2.3
			elif m.corte > 0: ae = lerpf(.9, -1.6, m.corte / 10.0)
		elif id != "" and id != "escudo": ae = ang
		if vazio: ae = 1.1
		var om := Vector2(5 + (minf(m.soco, 11 - m.soco) * 2 if soca else 0.0), -36) + o
		_peca(ci, j + "_braco", om, Vector2(2, 4), ae, sombra)
		var mao := om + Vector2.from_angle(ae) * 12
		if id == "escudo": _peca(ci, id, mao + Vector2(3, 0), Vector2(3, 17), 0.0 if m.escudo else .35, cor)
		elif id != "": _peca(ci, id, mao, Vector2(3, 3), ae, cor)
	if m.ch != "aranha": _peca(ci, j + "_mochila", Vector2(-11 if m.ch != "tanque" else -17, -36) + o, Vector2(6, 8), incl, cor)
	if m.jato: _propulsor(ci, Vector2(-12, -28) + o, t)
	if m.armas[3].id != "": _peca(ci, m.armas[3].id, Vector2(-10 if m.ch != "tanque" else -16, -22) + o, Vector2(5, 3), 0, cor)
	match m.ch:
		"aranha":
			for k in 2:
				var d := [pe2, pe1][k] as Vector2
				var solta := 0.0 if m.chao or m.agarra != 0 else 5.0
				_pata(ci, j, Vector2(-7 + k * 14, -22) + o, Vector2(-23 + k * 44 + d.x * .5, d.y + solta), cor)
		"tanque":
			_peca(ci, j + "_esteira", Vector2(0, -8), Vector2(23, 8), 0, cor)
			ci.draw_set_transform_matrix(_raiz)
			var giro: float = fposmod(m.x / 256.0 * f, 6)
			for k in 4: ci.draw_circle(Vector2(-15 + k * 10, -6), 3.5, Color("2a2d3a"))
			for k in 4: ci.draw_circle(Vector2(-15 + k * 10, -6), 1.5, Color("7c8594"))
			for k in 6: ci.draw_rect(Rect2(roundf(-17 + k * 6 + giro - 3), -1, 3, 2), Color("14141f"))
		_: _perna(ci, j, Vector2(3, -21) + o, pe1, cor)
	match m.ch:
		"padrao": _peca(ci, j + "_tronco", Vector2(0, -32) + o, Vector2(13, 11), incl, cor)
		"esfera": _peca(ci, j + "_tronco_esfera", Vector2(0, -34) + o, Vector2(14, 14), incl, cor)
		"tanque": _peca(ci, j + "_tronco_tanque", Vector2(0, -29) + o, Vector2(17, 12), incl, cor)
		"aranha": _peca(ci, j + "_tronco_aranha", Vector2(0, -28) + o, Vector2(17, 9), incl, cor)
		"aereo": _peca(ci, j + "_tronco_aereo", Vector2(0, -32) + o, Vector2(13, 10), incl, cor)
	if m.ch in ["padrao", "tanque", "aereo"]:
		_peca(ci, j + "_cabeca", Vector2(3 + incl * 14, -45 + int(vazio) * 2) + o, Vector2(6, 6), incl + (.3 if vazio else 0.0), cor)
	if m.ch == "aereo": _peca(ci, j + "_asa", Vector2(-6, -38) + o, Vector2(28, 6), .3 if not m.voo else -sin(t * .5) * .08 - .3, cor)
	if m.armas[2].id != "":
		var ac := -.6 if m.armas[2].id == "morteiro" else -.15
		_peca(ci, m.armas[2].id, Vector2(-9, -47 if m.ch != "aranha" else -40) + o, Vector2(7, 5), ac, cor)
	# arma de reserva: um cano curto no casco, so quando esta em uso
	if m.piloto >= 0 and Armas.reserva_de(m) != "":
		ci.draw_set_transform_matrix(_raiz)
		var grosso := 5 if m.ch in ["tanque", "esfera"] else 3
		ci.draw_rect(Rect2(6, -11 - grosso / 2, 15, grosso + 2), Color("14141f"))
		ci.draw_rect(Rect2(7, -10 - grosso / 2, 13, grosso), Color("98a3b6"))
	# braco direito, na frente
	var ombro := Vector2(-2, -36) + o
	if m.braco[0] > 0:
		var id: String = m.armas[0].id
		var ad := ang if id != "" else .8
		# soco: o braco vazio estica para a frente
		if id == "" and m.soco > 0 and (not Armas.reserva_ligada or m.braco[1] <= 0):
			ad = 0.0
			ombro.x += minf(m.soco, 11 - m.soco) * 2
		if vazio: ad = 1.0
		if id != "" and m.armas[0].mun != 0: ombro -= Vector2.from_angle(ang) * clampf((m.rec[0] - int(Armas.TABELA[id].recarga) + 8) * .6, 0, 5)
		_peca(ci, j + "_braco", ombro, Vector2(2, 4), ad, cor)
		if id != "": _peca(ci, id, ombro + Vector2.from_angle(ad) * 11, Vector2(5, 4), ad, cor)
		_peca(ci, j + "_ombro", Vector2(-2, -38) + o, Vector2(6, 6), 0, cor)
	else:
		ci.draw_set_transform_matrix(_raiz * Transform2D(0, o))
		ci.draw_rect(Rect2(-5, -39, 6, 6), Color("1c1a24"))
		if t / 4 % 5 == 0: ci.draw_rect(Rect2(-4 + t % 4, -34, 2, 3), Color("ffe08a"))
	# blindagem rachada
	var dano := 3 - ceili(m.vida * 3.0 / m.vida_max)
	ci.draw_set_transform_matrix(_raiz * Transform2D(0, o))
	if dano >= 1:
		for r in [[-6, -36, 4, 1], [-3, -35, 1, 4], [6, -30, 5, 1], [6, -30, 1, 4]]: ci.draw_rect(Rect2(r[0], r[1], r[2], r[3]), Color("15131c"))
	if dano >= 2:
		for r in [[3, -36, 6, 4], [-9, -31, 5, 5]]: ci.draw_rect(Rect2(r[0], r[1], r[2], r[3]), Color("15131c"))
		for r in [[5, -35, 2, 2], [-8, -29, 2, 2]]: ci.draw_rect(Rect2(r[0], r[1], r[2], r[3]), Color("ff7a3a") if t / 8 % 2 else Color("8a3428"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	# preparo: brilho que avisa o golpe forte
	if m.prep > 0:
		var pc := base + Vector2(f * 6, 10 - alt) + v / 256.0 * 26
		if m.prep_slot == 2: pc = base + Vector2(-f * 6, -alt - 8)
		ci.draw_arc(pc, 4 + m.prep * .7, 0, TAU, 12, Color("ffef9a"), 1)
		ci.draw_rect(Rect2(pc - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)
	if m.corte > 0:
		ci.draw_arc(base + Vector2(f * 8, -alt * .7), 40, (-1.3 if f > 0 else PI - 1.0), (1.0 if f > 0 else PI + 1.3), 14, Color("8be9ff", m.corte / 10.0), 5)
