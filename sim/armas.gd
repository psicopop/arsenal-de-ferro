class_name Armas
## Dados das armas. Para balancear o jogo, mexa so neste arquivo.
## Tempos em ticks (60 = 1 segundo), velocidades em 1/256 de pixel por tick.

const SLOTS: Array[String] = ["BRAÇO DIR.", "BRAÇO ESQ.", "COSTAS", "UTILITÁRIO", "CHASSI"]
const ORCAMENTO := 100

const TABELA := {
	"rifle": {"nome": "RIFLE", "slot": 0, "estilo": "NEUTRO", "custo": 20, "peso": 14, "carga": 0,
		"dano": 22, "recarga": 9, "preparo": 0, "vel": 2048, "municao": 90, "vida": 70, "raio": 0, "recuo": 40,
		"desc": "TIRO RÁPIDO E SEGURO"},
	"escopeta": {"nome": "ESCOPETA", "slot": 0, "estilo": "CURTA", "custo": 25, "peso": 18, "carga": 0,
		"dano": 17, "recarga": 42, "preparo": 0, "vel": 2048, "municao": 18, "vida": 15, "raio": 0, "recuo": 420,
		"desc": "DEVASTADORA DE PERTO"},
	"canhao": {"nome": "CANHÃO", "slot": 0, "estilo": "ARTILHARIA", "custo": 40, "peso": 32, "carga": 10,
		"dano": 190, "recarga": 80, "preparo": 24, "vel": 2560, "municao": 10, "vida": 120, "raio": 30, "recuo": 1100,
		"desc": "LENTO, FORTE, QUEBRA PAREDES"},
	"laser": {"nome": "LASER", "slot": 0, "estilo": "ARTILHARIA", "custo": 35, "peso": 24, "carga": 12,
		"dano": 34, "recarga": 85, "preparo": 20, "vel": 0, "municao": -1, "vida": 0, "raio": 0, "recuo": 0, "energia": 300,
		"desc": "RAIO QUE ATRAVESSA TUDO. SÓ ENERGIA"},
	"espada": {"nome": "ESPADA", "slot": 1, "estilo": "CURTA", "custo": 20, "peso": 8, "carga": 5,
		"dano": 150, "recarga": 55, "preparo": 9, "vel": 0, "municao": -1, "vida": 0, "raio": 0, "recuo": 0, "energia": 130,
		"desc": "CORTA DE PERTO E EMPURRA O RIVAL"},
	"escudo": {"nome": "ESCUDO", "slot": 1, "estilo": "CONTROLE", "custo": 25, "peso": 20, "carga": 15,
		"dano": 0, "recarga": 0, "preparo": 0, "vel": 0, "municao": -1, "vida": 0, "raio": 0, "recuo": 0, "energia": 3,
		"desc": "SEGURE PARA BLOQUEAR A FRENTE"},
	"chamas": {"nome": "LANÇA-CHAMAS", "slot": 1, "estilo": "CURTA", "custo": 25, "peso": 16, "carga": 0,
		"dano": 10, "recarga": 3, "preparo": 0, "vel": 1250, "municao": 130, "vida": 20, "raio": 0, "recuo": 0,
		"desc": "QUEIMA E ATRASA A ENERGIA DO RIVAL"},
	"gancho": {"nome": "GANCHO", "slot": 1, "estilo": "CONTROLE", "custo": 20, "peso": 10, "carga": 5,
		"dano": 45, "recarga": 75, "preparo": 0, "vel": 2900, "municao": -1, "vida": 19, "raio": 0, "recuo": 0, "energia": 110,
		"desc": "PUXA O RIVAL, OU VOCÊ ATÉ A PAREDE"},
	"misseis": {"nome": "MÍSSEIS", "slot": 2, "estilo": "NEUTRO", "custo": 30, "peso": 22, "carga": 10,
		"dano": 48, "recarga": 120, "preparo": 10, "vel": 1050, "municao": 8, "vida": 150, "raio": 16, "recuo": 60,
		"desc": "TRÊS MÍSSEIS QUE PERSEGUEM"},
	"morteiro": {"nome": "MORTEIRO", "slot": 2, "estilo": "ARTILHARIA", "custo": 35, "peso": 28, "carga": 5,
		"dano": 150, "recarga": 90, "preparo": 16, "vel": 1500, "municao": 10, "vida": 300, "raio": 46, "recuo": 200,
		"desc": "TIRO EM ARCO. PASSA PAREDES"},
	"minas": {"nome": "MINAS", "slot": 3, "estilo": "CONTROLE", "custo": 20, "peso": 12, "carga": 5,
		"dano": 140, "recarga": 45, "preparo": 0, "vel": 0, "municao": 6, "vida": 3600, "raio": 42, "recuo": 0,
		"desc": "ATÉ TRÊS NO CHÃO"},
	# habilidade da Aranha
	"teia": {"nome": "TEIA", "slot": -1, "estilo": "", "custo": 0, "peso": 0, "carga": 0,
		"dano": 10, "recarga": 0, "preparo": 0, "vel": 2200, "municao": -1, "vida": 34, "raio": 0, "recuo": 0, "desc": ""},
	# armas de reserva: uma por chassi, fracas e sem fim. Quanto mais lento o robo, mais forte
	"casco_tanque": {"nome": "CANHÃO CURTO", "slot": -1, "estilo": "", "custo": 0, "peso": 0, "carga": 0,
		"dano": 60, "recarga": 40, "preparo": 0, "vel": 1900, "municao": -1, "vida": 48, "raio": 0, "recuo": 200, "desc": ""},
	"casco_esfera": {"nome": "TIRO PESADO", "slot": -1, "estilo": "", "custo": 0, "peso": 0, "carga": 0,
		"dano": 30, "recarga": 24, "preparo": 0, "vel": 1900, "municao": -1, "vida": 46, "raio": 0, "recuo": 80, "desc": ""},
	"casco_padrao": {"nome": "METRALHA", "slot": -1, "estilo": "", "custo": 0, "peso": 0, "carga": 0,
		"dano": 14, "recarga": 12, "preparo": 0, "vel": 2048, "municao": -1, "vida": 44, "raio": 0, "recuo": 30, "desc": ""},
	"casco_aranha": {"nome": "AGULHAS", "slot": -1, "estilo": "", "custo": 0, "peso": 0, "carga": 0,
		"dano": 9, "recarga": 9, "preparo": 0, "vel": 2048, "municao": -1, "vida": 42, "raio": 0, "recuo": 15, "desc": ""},
	"casco_aereo": {"nome": "FAGULHA", "slot": -1, "estilo": "", "custo": 0, "peso": 0, "carga": 0,
		"dano": 8, "recarga": 10, "preparo": 0, "vel": 2048, "municao": -1, "vida": 40, "raio": 0, "recuo": 10, "desc": ""},
	# arma do piloto a pe; slot -1 nao aparece na garagem
	"pistola": {"nome": "PISTOLA", "slot": -1, "estilo": "", "custo": 0, "peso": 0, "carga": 0,
		"dano": 12, "recarga": 14, "preparo": 0, "vel": 1800, "municao": -1, "vida": 45, "raio": 0, "recuo": 0, "desc": ""},
}

