class_name Vista extends Node2D
## Desenha a luta do ponto de vista de um jogador (640x180; na luta online, a tela inteira).
var tela := Vector2(640, 180)
const U := 256.0
const SUBSOLO := 45       # linha onde o fundo escurece
var sim: Simulacao
var eu := 0
var rotulo := "T"         # tecla de sair/entrar, definida pelo jogo
var rotulo_esp := "E"     # tecla da habilidade
var mouse := false        # quem joga aqui esta mirando com o mouse
var mouse_em := Vector2.ZERO
var mouse_arma := 1       # arma do clique direito
var nomes := ["", ""]      # escritos em cima de cada um
var cor_nome := [Color.WHITE, Color.WHITE]
var cam := Vector2.ZERO
var tremor := 0.0
var empurrao := Vector2.ZERO   # coice da camera
var clarao := 0.0
var dor := 0.0
var ondas := []                # [x, y, raio, idade]
var _vida := 0
var part := []
var anim := []            # explosoes animadas: [folha, tamanho, quadros, x, y, idade]
# textura, fator x, fator y, base (onde termina com a camera no chao), brilho
const FUNDOS := {
	"posto": [["fases/posto_longe", .1, .15, 205, .75], ["fases/posto_perto", .35, .3, 175, .8]],
	"ind": [["fases/ind_ceu", 0.0, .3, 180, .75], ["fases/ind_longe", .12, .2, 130, 1.0], ["fases/ind_meio", .25, .28, 150, 1.0], ["fases/ind_perto", .45, .36, 124, .7]],
	"city": [["fases/city_ceu", .04, .15, 180, 1.0], ["fases/city_meio", .2, .25, 122, .75], ["fases/city_perto", .45, .4, 150, .5]],
	"city2": [["fases/city2_ceu", .08, .15, 180, .7], ["fases/city2_meio", .22, .25, 150, .75], ["fases/city2_perto", .45, .36, 140, .5]]}
static var _borda := {}

## Cores da linha de cima e de baixo, para completar o fundo alem da imagem
static func _bordas(nome: String) -> Array:
	if not _borda.has(nome):
		var img := DesenhoMecha.tex(nome).get_image()
		_borda[nome] = [img.get_pixel(1, 0), img.get_pixel(img.get_width() / 2, img.get_height() - 1)]
	return _borda[nome]

static func fundo(ci: CanvasItem, tema: String, c: Vector2, area: Rect2, baixo := 0.0) -> void:
	# o fundo desliza sempre o mesmo tanto (364 px de camera), qualquer que seja a altura da arena
	var curso := Simulacao.ALT * 16 - 180.0
	var desce := (curso - c.y) * 364 / curso
	for k in FUNDOS[tema].size():
		var f: Array = FUNDOS[tema][k]
		var tx := DesenhoMecha.tex(f[0])
		var t := tx.get_size()
		var cor := Color(f[4], f[4], f[4])
		var y := roundf(f[3] - t.y + desce * f[2] + baixo) + area.position.y
		var b := _bordas(f[0])
		if k == 0 and y > area.position.y: ci.draw_rect(Rect2(area.position, Vector2(area.size.x, y - area.position.y)), b[0] * cor)
		var x := area.position.x - fposmod(roundf(c.x * f[1]), t.x)
		while x < area.end.x:
			ci.draw_texture(tx, Vector2(x, y), cor)
			x += t.x
		if y + t.y < area.end.y and b[1].a > .5: ci.draw_rect(Rect2(area.position.x, y + t.y, area.size.x, area.end.y - y - t.y), b[1] * cor)
var t := 0

func iniciar(s: Simulacao) -> void:
	sim = s
	part.clear()
	anim.clear()
	ondas.clear()
	clarao = 0
	dor = 0
	_vida = sim.corpo(eu).vida
	cam = _alvo()

func _alvo() -> Vector2:
	var m := sim.corpo(eu)
	var v := Vector2(Simulacao.vetor(m.mira)) / U
	# com o mouse, a camera segue o ponteiro; pela direcao ela balancaria a cada volta
	var olhar := (mouse_em.clamp(Vector2.ZERO, tela) - tela / 2) * .3 if mouse else v * Vector2(90, 40)
	var c := Vector2(m.x, m.y) / U + Vector2(0, -30) + olhar - tela / 2
	return c.clamp(Vector2.ZERO, Vector2(Simulacao.LARG, Simulacao.ALT) * 16 - tela)

func _p(x: float, y: float, vx: float, vy: float, vida: int, cor: Color, tam := 2.0, g := .12) -> void:
	if part.size() < 260: part.append([x, y, vx, vy, vida, vida, cor, tam, g])

