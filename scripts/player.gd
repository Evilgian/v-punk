extends CharacterBody2D

signal exp_changed(current: int, max_val: int)
signal hp_changed(current: int, max_val: int)
signal shield_changed(charges: int, max_charges: int)
signal leveled_up(new_level: int)

@export var max_hp: int = 100
@export var speed: float = 300.0
@export var joystick_path: NodePath
@export var projectile_scene: PackedScene = preload("res://scenes/Projectile.tscn")
@export var perk_selector_scene: PackedScene = preload("res://scenes/PerkSelector.tscn")
@export var game_over_scene: PackedScene = preload("res://scenes/GameOver.tscn")

var fire_rate: float = 0.3
var weapon_base_damage: int = 10
var bonus_damage: int = 0
var current_hp: int = max_hp
var level: int = 1
var current_exp: int = 0
var exp_to_next_level: int = 5

var has_front_arrow: bool = false
var has_diagonal_arrow: bool = false
var has_bouncy_wall: bool = false
var has_spread_shot: bool = false
var has_piercing: bool = false
var extra_projectiles: int = 0
var speed_modifier: float = 1.0
var env_slow_mult: float = 1.0
var env_slow_timer: float = 0.0

var has_pet_laser: bool = false
var has_pet_shield: bool = false
var pet_shoot_timer: float = 0.0
var anim_t: float = 0.0
var aim_angle: float = -PI * 0.5
var target_aim_angle: float = -PI * 0.5

# --- Abilità Neurali della run (scelte al Level Up) + Talenti Permanenti ---
var perk_stacks: Dictionary = {}
var has_rear_arrow: bool = false
var has_side_arrows: bool = false
var has_homing_rounds: bool = false
var shot_scale: float = 1.0
var crit_chance: float = 0.0
var crit_dmg_mult: float = 2.0
var proj_speed_mult: float = 1.0
var ricochet_stacks: int = 0
var twin_shot_stacks: int = 0
var burst_volley_stacks: int = 0
var shot_counter: int = 0
var executioner_stacks: int = 0
var berserker_stacks: int = 0
var shockwave_stacks: int = 0
var shockwave_timer: float = 0.0
var missile_stacks: int = 0
var missile_timer: float = 0.0
var plasma_trail_stacks: int = 0
var plasma_trail_timer: float = 0.0
var static_field_stacks: int = 0
var static_field_timer: float = 0.0
var damage_reduction: float = 0.0
var armor_pen_bonus: float = 0.0
var drone_tech_bonus: float = 0.0
var exp_boost_bonus: float = 0.0
var vampire_talent_chance: float = 0.0
var explosive_stacks: int = 0
var chain_stacks: int = 0
var has_freeze: bool = false
var burn_stacks: int = 0
var vampire_stacks: int = 0
var dodge_chance: float = 0.0
var regen_stacks: int = 0
var regen_timer: float = 0.0
var orbit_blades: int = 0
var orbit_hit_cd: Dictionary = {}
var shield_max: int = 0
var shield_charges: int = 0
var shield_recharge_t: float = 0.0

var is_shooting: bool = false
var shot_kick: float = 0.0
var shoot_cooldown: float = 0.08
var current_target: Node2D = null
var pending_level_ups: int = 0
var perk_selector_open: bool = false
var shoot_timer: Timer
var joystick_node: Control

@onready var camera: Camera2D = $Camera2D
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var shadow: Sprite2D = get_node_or_null("Shadow") as Sprite2D
var shake_intensity: float = 0.0
var shake_decay: float = 12.0
var invulnerable_time: float = 0.0

