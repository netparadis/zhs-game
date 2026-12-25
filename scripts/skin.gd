class_name Sk
# Arayüz görünümü: renkler, tema, vektör ikonlar
const BG := Color(0.043, 0.039, 0.078)
const GLASS := Color(0.055, 0.047, 0.098, 0.78)
const GOLD := Color(0.93, 0.74, 0.42)
const GOLD_D := Color(0.62, 0.45, 0.2)
const VIOLET := Color(0.56, 0.44, 1.0)
const CREAM := Color(0.96, 0.93, 0.86)
const DIM := Color(0.72, 0.7, 0.78)
const RED := Color(0.9, 0.26, 0.24)

static var _bold: Font
static var _black: Font
static var _knob: ImageTexture

static func bold() -> Font:
	if _bold == null:
		_bold = load("res://assets/fonts/Vazirmatn-Bold.ttf")
	return _bold

static func black() -> Font:
	if _black == null:
		_black = load("res://assets/fonts/Vazirmatn-Black.ttf")
	return _black

static func box(bg: Color, radius := 14, border := Color(0, 0, 0, 0), bw := 0, margin := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.anti_aliasing = true
	return s

static func glass(radius := 16, margin := 14) -> StyleBoxFlat:
	var s := box(GLASS, radius, Color(1, 1, 1, 0.1), 1, margin)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s

static func knob() -> ImageTexture:
	if _knob == null:
		var n := 44
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length()
				var a: float = clamp(n / 2.0 - 1.0 - d, 0.0, 1.0)
				var c := GOLD.lerp(CREAM, clamp(1.0 - d / 10.0, 0.0, 1.0) * 0.6)
				img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
		_knob = ImageTexture.create_from_image(img)
	return _knob

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = bold()
	t.default_font_size = 28
	# Button
	var n := box(Color(0.07, 0.06, 0.12, 0.82), 14, Color(1, 1, 1, 0.12), 1, 18)
	n.border_width_left = 5
	n.border_color = GOLD_D
	n.shadow_color = Color(0, 0, 0, 0.5)
	n.shadow_size = 8
	n.shadow_offset = Vector2(0, 4)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.13, 0.11, 0.22, 0.9)
	h.border_color = GOLD
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = GOLD
	p.border_color = CREAM
	t.set_stylebox("normal", "Button", n)
	t.set_stylebox("hover", "Button", h)
	t.set_stylebox("pressed", "Button", p)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", n)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_pressed_color", "Button", BG)
	t.set_color("font_focus_color", "Button", CREAM)
	t.set_font_size("font_size", "Button", 30)
	t.set_color("font_color", "Label", CREAM)
	# Slider
	var tr := box(Color(1, 1, 1, 0.12), 6, Color(0, 0, 0, 0), 0, 0)
	tr.content_margin_top = 6
	tr.content_margin_bottom = 6
	var fill := box(GOLD, 6, Color(0, 0, 0, 0), 0, 0)
	t.set_stylebox("slider", "HSlider", tr)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", knob())
	t.set_icon("grabber_highlight", "HSlider", knob())
	# ProgressBar
	t.set_stylebox("background", "ProgressBar", box(Color(0, 0, 0, 0.55), 8, Color(1, 1, 1, 0.15), 1, 0))
	t.set_stylebox("fill", "ProgressBar", box(RED, 8, Color(0, 0, 0, 0), 0, 0))
	return t

