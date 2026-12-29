class_name Simulacao extends RefCounted
## Regras da luta. So usa inteiros, passo fixo e sorteio proprio, sem nos da
## Godot: mesmos comandos = mesmo resultado. E a base para o online (rollback).
## Todo o estado fica em `e`; `salvar()` e `restaurar()` copiam tudo.

const U := 256            # 1 pixel
const T := 16 * U         # 1 bloco
const LARG := 96
const ALT := 64
const CAIXA_Y := 24        # altura (em blocos) de onde cai a caixa de municao
const BOLA := 24 * U       # altura da Esfera rolando

const ESQ := 1
const DIR := 2
const CIMA := 4
const BAIXO := 8
const PULO := 16
const TIRO := [32, 64, 128, 256]
const TRAVA := 512
const SAIR := 1024
const ESPECIAL := 2048
const BOTOES := 4095       # todos os botoes acima
# mira livre (mouse): a direcao vai junto com os botoes, para o online trocar tudo num numero so
const MIRA_BIT := 12
const MIRAR := 1 << 19
const TUDO := (1 << 20) - 1
const VOLTA := 128         # direcoes numa volta completa; 0 = direita, 32 = baixo
const FREIO := 90          # quanto o golpe de perto segura quem ataca, por tick
const EMPURRA := 1400      # velocidade com que o golpe afasta quem apanha
const RECUA := 450         # e quem bate
const RECUA_MURO := 1700   # se quem apanha nao tem para onde ir, quem bate sai de perto
const SOCO := 70            # espera depois do soco
const CASCO := 10 * U       # altura da arma de reserva
const FIRME := 12          # ticks fincado ate o Tanque ganhar o bonus

const VEL_PILOTO := 330
const VIDA_PILOTO := 1      # um tiro mata
const VIDA_BLOCO := 60
const ENERGIA := 1000
const TEMPO := 120 * 60
const FECHAR := 40 * 60
const QUARTO := [0, 13, 25, 38, 50, 62, 74, 86, 98, 109, 121, 132, 142, 152, 162, 172, 181, 190, 198, 206, 213, 220, 226, 231, 237, 241, 245, 248, 251, 253, 255, 256, 256]

var e: Dictionary = {}
var eventos: Array = []   # so para som e efeitos; nao faz parte do estado

func _init(montagem1: Array, montagem2: Array, semente := 1, fase := 0, perigos := true, melhorias := [[], []]) -> void:
	var f: Dictionary = Fases.TABELA[fase]
	var chao: int = f.chao * T
	var tiles := _arena(f)
	var vida_t := PackedInt32Array()
	vida_t.resize(LARG * ALT)
	vida_t.fill(VIDA_BLOCO)
	e = {"tick": 0, "rng": semente, "pausa": 0, "guardado": [0, 0], "fase": fase, "perigos": perigos, "tiles": tiles, "vida_t": vida_t, "mechas": [
			_mecha(montagem1, 7 * T, chao, 1, 0, melhorias[0]), _mecha(montagem2, (LARG - 7) * T, chao, -1, 1, melhorias[1])],
		"pilotos": [_piloto(0), _piloto(1)],
		"tiros": [], "itens": [], "caixa": 600, "zona_e": 0, "zona_d": LARG * T}
	# dois robos vazios, de tipos diferentes, num piso sorteado: a mesma distancia para os dois
	var pisos := pisos_livres(tiles, f.chao)
	# ninguem espera em cima do trilho
	if perigos and f.has("perigo") and f.perigo.tipo == "trem": pisos = pisos.filter(func(p): return p[2] != f.perigo.onde[0][1])
	var piso: Array = pisos[_sorteio(pisos.size())]
	var vx: int = piso[0] + _sorteio(piso[1] - piso[0] + 1)
	var tipos: Array = Chassis.TABELA.keys()
	var k := _sorteio(tipos.size())
	var k2 := (k + 1 + _sorteio(tipos.size() - 1)) % tipos.size()
	e.mechas.append(_mecha(_montagem_vazia(tipos[k]), vx * T, piso[2] * T, 1, -1))
	e.mechas.append(_mecha(_montagem_vazia(tipos[k2]), (LARG - vx) * T, piso[2] * T, -1, -1))

func _montagem_vazia(ch: String) -> Array:
	var a := Armas.opcoes(0)
	var b := Armas.opcoes(1)
	while true:
		var m := [a[1 + _sorteio(a.size() - 1)], b[_sorteio(b.size())], "", "", ch]
		if Armas.valida(m): return m
	return []

## Onde um robo vazio pode aparecer, na metade esquerda: [x inicial, x final, linha do piso].
## So piso firme, com espaco para qualquer chassi e longe de onde o jogador comeca.
static func pisos_livres(t: PackedByteArray, chao: int) -> Array:
	var r := []
	for y in range(6, ALT - 3):
		var ini := -1
		for x in range(4, 46):
			var cabe: bool = x < 45 and (x >= 21 or absi(y - chao) >= 6)
			for cx in range(x - 2, x + 2):
				cabe = cabe and t[y * LARG + cx] == 1 and t[(y - 1) * LARG + cx] == 0 and t[(y - 2) * LARG + cx] == 0 and t[(y - 3) * LARG + cx] == 0
			if cabe and ini < 0: ini = x
			elif not cabe and ini >= 0:
				r.append([ini, x - 1, y])
				ini = -1
	return r

func salvar() -> Dictionary:
	return e.duplicate(true)

func restaurar(copia: Dictionary) -> void:
	e = copia.duplicate(true)

func resumo() -> int:
	return hash(var_to_str(e))

## -1 = em andamento, 0 ou 1 = vencedor, 2 = empate
func resultado() -> int:
	var a: bool = e.pilotos[0].vida <= 0
	var b: bool = e.pilotos[1].vida <= 0
	if a and b:
		return 2
	return 1 if a else (0 if b else -1)

static func vetor(i: int) -> Vector2i:
	i = posmod(i, VOLTA)
	return Vector2i(_cos(i), _cos(posmod(i - 32, VOLTA)))

static func _cos(i: int) -> int:
	if i <= 32: return QUARTO[32 - i]
	if i <= 64: return -QUARTO[i - 32]
	if i <= 96: return -QUARTO[96 - i]
	return QUARTO[i - 96]

static func direcao_para(dx: int, dy: int, passo := 1) -> int:
	var melhor := 0
	var valor := -9223372036854775807
	for i in range(0, VOLTA, passo):
		var v := vetor(i)
		var p := v.x * dx + v.y * dy
		if p > valor:
			valor = p
			melhor = i
	return melhor

func _sorteio(n: int) -> int:
	e.rng = (int(e.rng) * 1103515245 + 12345) & 0x7fffffff
	return (int(e.rng) >> 8) % n

static func _arena(f: Dictionary) -> PackedByteArray:
	var t := PackedByteArray()
	t.resize(LARG * ALT)
	for r in [[0, 0, 48, 2, 1], [0, 0, 2, ALT, 1], [0, ALT - 4, 48, 4, 1]] + f.blocos:
		for y in range(r[1], r[1] + r[3]):
			for x in range(r[0], r[0] + r[2]):
				t[y * LARG + x] = r[4]
				t[y * LARG + LARG - 1 - x] = r[4]
	return t

