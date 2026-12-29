class_name Melhorias
## O que a loja do campeonato melhora no robo. So inteiros, porque entra na luta.
## Cada robo guarda os niveis em `mel`, na ordem desta tabela; vazio ou zero = robo normal.
## por = quanto muda por nivel, em %; precos = um por nivel.
enum {MUNICAO, BLINDAGEM, MOTOR, REATOR, POTENCIA, HABILIDADE}
const TABELA := [
	{"nome": "MUNIÇÃO", "desc": "MAIS TIROS EM TODAS AS ARMAS", "por": 20, "precos": [700, 1400, 2600]},
	{"nome": "BLINDAGEM", "desc": "MAIS VIDA NO ROBÔ E NOS BRAÇOS", "por": 8, "precos": [1200, 2400, 4200]},
	{"nome": "MOTOR", "desc": "ANDA E VOA MAIS RÁPIDO", "por": 6, "precos": [1100, 2200, 3800]},
	{"nome": "REATOR", "desc": "A ENERGIA VOLTA MAIS DEPRESSA", "por": 15, "precos": [900, 1800, 3200]},
	{"nome": "POTÊNCIA", "desc": "MAIS DANO EM TIROS E GOLPES", "por": 7, "precos": [1500, 3000, 5200]},
	{"nome": "HABILIDADE", "desc": "O ESPECIAL VOLTA MAIS CEDO", "por": 12, "precos": [800, 1600, 2800]},
]
const NIVEL_MAX := 3

static func nivel(mel: Array, k: int) -> int:
	return mel[k] if mel.size() > k else 0

static func mais(v: int, mel: Array, k: int) -> int:
	return v * (100 + int(TABELA[k].por) * nivel(mel, k)) / 100

## Arredonda para cima, para armas de poucos tiros tambem ganharem. -1 = sem municao.
static func municao(id: String, mel: Array) -> int:
	var n: int = Armas.TABELA[id].municao
	return n if n < 0 else (n * (100 + int(TABELA[MUNICAO].por) * nivel(mel, MUNICAO)) + 99) / 100

## Espera da habilidade. O Tanque nao tem espera: ele finca mais forte (veja _tiro e _ferir).
static func espera(ch: String, mel: Array) -> int:
	return int(Chassis.TABELA[ch].esp.recarga) * (100 - int(TABELA[HABILIDADE].por) * nivel(mel, HABILIDADE)) / 100