func _ready() -> void:
	add_to_group("player")
	if sprite: sprite.visible = false
	if shadow: shadow.visible = false

	var current_weapon = WeaponDB.get_equipped_weapon()
	if current_weapon:
		fire_rate = current_weapon.fire_rate * WeaponDB.get_equipped_gloves_firerate_multiplier()
		weapon_base_damage = current_weapon.get_final_damage()

	var tm: Node = get_node_or_null("/root/TalentManager")
	var atk_talent: int = int(tm.get_bonus_value("atk")) if (tm and tm.has_method("get_bonus_value")) else 0
	var hp_talent: int = int(tm.get_bonus_value("hp")) if (tm and tm.has_method("get_bonus_value")) else 0
	var speed_talent: float = tm.get_bonus_value("speed") if (tm and tm.has_method("get_bonus_value")) else 0.0
	if tm and tm.has_method("get_bonus_value"):
		var fr_pct: float = tm.get_bonus_value("fire_rate")
		if fr_pct > 0.0:
			fire_rate = maxf(0.08, fire_rate / (1.0 + fr_pct / 100.0))
		crit_chance += tm.get_bonus_value("crit") / 100.0
		crit_dmg_mult += tm.get_bonus_value("crit_dmg") / 100.0
		dodge_chance += tm.get_bonus_value("dodge") / 100.0
		var start_shields: int = int(tm.get_bonus_value("aegis"))
		if start_shields > 0:
			shield_max += start_shields
			shield_charges = shield_max
		vampire_talent_chance = tm.get_bonus_value("vampirism") / 100.0
		armor_pen_bonus = tm.get_bonus_value("armor_pen") / 100.0
		drone_tech_bonus = tm.get_bonus_value("drone_tech") / 100.0
		exp_boost_bonus = tm.get_bonus_value("exp_boost") / 100.0

	var im: Node = get_node_or_null("/root/InventoryManager")
	var pet_laser_lvl: int = 1
	var pet_shield_lvl: int = 1
	if im:
		has_pet_laser = (im.equipped_pet1_id == "drone_laser" or im.equipped_pet2_id == "drone_laser")
		has_pet_shield = (im.equipped_pet1_id == "drone_shield" or im.equipped_pet2_id == "drone_shield")
		if im.has_method("get_equipped_item_in_slot") and im.has_method("get_item_primary_stat"):
			var wep_d: Dictionary = im.get_equipped_item_in_slot("ARMA")
			if not wep_d.is_empty():
				var w_st: Dictionary = im.get_item_primary_stat(str(wep_d.get("id", "pistol_base")), "ARMA", str(wep_d.get("rarity", "COMMON")))
				weapon_base_damage = int(w_st.get("value", weapon_base_damage))
			var arm_d: Dictionary = im.get_equipped_item_in_slot("CORAZZA")
			if not arm_d.is_empty() and not str(arm_d.get("id", "")).is_empty():
				var a_st: Dictionary = im.get_item_primary_stat(str(arm_d["id"]), "CORAZZA", str(arm_d.get("rarity", "COMMON")))
				max_hp += int(a_st.get("value", 0))
			for r_slot in ["ANELLO 1", "ANELLO 2"]:
				var rd: Dictionary = im.get_equipped_item_in_slot(r_slot)
				if not rd.is_empty() and not str(rd.get("id", "")).is_empty():
					var rst: Dictionary = im.get_item_primary_stat(str(rd["id"]), r_slot, str(rd.get("rarity", "COMMON")))
					if str(rd["id"]) == "ring_speed":
						speed += float(rst.get("value", 25))
					else:
						bonus_damage += int(rst.get("value", 6))
			if has_pet_shield:
				var shield_slot: String = "PET 1" if im.equipped_pet1_id == "drone_shield" else "PET 2"
				var pd: Dictionary = im.get_equipped_item_in_slot(shield_slot)
				var pst: Dictionary = im.get_item_primary_stat("drone_shield", shield_slot, str(pd.get("rarity", "COMMON")))
				max_hp += int(pst.get("value", 35))
		if im.has_method("get_item_level") and has_pet_laser:
			pet_laser_lvl = im.get_item_level("drone_laser")

	match Global.player_class.to_upper():
		"VANGUARD":
			max_hp += 40
		"NETRUNNER":
			bonus_damage += 5
		_: # RONIN
			speed += 30.0
			bonus_damage += 2

	speed += WeaponDB.get_equipped_boots_speed_bonus() + speed_talent
	max_hp += (Global.upgrade_hp_lvl * 20) + hp_talent
	bonus_damage += (Global.upgrade_dmg_lvl * 2) + atk_talent

	# Applica i Bonus Passivi Cumulativi di Rarità (Raro / Epico / Leggendario stile Archero!)
	if im and im.has_method("get_total_equipped_rarity_bonuses"):
		var rb: Dictionary = im.get_total_equipped_rarity_bonuses()
		if float(rb.get("atk_pct", 0.0)) > 0.0:
			bonus_damage += maxi(2, int(round(float(weapon_base_damage + bonus_damage) * (float(rb["atk_pct"]) / 100.0))))
		if float(rb.get("max_hp_pct", 0.0)) > 0.0:
			max_hp += maxi(10, int(round(float(max_hp) * (float(rb["max_hp_pct"]) / 100.0))))
		if float(rb.get("fire_rate_pct", 0.0)) > 0.0:
			fire_rate = maxf(0.075, fire_rate / (1.0 + float(rb["fire_rate_pct"]) / 100.0))
		crit_chance = minf(0.75, crit_chance + float(rb.get("crit_pct", 0.0)) / 100.0)
		crit_dmg_mult += float(rb.get("crit_dmg_pct", 0.0)) / 100.0
		dodge_chance = minf(0.35, dodge_chance + float(rb.get("dodge_pct", 0.0)) / 100.0)
		damage_reduction = minf(0.35, damage_reduction + float(rb.get("dmg_red_pct", 0.0)) / 100.0)
		drone_tech_bonus += float(rb.get("drone_spd_pct", 0.0)) / 100.0
		exp_boost_bonus += float(rb.get("exp_pct", 0.0)) / 100.0
		regen_stacks += int(rb.get("regen_stacks", 0))
		if int(rb.get("start_shield", 0)) > 0:
			shield_max = mini(2, shield_max + int(rb["start_shield"]))
			shield_charges = shield_max

	# Applica i Perk Passivi Esclusivi della Skin Operativo equipaggiata!
	var skin_d: Dictionary = Global.get_skin_def()
	if float(skin_d.get("spd_pct", 0.0)) > 0.0:
		speed *= (1.0 + float(skin_d["spd_pct"]) / 100.0)
	if float(skin_d.get("fire_rate_pct", 0.0)) > 0.0:
		fire_rate = maxf(0.08, fire_rate / (1.0 + float(skin_d["fire_rate_pct"]) / 100.0))
	if float(skin_d.get("exp_pct", 0.0)) > 0.0:
		exp_boost_bonus += float(skin_d["exp_pct"]) / 100.0
	if float(skin_d.get("crit_pct", 0.0)) > 0.0:
		crit_chance = minf(0.85, crit_chance + float(skin_d["crit_pct"]) / 100.0)
	if float(skin_d.get("crit_dmg_pct", 0.0)) > 0.0:
		crit_dmg_mult += float(skin_d["crit_dmg_pct"]) / 100.0
	if int(skin_d.get("hp_flat", 0)) > 0:
		max_hp += int(skin_d["hp_flat"])
	if int(skin_d.get("regen_stacks", 0)) > 0:
		regen_stacks += int(skin_d["regen_stacks"])
	if float(skin_d.get("atk_pct", 0.0)) > 0.0:
		bonus_damage += maxi(3, int(round(float(weapon_base_damage + bonus_damage) * (float(skin_d["atk_pct"]) / 100.0))))
	if int(skin_d.get("start_shield", 0)) > 0:
		shield_max += int(skin_d["start_shield"])
		shield_charges = shield_max

	current_hp = max_hp
	shoot_cooldown = minf(0.08, fire_rate)

	if joystick_path:
		joystick_node = get_node_or_null(joystick_path) as Control

	if not joystick_node:
		var nodes := get_tree().get_nodes_in_group("virtual_joystick")
		if nodes.size() > 0:
			joystick_node = nodes[0] as Control

	exp_changed.emit(current_exp, exp_to_next_level)
	hp_changed.emit(current_hp, max_hp)
	shield_changed.emit(shield_charges, shield_max)

