extends CharacterBody2D

# Señal obligatoria para que el sistema de oleadas sepa que se eliminó
signal enemigo_murio

@export_group("Estadisticas Base")
@export var speed := 200.0
@export var max_health := 3
@export var damage := 1
@export var attack_cooldown := 1.0
@export var factor_inclinacion := 0.7 # Sincronizado con la cámara inclinada

const Blood_scene = preload("res://enemy/Blood.tscn")

@onready var agent = $NavigationAgent2D
@onready var collision_shape = $CollisionShape2D
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var player: CharacterBody2D = null
var health: int
var is_dead := false
var target_in_range: CharacterBody2D = null
var attack_timer := 0.0
var coin_scene = preload("res://moneda.tscn")
var xp_scene = preload("res://xp.tscn")

func _ready() -> void:
	add_to_group("enemy")
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	health = max_health
	
	# --- NUEVO: SEGURIDAD ---
	# Nos aseguramos de que empiece a reproducir la animación desde el segundo uno
	if animated_sprite.sprite_frames.has_animation("walk"):
		animated_sprite.play("walk")

func _physics_process(delta: float) -> void:
	if player == null or is_dead:
		return

	agent.target_position = player.global_position

	var next_position: Vector2 = agent.get_next_path_position()
	var direction := global_position.direction_to(next_position)

	# PERSPECTIVA: Movimiento inclinado igual al del jugador y los otros enemigos
	velocity.x = direction.x * speed
	velocity.y = direction.y * speed * factor_inclinacion

	# --- CONTROL DE FLIP HORIZONTAL (IZQUIERDA/DERECHA) ---
	# Esto es independiente de la animación. Si se mueve a la izquierda (velocity.x < 0), flip_h es true.
	if velocity.x != 0:
		animated_sprite.flip_h = (velocity.x > 0)

	# --- CONTROL DE REPRODUCCIÓN DE ANIMACIÓN ---
	# Dado que solo tiene "walk", forzamos que SIEMPRE se esté reproduciendo.
	# Si por alguna razón se detuvo (por ejemplo, al recibir daño), la volvemos a poner.
	if animated_sprite.animation != "walk":
		animated_sprite.play("walk")

	# Opcional: Ajusta la velocidad de los frames según la velocidad real del enemigo
	# Si prefieres una velocidad fija, comenta la siguiente línea o bórrala.
	# animated_sprite.speed_scale = velocity.length() / speed

	move_and_slide()

	if target_in_range:
		attack_timer += delta
		if attack_timer >= attack_cooldown:
			atacar_objetivo()

func take_damage(amount: int) -> void:
	if is_dead:
		return

	health -= amount

	if health <= 0:
		die()

func atacar_objetivo() -> void:
	if target_in_range and target_in_range.has_method("take_damage"):
		target_in_range.take_damage(damage)
		attack_timer = 0.0

func die() -> void:
	if is_dead:
		return

	is_dead = true
	velocity = Vector2.ZERO
	target_in_range = null

	if randf() < 0.5:
		spawn_coin()

	spawn_Blood()
	spawn_xp()

	# --- NUEVO: LLAMADA AL MANEJADOR DE OBJETOS PARA EL DROP ---
	var manejador_objetos = get_tree().get_first_node_in_group("manejador_objetos")
	if manejador_objetos != null:
		manejador_objetos.revisar_drop_enemigo(global_position)

	hide()
	collision_shape.set_deferred("disabled", true)

	# AVISO CLAVE: Le avisa a las hordas que murió y se elimina de la memoria
	enemigo_murio.emit()
	queue_free()

func _on_zona_ataque_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		target_in_range = body as CharacterBody2D
		if attack_timer >= attack_cooldown:
			atacar_objetivo()

func _on_zona_ataque_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		target_in_range = null

func spawn_Blood():
	var Blood = Blood_scene.instantiate()

	if Blood.has_method("set_collision_layer"):
		Blood.collision_layer = 0
		Blood.collision_mask = 0

	for child in Blood.get_children():
		if child is CollisionShape2D or child is CollisionPolygon2D:
			child.queue_free()

	get_tree().current_scene.add_child(Blood)
	Blood.global_position = global_position
	Blood.rotation = randf() * TAU
	Blood.scale = Vector2.ONE * randf_range(0.8, 1.3)

func spawn_coin():
	var coin = coin_scene.instantiate()
	get_tree().current_scene.call_deferred("add_child", coin)
	coin.global_position = global_position

func spawn_xp():
	var xp = xp_scene.instantiate()
	get_tree().current_scene.call_deferred("add_child", xp)
	xp.global_position = global_position