func atualizar(eventos: Array) -> void:
	t += 1
	cam = cam.lerp(_alvo(), .1)
	tremor *= .86
	empurrao *= .78
	clarao = maxf(0, clarao - .07)
	dor = maxf(0, dor - .05)
	var c := sim.corpo(eu)
	if c.vida < _vida: dor = minf(1, dor + (_vida - c.vida) / 120.0)
	_vida = c.vida
	for o in ondas: o[3] += 1
	ondas = ondas.filter(func(o): return o[3] < 14)
	for ev in eventos:
		var x: float = ev[1] / U
		var y: float = ev[2] / U
		var perto := absf(x - cam.x - 320) < 420 and absf(y - cam.y - tela.y / 2) < 130 + tela.y / 2
		if not perto: continue
		match ev[0]:
			"explosao":
				tremor = maxf(tremor, ev[3] * .2)
				if ev[3] >= 30: ondas.append([x, y, ev[3] * 1.5, 0])
				_p(x, y, 0, 0, 3, Color.WHITE, ev[3], 0)
				anim.append(["fases/exp6", 48, 8, x, y, 0] if ev[3] < 25 else (["fases/exp2", 64, 8, x, y - 6, 0] if ev[3] < 40 else ["fases/exp4", 128, 12, x, y - 28, 0]))
				for i in ev[3] / 2:
					var a := randf() * TAU
					var v: float = randf() * ev[3] * .07
					_p(x, y, cos(a) * v, sin(a) * v, randi_range(14, 36), [Color("ffe08a"), Color("ff8a3c"), Color("b03a2e"), Color("55505c")].pick_random(), randf_range(3, 8), -.03)
			"tiro":
				var v := Vector2(Simulacao.vetor(ev[4])) / U
				if ev[3] in ["rifle", "escopeta", "canhao"]:
					for i in {"rifle": 3, "escopeta": 9, "canhao": 14}[ev[3]]:
						_p(x, y, v.x * randf_range(1, 5) + randf_range(-.7, .7), v.y * randf_range(1, 5) + randf_range(-.7, .7), randi_range(4, 10), Color("ffe08a"), 3, 0)
				if ev[3].begins_with("casco_"):
					for i in 3: _p(x, y, v.x * randf_range(1, 4) + randf_range(-.7, .7), v.y * randf_range(1, 4) + randf_range(-.7, .7), randi_range(4, 8), Color("ffe08a"), 2, 0)
				if ev[3] in ["escopeta", "canhao", "morteiro"] and Vector2(x - c.x / U, y - c.y / U).length() < 70:
					empurrao -= v * (10 if ev[3] == "canhao" else 5)
				if ev[3] == "laser":
					tremor = maxf(tremor, 4)
					ondas.append([x, y, 22, 4])
				if ev[3] == "canhao":
					tremor = 5
					ondas.append([x, y, 26, 4])
				# capsulas vazias
				if ev[3] in ["rifle", "escopeta"]: _p(x - v.x * 18, y - 2, -v.x * 1.2 + randf_range(-.5, .5), -2.4, 34, Color("e2a13a"), 2)
			"faisca", "bloqueio", "acerto":
				var cor := Color("8be9ff") if ev[0] == "bloqueio" else Color("ffd27a")
				for i in 5: _p(x, y, randf_range(-2, 2), randf_range(-2.5, 1), randi_range(8, 18), cor, 2)
			"destruido":
				tremor = 14
				clarao = .45
				ondas.append([x, y, 130, 0])
				for i in 26: _p(x + randf_range(-10, 10), y + randf_range(-16, 16), randf_range(-5, 5), randf_range(-7, 0), randi_range(40, 80), [Color("5b6172"), Color("98a3b6"), Color("33374a"), Color("ff8a3c")].pick_random(), randf_range(3, 7), .16)
			"golpe":
				tremor = 7
				ondas.append([x, y, 34, 2])
				for i in 22: _p(x, y, randf_range(-4, 4), randf_range(-4, 2), randi_range(10, 24), Color("c8f6ff"), 2)
			"prendeu":
				ondas.append([x, y, 16, 3])
				for i in 8: _p(x, y, randf_range(-3, 3), randf_range(-3, 1), randi_range(8, 18), Color("e8edf2"), 2)
			"arrancada", "rasante":
				ondas.append([x, y, 30, 3])
			"fincou":
				tremor = maxf(tremor, 4)
				for i in 10: _p(x + randf_range(-20, 20), y, randf_range(-1.5, 1.5), randf_range(-1.5, 0), randi_range(12, 24), Color("8f8a94"), 3, 0)
			"pulso":
				tremor = 9
				for k in 3: ondas.append([x, y, 100, -k * 2])
				for i in 24:
					var a := i * TAU / 24
					_p(x, y, cos(a) * 6, sin(a) * 6, 14, Color("b9a0ff"), 3, 0)
			"enroscou":
				for i in 14: _p(x, y, randf_range(-3, 3), randf_range(-3, 1), randi_range(10, 24), Color("e8f2ff"), 2)
			"braco":
				tremor = 7
				for i in 24: _p(x, y, randf_range(-3, 3), randf_range(-5, 1), randi_range(20, 45), [Color("ffe08a"), Color("7c8594"), Color("ff8a3c")].pick_random(), 3)
			"bloco":
				for i in 8: _p(x + randf_range(-6, 6), y + randf_range(-6, 6), randf_range(-2, 2), randf_range(-3, 0), randi_range(20, 40), Color("8a6a48").darkened(randf() * .5), 4)
			"pouso":
				tremor = maxf(tremor, ev[3] / 700.0)
				for i in 8: _p(x + randf_range(-12, 12), y, randf_range(-1.5, 1.5), randf_range(-.7, 0), randi_range(12, 24), Color("8f8a94"), 3, 0)
			"perigo_fogo":
				for i in 6: _p(x + randf_range(-12, 12), y - randf_range(10, 70), randf_range(-.8, .8), randf_range(-2.5, -1), randi_range(14, 28), [Color("ffe08a"), Color("ff8a3c")].pick_random(), 3, -.02)
			"perigo_trem": tremor = maxf(tremor, 3)
			"entrou", "saiu", "pegou":
				for i in 12: _p(x, y - 10, randf_range(-1, 1), randf_range(-2, 0), 25, Color("7dffd0"), 2, 0)
	for m in sim.e.mechas:
		if m.morto: continue
		var px: float = m.x / U
		var py: float = m.y / U
		if m.vida < m.vida_max / 3 and t % 5 == 0: _p(px - m.face * 6, py - 40, randf_range(-.3, .3), -.8, 40, Color("3a3640"), 5, -.01)
		if m.fogo > 0 and t % 2 == 0: _p(px + randf_range(-12, 12), py - randf_range(4, 40), randf_range(-.3, .3), -1.2, 20, [Color("ffe08a"), Color("ff8a3c"), Color("d9482b")].pick_random(), randf_range(3, 6), -.03)
		# rastro da arrancada e do rasante
		if m.esp_t > 0 and m.ch != "tanque":
			for i in 4: _p(px + randf_range(-10, 10), py - randf_range(4, 42), 0, 0, 14, Color("8be9ff") if m.ch == "padrao" else Color("ff9a4c"), 5, 0)
		if m.jato and t % 2 == 0: _p(px - m.face * 13, py - 18, randf_range(-.4, .4), 2, 14, Color("ff9a4c"), 3, 0)
	for p in sim.e.tiros:
		if p.id in ["misseis", "morteiro"] and p.idade > 0 and t % 2 == 0: _p(p.x / U, p.y / U, 0, 0, 18, Color("a8a0a8"), 3, -.01)
	var vivas := []
	for p in part:
		p[0] += p[2]; p[1] += p[3]; p[3] += p[8]; p[4] -= 1
		if p[4] > 0: vivas.append(p)
	part = vivas
	for a in anim: a[5] += 1
	anim = anim.filter(func(a): return a[5] < a[2] * 4)
	queue_redraw()

