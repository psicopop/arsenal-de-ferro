class_name Som extends Node
## Musica, sons gravados (audio/) e bipes sintetizados ao abrir o jogo.
## Gravados: evento = camadas [arquivo, quantas variacoes, volume dB, tom]
const GRAVADOS := {
	"canhao": [["laserLarge", 5, -4, .6], ["lowFrequency_explosion", 2, 0, 1.0]],
	"escopeta": [["explosionCrunch", 2, -5, 1.7]],
	"morteiro": [["lowFrequency_explosion", 2, -2, 1.4]],
	"laser": [["laserLarge", 5, -2, 1.25], ["forceField", 5, -14, .7]],
	"gancho": [["doorOpen", 1, -4, 1.8]],
	"prendeu": [["impactMetal", 5, -2, 1.2], ["doorClose", 1, -4, 1.6]],
	"arrancada": [["thrusterFire", 1, -6, 1.8], ["forceField", 5, -12, 1.7]],
	"rasante": [["thrusterFire", 1, -4, 1.3], ["sword", 4, -8, .5]],
	"fincou": [["impactMetal", 5, 0, .5], ["doorClose", 1, -4, .8]],
	"teia": [["laserSmall", 4, -6, 1.8]],
	"enroscou": [["doorClose", 1, -6, 2.0]],
	"pulso": [["forceField", 5, -3, .6], ["lowFrequency_explosion", 2, -5, 1.6]],
	"casco_tanque": [["laserLarge", 5, -7, .8]],
	"casco_esfera": [["laserLarge", 5, -9, 1.1]],
	"pistola": [["laserSmall", 4, -4, 1.0]],
	"espada": [["sword", 4, -8, .8]],
	"golpe": [["sword_clash", 4, -8, .7], ["impactMetal", 5, 0, .6]],
	"bloqueio": [["forceField", 5, -14, 1.3], ["impactMetal", 5, -6, 1.3]],
	"acerto": [["impactMetal", 5, -9, 1.1]],
	"pouso": [["impactMetal", 5, -7, .5]],
	"explosao": [["explosionCrunch", 5, -3, 1.0]],
	"destruido": [["lowFrequency_explosion", 1, 4, .7], ["explosionCrunch", 5, 0, .6]],
	"braco": [["explosionCrunch", 3, -2, 1.3], ["impactMetal", 5, 0, .8]],
	"bloco": [["impactMetal", 5, -10, .75]],
	"entrou": [["doorClose", 1, 0, 1.0]],
	"saiu": [["doorOpen", 1, 0, 1.0]],
	"perigo_fogo": [["thrusterFire", 1, -9, .8]],
	"perigo_choque": [["forceField", 5, -8, 1.6]],
	"perigo_trem": [["lowFrequency_explosion", 2, -6, .8], ["thrusterFire", 1, -7, .5]],
}
## Ganho que deixa todas as musicas no mesmo volume (testes/volume.gd mede)
const MUSICAS := {"menu": ["ogg", -17.0], "posto": ["mp3", -7.5], "ind": ["ogg", -4.5], "city": ["mp3", -12.0], "city2": ["ogg", -15.0],
	"awake": ["mp3", -11.5], "rock": ["mp3", -14.5], "chefe": ["wav", -16.5], "destino": ["wav", -11.5], "cosmico": ["ogg", -14.0], "eletrica": ["ogg", -16.0]}
const DE_LUTA := ["posto", "ind", "city", "city2", "awake", "rock", "chefe", "destino", "cosmico", "eletrica"]   # sorteadas a cada round
var _sons := {}
var _canais := []
var _prox := 0
var _arqs := {}
var _mus := []
var _mus_i := 0
var tocando := ""
var baixa := false          # abaixa a musica na pausa e entre rounds
var _jatos := []
var jato := [false, false]

