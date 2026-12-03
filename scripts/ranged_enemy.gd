extends CharacterBody2D

@export var hp: int = 54
var max_hp: int = 54
@export var speed: float = 112.0
@export var attack_range: float = 365.0
@export var fire_rate: float = 1.65
@export var damage: int = 16
@export var drop_scene: PackedScene = preload("res://scenes/Drop.tscn")
@export var enemy_projectile_scene: PackedScene = preload("res://scenes/EnemyProjectile.tscn")

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
var is_shooting: bool = false
var shoot_timer: Timer
var aim_dir: Vector2 = Vector2.DOWN
var anim_t: float = 0.0
var accent_col: Color = Color(0.85, 0.30, 1.0, 1.0)
var world_id: String = "world_1"
var is_elite: bool = false
var spawn_warmup: float = 0.45

func _ready() -> void:
	add_to_group("enemies")
	max_hp = hp
	if sprite: sprite.visible = false

	var w: WorldData = WorldDB.get_selected_world()
	if w:
		accent_col = w.accent_color
		world_id = w.id

	shoot_timer = Timer.new()
	shoot_timer.wait_time = fire_rate
	shoot_timer.one_shot = false
	shoot_timer.autostart = true
	shoot_timer.timeout.connect(_on_shoot_timer_timeout)
	add_child(shoot_timer)

func apply_knockback(impulse: Vector2) -> void:
	global_position += impulse * (0.60 if is_elite else 1.0)
	global_position.x = clampf(global_position.x, 58.0, 662.0)
	global_position.y = clampf(global_position.y, 132.0, 1225.0)

func _physics_process(delta: float) -> void:
	anim_t += delta
	if spawn_warmup > 0.0:
		spawn_warmup -= delta
		queue_redraw()
		return

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty() or not (players[0] is Node2D):
		return

	var player := players[0] as Node2D
	var distance := global_position.distance_to(player.global_position)
	aim_dir = (player.global_position - global_position).normalized()

	if distance > attack_range:
		velocity = aim_dir * speed
		is_shooting = false
		move_and_slide()
	elif distance < attack_range * 0.45:
		velocity = -aim_dir * (speed * 0.75)
		is_shooting = true
		move_and_slide()
	else:
		velocity = Vector2.ZERO
		is_shooting = true

	queue_redraw()

func _draw() -> void:
	if spawn_warmup > 0.0:
		CyberModels.draw_spawn_telegraph(self, Vector2(0, 16), 24.0, accent_col, 1.0 - spawn_warmup / 0.45)

	var is_charging := (spawn_warmup <= 0.0 and is_shooting and shoot_timer != null and shoot_timer.time_left <= 0.45)
	if is_charging:
		draw_line(Vector2(0, -10), aim_dir * 185.0, Color(1.0, 0.18, 0.28, 0.55), 1.8)

	CyberModels.draw_ranged_enemy(self, anim_t, accent_col, aim_dir.angle(), is_charging, world_id, is_elite)

	if max_hp > 0:
		var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
		var bar_alpha := 0.95 if hp < max_hp else 0.72
		var bar_col := Color(1.0, 0.82, 0.15, bar_alpha) if is_elite else Color(0.95, 0.32, 1.0, bar_alpha)
		draw_rect(Rect2(Vector2(-19, -53), Vector2(38, 6)), Color(0.04, 0.05, 0.10, bar_alpha), true)
		draw_rect(Rect2(Vector2(-18, -52), Vector2(36.0 * ratio, 4)), bar_col, true)

func _on_shoot_timer_timeout() -> void:
	if spawn_warmup > 0.0 or not is_shooting:
		return

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty() or not (players[0] is Node2D):
		return

	var player := players[0] as Node2D
	if enemy_projectile_scene:
		var base_dir := (player.global_position - global_position).normalized()
		var angles: Array[float] = [0.0]
		match world_id:
			"world_3", "world_4":
				angles = [-0.12, 0.12] if not is_elite else [-0.18, 0.0, 0.18]
			"world_5", "world_6", "world_7", "world_8":
				angles = [-0.16, 0.0, 0.16]
			"world_9", "world_10", "world_11", "world_12":
				angles = [-0.22, -0.07, 0.07, 0.22] if is_elite else [-0.18, 0.0, 0.18]
			_:
				if is_elite:
					angles = [-0.13, 0.13]
		for a_off in angles:
			var projectile := enemy_projectile_scene.instantiate() as Area2D
			if projectile:
				projectile.global_position = global_position
				var dir := base_dir.rotated(a_off)
				projectile.direction = dir
				projectile.rotation = dir.angle()
				if "damage" in projectile:
					projectile.damage = maxi(5, damage)
				get_tree().current_scene.add_child.call_deferred(projectile)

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
		_die()

func _die() -> void:
	Global.total_credits += 2
	Global.quest_kills += 1
	SoundFX.play_explosion()

	var col := get_node_or_null("CollisionShape2D")
	if col: col.set_deferred("disabled", true)

	var vfx: Node = get_node_or_null("/root/VFXManager")
	if vfx and vfx.has_method("spawn_burst"):
		vfx.spawn_burst(global_position, Color(0.85, 0.25, 1.0, 1.0))

	if drop_scene:
		var drop := drop_scene.instantiate() as Node2D
		if drop:
			drop.global_position = global_position
			if "drop_type" in drop:
				var r := randf()
				if r < 0.014:
					drop.drop_type = "gear_drop"
				elif r < 0.15:
					drop.drop_type = "upgrade_scroll"
				elif r < 0.23:
					drop.drop_type = "heal"
			get_tree().current_scene.add_child.call_deferred(drop)
	queue_free()
