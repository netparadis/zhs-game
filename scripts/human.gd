class_name Human
extends Node3D
# Kodla kurulan insan figürü (geçici model; ileride GLB ile değişecek)
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var body: Node3D
var t := 0.0
var punch_t := 0.0
var flash_t := 0.0
var mats: Array = []

func build(cfg: Dictionary) -> Human:
	var skin: Color = cfg.get("skin", Color(0.8, 0.62, 0.5))
	var top: Color = cfg.get("top", Color(0.1, 0.1, 0.1))
	var bottom: Color = cfg.get("bottom", Color(0.15, 0.17, 0.25))
	var hair: Color = cfg.get("hair", Color(0.06, 0.05, 0.05))
	var m_skin := U.mat(skin, 0.7)
	var m_top := U.mat(top, 0.85)
	var m_bot := U.mat(bottom, 0.9)
	var m_hair := U.mat(hair, 0.6)
	mats = [m_skin, m_top, m_bot]
	body = Node3D.new()
	add_child(body)
	# bacaklar
	leg_l = _limb(Vector3(-0.11, 0.92, 0), 0.085, 0.92, m_bot)
	leg_r = _limb(Vector3(0.11, 0.92, 0), 0.085, 0.92, m_bot)
	# gövde
	var torso := U.cap(body, 0.2, 0.68, Vector3(0, 1.22, 0), m_top)
	torso.scale = Vector3(1.15, 1.0, 0.75)
	U.cap(body, 0.19, 0.4, Vector3(0, 0.95, 0), m_bot).scale = Vector3(1.05, 1.0, 0.75)
	# kollar
	arm_l = _limb(Vector3(-0.29, 1.48, 0), 0.062, 0.68, m_top)
	arm_r = _limb(Vector3(0.29, 1.48, 0), 0.062, 0.68, m_top)
	U.sph(arm_l, 0.065, Vector3(0, -0.68, 0), m_skin)
	U.sph(arm_r, 0.065, Vector3(0, -0.68, 0), m_skin)
	# boyun + baş
	U.cyl(body, 0.055, 0.12, Vector3(0, 1.58, 0), m_skin)
	var head := U.sph(body, 0.125, Vector3(0, 1.72, 0), m_skin)
	head.scale = Vector3(0.92, 1.1, 1.0)
	if not cfg.get("mask", false):
		# saç
		var h := U.sph(body, 0.132, Vector3(0, 1.755, 0.015), m_hair)
		h.scale = Vector3(0.95, 0.9, 1.0)
		# gözler
		var m_eye := U.mat(Color(0.05, 0.04, 0.04), 0.3)
		U.sph(body, 0.016, Vector3(-0.045, 1.735, -0.112), m_eye)
		U.sph(body, 0.016, Vector3(0.045, 1.735, -0.112), m_eye)
	if cfg.has("beard"):
		var bc: Color = cfg["beard"]
		var b := U.sph(body, 0.105, Vector3(0, 1.665, -0.035), U.mat(bc, 0.8))
		b.scale = Vector3(0.95, 0.75, 0.95)
	if cfg.has("scarf"):
		var sc: Color = cfg["scarf"]
		var s := U.sph(body, 0.145, Vector3(0, 1.74, 0.02), U.mat(sc, 0.8))
		s.scale = Vector3(1.0, 1.05, 1.02)
		U.cap(body, 0.13, 0.4, Vector3(0, 1.5, 0.03), U.mat(sc, 0.8)).scale = Vector3(1.3, 1.0, 0.8)
	if cfg.get("coat", false):
		var c := U.cyl(body, 0.3, 0.75, Vector3(0, 0.72, 0), m_top, 0.2)
		c.scale = Vector3(1.0, 1.0, 0.75)
	if cfg.get("mask", false):
		var mm := U.mat(Color(0.85, 0.88, 0.95), 0.05, Color(0.5, 0.4, 1.0), 0.4, 1.0)
		var f := U.sph(body, 0.13, Vector3(0, 1.72, -0.012), mm)
		f.scale = Vector3(0.95, 1.12, 1.0)
		U.sph(body, 0.14, Vector3(0, 1.75, 0.03), m_top)
	if cfg.get("ring", false):
		var tm := TorusMesh.new()
		tm.inner_radius = 0.3
		tm.outer_radius = 0.36
		var r := U.mi(body, tm, Vector3(0, 1.35, 0.22), U.mat(Color(0.4, 0.3, 0.9), 0.2, Color(0.55, 0.4, 1.0), 3.0, 0.8))
		r.rotation.x = PI / 2.0
		r.name = "Ring"
	if cfg.get("cane", false):
		U.cyl(arm_r, 0.018, 0.95, Vector3(0.02, -0.95, -0.05), U.mat(Color(0.3, 0.18, 0.08), 0.6))
		arm_r.rotation.x = 0.25
	var sc_h: float = cfg.get("scale", 1.0)
	scale = Vector3(sc_h, sc_h, sc_h)
	return self

func _limb(pivot: Vector3, r: float, length: float, m: Material) -> Node3D:
	var p := Node3D.new()
	p.position = pivot
	body.add_child(p)
	U.cap(p, r, length, Vector3(0, -length * 0.5, 0), m)
	return p

func face(dir: Vector3, delta := 1.0, speed := 12.0) -> void:
	if dir.length() < 0.01:
		return
	var target := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target, clamp(delta * speed, 0.0, 1.0))

func punch() -> void:
	punch_t = 0.3

func flash() -> void:
	flash_t = 0.18
	for m in mats:
		(m as StandardMaterial3D).emission_enabled = true
		(m as StandardMaterial3D).emission = Color(1, 0.2, 0.15)
		(m as StandardMaterial3D).emission_energy_multiplier = 1.5

func sit(on: bool) -> void:
	if on:
		leg_l.rotation.x = 1.2
		leg_r.rotation.x = 1.2
		arm_l.rotation.x = 1.1
		arm_r.rotation.x = 1.1
		body.position.y = -0.25
	else:
		body.position.y = 0.0

func animate(delta: float, ratio: float, seated := false) -> void:
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0:
			for m in mats:
				(m as StandardMaterial3D).emission_enabled = false
	if seated:
		return
	t += delta * (4.0 + 6.0 * ratio)
	var sw := sin(t) * 0.75 * ratio
	leg_l.rotation.x = sw
	leg_r.rotation.x = -sw
	arm_l.rotation.x = -sw * 0.8
	if punch_t > 0.0:
		punch_t -= delta
		arm_r.rotation.x = 1.7 * sin(clamp(punch_t / 0.3, 0.0, 1.0) * PI) + 0.2
	else:
		arm_r.rotation.x = sw * 0.8
	body.position.y = abs(sin(t)) * 0.03 * ratio