static func _mecha(montagem: Array, x: int, y: int, face: int, piloto: int, mel := []) -> Dictionary:
	var armas := []
	for s in 4:
		var id: String = montagem[s]
		armas.append({"id": id, "mun": 0 if id == "" else Melhorias.municao(id, mel)})
	var ch := Chassis.de(montagem)
	var d: Dictionary = Chassis.TABELA[ch]
	var vida := Melhorias.mais(int(d.vida), mel, Melhorias.BLINDAGEM)
	var braco := Melhorias.mais(int(d.braco), mel, Melhorias.BLINDAGEM)
	return {"ch": ch, "mel": mel.duplicate(), "piloto": piloto, "ultimo": piloto, "morto": false,
		"x": x, "y": y, "vx": 0, "vy": 0, "ml": int(d.larg) * U, "alt": int(d.alt) * U,
		"face": face, "mira": 0 if face > 0 else 64,
		"chao": true, "vida": vida, "vida_max": vida, "braco": [braco, braco], "armas": armas,
		"rec": [0, 0, 0, 0], "prep": 0, "prep_slot": -1, "energia": ENERGIA, "pane": false,
		"espera": 0, "ant": 0, "escudo": false, "corte": 0, "acertou": false,
		"soco": 0, "atordoado": 0, "piscar": 0, "jato": false, "troca": 0, "bateu": 0,
		"agarra": 0, "solto": 0, "voo": false, "bola": false, "toque": 0,
		"fogo": 0, "feixe": 0, "feixe_slot": 0, "fx": 0, "fy": 0, "guincho": 0, "gx": 0, "gy": 0, "passa": -9,
		"esp": 0, "esp_t": 0, "esp_x": 0, "esp_y": 0, "lento": 0, "queima": 0}

func _piloto(j: int) -> Dictionary:
	return {"x": 0, "y": 0, "vx": 0, "vy": 0, "ml": 5 * U, "alt": 15 * U, "face": 1, "mira": 0,
		"chao": false, "vida": VIDA_PILOTO, "energia": ENERGIA, "pane": false, "espera": 0, "ant": 0,
		"rec": 0, "inv": 0, "piscar": 0, "jato": false, "bateu": 0, "dentro": j, "passa": -9, "queima": 0}

## O que o jogador controla agora: o robo em que esta ou o piloto a pe
func corpo(j: int) -> Dictionary:
	var p: Dictionary = e.pilotos[j]
	return e.mechas[p.dentro] if p.dentro >= 0 else p

func a_pe(j: int) -> bool:
	return e.pilotos[j].dentro < 0

## De onde sai o tiro: e desse ponto que se mede a mira do mouse
func ombro(b: Dictionary) -> Vector2i:
	return Vector2i(b.x, b.y - 9 * U if b.has("dentro") else b.y - b.alt + 11 * U)

## Mira livre: aponta e vira o corpo para la, sem depender de para onde anda
func _apontar(b: Dictionary, c: int) -> void:
	b.mira = c >> MIRA_BIT & VOLTA - 1
	var lado := signi(vetor(b.mira).x)
	if lado != 0 and absi(b.get("agarra", 0)) != 1: b.face = lado

## Robo vazio que o piloto alcanca, ou -1
func vazio_perto(j: int) -> int:
	var p: Dictionary = e.pilotos[j]
	var melhor := -1
	var perto := 1 << 40
	for k in e.mechas.size():
		var m: Dictionary = e.mechas[k]
		if m.morto or m.piloto >= 0 or not _dentro(m, p.x, p.y - 7 * U, 8 * U): continue
		# com dois ao alcance, vale o mais proximo
		var d: int = absi(m.x - p.x) + absi(m.y - p.y)
		# um em cima do outro: entra no que ainda nao usou, e nao no que acabou de largar
		if m.ultimo == j: d += 1 << 30
		if d < perto:
			perto = d
			melhor = k
	return melhor

## Tudo que os ataques do jogador j podem atingir. O robo que ele mesmo
## acabou de deixar nao conta, para nao bloquear os proprios tiros.
func _alvos(j: int) -> Array:
	var r := []
	for m in e.mechas:
		if esquivando(m): continue
		if not m.morto and (m.piloto == 1 - j or (m.piloto < 0 and m.ultimo != j)): r.append(m)
	if a_pe(1 - j) and e.pilotos[1 - j].vida > 0: r.append(e.pilotos[1 - j])
	return r

## Arrancada do Padrao: nada acerta enquanto dura
func esquivando(m: Dictionary) -> bool:
	return m.get("esp_t", 0) > 0 and m.ch == "padrao"

## Tanque fincado no chao: mais dano e mais defesa
func firme(m: Dictionary) -> bool:
	return m.get("esp_t", 0) >= FIRME and m.ch == "tanque"

func solido(px: int, py: int) -> bool:
	var cx := px / T
	var cy := py / T
	if px < 0 or py < 0 or cx >= LARG or cy >= ALT:
		return true
	return e.tiles[cy * LARG + cx] != 0

func _livre(b: Dictionary, x: int, y: int) -> bool:
	for cy in range((y - b.alt) / T, (y - 1) / T + 1):
		# descendo por dentro de uma plataforma: as duas linhas dela nao contam
		if b.passa > 0 and (cy == b.passa or cy == b.passa + 1): continue
		for cx in range((x - b.ml) / T, (x + b.ml - 1) / T + 1):
			if solido(cx * T, cy * T):
				return false
	return true

## Da para descer pelo piso? So se ele tiver ate 2 blocos de espessura e o corpo couber embaixo.
func pode_descer(b: Dictionary) -> bool:
	if not b.chao or b.passa > 0: return false
	var topo: int = b.y / T
	if topo + 2 >= ALT: return false
	for cy in range(topo + 2, topo + 2 + (b.alt - 1) / T + 1):
		for cx in range((b.x - b.ml) / T, (b.x + b.ml - 1) / T + 1):
			if solido(cx * T, cy * T): return false
	return true

## BAIXO + PULO: atravessa a plataforma. Enquanto passa, nao anda para os lados nem usa o jato.
func _descer(b: Dictionary, c: int) -> bool:
	if b.passa > 0: return true
	if not (c & BAIXO and c & PULO) or b.ant & PULO or not pode_descer(b): return false
	b.passa = b.y / T
	b.vy = 500
	b.chao = false
	eventos.append(["pulo", b.x, b.y])
	return true

func passo(c1: int, c2: int) -> void:
	eventos.clear()
	# pausa de impacto: tudo congela por instantes, mas os botoes ficam guardados
	if e.pausa > 0:
		e.pausa -= 1
		e.guardado = [e.guardado[0] | c1 & BOTOES, e.guardado[1] | c2 & BOTOES]
		return
	e.tick += 1
	var c := [c1 | e.guardado[0], c2 | e.guardado[1]]
	e.guardado = [0, 0]
	for j in 2: _sair_entrar(j, c[j])
	for m in e.mechas:
		if not m.morto: _andar(m, c[m.piloto] if m.piloto >= 0 else 0)
	for j in 2:
		if a_pe(j): _andar_piloto(j, c[j])
		else: _agir(j, c[j])
	_mover_tiros()
	if e.perigos: _perigos()
	_mover_itens()
	_zona()
	_mortes()
	for m in e.mechas: m.ant = c[m.piloto] if m.piloto >= 0 else 0
	for j in 2: e.pilotos[j].ant = c[j]

