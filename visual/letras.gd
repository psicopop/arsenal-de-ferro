class_name Letras extends RefCounted
## Fonte de pixels 5x7, so maiusculas, com acentos do portugues.
const G := {
"A":[14,17,17,31,17,17,17],"B":[30,17,17,30,17,17,30],"C":[14,17,16,16,16,17,14],"D":[30,17,17,17,17,17,30],
"E":[31,16,16,30,16,16,31],"F":[31,16,16,30,16,16,16],"G":[14,17,16,23,17,17,15],"H":[17,17,17,31,17,17,17],
"I":[14,4,4,4,4,4,14],"J":[7,2,2,2,2,18,12],"K":[17,18,20,24,20,18,17],"L":[16,16,16,16,16,16,31],
"M":[17,27,21,21,17,17,17],"N":[17,25,21,19,17,17,17],"O":[14,17,17,17,17,17,14],"P":[30,17,17,30,16,16,16],
"Q":[14,17,17,17,21,18,13],"R":[30,17,17,30,20,18,17],"S":[15,16,16,14,1,1,30],"T":[31,4,4,4,4,4,4],
"U":[17,17,17,17,17,17,14],"V":[17,17,17,17,17,10,4],"W":[17,17,17,21,21,27,17],"X":[17,17,10,4,10,17,17],
"Y":[17,17,10,4,4,4,4],"Z":[31,1,2,4,8,16,31],"0":[14,17,19,21,25,17,14],"1":[4,12,4,4,4,4,14],
"2":[14,17,1,2,4,8,31],"3":[31,2,4,2,1,17,14],"4":[2,6,10,18,31,2,2],"5":[31,16,30,1,1,17,14],
"6":[6,8,16,30,17,17,14],"7":[31,1,2,4,8,8,8],"8":[14,17,17,14,17,17,14],"9":[14,17,17,15,1,2,12],
".":[0,0,0,0,0,12,12],",":[0,0,0,0,12,4,8],":":[0,12,12,0,12,12,0],"!":[4,4,4,4,4,0,4],"?":[14,17,1,2,4,0,4],
"/":[1,1,2,4,8,16,16],"+":[0,4,4,31,4,4,0],"-":[0,0,0,31,0,0,0],"(":[2,4,8,8,8,4,2],")":[8,4,2,2,2,4,8],
"<":[2,4,8,16,8,4,2],">":[8,4,2,1,2,4,8],"%":[24,25,2,4,8,19,3],"=":[0,0,31,0,31,0,0],"$":[4,15,20,14,5,30,4]}
const AC := {"Á":"A1","À":"A2","Ã":"A3","Â":"A4","É":"E1","Ê":"E4","Í":"I1","Ó":"O1","Õ":"O3","Ô":"O4","Ú":"U1","Ç":"C5"}
const MARCA := {"1":[2,4],"2":[8,4],"3":[13,18],"4":[4,10]}
static var _tex: ImageTexture
static var _pos := {}

static func _criar() -> void:
	var todos := {}
	for k in G: todos[k] = [[0, 0, 0] + G[k] + [0, 0]]
	for k in AC:
		var l: Array = [0, 0, 0] + G[AC[k][0]] + [0, 0]
		if AC[k][1] == "5": l[10] = 4; l[11] = 8
		else: l[0] = MARCA[AC[k][1]][0]; l[1] = MARCA[AC[k][1]][1]
		todos[k] = [l]
	var img := Image.create_empty(todos.size() * 6, 12, false, Image.FORMAT_RGBA8)
	var n := 0
	for k in todos:
		_pos[k] = n
		for y in 12:
			for x in 5:
				if int(todos[k][0][y]) >> (4 - x) & 1: img.set_pixel(n * 6 + x, y, Color.WHITE)
		n += 1
	_tex = ImageTexture.create_from_image(img)

## alinha: 0 esquerda, 1 centro, 2 direita
static func escrever(ci: CanvasItem, txt: String, p: Vector2, cor := Color.WHITE, esc := 1, alinha := 0) -> void:
	if _tex == null: _criar()
	txt = txt.to_upper()
	var x: float = p.x - [0, txt.length() * 3 * esc, txt.length() * 6 * esc][alinha]
	for passo in 2:
		var cx := floorf(x) + (esc if passo == 0 else 0)
		var cy := floorf(p.y) - 3 * esc + (esc if passo == 0 else 0)
		for l in txt:
			if _pos.has(l):
				ci.draw_texture_rect_region(_tex, Rect2(cx, cy, 5 * esc, 12 * esc), Rect2(_pos[l] * 6, 0, 5, 12), Color(0.05, 0.05, 0.09, cor.a) if passo == 0 else cor)
			cx += 6 * esc

## Serve para nomes digitados: "$" existe so para os precos do jogo
static func tem(txt: String) -> bool:
	for l in txt:
		if l == "$": return false
		if l != " " and not G.has(l) and not AC.has(l): return false
	return true
