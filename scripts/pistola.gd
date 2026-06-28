extends Node2D

signal municion_cambiada(balas_actuales, capacidad_cargador)
signal recargando_arma

const BULLET_SCENE = preload("res://player/bullet.tscn")

@export_group("Stats Únicas de la Pistola")
@export var fire_rate := 0.2
@export var bullet_damage := 1
@export var bullet_size := 1.0
@export var capacidad_cargador := 7
@export var tiempo_recarga := 1.2
@export var fuerza_empuje := 100.0
@export var icono_hotbar: Texture2D 

@export_group("Configuración de Barrera de Órbita")
@export var radio_orbita := 70.0       # El radio de la barrera invisible (ajustalo en el Inspector)

@onready var balas_actuales := capacidad_cargador
@onready var timer_disparo = $TimerDisparo
@onready var boquilla = $Boquilla 

var can_shoot := true
var is_reloading := false
var jugador: CharacterBody2D = null 

var laser_activo := false :
	set(value):
		laser_activo = value
		queue_redraw()
var balas_perforantes := false
var modo_disparo := "semi"

func _ready() -> void:
	jugador = get_tree().get_first_node_in_group("player") as CharacterBody2D
	timer_disparo.wait_time = fire_rate
	timer_disparo.timeout.connect(func(): can_shoot = true)
	call_deferred("inicializar_interfaz_en_hud")

func _process(_delta: float) -> void:
	if jugador == null:
		jugador = get_tree().get_first_node_in_group("player") as CharacterBody2D
		return

	# --- BARRERA DE ÓRBITA INFRANQUEABLE ---
	var mi_slot = jugador.slots_hotbar.find(self)
	var direccion_hacia_mouse = jugador.global_position.direction_to(get_global_mouse_position())
	
	if mi_slot == 1:
		direccion_hacia_mouse = direccion_hacia_mouse.rotated(PI / 4)
		
	position = direccion_hacia_mouse * radio_orbita

	# Apuntamos el cañón de la pistola hacia el mouse
	look_at(get_global_mouse_position())
	
	# --- CONTROL DE FLIP VERTICAL ---
	if has_node("Sprite2D") or has_node("AnimatedSprite2D"):
		var sprite = get_node_or_null("Sprite2D") if has_node("Sprite2D") else get_node("AnimatedSprite2D")
		if get_global_mouse_position().x < jugador.global_position.x:
			sprite.flip_v = true
		else:
			sprite.flip_v = false

	if laser_activo:
		queue_redraw()

func inicializar_interfaz_en_hud() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		if hud.has_method("actualizar_icono_hotbar") and icono_hotbar != null:
			hud.actualizar_icono_hotbar(icono_hotbar)
	actualizar_interfaz()

func disparar() -> void:
	if not can_shoot or is_reloading: return
	if balas_actuales <= 0:
		recargar()
		return
		
	can_shoot = false
	timer_disparo.start()
	
	if modo_disparo == "rafaga":
		ejecutar_rafaga()
	else:
		var pos_salida = boquilla.global_position if boquilla else global_position
		ejecutar_un_disparo(pos_salida, global_rotation)

func ejecutar_un_disparo(posicion_salida: Vector2, rotacion_salida: float) -> void:
	if balas_actuales <= 0 or is_reloading: return
	
	balas_actuales -= 1
	municion_cambiada.emit(balas_actuales, capacidad_cargador)
	
	var bullet = BULLET_SCENE.instantiate()
	get_tree().current_scene.add_child(bullet)
	
	bullet.global_position = posicion_salida
	bullet.rotation = rotacion_salida
	bullet.direction = Vector2.RIGHT.rotated(rotacion_salida)
	
	if bullet.has_method("configurar_bala"):
		bullet.configurar_bala(bullet_damage, bullet_size)
	if "perfora_enemigos" in bullet:
		bullet.perfora_enemigos = balas_perforantes
		
	if jugador != null:
		jugador.velocity += -Vector2.RIGHT.rotated(rotacion_salida) * fuerza_empuje

func ejecutar_rafaga() -> void:
	var pos_fija = boquilla.global_position if boquilla else global_position
	var rot_fija = global_rotation
	for i in range(3):
		if balas_actuales <= 0: break
		ejecutar_un_disparo(pos_fija, rot_fija)
		await get_tree().create_timer(0.06).timeout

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
		var punto_inicio = boquilla.position if boquilla else Vector2.ZERO
		var punto_destino = to_local(get_global_mouse_position())
		draw_line(punto_inicio, punto_destino, Color(1, 0, 0, 0.5), 1.5)
