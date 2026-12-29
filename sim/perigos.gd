class_name Perigos
## Perigo proprio de cada fase. Tudo sai do relogio da luta (`tick`), sem guardar estado:
## por isso os dois lados do online veem sempre o mesmo. So inteiros, como em simulacao.gd.
## Onde fica cada um: campo "perigo" em fases.gd. O dano nunca mata o piloto a pe, so o joga longe.
const U := 256
const T := 16 * U
const LARG := 96
enum {QUIETO, AVISO, ATIVO}
## ticks: ciclo inteiro = quieto + aviso + ativo. "cada" = ticks entre um dano e o proximo.
const TIPOS := {
	"fogo": {"nome": "JATOS DE FOGO", "ciclo": 360, "aviso": 60, "ativo": 80, "dano": 14, "cada": 6},
	"choque": {"nome": "PISO ELÉTRICO NO POÇO", "ciclo": 600, "aviso": 80, "ativo": 120, "dano": 16, "cada": 10},
	"trem": {"nome": "TREM EM ALTA VELOCIDADE", "ciclo": 1080, "aviso": 110, "ativo": 176, "dano": 150, "cada": 70}}
const TREM_VEL := 10 * U
const TREM_COMP := 14 * T
const ALTURA := {"fogo": 5 * T, "choque": 4 * U, "trem": 3 * T}

static func nome(fase: int) -> String:
	return TIPOS[Fases.TABELA[fase].perigo.tipo].nome if Fases.TABELA[fase].has("perigo") else ""

## [tipo, momento, x0, y0, x1, y1, lado, ticks desde que esse momento comecou]. Quieto e aviso ja dizem onde vai ser.
static func lista(fase: int, tick: int) -> Array:
	var r := []
	if not Fases.TABELA[fase].has("perigo"): return r
	var p: Dictionary = Fases.TABELA[fase].perigo
	var d: Dictionary = TIPOS[p.tipo]
	for k in p.onde.size():
		var o: Array = p.onde[k]   # [x, linha do piso, largura]
		var t: int = tick + k * int(d.ciclo) / p.onde.size()
		var c: int = t % int(d.ciclo)
		var quieto: int = d.ciclo - d.aviso - d.ativo
		var m := QUIETO if c < quieto else (AVISO if c < quieto + d.aviso else ATIVO)
		var ha: int = c - [0, quieto, quieto + d.aviso][m]
		var y1: int = o[1] * T
		var y0: int = y1 - ALTURA[p.tipo]
		if p.tipo == "trem":
			# uma vez de cada lado, para ninguem levar vantagem
			var lado := 1 if t / int(d.ciclo) % 2 == 0 else -1
			var x0 := 0
			var x1 := LARG * T
			if m == ATIVO:
				x1 = ha * TREM_VEL
				x0 = x1 - TREM_COMP
				if lado < 0:
					x0 = LARG * T - ha * TREM_VEL
					x1 = x0 + TREM_COMP
			r.append([p.tipo, m, x0, y0, x1, y1, lado, ha])
			continue
		r.append([p.tipo, m, o[0] * T, y0, (o[0] + o[2]) * T, y1, 1, ha])
		# o espelho, a nao ser que ja esteja no meio
		if o[0] * 2 + o[2] != LARG: r.append([p.tipo, m, (LARG - o[0] - o[2]) * T, y0, (LARG - o[0]) * T, y1, -1, ha])
	return r

static func toca(p: Array, b: Dictionary, folga := 0) -> bool:
	return b.x + b.ml + folga > p[2] and b.x - b.ml - folga < p[4] and b.y > p[3] and b.y - b.alt < p[5]

## O perigo que atinge este corpo agora ou dentro de `antes` ticks (vazio = nenhum)
static func perto(fase: int, tick: int, b: Dictionary, antes: int, folga := 0) -> Array:
	for p in lista(fase, tick):
		if p[1] == QUIETO: continue
		if p[1] == AVISO and TIPOS[p[0]].aviso - p[7] > antes: continue
		if p[0] == "trem" and p[1] == ATIVO:
			# tudo na frente do trem conta; o que ele ja passou, nao
			var q: Array = p.duplicate()
			if p[6] > 0: q[4] = mini(LARG * T, p[4] + antes * TREM_VEL)
			else: q[2] = maxi(0, p[2] - antes * TREM_VEL)
			if toca(q, b, folga): return p
		elif toca(p, b, folga): return p
	return []
