class_name Player
extends CharacterBody3D
signal died
signal hurt
var human: Human
var touch: TouchPad
var pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var cam_yaw := 0.0
var cam_pitch := -0.28
var hp := 100.0
var control := true
var riding := false
var bike: Node3D
var atk_cd := 0.0
var combo := 0
var combo_t := 0.0
var inv_t := 0.0
var spd := 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 3
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.35
	sh.height = 1.8
	cs.shape = sh
	cs.position.y = 0.9
	add_child(cs)
	human = Human.new()
	add_child(human)
	# Zeki: siyah kapüşonlu, koyu sakal
	human.build({"top": Color(0.07, 0.07, 0.08), "bottom": Color(0.12, 0.14, 0.2), "beard": Color(0.07, 0.06, 0.06), "skin": Color(0.78, 0.6, 0.48)})
	pivot = Node3D.new()
	pivot.position.y = 1.55
	add_child(pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 4.6
	arm.collision_mask = 1
	arm.margin = 0.2
	pivot.add_child(arm)
	arm.add_excluded_object(get_rid())
	cam = Camera3D.new()
	cam.fov = 68
	cam.far = 400.0
	arm.add_child(cam)
	cam.current = true

func mount(b: Node3D) -> void:
	riding = true
	bike = b
	b.get_parent().remove_child(b)
	add_child(b)
	b.position = Vector3.ZERO
	b.rotation = Vector3.ZERO
	human.sit(true)
	human.animate(0.0, 0.0, true)
	arm.spring_length = 6.5

func dismount(world: Node3D) -> void:
	if not riding:
		return
	riding = false
	var gp := bike.global_position
	var ry := human.rotation.y
	remove_child(bike)
	world.add_child(bike)
	bike.global_position = gp
	bike.rotation.y = ry
	human.sit(false)
	global_position += Basis(Vector3.UP, ry) * Vector3(1.2, 0, 0)
	arm.spring_length = 4.6
	spd = 0.0

func take_damage(d: float) -> void:
	if inv_t > 0.0 or hp <= 0.0:
		return
	hp -= d
	inv_t = 0.5
	human.flash()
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
		cam_pitch = clamp(cam_pitch - l.y * 0.004 * G.sens, -1.0, 0.35)
		mv = touch.get_move()
	pivot.rotation = Vector3(cam_pitch, cam_yaw, 0)
	var dir := Basis(Vector3.UP, cam_yaw) * Vector3(mv.x, 0, mv.y)
	var max_s := 17.0 if riding else 5.6
	var target := mv.length() * max_s
	spd = move_toward(spd, target, (14.0 if riding else 40.0) * delta)
	if dir.length() > 0.05:
		human.face(dir, delta, 5.0 if riding else 12.0)
		if riding:
			bike.rotation.y = human.rotation.y
	var fwd := Basis(Vector3.UP, human.rotation.y) * Vector3(0, 0, -1)
	var hv := fwd * spd
	if not riding and dir.length() > 0.05:
		hv = dir.normalized() * spd
	velocity.x = hv.x
	velocity.z = hv.z
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	elif control and touch and touch.consume("jump") and not riding:
		velocity.y = 7.5
	if control and touch and touch.consume("attack") and not riding and atk_cd <= 0.0:
		_attack()
	move_and_slide()
	human.animate(delta, clamp(spd / 5.6, 0.0, 1.0), riding)
	if global_position.y < -20.0:
		take_damage(999.0)

func _attack() -> void:
	atk_cd = 0.38
	if combo_t <= 0.0:
		combo = 0
	combo += 1
	combo_t = 0.9
	human.punch()
	var best: Node3D = null
	var bd := 2.4
	for e in get_tree().get_nodes_in_group("enemy"):
		var d: float = e.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = e
	if best:
		human.face(best.global_position - global_position)
		var dmg := 2 if combo >= 3 else 1
		if combo >= 3:
			combo = 0
		best.call("hit", dmg, global_position)
		Sfx.play("hit")
