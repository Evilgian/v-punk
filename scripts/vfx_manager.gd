extends Node

var _hitstop_active: bool = false
var _add_mat: CanvasItemMaterial = null

func _get_additive_material() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat

func trigger_hitstop(duration: float = 0.028) -> void:
	if _hitstop_active or Engine.time_scale < 0.9:
		return
	_hitstop_active = true
	Engine.time_scale = 0.14
	await get_tree().create_timer(duration, true, false, true).timeout
	if Engine.time_scale < 0.5:
		Engine.time_scale = 1.0
	_hitstop_active = false

func spawn_flash_light(global_pos: Vector2, color: Color, scale_mult: float = 1.6, duration: float = 0.18) -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	var light := PointLight2D.new()
	light.global_position = global_pos
	light.texture = CyberTheme.get_radial_light_texture()
	light.texture_scale = scale_mult
	light.color = color
	light.energy = 1.35
	light.blend_mode = Light2D.BLEND_MODE_ADD
	scene.add_child(light)
	var tw := light.create_tween()
	tw.tween_property(light, "energy", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(light.queue_free)

func spawn_room_transition(accent_color: Color = CyberTheme.COL_CYAN) -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	var layer := CanvasLayer.new()
	layer.layer = 95
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.02, 0.03, 0.07, 0.0)
	layer.add_child(rect)

	var scan_bar := ColorRect.new()
	scan_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scan_bar.color = CyberTheme.hdr(accent_color, 1.8)
	scan_bar.size = Vector2(760, 8)
	scan_bar.position = Vector2(-20, -20)
	layer.add_child(scan_bar)

	scene.add_child(layer)
	var tw := layer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(rect, "color:a", 0.78, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(scan_bar, "position:y", 1320.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_property(rect, "color:a", 0.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(layer.queue_free)

func spawn_floating_damage(global_pos: Vector2, amount: int, is_crit: bool = false) -> void:
	var scene := get_tree().current_scene
	if not scene: return

	var lbl := Label.new()
	lbl.text = ("★ " + str(amount) + "!") if is_crit else str(amount)
	lbl.global_position = global_pos + Vector2(randf_range(-18, 18), randf_range(-20, -8))
	lbl.z_index = 20
	var f_bold := CyberTheme.get_cyber_font(true)
	if f_bold:
		lbl.add_theme_font_override("font", f_bold)

	if is_crit:
		lbl.add_theme_font_size_override("font_size", 24)
		lbl.add_theme_color_override("font_color", CyberTheme.hdr(CyberTheme.COL_YELLOW, 1.35))
		lbl.add_theme_color_override("font_outline_color", Color(0.22, 0.02, 0.06, 0.98))
		lbl.add_theme_constant_override("outline_size", 4)
		trigger_hitstop(0.022)
	else:
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.10, 0.96))
		lbl.add_theme_constant_override("outline_size", 3)

	scene.add_child(lbl)

	lbl.scale = Vector2(0.55, 0.55)
	lbl.pivot_offset = Vector2(24, 12)
	var tw := scene.create_tween().set_parallel(true)
	tw.tween_property(lbl, "global_position", lbl.global_position + Vector2(0, -46), 0.56).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2(1.26 if is_crit else 1.0, 1.26 if is_crit else 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.56).set_delay(0.18)
	tw.chain().tween_callback(lbl.queue_free)

func spawn_floating_text(global_pos: Vector2, text_str: String, col: Color = Color(1.0, 0.88, 0.15, 1.0)) -> void:
	var scene := get_tree().current_scene
	if not scene: return

	var lbl := Label.new()
	lbl.text = text_str
	var f_bold := CyberTheme.get_cyber_font(true)
	if f_bold:
		lbl.add_theme_font_override("font", f_bold)
	var clamped_x: float = clampf(global_pos.x - 110.0, 24.0, 480.0)
	lbl.global_position = Vector2(clamped_x, maxf(90.0, global_pos.y - 28.0))
	lbl.custom_minimum_size = Vector2(220, 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.z_index = 25
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.12, 0.98))
	lbl.add_theme_constant_override("outline_size", 4)
	scene.add_child(lbl)

	var tw := scene.create_tween().set_parallel(true)
	tw.tween_property(lbl, "global_position", lbl.global_position + Vector2(0, -52), 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.05).set_delay(0.45)
	tw.chain().tween_callback(lbl.queue_free)

func flash_hit(node: CanvasItem) -> void:
	if not is_instance_valid(node): return
	var orig_mod: Color = node.get_meta("base_modulate", Color.WHITE)
	node.modulate = Color(2.8, 2.8, 3.2, 1.0)
	await get_tree().create_timer(0.065).timeout
	if is_instance_valid(node):
		node.modulate = orig_mod

func spawn_burst(global_pos: Vector2, color: Color = Color(0, 0.94, 1, 1)) -> void:
	var scene := get_tree().current_scene
	if not scene: return

	var particles := CPUParticles2D.new()
	particles.global_position = global_pos
	particles.z_index = 16
	particles.texture = CyberTheme.get_glow_dot_texture()
	particles.material = _get_additive_material()
	particles.emitting = true
	particles.one_shot = true
	particles.amount = 18
	particles.lifetime = 0.42
	particles.explosiveness = 0.92
	particles.direction = Vector2.ZERO
	particles.spread = 180.0
	particles.gravity = Vector2.ZERO
	particles.damping_min = 120.0
	particles.damping_max = 220.0
	particles.initial_velocity_min = 75.0
	particles.initial_velocity_max = 185.0
	particles.scale_amount_min = 0.28
	particles.scale_amount_max = 0.65
	particles.color = CyberTheme.hdr(color, 1.75)

	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.4, 1.4, 1.4, 1.0),
		Color(1.0, 1.0, 1.0, 0.85),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	particles.color_ramp = ramp

	scene.add_child(particles)
	await get_tree().create_timer(0.50).timeout
	if is_instance_valid(particles):
		particles.queue_free()

func spawn_explosion(global_pos: Vector2, color: Color = Color(1.0, 0.35, 0.1, 1.0)) -> void:
	var scene := get_tree().current_scene
	if not scene: return

	spawn_burst(global_pos, color)
	spawn_flash_light(global_pos, color, 2.6, 0.24)

	var ring := Node2D.new()
	ring.global_position = global_pos
	ring.z_index = 15
	ring.material = _get_additive_material()
	ring.set_meta("ring_radius", 8.0)
	ring.set_meta("ring_alpha", 0.95)
	ring.set_meta("ring_color", color)
	ring.draw.connect(func():
		var r: float = float(ring.get_meta("ring_radius", 10.0))
		var a: float = float(ring.get_meta("ring_alpha", 0.5))
		var c: Color = ring.get_meta("ring_color", color)
		var hdr_c := CyberTheme.hdr(c, 1.65)
		ring.draw_circle(Vector2.ZERO, r * 0.72, Color(hdr_c.r, hdr_c.g, hdr_c.b, a * 0.26))
		ring.draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(1.8, 1.65, 1.15, a), 4.2)
		ring.draw_arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 32, Color(hdr_c.r, hdr_c.g, hdr_c.b, a * 0.85), 2.4)
	)
	scene.add_child(ring)

	var tw := scene.create_tween()
	tw.tween_method(func(val: float):
		if is_instance_valid(ring):
			ring.set_meta("ring_radius", lerpf(10.0, 68.0, val))
			ring.set_meta("ring_alpha", lerpf(0.95, 0.0, val))
			ring.queue_redraw()
	, 0.0, 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if is_instance_valid(ring):
			ring.queue_free()
	)
