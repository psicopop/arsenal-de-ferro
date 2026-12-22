class_name Chassis
## Tipos de robo. vel/acel/pulo em 1/256 de pixel por tick; larg = meia largura.
const PADRAO := "padrao"
const TABELA := {
	"padrao": {"nome": "PADRÃO", "resumo": "JATO", "vida": 1200, "braco": 260, "peso": 75, "larg": 12, "alt": 46,
		"vel": 680, "acel": 70, "pulo": 1240, "jato": 145, "desc": "EQUILIBRADO. SEGURE PULO PARA O JATO"},
	"tanque": {"nome": "TANQUE", "resumo": "BLINDADO", "vida": 1450, "braco": 360, "peso": 110, "larg": 17, "alt": 44,
		"vel": 560, "acel": 45, "pulo": 1050, "jato": 0, "desc": "NÃO VOA. ATROPELA PAREDES"},
	"aranha": {"nome": "ARANHA", "resumo": "ESCALA", "vida": 1050, "braco": 220, "peso": 62, "larg": 15, "alt": 34,
		"vel": 780, "acel": 90, "pulo": 1350, "jato": 0, "desc": "ANDA EM PAREDES E NO TETO"},
	"esfera": {"nome": "ESFERA", "resumo": "ROLA", "vida": 1150, "braco": 240, "peso": 70, "larg": 12, "alt": 46,
		"vel": 640, "acel": 65, "pulo": 1240, "jato": 120, "desc": "SEGURE TRAVAR PARA VIRAR BOLA"},
	"aereo": {"nome": "AÉREO", "resumo": "VOA", "vida": 950, "braco": 200, "peso": 50, "larg": 12, "alt": 42,
		"vel": 860, "acel": 55, "pulo": 900, "jato": 0, "desc": "PULO LIGA E DESLIGA O VOO"},
}

static func de(montagem: Array) -> String:
	return montagem[4] if montagem.size() > 4 else PADRAO
