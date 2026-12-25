class_name Avatar
extends Node3D
# GLB avatar (MetaPerson iskeleti) + kodla yürüme/durma animasyonu
var skel: Skeleton3D
var b := {}
var rest := {}
var prest := {}
var t := 0.0
var blend := 0.0
var fingers_l: Array = []
var fingers_r: Array = []
var punch_t := 0.0
var pose := ""
var inst_root: Node3D
var flash_t := 0.0
var tinted: Array = []

func setup(path: String) -> Avatar:
	var ps: PackedScene = load(path)
	var inst: Node3D = ps.instantiate()
	inst.rotation.y = PI
	add_child(inst)
	inst_root = inst
	skel = _find_skel(inst)
	for n in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]:
		var i := skel.find_bone(n)
		if i < 0:
			continue
		b[n] = i
		rest[n] = skel.get_bone_global_rest(i).basis
		var p := skel.get_bone_parent(i)
		prest[n] = skel.get_bone_global_rest(p).basis if p >= 0 else Basis()
	for side in ["Left", "Right"]:
		for fn in ["Index", "Middle", "Ring", "Pinky"]:
			for k in [1, 2, 3]:
				var fi := skel.find_bone("%sHand%s%d" % [side, fn, k])
				if fi >= 0:
					var e := [fi, skel.get_bone_global_rest(skel.get_bone_parent(fi)).basis, skel.get_bone_global_rest(fi).basis]
					if side == "Left":
						fingers_l.append(e)
					else:
						fingers_r.append(e)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	animate(0.0, 0.0)
	return self

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r:
			return r
	return null

# r: model uzayında (dinlenme pozuna göre) dönüş; ebeveyn hareketini miras alır
func _rot(n: String, r: Basis) -> void:
	if not b.has(n):
		return
	var local: Basis = (prest[n] as Basis).inverse() * r * (rest[n] as Basis)
	skel.set_bone_pose_rotation(b[n], local.get_rotation_quaternion())

func face(dir: Vector3, delta: float, speed := 10.0) -> void:
	if dir.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clamp(delta * speed, 0.0, 1.0))

func animate(delta: float, ratio: float) -> void:
	blend = lerp(blend, ratio, clamp(delta * 8.0, 0.0, 1.0))
	t += delta * (1.6 + 7.4 * blend)
	var X := Vector3.RIGHT
	var Y := Vector3.UP
	var Z := Vector3.BACK
	var s := sin(t)
	var c := cos(t)
	var w := blend
	var breath := sin(t * (1.0 if w < 0.1 else 0.25)) * 0.02 * (1.0 - w)
	# Her dönüş ebeveynine göre görelidir (dinlenme pozu eksenlerinde).
	# bacaklar (model +Z'ye bakar; +X etrafında pozitif = geriye)
	var la := s * 0.5 * w
	var ra := -s * 0.5 * w
	_rot("LeftUpLeg", Basis(X, la))
	_rot("RightUpLeg", Basis(X, ra))
	var lk: float = max(0.0, -c) * 0.95 * w + 0.03
	var rk: float = max(0.0, c) * 0.95 * w + 0.03
	_rot("LeftLeg", Basis(X, lk))
	_rot("RightLeg", Basis(X, rk))
	_rot("LeftFoot", Basis(X, -(la + lk) * 0.55))
	_rot("RightFoot", Basis(X, -(ra + rk) * 0.55))
	# gövde
	var lean := -0.035 * w
	var twist := s * 0.05 * w
	_rot("Hips", Basis(Y, -twist) * Basis(Z, c * 0.025 * w))
	_rot("Spine", Basis(X, lean - breath))
	_rot("Spine1", Basis(X, lean - breath) * Basis(Y, twist))
	_rot("Spine2", Basis(X, lean - breath) * Basis(Y, twist))
	_rot("Neck", Basis(X, -lean))
	_rot("Head", Basis(X, -lean + 0.02) * Basis(Y, -twist))
	# kollar: T pozundan aşağı + sallanma; dirsek T pozunda Y ekseninde bükülür
	var down := 1.3
	var lsw := -s * 0.36 * w
	var rsw := s * 0.36 * w
	_rot("LeftShoulder", Basis(Z, -0.1))
	_rot("RightShoulder", Basis(Z, 0.1))
	_rot("LeftArm", Basis(X, lsw) * Basis(Z, -down))
	_rot("RightArm", Basis(X, rsw) * Basis(Z, down))
	var lb: float = 0.18 + 0.25 * w + max(0.0, -lsw) * 0.5
	var rb: float = 0.18 + 0.25 * w + max(0.0, -rsw) * 0.5
	# ön kol: dirsek bükümü + avuç içi gövdeye dönsün
	_rot("LeftForeArm", Basis(Y, -lb) * Basis(X, 1.1))
	_rot("RightForeArm", Basis(Y, rb) * Basis(X, 1.1))
	for f in fingers_l:
		skel.set_bone_pose_rotation(f[0], ((f[1] as Basis).inverse() * Basis(Z, -0.32) * (f[2] as Basis)).get_rotation_quaternion())
	for f in fingers_r:
		skel.set_bone_pose_rotation(f[0], ((f[1] as Basis).inverse() * Basis(Z, 0.32) * (f[2] as Basis)).get_rotation_quaternion())
	_extra(delta)
	if skel:
		skel.get_parent_node_3d().position.y = -abs(c) * 0.035 * w if w > 0.05 else 0.0

