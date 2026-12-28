extends LineEdit
class_name Text

func _ready() -> void:
	text_changed.connect(_text_changed)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed:
			var rune := self # Not necessary, but keeping for consistency
	
			if event.keycode == KEY_BACKSPACE:
				if caret_column == 0: # At start
					var current_index := rune.get_index()
					var word := rune.get_parent()
					if current_index > 1: # Not first rune
						var previous_rune := word.get_child(current_index - 1)
						
						var input := _get_node_input(previous_rune)
						if input == null:
							return

						var original_position := len(input.text)
						input.text += text
						input.caret_column = original_position
						input.grab_focus()
						input.edit()
						input.text_changed.emit(input.text)
						
						rune.erase() # Delete rune
						
					else:
						var word_index := word.get_index()
						var line := word.get_parent()
						if word_index > 0: # Not first word
							var previous_word := line.get_child(word_index - 1)
							var last_rune := previous_word.get_child(previous_word.get_child_count() - 3)
							
							var input := _get_node_input(last_rune)
							if input == null:
								return
							
							var original_position := len(input.text)
							input.text += text
							input.caret_column = original_position
							input.grab_focus()
							input.edit()
							input.text_changed.emit(input.text)
								
							if word.get_rune_count() > 1:
								rune.erase() # Delete rune
							else:
								word.erase() # Delete word
						
						else:
							
							var line_index := line.get_index()
							if line_index > 0: # Not first word
								var lines := line.get_parent()
								var previous_line := lines.get_child(line_index - 1)
								var last_word := previous_line.get_child(previous_line.get_child_count() - 2)
								var last_rune := last_word.get_child(last_word.get_child_count() - 3)
								
								var input := _get_node_input(last_rune)
								if input == null:
									return
								
								var original_position := len(input.text)
								input.text += text
								input.caret_column = original_position
								input.grab_focus()
								input.edit()
								input.text_changed.emit(input.text)
								
								if word.get_rune_count() > 1:
									rune.erase() # Delete rune
								elif line.get_word_count() > 1:
									word.erase() # Delete word
								else:
									line.erase() # Delete line
								
			if event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT:
				var blocked : bool = event.shift_pressed or event.ctrl_pressed or event.alt_pressed or event.meta_pressed
				if not blocked and not has_selection():
					if event.keycode == KEY_LEFT and caret_column == 0:
						_move_to_neighbor(false)
					elif event.keycode == KEY_RIGHT and caret_column == text.length():
						_move_to_neighbor(true)

func _move_to_neighbor(forward: bool) -> void:
	var word := get_parent() as Word
	var input: LineEdit
	if forward:
		input = word.get_next_input(self)
	else:
		input = word.get_previous_input(self)
	
	if input != null:
		input.grab_focus()
		input.edit()
		input.caret_column = 0 if forward else input.text.length()
	
	accept_event()

func _get_node_input(item: Node) -> LineEdit:
	if item is LineEdit:
		return item

	return item.get_node_or_null("Input Center/Phoneme Input")

func _text_changed(new_text: String) -> void:
	var word : Word = get_parent()
	var word_index := word.get_word_index()
	var line : Line = word.get_parent()
	var line_index := line.get_line_index()
	var text_index := get_index() - 1
	
	Persistent.main_writer.patterns[line_index][word_index][text_index] = new_text
	Persistent.main_writer.queue_redraw()

func erase() -> void:
	var rune_index := get_index() - 1
	var word : Word = get_parent()
	var word_index := word.get_word_index()
	var line : Line = word.get_parent()
	var line_index := line.get_line_index()
	
	Persistent.main_writer.patterns[line_index][word_index].remove_at(rune_index)
	queue_free()
