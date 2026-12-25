extends Node
# Kodla üretilen basit ses efektleri (geçici)
var streams := {}
var players: Array = []
var idx := 0
var music: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	streams["coin"] = _tone(1200.0, 1800.0, 0.12, 0.0)
	streams["hit"] = _tone(180.0, 90.0, 0.12, 0.7)
	streams["hurt"] = _tone(140.0, 70.0, 0.2, 0.5)
	streams["portal"] = _tone(60.0, 240.0, 1.6, 0.15)
	streams["shot"] = _tone(400.0, 60.0, 0.25, 0.9)
	streams["ok"] = _tone(660.0, 990.0, 0.25, 0.0)
	streams["fail"] = _tone(220.0, 110.0, 0.4, 0.2)
	streams["pad0"] = _tone(330.0, 330.0, 0.3, 0.0)
	streams["pad1"] = _tone(415.0, 415.0, 0.3, 0.0)
	streams["pad2"] = _tone(494.0, 494.0, 0.3, 0.0)
	streams["pad3"] = _tone(622.0, 622.0, 0.3, 0.0)
	streams["click"] = _tone(520.0, 880.0, 0.09, 0.05)
	streams["hover"] = _tone(900.0, 1000.0, 0.04, 0.0)
	streams["open"] = _tone(260.0, 620.0, 0.28, 0.05)
	streams["close"] = _tone(620.0, 260.0, 0.22, 0.05)
	streams["step"] = _tone(110.0, 60.0, 0.07, 0.75)
	streams["whoosh"] = _tone(200.0, 900.0, 0.5, 0.6)
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)
	apply_volumes()
	if DisplayServer.get_name() != "headless":
		music.stream = _pad()
		music.play()

func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(max(G.vol_music, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(max(G.vol_sfx, 0.0001)))

# Döngüsel ambiyans müziği (Re minör ped); tüm frekanslar 8 sn'de tam sayı döngü yapar
func _pad() -> AudioStreamWAV:
	var rate := 11025
	var dur := 8.0
	var n := int(dur * rate)
	var notes := [[73.375, 0.30, 1.0, 0.0], [110.0, 0.22, 2.0, 1.3], [146.875, 0.20, 1.0, 2.1], [174.625, 0.16, 3.0, 0.4], [220.0, 0.13, 2.0, 3.0], [293.625, 0.07, 1.0, 4.2], [349.25, 0.05, 3.0, 5.0]]
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for nt in notes:
			var f: float = nt[0]
			var lfo: float = 0.55 + 0.45 * sin(TAU * nt[2] / dur * t + nt[3])
			v += (sin(TAU * f * t) + 0.6 * sin(TAU * (f + 0.125) * t + 1.0)) * nt[1] * lfo
		data.encode_s16(i * 2, int(clamp(v * 0.45, -1.0, 1.0) * 20000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = n
	return s

func _tone(f0: float, f1: float, dur: float, noise: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var k := float(i) / float(n)
		var f: float = lerp(f0, f1, k)
		ph += TAU * f / rate
		var env: float = min(1.0, k * 30.0) * (1.0 - k)
		var v: float = sin(ph) * (1.0 - noise) + randf_range(-1.0, 1.0) * noise
		data.encode_s16(i * 2, int(clamp(v * env, -1.0, 1.0) * 14000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = data
	return s

func play(n: String) -> void:
	if not streams.has(n):
		return
	var p: AudioStreamPlayer = players[idx]
	idx = (idx + 1) % players.size()
	p.stream = streams[n]
	p.play()
