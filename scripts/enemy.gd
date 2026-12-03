extends CharacterBody2D

@export var speed: float = 104.0
@export var hp: int = 62
var max_hp: int = 62
@export var damage: int = 18
@export var drop_scene: PackedScene = preload("res://scenes/Drop.tscn")

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var shadow: Sprite2D = get_node_or_null("Shadow") as Sprite2D
var player: Node2D = null
var damage_cooldown: float = 0.0
var anim_t: float = 0.0
var aim_angle: float = 0.0
var world_id: String = "world_1"
var unit_tint: Color = Color(1.0, 0.35, 0.35, 1.0)
var is_elite: bool = false
var spawn_warmup: float = 0.45
var lunge_cd: float = 2.2
var lunge_warn_t: float = 0.0
var lunge_t: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	max_hp = hp
	anim_t = randf() * TAU
	if sprite: sprite.visible = false
	if shadow: shadow.visible = false

	var w: WorldData = WorldDB.get_selected_world()
	if w:
		world_id = w.id
		unit_tint = w.accent_color.lerp(Color(1.0, 0.22, 0.30, 1.0), 0.35)

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		player = players[0] as Node2D

func apply_knockback(impulse: Vector2) -> void:
	global_position += impulse * (0.55 if is_elite else 0.90)
	global_position.x = clampf(global_position.x, 58.0, 662.0)
	global_position.y = clampf(global_position.y, 132.0, 1225.0)

func _physics_process(delta: float) -> void:
	anim_t += delta
	queue_redraw()

	if damage_cooldown > 0.0:
		damage_cooldown -= delta

	if spawn_warmup > 0.0:
		spawn_warmup -= delta
		return

	if not is_instance_valid(player):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			player = players[0] as Node2D
		return

	var dir := (player.global_position - global_position).normalized()
	var dist := global_position.distance_to(player.global_position)
	aim_angle = dir.angle()

	var move_dir := dir
	if world_id == "world_3" or world_id == "world_4" or world_id == "world_7":
		var perp := Vector2(-dir.y, dir.x)
		move_dir = (dir + perp * sin(anim_t * 5.0) * 0.32).normalized()

	var spd_mult: float = 1.0
	if is_elite or world_id == "world_2" or world_id == "world_5" or world_id == "world_8":
		if lunge_t > 0.0:
			lunge_t -= delta
			spd_mult = 2.15
		elif lunge_warn_t > 0.0:
			lunge_warn_t -= delta
			spd_mult = 0.25
			if lunge_warn_t <= 0.0:
				lunge_t = 0.26
		else:
			lunge_cd -= delta
			if lunge_cd <= 0.0 and dist < 190.0:
				lunge_warn_t = 0.34
				lunge_cd = randf_range(2.4, 3.4)

	var desired_vel := move_dir * speed * spd_mult
	velocity = velocity.lerp(desired_vel, minf(1.0, delta * 9.5))
	move_and_slide()
	# Steering leggero attorno agli ostacoli: evita che i nemici melee restino incastrati dietro le barricate
	if is_on_wall() and get_slide_collision_count() > 0:
		var n := get_slide_collision(0).get_normal()
		var tangent := Vector2(-n.y, n.x)
		if tangent.dot(dir) < 0.0:
			tangent = -tangent
		velocity = (dir * 0.35 + tangent * 0.95).normalized() * speed * spd_mult
		move_and_slide()

	if dist <= 40.0 and damage_cooldown <= 0.0:
		if player.has_method("take_damage"):
			player.take_damage(damage)
			damage_cooldown = 1.0

func _draw() -> void:
	if spawn_warmup > 0.0:
		CyberModels.draw_spawn_telegraph(self, Vector2(0, 14), 24.0, unit_tint, 1.0 - spawn_warmup / 0.45)
	var l_ratio: float = 1.0 if lunge_t > 0.0 else (clampf(1.0 - lunge_warn_t / 0.34, 0.0, 1.0) if lunge_warn_t > 0.0 else 0.0)
	CyberModels.draw_melee_enemy(self, world_id, anim_t, unit_tint, aim_angle, is_elite, l_ratio)

	if max_hp > 0:
		var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
		var bar_alpha := 0.95 if hp < max_hp else 0.72
		var bar_col := Color(1.0, 0.82, 0.15, bar_alpha) if is_elite else Color(1.0, 0.24, 0.32, bar_alpha)
		draw_rect(Rect2(Vector2(-19, -45), Vector2(38, 6)), Color(0.04, 0.05, 0.10, bar_alpha), true)
		draw_rect(Rect2(Vector2(-18, -44), Vector2(36.0 * ratio, 4)), bar_col, true)

func take_damage(amount: int) -> void:
	if max_hp < hp: max_hp = hp
	hp -= amount
	var is_crit: bool = bool(get_meta("last_hit_crit", false))
	set_meta("last_hit_crit", false)

	var vfx: Node = get_node_or_null("/root/VFXManager")
	if vfx:
		if vfx.has_method("spawn_floating_damage"): vfx.spawn_floating_damage(global_position, amount, is_crit)
		if vfx.has_method("flash_hit"): vfx.flash_hit(self)

	queue_redraw()
	if hp <= 0:
		die()

func die() -> void:
	Global.quest_kills += 1
	SoundFX.play_explosion()

	var col := get_node_or_null("CollisionShape2D")
	if col: col.set_deferred("disabled", true)

	var vfx: Node = get_node_or_null("/root/VFXManager")
	if vfx and vfx.has_method("spawn_burst"):
		vfx.spawn_burst(global_position, unit_tint)

	if drop_scene:
		var drop := drop_scene.instantiate() as Area2D
		if drop:
			drop.global_position = global_position
			if "drop_type" in drop:
				var r := randf()
				if r < 0.012:
					drop.drop_type = "gear_drop"
				elif r < 0.14:
					drop.drop_type = "upgrade_scroll"
				elif r < 0.22:
					drop.drop_type = "heal"
			get_tree().current_scene.add_child.call_deferred(drop)
	queue_free()
