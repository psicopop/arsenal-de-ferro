class_name Loja extends RefCounted
## Telas do campeonato: lista de rivais, loja e premio. So desenha; as contas ficam em sim/campeonato.gd.
const PES := Vector2(320, 262)     # onde fica o robo ampliado
const ZOOM := 2.5
const PES_RIVAL := Vector2(58, 84)
const LUTAR := 6
const TROCAR := 7
const ICONES := ["caixa", "ombro", "canela", "mochila", "canhao", "cabeca"]
const OURO := Color("ffd24a")
const CLARO := Color("c9d2d9")
const FRACO := Color("8a8fa8")
const VERDE := Color("7dffd0")

static func _txt(ci: CanvasItem, s: String, x: float, y: float, cor := Color.WHITE, esc := 1, al := 1) -> void:
	Letras.escrever(ci, s, Vector2(x, y), cor, esc, al)

static func valor(n: int) -> String:
	var s := str(n)
	for i in range(s.length() - 3, 0, -3): s = s.insert(i, ".")
	return "$" + s

static func caixa(k: int) -> Rect2:
	return Rect2(16 if k < 3 else 444, 106 + k % 3 * 56, 180, 50)

static func _niveis(ci: CanvasItem, p: Vector2, n: int, proximo: bool) -> void:
	for i in Melhorias.NIVEL_MAX:
		var cor := OURO if i < n else (Color(OURO, .35) if proximo and i == n else Color("33364a"))
		ci.draw_rect(Rect2(p + Vector2(i * 14, 0), Vector2(11, 5)), cor)

static func _mudanca(c: Campeonato, k: int) -> String:
	var n: int = c.mel[k]
	var por: int = Melhorias.TABELA[k].por
	if k == Melhorias.HABILIDADE and c.montagem[4] == "tanque": return "NO TANQUE, FINCAR FICA MAIS FORTE"
	var sinal := "-" if k == Melhorias.HABILIDADE else "+"
	var agora := "%s%d%%" % [sinal, por * n] if n > 0 else "NORMAL"
	return "AGORA: " + agora + ("" if n >= Melhorias.NIVEL_MAX else "   DEPOIS: %s%d%%" % [sinal, por * (n + 1)])

static func loja(ci: CanvasItem, c: Campeonato, lin: int, t: int, recado: int, cor_rival: Color) -> void:
	var r := c.atual()
	# rival e dinheiro
	ci.draw_rect(Rect2(16, 10, 608, 84), Color(.07, .08, .14, .9))
	ci.draw_rect(Rect2(16, 10, 608, 84), Color(cor_rival, .5), false, 1)
	ci.draw_rect(Rect2(20, 14, 76, 76), Color(.02, .02, .06, .8))
	_txt(ci, "%s  %d DE %d" % ["CHEFE" if c.rival == Campeonato.RIVAIS.size() - 1 else "PRÓXIMO RIVAL", c.rival + 1, Campeonato.RIVAIS.size()], 108, 20, FRACO, 1, 0)
	_txt(ci, r.nome, 108, 38, cor_rival, 2, 0)
	_txt(ci, r.fala, 108, 60, Color.WHITE, 1, 0)
	_txt(ci, "%s   %s   PRÊMIO: %s" % [Chassis.TABELA[r.montagem[4]].nome, Fases.TABELA[r.fase].nome, valor(r.premio)], 108, 76, CLARO, 1, 0)
	_txt(ci, "DINHEIRO", 612, 20, FRACO, 1, 2)
	_txt(ci, valor(c.dinheiro), 612, 38, Color("ff6a4a") if recado > 0 else OURO, 2, 2)
	# plataforma do robo
	ci.draw_rect(Rect2(206, 106, 228, 162), Color(.02, .02, .06, .55))
	ci.draw_rect(Rect2(230, PES.y, 180, 4), Color("474d5c"))
	for k in 6:
		var q := caixa(k)
		var sel := k == lin
		var m: Dictionary = Melhorias.TABELA[k]
		ci.draw_rect(q, Color(.16, .15, .12, .95) if sel else Color(.07, .08, .14, .9))
		ci.draw_rect(q, OURO if sel else Color("474d5c"), false, 1)
		var tx := DesenhoMecha.tex(ICONES[k] if ICONES[k] in ["caixa", "canhao"] else "p%d_%s" % [DesenhoMecha.cores[0] + 1, ICONES[k]])
		var tam := tx.get_size() * (2.0 if tx.get_width() < 20 else 1.0)
		ci.draw_texture_rect(tx, Rect2((q.position + Vector2(24, 25) - tam / 2).round(), tam), false)
		_txt(ci, m.nome, q.position.x + 50, q.position.y + 8, Color("ffef9a") if sel else Color.WHITE, 1, 0)
		_niveis(ci, q.position + Vector2(50, 22), c.mel[k], sel and t / 20 % 2 == 0)
		var preco := c.preco(k)
		_txt(ci, "COMPLETO" if preco < 0 else valor(preco), q.position.x + 50, q.position.y + 35, VERDE if preco < 0 else (OURO if c.pode(k) else Color("a05a50")), 1, 0)
	for b in [[TROCAR, "TROCAR ROBÔ", 124], [LUTAR, "LUTAR!", 336]]:
		var s := Rect2(b[2], 296, 180, 22)
		var sel: bool = lin == b[0]
		ci.draw_rect(s, Color("8a4a1c") if sel else Color(.07, .08, .14, .9))
		ci.draw_rect(s, OURO if sel or b[0] == LUTAR else Color("474d5c"), false, 1)
		_txt(ci, b[1], b[2] + 90, 304, Color("ffef9a") if sel else (OURO if b[0] == LUTAR else CLARO))
	if lin == LUTAR: _txt(ci, "ENFRENTE " + r.nome, 320, 281, CLARO)
	elif lin == TROCAR: _txt(ci, "MUDE CHASSI, ARMAS E COR. AS MELHORIAS CONTINUAM", 320, 281, CLARO)
	else:
		_txt(ci, "DINHEIRO INSUFICIENTE" if recado > 0 else Melhorias.TABELA[lin].desc + "   " + _mudanca(c, lin), 320, 281, Color("ff8a70") if recado > 0 else CLARO)
	_txt(ci, "SETAS: ESCOLHER   PULO: " + ("LUTAR" if lin == LUTAR else "TROCAR" if lin == TROCAR else "COMPRAR") + "   ESC: MENU (FICA SALVO)", 320, 340, FRACO)