func punch() -> void:
	punch_t = 0.32

func _extra(delta: float) -> void:
	var X := Vector3.RIGHT
	var Y := Vector3.UP
	var Z := Vector3.BACK
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0:
			for m in tinted:
				(m as StandardMaterial3D).emission_enabled = false
	if punch_t > 0.0:
		punch_t -= delta
		var k: float = sin(clamp(punch_t / 0.32, 0.0, 1.0) * PI)
		_rot("RightArm", Basis(X, -1.45 * k) * Basis(Z, 1.3) * Basis(Y, 0.3 * k))
		_rot("RightForeArm", Basis(Y, 0.15 + (1.0 - k) * 0.5) * Basis(X, 1.1))
		_rot("Spine2", Basis(Y, -0.35 * k))
	match pose:
		"reach":
			_rot("LeftArm", Basis(X, -1.35) * Basis(Z, -1.3))
			_rot("RightArm", Basis(X, -1.5) * Basis(Z, 1.3))
			_rot("LeftForeArm", Basis(Y, -0.1) * Basis(X, 1.1))
			_rot("RightForeArm", Basis(Y, 0.1) * Basis(X, 1.1))
			_rot("Spine1", Basis(X, 0.22))
		"hold":
			_rot("LeftArm", Basis(X, -0.55) * Basis(Z, -1.15))
			_rot("RightArm", Basis(X, -0.55) * Basis(Z, 1.15))
			_rot("LeftForeArm", Basis(Y, -1.5) * Basis(X, 1.1))
			_rot("RightForeArm", Basis(Y, 1.5) * Basis(X, 1.1))
			_rot("Head", Basis(X, 0.3))
		"kneel":
			_rot("LeftUpLeg", Basis(X, -1.25))
			_rot("LeftLeg", Basis(X, 1.7))
			_rot("RightUpLeg", Basis(X, 0.15))
			_rot("RightLeg", Basis(X, 1.75))
			_rot("Spine1", Basis(X, 0.3))
			_rot("Head", Basis(X, 0.45))
			_rot("LeftArm", Basis(X, -0.2) * Basis(Z, -1.25))
			_rot("RightArm", Basis(X, -0.6) * Basis(Z, 1.2))
			_rot("RightForeArm", Basis(Y, 1.0) * Basis(X, 1.1))
		"ride":
			_rot("LeftUpLeg", Basis(X, -1.15) * Basis(Z, -0.25))
			_rot("RightUpLeg", Basis(X, -1.15) * Basis(Z, 0.25))
			_rot("LeftLeg", Basis(X, 1.35))
			_rot("RightLeg", Basis(X, 1.35))
			_rot("Spine1", Basis(X, 0.2))
			_rot("LeftArm", Basis(X, -1.0) * Basis(Z, -1.2))
			_rot("RightArm", Basis(X, -1.0) * Basis(Z, 1.2))
			_rot("LeftForeArm", Basis(Y, -0.2) * Basis(X, 1.1))
			_rot("RightForeArm", Basis(Y, 0.2) * Basis(X, 1.1))
		"old":
			_rot("Spine", Basis(X, 0.12))
			_rot("Spine1", Basis(X, 0.16))
			_rot("Spine2", Basis(X, 0.14))
			_rot("Head", Basis(X, -0.25))
			_rot("RightArm", Basis(X, -0.55) * Basis(Z, 1.2))
			_rot("RightForeArm", Basis(Y, 0.5) * Basis(X, 1.1))
		"command":
			_rot("RightArm", Basis(X, -1.3) * Basis(Z, 1.3))
			_rot("RightForeArm", Basis(Y, 0.1) * Basis(X, 1.1))
		"fallen":
			_rot("LeftArm", Basis(X, 0.4) * Basis(Z, -0.5))
			_rot("RightArm", Basis(X, -0.3) * Basis(Z, 0.6))
			_rot("LeftUpLeg", Basis(X, -0.5))
			_rot("LeftLeg", Basis(X, 0.9))

