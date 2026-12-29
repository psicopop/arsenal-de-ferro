class_name Fases
## Desenho das arenas em blocos (96x64), so a metade esquerda: a direita e espelhada.
## [x, y, largura, altura, tipo]  tipo 1 = solido, 2 = destrutivel (use x e y pares).
## A borda e o fundo (linha 60) ja vem prontos. "chao" = linha onde os jogadores comecam.
## Tres faixas: alto (2 a 24), meio (24 a 44) e subsolo (46 a 60). Entre um piso e o proximo,
## no maximo 10 blocos, com espaco livre ao lado: e o que o Tanque sobe com uma carga.
## A Aranha sobe pela borda: deixe 3 blocos livres junto dela no alto. Do subsolo ela sobe pelas
## abas de 2 blocos (x, 46 e x, 54) na beira dos buracos.
## "perigo" = o que ha de proprio na fase (perigos.gd): [x, linha do piso, largura], tambem espelhado.
## Cada item da lista comeca numa hora diferente; o trem usa so a linha.
const TABELA := [
	{"nome": "POSTO AVANÇADO", "desc": "EQUILIBRADA, COM TORRE CENTRAL", "tema": "posto", "chao": 44, "blocos": [
		[28, 18, 8, 2, 1], [8, 19, 10, 2, 1], [16, 11, 8, 2, 1], [42, 12, 6, 2, 1],
		[10, 36, 12, 2, 1], [5, 28, 6, 2, 1], [20, 27, 12, 2, 1], [40, 32, 8, 2, 1],
		[42, 34, 2, 10, 2], [28, 40, 2, 4, 2], [14, 32, 2, 4, 2], [30, 23, 2, 4, 2],
		[2, 44, 14, 2, 1], [22, 44, 12, 2, 1], [40, 44, 8, 2, 1],
		[12, 52, 7, 2, 1], [14, 46, 2, 2, 1], [17, 54, 2, 2, 1], [26, 52, 11, 2, 1], [44, 56, 2, 4, 2], [22, 56, 2, 4, 2]]},
	{"nome": "REFINARIA", "desc": "PASSARELAS ALTAS E MURO NO MEIO", "tema": "ind", "chao": 44, "perigo": {"tipo": "fogo", "onde": [[27, 44, 2], [42, 44, 2], [34, 24, 2], [24, 60, 2]]}, "blocos": [
		[20, 16, 10, 2, 1], [5, 16, 4, 2, 1], [38, 16, 10, 2, 1], [12, 8, 6, 2, 1], [30, 8, 8, 2, 1],
		[8, 38, 6, 2, 1], [18, 32, 10, 2, 1], [6, 25, 10, 2, 1], [34, 37, 8, 2, 1], [30, 24, 10, 2, 1],
		[46, 28, 2, 6, 1], [46, 34, 2, 10, 2], [22, 40, 2, 4, 2], [12, 21, 2, 4, 2],
		[2, 44, 10, 2, 1], [18, 44, 12, 2, 1], [36, 44, 12, 2, 1],
		[2, 52, 6, 2, 1], [6, 54, 2, 2, 1], [14, 52, 10, 2, 1], [18, 46, 2, 2, 1], [14, 54, 2, 2, 1], [32, 52, 10, 2, 1], [46, 54, 2, 6, 2], [28, 56, 2, 4, 2]]},
	{"nome": "CIDADE NEON", "desc": "POÇO CENTRAL E TIROS LONGOS", "tema": "city", "chao": 40, "perigo": {"tipo": "choque", "onde": [[34, 60, 28]]}, "blocos": [
		[30, 15, 10, 2, 1], [8, 21, 8, 2, 1], [5, 13, 6, 2, 1], [18, 12, 6, 2, 1], [42, 8, 6, 2, 1],
		[2, 40, 12, 4, 1], [14, 41, 2, 3, 1], [16, 42, 2, 2, 1], [18, 43, 2, 1, 1], [24, 34, 10, 2, 1], [6, 30, 10, 2, 1],
		[40, 28, 8, 2, 1], [20, 23, 8, 2, 1], [36, 36, 2, 8, 2], [28, 30, 2, 4, 2],
		[2, 44, 22, 2, 1], [30, 44, 10, 2, 1],
		[2, 52, 8, 2, 1], [8, 54, 2, 2, 1], [20, 52, 8, 2, 1], [22, 46, 2, 2, 1], [26, 54, 2, 2, 1], [36, 52, 8, 2, 1], [30, 56, 2, 4, 2], [14, 56, 2, 4, 2]]},
	{"nome": "VIADUTO", "desc": "VÁRIOS ANDARES E PISO QUE QUEBRA", "tema": "city2", "chao": 44, "perigo": {"tipo": "trem", "onde": [[0, 34, 96]]}, "blocos": [
		[8, 17, 12, 2, 1], [26, 17, 8, 2, 1], [38, 16, 10, 2, 1], [5, 9, 5, 2, 1], [20, 9, 6, 2, 1], [32, 8, 6, 2, 1],
		[12, 34, 22, 2, 1], [34, 34, 6, 2, 2], [40, 34, 8, 2, 1], [24, 36, 2, 8, 2],
		[5, 26, 5, 2, 1], [18, 26, 8, 2, 1], [36, 25, 12, 2, 1], [30, 30, 2, 4, 2],
		[2, 44, 14, 2, 1], [22, 44, 12, 2, 1], [34, 44, 6, 2, 2], [40, 44, 8, 2, 1],
		[14, 52, 6, 2, 1], [14, 46, 2, 2, 1], [18, 54, 2, 2, 1], [28, 52, 8, 2, 1], [42, 52, 6, 2, 1], [22, 56, 2, 4, 2]]},
]
