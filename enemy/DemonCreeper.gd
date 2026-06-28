extends CharacterBody2D

# Señal obligatoria para que el sistema de oleadas sepa que se eliminó
signal enemigo_murio

@export_group("Estadisticas Creeper")
@export var speed_persecucion := 470.0 
@export var max_health := 5
@export var explosion_damage := 3
@export var radio_explosion := 200.0  # Rango del daño en área al estallar
@export var tiempo_detonacion := 0.3  # El medio segundo donde se congela e infla
@export var factor_inclinacion := 0.7

const Blood_scene = preload("res://enemy/Blood.tscn")

var coin_scene = preload("res://moneda.tscn")
var xp_scene = preload("res://xp.tscn")

@onready var agent: NavigationAgent2D = $NavigationAgent2D	
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var player: CharacterBody2D = null
var health: int
var is_dead := false
var ya_exploto := false
var cargando_explosion := false
var velocidad_actual := 0.0

func _ready() -> void:
	add_to_group("enemy") 
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	health = max_health
	velocidad_actual = speed_persecucion

func _physics_process(delta: float) -> void:
	if player == null or is_dead:
		return
		
	# Si NO está explotando, persigue al jugador
	if not cargando_explosion:
		agent.target_position = player.global_position
		var next_position: Vector2 = agent.get_next_path_position()
		var direction := global_position.direction_to(next_position)
		
		velocity.x = direction.x * velocidad_actual
		velocity.y = direction.y * velocidad_actual * factor_inclinacion
		
		if velocity.length() > 0.0:
			look_at(player.global_position)
	else:
		# Si ya tocó el rango del jugador, se clava el freno de mano
		velocity = Vector2.ZERO
		
		# EFECTO VISUAL: Parpadeo rojo furioso y se infla
		modulate = Color(1, 0.1, 0.1).lerp(Color.WHITE, sin(Time.get_ticks_msec() * 0.06))
		scale = scale.lerp(Vector2.ONE * 1.5, 5.0 * delta)
	
	move_and_slide()

func take_damage(amount: int) -> void:
	if is_dead: 
		return
		
	health -= amount
	if health <= 0: 
		die()

func die() -> void: 
	if is_dead: return
	is_dead = true
	velocity = Vector2.ZERO

	if randf() < 0.5:
		spawn_coin()

	spawn_Blood()
	spawn_xp()
	enemigo_murio.emit()
	queue_free()

func iniciar_secuencia_explosion() -> void:
	if cargando_explosion or ya_exploto: return
	cargando_explosion = true
	
	# Forzamos velocidad cero para congelarlo
	velocidad_actual = 0.0
	
	# MEDIO SEGUNDO DE GRACIA: El jugador tiene este tiempo exacto para alejarse
	await get_tree().create_timer(tiempo_detonacion).timeout 
	
	if is_dead or ya_exploto: return 
	ya_exploto = true
	is_dead = true
	
	# DAÑO EN ÁREA REAL: Medimos la distancia matemática entre el creeper y el player
	if player != null and global_position.distance_to(player.global_position) < radio_explosion:
		if player.has_method("take_damage"):
			player.take_damage(explosion_damage)
			
	spawn_Blood()
	spawn_xp()
	enemigo_murio.emit()
	queue_free()

# =================================================================
# COMPROBACIÓN DE SEÑALES (Asegurate de que estén conectadas en el editor)
# =================================================================
func _on_zona_ataque_body_entered(body: Node2D) -> void:
	if is_dead or cargando_explosion: return
	
	if body.is_in_group("player"):
		iniciar_secuencia_explosion()

func _on_zona_ataque_body_exited(_body: Node2D) -> void:
	pass 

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
	Blood.scale = Vector2.ONE * randf_range(1.6, 2.2) 

func spawn_coin():
	var coin = coin_scene.instantiate()
	get_tree().current_scene.call_deferred("add_child", coin)
	coin.global_position = global_position
	
func spawn_xp():
	var xp = xp_scene.instantiate()
	get_tree().current_scene.call_deferred("add_child", xp)
	xp.global_position = global_position
