extends Node

var line_scene = preload("res://Scenes/Line.tscn")
@onready var line_instance: Line = line_scene.instantiate()

func add_line(idx: int = _get_line_count(), update: bool = false) -> Node:
	var line : Line = line_instance.duplicate()
	
	add_child(line, true)
	move_child(line, idx)
	
	if update:
		Persistent.main_writer.patterns.insert(idx, [])
	
	return line

func clear() -> void:
	for i in _get_line_count():
		get_child(i).queue_free()

func _get_line_count() -> int:
	return get_child_count() - 1

func _add_line_button_pressed() -> void:
	add_line(_get_line_count(), true)
