extends Camera2D

@export var max_offset := 30.0

func _process(delta):
	var screen_center = get_viewport_rect().size / 2
	var mouse_pos = get_viewport().get_mouse_position()

	var direction = (mouse_pos - screen_center) / screen_center
	offset = direction * max_offset