func _ready() -> void:
	for b in ["Musica", "Efeitos"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	# varios sons juntos nao podem distorcer
	if AudioServer.get_bus_effect_count(0) == 0: AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	Opcoes.aplicar()
	for ev in GRAVADOS:
		for c in GRAVADOS[ev]:
			if _arqs.has(c[0]): continue
			_arqs[c[0]] = []
			for i in 5:
				for nome in ["%s_00%d" % [c[0], i], "%s_%d" % [c[0], i]]:
					var arq := "res://audio/sons/%s.ogg" % nome
					if ResourceLoader.exists(arq): _arqs[c[0]].append(load(arq))
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Musica"
		m.volume_db = -60
		add_child(m)
		_mus.append(m)
		var f := AudioStreamPlayer.new()
		f.stream = load("res://audio/sons/thrusterFire_000.ogg").duplicate()
		f.stream.loop = true
		f.bus = "Efeitos"
		f.volume_db = -60
		f.pitch_scale = 1.0 + i * .12
		add_child(f)
		_jatos.append(f)
	# duracao, frequencia inicial, final, ruido (0-1), volume
	for d in [["rifle", .09, 700, 180, .6, .3], ["escopeta", .28, 300, 60, .85, .55], ["canhao", .5, 190, 35, .6, .8],
			["misseis", .35, 220, 700, .7, .35], ["morteiro", .22, 160, 70, .4, .6], ["minas", .08, 900, 600, 0, .3],
			["espada", .2, 1500, 300, .5, .35], ["golpe", .3, 420, 60, .6, .7], ["explosao", .6, 120, 25, .85, .8],
			["preparo", .3, 260, 900, .05, .3], ["bloqueio", .1, 1300, 900, .2, .3], ["acerto", .07, 260, 120, .7, .3],
			["pouso", .13, 100, 40, .5, .45], ["pulo", .15, 150, 380, .5, .25], ["soco", .16, 160, 420, .7, .4],
			["braco", .55, 800, 50, .65, .7], ["bloco", .15, 200, 70, .9, .35], ["pegou", .2, 600, 1200, 0, .3],
			["pistola", .07, 1100, 400, .3, .2], ["entrou", .3, 200, 800, .1, .35], ["saiu", .25, 700, 250, .3, .3],
			["chamas", .24, 90, 55, .96, .3], ["vazio", .05, 300, 300, .1, .25], ["menu", .05, 700, 700, 0, .2], ["ok", .15, 600, 1000, 0, .25], ["bipe", .12, 500, 500, 0, .3], ["perigo_aviso", .16, 880, 660, 0, .22]]:
		_sons[d[0]] = _criar(d[1], d[2], d[3], d[4], d[5])
	for i in 20:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		add_child(p)
		_canais.append(p)

func _criar(dur: float, f0: float, f1: float, ruido: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * 22050)
	var b := PackedByteArray()
	b.resize(n * 2)
	var fase := 0.0
	var r := 0.0
	for i in n:
		var k := float(i) / n
		fase += lerpf(f0, f1, sqrt(k)) / 22050
		if i % 3 == 0: r = randf_range(-1, 1)
		var q := 1.0 if fmod(fase, 1) < .5 else -1.0
		b.encode_s16(i * 2, int(lerpf(q * .6, r, ruido) * vol * (1 - k) * (1 - k) * 20000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = b
	return w

func tocar(nome: String) -> void:
	if GRAVADOS.has(nome):
		for c in GRAVADOS[nome]:
			var l: Array = _arqs[c[0]]
			if not l.is_empty(): _emitir(l[randi() % mini(c[1], l.size())], c[2], c[3])
	elif _sons.has(nome): _emitir(_sons[nome], 0, 1)

func _emitir(st: AudioStream, db: float, tom: float) -> void:
	var p: AudioStreamPlayer = _canais[_prox]
	_prox = (_prox + 1) % _canais.size()
	p.stream = st
	p.volume_db = db
	p.pitch_scale = tom * randf_range(.93, 1.07)
	p.play()

## Troca de musica com passagem suave; repetir o nome nao reinicia
func musica(nome: String) -> void:
	if nome == tocando: return
	tocando = nome
	_mus_i = 1 - _mus_i
	var st: AudioStream = load("res://audio/musica/%s.%s" % [nome, MUSICAS[nome][0]])
	# WAV ja repete pelo ajuste de importacao; a eletrica volta antes do final (bpm e beat_count)
	if not st is AudioStreamWAV: st.loop = true
	_mus[_mus_i].stream = st
	_mus[_mus_i].volume_db = -40
	_mus[_mus_i].play()

func _process(d: float) -> void:
	for i in 2:
		var m: AudioStreamPlayer = _mus[i]
		var alvo := -60.0
		if i == _mus_i and tocando != "": alvo = MUSICAS[tocando][1] - (9.0 if baixa else 0.0)
		m.volume_db = move_toward(m.volume_db, alvo, d * 45)
		if m.volume_db <= -59 and m.playing: m.stop()
		var j: AudioStreamPlayer = _jatos[i]
		j.volume_db = move_toward(j.volume_db, -13.0 if jato[i] else -60.0, d * (400 if jato[i] else 160))
		if jato[i] and not j.playing: j.play(randf() * 3)
		elif j.volume_db <= -59 and j.playing: j.stop()

func eventos(lista: Array) -> void:
	var feitos := {}
	for ev in lista:
		var n: String = ev[3] if ev[0] == "tiro" else ev[0]
		if n in ["casco_padrao", "casco_aranha", "casco_aereo"]: n = "rifle"
		if ev[0] == "faisca" or feitos.has(n): continue
		feitos[n] = true
		tocar(n)
