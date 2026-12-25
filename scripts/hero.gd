class_name Hero
extends CharacterBody3D
# Zeki: üçüncü şahıs kontrol, dövüş, motor
signal died
signal hurt
var avatar: Avatar
var touch: TouchPad
var pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var cam_yaw := 0.0
var cam_pitch := -0.2
var spd := 0.0
var control := true
var hp := 100.0
var riding := false
var bike: Node3D
var atk_cd := 0.0
var combo := 0
var combo_t := 0.0
var inv_t := 0.0
const WALK := 4.6
const RIDE := 16.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 3
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.32
	sh.height = 1.78
	cs.shape = sh
	cs.position.y = 0.89
	add_child(cs)
	avatar = Avatar.new().setup("res://assets/characters/zeki.glb")
	avatar.style({"outfit": Color(1, 1, 1)})
	add_child(avatar)
	pivot = Node3D.new()
	pivot.position.y = 1.5
	add_child(pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 3.6
	arm.collision_mask = 1
	arm.margin = 0.25
	pivot.add_child(arm)
	arm.add_excluded_object(get_rid())
	cam = Camera3D.new()
	cam.fov = 64
	cam.far = 500.0
	cam.h_offset = 0.4
	arm.add_child(cam)

func mount(b: Node3D) -> void:
	riding = true
	bike = b
	b.get_parent().remove_child(b)
	add_child(b)
	b.position = Vector3.ZERO
	b.rotation = Vector3(0, avatar.rotation.y, 0)
	avatar.pose = "ride"
	avatar.position.y = -0.22
	arm.spring_length = 5.6
	Sfx.play("engine")

func dismount(world: Node3D) -> void:
	if not riding:
		return
	riding = false
	var gp := bike.global_position
	remove_child(bike)
	world.add_child(bike)
	bike.global_position = gp
	avatar.pose = ""
	avatar.position.y = 0.0
	global_position += Basis(Vector3.UP, avatar.rotation.y) * Vector3(1.2, 0, 0)
	arm.spring_length = 3.6
	spd = 0.0

func take_damage(d: float) -> void:
	if inv_t > 0.0 or hp <= 0.0:
		return
	hp -= d
	inv_t = 0.5
	avatar.flash()
	Sfx.play("hurt")
	hurt.emit()
	if hp <= 0.0:
		hp = 0.0
		died.emit()

func _physics_process(delta: float) -> void:
	atk_cd -= delta
	inv_t -= delta
	combo_t -= delta
	var mv := Vector2.ZERO
	if control and touch:
		var l := touch.take_look()
		cam_yaw -= l.x * 0.006 * G.sens
		cam_pitch = clamp(cam_pitch - l.y * 0.004 * G.sens, -1.0, 0.5)
		mv = touch.get_move()
	pivot.rotation = Vector3(cam_pitch, cam_yaw, 0)
	var dir := Basis(Vector3.UP, cam_yaw) * Vector3(mv.x, 0, mv.y)
	var max_s := RIDE if riding else WALK
	spd = move_toward(spd, mv.length() * max_s, (12.0 if riding else 16.0) * delta)
	if dir.length() > 0.05:
		avatar.face(dir, delta, 3.2 if riding else 9.0)
	if riding:
		bike.rotation.y = avatar.rotation.y
	var fwd := Basis(Vector3.UP, avatar.rotation.y) * Vector3(0, 0, -1)
	velocity.x = fwd.x * spd
	velocity.z = fwd.z * spd
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	elif control and touch and touch.consume("jump") and not riding:
		velocity.y = 7.0
	if control and touch and touch.consume("attack") and not riding and atk_cd <= 0.0:
		_attack()
	move_and_slide()
	var st0 := int(floor(avatar.t / PI))
	avatar.animate(delta, 0.0 if riding else clamp(spd / WALK, 0.0, 1.0))
	if not riding and spd > 1.0 and is_on_floor() and int(floor(avatar.t / PI)) != st0:
		Sfx.play("step")
	if global_position.y < -20.0:
		take_damage(999.0)

func _attack() -> void:
	atk_cd = 0.4
	if combo_t <= 0.0:
		combo = 0
	combo += 1
	combo_t = 0.9
	avatar.punch()
	Sfx.play("swing")
	var best: Node3D = null
	var bd := 2.3
	for e in get_tree().get_nodes_in_group("enemy"):
		var d: float = e.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = e
	if best:
		avatar.face(best.global_position - global_position, 1.0)
		var dmg := 2 if combo >= 3 else 1
		if combo >= 3:
			combo = 0
		best.call("hit", dmg, global_position)
		Sfx.play("hit")
