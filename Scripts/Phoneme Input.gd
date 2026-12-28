extends LineEdit
class_name PhonemeInput

func _ready() -> void:
	text_changed.connect(_text_changed)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed:
			var rune := owner
	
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
						input.grab_focus()
						input.edit()
						input.caret_column = original_position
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
							input.grab_focus()
							input.edit()
							input.caret_column = original_position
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
								input.grab_focus()
								input.edit()
								input.caret_column = original_position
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
	var word := owner.get_parent() as Word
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

func rune_edit(pattern: Array, flipped: bool) -> void:
	_build_from_segments(pattern, flipped)
	
func _build_from_segments(segments: Array, flipped: bool) -> void:
	var empty := true
	
	for s in 5:
		if segments[s]:
			empty = false
			break
	
	var vowel_phoneme: String
	if not empty:
		var vowel_translation := Persistent.get_translation("vowels", "rune", segments.slice(0, 5))
		if vowel_translation.is_empty():
			vowel_phoneme = "?"
		else:
			vowel_phoneme = vowel_translation.phoneme
		
	empty = true
	
	for s in 6:
		if segments[5+s]:
			empty = false
			break
	
	var consonant_phoneme: String
	if not empty:
		var consonant_translation := Persistent.get_translation("consonants", "rune", segments.slice(5, 11))
		if consonant_translation.is_empty():
			consonant_phoneme = "?"
		else:
			consonant_phoneme = consonant_translation.phoneme

	if not consonant_phoneme and not vowel_phoneme:
		text = ""
	elif consonant_phoneme and vowel_phoneme:
		if flipped:
			text = vowel_phoneme + "'" + consonant_phoneme
		else:
			text = consonant_phoneme + "'" + vowel_phoneme
	elif not vowel_phoneme:
		text = consonant_phoneme
	elif not consonant_phoneme:
		text = vowel_phoneme

func _text_changed(new_text: String) -> void:
	var rune : Rune = owner
	var rune_pattern : RuneEditor = rune.get_node("Rune Generator")
	
	if new_text.is_empty():
		rune_pattern.active_segments = [
			false, false, false, false, false,
			false, false, false, false, false, false
		]
		rune_pattern.flipped = false
		
		var rune_index := rune.get_rune_index()
		var word : Word = rune.get_parent()
		var word_index := word.get_word_index()
		var line : Line = word.get_parent()
		var line_index := line.get_line_index()
		
		var pattern := rune_pattern.active_segments.duplicate()
		pattern.append(rune_pattern.flipped)
		Persistent.main_writer.patterns[line_index][word_index][rune_index] = pattern
		Persistent.main_writer.queue_redraw()
	else:
		new_text = new_text.to_upper()
		
		# Split Text
		var phoneme_pairs := new_text.split(" ", true, 1)
		var phonemes := phoneme_pairs[0].split("'")
		
		var current_position := caret_column
		
		# Find Correct Patterns
		var flipped := false
		
		var translation_c : Dictionary
		var translation_v : Dictionary
		
		translation_c = Persistent.get_translation("consonants", "phoneme", phonemes[0])
		if translation_c.is_empty():
			translation_c = Persistent.get_translation("consonants", "aliases", phonemes[0])
		
		if translation_c.is_empty():
			translation_v = Persistent.get_translation("vowels", "phoneme", phonemes[0])
			if translation_v.is_empty():
				translation_v = Persistent.get_translation("vowels", "aliases", phonemes[0])
			if len(phonemes) > 1:
				flipped = true
		elif len(phonemes) > 1:
			translation_v = Persistent.get_translation("vowels", "phoneme", phonemes[1])
			if translation_v.is_empty():
				translation_v = Persistent.get_translation("vowels", "aliases", phonemes[1])
			
		if flipped:
			translation_c = Persistent.get_translation("consonants", "phoneme", phonemes[1])
			if translation_c.is_empty():
				translation_c = Persistent.get_translation("consonants", "aliases", phonemes[1])

		# Set Rune Pattern
		if translation_v.is_empty():
			for i in 5:
				rune_pattern.active_segments[i] = false
		else:
			for i in 5:
				rune_pattern.active_segments[i] = translation_v.rune[i]
				
		if translation_c.is_empty():
			for i in 6:
				rune_pattern.active_segments[i+5] = false
		else:
			for i in 6:
				rune_pattern.active_segments[i+5] = translation_c.rune[i]
			
		rune_pattern.flipped = flipped
		
		var rune_index := rune.get_rune_index()
		var word : Word = rune.get_parent()
		var word_index := word.get_word_index()
		var line : Line = word.get_parent()
		var line_index := line.get_line_index()
		
		var pattern := rune_pattern.active_segments.duplicate()
		pattern.append(rune_pattern.flipped)
		Persistent.main_writer.patterns[line_index][word_index][rune_index] = pattern
		Persistent.main_writer.queue_redraw()
		Persistent.data_updated.emit()

		# Carry
		if len(phoneme_pairs) > 1:
			text = phoneme_pairs[0]

			if word.get_rune_count() > 1 and phoneme_pairs[0].is_empty(): # Move current rune into a new word
				var new_word := line.add_word(word_index + 1, true) # Add new word entry

				var child_index := rune.get_index()
				for i in word.get_rune_count() - rune_index:
					var child := word.get_child(child_index)
					
					word.remove_child(child)
					new_word.add_child(child)
					new_word.move_child(child, new_word.get_child_count() - 3)

					var transfer_rune : Array = Persistent.main_writer.patterns[line_index][word_index].pop_at(rune_index)
					Persistent.main_writer.patterns[line_index][word_index + 1].append(transfer_rune)
					Persistent.data_updated.emit()

			else:
				rune = rune.get_parent().add_rune(rune.get_rune_index() + 1, true)
				
			var input := rune.get_node("Input Center/Phoneme Input")
			
			input.text = phoneme_pairs[1]
			input.caret_column = current_position - len(phoneme_pairs[0]) - 1
			input.grab_focus()
			input.text_changed.emit(phoneme_pairs[1])