func _draw() -> void:
	if sim == null: return
	var c := (cam + (empurrao + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * tremor) * float(Opcoes.v.tremor)).round()
	fundo(self, Fases.TABELA[sim.e.fase].tema, c + Vector2(0, tela.y - 180), Rect2(Vector2.ZERO, tela), tela.y - 180)
	# subsolo mais escuro, para dar profundidade
	var solo := maxf(0, SUBSOLO * 16 - c.y)
	if solo < tela.y: draw_rect(Rect2(0, solo, 640, tela.y - solo), Color(.02, .02, .05, .6))
	_blocos(c)
	if sim.e.perigos: _perigos(c, false)
	for it in sim.e.itens:
		var p := (Vector2(it.x, it.y) / U - c).round()
		if it.id == "": continue
		if it.vida < 240 and t / 6 % 2: continue
		var tx := DesenhoMecha.tex(it.id)
		draw_texture(tx, p - tx.get_size() / 2 + Vector2(0, -3 + roundf(sin(t * .1) * 2)))
		if it.id != "caixa": draw_arc(p - Vector2(0, 3), 17, 0, TAU, 18, Color(1, 1, .6, .35), 1)
	for ordem in 2:
		for m in sim.e.mechas:
			# o seu robo fica por cima
			if m.morto or int(m.piloto == eu) != ordem: continue
			var q := (Vector2(m.x, m.y) / U - c).round()
			DesenhoMecha.desenhar(self, m, q, t)
			_estado(m, q)
			if m.piloto < 0:
				var s := q + Vector2(0, -m.alt / U - 16 + roundf(sin(t * .1) * 2))
				draw_colored_polygon(PackedVector2Array([s + Vector2(-5, 0), s + Vector2(5, 0), s + Vector2(0, 6)]), Color("7dffd0"))
	for i in [1 - eu, eu]:
		var p: Dictionary = sim.e.pilotos[i]
		if sim.a_pe(i) and p.vida > 0: DesenhoMecha.piloto(self, p, (Vector2(p.x, p.y) / U - c).round(), i, t)
	for m in sim.e.mechas:
		if not m.morto: _ligado(m, c)
	for i in [1 - eu, eu]:
		var b := sim.corpo(i)
		if b.vida <= 0: continue
		# a pe, o aviso de entrar no robo ocupa o lugar do nome
		if i == eu and sim.a_pe(i) and sim.vazio_perto(i) >= 0: continue
		# acima da ponta da espada erguida
		Letras.escrever(self, nomes[i], (Vector2(b.x, b.y - b.alt) / U - c).round() + Vector2(0, -16 if sim.a_pe(i) else -31), cor_nome[i], 1, 1)
	for p in sim.e.tiros: _tiro(p, Vector2(p.x, p.y) / U - c, c)
	if sim.e.perigos: _perigos(c, true)
	for p in part:
		var k: float = float(p[4]) / p[5]
		var s: float = maxf(1, p[7] * (k if p[7] < 12 else 2 - k))
		if p[7] >= 12: draw_circle(Vector2(p[0], p[1]) - c, s * .6, Color(p[6], k * .7))
		else: draw_rect(Rect2((Vector2(p[0], p[1]) - c).round() - Vector2.ONE * floorf(s / 2), Vector2.ONE * ceilf(s)), p[6])
	for a in anim:
		var q := (Vector2(a[3], a[4]) - c).round()
		draw_texture_rect_region(DesenhoMecha.tex(a[0]), Rect2(q - Vector2.ONE * a[1] / 2, Vector2.ONE * a[1]), Rect2(a[5] / 4 * a[1], 0, a[1], a[1]))
	for o in ondas:
		if o[3] < 0: continue   # onda que ainda nao comecou
		var k: float = o[3] / 14.0
		draw_arc(Vector2(o[0], o[1]) - c, o[2] * sqrt(k), 0, TAU, 28, Color(1, .95, .75, (1 - k) * .8), maxf(1, 5 * (1 - k)))
	# zona de perigo
	for r in [[0.0, sim.e.zona_e / U], [sim.e.zona_d / U, Simulacao.LARG * 16.0]]:
		var a: float = maxf(r[0] - c.x, 0)
		var b: float = minf(r[1] - c.x, 640)
		if b > a:
			draw_rect(Rect2(a, 0, b - a, tela.y), Color(.9, .15, .1, .22 + .08 * sin(t * .15)))
			draw_rect(Rect2(b - 2 if r[0] == 0.0 else a, 0, 2, tela.y), Color("ff6a4a"))
	if clarao > 0: draw_rect(Rect2(Vector2.ZERO, tela), Color(1, .97, .88, clarao))
	if dor > 0:
		for k in 5:
			draw_rect(Rect2(k * 3, k * 3, 640 - k * 6, tela.y - 1 - k * 6), Color(.95, .12, .1, dor * (.6 - k * .11)), false, 3)
	_painel(c)

