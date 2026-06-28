extends CharacterBody2D

# Señal obligatoria para el sistema de oleadas
signal enemigo_murio

@export_group("Estadisticas Tanque")
@export var speed := 180.0          # Bastante lento para que puedas torearlo
@export var max_health := 35        # ¡Mucha vida! Un verdadero dolor de cabeza
@export var damage := 2             # Si te toca, te saca el doble de vida
@export var attack_cooldown := 1.0  # Ataca más lento
@export var factor_inclinacion := 0.7

const Blood_scene = preload("res://enemy/Blood.tscn")


@onready var agent = $NavigationAgent2D	
@onready var collision_shape = $CollisionShape2D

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
	
func _physics_process(delta: float) -> void:
	if player == null or is_dead:
		return
		
	agent.target_position = player.global_position
	
	var next_position: Vector2 = agent.get_next_path_position()
	var direction := global_position.direction_to(next_position)
	
	# PERSPECTIVA: Movimiento inclinado igual al del jugador
	velocity.x = direction.x * speed
	velocity.y = direction.y * speed * factor_inclinacion
	move_and_slide()
	
	if velocity.length() > 0.0:
		look_at(player.global_position)
		
	if target_in_range:
		attack_timer += delta
		if attack_timer >= attack_cooldown:
			atacar_objetivo()

func take_damage(amount: int) -> void:
	if is_dead: 
		return
		
	health -= amount
	
	# Mini truco visual: Podrías hacer que el tanque parpadee o se ponga rojo aquí
	
	if health <= 0: 
		die()
	
func atacar_objetivo() -> void:
	if target_in_range and target_in_range.has_method("take_damage"):
		target_in_range.take_damage(damage)
		attack_timer = 0.0 

func die() -> void: 
	if is_dead: return
	is_dead = true
	velocity = Vector2.ZERO
	target_in_range = null

	# RECOMPENSA GRANDE: El tanque tira entre 3 y 5 monedas sí o sí por el esfuerzo
	var cantidad_monedas := randi_range(3, 5)
	for i in range(cantidad_monedas):
		spawn_coin()

	spawn_Blood()
	spawn_xp()
	
	hide()
	collision_shape.set_deferred("disabled", true)
	
	# Le avisa al spawner y se borra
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
	# Sangre gigante proporcional a su tamaño
	Blood.scale = Vector2.ONE * randf_range(1.8, 2.5) 
	
func spawn_coin():
	var coin = coin_scene.instantiate()
	get_tree().current_scene.call_deferred("add_child", coin)
	# Les damos un pequeño desfase aleatorio para que no caigan todas exactamente en el mismo pixel
	var offset := Vector2(randf_range(-20, 20), randf_range(-20, 20))
	coin.global_position = global_position + offset
	
func spawn_xp():
	var xp = xp_scene.instantiate()
	get_tree().current_scene.call_deferred("add_child", xp)
	xp.global_position = global_position
