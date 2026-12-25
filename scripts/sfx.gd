extends Node
# Sesler: assets/audio/manifest.json içindeki ücretsiz (CC0 / CC-BY) dosyalar; eksik olanlar için kısa sentetik yedek
var streams := {}      # ad -> [AudioStream]
var players: Array = []
var idx := 0
var music_p: AudioStreamPlayer
var cur_music := ""
var credits := ""
const DIR := "res://assets/audio/"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		players.append(p)
	music_p = AudioStreamPlayer.new()
	music_p.bus = "Music"
	add_child(music_p)
	apply_volumes()
	# sentetik yedekler
	var fb := {"coin": [1200.0, 1800.0, 0.12, 0.0], "hit": [180.0, 90.0, 0.12, 0.7], "hurt": [140.0, 70.0, 0.2, 0.5], "portal": [60.0, 240.0, 1.4, 0.15],
		"shot": [400.0, 60.0, 0.25, 0.9], "ok": [660.0, 990.0, 0.25, 0.0], "fail": [220.0, 110.0, 0.4, 0.2], "click": [520.0, 880.0, 0.07, 0.05],
		"hover": [900.0, 1000.0, 0.03, 0.0], "open": [260.0, 620.0, 0.2, 0.05], "close": [620.0, 260.0, 0.2, 0.05], "step": [110.0, 60.0, 0.06, 0.8],
		"whoosh": [200.0, 900.0, 0.4, 0.6], "swing": [300.0, 700.0, 0.12, 0.7], "gate": [90.0, 50.0, 0.9, 0.5], "lever": [300.0, 200.0, 0.1, 0.4],
		"engine": [70.0, 140.0, 0.7, 0.35], "pad0": [330.0, 330.0, 0.3, 0.0], "pad1": [415.0, 415.0, 0.3, 0.0], "pad2": [494.0, 494.0, 0.3, 0.0], "pad3": [622.0, 622.0, 0.3, 0.0]}
	for k in fb:
		streams[k] = [_tone(fb[k][0], fb[k][1], fb[k][2], fb[k][3])]
	if FileAccess.file_exists(DIR + "manifest.json"):
		var m = JSON.parse_string(FileAccess.get_file_as_string(DIR + "manifest.json"))
		if m is Dictionary:
			for k in m:
				var arr: Array = []
				for f in m[k]:
					if ResourceLoader.exists(DIR + f):
						arr.append(load(DIR + f))
				if arr.size() > 0:
					streams[k] = arr
	if FileAccess.file_exists(DIR + "CREDITS.txt"):
		credits = FileAccess.get_file_as_string(DIR + "CREDITS.txt")

func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(max(G.vol_music * 0.7, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(max(G.vol_sfx, 0.0001)))

func _tone(f0: float, f1: float, dur: float, noise: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var k := float(i) / float(n)
		ph += TAU * lerp(f0, f1, k) / rate
		var e: float = min(1.0, k * 30.0) * (1.0 - k)
		var v: float = sin(ph) * (1.0 - noise) + randf_range(-1.0, 1.0) * noise
		data.encode_s16(i * 2, int(clamp(v * e, -1.0, 1.0) * 9000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = data
	return s

func play(n: String, vol_db := 0.0) -> void:
	if not streams.has(n):
		return
	var arr: Array = streams[n]
	var p: AudioStreamPlayer = players[idx]
	idx = (idx + 1) % players.size()
	p.stream = arr[randi() % arr.size()]
	p.volume_db = vol_db + (-8.0 if n == "step" else 0.0)
	p.pitch_scale = randf_range(0.94, 1.06) if n in ["step", "hit", "swing", "coin"] else 1.0
	p.play()

# Müzik: "menu", "level", "duel". Dosya yoksa sessiz kalır.
func music(n: String) -> void:
	if n == cur_music:
		return
	cur_music = n
	var key := "music_" + n
	if not streams.has(key):
		music_p.stop()
		return
	var s: AudioStream = streams[key][0]
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	elif s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	music_p.stream = s
	music_p.play()