func apply_env_slow(mult: float, duration: float = 1.0) -> void:
	env_slow_mult = clampf(mult, 0.35, 1.0)
	env_slow_timer = maxf(env_slow_timer, duration)

func clear_env_slow() -> void:
	env_slow_mult = 1.0
	env_slow_timer = 0.0

func add_extra_projectiles(amt: int = 1) -> void:
	extra_projectiles += amt

## Applica un'Abilità Neurale scelta al Level Up (tutte cumulabili fino a max_stacks)
func apply_perk(perk_id: String) -> void:
	perk_stacks[perk_id] = int(perk_stacks.get(perk_id, 0)) + 1
	match perk_id:
		"front_arrow": extra_projectiles += 1
		"twin_shot": twin_shot_stacks += 1
		"diagonal_arrow": has_diagonal_arrow = true
		"spread_shot": has_spread_shot = true
		"rear_arrow": has_rear_arrow = true
		"side_arrows": has_side_arrows = true
		"bouncy_wall": has_bouncy_wall = true
		"ricochet": ricochet_stacks += 1
		"piercing": has_piercing = true
		"homing_rounds": has_homing_rounds = true
		"giant_shots":
			shot_scale += 0.25
			bonus_damage += 4
		"burst_volley": burst_volley_stacks += 1
		"attack_speed":
			fire_rate = maxf(0.08, fire_rate * 0.8)
			if shoot_timer: shoot_timer.wait_time = fire_rate
		"damage_up": bonus_damage += 8
		"crit_up": crit_chance = minf(0.85, crit_chance + 0.12)
		"sniper_caliber":
			proj_speed_mult += 0.35
			bonus_damage += 6
			crit_dmg_mult += 0.15
		"executioner": executioner_stacks += 1
		"berserker": berserker_stacks += 1
		"lucky_overdrive":
			crit_chance = minf(0.75, crit_chance + 0.10)
			dodge_chance = minf(0.35, dodge_chance + 0.06)
			Global.total_coins += 25
		"explosive": explosive_stacks += 1
		"chain_lightning": chain_stacks += 1
		"freeze_shot": has_freeze = true
		"burn_shot": burn_stacks += 1
		"static_field": static_field_stacks += 1
		"plasma_trail": plasma_trail_stacks += 1
		"orbit_blades": orbit_blades += 1
		"shoulder_missiles": missile_stacks += 1
		"shockwave_nova":
			shockwave_stacks += 1
			_trigger_shockwave_nova()
		"energy_shield":
			shield_max = mini(3, shield_max + 1)
			shield_charges = shield_max
			shield_changed.emit(shield_charges, shield_max)
		"vampire": vampire_stacks += 1
		"dodge": dodge_chance = minf(0.35, dodge_chance + 0.08)
		"regen": regen_stacks += 1
		"max_hp_up":
			max_hp += 30
			current_hp = mini(max_hp, current_hp + 30)
		"titan_heart":
			max_hp += 50
			current_hp = mini(max_hp, current_hp + 50)
			damage_reduction = minf(0.35, damage_reduction + 0.08)
		"move_speed": speed_modifier += 0.10
		"heal":
			current_hp = mini(max_hp, current_hp + int(max_hp * 0.35))
	hp_changed.emit(current_hp, max_hp)

func heal(amount: int) -> void:
	if amount <= 0 or current_hp <= 0: return
	var before := current_hp
	current_hp = mini(max_hp, current_hp + amount)
	if current_hp != before:
		hp_changed.emit(current_hp, max_hp)
		var vfx: Node = get_node_or_null("/root/VFXManager")
		if vfx and vfx.has_method("spawn_floating_text"):
			vfx.spawn_floating_text(global_position + Vector2(60, -40), "+" + str(current_hp - before) + " HP", Color(0.2, 1.0, 0.5, 1.0))

