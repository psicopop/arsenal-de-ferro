class_name Ajuda extends RefCounted
## Tela COMO JOGAR, no estilo dos manuais antigos: tres paginas desenhadas pelo jogo.
## Os nomes das teclas e das armas vem das tabelas, entao mudam junto com elas.
const PAGINAS := 3
const PES := Vector2(320, 226)   # onde pisa o robo ampliado da primeira pagina
const ZOOM := 3
const MONTAGEM := ["rifle", "espada", "misseis", "minas", "padrao"]
const OURO := Color("ffd24a")
const CLARO := Color("c9d2d9")
const FRACO := Color("8a8fa8")
const VERDE := Color("7dffd0")
# [acao em Controles.ACOES, titulo, explicacao, clique do mouse, lado, y, ponto no robo]
const PARTES := [
	[7, "ARMA DAS COSTAS", "MÍSSEIS OU MORTEIRO", "", 0, 48, Vector2(278, 82)],
	[4, "PULO E JATO", "SEGURE PARA SUBIR", "", 0, 98, Vector2(277, 126)],
	[8, "UTILITÁRIO", "MINAS", "", 0, 148, Vector2(282, 162)],
	[9, "TRAVAR", "MIRA SEM ANDAR", "", 0, 198, Vector2(294, 214)],
	[10, "SAIR E ENTRAR", "TROQUE DE ROBÔ. A PÉ, UM TIRO MATA", "", 1, 48, Vector2(338, 92)],
	[5, "BRAÇO DIREITO", "ARMA PRINCIPAL", "CLIQUE ESQ.", 1, 98, Vector2(374, 121)],
	[6, "BRAÇO ESQUERDO", "ESPADA, ESCUDO...", "CLIQUE DIR.", 1, 148, Vector2(382, 98)],
	[11, "ESPECIAL", "CADA ROBÔ TEM O SEU", "", 1, 198, Vector2(336, 146)]]

static func _t(ci: CanvasItem, s: String, x: float, y: float, cor := Color.WHITE, esc := 1, al := 0) -> void:
	Letras.escrever(ci, s, Vector2(x, y), cor, esc, al)

static func desenhar(ci: CanvasItem, pagina: int, t: int) -> void:
	_t(ci, ["COMO JOGAR", "AS ARMAS", "OS ROBÔS"][pagina], 320, 12, OURO, 2, 1)
	match pagina:
		0: _comandos(ci)
		1: _armas(ci)
		2: _robos(ci, t)
	_t(ci, "PÁGINA %d DE %d     LADOS: MUDAR     ESC: VOLTAR" % [pagina + 1, PAGINAS], 320, 344, FRACO, 1, 1)

static func _comandos(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(236, 40, 168, 196), Color(.1, .12, .22, .8))
	ci.draw_rect(Rect2(236, 40, 168, 196), Color(OURO, .5), false, 1)
	ci.draw_rect(Rect2(248, PES.y, 144, 3), Color("474d5c"))
	for p in PARTES:
		var dir: bool = p[4] == 1
		var x := 412 if dir else 12
		var y: int = p[5]
		_t(ci, p[1], x, y, OURO)
		var tecla: String = Controles.nome_tecla(Controles.teclas[0][p[0]])
		_t(ci, tecla + ("  OU  " + p[3] if p[3] != "" else ""), x, y + 12)
		_t(ci, "CONTROLE: " + Controles.nome_botao(Controles.botoes[0][p[0]]), x, y + 23, VERDE)
		_t(ci, p[2], x, y + 34, FRACO)
		var de := Vector2(408 if dir else 12 + p[1].length() * 6 + 4, y + 3)
		var alvo: Vector2 = p[6]
		var meio := Vector2(396 if dir else 244, y + 3)
		ci.draw_polyline(PackedVector2Array([de, meio, alvo]), Color(OURO, .75), 1)
		ci.draw_circle(alvo, 2.5, OURO)
	var n := func(k: int) -> String: return Controles.nome_tecla(Controles.teclas[0][k])
	ci.draw_rect(Rect2(12, 248, 616, 88), Color(.03, .03, .08, .7))
	var linhas := [
		["ANDAR E MIRAR", "%s %s %s %s OU MOUSE. NO CONTROLE, ANALÓGICO OU CRUZ" % [n.call(2), n.call(0), n.call(3), n.call(1)]],
		["MOUSE", "APONTE E CLIQUE. A RODINHA TROCA A ARMA DO CLIQUE DIREITO"],
		["DESCER DA PLATAFORMA", "BAIXO + PULO"],
		["PEGAR ARMA CAÍDA", "PARE EM CIMA. COM AS MÃOS CHEIAS, SEGURE BAIXO"],
		["PAUSA", "ESC. NO CONTROLE, START OU SELECT"],
		["OBJETIVO", "DESTRUA O ROBÔ E ACERTE O PILOTO. GANHA QUEM VENCER 2 ROUNDS"]]
	for i in linhas.size():
		_t(ci, linhas[i][0], 20, 255 + i * 13, OURO)
		_t(ci, linhas[i][1], 156, 255 + i * 13)