## Perigos da fase. Atras dos robos fica o que e fixo (bicos, trilho, placas); na frente, o que machuca.
func _perigos(c: Vector2, frente: bool) -> void:
	for p in Perigos.lista(sim.e.fase, sim.e.tick):
		var a := (Vector2(p[2], p[3]) / U - c).round()
		var b := (Vector2(p[4], p[5]) / U - c).round()
		if p[0] != "trem" and (b.x < -20 or a.x > 660): continue
		if b.y < -20 or a.y > tela.y + 20: continue
		var pisca: bool = p[1] == Perigos.AVISO and p[7] / 8 % 2 == 0
		match p[0]:
			"fogo": _fogo(a, b, p[1], p[7], pisca, frente)
			"choque": _choque(a, b, p[1], pisca, frente)
			"trem": _trem(a, b, c, p, pisca, frente)

func _placa(x: float, y: float, acesa: bool) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x, y - 9), Vector2(x + 9, y + 7), Vector2(x - 9, y + 7)]), Color("14141f"))
	draw_colored_polygon(PackedVector2Array([Vector2(x, y - 6), Vector2(x + 7, y + 6), Vector2(x - 7, y + 6)]), Color("ffd24a") if acesa else Color("6a5a2c"))
	draw_rect(Rect2(x - 1, y - 2, 2, 4), Color("14141f"))
	draw_rect(Rect2(x - 1, y + 3, 2, 2), Color("14141f"))

