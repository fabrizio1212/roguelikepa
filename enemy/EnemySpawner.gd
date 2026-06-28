extends Node2D

@export_group("Escenas de Enemigos")
@export var enemigo_comun: PackedScene = preload("res://enemy/Demon.tscn")
@export var enemigo_kamikaze: PackedScene = preload("res://enemy/DemonCreeper.tscn")
@export var enemigo_tanque: PackedScene = preload("res://enemy/DemonTank.tscn")

@export_group("Configuracion del Sistema")
# Cantidad TOTAL de enemigos que saldrán en cada horda. Podés agregar más números al array desde el Inspector.
@export var total_enemigos_por_oleada: Array[int] = [6, 12, 20, 30, 45]
@export var tiempo_entre_oleadas := 5.0
@export var tiempo_entre_spawns := 0.8 # Ritmo en segundos al que brotan los bichos

@export_group("Límites de Spawn")
@export var distancia_minima := 750.0  # Evita que te aparezcan en la cara
@export var distancia_maxima := 1250.0 # Evita que aparezcan tan lejos que no te encuentren

@onready var spawn_timer: Timer = $Timer

var player: CharacterBody2D = null
var oleada_actual := 0
var enemigos_por_spawnear := 0
var enemigos_vivos := 0

func _ready() -> void:
	buscar_jugador()
	spawn_timer.wait_time = tiempo_entre_spawns
	spawn_timer.stop()
	
	# 3 segundos de paz absoluta para que el jugador se acomode al iniciar la partida
	await get_tree().create_timer(3.0).timeout
	iniciar_oleada()

func buscar_jugador() -> void:
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player == null:
		for nodo in get_tree().current_scene.get_children():
			if nodo is CharacterBody2D and "Player" in nodo.name:
				player = nodo
				break

func iniciar_oleada() -> void:
	# Si pasaste el límite del tamaño del Array, ganaste
	if oleada_actual >= total_enemigos_por_oleada.size():
		print("--- ¡VICTORIA TOTAL! Sobreviviste a todas las hordas ---")
		return
		
	enemigos_por_spawnear = total_enemigos_por_oleada[oleada_actual]
	enemigos_vivos = 0
	print("=== INICIANDO OLEADA ", oleada_actual + 1, " | Total enemigos: ", enemigos_por_spawnear, " ===")
	
	# Encendemos el reloj para que empiecen a brotar
	spawn_timer.start()

func _on_timer_timeout() -> void:
	if player == null:
		buscar_jugador()
		return

	if enemigos_por_spawnear > 0:
		elegir_y_spawnear()
		enemigos_por_spawnear -= 1
	else:
		# Ya salieron todos los de esta oleada, apagamos el reloj hasta la próxima
		spawn_timer.stop()

func elegir_y_spawnear() -> void:
	# Por defecto, asumimos que va a salir el bicho común
	var escena_elegida: PackedScene = enemigo_comun
	
	# SISTEMA DE PROBABILIDADES DINÁMICAS SEGÚN LA OLEADA
	var dado := randf() # Tira un número aleatorio entre 0.0 y 1.0
	
	if oleada_actual == 1: # --- OLEADA 2 ---
		if dado < 0.25: # 25% de probabilidad de Kamikaze, 75% Común
			escena_elegida = enemigo_kamikaze
			
	elif oleada_actual == 2: # --- OLEADA 3 ---
		if dado < 0.20:    # 20% Tanque
			escena_elegida = enemigo_tanque
		elif dado < 0.45:  # 25% Kamikaze (0.45 - 0.20 = 0.25)
			escena_elegida = enemigo_kamikaze
			
	elif oleada_actual >= 3: # --- OLEADA 4 EN ADELANTE ---
		if dado < 0.30:    # 30% Tanques
			escena_elegida = enemigo_tanque
		elif dado < 0.65:  # 35% Kamikazes
			escena_elegida = enemigo_kamikaze
		# El 35% restante se mantiene como enemigo común

	# Salvavidas por si te olvidaste de asignar alguna escena en el Inspector
	if escena_elegida == null: 
		escena_elegida = enemigo_comun
	if escena_elegida == null: return

	# Calculamos el punto de spawn exacto en el anillo alrededor del jugador
	var angulo := randf() * TAU 
	var distancia_random := randf_range(distancia_minima, distancia_maxima)
	var offset := Vector2(cos(angulo), sin(angulo)) * distancia_random
	var spawn_pos: Vector2 = player.global_position + offset
		
	var enemy = escena_elegida.instantiate()
	enemy.global_position = spawn_pos
	
	# CONEXIÓN UNIVERSAL: Enganchamos la muerte del bicho al contador de este spawner
	enemy.enemigo_murio.connect(_on_enemigo_eliminado)
	
	get_tree().current_scene.add_child(enemy)
	enemigos_vivos += 1
	
	# Forzamos a la IA a buscarte al instante
	var agent = enemy.get_node_or_null("NavigationAgent2D")
	if agent != null:
		agent.target_position = player.global_position

func _on_enemigo_eliminado() -> void:
	enemigos_vivos -= 1
	print("Bicho eliminado. Vivos en mapa: ", enemigos_vivos, " | Por salir: ", enemigos_por_spawnear)
	
	# Si ya no quedan monstruos vivos y el spawner cerró el grifo en esta ronda...
	if enemigos_vivos <= 0 and enemigos_por_spawnear <= 0:
		print("¡Oleada ", oleada_actual + 1, " COMPLETADA!")
		oleada_actual += 1
		
		# Damos unos segundos de respiro para respirar y juntar oro antes de la horda que sigue
		await get_tree().create_timer(tiempo_entre_oleadas).timeout
		iniciar_oleada()
