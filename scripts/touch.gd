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
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _btns() -> Dictionary:
	var s := size
	var d := {
		"attack": [Vector2(s.x - 130, s.y - 130), 62.0],
		"jump": [Vector2(s.x - 280, s.y - 90), 46.0],
	}
	if interact_label != "":
		d["interact"] = [Vector2(s.x - 130, s.y - 290), 50.0]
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
	var f := get_theme_default_font()
	var base := Vector2(170, size.y - 170)
	if _joy_id != -1:
		base = _joy_origin
	draw_circle(base, 80, Color(1, 1, 1, 0.08))
	draw_arc(base, 80, 0, TAU, 40, Color(1, 1, 1, 0.35), 2.0)
	draw_circle(base + move * 80.0, 34, Color(1, 1, 1, 0.35))
	var b := _btns()
	for n in b:
		if not show_fight and n != "interact":
			continue
		var c: Vector2 = b[n][0]
		var r: float = b[n][1]
		var col := Color(1, 1, 1, 0.14)
		var label := ""
		if n == "attack":
			col = Color(0.9, 0.25, 0.2, 0.35)
			label = G.t("b_attack")
		elif n == "jump":
			label = G.t("b_jump")
		else:
			col = Color(0.95, 0.75, 0.2, 0.45)
			label = interact_label
		draw_circle(c, r, col)
		draw_arc(c, r, 0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 18).x
		draw_string(f, c + Vector2(-w / 2.0, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.95))

func _process(_d: float) -> void:
	if active:
		queue_redraw()