func _fogo(a: Vector2, b: Vector2, m: int, ha: int, pisca: bool, frente: bool) -> void:
	var meio := (a.x + b.x) / 2
	if not frente:
		# bico no chao, sempre visivel
		draw_rect(Rect2(a.x, b.y - 5, b.x - a.x, 5), Color("14141f"))
		draw_rect(Rect2(a.x + 2, b.y - 4, b.x - a.x - 4, 2), Color("ff6a4a") if pisca or m == Perigos.ATIVO else Color("7a4a34"))
		for k in 4: draw_rect(Rect2(a.x + 4 + k * 7, b.y - 2, 4, 2), Color("33374a"))
		if pisca: _placa(meio, b.y - 60, true)
		return
	if m == Perigos.QUIETO: return
	var alto := b.y - a.y
	if m == Perigos.AVISO: alto = 5 + ha * .12
	elif ha < 8: alto *= (ha + 1) / 8.0
	elif ha > 70: alto *= (80 - ha) / 10.0
	var larg := (b.x - a.x) / 2 if m == Perigos.ATIVO else 5.0
	# os dois lados balancam juntos: a chama nunca cruza com ela mesma
	var solta := minf(1, alto / 40)
	for camada in [[1.0, 1.0, Color("d9482b", .8)], [.7, .84, Color("ff9a3c", .9)], [.36, .62, Color("fff2b0")]]:
		var pts := PackedVector2Array([Vector2(meio - larg * camada[0], b.y - 4)])
		for k in range(1, 7):
			var y: float = k / 7.0
			pts.append(Vector2(meio - larg * camada[0] * (1 - y * .45) + sin(t * .7 + k * 1.9) * 2.5 * solta, b.y - 4 - alto * camada[1] * y))
		pts.append(Vector2(meio + sin(t * .5) * 4 * solta, b.y - 4 - alto * camada[1]))
		for k in range(6, 0, -1):
			var y: float = k / 7.0
			pts.append(Vector2(meio + larg * camada[0] * (1 - y * .45) + sin(t * .7 + k * 1.9) * 2.5 * solta, b.y - 4 - alto * camada[1] * y))
		pts.append(Vector2(meio + larg * camada[0], b.y - 4))
		if alto > 3: draw_colored_polygon(pts, camada[2])

func _choque(a: Vector2, b: Vector2, m: int, pisca: bool, frente: bool) -> void:
	var de := maxf(a.x, -20)
	var ate := minf(b.x, 660)
	if not frente:
		var cor := Color("8be9ff") if m == Perigos.ATIVO else (Color("ffd24a") if pisca else Color("4f7fa6"))
		draw_rect(Rect2(de, b.y, ate - de, 4), Color("14141f"))
		var x := a.x
		while x < b.x:
			if x > -20 and x < 660: draw_rect(Rect2(x + 2, b.y + 1, 12, 2), cor)
			x += 16
		if pisca:
			x = a.x + 56
			while x < b.x:
				if x > -20 and x < 660: _placa(x, b.y - 24, true)
				x += 112
		return
	if m != Perigos.ATIVO: return
	draw_rect(Rect2(de, b.y - 10, ate - de, 10), Color("8be9ff", .16 + .08 * sin(t * .9)))
	for cam_ in 2:
		var pts := PackedVector2Array()
		var x := a.x + floorf((de - a.x) / 8) * 8
		while x <= ate:
			# o risco muda de forma a cada 3 quadros
			var r := float(hash(Vector3i(int(x - a.x), t / 3, cam_)) % 100) * .15
			if hash(Vector2i(int(x - a.x), t / 3)) % 9 == 0: r += 12
			pts.append(Vector2(x, b.y - 1 - r))
			x += 8
		if pts.size() > 1: draw_polyline(pts, Color("e8fbff") if cam_ else Color("5ab8ff"), 1 if cam_ else 2)

