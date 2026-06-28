extends Node

# Precargamos la escena de la caja de armas que creamos antes
const CAJA_ARMAS_ESCENA = preload("res://caja_armas.tscn")

# Configuración de probabilidades (Valores de 0.0 a 1.0)
var CHANCE_DROP_ENEMIGO := 0.02 # 2% de probabilidad al matar un enemigo

func _ready() -> void:
	# Añadimos este nodo a un grupo para que los enemigos lo encuentren fácil
	add_to_group("manejador_objetos")
	
	# Creamos un Timer dinámico para que spawnee cajas de forma random en la partida
	var timer_random = Timer.new()
	timer_random.wait_time = 30.0 # Cada 30 segundos aparece una caja en el mapa
	timer_random.autostart = true
	timer_random.timeout.connect(_on_timer_spawn_random_timeout)
	add_child(timer_random)

# --- 1. FUNCIÓN PARA EL LOOT DE LOS ENEMIGOS ---
func revisar_drop_enemigo(posicion_enemigo: Vector2) -> void:
	var ran = randf() # Genera un número decimal aleatorio entre 0.0 y 1.0
	if ran <= CHANCE_DROP_ENEMIGO:
		instanciar_caja(posicion_enemigo)

# --- 2. FUNCIÓN PARA EL SPAWN TEMPORAL RANDOM ---
func _on_timer_spawn_random_timeout() -> void:
	var jugador = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if jugador == null or jugador.is_dead: return
	
	# Generamos una posición aleatoria en un radio alrededor del jugador
	# Para que no le caiga encima, le damos un rango de entre 300 y 700 píxeles de distancia
	var angulo_aleatorio = randf() * TAU
	var distancia_aleatoria = randf_range(300.0, 700.0)
	var posicion_spawn = jugador.global_position + Vector2.RIGHT.rotated(angulo_aleatorio) * distancia_aleatoria
	
	instanciar_caja(posicion_spawn)

# --- FUNCIÓN AUXILIAR PARA CREAR LA CAJA EN LA ESCENA ---
func instanciar_caja(posicion: Vector2) -> void:
	var caja_instancia = CAJA_ARMAS_ESCENA.instantiate()
	caja_instancia.global_position = posicion
	
	# La agregamos a la escena principal para que no se mueva con el jugador
	get_tree().current_scene.add_child(caja_instancia)
