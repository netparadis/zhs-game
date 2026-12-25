class_name MiniMap
extends Control
# Köşe haritası: oyuncu merkezde, kuzey (-Z) yukarıda
var rects: Array = []      # [Rect2(x, z, w, d), Color]
var markers: Array = []    # [Vector2(x, z), Color, "pin"/"dot"]
var pos := Vector2.ZERO
var yaw := 0.0
var range_m := 26.0
var t := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(168, 168)
	size = custom_minimum_size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(d: float) -> void:
	t += d
	queue_redraw()

func _w2m(p: Vector2) -> Vector2:
	return size / 2.0 + (p - pos) * (size.x / 2.0 / range_m)

func _draw() -> void:
	var c := size / 2.0
	var r := size.x / 2.0
	draw_style_box(Sk.box(Color(0.42, 0.39, 0.46, 0.88), 18), Rect2(Vector2.ZERO, size))
	for e in rects:
		var rc: Rect2 = e[0]
		var a := _w2m(rc.position)
		var b := _w2m(rc.position + rc.size)
		draw_rect(Rect2(a, b - a), e[1])
	for m in markers:
		var p := _w2m(m[0])
		var off := p - c
		if off.length() > r - 14.0:
			p = c + off.normalized() * (r - 14.0)
		var pulse := 1.0 + sin(t * 4.0) * 0.15
		if m[2] == "pin":
			Sk.icon(self, "pin", p + Vector2(0, -6), 10.0 * pulse, m[1])
		else:
			draw_circle(p, 5.0 * pulse, m[1])
	# oyuncu oku
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(fwd.y, -fwd.x)
	draw_colored_polygon(PackedVector2Array([c + fwd * 13.0, c - fwd * 8.0 + side * 8.0, c - fwd * 3.0, c - fwd * 8.0 - side * 8.0]), Sk.CREAM)
	# köşeleri karart (dairesel maske etkisi) + çerçeve
	var fr := Sk.box(Color(0, 0, 0, 0), 18, Sk.GOLD_D, 3, 0)
	fr.draw_center = false
	draw_style_box(fr, Rect2(Vector2.ZERO, size))
	var f := Sk.bold()
	draw_string(f, Vector2(c.x - 6, 20), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Sk.GOLD)