## Chave geral da arma de reserva e do soco sem bala: com false, a luta volta a ser exatamente a de antes.
static var reserva_ligada := true

static func reserva(ch: String) -> String:
	return "casco_" + ch if reserva_ligada else ""

## A reserva que o botao do braco direito dispara agora; "" = a arma do braco ainda serve
static func reserva_de(m: Dictionary) -> String:
	return reserva(m.ch) if m.armas[0].id == "" or m.armas[0].mun == 0 else ""

## Braco esquerdo com a arma sem bala: o botao dele da soco, ate a caixa de municao chegar
static func soca_sem_bala(m: Dictionary) -> bool:
	return reserva_ligada and m.armas[1].id != "" and m.armas[1].mun == 0

static func opcoes(slot: int) -> Array:
	if slot == 4: return Chassis.TABELA.keys()
	var r := [""]
	for id in TABELA:
		if TABELA[id].slot == slot:
			r.append(id)
	return r

static func soma(montagem: Array, campo: String) -> int:
	var t := 0
	for id in montagem:
		if TABELA.has(id):
			t += int(TABELA[id][campo])
	return t

static func valida(montagem: Array) -> bool:
	return soma(montagem, "custo") <= ORCAMENTO and soma(montagem, "peso") <= int(Chassis.TABELA[Chassis.de(montagem)].peso)

static func nome(id: String) -> String:
	if Chassis.TABELA.has(id): return Chassis.TABELA[id].nome
	return "VAZIO" if id == "" else String(TABELA[id].nome)