func _trem(a: Vector2, b: Vector2, c: Vector2, p: Array, pisca: bool, frente: bool) -> void:
	if not frente:
		# trilho: aparece tambem nos vaos, para dar para ver por onde o trem passa
		draw_rect(Rect2(0, b.y - 3, 640, 3), Color("14141f"))
		draw_rect(Rect2(0, b.y - 3, 640, 1), Color("ff6a4a") if pisca else Color("98a3b6"))
		var x := -fposmod(c.x, 32)
		while x < 640:
			draw_rect(Rect2(x, b.y - 2, 3, 2), Color("ff6a4a") if pisca else Color("5b6172"))
			x += 32
		return
	if p[1] == Perigos.AVISO:
		# setas correndo no sentido do trem, na borda por onde ele vem
		var l: int = p[6]
		for k in 3:
			if (p[7] / 6 - k) % 4 != 0 and not pisca: continue
			var o := Vector2(16 + k * 14 if l > 0 else 624 - k * 14, b.y - 24)
			draw_colored_polygon(PackedVector2Array([o + Vector2(l * 9, 0), o + Vector2(-l * 3, -9), o + Vector2(-l * 3, 9)]), Color("ff6a4a"))
		if pisca: Letras.escrever(self, "TREM!", Vector2(72 if l > 0 else 568, b.y - 28), Color("ffd24a"), 1, 1)
		return
	if p[1] != Perigos.ATIVO or b.x < -40 or a.x > 680: return
	var l: int = p[6]
	var comp := b.x - a.x
	var vag := comp / 3
	for k in 3:
		var x := a.x + k * vag
		var ponta: bool = k == (2 if l > 0 else 0)
		var corpo := PackedVector2Array([Vector2(x + 1, a.y + 4), Vector2(x + vag - 1, a.y + 4), Vector2(x + vag - 1, b.y - 5), Vector2(x + 1, b.y - 5)])
		if ponta:
			if l > 0: corpo = PackedVector2Array([Vector2(x + 1, a.y + 4), Vector2(x + vag - 26, a.y + 4), Vector2(x + vag - 6, a.y + 20), Vector2(x + vag, b.y - 12), Vector2(x + vag - 4, b.y - 5), Vector2(x + 1, b.y - 5)])
			else: corpo = PackedVector2Array([Vector2(x + 26, a.y + 4), Vector2(x + vag - 1, a.y + 4), Vector2(x + vag - 1, b.y - 5), Vector2(x + 4, b.y - 5), Vector2(x, b.y - 12), Vector2(x + 6, a.y + 20)])
		draw_colored_polygon(corpo, Color("7c8aa5"))
		var i := 28.0 if ponta and l < 0 else 4.0
		var f := vag - (28.0 if ponta and l > 0 else 4.0)
		draw_rect(Rect2(x + i, a.y + 4, f - i, 3), Color("c3cede"))
		draw_rect(Rect2(x + 3, a.y + 27, vag - 8, 4), Color("d8433a"))
		draw_rect(Rect2(x + 3, a.y + 31, vag - 8, 2), Color("8a2a2c"))
		draw_rect(Rect2(x + 3, b.y - 11, vag - 8, 6), Color("475066"))
		var w := x + i + 4
		while w + 10 <= x + f:
			draw_rect(Rect2(w, a.y + 11, 10, 10), Color("14141f"))
			draw_rect(Rect2(w + 1, a.y + 12, 8, 8), Color("ffe08a"))
			draw_rect(Rect2(w + 1, a.y + 17, 8, 3), Color("d99a4a"))
			w += 15
		corpo.append(corpo[0])
		draw_polyline(corpo, Color("14141f"), 2)
		for r in 4: draw_circle(Vector2(x + 12 + r * (vag - 24) / 3, b.y - 4), 4, Color("14141f"))
	# farol
	var nariz := Vector2(b.x - 3 if l > 0 else a.x + 3, b.y - 17)
	draw_colored_polygon(PackedVector2Array([nariz, nariz + Vector2(l * 110, -16), nariz + Vector2(l * 110, 16)]), Color("fff2b0", .22))
	draw_circle(nariz, 4, Color("fff2b0"))

## Teia enrolada no robo e garras do Tanque fincado
func _estado(m: Dictionary, q: Vector2) -> void:
	var w: float = m.ml / U
	var h: float = m.alt / U
	if m.lento > 0:
		var cor := Color("e8f2ff", minf(.85, m.lento / 40.0))
		for k in 4:
			var y := -h * (k + .5) / 4
			draw_line(q + Vector2(-w - 3, y + 5), q + Vector2(w + 3, y - 5), cor, 1)
			draw_line(q + Vector2(-w - 3, y - 5), q + Vector2(w + 3, y + 5), cor, 1)
	if m.ch == "tanque" and m.esp_t > 0:
		var a: float = float(m.esp_t) / Simulacao.FIRME
		for l in [-1, 1]:
			draw_line(q + Vector2(l * 16, -8), q + Vector2(l * (16 + 12 * a), 1), Color("14141f"), 5)
			draw_line(q + Vector2(l * 16, -8), q + Vector2(l * (16 + 12 * a), 1), Color("ffd24a") if a >= 1 else Color("98a3b6"), 3)
		if a >= 1: draw_arc(q - Vector2(0, h / 2), 32 + sin(t * .2) * 2, PI, TAU, 20, Color("ffd24a", .5), 2)

func _bloco(x: int, y: int) -> int:
	return 1 if x < 0 or y < 0 or x >= Simulacao.LARG or y >= Simulacao.ALT else sim.e.tiles[y * Simulacao.LARG + x]

func _blocos(c: Vector2) -> void:
	var tx := DesenhoMecha.tex("fases/blocos_" + Fases.TABELA[sim.e.fase].tema)
	for y in range(maxi(0, int(c.y) / 16), mini(int(c.y) / 16 + int(tela.y) / 16 + 2, Simulacao.ALT)):
		for x in range(maxi(0, int(c.x) / 16), mini(int(c.x) / 16 + 42, Simulacao.LARG)):
			var b := _bloco(x, y)
			if b == 0: continue
			var o := Vector2(x * 16 - c.x, y * 16 - c.y)
			var r := Vector2(x % 4 * 16, 32 + y % 2 * 16)
			if b == 2:
				r = Vector2(x % 2 * 16 + (0 if sim.e.vida_t[y * Simulacao.LARG + x] >= Simulacao.VIDA_BLOCO else 32), 64 + y % 2 * 16)
			elif _bloco(x, y - 1) != 1: r.y = 0
			elif _bloco(x, y - 2) != 1: r.y = 16
			draw_texture_rect_region(tx, Rect2(o, Vector2(16, 16)), Rect2(r, Vector2(16, 16)))
			if b == 1:
				if _bloco(x - 1, y) != 1: draw_rect(Rect2(o, Vector2(2, 16)), Color(0, 0, 0, .45))
				if _bloco(x + 1, y) != 1: draw_rect(Rect2(o + Vector2(14, 0), Vector2(2, 16)), Color(0, 0, 0, .55))