func _impacto(n: int) -> void:
	e.pausa = maxi(e.pausa, n)

func _sair_entrar(j: int, c: int) -> void:
	var p: Dictionary = e.pilotos[j]
	if not (c & SAIR) or p.ant & SAIR or p.vida <= 0: return
	if p.dentro >= 0:
		_ejetar(j, -900)
		return
	var k := vazio_perto(j)
	if k < 0: return
	p.dentro = k
	e.mechas[k].piloto = j
	e.mechas[k].ultimo = j
	eventos.append(["entrou", p.x, p.y])

func _ejetar(j: int, vy: int) -> void:
	var p: Dictionary = e.pilotos[j]
	var m: Dictionary = e.mechas[p.dentro]
	m.piloto = -1
	for campo in ["prep", "corte", "soco", "agarra", "troca", "feixe", "guincho"]: m[campo] = 0
	m.prep_slot = -1
	m.escudo = false
	m.voo = false
	m.jato = false
	m.esp_t = 0
	p.dentro = -1
	p.passa = m.passa
	p.x = m.x
	p.y = m.y - m.alt / 4
	p.vx = m.vx / 2
	p.vy = vy
	p.face = m.face
	p.energia = ENERGIA
	p.pane = false
	p.inv = maxi(p.inv, 20)
	eventos.append(["saiu", p.x, p.y])

func _mortes() -> void:
	for m in e.mechas:
		if m.vida > 0 or m.morto: continue
		m.morto = true
		_impacto(10)
		eventos.append(["explosao", m.x, m.y - m.alt / 2, 60])
		eventos.append(["destruido", m.x, m.y - m.alt / 2])
		if m.piloto >= 0:
			# ultima chance: o piloto sai voando e ainda pode roubar um robo
			e.pilotos[m.piloto].inv = 90
			_ejetar(m.piloto, -1500)

func _andar_piloto(j: int, c: int) -> void:
	var p: Dictionary = e.pilotos[j]
	var dx := int(c & DIR != 0) - int(c & ESQ != 0)
	var dy := int(c & BAIXO != 0) - int(c & CIMA != 0)
	if p.inv > 0: p.inv -= 1
	if p.rec > 0: p.rec -= 1
	if p.piscar > 0: p.piscar -= 1
	if p.vida <= 0: return
	if c & MIRAR: _apontar(p, c)
	else:
		if dx != 0: p.face = dx
		if dx == 0 and (dy == 0 or (dy > 0 and p.chao)): p.mira = 0 if p.face > 0 else 64
		else: p.mira = direcao_para(dx, dy, 16)
	# mais lento que qualquer robo, para nao fugir para sempre
	var alvo := dx * VEL_PILOTO if c & TRAVA == 0 else 0
	p.vx += clampi(alvo - p.vx, -80, 80)
	p.jato = false
	if not _descer(p, c): _pular(p, c, 1150, 150, 600, 9)
	p.vy = mini(p.vy + 68, 2000)
	_recarregar(p, 0)
	_fisica(p)
	if c & (TIRO[0] | TIRO[1] | TIRO[2] | TIRO[3]) and p.rec == 0:
		var v := vetor(p.mira)
		var vel: int = Armas.TABELA.pistola.vel
		p.rec = int(Armas.TABELA.pistola.recarga)
		_tiro(j, "pistola", p.x + v.x * 6, p.y - 9 * U + v.y * 6, v.x * vel / U, v.y * vel / U)
		eventos.append(["tiro", p.x, p.y - 9 * U, "pistola", p.mira])

func _pular(b: Dictionary, c: int, forca: int, empuxo: int, teto: int, gasto: int) -> void:
	b.jato = false
	if not (c & PULO): return
	if b.chao and not (b.ant & PULO):
		b.vy = -forca
		b.chao = false
		eventos.append(["pulo", b.x, b.y])
	elif empuxo > 0 and not b.chao and b.vy > 100 - teto and not b.pane:
		b.vy = maxi(b.vy - empuxo, -teto)
		b.jato = true
		_gastar(b, gasto)

func _recarregar(b: Dictionary, carga: int) -> void:
	if b.espera > 0: b.espera -= 1
	else:
		var ganho := (14 if b.chao else 5) * (100 - carga)
		var n := Melhorias.nivel(b.get("mel", []), Melhorias.REATOR)
		if n == 0: ganho /= 100
		else:
			# guarda a sobra pelo relogio da luta: sem isso, uma melhoria pequena sumiria na conta
			ganho *= 100 + int(Melhorias.TABELA[Melhorias.REATOR].por) * n
			ganho = (int(e.tick) + 1) * ganho / 10000 - int(e.tick) * ganho / 10000
		b.energia = mini(ENERGIA, b.energia + ganho)
	if b.pane and b.energia >= 300: b.pane = false

func _fisica(b: Dictionary) -> void:
	b.bateu = 0
	if b.passa > 0: b.vx = 0
	var nx: int = b.x + b.vx
	if _livre(b, nx, b.y):
		b.x = nx
	elif b.chao and b.vx != 0 and _livre(b, nx, b.y - T):
		b.x = nx
		b.y -= T
	else:
		b.bateu = signi(b.vx)
		if b.vx > 0: b.x = (nx + b.ml - 1) / T * T - b.ml
		elif b.vx < 0: b.x = ((nx - b.ml) / T + 1) * T + b.ml
		b.vx = 0
	var ny: int = b.y + b.vy
	if _livre(b, b.x, ny):
		b.y = ny
		b.chao = false
	elif b.vy > 0:
		b.y = (ny - 1) / T * T
		if not b.chao and b.vy > 700: eventos.append(["pouso", b.x, b.y, b.vy])
		b.vy = 0
		b.chao = true
	else:
		b.y = ((ny - b.alt) / T + 1) * T + b.alt
		b.vy = 0
	# saiu da plataforma, por baixo ou por cima
	if b.passa > 0 and (b.y <= b.passa * T or b.y - b.alt >= (b.passa + 2) * T): b.passa = -9

## Quebra o que estiver encostado na frente, em toda a altura do robo
func _quebrar_frente(m: Dictionary, lado: int, alcance: int, dano: int) -> void:
	var y: int = m.y - 4 * U
	while y > m.y - m.alt:
		for d in range(2 * U, alcance * U + 3 * U, T / 2): _ferir_bloco(m.x + lado * (m.ml + d), y, dano)
		y -= T

func peso_de(m: Dictionary) -> int:
	var p := 0
	for a in m.armas:
		if a.id != "":
			p += int(Armas.TABELA[a.id].peso)
	return p

func _gastar(m: Dictionary, n: int) -> void:
	m.energia -= n
	m.espera = 22
	if m.energia <= 0:
		m.energia = 0
		m.pane = true

