extends Area2D

@export_group("Mecánica de Imán")
@export var radio_atraccion := 150.0   # Distancia en píxeles para que empiece a seguirte
@export var velocidad_atractiva := 450.0 # Qué tan rápido vuela hacia el jugador

var jugador: CharacterBody2D = null
var siendo_atraida := false

func _ready() -> void:
	# Buscamos al jugador en el mapa al aparecer
	jugador = get_tree().get_first_node_in_group("player") as CharacterBody2D

func _physics_process(delta: float) -> void:
	if jugador == null or jugador.is_dead:
		return
		
	# Si ya se activó el imán, vuela directo al jugador sin mirar atrás
	if siendo_atraida:
		var direccion = global_position.direction_to(jugador.global_position)
		global_position += direccion * velocidad_atractiva * delta
	else:
		# Si aún no se activó, medimos la distancia para ver si el jugador se acercó lo suficiente
		var distancia = global_position.distance_to(jugador.global_position)
		if distancia <= radio_atraccion:
			siendo_atraida = true

func _on_body_entered(body: Node2D) -> void:	
	if body.is_in_group("player"):
		print("moneda recogida")
		body.add_coin(1)
		
		# Desactivamos el área para evitar que intente recogerse dos veces 
		# en el mismo frame justo antes de desaparecer
		set_deferred("monitoring", false) 
		
		queue_free()
