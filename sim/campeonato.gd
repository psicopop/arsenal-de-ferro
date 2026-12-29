class_name Campeonato extends RefCounted
## Campeonato de um jogador: lutar, ganhar dinheiro, melhorar o robo na loja, enfrentar o proximo.
## Para acrescentar um rival, copie um item da lista. nivel = dificuldade do robo (Robo.NIVEIS);
## mel = melhorias dele, na ordem de Melhorias.TABELA; cor = paleta (0 a 3).
const RIVAIS := [
	{"nome": "FERRUGEM", "fala": "MEU ROBÔ É VELHO, MAS AINDA MORDE!", "nivel": 0, "cor": 3, "fase": 0, "premio": 2000,
		"montagem": ["rifle", "", "misseis", "", "padrao"], "mel": [0, 0, 0, 0, 0, 0]},
	{"nome": "VESPA", "fala": "VOCÊ NÃO ACERTA O QUE NÃO ALCANÇA.", "nivel": 1, "cor": 2, "fase": 2, "premio": 3000,
		"montagem": ["rifle", "gancho", "misseis", "", "aereo"], "mel": [1, 0, 1, 1, 0, 0]},
	{"nome": "MURALHA", "fala": "NINGUÉM PASSA POR MIM. NINGUÉM.", "nivel": 2, "cor": 1, "fase": 1, "premio": 5000,
		"montagem": ["canhao", "espada", "misseis", "", "tanque"], "mel": [1, 1, 1, 1, 1, 1]},
]
const INICIAL := 1000      # dinheiro para a primeira compra
const BONUS := 40          # % do premio para quem vence os rounds sem perder vida
const CONSOLO := 35        # % do premio para quem perde a luta
const MONTAGEM := ["rifle", "espada", "misseis", "minas", "padrao"]

var dinheiro := INICIAL
var mel := [0, 0, 0, 0, 0, 0]
var rival := 0             # quantos ja venceu; igual ao total = campeao
var montagem := MONTAGEM.duplicate()
var vitorias := 0
var derrotas := 0
var vidas := []            # % de vida que sobrou em cada round vencido nesta luta
var ganhos := {}           # resultado da ultima luta, para a tela

## Fica ao lado das opcoes: quem troca Opcoes.arquivo (os testes) troca este tambem
static func arquivo() -> String:
	return Opcoes.arquivo.get_basename() + "_campeonato.cfg"

static func existe() -> bool:
	return FileAccess.file_exists(arquivo())

func campeao() -> bool:
	return rival >= RIVAIS.size()

func atual() -> Dictionary:
	return RIVAIS[mini(rival, RIVAIS.size() - 1)]

# ---------- loja

## Preco do proximo nivel; -1 = ja esta no maximo
func preco(k: int) -> int:
	return -1 if mel[k] >= Melhorias.NIVEL_MAX else int(Melhorias.TABELA[k].precos[mel[k]])

func pode(k: int) -> bool:
	return preco(k) >= 0 and dinheiro >= preco(k)

func comprar(k: int) -> bool:
	if not pode(k): return false
	dinheiro -= preco(k)
	mel[k] += 1
	salvar()
	return true

# ---------- luta

func comecar_luta() -> void:
	vidas = []
	ganhos = {}

func venceu_round(vida: int, vida_max: int) -> void:
	vidas.append(clampi(vida * 100 / maxi(1, vida_max), 0, 100))

func terminar(ganhou: bool) -> void:
	var p: int = atual().premio
	if ganhou:
		var soma := 0
		for v in vidas: soma += v
		var media: int = soma / maxi(1, vidas.size())
		ganhos = {"premio": p, "bonus": p * BONUS * media / 10000 / 10 * 10, "vida": media}
		vitorias += 1
		rival += 1
	else:
		ganhos = {"premio": p * CONSOLO / 100, "bonus": 0, "vida": 0}
		derrotas += 1
	dinheiro += ganhos.premio + ganhos.bonus
	salvar()

# ---------- progresso salvo

func salvar() -> void:
	var c := ConfigFile.new()
	for k in ["dinheiro", "mel", "rival", "montagem", "vitorias", "derrotas"]: c.set_value("campeonato", k, get(k))
	c.save(arquivo())

## O arquivo pode ter sido mexido ou vir de outra versao: so aceita o que faz sentido
static func carregar() -> Campeonato:
	var r := Campeonato.new()
	var c := ConfigFile.new()
	if c.load(arquivo()) != OK: return r
	for k in ["dinheiro", "rival", "vitorias", "derrotas"]:
		var x = c.get_value("campeonato", k, r.get(k))
		if x is int: r.set(k, clampi(x, 0, RIVAIS.size() if k == "rival" else 9999999))
	var m = c.get_value("campeonato", "mel", [])
	if m is Array and m.size() == r.mel.size():
		for k in m.size():
			if m[k] is int: r.mel[k] = clampi(m[k], 0, Melhorias.NIVEL_MAX)
	var a = c.get_value("campeonato", "montagem", [])
	if a is Array and a.size() == 5:
		var boa := true
		for s in 5: boa = boa and a[s] is String and a[s] in Armas.opcoes(s)
		if boa and Armas.valida(a): r.montagem = a
	return r