## Cabo do gancho, mira e raio do laser: tudo que sai do robo sem soltar
func _ligado(m: Dictionary, c: Vector2) -> void:
	var v := Vector2(Simulacao.vetor(m.mira)) / U
	var boca := Vector2(m.x, m.y - m.alt) / U + Vector2(0, 11) + v * 22 - c
	if m.guincho > 0: _cabo(boca - v * 12, Vector2(m.gx, m.gy) / U - c)
	if m.prep > 0 and m.armas[m.prep_slot].id == "laser":
		# aviso: linha fina ate a parede
		var fim := boca
		for k in 90:
			var q := fim + c
			if _bloco(int(q.x) / 16, int(q.y) / 16) == 1: break
			fim += v * 8
		if t % 4 < 2: draw_line(boca, fim, Color("ff5a6a", .6), 1)
	if m.feixe > 0:
		var fim := Vector2(m.fx, m.fy) / U - c
		var w: float = minf(m.feixe, 6) + t % 2 * 2
		draw_line(boca, fim, Color("3fa8ff", .45), w + 6)
		draw_line(boca, fim, Color("8be9ff"), w)
		draw_line(boca, fim, Color.WHITE, maxf(1, w - 4))
		for q in [boca, fim]:
			draw_circle(q, w * .5 + 4, Color("8be9ff", .7))
			draw_circle(q, w * .5 + 1, Color.WHITE)

func _cabo(a: Vector2, b: Vector2) -> void:
	draw_line(a, b, Color("14141f"), 3)
	draw_line(a, b, Color("98a3b6"), 1)

func _tiro(p: Dictionary, q: Vector2, c: Vector2) -> void:
	if p.id == "gancho" and not sim.a_pe(p.dono):
		var m := sim.corpo(p.dono)
		_cabo(Vector2(m.x, m.y - m.alt) / U + Vector2(0, 11) - c, q)
	match p.id:
		"chamas":
			var k: float = clampf(p.idade / 20.0, 0, 1)
			var s := 3.0 + k * 9
			draw_circle(q.round(), s, Color("d9482b").lerp(Color("4a3a40"), maxf(0, k - .6) * 2) * Color(1, 1, 1, .85 - k * .5))
			if k < .8: draw_circle(q.round(), s * .65, Color("ff9a3c", 1 - k * .6))
			if k < .5: draw_circle(q.round(), s * .35, Color("fff2b0"))
		"casco_tanque", "casco_esfera":
			var r := 4.0 if p.id == "casco_tanque" else 3.0
			draw_circle(q.round(), r, Color("ff9a3c"))
			draw_circle(q.round(), r * .55, Color("fff2b0"))
		"rifle", "escopeta", "pistola", "casco_padrao", "casco_aranha", "casco_aereo":
			var v := Vector2(p.vx, p.vy) / U
			draw_line(q - v * .9, q, Color("ff9a3c"), 2)
			draw_line(q - v * .4, q, Color("fff2b0"), 2)
		"teia":
			for k in 4:
				var v := Vector2.from_angle(k * PI / 4 + p.idade * .2) * 8
				draw_line(q - v, q + v, Color("e8f2ff"), 1)
			draw_arc(q, 5, 0, TAU, 8, Color("e8f2ff"), 1)
		"minas":
			draw_texture(DesenhoMecha.tex("t_minas"), (q + Vector2(-6, -1)).round())
			if p.idade > 40 and t / 10 % 2: draw_rect(Rect2(q.round() + Vector2(-1, -1), Vector2(3, 2)), Color("ffd0c0"))
		_:
			draw_set_transform(q.round(), Vector2(p.vx, p.vy).angle())
			var tx := DesenhoMecha.tex("t_" + p.id)
			draw_texture(tx, -tx.get_size() / 2)
			draw_set_transform(Vector2.ZERO)

func _barra(p: Vector2, w: float, h: float, v: float, cor: Color) -> void:
	draw_rect(Rect2(p - Vector2.ONE, Vector2(w + 2, h + 2)), Color("0d0d15"))
	draw_rect(Rect2(p, Vector2(w, h)), Color("33364a"))
	draw_rect(Rect2(p, Vector2(roundf(w * clampf(v, 0, 1)), h)), cor)

