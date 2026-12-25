class_name FancyButton
extends Button
# İkonlu, sesli, animasyonlu düğme
var icon_name := ""

static func make(text_v: String, icon_v: String, fn: Callable, min_w := 420.0) -> FancyButton:
	var b := FancyButton.new()
	b.text = text_v
	b.icon_name = icon_v
	b.custom_minimum_size = Vector2(min_w, 72)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(fn)
	return b

func _ready() -> void:
	var has_icon := icon_name != ""
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := (get_theme_stylebox(st) as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.content_margin_left = 84.0 if has_icon else 28.0
		sb.content_margin_right = 28.0
		add_theme_stylebox_override(st, sb)
	button_down.connect(_down)
	button_up.connect(_up)
	mouse_entered.connect(func(): Sfx.play("hover"))
	resized.connect(func(): pivot_offset = size / 2.0)
	pivot_offset = size / 2.0

func _down() -> void:
	Sfx.play("click")
	create_tween().tween_property(self, "scale", Vector2(0.96, 0.96), 0.06)

func _up() -> void:
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	if icon_name != "":
		var col := Sk.BG if button_pressed or get_draw_mode() == DRAW_PRESSED else Sk.GOLD
		Sk.icon(self, icon_name, Vector2(46, size.y / 2.0), 19, col)