# Görünüm: kıyafet rengi, maske (black / mirror / skin), boy
func style(cfg: Dictionary) -> Avatar:
	for n in inst_root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		var nm := String(mi.name)
		if nm.begins_with("outfit") and cfg.has("outfit"):
			var m := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.albedo_color = cfg["outfit"]
			mi.set_surface_override_material(0, m)
			tinted.append(m)
		if nm == "AvatarHead" and cfg.has("mask"):
			var hm := StandardMaterial3D.new()
			match cfg["mask"]:
				"black":
					hm.albedo_color = Color(0.03, 0.03, 0.035)
					hm.roughness = 0.9
				"mirror":
					hm.albedo_color = Color(0.85, 0.88, 0.95)
					hm.metallic = 1.0
					hm.roughness = 0.06
					hm.emission_enabled = true
					hm.emission = Color(0.4, 0.3, 0.9)
					hm.emission_energy_multiplier = 0.25
				_:
					hm.albedo_color = cfg.get("skin", Color(0.85, 0.7, 0.6))
					hm.roughness = 0.6
			mi.set_surface_override_material(0, hm)
			tinted.append(hm)
		if cfg.has("mask") and (nm.contains("Eyelash") or (cfg["mask"] != "black" and (nm.contains("Eye") or nm.contains("Cornea")))):
			mi.visible = false
		if nm == "AvatarBody" and cfg.has("gloves"):
			var bm := StandardMaterial3D.new()
			bm.albedo_color = cfg["gloves"]
			bm.roughness = 0.8
			mi.set_surface_override_material(0, bm)
	if cfg.has("scale"):
		var sc: float = cfg["scale"]
		scale = Vector3(sc, sc, sc)
	return self

func flash() -> void:
	flash_t = 0.16
	for m in tinted:
		(m as StandardMaterial3D).emission_enabled = true
		(m as StandardMaterial3D).emission = Color(1, 0.15, 0.1)
		(m as StandardMaterial3D).emission_energy_multiplier = 1.6

# Kemiğe aksesuar: off model uzayında (ön = +Z), kemik başlangıcına göre
func attach(bone: String, node: Node3D, off: Vector3, rot := Basis()) -> void:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	skel.add_child(ba)
	var rb: Basis = skel.get_bone_global_rest(skel.find_bone(bone)).basis
	node.transform = Transform3D(rb.inverse() * rot, rb.inverse() * off)
	ba.add_child(node)
