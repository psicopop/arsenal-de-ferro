class_name Fases
## Desenho das arenas em blocos (96x34), so a metade esquerda: a direita e espelhada.
## [x, y, largura, altura, tipo]  tipo 1 = solido, 2 = destrutivel (use x par).
## A borda e o chao (linha 30) ja vem prontos.
const TABELA := [
	{"nome": "POSTO AVANÇADO", "desc": "EQUILIBRADA, COM TORRE CENTRAL", "tema": "posto", "chao": 30, "vazio": [25, 13], "blocos": [
		[10, 22, 12, 2, 1], [2, 14, 9, 2, 1], [20, 13, 12, 2, 1], [40, 18, 8, 2, 1],
		[42, 20, 2, 10, 2], [28, 26, 2, 4, 2], [14, 18, 2, 4, 2], [30, 9, 2, 4, 2]]},
	{"nome": "REFINARIA", "desc": "PASSARELAS ALTAS E MURO NO MEIO", "tema": "ind", "chao": 30, "vazio": [35, 10], "blocos": [
		[8, 24, 6, 2, 1], [18, 18, 10, 2, 1], [6, 11, 10, 2, 1], [34, 23, 8, 2, 1], [30, 10, 10, 2, 1],
		[46, 14, 2, 6, 1], [46, 20, 2, 10, 2], [22, 26, 2, 4, 2], [12, 7, 2, 4, 2]]},
	{"nome": "CIDADE NEON", "desc": "BASES ELEVADAS E TIROS LONGOS", "tema": "city", "chao": 26, "vazio": [23, 9], "blocos": [
		[2, 26, 12, 4, 1], [14, 27, 2, 3, 1], [16, 28, 2, 2, 1], [18, 29, 2, 1, 1], [24, 20, 10, 2, 1], [6, 16, 10, 2, 1],
		[40, 14, 8, 2, 1], [20, 9, 8, 2, 1], [36, 22, 2, 8, 2], [28, 16, 2, 4, 2]]},
	{"nome": "VIADUTO", "desc": "DOIS ANDARES E PISO QUE QUEBRA", "tema": "city2", "chao": 30, "vazio": [44, 11], "blocos": [
		[12, 20, 22, 2, 1], [34, 20, 6, 2, 2], [40, 20, 8, 2, 1], [24, 22, 2, 8, 2],
		[2, 12, 8, 2, 1], [18, 12, 8, 2, 1], [36, 11, 12, 2, 1], [30, 16, 2, 4, 2]]},
]