func _andar(m: Dictionary, c: int) -> void:
	var d: Dictionary = Chassis.TABELA[m.ch]
	var peso := peso_de(m)
	var dx := int(c & DIR != 0) - int(c & ESQ != 0)
	var dy := int(c & BAIXO != 0) - int(c & CIMA != 0)
	for i in 4:
		if m.rec[i] > 0: m.rec[i] -= 1
	if m.piscar > 0: m.piscar -= 1
	if m.solto > 0: m.solto -= 1
	if m.toque > 0: m.toque -= 1
	if m.esp > 0: m.esp -= 1
	if m.lento > 0: m.lento -= 1
	if m.atordoado > 0:
		m.atordoado -= 1
		dx = 0
		dy = 0
	if m.fogo > 0:
		m.fogo -= 1
		if m.fogo % 6 == 0: m.vida = maxi(0, m.vida - 2)
	# arrancada do Padrao ou rasante do Aereo em andamento
	var veloz: bool = m.esp_t > 0 and m.ch != "tanque"
	# golpe de perto finca os pes: quem ataca nao avanca
	var golpeando: bool = m.corte > 0 or m.soco > 0 or (m.prep > 0 and m.armas[m.prep_slot].id == "espada")
	var preso: bool = m.corte > 0 or m.soco > 0 or veloz
	var trava: bool = c & TRAVA != 0
	if not preso and m.atordoado == 0 and m.feixe == 0:
		var mx := dx
		if absi(m.agarra) == 1:
			# na parede, o robo olha para fora dela
			m.face = -m.agarra
			if dx == m.agarra: mx = 0
		elif dx != 0 and c & MIRAR == 0: m.face = dx
		if c & MIRAR: _apontar(m, c)
		elif mx == 0 and (dy == 0 or (dy > 0 and m.chao)):
			m.mira = 0 if m.face > 0 else 64
		else:
			m.mira = direcao_para(mx, dy, 16)
	if m.ch == "tanque":
		if c & ESPECIAL and m.piloto >= 0 and m.chao and not preso and m.atordoado == 0 and not m.pane and m.guincho == 0 and m.passa <= 0:
			if m.esp_t == 0: eventos.append(["fincou", m.x, m.y])
			m.esp_t = mini(m.esp_t + 1, FIRME)
			_gastar(m, 2)
			m.vx = 0
			dx = 0
			c &= ~PULO
		else: m.esp_t = 0
	# Esfera: segurar TRAVA vira bola; so levanta onde couber
	if m.ch == "esfera":
		if trava and not preso and m.prep == 0 and m.piloto >= 0:
			m.bola = true
			m.alt = BOLA
			trava = false
		elif m.bola:
			m.alt = int(d.alt) * U
			if _livre(m, m.x, m.y): m.bola = false
			else: m.alt = BOLA
			trava = false
	var vmax: int = int(d.vel) - peso * 4
	if m.ch == "tanque": vmax = int(d.vel) - peso * 2
	if m.bola: vmax = 1500
	vmax = Melhorias.mais(vmax, m.mel, Melhorias.MOTOR)
	if m.escudo or m.prep > 0 or m.feixe > 0: vmax /= 2
	if m.lento > 0: vmax /= 2
	var carga := 0
	for a in m.armas:
		if a.id != "": carga += int(Armas.TABELA[a.id].carga)
	# pegando fogo, a energia quase nao volta
	if m.fogo > 0: carga = 85
	if m.guincho > 0: _guinchar(m, c)
	elif m.agarra != 0 and not preso:
		_escalar(m, c, dx, dy, trava, vmax)
	else:
		if preso: m.agarra = 0
		if m.soco > 0: m.soco -= 1
		if golpeando: m.vx -= clampi(m.vx, -FREIO, FREIO)
		elif veloz:
			m.esp_t -= 1
			m.vx = m.esp_x
			m.vy = m.esp_y - 68   # desconta a gravidade logo abaixo
		elif not preso:
			var alvo := 0 if trava else dx * vmax
			var acel: int = (int(d.acel) if m.chao or m.voo else int(d.acel) * 11 / 20) - peso / 4
			# carregado, o Tanque ficava sem controle nenhum no ar
			acel = maxi(acel, 14)
			if m.bola: acel = 60
			m.vx += clampi(alvo - m.vx, -acel, acel)
		if veloz: m.jato = false
		elif not preso and m.atordoado == 0 and _descer(m, c):
			m.voo = false
			m.jato = false
		elif m.ch == "aereo":
			_voar(m, c, dy, trava, vmax)
		elif m.atordoado == 0:
			# preso na teia, pula e sobe menos
			var forca := 3 if m.lento > 0 else 4
			_pular(m, c, (int(d.pulo) - peso * 3) * forca / 4, 0 if m.bola or int(d.jato) == 0 else int(d.jato) - peso / 3, int(d.get("sobe", 0)) * forca / 4, int(d.get("gasto", 0)))
		if not m.voo: m.vy = mini(m.vy + 68, 2200)
	_recarregar(m, carga)
	var antes: int = m.vx
	_fisica(m)
	if veloz:
		if m.ch == "aereo" and (m.bateu != 0 or (m.chao and m.esp_y > 0)): m.esp_t = 0
		if m.esp_t == 0:
			m.vx /= 3
			m.vy /= 3
			if m.ch == "aereo": m.voo = not m.chao and not m.pane
	if m.bateu != 0:
		if m.ch == "tanque": _quebrar_frente(m, m.bateu, 0, 12)
		elif m.bola and absi(antes) > 900: _quebrar_frente(m, m.bateu, 0, VIDA_BLOCO)
	if m.ch == "aranha" and m.agarra == 0 and m.passa <= 0 and m.solto == 0 and not preso and m.atordoado == 0 and m.piloto >= 0:
		if dx != 0 and (not m.chao or dy < 0) and not _livre(m, m.x + dx * U, m.y): m.agarra = dx
		elif not m.chao and dy < 0 and not _livre(m, m.x, m.y - U): m.agarra = 2
		if m.agarra != 0:
			m.vx = 0
			m.vy = 0

## Gancho preso na parede: puxa o robo ate la. PULO solta antes.
func _guinchar(m: Dictionary, c: int) -> void:
	m.guincho -= 1
	m.jato = false
	var dx: int = m.gx - m.x
	var dy: int = m.gy - m.y + m.alt / 2
	var d := maxi(absi(dx), absi(dy))
	var parado: bool = m.guincho < 40 and absi(m.vx) < 200 and absi(m.vy) < 200
	if d < 36 * U or parado or m.guincho == 0 or m.atordoado > 0 or (c & PULO and not (m.ant & PULO)):
		m.guincho = 0
		# impulso final, para alcancar a beirada
		if m.atordoado == 0 and dy < 0: m.vy = -1150
		return
	m.vx = dx * 1600 / d
	m.vy = dy * 1600 / d

