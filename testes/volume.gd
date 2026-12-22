extends SceneTree
## Mede duracao, volume medio (RMS) e pico de cada audio, sem tocar.
## godot --headless --path . -s res://testes/volume.gd
func _init() -> void:
	for pasta in ["musica", "sons"]:
		for f in ResourceLoader.list_directory("res://audio/" + pasta):
			if not f.get_extension() in ["ogg", "mp3", "wav"]: continue
			var s: AudioStream = load("res://audio/%s/%s" % [pasta, f])
			var p := s.instantiate_playback()
			p.start(0)
			var soma := 0.0
			var pico := 0.0
			var n := 0
			var fim := minf(s.get_length(), 40.0)
			while n < fim * 44100:
				var b := p.mix_audio(1.0, 4096)
				if b.is_empty(): break
				for i in range(0, b.size(), 4):
					var a := maxf(absf(b[i].x), absf(b[i].y))
					soma += a * a
					pico = maxf(pico, a)
				n += b.size()
			print("%-32s %6.1fs  rms %6.1f dB  pico %5.1f dB" % [pasta + "/" + f, s.get_length(), linear_to_db(sqrt(soma * 4 / maxi(1, n)) + 1e-6), linear_to_db(pico + 1e-6)])
	quit()
