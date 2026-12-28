extends Control
class_name  Word

var rune_scene := preload("res://Scenes/Rune.tscn")
var text_scene := preload("res://Scenes/Text.tscn")
@onready var rune_instance: Node = rune_scene.instantiate()
@onready var text_instance: Node = text_scene.instantiate()
@onready var rune_button: Button = %RuneButton
@onready var text_button: Button = %TextButton

func _ready() -> void:
	rune_button.pressed.connect(_on_rune_button_pressed)
	text_button.pressed.connect(_on_text_button_pressed)

func add_rune(idx: int = get_rune_count(), update: bool = false) -> Rune:
	var rune := rune_instance.duplicate()
	
	add_child(rune, true)
	move_child(rune, idx + 1)
	
	rune.get_node("Rune Generator").active_segments = [
		false, false, false, false, false,
		false, false, false, false, false, false
	] as Array[bool]
	rune.get_node("Input Center/Phoneme Input").text = ""
	
	if update:
		Persistent.main_writer.patterns[get_parent().get_line_index()][get_word_index()].insert(idx, [
			false, false, false, false, false,
			false, false, false, false, false, false,
			false
		])
		Persistent.main_writer.queue_redraw()
		Persistent.data_updated.emit()
	
	return rune

func add_text(text_value: String = "", idx: int = get_rune_count(), update: bool = false) -> LineEdit:
	var input : LineEdit = text_instance.duplicate()
	input.text = text_value
	
	add_child(input, true)
	move_child(input, idx + 1)
	
	if update:
		Persistent.main_writer.patterns[get_parent().get_line_index()][get_word_index()].insert(idx, text_value)
		Persistent.main_writer.queue_redraw()
		input.call_deferred("grab_focus")
	
	return input

func erase() -> void:
	var word_index := get_word_index()
	var line : Line = get_parent()
	var line_index := line.get_line_index()
	
	Persistent.main_writer.patterns[line_index].remove_at(word_index)
	queue_free()

func get_rune_count() -> int:
	return get_child_count() - 3
	
func get_word_index() -> int:
	return get_index()

func get_previous_input(input: LineEdit) -> LineEdit:
	var inputs := _get_input_nodes()
	var input_index := inputs.find(input)
	if input_index > 0:
		return inputs[input_index - 1]

	var line: Line = get_parent()
	for i in range(get_word_index() - 1, -1, -1):
		var previous_word: Word = line.get_child(i)
		var previous_inputs := previous_word._get_input_nodes()
		if not previous_inputs.is_empty():
			return previous_inputs[previous_inputs.size() - 1]

	for i in range(line.get_line_index() - 1, -1, -1):
		var previous_line: Line = line.get_parent().get_child(i)
		for j in range(previous_line.get_word_count() - 1, -1, -1):
			var line_word: Word = previous_line.get_child(j)
			var line_inputs := line_word._get_input_nodes()
			if not line_inputs.is_empty():
				return line_inputs[line_inputs.size() - 1]

	return null

func get_next_input(input: LineEdit) -> LineEdit:
	var inputs := _get_input_nodes()
	var input_index := inputs.find(input)
	if input_index >= 0 and input_index < inputs.size() - 1:
		return inputs[input_index + 1]

	var line: Line = get_parent()
	for i in range(get_word_index() + 1, line.get_word_count()):
		var next_word: Word = line.get_child(i)
		var next_inputs := next_word._get_input_nodes()
		if not next_inputs.is_empty():
			return next_inputs[0]

	var lines := line.get_parent()
	for i in range(line.get_line_index() + 1, lines.get_child_count() - 1):
		var next_line: Line = lines.get_child(i)
		for j in range(next_line.get_word_count()):
			var line_word: Word = next_line.get_child(j)
			var line_inputs := line_word._get_input_nodes()
			if not line_inputs.is_empty():
				return line_inputs[0]

	return null

func _get_input_nodes() -> Array[LineEdit]:
	var inputs: Array[LineEdit] = []
	
	for child in get_children():
		if child is LineEdit:
			inputs.append(child)
			
		elif child is Rune:
			var input := child.get_node_or_null("Input Center/Phoneme Input") as LineEdit
			if input != null:
				inputs.append(input)
	
	return inputs

func _on_rune_button_pressed():
	add_rune(get_rune_count(), true)

func _on_text_button_pressed():
	add_text("", get_rune_count(), true)