## Entrada do campeonato: quem ja caiu, quem falta e o que fazer
static func lista(ci: CanvasItem, c: Campeonato, opcoes: Array, lin: int, cores: Array) -> void:
	_txt(ci, "CAMPEÃO!" if c.campeao() else "CAMPEONATO", 320, 36, OURO, 3)
	_txt(ci, "VENCEU TODOS OS RIVAIS" if c.campeao() else "VENÇA OS RIVAIS E MELHORE SEU ROBÔ", 320, 64, CLARO)
	for k in Campeonato.RIVAIS.size():
		var r: Dictionary = Campeonato.RIVAIS[k]
		var y := 92 + k * 30
		var foi := k < c.rival
		ci.draw_rect(Rect2(150, y - 8, 340, 24), Color(.07, .08, .14, .85))
		if k == c.rival: ci.draw_rect(Rect2(150, y - 8, 340, 24), OURO, false, 1)
		_txt(ci, "%d" % (k + 1), 162, y, FRACO, 1, 0)
		_txt(ci, r.nome, 182, y, FRACO if foi else cores[r.cor], 1, 0)
		_txt(ci, Chassis.TABELA[r.montagem[4]].nome, 300, y, CLARO, 1, 0)
		_txt(ci, "VENCIDO" if foi else ("PRÓXIMO" if k == c.rival else "ESPERANDO"), 480, y, VERDE if foi else (OURO if k == c.rival else FRACO), 1, 2)
	_txt(ci, "DINHEIRO: %s    VITÓRIAS: %d    DERROTAS: %d" % [valor(c.dinheiro), c.vitorias, c.derrotas], 320, 100 + Campeonato.RIVAIS.size() * 30, CLARO)
	for i in opcoes.size():
		var y := 232 + i * 26
		if i == lin: ci.draw_rect(Rect2(170, y - 9, 300, 23), Color(1, .82, .29, .14))
		_txt(ci, opcoes[i], 320, y, Color("ffef9a") if i == lin else CLARO)
	_txt(ci, "CIMA/BAIXO: ESCOLHER   ENTER: CONFIRMAR   ESC: VOLTAR", 320, 336, FRACO)

static func premio(ci: CanvasItem, c: Campeonato, ganhou: bool) -> void:
	var g := c.ganhos
	ci.draw_rect(Rect2(190, 226, 260, 72), Color(.03, .03, .08, .85))
	ci.draw_rect(Rect2(190, 226, 260, 72), Color(OURO, .5), false, 1)
	_txt(ci, "PRÊMIO" if ganhou else "AJUDA PARA TENTAR DE NOVO", 200, 236, CLARO, 1, 0)
	_txt(ci, valor(g.premio), 440, 236, Color.WHITE, 1, 2)
	if ganhou:
		_txt(ci, "BÔNUS: %d%% DE VIDA" % g.vida, 200, 252, CLARO, 1, 0)
		_txt(ci, "+" + valor(g.bonus), 440, 252, VERDE, 1, 2)
	_txt(ci, "DINHEIRO", 200, 278, OURO, 1, 0)
	_txt(ci, valor(c.dinheiro), 440, 276, OURO, 2, 2)
	_txt(ci, "PULO: " + ("CONTINUAR" if c.campeao() else "IR PARA A LOJA"), 320, 316)
