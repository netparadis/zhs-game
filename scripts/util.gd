class_name U
# Geometri ve malzeme yardımcıları

static func mat(c: Color, rough := 0.9, emit := Color(0, 0, 0), emit_e := 0.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m

static func mi(parent: Node, mesh: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = pos
	parent.add_child(n)
	return n

static func box(parent: Node, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mi(parent, b, pos, m)

static func cyl(parent: Node, r: float, h: float, pos: Vector3, m: Material, r_top := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if r_top < 0.0 else r_top
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	return mi(parent, c, pos, m)

static func sph(parent: Node, r: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 8
	return mi(parent, s, pos, m)

static func cap(parent: Node, r: float, h: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 4
	return mi(parent, c, pos, m)

static func solid(parent: Node, size: Vector3, pos: Vector3, m: Material) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	parent.add_child(sb)
	box(sb, size, Vector3.ZERO, m)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	return sb

static func noise_mat(a: Color, b: Color, scale := 0.25, rough := 0.95) -> StandardMaterial3D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.r * 1000.0 + b.g * 77.0)
	for y in 128:
		for x in 128:
			var k := rng.randf()
			var line := 0.0
			if x % 32 == 0 or y % 32 == 0:
				line = 0.35
			img.set_pixel(x, y, a.lerp(b, k * 0.6 + line))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	return m

# Pencereli bina cephesi (gece ışıklı)
static func facade_mat(seed_v: int, wall: Color) -> StandardMaterial3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	var emi := Image.create(128, 128, false, Image.FORMAT_RGB8)
	img.fill(wall)
	emi.fill(Color(0, 0, 0))
	for y in 128:
		for x in 128:
			var c := wall.darkened(rng.randf() * 0.18)
			img.set_pixel(x, y, c)
	for wy in 4:
		for wx in 4:
			var lit := rng.randf() < 0.45
			var wc := Color(0.08, 0.09, 0.12)
			var ec := Color(0, 0, 0)
			if lit:
				wc = Color(0.95, 0.75, 0.4)
				ec = Color(1.0, 0.72, 0.35)
			for y in range(wy * 32 + 8, wy * 32 + 26):
				for x in range(wx * 32 + 9, wx * 32 + 23):
					img.set_pixel(x, y, wc)
					emi.set_pixel(x, y, ec)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.emission_enabled = true
	m.emission_texture = ImageTexture.create_from_image(emi)
	m.emission_energy_multiplier = 1.6
	m.roughness = 0.9
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.08, 0.08, 0.08)
	return m

static func lamp(parent: Node, pos: Vector3, col := Color(1.0, 0.78, 0.5), with_light := true) -> void:
	cyl(parent, 0.07, 4.0, pos + Vector3(0, 2.0, 0), mat(Color(0.12, 0.12, 0.13), 0.6, Color(0, 0, 0), 0.0, 0.6))
	sph(parent, 0.22, pos + Vector3(0, 4.1, 0), mat(col, 0.3, col, 3.0))
	if with_light:
		var l := OmniLight3D.new()
		l.position = pos + Vector3(0, 3.8, 0)
		l.light_color = col
		l.light_energy = 2.2
		l.omni_range = 13.0
		l.shadow_enabled = false
		parent.add_child(l)