static func _armas(ci: CanvasItem) -> void:
	var k := 0
	for id in Armas.TABELA:
		var a: Dictionary = Armas.TABELA[id]
		if a.slot < 0: continue
		var gasta := "ENERGIA" if a.municao < 0 else "%d TIROS" % a.municao
		_ficha(ci, k, id, a.nome, Armas.SLOTS[a.slot] + "   " + gasta, a.desc)
		k += 1
	_ficha(ci, k, "", "SOCO", "BRAÇO VAZIO", "BRAÇO ESQ. SEM ARMA OU BALA? BATA ASSIM" if Armas.reserva_ligada else "PERDEU O BRAÇO OU A ARMA? BATA ASSIM")

static func _ficha(ci: CanvasItem, k: int, id: String, nome: String, onde: String, desc: String) -> void:
	var o := Vector2(12 + k % 2 * 312, 38 + k / 2 * 50)
	ci.draw_rect(Rect2(o, Vector2(304, 44)), Color(.07, .08, .14, .88))
	ci.draw_rect(Rect2(o, Vector2(52, 44)), Color(.14, .17, .3, .9))
	var tx := DesenhoMecha.tex(id if id != "" else "p1_braco")
	var tam := tx.get_size()
	var esc := 2 if tam.x <= 24 and tam.y <= 20 else 1
	ci.draw_texture_rect(tx, Rect2((o + Vector2(26, 22) - tam * esc / 2).round(), tam * esc), false)
	_t(ci, nome, o.x + 60, o.y + 7, OURO)
	_t(ci, onde, o.x + 298, o.y + 7, FRACO, 1, 2)
	_t(ci, desc, o.x + 60, o.y + 25)

static func _robos(ci: CanvasItem, t: int) -> void:
	var k := 0
	for ch in Chassis.TABELA:
		var d: Dictionary = Chassis.TABELA[ch]
		var y := 34 + k * 53
		ci.draw_rect(Rect2(12, y, 616, 49), Color(.07, .08, .14, .88))
		ci.draw_rect(Rect2(12, y, 76, 49), Color(.14, .17, .3, .9))
		DesenhoMecha.desenhar(ci, Simulacao._mecha(["rifle", "", "", "", ch], 0, 0, 1, k % 2), Vector2(48, y + 47), t)
		_t(ci, d.nome, 98, y + 8, OURO)
		_t(ci, d.desc, 98, y + 21)
		if Armas.reserva_ligada: _t(ci, "SEM BALA: " + Armas.nome(Armas.reserva(ch)), 480, y + 8, FRACO, 1, 2)
		_t(ci, "ESPECIAL: " + d.esp.nome + ". " + d.esp.desc, 98, y + 34, VERDE)
		var barras := [["VIDA", d.vida, 1450.0], ["RAPIDEZ", d.vel, 860.0], ["CARGA", d.peso, 110.0]]
		for b in 3:
			var v: Array = barras[b]
			_t(ci, v[0], 500, y + 8 + b * 13, FRACO)
			ci.draw_rect(Rect2(550, y + 8 + b * 13, 70, 6), Color("33364a"))
			ci.draw_rect(Rect2(550, y + 8 + b * 13, 70 * v[1] / v[2], 6), Color("6ac8ff"))
		k += 1
	_t(ci, "NA GARAGEM, MONTE O ROBÔ SEM PASSAR DE %d PONTOS NEM DO PESO" % Armas.ORCAMENTO, 320, 306, Color.WHITE, 1, 1)
	_t(ci, "FICOU SEM ROBÔ? CORRA ATÉ UM VAZIO: ELES MUDAM DE LUGAR A CADA ROUND", 320, 321, Color.WHITE, 1, 1)
