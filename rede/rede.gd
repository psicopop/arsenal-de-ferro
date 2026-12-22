class_name Rede extends RefCounted
## Conexao direta entre dois navegadores (WebRTC). O codigo que roda na pagina esta em ponte.gd.
## Um servico publico (PeerJS) so apresenta os dois; a luta passa direto de um para o outro.
## Os testes trocam esta classe por uma ligacao falsa: testes/online.gd.
var estado := "parado"    # parado, abrindo, esperando, ligando, ligado, caiu, erro
var erro := ""            # sem_sala, cheia, falhou, servico
var lado := 0             # 0 = quem criou a sala, 1 = quem entrou
var ms := 0               # ida e volta
var copiado := false
var recebidas: Array = [] # textos: "b..." = botoes, "{..." = mensagem
var _js: JavaScriptObject

static func existe() -> bool:
	return OS.has_feature("web")

func _init() -> void:
	if not existe(): return
	JavaScriptBridge.eval(Ponte.CODIGO, true)
	_js = JavaScriptBridge.get_interface("redeFerro")

## Codigo que veio no link do convite, ou vazio
func convite() -> String:
	return str(_js.sala) if _js else ""

func criar(codigo: String) -> void: _js.criar(codigo)
func entrar(codigo: String) -> void: _js.entrar(codigo)
func procurar(versao: String) -> void: _js.procurar(versao)
func copiar(codigo: String) -> void: _js.copiar(codigo)
func enviar(m: Dictionary) -> void: _js.enviar(JSON.stringify(m))
func rapido(txt: String) -> void: _js.rapido(txt)

func fechar() -> void:
	estado = "parado"
	recebidas = []
	_js.fechar()

func atualizar() -> void:
	var r = JSON.parse_string(str(_js.puxar()))
	if not r is Dictionary: return
	estado = r.e
	erro = r.erro
	lado = int(r.lado)
	ms = int(r.ms)
	copiado = r.copiado
	recebidas = r.m
