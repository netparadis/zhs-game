class_name TouchPad
extends Control
# Dokunmatik kontroller: sol joystick, sağda kamera, düğmeler
var active := false
var move := Vector2.ZERO
var look := Vector2.ZERO
var interact_label := ""
var show_fight := true
var _joy_id := -1
var _joy_origin := Vector2.ZERO
var _look_id := -1
var _pressed := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _btns() -> Dictionary:
	var s := size
	var d := {
		"attack": [Vector2(s.x - 140, s.y - 140), 70.0],
		"jump": [Vector2(s.x - 305, s.y - 100), 52.0],
	}
	if interact_label != "":
		d["interact"] = [Vector2(s.x - 140, s.y - 315), 54.0]
	return d

func consume(n: String) -> bool:
	if _pressed.get(n, false):
		_pressed[n] = false
		return true
	return false

func take_look() -> Vector2:
	var l := look
	look = Vector2.ZERO
	return l

func get_move() -> Vector2:
	var k := Vector2.ZERO
	if Input.is_key_pressed(KEY_A): k.x -= 1
	if Input.is_key_pressed(KEY_D): k.x += 1
	if Input.is_key_pressed(KEY_W): k.y -= 1
	if Input.is_key_pressed(KEY_S): k.y += 1
	if k != Vector2.ZERO:
		return k.normalized()
	return move

func reset() -> void:
	_joy_id = -1
	_look_id = -1
	move = Vector2.ZERO
	look = Vector2.ZERO
	_pressed.clear()
	queue_redraw()

func _input(e: InputEvent) -> void:
	if not active:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_SPACE: _pressed["jump"] = true
		if e.keycode == KEY_J: _pressed["attack"] = true
		if e.keycode == KEY_E: _pressed["interact"] = true
	if e is InputEventScreenTouch:
		if e.pressed:
			var b := _btns()
			for n in b:
				var c: Vector2 = b[n][0]
				var r: float = b[n][1]
				if e.position.distance_to(c) <= r * 1.25:
					_pressed[n] = true
					queue_redraw()
					return
			if e.position.x < size.x * 0.45 and _joy_id == -1:
				_joy_id = e.index
				_joy_origin = e.position
				move = Vector2.ZERO
			elif _look_id == -1:
				_look_id = e.index
		else:
			if e.index == _joy_id:
				_joy_id = -1
				move = Vector2.ZERO
			if e.index == _look_id:
				_look_id = -1
		queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index == _joy_id:
			var v: Vector2 = (e.position - _joy_origin) / 80.0
			if v.length() > 1.0:
				v = v.normalized()
			move = v
			queue_redraw()
		elif e.index == _look_id:
			look += e.relative

func _draw() -> void:
	if not active:
		return
	var base := Vector2(180, size.y - 180)
	if _joy_id != -1:
		base = _joy_origin
	draw_circle(base, 92, Color(0.04, 0.035, 0.08, 0.35))
	draw_arc(base, 92, 0, TAU, 48, Color(Sk.GOLD.r, Sk.GOLD.g, Sk.GOLD.b, 0.55), 3.0, true)
	for i in 4:
		var a := i * PI / 2.0
		var d := Vector2(cos(a), sin(a))
		draw_colored_polygon(PackedVector2Array([base + d * 82.0, base + d * 68.0 + d.orthogonal() * 9.0, base + d * 68.0 - d.orthogonal() * 9.0]), Color(1, 1, 1, 0.35))
	var kp := base + move * 80.0
	draw_circle(kp, 40, Color(Sk.GOLD.r, Sk.GOLD.g, Sk.GOLD.b, 0.28))
	draw_circle(kp, 30, Color(1, 1, 1, 0.55))
	var f := Sk.bold()
	var b := _btns()
	for n in b:
		if not show_fight and n != "interact":
			continue
		var c: Vector2 = b[n][0]
		var r: float = b[n][1]
		var col := Color(0.04, 0.035, 0.08, 0.5)
		var ring := Color(1, 1, 1, 0.55)
		var ic := "jump"
		var icol := Sk.CREAM
		if n == "attack":
			col = Color(0.55, 0.1, 0.1, 0.6)
			ring = Color(1.0, 0.45, 0.4, 0.9)
			ic = "fist"
		elif n == "interact":
			col = Color(0.5, 0.36, 0.08, 0.7)
			ring = Sk.GOLD
			ic = "hand"
		draw_circle(c, r, col)
		draw_arc(c, r, 0, TAU, 40, ring, 3.0, true)
		Sk.icon(self, ic, c, r * 0.5, icol)
		if n == "interact" and interact_label != "":
			var w := f.get_string_size(interact_label, HORIZONTAL_ALIGNMENT_CENTER, -1, 22).x
			draw_string_outline(f, c + Vector2(-w / 2.0, -r - 12), interact_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0, 0, 0, 0.8))
			draw_string(f, c + Vector2(-w / 2.0, -r - 12), interact_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Sk.GOLD)

func _process(_d: float) -> void:
	if active:
		queue_redraw()
