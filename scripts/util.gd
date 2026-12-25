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

const PORTAL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i), hash(i+vec2(1,0)), f.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y); }
void fragment(){
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float sw = a + (1.0 - r) * 4.5 - TIME * 1.3;
	float n = noise(vec2(sw * 2.2, r * 5.0 - TIME * 0.9)) * 0.6 + noise(vec2(sw * 5.0, r * 11.0 + TIME * 1.6)) * 0.4;
	float arms = pow(n, 1.6);
	float edge = smoothstep(1.0, 0.86, r);
	float ring = smoothstep(0.62, 0.9, r) * edge;
	float core = smoothstep(0.95, 0.0, r);
	vec3 deep = vec3(0.10, 0.03, 0.35);
	vec3 mid = vec3(0.45, 0.25, 1.0);
	vec3 hot = vec3(0.9, 0.85, 1.0);
	vec3 col = mix(deep, mid, arms) * (0.5 + core) + hot * ring * (0.7 + arms * 1.6) + hot * pow(core, 6.0) * 0.8;
	ALBEDO = col * 1.8;
	ALPHA = edge * clamp(0.55 + arms * 0.6 + ring, 0.0, 1.0);
}
"""

# Portal: r yarıçap; yüzü +Z'ye bakar. Işığı döndürür.
static func portal(parent: Node, p: Vector3, r := 2.2, with_ring := true, shadows := false) -> OmniLight3D:
	var root := Node3D.new()
	root.position = p
	root.name = "Portal"
	parent.add_child(root)
	var sh := Shader.new()
	sh.code = PORTAL_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	# daire biçimli yüzey (kare köşe kalmasın)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 48
	for i in seg:
		var a0 := i * TAU / seg
		var a1 := (i + 1) * TAU / seg
		for v in [Vector2.ZERO, Vector2(cos(a1), sin(a1)), Vector2(cos(a0), sin(a0))]:
			st.set_uv(Vector2(v.x, -v.y) * 0.5 + Vector2(0.5, 0.5))
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(v.x * r, v.y * r, 0))
	var m := mi(root, st.commit(), Vector3.ZERO, sm)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cyl(root, r * 0.95, 0.02, Vector3(0, 0, -0.06), mat(Color(0.01, 0.0, 0.03), 1.0)).rotation.x = PI / 2.0
	if with_ring:
		var tm := TorusMesh.new()
		tm.inner_radius = r * 0.93
		tm.outer_radius = r * 1.05
		tm.rings = 48
		tm.ring_segments = 12
		mi(root, tm, Vector3(0, 0, -0.02), mat(Color(0.16, 0.15, 0.18), 0.35, Color(0.3, 0.2, 0.8), 0.25, 0.9)).rotation.x = PI / 2.0
	var l := OmniLight3D.new()
	l.position = Vector3(0, 0, 1.4)
	l.light_color = Color(0.6, 0.42, 1.0)
	l.light_energy = 3.2
	l.omni_range = r * 9.0
	l.shadow_enabled = shadows
	root.add_child(l)
	var ps := CPUParticles3D.new()
	ps.position = Vector3(0, 0, 0.1)
	ps.amount = 50
	ps.lifetime = 2.2
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	ps.emission_ring_axis = Vector3(0, 0, 1)
	ps.emission_ring_radius = r * 0.92
	ps.emission_ring_inner_radius = r * 0.78
	ps.emission_ring_height = 0.1
	ps.direction = Vector3(0, 0, 1)
	ps.spread = 35.0
	ps.gravity = Vector3(0, 0.25, 0)
	ps.initial_velocity_min = 0.3
	ps.initial_velocity_max = 1.2
	var sq := QuadMesh.new()
	sq.size = Vector2(0.05, 0.05)
	var pmat := StandardMaterial3D.new()
	pmat.disable_fog = true
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.8, 0.7, 1.0)
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sq.material = pmat
	ps.mesh = sq
	root.add_child(ps)
	return l
