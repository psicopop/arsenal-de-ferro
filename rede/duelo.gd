class_name Duelo extends RefCounted
## Luta pela internet: cada lado roda a mesma simulacao e so troca botoes.
## O botao do rival que ainda nao chegou e adivinhado (igual ao ultimo); se errou,
## volta ao passo errado e refaz. Nada aqui muda as regras: so chama sim.passo().
const ATRASO := 2         # passos entre apertar e valer, para adivinhar menos
const MAXIMO := 12        # passos que se pode andar sem noticia do rival
const CONFERE := 120      # de quantos em quantos passos os dois comparam a luta

var sim: Simulacao
var eu := 0
var rodada := 0
var atual := 0            # proximo passo a simular
var certo := 0            # passos simulados com os botoes verdadeiros dos dois
var meus := PackedInt32Array()
var deles := PackedInt32Array()
var eventos: Array = []   # som e efeitos deste quadro, sem repetir os refeitos
var esperando := 0        # quadros seguidos parado, sem noticia do rival
var diferente := false    # as duas lutas nao batem (nunca deveria acontecer)
var refeitos := 0         # so para medir
var _usados := PackedInt32Array()
var _estados := {}        # passo -> estado antes dele
var _tocados := {}        # evento -> ultimo passo em que tocou
var _ele_tem := 0         # quantos botoes meus o rival ja recebeu
var _folga_dele := 0
var _descanso := 0
var _somas := {}
var _soma := [0, 0]

func _init(s: Simulacao, lado: int, numero: int) -> void:
	sim = s
	eu = lado
	rodada = numero
	for i in ATRASO:
		meus.append(0)
		deles.append(0)

## Um quadro do jogo. Pode nao avancar, se estiver adiantado ou sem noticia.
func passo(botoes: int) -> void:
	eventos = []
	_corrigir()
	if sim.resultado() >= 0: return
	var folga := atual - deles.size()
	if folga >= MAXIMO:
		esperando += 1
		return
	esperando = 0
	# quem esta na frente perde um passo de vez em quando, ate os dois ficarem juntos
	_descanso -= 1
	if folga - _folga_dele >= 3 and _descanso <= 0:
		_descanso = 12
		return
	if meus.size() <= atual + ATRASO: meus.append(botoes)
	_simular(false)

func _corrigir() -> void:
	var ate := mini(deles.size(), atual)
	var erro := -1
	for i in range(certo, ate):
		if _usados[i] != deles[i]:
			erro = i
			break
	if erro >= 0:
		var alvo := atual
		sim.restaurar(_estados[erro])
		atual = erro
		while atual < alvo and sim.resultado() < 0:
			_simular(true)
			refeitos += 1
	ate = mini(deles.size(), atual)
	while certo < ate:
		if certo > 0 and certo % CONFERE == 0:
			_soma = [certo, hash(_estados[certo])]
			_somas[certo] = _soma[1]
		_estados.erase(certo)
		certo += 1

func _simular(refazendo: bool) -> void:
	_estados[atual] = sim.salvar()
	var dele := deles[atual] if atual < deles.size() else deles[-1]
	if _usados.size() <= atual: _usados.append(dele)
	else: _usados[atual] = dele
	if eu == 0: sim.passo(meus[atual], dele)
	else: sim.passo(dele, meus[atual])
	for ev in sim.eventos:
		var nome: String = ev[0] + (str(ev[3]) if ev[0] == "tiro" else "")
		if refazendo and absi(_tocados.get(nome, -99) - atual) <= 8: continue
		_tocados[nome] = atual
		eventos.append(ev.duplicate())
	atual += 1

## -1 enquanto o resultado puder mudar com botoes que ainda nao chegaram
func fim() -> int:
	return sim.resultado() if certo == atual else -1

## Manda tudo que o rival ainda nao confirmou: perder um pacote nao faz falta
func pacote() -> String:
	var p := PackedStringArray()
	for i in range(_ele_tem, mini(meus.size(), _ele_tem + 60)): p.append("%x" % meus[i])
	return "b%d;%d;%d;%d;%d;%d;%s" % [rodada, _ele_tem, deles.size(), atual - deles.size(), _soma[0], _soma[1], ",".join(p)]

func receber(txt: String) -> void:
	var p := txt.substr(1).split(";")
	if p.size() != 7 or int(p[0]) != rodada: return
	# pacotes podem chegar fora de ordem: so vale o que for mais novo
	var tem := int(p[2])
	if tem >= _ele_tem and tem <= meus.size():
		_ele_tem = tem
		_folga_dele = clampi(int(p[3]), -60, 60)
	var i := int(p[1])
	if p[6] != "":
		for b in p[6].split(","):
			if i == deles.size() and i < atual + 200: deles.append(b.hex_to_int() & Simulacao.TUDO)
			i += 1
	var k := int(p[4])
	if k > 0 and _somas.has(k):
		if _somas[k] != int(p[5]): diferente = true
