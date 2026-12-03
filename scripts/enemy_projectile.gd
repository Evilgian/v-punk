extends Area2D

@export var speed: float = 465.0
@export var damage: int = 8
var direction: Vector2 = Vector2.ZERO

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D

func _ready() -> void:
	add_to_group("projectiles")
	if sprite:
		sprite.visible = false
	body_entered.connect(_on_body_entered)

func _draw() -> void:
	# Ombra ellittica 2.5D a terra (sotto la sfera al plasma in volo -> vera altezza 3D!)
	var ground_offset := Vector2(0, 18).rotated(-rotation)
	draw_circle(ground_offset, 6.5, Color(0, 0, 0, 0.36))

	# Sfera bullet-hell ad altissima leggibilità (contorno scuro netto + alone HDR cremisi + nucleo bianco!)
	var back_dir := (-direction.normalized()).rotated(-rotation) if direction.length() > 0.01 else Vector2.LEFT
	draw_line(back_dir * 22.0, Vector2.ZERO, Color(1.85, 0.16, 0.36, 0.46), 8.5)
	draw_circle(Vector2.ZERO, 14.5, Color(1.75, 0.12, 0.32, 0.32))
	draw_circle(Vector2.ZERO, 10.2, Color(0.06, 0.02, 0.08, 0.95))
	draw_circle(Vector2.ZERO, 8.2, Color(1.95, 0.18, 0.35, 0.98))
	draw_arc(Vector2.ZERO, 8.4, 0.0, TAU, 18, Color(2.1, 0.72, 0.30, 0.96), 1.8)
	draw_circle(Vector2.ZERO, 4.4, Color(2.2, 2.15, 2.0, 1.0))

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if not is_instance_valid(body): return
	if body.is_in_group("enemies"):
		return

	if body.is_in_group("obstacles") or body.is_in_group("walls") or body is StaticBody2D:
		queue_free()
		return

	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage)
		queue_free()
	elif not body.is_in_group("player"):
		queue_free()

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