func _painel(c: Vector2) -> void:
	var m := sim.corpo(eu)
	var oy := tela.y - 180   # o painel fica sempre embaixo
	var r := sim.corpo(1 - eu)
	var pe := sim.a_pe(eu)
	if oy > 0: draw_rect(Rect2(0, oy + 145, 640, 35), Color(.03, .03, .08, .6))
	var vida: float = float(m.vida) / (Simulacao.VIDA_PILOTO if pe else m.vida_max)
	if not pe: _barra(Vector2(8, oy + 163), 110, 5, vida, Color("7ddc6a") if vida > .34 else Color("e0503c"))
	_barra(Vector2(8, oy + 171), 110, 3, m.energia / 1000.0, Color("e0503c") if m.pane and t / 5 % 2 else Color("6ac8ff"))
	if m.pane: Letras.escrever(self, "SEM ENERGIA", Vector2(8, oy + 137), Color("ff8a6a"))
	if pe:
		Letras.escrever(self, "A PÉ: UM TIRO MATA! ENTRE EM UM ROBÔ VAZIO", Vector2(136, oy + 162), Color("7dffd0"))
		if sim.vazio_perto(eu) >= 0: Letras.escrever(self, "%s: ENTRAR" % rotulo, Vector2(m.x, m.y) / U - c + Vector2(0, -34), Color("ffef9a"), 1, 1)
	else:
		_armas(m)
		# habilidade: verde = pronta; barra = recarregando
		var h: Dictionary = Chassis.TABELA[m.ch].esp
		var pode: bool = m.esp == 0 and not m.pane and m.energia >= int(h.energia)
		Letras.escrever(self, "%s: %s" % [rotulo_esp, h.nome], Vector2(8, oy + 149), Color("ffd24a") if m.esp_t > 0 else (Color("7dffd0") if pode else Color("777b90")))
		if m.esp > 0: _barra(Vector2(8, oy + 159), 60, 1, 1.0 - float(m.esp) / Melhorias.espera(m.ch, m.mel), Color("7dffd0"))
	# seta para o rival fora da tela
	var q := Vector2(r.x, r.y) / U + Vector2(0, -28) - c
	if r.vida > 0 and not Rect2(Vector2.ZERO, tela).has_point(q):
		var b := q.clamp(Vector2(12, 14), Vector2(628, oy + 148))
		var d := (q - b).normalized()
		draw_colored_polygon(PackedVector2Array([b + d * 8, b + d.orthogonal() * 5, b - d.orthogonal() * 5]), Color("ffd24a"))
		# distancia em metros: 1 bloco = 1 m
		var metros := roundi(Vector2(r.x - m.x, r.y - m.y).length() / U / 16)
		Letras.escrever(self, "%d M" % metros, b - d * Vector2(22, 14) - Vector2(0, 3), Color("ffd24a"), 1, 1)
	if pe: return
	if m.troca > 0: _barra((Vector2(m.x, m.y) / U - c + Vector2(-15, -66)).round(), 30, 3, m.troca / 30.0, Color("7dffd0"))
	elif m.chao:
		for it in sim.e.itens:
			if it.id != "caixa" and it.id != "" and it.idade > 35 and absi(it.x - m.x) < 18 * 256 and absi(it.y - m.y) < 30 * 256 and m.armas[0].id != "" and m.armas[1].id != "":
				Letras.escrever(self, "SEGURE BAIXO: " + Armas.nome(it.id), Vector2(m.x, m.y) / U - c + Vector2(0, -90), Color("ffef9a"), 1, 1)
				break

func _armas(m: Dictionary) -> void:
	var oy := tela.y - 180
	for s in 4:
		var x := 136 + s * 126
		var a: Dictionary = m.armas[s]
		var txt := Armas.nome(a.id)
		var cor := Color.WHITE
		if s < 2 and m.braco[s] <= 0:
			txt = "PERDIDO"
			cor = Color("e0503c")
		elif a.id == "": cor = Color("777b90")
		elif a.mun >= 0:
			txt += " %d" % a.mun
			if a.mun == 0: cor = Color("e0503c")
		var reserva := Armas.reserva_de(m) if s == 0 else ""
		if reserva != "":
			txt = Armas.nome(reserva)
			cor = Color("ffb04a")
		var soca := s == 1 and Armas.soca_sem_bala(m)
		if soca:
			txt = "SOCO"
			cor = Color("ffb04a")
		Letras.escrever(self, txt, Vector2(x, oy + 162), cor)
		if mouse and (s == 0 or s == mouse_arma): Letras.escrever(self, "CLIQUE ESQ." if s == 0 else "CLIQUE DIR.", Vector2(x, oy + 150), Color("ffef9a"))
		if (a.id != "" or reserva != "") and m.rec[s] > 0:
			_barra(Vector2(x, oy + 172), 60, 2, 1.0 - float(m.rec[s]) / maxi(1, Simulacao.SOCO if soca else int(Armas.TABELA[reserva if reserva != "" else a.id].recarga)), Color("ffd24a"))