## Aranha: 1 = parede a direita, -1 = parede a esquerda, 2 = teto. PULO solta.
func _escalar(m: Dictionary, c: int, dx: int, dy: int, trava: bool, vmax: int) -> void:
	var g: int = m.agarra
	if trava:
		dx = 0
		dy = 0
	m.vx = 0
	m.vy = 0
	if (c & PULO and not (m.ant & PULO)) or m.atordoado > 0:
		m.agarra = 0
		m.solto = 14
		if g != 2 and m.atordoado == 0:
			m.vx = -g * 800
			m.vy = -900
		return
	if g == 2:
		if _livre(m, m.x, m.y - U):
			m.agarra = 0
			return
		m.vx = dx * vmax
		if dy > 0 and dx != 0 and not _livre(m, m.x + dx * U, m.y): m.agarra = dx
		return
	if _livre(m, m.x + g * U, m.y):
		# passou da beirada: sobe na plataforma
		m.agarra = 0
		m.vx = g * 500
		m.vy = -200 if dy <= 0 else 0
		return
	m.vy = dy * vmax
	if dy < 0 and not _livre(m, m.x, m.y - U):
		m.agarra = 2
		m.vy = 0
	elif dy > 0 and not _livre(m, m.x, m.y + U): m.agarra = 0

## Aereo: PULO liga e desliga; ligado, move em 8 direcoes e gasta energia
func _voar(m: Dictionary, c: int, dy: int, trava: bool, vmax: int) -> void:
	m.jato = false
	if c & PULO and not (m.ant & PULO) and m.atordoado == 0:
		if m.voo: m.voo = false
		elif not m.pane:
			m.voo = true
			if m.chao: m.vy = -900
			eventos.append(["pulo", m.x, m.y])
	if not m.voo: return
	if m.pane or (m.chao and dy > 0):
		m.voo = false
		return
	m.vy += clampi((0 if trava else dy * vmax) - m.vy, -60, 60)
	m.jato = true
	_gastar(m, 3)

func _agir(i: int, c: int) -> void:
	var m: Dictionary = corpo(i)
	m.escudo = false
	if c & ESPECIAL and not (m.ant & ESPECIAL): _especial(i, m, c)
	if m.ch == "aereo" and m.esp_t > 0:
		_golpe(i, m, 110, 16)
		_quebrar_frente(m, m.face, 0, 30)
		if m.acertou:
			m.esp_t = 0
			m.vx = -m.face * 300
			m.vy = -600
			m.voo = not m.pane
		return
	if m.bola:
		if absi(m.vx) > 900 and m.toque == 0:
			m.acertou = false
			_golpe(i, m, 80, 4)
			if m.acertou: m.toque = 45
		return
	if m.corte > 0:
		m.corte -= 1
		_golpe(i, m, int(Armas.TABELA.espada.dano), 46)
		_quebrar_frente(m, m.face, 30, 20)
	if m.soco > 0:
		_golpe(i, m, 90, 30)
		_quebrar_frente(m, m.face, 12, 30)
	if m.feixe > 0:
		_raio(i, m)
		m.feixe -= 1
		return
	if m.prep > 0:
		m.prep -= 1
		if m.prep == 0:
			var s: int = m.prep_slot
			m.prep_slot = -1
			_disparar(i, s)
		return
	if m.atordoado > 0 or m.corte > 0 or m.soco > 0:
		return
	for s in 4:
		if c & TIRO[s] == 0:
			continue
		var id: String = m.armas[s].id
		var novo: bool = m.ant & TIRO[s] == 0
		if s == 0 and Armas.reserva_de(m) != "":
			if m.rec[0] == 0: _atirar_reserva(i, m, c & MIRAR != 0)
			continue
		if id == "" or (s == 1 and Armas.soca_sem_bala(m)):
			# braco vazio, perdido ou (no esquerdo) com a arma sem bala: soco
			if s < 2 and novo and m.rec[s] == 0 and not m.pane:
				m.soco = 10
				m.acertou = false
				m.rec[0] = maxi(m.rec[0], SOCO)
				m.rec[1] = maxi(m.rec[1], SOCO)
				_gastar(m, 180)
				eventos.append(["soco", m.x, m.y])
				return
			continue
		if id == "escudo":
			if not m.pane:
				m.escudo = true
				_gastar(m, 3)
			continue
		if m.rec[s] > 0:
			continue
		if m.armas[s].mun == 0:
			if novo: eventos.append(["vazio", m.x, m.y])
			continue
		if m.pane and Armas.TABELA[id].has("energia"):
			continue
		var a: Dictionary = Armas.TABELA[id]
		m.rec[s] = int(a.recarga)
		if a.preparo > 0:
			m.prep = int(a.preparo)
			m.prep_slot = s
			eventos.append(["preparo", m.x, m.y, id])
			return
		_disparar(i, s)

## Habilidade de cada chassi. A do Tanque e segurar o botao: fica em _andar.
func _especial(i: int, m: Dictionary, c: int) -> void:
	if m.ch == "tanque": return
	if m.esp > 0 or m.atordoado > 0 or m.corte > 0 or m.soco > 0 or m.feixe > 0 or m.prep > 0 or m.guincho > 0 or m.passa > 0: return
	var h: Dictionary = Chassis.TABELA[m.ch].esp
	if m.pane or m.energia < int(h.energia):
		eventos.append(["vazio", m.x, m.y])
		return
	_gastar(m, int(h.energia))
	m.esp = Melhorias.espera(m.ch, m.mel)
	var v := vetor(m.mira)
	var meio: int = m.y - m.alt / 2
	match m.ch:
		"padrao":
			# com o mouse, foge para onde anda, e nao para onde mira
			var dx := int(c & DIR != 0) - int(c & ESQ != 0)
			var dy := int(c & BAIXO != 0) - int(c & CIMA != 0)
			if c & MIRAR and (dx != 0 or dy != 0): v = vetor(direcao_para(dx, dy, 16))
			m.esp_t = 10
			m.esp_x = v.x * 1900 / U
			m.esp_y = v.y * 1900 / U
			eventos.append(["arrancada", m.x, meio])
		"aereo":
			# do chao, sai rente; do ar, desce na diagonal
			m.esp_t = 22
			m.esp_x = m.face * 1700
			m.esp_y = 0 if m.chao else 1300
			m.voo = false
			m.acertou = false
			eventos.append(["rasante", m.x, meio])
		"aranha":
			var vel := int(Armas.TABELA.teia.vel)
			var boca := _boca(i, m.x, meio, v, 20)
			_tiro(i, "teia", boca.x, boca.y, v.x * vel / U, v.y * vel / U)
			eventos.append(["tiro", m.x + v.x * 20, meio + v.y * 20, "teia", m.mira])
		"esfera":
			eventos.append(["pulso", m.x, meio])
			var ficam := []
			for p in e.tiros:
				if p.dono != i and maxi(absi(p.x - m.x), absi(p.y - meio)) < 85 * U: eventos.append(["faisca", p.x, p.y])
				else: ficam.append(p)
			e.tiros = ficam
			for r in _alvos(i):
				var ry: int = r.y - r.alt / 2
				if absi(r.x - m.x) > 85 * U + r.ml or absi(ry - meio) > 85 * U: continue
				var lado := 1 if r.x > m.x or (r.x == m.x and m.face > 0) else -1
				_ferir(r, Melhorias.mais(40, m.mel, Melhorias.POTENCIA), r.x - lado * r.ml, ry, lado, "golpe")
				r.vx = lado * 1500
				r.vy = -700
				if r.has("atordoado"):
					r.atordoado = maxi(r.atordoado, 12)
					r.agarra = 0
					r.guincho = 0
			_impacto(3)

