extends Node2D

const BULLET_SCENE = preload("res://player/bullet.tscn")

@export var fire_rate := 0.25
@export var bullet_damage := 1
@export var bullet_size := 1.0

@export_group("Retroceso Físico")
@export var fuerza_empuje := 300.0 # Qué tan fuerte empuja al jugador hacia atrás

@onready var timer_disparo = $TimerDisparo

var can_shoot := true

func _ready() -> void:
	timer_disparo.wait_time = fire_rate
	timer_disparo.timeout.connect(func(): can_shoot = true)

func disparar(posicion_salida: Vector2, rotacion_salida: float) -> void:
	if not can_shoot:
		return
		
	can_shoot = false
	timer_disparo.start()
	
	# 1. Instanciar la bala en la posición del jugador
	var bullet = BULLET_SCENE.instantiate()
	get_tree().current_scene.add_child(bullet)
	
	bullet.global_position = posicion_salida
	bullet.rotation = rotacion_salida
	bullet.direction = Vector2.RIGHT.rotated(rotacion_salida)
	
	if bullet.has_method("configurar_bala"):
		bullet.configurar_bala(bullet_damage, bullet_size)
		
	# 2. Retroceso: Empujar al jugador en la dirección opuesta a la que está mirando
	var jugador = get_parent()
	if jugador is CharacterBody2D:
		var direccion_opuesta = -Vector2.RIGHT.rotated(rotacion_salida)
		jugador.velocity += direccion_opuesta * fuerza_empuje