## Effetti delle abilità "al colpo" (chiamato dai proiettili del giocatore)
func on_projectile_hit(body: Node, dmg: int, hit_pos: Vector2) -> void:
	var vamp_chance: float = (0.25 if vampire_stacks > 0 else 0.0) + vampire_talent_chance
	if vamp_chance > 0.0 and randf() < vamp_chance:
		heal(maxi(2, vampire_stacks * 2 + 2))

	if is_instance_valid(body) and body.has_method("take_damage"):
		var extra_pct: float = 0.0
		if executioner_stacks > 0 and "hp" in body and "max_hp" in body and int(body.max_hp) > 0:
			if float(body.hp) / float(body.max_hp) <= 0.40:
				extra_pct += 0.45 * float(executioner_stacks)
		if armor_pen_bonus > 0.0 and (("is_elite" in body and body.is_elite) or ("is_final_boss" in body)):
			extra_pct += armor_pen_bonus
		if extra_pct > 0.0:
			body.take_damage(maxi(1, int(round(float(dmg) * extra_pct))))

	var enemies := get_tree().get_nodes_in_group("enemies")
	if explosive_stacks > 0:
		var vfx: Node = get_node_or_null("/root/VFXManager")
		if vfx and vfx.has_method("spawn_explosion"):
			vfx.spawn_explosion(hit_pos, Color(1.0, 0.45, 0.1, 1.0))
		var splash := maxi(1, int(dmg * 0.40 * explosive_stacks))
		for e in enemies:
			if e != body and is_instance_valid(e) and e is Node2D and e.has_method("take_damage"):
				if (e as Node2D).global_position.distance_to(hit_pos) <= 62.0:
					e.take_damage(splash)

	if chain_stacks > 0:
		var targets: Array = []
		for e in enemies:
			if e != body and is_instance_valid(e) and e is Node2D and e.has_method("take_damage"):
				var d := (e as Node2D).global_position.distance_to(hit_pos)
				if d <= 190.0:
					targets.append({"n": e, "d": d})
		targets.sort_custom(func(a, b): return a["d"] < b["d"])
		var zap := maxi(1, int(dmg * 0.35 * chain_stacks))
		var prev := hit_pos
		for i in range(mini(2, targets.size())):
			var tn: Node2D = targets[i]["n"]
			_spawn_lightning(prev, tn.global_position)
			prev = tn.global_position
			tn.take_damage(zap)

	if has_freeze and is_instance_valid(body) and "speed" in body:
		if not body.has_meta("base_speed"):
			body.set_meta("base_speed", body.speed)
		var base_spd: float = float(body.get_meta("base_speed"))
		body.speed = base_spd * 0.55
		var until := Time.get_ticks_msec() + 1500
		body.set_meta("slow_until", until)
		get_tree().create_timer(1.55, false).timeout.connect(func():
			if is_instance_valid(body) and int(body.get_meta("slow_until", 0)) <= Time.get_ticks_msec():
				body.speed = float(body.get_meta("base_speed", body.speed))
		)

	if burn_stacks > 0 and is_instance_valid(body):
		var burn_dmg := maxi(1, int(dmg * 0.12 * burn_stacks) + 1)
		for t_i in range(3):
			get_tree().create_timer(0.45 * float(t_i + 1), false).timeout.connect(func():
				if is_instance_valid(body) and body.has_method("take_damage") and "hp" in body and int(body.hp) > 0:
					body.take_damage(burn_dmg)
			)

func _spawn_lightning(a: Vector2, b: Vector2) -> void:
	var scene := get_tree().current_scene
	if not scene: return
	var line := Line2D.new()
	line.width = 4.0
	line.default_color = Color(0.55, 0.9, 1.0, 1.0)
	line.z_index = 18
	var pts := PackedVector2Array([a])
	for s in range(1, 5):
		var p := a.lerp(b, float(s) / 5.0) + Vector2(randf_range(-9, 9), randf_range(-9, 9))
		pts.append(p)
	pts.append(b)
	line.points = pts
	scene.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.22)
	tw.tween_callback(line.queue_free)

func _physics_process(delta: float) -> void:
	var move_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var x := 0.0
	var y := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): y += 1.0

	var custom_kb := Vector2(x, y)
	if custom_kb != Vector2.ZERO:
		move_dir = custom_kb.normalized()

	if move_dir == Vector2.ZERO:
		if not is_instance_valid(joystick_node):
			var joysticks := get_tree().get_nodes_in_group("virtual_joystick")
			if not joysticks.is_empty():
				joystick_node = joysticks[0] as Control

		if joystick_node:
			var joy_vec: Vector2 = Vector2.ZERO
			if joystick_node.has_method("get_output"):
				joy_vec = joystick_node.get_output()
			elif "output_vector" in joystick_node:
				joy_vec = joystick_node.output_vector
			if joy_vec != Vector2.ZERO:
				move_dir = joy_vec

	var target_vel := move_dir * speed * speed_modifier * env_slow_mult
	var accel_rate: float = 2800.0 if move_dir != Vector2.ZERO else 3200.0
	velocity = velocity.move_toward(target_vel, accel_rate * delta)
	move_and_slide()

	# Clamp Eroe tassativo dentro i confini 3D del ponte (con accesso alla nicchia Stargate in alto)
	global_position.x = clampf(global_position.x, 54.0, 666.0)
	var min_y_bound: float = 96.0 if (global_position.x >= 290.0 and global_position.x <= 430.0) else 122.0
	global_position.y = clampf(global_position.y, min_y_bound, 1232.0)

	is_shooting = (velocity.length() < 12.0)

	# In pieno stile Archero: mentre corri col joystick, l'eroe scatta rivolto nella
	# direzione del movimento (mostrando la vera falcata 3D laterale/frontale/dorsale!);
	# appena ti fermi per sparare, ruota fulmineo verso il nemico con linea di tiro libera!
	var closest := get_closest_enemy()
	current_target = closest
	if velocity.length() >= 12.0:
		target_aim_angle = velocity.angle()
		aim_angle = lerp_angle(aim_angle, target_aim_angle, minf(1.0, delta * 24.0))
		# Stutter-stepping reattivo: in movimento il cooldown scende fino a 0.055s così appena ti fermi spari subito!
		shoot_cooldown = maxf(0.055, shoot_cooldown - delta)
	elif closest:
		target_aim_angle = (closest.global_position - global_position).angle()
		aim_angle = lerp_angle(aim_angle, target_aim_angle, minf(1.0, delta * 28.0))
		shoot_cooldown -= delta
		if shoot_cooldown <= 0.0:
			shoot_cooldown = fire_rate
			_on_shoot_timer_timeout()
	else:
		# Posa naturale pronta all'azione (arma leggermente inclinata in avanti, MAI dritta verso l'alto!)
		var idle_left: bool = bool(get_meta("_last_face_left", false))
		target_aim_angle = (PI + 0.16) if idle_left else -0.16
		aim_angle = lerp_angle(aim_angle, target_aim_angle, minf(1.0, delta * 12.0))
		shoot_cooldown = maxf(0.055, shoot_cooldown - delta)