static func label(text: String, size: int, col := CREAM, heavy := false, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if heavy:
		l.add_theme_font_override("font", black())
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.add_theme_constant_override("outline_size", outline)
	return l

# --- vektör ikonlar: c merkez, r yarıçap ---
static func icon(ci: CanvasItem, name: String, c: Vector2, r: float, col: Color) -> void:
	var w: float = max(2.0, r * 0.16)
	match name:
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.75), c + Vector2(r * 0.8, 0), c + Vector2(-r * 0.55, r * 0.75)]), col)
		"pause":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.55, -r * 0.65), Vector2(r * 0.38, r * 1.3)), col)
			ci.draw_rect(Rect2(c + Vector2(r * 0.17, -r * 0.65), Vector2(r * 0.38, r * 1.3)), col)
		"gear":
			for i in 8:
				var a := i * TAU / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.55, c + Vector2(cos(a), sin(a)) * r * 0.95, col, w * 1.6)
			ci.draw_arc(c, r * 0.55, 0, TAU, 28, col, w * 1.5, true)
			ci.draw_circle(c, r * 0.16, col)
		"globe":
			ci.draw_arc(c, r * 0.85, 0, TAU, 32, col, w, true)
			ci.draw_line(c + Vector2(-r * 0.85, 0), c + Vector2(r * 0.85, 0), col, w)
			ci.draw_line(c + Vector2(0, -r * 0.85), c + Vector2(0, r * 0.85), col, w)
			ci.draw_arc(c + Vector2(-r * 0.9, 0), r * 1.0, -0.95, 0.95, 16, col, w, true)
			ci.draw_arc(c + Vector2(r * 0.9, 0), r * 1.0, PI - 0.95, PI + 0.95, 16, col, w, true)
		"coin":
			ci.draw_circle(c, r * 0.9, Color(0.75, 0.52, 0.12))
			ci.draw_circle(c, r * 0.72, Color(1.0, 0.82, 0.3))
			ci.draw_arc(c, r * 0.45, 0, TAU, 20, Color(0.75, 0.52, 0.12), w * 0.8, true)
		"heart":
			var pts := PackedVector2Array()
			for i in 40:
				var t := i * TAU / 40.0
				pts.append(c + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * r / 17.0)
			ci.draw_colored_polygon(pts, col)
		"fist":
			for i in 10:
				var a := i * TAU / 10.0
				var a2 := a + TAU / 20.0
				ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a - 0.2), sin(a - 0.2)) * r * 0.5, c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a2), sin(a2)) * r * 0.5]), col)
			ci.draw_circle(c, r * 0.5, col)
		"jump":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.65, 0), c + Vector2(0, -r * 0.7), c + Vector2(r * 0.65, 0)]), col, w * 1.6, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.65, r * 0.6), c + Vector2(0, -r * 0.1), c + Vector2(r * 0.65, r * 0.6)]), col, w * 1.6, true)
		"hand":
			ci.draw_arc(c + Vector2(0, -r * 0.1), r * 0.75, 0, TAU, 28, col, w * 1.3, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, r * 0.5), c + Vector2(-r * 0.6, r * 1.0), c + Vector2(r * 0.05, r * 0.62)]), col)
			for dx in [-0.33, 0.0, 0.33]:
				ci.draw_circle(c + Vector2(dx * r, -r * 0.1), r * 0.1, col)
		"back":
			ci.draw_polyline(PackedVector2Array([c + Vector2(r * 0.3, -r * 0.7), c + Vector2(-r * 0.45, 0), c + Vector2(r * 0.3, r * 0.7)]), col, w * 1.6, true)
		"sound":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.85, -r * 0.3), c + Vector2(-r * 0.4, -r * 0.3), c + Vector2(r * 0.05, -r * 0.75), c + Vector2(r * 0.05, r * 0.75), c + Vector2(-r * 0.4, r * 0.3), c + Vector2(-r * 0.85, r * 0.3)]), col)
			ci.draw_arc(c + Vector2(r * 0.05, 0), r * 0.5, -0.8, 0.8, 12, col, w, true)
			ci.draw_arc(c + Vector2(r * 0.05, 0), r * 0.85, -0.8, 0.8, 14, col, w, true)
		"music":
			ci.draw_line(c + Vector2(-r * 0.25, r * 0.5), c + Vector2(-r * 0.25, -r * 0.7), col, w)
			ci.draw_line(c + Vector2(r * 0.55, r * 0.3), c + Vector2(r * 0.55, -r * 0.85), col, w)
			ci.draw_line(c + Vector2(-r * 0.25, -r * 0.7), c + Vector2(r * 0.55, -r * 0.85), col, w * 1.6)
			ci.draw_circle(c + Vector2(-r * 0.47, r * 0.5), r * 0.26, col)
			ci.draw_circle(c + Vector2(r * 0.33, r * 0.3), r * 0.26, col)
		"look":
			ci.draw_arc(c, r * 0.8, -2.4, -0.75, 14, col, w, true)
			ci.draw_arc(c, r * 0.8, 0.75, 2.4, 14, col, w, true)
			ci.draw_circle(c, r * 0.28, col)
		"pin":
			ci.draw_circle(c + Vector2(0, -r * 0.25), r * 0.55, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.42, 0), c + Vector2(r * 0.42, 0), c + Vector2(0, r * 0.9)]), col)
			ci.draw_circle(c + Vector2(0, -r * 0.25), r * 0.2, BG)
		"home":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.9, -r * 0.05), c + Vector2(0, -r * 0.85), c + Vector2(r * 0.9, -r * 0.05)]), col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.05), Vector2(r * 1.2, r * 0.8)), col)
		_:
			ci.draw_circle(c, r * 0.5, col)
