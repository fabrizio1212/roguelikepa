extends Area2D

@export var speed = 3000
var direction = Vector2.ZERO

# --- NUEVAS VARIABLES PARA ESTADÍSTICAS Y UPGRADES ---
var damage := 1
var perfora_enemigos := false

func _ready():
	# Conexión segura de la señal
	if not is_connected("body_entered", _on_body_entered):
		connect("body_entered", _on_body_entered)

func _physics_process(delta): 
	position += direction * speed * delta

# Función que llama tu ControladorArma al instanciar la bala
func configurar_bala(nuevo_danio: int, nuevo_tamanio: float) -> void:
	damage = nuevo_danio
	scale = Vector2(nuevo_tamanio, nuevo_tamanio)

func _on_body_entered(body):
	if body.has_method("take_damage"): 
		body.take_damage(damage) # Aplica el daño real configurado
		
		# LOGICA DE PERFORACIÓN (MUNICIÓN AP)
		if perfora_enemigos:
			perfora_enemigos = false # Consume la perforación para que el segundo impacto la destruya
			print("¡Bala perforó al enemigo!")
			return # Corta la función acá para que NO ejecute el queue_free() de abajo
			
		queue_free() # Si no perfora, se destruye normalmente