func _process(delta: float) -> void:
	anim_t += delta
	if shot_kick > 0.0:
		shot_kick = move_toward(shot_kick, 0.0, delta * 5.4)
	queue_redraw()

	if invulnerable_time > 0.0:
		invulnerable_time -= delta
	if env_slow_timer > 0.0:
		env_slow_timer -= delta
		if env_slow_timer <= 0.0:
			env_slow_mult = 1.0

	# Gestione Scudo Energetico (ricarica ogni 7s se sotto il massimo)
	if shield_max > 0 and shield_charges < shield_max:
		shield_recharge_t += delta
		if shield_recharge_t >= 7.0:
			shield_recharge_t = 0.0
			shield_charges += 1
			shield_changed.emit(shield_charges, shield_max)
			var vfx: Node = get_node_or_null("/root/VFXManager")
			if vfx and vfx.has_method("spawn_floating_text"):
				vfx.spawn_floating_text(global_position + Vector2(0, -40), "◆ SCUDO PRONTO", Color(0.15, 0.92, 1.0, 1.0))

	# Gestione Rigenerazione passiva HP
	if regen_stacks > 0 and current_hp > 0 and current_hp < max_hp:
		regen_timer += delta
		if regen_timer >= 3.0:
			regen_timer = 0.0
			heal(regen_stacks * 3)

	# Gestione Lame Orbitali
	if orbit_blades > 0:
		var cur_msec: int = Time.get_ticks_msec()
		var blade_dmg: int = maxi(5, int((weapon_base_damage + bonus_damage) * 0.75))
		var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
		for b_i in range(orbit_blades):
			var b_ang := anim_t * 3.2 + float(b_i) * (TAU / float(orbit_blades))
			var b_pos := global_position + Vector2(cos(b_ang) * 52.0, sin(b_ang) * 26.0)
			for e in enemies:
				if is_instance_valid(e) and e is Node2D and e.has_method("take_damage"):
					if (e as Node2D).global_position.distance_to(b_pos) <= 28.0:
						var eid := (e as Node2D).get_instance_id()
						if cur_msec - int(orbit_hit_cd.get(eid, 0)) >= 450:
							orbit_hit_cd[eid] = cur_msec
							e.take_damage(blade_dmg)
							SoundFX.play_hit()

	if has_pet_laser:
		pet_shoot_timer += delta
		var pet_cd: float = 1.3 / (1.0 + drone_tech_bonus)
		if pet_shoot_timer >= pet_cd:
			pet_shoot_timer = 0.0
			var target := get_closest_enemy()
			if target:
				var pet_pos := global_position + Vector2.RIGHT.rotated(anim_t * 2.5) * 42.0
				var dir := (target.global_position - pet_pos).normalized()
				_spawn_projectile_from(pet_pos, dir, 0.55 * (1.0 + drone_tech_bonus))

	# Gestione Campo Elettrostatico (static_field)
	if static_field_stacks > 0:
		static_field_timer += delta
		if static_field_timer >= 1.2:
			static_field_timer = 0.0
			var sf_dmg: int = maxi(4, int((weapon_base_damage + bonus_damage) * 0.45 * static_field_stacks))
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and e.has_method("take_damage"):
					if (e as Node2D).global_position.distance_to(global_position) <= 135.0:
						_spawn_lightning(global_position, (e as Node2D).global_position)
						e.take_damage(sf_dmg)

	# Gestione Scia al Plasma (plasma_trail) mentre l'eroe si muove
	if plasma_trail_stacks > 0 and velocity.length() > 25.0:
		plasma_trail_timer += delta
		if plasma_trail_timer >= 0.42:
			plasma_trail_timer = 0.0
			var pt_dmg: int = maxi(4, int((weapon_base_damage + bonus_damage) * 0.42 * plasma_trail_stacks))
			var vfx: Node = get_node_or_null("/root/VFXManager")
			if vfx and vfx.has_method("spawn_burst"):
				vfx.spawn_burst(global_position, Color(0.2, 1.0, 0.45, 0.85))
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and e.has_method("take_damage"):
					if (e as Node2D).global_position.distance_to(global_position) <= 85.0:
						e.take_damage(pt_dmg)

	# Gestione Lanciamissili Spalla (shoulder_missiles)
	if missile_stacks > 0:
		missile_timer += delta
		if missile_timer >= 2.8:
			missile_timer = 0.0
			var m_target := get_closest_enemy()
			if m_target:
				var m_dir := (m_target.global_position - global_position).normalized()
				for m_i in range(missile_stacks * 2):
					var spread_a: float = float(m_i - missile_stacks) * 0.22
					_spawn_Smart_missile(global_position + Vector2(0, -24), m_dir.rotated(spread_a))

	# Gestione Supernova Difensiva periodica (shockwave_nova)
	if shockwave_stacks > 0:
		shockwave_timer += delta
		if shockwave_timer >= 9.0:
			shockwave_timer = 0.0
			_trigger_shockwave_nova()

	var active_cam: Camera2D = get_viewport().get_camera_2d()
	if active_cam and shake_intensity > 0.0:
		active_cam.offset = Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity))
		shake_intensity = max(0.0, shake_intensity - shake_decay * delta)
	elif active_cam and active_cam.offset != Vector2.ZERO:
		active_cam.offset = Vector2.ZERO

