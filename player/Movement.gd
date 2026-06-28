extends CharacterBody2D

signal jugador_murio
signal vida_cambiada(vida_actual: int, vida_maxima: int)
signal xp_changed(current: int, required: int, level: int)

@export_group("Movimiento Base")
@export var speed := 350.0
@export_range(0.0, 1.0) var factor_inclinacion := 0.7 

@export_group("Mecanica de Dash")
@export var dash_speed := 1300.0
@export var dash_duration := 0.15
@export var dash_cooldown := 3.0

@export_group("Sistema de Salud")
@export var max_health := 5
@onready var current_health := max_health

@export_group("Sistema de Experiencia")
@export var current_level := 1
@export var current_xp := 0
@export var base_xp_required := 100

@export_group("Mecánica de Apuntado (Zoom)")
@export var zoom_normal := Vector2(1.5, 1.5)
@export var zoom_apuntando := Vector2(0.7, 0.7)
@export var velocidad_zoom := 5.0

# --- CONFIGURACIÓN DE ARMAS REUTILIZABLES ---
const PISTOLA_ESCENA = preload("res://pistola.tscn") 

@onready var camara = $Camera2D
@onready var mano = $Mano 
@onready var anim_sprite = $AnimatedSprite2D # Vinculado al nuevo nodo

# --- NUEVA HOTBAR DUAL (0: Clic Izquierdo, 1: Clic Derecho) ---
var slots_hotbar: Array[Node2D] = [null, null]

var is_dashing := false
var dash_timer := 0.0
var dash_direction := Vector2.RIGHT
var can_dash := true
var is_dead := false
var coins := 0
var dash_cooldown_timer := 0.0

var tiene_habilidad_apuntado := false 

var lista_mejoras_db := {
	"speed": {"titulo": "Vel. +40", "desc": ""},
	"dash": {"titulo": "Dash -0.4s", "desc": ""},
	"health": {"titulo": "Vida +1", "desc": ""},
	"cadencia": {"titulo": "Cadencia +25%", "desc": ""},
	"cargador": {"titulo": "Balas +4", "desc": ""},
	"desbloquear_apuntado": {"titulo": "Mira Laser", "desc": ""},
	"balas_perforantes": {"titulo": "Bala AP", "desc": ""},
	"modo_rafaga": {"titulo": "Rafaga x3", "desc": ""}
}

func _ready() -> void:
	add_to_group("player")
	xp_changed.emit(current_xp, get_required_xp(current_level), current_level)
	if camara:
		camara.zoom = zoom_normal
	
	rotation = 0.0
	
	# Asegura que empiece con la animación por defecto si existe
	if anim_sprite and anim_sprite.sprite_frames.has_animation("idle"):
		anim_sprite.play("idle")
	
	call_deferred("_inicializar_armas_inicio")

func _inicializar_armas_inicio() -> void:
	equipar_arma_en_slot(PISTOLA_ESCENA, 0)

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	rotation = 0.0 

	if camara != null:
		var arma_izq = slots_hotbar[0]
		if tiene_habilidad_apuntado and Input.is_action_pressed("shoot"): 
			camara.zoom = camara.zoom.lerp(zoom_apuntando, velocidad_zoom * delta)
			if arma_izq and "laser_activo" in arma_izq:
				arma_izq.laser_activo = true
		else:
			camara.zoom = camara.zoom.lerp(zoom_normal, velocidad_zoom * delta)
			if arma_izq and "laser_activo" in arma_izq:
				arma_izq.laser_activo = false

	var input_dir := Input.get_vector("left", "right", "up", "down")

	# --- GESTIÓN DE ANIMACIONES Y FLIP ---
	if anim_sprite != null:
		if input_dir != Vector2.ZERO:
			if anim_sprite.sprite_frames.has_animation("walk"):
				anim_sprite.play("walk")
			
			# Voltea el sprite según hacia dónde camine en el eje X
			if input_dir.x != 0:
				anim_sprite.flip_h = (input_dir.x < 0)
		else:
			if anim_sprite.sprite_frames.has_animation("idle"):
				anim_sprite.play("idle")

	# --- DISPAROS INDEPENDIENTES DIRECTOS ---
	if Input.is_action_pressed("shoot") and not is_dashing:
		var arma_izq = slots_hotbar[0]
		if arma_izq and arma_izq.has_method("disparar"):
			arma_izq.disparar()

	if Input.is_action_just_pressed("click_derecho") and not is_dashing:
		var arma_der = slots_hotbar[1]
		if arma_der and arma_der.has_method("disparar"):
			arma_der.disparar()

	if Input.is_action_just_pressed("dash") and can_dash and not is_dashing:
		iniciar_dash(input_dir)

	if is_dashing:
		velocity = dash_direction * dash_speed
		dash_timer -= delta
		if dash_timer <= 0.0:
			is_dashing = false
	else:
		var movimiento_inclinado := Vector2(input_dir.x * speed, input_dir.y * speed * factor_inclinacion)
		var retroceso_actual = velocity - movimiento_inclinado
		velocity = movimiento_inclinado + retroceso_actual.lerp(Vector2.ZERO, 15.0 * delta)

	move_and_slide()

	if not can_dash:
		dash_cooldown_timer = clamp(dash_cooldown_timer + delta, 0.0, dash_cooldown)
		if dash_cooldown_timer >= dash_cooldown:
			can_dash = true

