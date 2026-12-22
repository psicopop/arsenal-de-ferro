class_name Rotas extends RefCounted
## Caminhos pela arena. Cada ponto e um bloco onde o robo cabe em pe; as ligacoes
## tem sentido, porque cair e facil e subir depende do chassi.
const L := Simulacao.LARG
const A := Simulacao.ALT
const T := Simulacao.T
static var _prontas := {}

## tipo: "jato", "tanque", "aranha" ou "piloto"
static func tipo_de(ch: String) -> String:
	return ch if ch in ["tanque", "aranha"] else "jato"

static func de(fase: int, tipo: String) -> AStar2D:
	var k := "%d%s" % [fase, tipo]
	if not _prontas.has(k): _prontas[k] = _montar(Simulacao._arena(Fases.TABELA[fase]), tipo)
	return _prontas[k]

static func _montar(t: PackedByteArray, tipo: String) -> AStar2D:
	var g := AStar2D.new()
	g.reserve_space(L * A)
	var meia := 0 if tipo == "piloto" else 1
	var altura := 1 if tipo == "piloto" else 3
	var custo := PackedByteArray()   # 0 = nao cabe, 1 = livre, 2 = ha caixote no caminho
	custo.resize(L * A)
	for y in range(altura, A - 1):
		for x in range(1 + meia, L - 1 - meia):
			var c := 1
			for dy in altura:
				for dx in range(-meia, meia + 1):
					var b := t[(y - dy) * L + x + dx]
					if b == 1: c = 0
					elif b == 2 and c == 1: c = 2
			custo[y * L + x] = c
			if c: g.add_point(y * L + x, Vector2(x, y), 1.0 if c == 1 else 4.0)
	# quantos blocos de ar ha sob os pes
	var ar := PackedByteArray()
	ar.resize(L * A)
	# o mesmo, sem contar caixote: a Aranha pula pouco e ficava contando com um que ja quebrou
	var ar_firme := PackedByteArray()
	ar_firme.resize(L * A)
	for x in range(1 + meia, L - 1 - meia):
		var n := 30
		var n2 := 30
		for y in range(A - 2, 0, -1):
			var chao := false
			var firme := false
			for dx in range(-meia, meia + 1):
				chao = chao or t[(y + 1) * L + x + dx] != 0
				firme = firme or t[(y + 1) * L + x + dx] == 1
			n = 0 if chao else mini(30, n + 1)
			ar[y * L + x] = n
			n2 = 0 if firme else mini(30, n2 + 1)
			ar_firme[y * L + x] = n2 if tipo == "aranha" else n
	# quantos blocos cada um sobe com uma carga de energia
	var pulo: int = {"jato": 14, "piloto": 14, "tanque": 10, "aranha": 2}[tipo]
	for y in range(altura, A - 1):
		for x in range(1 + meia, L - 1 - meia):
			var i := y * L + x
			if custo[i] == 0: continue
			var parede := false
			var teto := false
			# so conta parede solida: o caixote pode nao estar mais la
			if tipo == "aranha":
				for dy in altura: parede = parede or t[(y - dy) * L + x - 2] == 1 or t[(y - dy) * L + x + 2] == 1
				for dx in range(-1, 2): teto = teto or t[(y - altura) * L + x + dx] == 1
			for d in [-1, 1]:
				# a Aranha que passou da beirada pisa em cima dela
				var beira := tipo == "aranha" and t[(y + 1) * L + x + 2 * d] == 1
				if custo[i + d] and (ar[i] <= pulo or teto or beira): g.connect_points(i, i + d, false)
				if y + 1 < A - 1 and custo[i + L + d] == 1 and custo[i + d]: g.connect_points(i, i + L + d, false)
			# nao desce por cima de caixote: do chao nao da para atirar para baixo
			if custo[i + L] == 1: g.connect_points(i, i + L, false)
			# atravessa plataforma de 2 blocos com BAIXO + PULO
			if ar_firme[i] == 0 and y + 2 + altura < A - 1 and custo[i + (2 + altura) * L] == 1:
				var fina := true
				for dx in range(-meia, meia + 1): fina = fina and t[(y + 1) * L + x + dx] != 2 and t[(y + 2) * L + x + dx] != 2
				if fina: g.connect_points(i, i + (2 + altura) * L, false)
			if custo[i - L] and (ar_firme[i] < pulo or parede): g.connect_points(i, i - L, false)
	return g

static func ponto(g: AStar2D, x: int, y: int) -> int:
	return g.get_closest_point(Vector2(float(x) / T - .5, float(y) / T - 1))

## Pontos do caminho, em blocos. Se nao da para chegar, vai ate onde der.
static func caminho(g: AStar2D, x0: int, y0: int, x1: int, y1: int) -> PackedVector2Array:
	return g.get_point_path(ponto(g, x0, y0), ponto(g, x1, y1), true)
