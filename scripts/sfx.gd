extends Node
# Kodla üretilen basit ses efektleri (geçici)
var streams := {}
var players: Array = []
var idx := 0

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
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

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