func _draw() -> void:
	# Modello 3D Operativo Cyberpunk + Animazione Dinamica (Idle Respirazione, Rinculo Reale e Corsa 3D!)
	var moving_now: bool = velocity.length() >= 12.0
	var stride_strength: float = clampf(velocity.length() / maxf(1.0, speed * 0.45), 0.85, 1.0) if moving_now else 0.0
	var norm_vel: Vector2 = velocity.normalized() * stride_strength if moving_now else Vector2.ZERO
	var firing_active: bool = is_shooting and (get_closest_enemy() != null)
	CyberModels.draw_hero(self, WeaponDB.equipped_weapon_id, anim_t, moving_now, firing_active, aim_angle, norm_vel, 88.0, false, "", shot_kick)

	# Disegna Lame Orbitali
	if orbit_blades > 0:
		for b_i in range(orbit_blades):
			var b_ang := anim_t * 3.2 + float(b_i) * (TAU / float(orbit_blades))
			var b_pos := Vector2(cos(b_ang) * 52.0, sin(b_ang) * 26.0)
			draw_circle(b_pos, 7.0, Color(0.1, 0.95, 1.0, 0.35))
			draw_circle(b_pos, 4.0, Color(0.9, 0.98, 1.0, 0.95))
			draw_line(b_pos, b_pos + Vector2(-sin(b_ang), cos(b_ang) * 0.5) * 12.0, Color(0.0, 0.9, 1.0, 0.8), 2.5)

	# Disegna Scudo Energetico attivo attorno all'eroe
	if shield_charges > 0:
		var s_alpha := 0.45 + sin(anim_t * 4.0) * 0.15
		draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.65))
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 32, Color(0.1, 0.85, 1.0, s_alpha), 2.8)
		draw_circle(Vector2.ZERO, 34.0, Color(0.05, 0.45, 0.9, 0.08))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Droni Compagni Orbitanti (Pet 1 & Pet 2) in Prospettiva Ellittica 2.5D + Ombra a Terra
	if has_pet_laser:
		var ang1: float = anim_t * 2.5
		var p1 := Vector2(cos(ang1) * 48.0, -18.0 + sin(ang1) * 22.0)
		CyberModels.draw_ground_shadow(self, Vector2(p1.x, p1.y + 34.0), 9.0, 0.38)
		var dt1 := CyberTheme.get_model_texture("res://assets/cyber_models/drone_laser.png")
		if dt1:
			draw_texture_rect(dt1, Rect2(p1 - Vector2(16, 16), Vector2(32, 32)), false)
		else:
			draw_circle(p1, 9.0, Color(0.0, 0.94, 1.0, 0.25))
			draw_circle(p1, 4.5, Color(0.0, 0.95, 1.0, 0.95))

	if has_pet_shield:
		var ang2: float = -anim_t * 2.0 + PI
		var p2 := Vector2(cos(ang2) * 48.0, -18.0 + sin(ang2) * 22.0)
		CyberModels.draw_ground_shadow(self, Vector2(p2.x, p2.y + 34.0), 9.0, 0.38)
		var dt2 := CyberTheme.get_model_texture("res://assets/cyber_models/drone_shield.png")
		if dt2:
			draw_texture_rect(dt2, Rect2(p2 - Vector2(16, 16), Vector2(32, 32)), false)
		else:
			draw_circle(p2, 9.0, Color(0.75, 0.25, 1.0, 0.25))
			draw_circle(p2, 4.5, Color(0.85, 0.35, 1.0, 0.95))
		draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.44))
		draw_arc(Vector2.ZERO, 36.0, ang2 - 0.6, ang2 + 0.6, 16, Color(0.75, 0.3, 1.0, 0.70), 2.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func apply_shake(intensity: float = 8.0) -> void:
	if not Global.screen_shake_enabled:
		return
	shake_intensity = max(shake_intensity, intensity)

func take_damage(amount: int) -> void:
	if invulnerable_time > 0.0:
		return

	# Schivata Cybernetica
	if dodge_chance > 0.0 and randf() < dodge_chance:
		invulnerable_time = 0.20
		var vfx: Node = get_node_or_null("/root/VFXManager")
		if vfx and vfx.has_method("spawn_floating_text"):
			vfx.spawn_floating_text(global_position + Vector2(0, -34), "✦ SCHIVATO!", Color(0.3, 0.95, 1.0, 1.0))
		return

	# Scudo Energetico Assorbe il Colpo
	if shield_charges > 0:
		shield_charges -= 1
		shield_changed.emit(shield_charges, shield_max)
		invulnerable_time = 0.40
		SoundFX.play_hit()
		var vfx: Node = get_node_or_null("/root/VFXManager")
		if vfx and vfx.has_method("spawn_floating_text"):
			vfx.spawn_floating_text(global_position + Vector2(0, -34), "◆ SCUDO ASSORBITO!", Color(0.2, 0.88, 1.0, 1.0))
		return

	invulnerable_time = 0.25

	var final_amt: int = maxi(1, int(round(float(amount) * (1.0 - damage_reduction))))
	current_hp = maxi(0, current_hp - final_amt)
	hp_changed.emit(current_hp, max_hp)
	apply_shake(10.0)

	if shockwave_stacks > 0 and current_hp > 0:
		_trigger_shockwave_nova()

	var tween := create_tween()
	modulate = Color(3.5, 0.2, 0.2, 1.0)
	tween.tween_property(self, "modulate", Color.WHITE, 0.18)

	if current_hp <= 0:
		die()

func _trigger_shockwave_nova() -> void:
	var vfx: Node = get_node_or_null("/root/VFXManager")
	if vfx and vfx.has_method("spawn_explosion"):
		vfx.spawn_explosion(global_position, Color(0.15, 0.95, 1.0, 1.0))
	var nova_dmg: int = maxi(12, int((weapon_base_damage + bonus_damage) * 1.15 * maxf(1.0, float(shockwave_stacks))))
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D and e.has_method("take_damage"):
			var en := e as Node2D
			if en.global_position.distance_to(global_position) <= 190.0:
				en.take_damage(nova_dmg)

func _spawn_Smart_missile(origin: Vector2, dir: Vector2) -> void:
	if not projectile_scene:
		return
	var proj := projectile_scene.instantiate() as Area2D
	if proj:
		proj.global_position = origin
		proj.direction = dir
		proj.rotation = dir.angle()
		if "is_homing" in proj:
			proj.is_homing = true
		if "speed" in proj:
			proj.speed = 620.0
		if "damage" in proj:
			proj.damage = maxi(8, int((weapon_base_damage + bonus_damage) * 0.85))
		get_tree().current_scene.add_child(proj)

func die() -> void:
	SoundFX.play_explosion()
	get_tree().paused = true
	hide()
	if game_over_scene:
		var game_over := game_over_scene.instantiate() as CanvasLayer
		if game_over:
			get_tree().current_scene.add_child(game_over)

func add_exp(amount: int) -> void:
	var boosted_exp: int = maxi(1, int(round(float(amount) * (1.0 + exp_boost_bonus))))
	current_exp += boosted_exp

	while current_exp >= exp_to_next_level:
		current_exp -= exp_to_next_level
		level += 1
		exp_to_next_level = int(exp_to_next_level * 1.5)
		leveled_up.emit(level)
		pending_level_ups += 1

	exp_changed.emit(current_exp, exp_to_next_level)
	if pending_level_ups > 0 and not perk_selector_open:
		trigger_level_up()

func trigger_level_up() -> void:
	if perk_selector_open or pending_level_ups <= 0:
		return
	pending_level_ups -= 1
	perk_selector_open = true
	get_tree().paused = true
	if perk_selector_scene:
		var selector := perk_selector_scene.instantiate() as CanvasLayer
		if selector:
			selector.tree_exited.connect(_on_perk_selector_closed)
			get_tree().current_scene.add_child(selector)
		else:
			perk_selector_open = false
	else:
		perk_selector_open = false

func _on_perk_selector_closed() -> void:
	perk_selector_open = false
	if pending_level_ups > 0 and is_inside_tree() and current_hp > 0:
		call_deferred("trigger_level_up")

func _has_line_of_sight(target_node: Node2D) -> bool:
	var space_state := get_world_2d().direct_space_state
	if not space_state:
		return true
	var query := PhysicsRayQueryParameters2D.create(global_position, target_node.global_position)
	query.exclude = [get_rid()]
	var hit := space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider: Object = hit.get("collider")
	if collider == target_node:
		return true
	if collider is Node and (collider as Node).is_in_group("enemies"):
		return true
	return false

func get_closest_enemy() -> Node2D:
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null

	var closest_los: Node2D = null
	var min_los_dist := INF
	var closest_any: Node2D = null
	var min_any_dist := INF
	var check_los: bool = (WeaponDB.equipped_weapon_id != "homing_wand" and not has_homing_rounds)

	for enemy in enemies:
		if is_instance_valid(enemy) and enemy is Node2D:
			var en := enemy as Node2D
			var dist := global_position.distance_squared_to(en.global_position)
			if dist < min_any_dist:
				min_any_dist = dist
				closest_any = en
			if check_los and dist < min_los_dist and _has_line_of_sight(en):
				min_los_dist = dist
				closest_los = en

	return closest_los if closest_los != null else closest_any

func _get_muzzle_world_pos(dir: Vector2) -> Vector2:
	return global_position + CyberModels.get_hero_muzzle_offset(WeaponDB.equipped_weapon_id, dir.angle(), 88.0)

func _spawn_projectile(dir: Vector2) -> void:
	_spawn_projectile_from(_get_muzzle_world_pos(dir), dir, 1.0)

func _spawn_projectile_from(origin: Vector2, dir: Vector2, dmg_mult: float = 1.0) -> void:
	if not projectile_scene:
		return

	var projectile := projectile_scene.instantiate() as Area2D
	if projectile:
		projectile.global_position = origin
		projectile.direction = dir
		projectile.rotation = dir.angle()

		var eq_w: String = WeaponDB.equipped_weapon_id
		var eff_dir: Vector2 = dir.rotated(randf_range(-0.045, 0.045)) if (eq_w == "smg" and dmg_mult >= 1.0) else dir
		projectile.direction = eff_dir
		projectile.rotation = eff_dir.angle()
		if "weapon_type" in projectile:
			projectile.weapon_type = eq_w

		if eq_w == "homing_wand" and "is_homing" in projectile:
			projectile.is_homing = true
		elif eq_w == "katana" and "is_melee_slash" in projectile and dmg_mult >= 1.0:
			projectile.is_melee_slash = true
			projectile.global_position = origin + eff_dir * 26.0
		elif eq_w == "scythe" and "is_piercing" in projectile:
			projectile.is_piercing = true
			if "speed" in projectile: projectile.speed = 520.0

		if "speed" in projectile and proj_speed_mult != 1.0:
			projectile.speed = float(projectile.speed) * proj_speed_mult

		if "is_piercing" in projectile and has_piercing:
			projectile.is_piercing = true

		if has_homing_rounds and "is_homing" in projectile:
			projectile.is_homing = true

		if shot_scale != 1.0:
			projectile.scale *= shot_scale

		if "bounces_left" in projectile and has_bouncy_wall:
			projectile.bounces_left = 2

		if "ricochet_left" in projectile and ricochet_stacks > 0:
			projectile.ricochet_left = ricochet_stacks

		if "damage" in projectile:
			var base_dmg: int = weapon_base_damage + bonus_damage
			var raw_dmg: float = (base_dmg * 1.35 if eq_w == "katana" else float(base_dmg)) * dmg_mult
			if berserker_stacks > 0 and max_hp > 0:
				var missing_ratio: float = clampf(1.0 - float(current_hp) / float(max_hp), 0.0, 0.85)
				raw_dmg *= (1.0 + missing_ratio * 0.35 * float(berserker_stacks))
			var rolled_crit: bool = (randf() <= (0.15 + crit_chance))
			if rolled_crit: raw_dmg *= crit_dmg_mult
			projectile.damage = maxi(1, int(raw_dmg))
			if "is_crit" in projectile:
				projectile.is_crit = rolled_crit

		if projectile.has_signal("body_entered"):
			projectile.body_entered.connect(func(hit_b):
				if is_instance_valid(hit_b) and hit_b.is_in_group("enemies"):
					on_projectile_hit(hit_b, projectile.damage, projectile.global_position)
			)

		var parent_node: Node = get_tree().current_scene if (is_inside_tree() and get_tree() and get_tree().current_scene != null) else get_parent()
		if parent_node:
			parent_node.add_child(projectile)
		else:
			projectile.queue_free()
			return
		if dmg_mult >= 1.0:
			if SoundFX.has_method("play_weapon_shoot"):
				SoundFX.play_weapon_shoot(eq_w)
			else:
				SoundFX.play_shoot()

func _on_shoot_timer_timeout() -> void:
	if not is_shooting:
		return

	var target_enemy := current_target if is_instance_valid(current_target) else get_closest_enemy()
	if target_enemy:
		var base_dir := (target_enemy.global_position - global_position).normalized()
		aim_angle = base_dir.angle()
		shot_kick = 1.0
		shot_counter += 1
		var vfx: Node = get_node_or_null("/root/VFXManager")
		if vfx and vfx.has_method("spawn_flash_light"):
			vfx.spawn_flash_light(_get_muzzle_world_pos(base_dir), Global.get_player_accent_color(), 1.25, 0.09)

		if twin_shot_stacks > 0:
			var muz_p := _get_muzzle_world_pos(base_dir)
			var perp := Vector2(-base_dir.y, base_dir.x)
			_spawn_projectile_from(muz_p - perp * 8.5, base_dir, 0.90)
			_spawn_projectile_from(muz_p + perp * 8.5, base_dir, 0.90)
			if twin_shot_stacks >= 2:
				_spawn_projectile(base_dir)
		else:
			_spawn_projectile(base_dir)

		if burst_volley_stacks > 0 and (shot_counter % 4 == 0):
			for b_step in range(1, 1 + burst_volley_stacks):
				get_tree().create_timer(0.08 * float(b_step), false).timeout.connect(func():
					if is_inside_tree() and current_hp > 0:
						_spawn_projectile(base_dir.rotated(randf_range(-0.05, 0.05)))
				)

		if WeaponDB.equipped_weapon_id == "shotgun":
			_spawn_projectile(base_dir.rotated(deg_to_rad(10.0)))
			_spawn_projectile(base_dir.rotated(deg_to_rad(-10.0)))

		if extra_projectiles > 0:
			var step_angle := 12.0
			var start_angle := - (extra_projectiles * step_angle) / 2.0
			for i in range(extra_projectiles):
				var angle := start_angle + (i + 0.5) * step_angle
				if abs(angle) < 0.1:
					angle = 6.0
				_spawn_projectile(base_dir.rotated(deg_to_rad(angle)))

		if has_front_arrow:
			_spawn_projectile(base_dir.rotated(deg_to_rad(6.0)))

		if has_diagonal_arrow:
			_spawn_projectile(base_dir.rotated(deg_to_rad(45.0)))
			_spawn_projectile(base_dir.rotated(deg_to_rad(-45.0)))

		if has_spread_shot:
			_spawn_projectile(base_dir.rotated(deg_to_rad(18.0)))
			_spawn_projectile(base_dir.rotated(deg_to_rad(-18.0)))

		if has_rear_arrow:
			_spawn_projectile(base_dir.rotated(PI))

		if has_side_arrows:
			_spawn_projectile(base_dir.rotated(PI * 0.5))
			_spawn_projectile(base_dir.rotated(-PI * 0.5))
