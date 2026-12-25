class_name Hero
extends CharacterBody3D
# Üçüncü şahıs kontrol + GLB avatar
var avatar: Avatar
var touch: TouchPad
var pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var cam_yaw := 0.0
var cam_pitch := -0.2
var spd := 0.0
var control := true

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.32
	sh.height = 1.78
	cs.shape = sh
	cs.position.y = 0.89
	add_child(cs)
	avatar = Avatar.new().setup("res://assets/characters/zeki.glb")
	add_child(avatar)
	pivot = Node3D.new()
	pivot.position.y = 1.5
	add_child(pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 3.4
	arm.collision_mask = 1
	arm.margin = 0.25
	pivot.add_child(arm)
	arm.add_excluded_object(get_rid())
	cam = Camera3D.new()
	cam.fov = 62
	cam.far = 600.0
	cam.h_offset = 0.45
	arm.add_child(cam)
	cam.current = true

func _physics_process(delta: float) -> void:
	var mv := Vector2.ZERO
	if control and touch:
		var l := touch.take_look()
		cam_yaw -= l.x * 0.006 * G.sens
		cam_pitch = clamp(cam_pitch - l.y * 0.004 * G.sens, -1.0, 0.5)
		mv = touch.get_move()
	pivot.rotation = Vector3(cam_pitch, cam_yaw, 0)
	var dir := Basis(Vector3.UP, cam_yaw) * Vector3(mv.x, 0, mv.y)
	spd = move_toward(spd, mv.length() * 3.4, 14.0 * delta)
	if dir.length() > 0.05:
		avatar.face(dir, delta, 9.0)
	var fwd := Basis(Vector3.UP, avatar.rotation.y) * Vector3(0, 0, -1)
	velocity.x = fwd.x * spd
	velocity.z = fwd.z * spd
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	move_and_slide()
	var st0 := int(floor(avatar.t / PI))
	avatar.animate(delta, clamp(spd / 3.4, 0.0, 1.0))
	if spd > 1.0 and int(floor(avatar.t / PI)) != st0:
		Sfx.play("step")