func equipar_arma_en_slot(nueva_arma_escena: PackedScene, slot_destino: int) -> void:
	if slot_destino < 0 or slot_destino >= slots_hotbar.size(): 
		return
	
	if slots_hotbar[slot_destino] != null:
		slots_hotbar[slot_destino].queue_free()
		slots_hotbar[slot_destino] = null
	
	if nueva_arma_escena != null and mano != null:
		var instancia = nueva_arma_escena.instantiate()
		mano.add_child(instancia)
		slots_hotbar[slot_destino] = instancia 
		
		var hud = get_tree().get_first_node_in_group("hud")
		if hud:
			if hud.has_method("actualizar_balas") and instancia.has_signal("municion_cambiada") and slot_destino == 0:
				instancia.municion_cambiada.connect(hud.actualizar_balas)
			if hud.has_method("actualizar_icono_hud") and "icono_hotbar" in instancia:
				hud.actualizar_icono_hud(slot_destino, instancia.icono_hotbar)

func mover_arma_entre_slots(origen: int, destino: int) -> void:
	var temp = slots_hotbar[origen]
	slots_hotbar[origen] = slots_hotbar[destino]
	slots_hotbar[destino] = temp
	
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("redibujar_hotbar_completa"):
		hud.redibujar_hotbar_completa(slots_hotbar)

func iniciar_dash(input_dir: Vector2) -> void:
	is_dashing = true
	can_dash = false
	dash_timer = dash_duration
	dash_cooldown_timer = 0.0
	
	if input_dir != Vector2.ZERO:
		var direccion_base = input_dir.normalized()
		dash_direction = Vector2(direccion_base.x, direccion_base.y * factor_inclinacion).normalized()
	else:
		var direccion_raton = global_position.direction_to(get_global_mouse_position())
		dash_direction = Vector2(direccion_raton.x, direccion_raton.y * factor_inclinacion).normalized()
	
	set_collision_mask_value(2, false) 
	await get_tree().create_timer(dash_duration).timeout
	set_collision_mask_value(2, true)

func take_damage(amount: int) -> void:
	if is_dead or is_dashing:
		return
	current_health = clamp(current_health - amount, 0, max_health)
	vida_cambiada.emit(current_health, max_health)
	if current_health <= 0:
		die()

func die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	jugador_murio.emit()
	hide()
	$CollisionShape2D.set_deferred("disabled", true)

func add_coin(amount: int) -> void:
	coins += amount
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("update_coin"):
		hud.update_coin(coins)

func get_required_xp(level: int) -> int:
	return level * base_xp_required

func gain_xp(amount: int) -> void:
	if is_dead:
		return
	current_xp += amount
	var xp_required = get_required_xp(current_level)
	
	while current_xp >= xp_required:
		current_xp -= xp_required
		level_up()
		xp_required = get_required_xp(current_level)
		await get_tree().process_frame
		
	xp_changed.emit(current_xp, xp_required, current_level)

func level_up() -> void:
	current_level += 1
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("abrir_menu_mejoras_aleatorias"):
		var pool_claves = lista_mejoras_db.keys()
		pool_claves.shuffle() 
		
		var mejoras_a_enviar = []
		var cantidad_opciones = min(3, pool_claves.size())
		
		for i in range(cantidad_opciones):
			var clave = pool_claves[i]
			var datos_mejora = lista_mejoras_db[clave]
			
			var objeto_opcion = {
				"id": clave,
				"titulo": datos_mejora["titulo"]
			}
			mejoras_a_enviar.append(objeto_opcion)
			
		hud.abrir_menu_mejoras_aleatorias(mejoras_a_enviar)

func apply_upgrade(id_mejora: String) -> void:
	match id_mejora:
		"speed":
			speed += 40.0
		"dash":
			dash_cooldown = max(1.0, dash_cooldown - 0.4)
		"health":
			max_health += 1
			current_health += 1
			vida_cambiada.emit(current_health, max_health)
		"cadencia":
			for arma in slots_hotbar:
				if arma and "fire_rate" in arma:
					arma.fire_rate *= 0.75 
					if arma.has_method("actualizar_propiedades_timer"):
						arma.actualizar_propiedades_timer()
		"cargador":
			for arma in slots_hotbar:
				if arma and "capacidad_cargador" in arma:
					arma.capacidad_cargador += 4
					if arma.has_method("actualizar_interfaz"):
						arma.actualizar_interfaz()
		"desbloquear_apuntado":
			tiene_habilidad_apuntado = true
			lista_mejoras_db.erase("desbloquear_apuntado") 
		"balas_perforantes":
			for arma in slots_hotbar:
				if arma and "balas_perforantes" in arma:
					arma.balas_perforantes = true
			lista_mejoras_db.erase("balas_perforantes")
		"modo_rafaga":
			for arma in slots_hotbar:
				if arma and "modo_disparo" in arma:
					arma.modo_disparo = "rafaga"
			lista_mejoras_db.erase("modo_rafaga")