func _golpe(j: int, m: Dictionary, dano: int, alcance: int) -> void:
	if m.acertou: return
	var fx: int = m.x + m.face * (m.ml + alcance * U / 2)
	for r in _alvos(j):
		var ry: int = r.y - r.alt / 2
		if absi(r.x - fx) >= r.ml + alcance * U / 2 or absi(ry - m.y + m.alt / 2) >= (r.alt + m.alt) / 2: continue
		m.acertou = true
		var px: int = r.x - m.face * 8 * U
		_ferir(r, Melhorias.mais(dano, m.mel, Melhorias.POTENCIA), px, r.y - r.alt * 3 / 5, m.face, "golpe")
		# os dois se afastam: ninguem repete o golpe sem andar ate o rival de novo
		var encurralado: bool = r.has("atordoado") and (firme(r) or not _livre(r, r.x + m.face * 8 * U, r.y))
		r.vx = m.face * EMPURRA
		m.vx = -m.face * (RECUA_MURO if encurralado else RECUA)
		if r.has("atordoado"):
			r.atordoado = maxi(r.atordoado, 8)
			r.agarra = 0
			r.guincho = 0
		eventos.append(["golpe", px, ry])
		_impacto(6 if dano > 100 else 4)

func _tiro(i: int, id: String, x: int, y: int, vx: int, vy: int) -> Dictionary:
	var a: Dictionary = Armas.TABELA[id]
	var p := {"id": id, "dono": i, "x": x, "y": y, "vx": vx, "vy": vy, "dano": int(a.dano),
		"vida": int(a.vida), "raio": int(a.raio), "idade": 0, "dir": 0}
	if not a_pe(i):
		var m := corpo(i)
		p.dano = Melhorias.mais(p.dano, m.mel, Melhorias.POTENCIA)
		if id != "minas" and firme(m): p.dano = p.dano * _fincado(m) / 100
	e.tiros.append(p)
	return p

## Dano do Tanque fincado, em %: 140, e mais 5 por nivel de habilidade
func _fincado(m: Dictionary) -> int:
	return 140 + 5 * Melhorias.nivel(m.mel, Melhorias.HABILIDADE)

## Onde o tiro nasce: na ponta do cano, ou antes, se o rival estiver colado entre o ombro e ela
func _boca(i: int, x: int, y: int, v: Vector2i, cano: int) -> Vector2i:
	var alvos := _alvos(i)
	for d in range(0, cano, 4):
		for a in alvos:
			# 3 px de folga: de colado, o tiro reto nao passa raspando por cima da Aranha
			if not _dentro(a, x + v.x * d, y + v.y * d, 3 * U): continue
			return Vector2i(clampi(x + v.x * d, a.x - a.ml + 1, a.x + a.ml - 1), clampi(y + v.y * d, a.y - a.alt + 1, a.y - 1))
	return Vector2i(x + v.x * cano, y + v.y * cano)

## Arma do chassi. O tiro reto sai do casco, baixo o bastante para acertar o piloto a pe;
## na diagonal e com o mouse sai do ombro, de onde a mira e medida.
func _atirar_reserva(i: int, m: Dictionary, mouse: bool) -> void:
	var id := Armas.reserva_de(m)
	var a: Dictionary = Armas.TABELA[id]
	var v := vetor(m.mira)
	var baixo: bool = v.y == 0 and not mouse
	var boca := _boca(i, m.x, m.y - (CASCO if baixo else int(m.alt) - 11 * U), v, 24)
	m.rec[0] = int(a.recarga)
	if not firme(m): m.vx -= v.x * int(a.recuo) / U
	eventos.append(["tiro", boca.x, boca.y, id, m.mira])
	_tiro(i, id, boca.x, boca.y, v.x * int(a.vel) / U, v.y * int(a.vel) / U)

func _disparar(i: int, s: int) -> void:
	var m: Dictionary = corpo(i)
	var id: String = m.armas[s].id
	if id == "": return
	var a: Dictionary = Armas.TABELA[id]
	var v := vetor(m.mira)
	var boca := _boca(i, m.x, m.y - m.alt + 11 * U, v, 24)
	var bx := boca.x
	var by := boca.y
	if m.armas[s].mun > 0: m.armas[s].mun -= 1
	# a chama sai sem parar: um som a cada tres
	if id != "chamas" or m.armas[s].mun % 3 == 0: eventos.append(["tiro", bx, by, id, m.mira])
	if not firme(m):
		m.vx -= v.x * int(a.recuo) / U
		m.vy -= v.y * int(a.recuo) / U / 2
	match id:
		"rifle", "canhao":
			var d := _sorteio(90) - 45 if id == "rifle" else 0
			_tiro(i, id, bx, by, v.x * int(a.vel) / U - v.y * d / U, v.y * int(a.vel) / U + v.x * d / U)
		"escopeta":
			for k in 8:
				var d := (k * 2 - 7) * 62 + _sorteio(60) - 30
				var vel := int(a.vel) - _sorteio(300)
				_tiro(i, id, bx, by, (v.x * vel - v.y * d) / U, (v.y * vel + v.x * d) / U)
		"laser":
			_gastar(m, int(a.energia))
			m.feixe = 13
			m.feixe_slot = s
		"chamas":
			var d := _sorteio(280) - 140
			var vel := int(a.vel) + _sorteio(250)
			_tiro(i, id, bx, by, (v.x * vel - v.y * d) / U + m.vx / 2, (v.y * vel + v.x * d) / U)
		"gancho":
			_gastar(m, int(a.energia))
			_tiro(i, id, bx, by, v.x * int(a.vel) / U, v.y * int(a.vel) / U)
		"espada":
			_gastar(m, int(a.energia))
			m.corte = 10
			m.acertou = false
		"misseis":
			for k in 3:
				var dir := posmod(96 + m.face * (k + 1) * 4, VOLTA)
				var w := vetor(dir)
				var p := _tiro(i, id, m.x - m.face * 10 * U, m.y - m.alt - 4 * U, w.x * 4, w.y * 4)
				p.dir = dir
				p.idade = -k * 6
		"morteiro":
			# mirar para cima encurta o arco; para baixo, estica
			var vx := 1050
			var vy := -1350
			if v.y < -90: vx = 600 if absi(v.x) > 90 else 200; vy = -1750
			elif v.y > 90: vx = 1300; vy = -500
			_tiro(i, id, m.x - m.face * 8 * U, m.y - m.alt - 6 * U, m.face * vx + m.vx / 2, vy)
		"minas":
			var minhas := []
			for p in e.tiros:
				if p.id == "minas" and p.dono == i: minhas.append(p)
			if minhas.size() >= 3: e.tiros.erase(minhas[0])
			_tiro(i, id, m.x, m.y - 6 * U, 0, 0)

