class_name Enemy
extends CharacterBody3D
signal killed(e)
var human: Human
var target: Player
var hp := 3
var cd := 1.0
var windup := -1.0
var stun := 0.0
var dead := false
var speed := 3.6
var sight := 18.0
var kb := Vector3.ZERO

func _ready() -> void:
	collision_layer = 2
	collision_mask = 3
	add_to_group("enemy")
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.35
	sh.height = 1.8
	cs.shape = sh
	cs.position.y = 0.9
	add_child(cs)
	human = Human.new()
	add_child(human)
	# Gölge örgütü: gri üniforma, maske yok
	human.build({"top": Color(0.28, 0.29, 0.32), "bottom": Color(0.16, 0.16, 0.18), "hair": Color(0.1, 0.1, 0.1), "skin": Color(0.72, 0.58, 0.48)})
	U.box(human.body, Vector3(0.44, 0.08, 0.3), Vector3(0, 1.4, 0), U.mat(Color(0.5, 0.35, 0.9), 0.4, Color(0.5, 0.35, 1.0), 1.5))

func hit(dmg: int, from: Vector3) -> void:
	if dead:
		return
	hp -= dmg
	stun = 0.4
	windup = -1.0
	human.flash()
	var d := global_position - from
	d.y = 0
	kb = d.normalized() * 6.0
	if hp <= 0:
		dead = true
		remove_from_group("enemy")
		collision_layer = 0
		collision_mask = 1
		killed.emit(self)
		var tw := create_tween()
		tw.tween_property(human, "rotation:x", -PI / 2.0, 0.35)
		tw.parallel().tween_property(human, "position:y", 0.2, 0.35)
		tw.tween_interval(1.4)
		tw.tween_callback(queue_free)

func _physics_process(delta: float) -> void:
	velocity.x = kb.x
	velocity.z = kb.z
	kb = kb.move_toward(Vector3.ZERO, 20.0 * delta)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	var ratio := 0.0
	if not dead and target and target.hp > 0.0:
		stun -= delta
		cd -= delta
		var to := target.global_position - global_position
		to.y = 0
		var dist := to.length()
		if stun <= 0.0 and dist < sight:
			human.face(to, delta)
			if windup > 0.0:
				windup -= delta
				if windup <= 0.0:
					if dist < 2.1:
						target.take_damage(8.0)
					cd = 1.3
			elif dist > 1.5:
				var v := to.normalized() * speed
				velocity.x += v.x
				velocity.z += v.z
				ratio = 0.8
			elif cd <= 0.0 and not target.riding:
				windup = 0.45
				human.punch()
	move_and_slide()
	if not dead:
		human.animate(delta, ratio)
