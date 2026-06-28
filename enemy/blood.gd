extends Sprite2D

@export var textures: Array[Texture2D]

func _ready(): 
	texture = textures[randi() % textures.size()]
	
	await get_tree().create_timer(15.0).timeout
	queue_free()
	
	var tween = create_tween() 
	tween.tween_property(self,"modulate:a", 0.0, 2.0)
	
	await tween.finished
	queue_free()