## Laser: atravessa robos e caixotes e para na primeira parede
func _raio(i: int, m: Dictionary) -> void:
	var v := vetor(m.mira)
	# sai do ombro, e nao do cano, para pegar tambem quem esta colado
	var x: int = m.x
	var y: int = m.y - m.alt + 11 * U
	var fere: bool = m.feixe % 3 == 1
	var alvos := _alvos(i)
	var feridos := []
	for k in 134:
		if x < 0 or y < 0 or x >= LARG * T or y >= ALT * T: break
		var b: int = e.tiles[y / T * LARG + x / T]
		if b == 1: break
		if fere:
			if b == 2: _ferir_bloco(x, y, 30)
			for a in alvos:
				if a in feridos or not _dentro(a, x, y, 3 * U): continue
				feridos.append(a)
				_ferir(a, Melhorias.mais(int(Armas.TABELA.laser.dano), m.mel, Melhorias.POTENCIA) * (_fincado(m) if firme(m) else 100) / 100, x, y, signi(v.x) if v.x != 0 else -a.get("face", 1), "bala")
		x += v.x * 6
		y += v.y * 6
	m.fx = x
	m.fy = y
	if fere: eventos.append(["faisca", x, y])

func _dentro(m: Dictionary, x: int, y: int, folga := 0) -> bool:
	return absi(x - m.x) < m.ml + folga and y > m.y - m.alt - folga and y < m.y + folga

func _mover_tiros() -> void:
	var vivos := []
	for p in e.tiros.duplicate():
		p.idade += 1
		p.vida -= 1
		var alvos := _alvos(p.dono)
		var alvo: Dictionary = corpo(1 - p.dono)
		var fim: bool = p.vida <= 0
		if p.id == "minas":
			p.vy = mini(p.vy + 60, 1500)
			if solido(p.x, p.y + p.vy + 3 * U): p.vy = 0
			p.y += p.vy
			for a in alvos:
				# robo vazio nao dispara mina
				if p.idade > 40 and (a.has("dentro") or a.piloto >= 0) and _dentro(a, p.x, p.y, 14 * U): fim = true
		else:
			if p.id == "morteiro": p.vy += 42
			if p.id == "chamas":
				p.vx = p.vx * 93 / 100
				p.vy = p.vy * 93 / 100 - 12
			if p.id == "misseis" and p.idade > 12:
				if p.idade % 4 == 0:
					var q := direcao_para(alvo.x - p.x, alvo.y - alvo.alt / 2 - p.y, 4)
					var dif := posmod(q - p.dir + 64, VOLTA) - 64
					p.dir = posmod(p.dir + signi(dif) * 4, VOLTA)
				var v := vetor(p.dir)
				var vel: int = mini(500 + p.idade * 16, int(Armas.TABELA.misseis.vel))
				p.vx = v.x * vel / U
				p.vy = v.y * vel / U
			var n := maxi(absi(p.vx), absi(p.vy)) / (5 * U) + 1
			# no primeiro passo confere tambem onde nasceu, para nao pular quem esta colado
			for k in range(-1 if p.idade == 1 else 0, n):
				if fim: break
				if k >= 0:
					p.x += p.vx / n
					p.y += p.vy / n
				for a in alvos:
					if not _dentro(a, p.x, p.y): continue
					fim = true
					if p.raio == 0:
						_ferir(a, p.dano, p.x, p.y, signi(p.vx), "bala")
						a.vx += p.vx / 24
						_efeito(p, a)
					break
				if k >= 0 and not fim and solido(p.x, p.y):
					fim = true
					if p.id == "gancho" and not a_pe(p.dono) and e.tiles[clampi(p.y / T, 0, ALT - 1) * LARG + clampi(p.x / T, 0, LARG - 1)] == 1:
						var m := corpo(p.dono)
						m.guincho = 45
						m.gx = p.x
						m.gy = p.y
						m.agarra = 0
						m.voo = false
						eventos.append(["prendeu", p.x, p.y])
					if p.raio == 0:
						_ferir_bloco(p.x, p.y, p.dano)
						eventos.append(["faisca", p.x, p.y])
		if fim:
			if p.raio > 0: _explodir(p.x, p.y, p.raio, p.dano, p.dono)
		else:
			vivos.append(p)
	# explosoes nao criam tiros, entao a lista nova e completa
	e.tiros = vivos

## O que chamas e gancho fazem alem do dano
func _efeito(p: Dictionary, a: Dictionary) -> void:
	if a.has("dentro") or (a.escudo and signi(p.vx) != a.face): return
	if p.id == "chamas": a.fogo = 100
	elif p.id == "teia":
		a.lento = 150
		eventos.append(["enroscou", a.x, a.y - a.alt / 2])
	elif p.id == "gancho" and not a_pe(p.dono):
		var m := corpo(p.dono)
		a.vx = signi(m.x - a.x) * 1900
		a.vy = clampi((m.y - a.y) / 14, -1500, 600) - 350
		a.atordoado = maxi(a.atordoado, 16)
		a.agarra = 0
		a.guincho = 0
		eventos.append(["prendeu", p.x, p.y])

func _explodir(x: int, y: int, raio: int, dano: int, dono: int) -> void:
	eventos.append(["explosao", x, y, raio])
	var perto := []
	for m in e.mechas:
		if not m.morto and not esquivando(m): perto.append(m)
	for j in 2:
		if a_pe(j): perto.append(e.pilotos[j])
	for m in perto:
		var dx: int = maxi(0, absi(x - m.x) - m.ml)
		var dy: int = maxi(0, maxi(m.y - m.alt - y, y - m.y))
		var dist := (maxi(dx, dy) + mini(dx, dy) * 3 / 8) / U
		if dist >= raio: continue
		var d := dano * (raio * 5 - dist * 3) / (raio * 5)
		if m == corpo(dono) or m.has("dentro"): d /= 2
		var lado := signi(m.x - x)
		_ferir(m, d, x, y, lado, "explosao")
		if d >= 100: _impacto(5)
		m.vx += lado * d * 5
		m.vy -= d * 4
	var rb := raio * U / T + 1
	for cy in range(y / T - rb, y / T + rb + 1):
		for cx in range(x / T - rb, x / T + rb + 1):
			var ddx := cx * T + T / 2 - x
			var ddy := cy * T + T / 2 - y
			if maxi(absi(ddx), absi(ddy)) < raio * U + T / 2:
				_ferir_bloco(cx * T + 1, cy * T + 1, dano)

func _ferir_bloco(x: int, y: int, dano: int) -> void:
	if x < 0 or y < 0 or x >= LARG * T or y >= ALT * T: return
	var bx := x / T
	var by := y / T
	if e.tiles[by * LARG + bx] != 2: return
	# o dano se espalha por 2x3 blocos: um buraco ja da passagem a um robo
	for cy in range(maxi(0, by - 1), mini(ALT, by + 2)):
		for cx in [bx, bx ^ 1]:
			var i: int = cy * LARG + cx
			if e.tiles[i] != 2: continue
			e.vida_t[i] -= dano
			if e.vida_t[i] <= 0:
				e.tiles[i] = 0
				eventos.append(["bloco", cx * T + T / 2, cy * T + T / 2])

