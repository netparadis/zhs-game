class_name Foe
extends CharacterBody3D
# Gölge örgütü adamı
signal killed(e)
var avatar: Avatar
var target: Hero
var hp := 3
var cd := 1.0
var windup := -1.0
var stun := 0.0
var dead := false
var speed := 3.3
var sight := 16.0
var kb := Vector3.ZERO
var home := Vector3.ZERO
var alert := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 3
	add_to_group("enemy")
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.32
	sh.height = 1.78
	cs.shape = sh
	cs.position.y = 0.89
	add_child(cs)
	avatar = Avatar.new().setup("res://assets/characters/zeki.glb")
	avatar.style({"outfit": Color(0.34, 0.34, 0.42), "mask": "black", "gloves": Color(0.05, 0.05, 0.06), "scale": randf_range(0.97, 1.06)})
	add_child(avatar)

func hit(dmg: int, from: Vector3) -> void:
	if dead:
		return
	hp -= dmg
	stun = 0.45
	windup = -1.0
	alert = true
	avatar.flash()
	var d := global_position - from
	d.y = 0
	kb = d.normalized() * 5.5
	if hp <= 0:
		dead = true
		remove_from_group("enemy")
		collision_layer = 0
		collision_mask = 1
		avatar.pose = "fallen"
		killed.emit(self)
		var tw := create_tween()
		tw.tween_property(avatar, "rotation:x", -PI / 2.0, 0.35)
		tw.parallel().tween_property(avatar, "position:y", 0.22, 0.35)
		tw.tween_interval(2.2)
		tw.tween_callback(queue_free)

func _physics_process(delta: float) -> void:
	velocity.x = kb.x
	velocity.z = kb.z
	kb = kb.move_toward(Vector3.ZERO, 18.0 * delta)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	var ratio := 0.0
	if not dead and target and target.hp > 0.0:
		stun -= delta
		cd -= delta
		var to := target.global_position - global_position
		to.y = 0
		var dist := to.length()
		if dist < sight:
			alert = true
		if stun <= 0.0 and alert and dist < 60.0:
			avatar.face(to, delta)
			if windup > 0.0:
				windup -= delta
				if windup <= 0.0:
					if dist < 2.0 and not target.riding:
						target.take_damage(9.0)
						Sfx.play("hit")
					cd = 1.4
			elif dist > 1.45:
				var v := to.normalized() * speed
				velocity.x += v.x
				velocity.z += v.z
				ratio = 0.85
			elif cd <= 0.0 and not target.riding:
				windup = 0.42
				avatar.punch()
				Sfx.play("swing")
	move_and_slide()
	if not dead:
		avatar.animate(delta, ratio)
