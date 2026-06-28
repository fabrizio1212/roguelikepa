extends Node2D

signal municion_cambiada(balas_actuales, capacidad_cargador)
signal recargando_arma

const BULLET_SCENE = preload("res://player/bullet.tscn")

@export_group("Stats Únicas de la Escopeta")
@export var fire_rate := 0.6          # Más lenta que la pistola
@export var bullet_damage := 1
@export var bullet_size := 0.9        # Perdigones un toque más chicos
@export var capacidad_cargador := 4   # Menos cartuchos
@export var tiempo_recarga := 1.8
@export var fuerza_empuje := 250.0    # ¡Mucho más retroceso!
@export var icono_hotbar: Texture2D

# Configuración del abanico de la escopeta
@export var cantidad_perdigones := 5
@export var apertura_angulo := 25.0   # En grados, qué tanto se abren las balas

@onready var balas_actuales := capacidad_cargador
@onready var timer_disparo = $Timer

var can_shoot := true
var is_reloading := false

var laser_activo := false :
	set(value):
		laser_activo = value
		queue_redraw()
var balas_perforantes := false
var modo_disparo := "semi"

func _ready() -> void:
	timer_disparo.wait_time = fire_rate
	timer_disparo.timeout.connect(func(): can_shoot = true)
	call_deferred("inicializar_interfaz_en_hud")

func _process(_delta: float) -> void:
	look_at(get_global_mouse_position())
	if laser_activo:
		queue_redraw()

func inicializar_interfaz_en_hud() -> void:
	actualizar_interfaz()

func disparar() -> void:
	# REFUERZO DE APUNTADO: Forzamos la rotación física hacia el ratón en este instante exacto
	look_at(get_global_mouse_position())
	
	if not can_shoot or is_reloading: return
	if balas_actuales <= 0:
		recargar()
		return
		
	can_shoot = false
	timer_disparo.start()
	
	# Disparo en abanico (Múltiples perdigones a la vez)
	ejecutar_perdigonazo()

func ejecutar_perdigonazo() -> void:
	balas_actuales -= 1
	municion_cambiada.emit(balas_actuales, capacidad_cargador)
	
	var angulo_total_rad = deg_to_rad(apertura_angulo)
	var paso_angulo = angulo_total_rad / (cantidad_perdigones - 1)
	var angulo_inicial = global_rotation - (angulo_total_rad / 2.0)
	
	for i in range(cantidad_perdigones):
		var angulo_perdigon = angulo_inicial + (paso_angulo * i)
		
		var bullet = BULLET_SCENE.instantiate()
		get_tree().current_scene.add_child(bullet)
		
		bullet.global_position = global_position
		bullet.global_rotation = angulo_perdigon
		
		if "direction" in bullet:
			bullet.direction = Vector2.RIGHT.rotated(angulo_perdigon)
		elif "direccion" in bullet:
			bullet.direccion = Vector2.RIGHT.rotated(angulo_perdigon)
		
		if bullet.has_method("configurar_bala"):
			bullet.configurar_bala(bullet_damage, bullet_size)
		if "perfora_enemigos" in bullet:
			bullet.perfora_enemigos = balas_perforantes
			
	var dueno = get_parent().get_parent() 
	if dueno is CharacterBody2D:
		dueno.velocity += -Vector2.RIGHT.rotated(global_rotation) * fuerza_empuje

func recargar() -> void:
	if is_reloading or balas_actuales == capacidad_cargador: return
	is_reloading = true
	recargando_arma.emit()
	
	await get_tree().create_timer(tiempo_recarga).timeout
	
	balas_actuales = capacidad_cargador
	is_reloading = false
	municion_cambiada.emit(balas_actuales, capacidad_cargador)

func actualizar_interfaz() -> void:
	municion_cambiada.emit(balas_actuales, capacidad_cargador)

func actualizar_propiedades_timer() -> void:
	if timer_disparo != null:
		timer_disparo.wait_time = fire_rate

func _draw() -> void:
	if laser_activo:
		var punto_destino = to_local(get_global_mouse_position())
		draw_line(Vector2.ZERO, punto_destino, Color(1, 0, 0, 0.5), 1.5)