## `sentido` = para onde o golpe viaja (1 = direita)
func _ferir(m: Dictionary, dano: int, x: int, y: int, sentido: int, tipo: String) -> void:
	if m.has("dentro"):
		if m.inv > 0: return
		m.vida = maxi(0, m.vida - dano)
		m.piscar = 5
		eventos.append(["acerto", x, y, dano])
		return
	var frente: bool = sentido != m.face
	if m.bola: dano = dano * 3 / 5
	if firme(m): dano = dano * (200 - 12 * Melhorias.nivel(m.mel, Melhorias.HABILIDADE)) / 300
	if m.escudo and frente:
		_gastar(m, dano * 3 / 2)
		eventos.append(["bloqueio", x, y])
		dano = dano / 2 if tipo == "explosao" else dano / 10
	m.vida = maxi(0, m.vida - dano)
	m.piscar = 5
	eventos.append(["acerto", x, y, dano])
	# pela frente atinge o braco direito; pelas costas, o esquerdo
	if tipo == "explosao":
		_ferir_braco(m, 0, dano / 3)
		_ferir_braco(m, 1, dano / 3)
	elif y < m.y - m.alt / 3:
		_ferir_braco(m, 0 if frente else 1, dano / 2)

func _ferir_braco(m: Dictionary, b: int, dano: int) -> void:
	if m.braco[b] <= 0: return
	m.braco[b] -= dano
	if m.braco[b] > 0: return
	m.braco[b] = 0
	var a: Dictionary = m.armas[b]
	if a.id != "":
		e.itens.append({"id": a.id, "mun": a.mun, "x": m.x, "y": m.y - m.alt + 11 * U,
			"vx": _sorteio(1000) - 500, "vy": -1100, "vida": 1500, "idade": 0})
	m.armas[b] = {"id": "", "mun": 0}
	if m.feixe_slot == b: m.feixe = 0
	if m.prep_slot == b:
		m.prep = 0
		m.prep_slot = -1
	_impacto(6)
	eventos.append(["braco", m.x, m.y - m.alt + 11 * U, b])

## Perigo da fase. Robo vazio nao perde vida; o piloto a pe e so arremessado: quem decide o round e o rival.
func _perigos() -> void:
	var corpos: Array = e.mechas.filter(func(m): return not m.morto)
	for j in 2:
		if a_pe(j) and e.pilotos[j].vida > 0: corpos.append(e.pilotos[j])
	for b in corpos:
		if b.queima > 0: b.queima -= 1
	for p in Perigos.lista(e.fase, e.tick):
		if p[1] == Perigos.QUIETO: continue
		var d: Dictionary = Perigos.TIPOS[p[0]]
		var meio: int = (p[2] + p[4]) / 2
		if p[1] == Perigos.AVISO:
			if p[7] % 20 == 0: eventos.append(["perigo_aviso", meio, p[5], p[0]])
			continue
		if p[7] % 20 == 0: eventos.append(["perigo_" + p[0], meio, p[5], p[0]])
		if p[0] == "trem":
			# abre caminho nos caixotes em cima do trilho
			var frente: int = p[4] - 1 if p[6] > 0 else p[2]
			for y in range(p[3], p[5], T): _ferir_bloco(frente, y + T / 2, 999)
		for b in corpos:
			if b.queima > 0 or esquivando(b) or not Perigos.toca(p, b): continue
			b.queima = int(d.cada)
			var piloto: bool = b.has("dentro")
			var lado: int = p[6] if p[0] == "trem" else (1 if b.x >= meio else -1)
			if not piloto and b.piloto >= 0:
				# sentido igual ao do corpo: o escudo nao segura, e nos pes nao fere os bracos
				_ferir(b, int(d.dano), b.x, b.y - 4 * U, b.face, "perigo")
			if p[0] == "trem":
				b.vx = lado * 2000
				b.vy = -1500
				b.passa = -9
				if not piloto:
					b.atordoado = maxi(b.atordoado, 14)
					b.agarra = 0
					b.guincho = 0
					if b.ch == "tanque": b.esp_t = 0
				_impacto(4)
			elif piloto:
				b.queima = 30
				b.vx = lado * 900
				b.vy = -1100

func _mover_itens() -> void:
	e.caixa -= 1
	if e.caixa == 0:
		e.itens.append({"id": "caixa", "mun": 0, "x": LARG * T / 2, "y": CAIXA_Y * T, "vx": 0, "vy": 0, "vida": 999999, "idade": 0})
	var ficam := []
	var perto := [false, false]
	for it in e.itens:
		it.idade += 1
		it.vida -= 1
		it.vy = mini(it.vy + 60, 1500)
		if solido(it.x + it.vx, it.y): it.vx = -it.vx / 2
		else: it.x += it.vx
		if solido(it.x, it.y + it.vy + 5 * U):
			if it.vy > 0: it.vx = 0
			it.vy = 0
		else:
			it.y += it.vy
		var pego: bool = it.vida <= 0
		# alterna quem e verificado primeiro para nao favorecer um jogador
		for k in 2:
			var j: int = (k + int(e.tick)) % 2
			if a_pe(j): continue
			var m: Dictionary = corpo(j)
			if pego or it.idade < 35 or m.vida <= 0 or not _dentro(m, it.x, it.y, 6 * U): continue
			if it.id == "caixa":
				for a in m.armas:
					if a.id != "" and a.mun >= 0:
						var cheio := Melhorias.municao(a.id, m.mel)
						a.mun = mini(cheio, a.mun + (cheio + 1) / 2)
				e.caixa = 1200
				pego = true
				eventos.append(["pegou", it.x, it.y])
				continue
			var destino := -1
			for b in 2:
				if m.braco[b] > 0 and m.armas[b].id == "" and destino < 0: destino = b
			if destino < 0:
				# maos cheias: segurar BAIXO no chao troca a arma
				perto[j] = true
				if m.ant & BAIXO and m.chao: m.troca += 1
				if m.troca >= 30:
					var b: int = Armas.TABELA[it.id].slot
					if m.braco[b] <= 0: b = 1 - b
					m.troca = -30
					var velha: Dictionary = m.armas[b]
					m.armas[b] = {"id": it.id, "mun": it.mun}
					it.id = velha.id
					it.mun = velha.mun
					it.vida = 1500
					eventos.append(["pegou", it.x, it.y])
				continue
			m.armas[destino] = {"id": it.id, "mun": it.mun}
			pego = true
			eventos.append(["pegou", it.x, it.y])
		if not pego: ficam.append(it)
	for j in 2:
		if not a_pe(j) and (not perto[j] or not (corpo(j).ant & BAIXO)): corpo(j).troca = 0
	e.itens = ficam

func _zona() -> void:
	var t: int = e.tick - TEMPO
	if t <= 0: return
	var meio := LARG * T / 2
	var larg := meio - (meio - 120 * U) * mini(t, FECHAR) / FECHAR
	e.zona_e = meio - larg
	e.zona_d = meio + larg
	for j in 2:
		var m := corpo(j)
		if m.has("dentro"):
			# o piloto tem um segundo para voltar a zona segura
			if t % 60 == 0 and m.inv == 0 and (t > FECHAR or m.x < e.zona_e or m.x > e.zona_d): m.vida = 0
			continue
		if m.x < e.zona_e or m.x > e.zona_d:
			m.vida = maxi(0, m.vida - 2)
			if t % 15 == 0: eventos.append(["acerto", m.x, m.y - m.alt / 2, 2])
		# depois de fechada, ninguem ganha por enrolar
		if t > FECHAR: m.vida = maxi(0, m.vida - 1)
