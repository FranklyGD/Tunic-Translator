extends Node

@onready var text_edit_node := $TextEdit

func _rebuild() -> void:
	var lines := Persistent.main_writer.patterns
	
	var line_pool := PackedStringArray()
	for line in lines:
		
		var word_pool := PackedStringArray()
		for word in line:
		
			var phoneme_pool := PackedStringArray()
			for item in word:
				if item is String:
					phoneme_pool.append("{%s}" % item)
				else:
					phoneme_pool.append(_get_phonemes_from_pattern(item))
			word_pool.append(" ".join(phoneme_pool))
		line_pool.append("  ".join(word_pool))
	text_edit_node.text = "\n".join(line_pool)
	text_edit_node.queue_redraw()

func _get_phonemes_from_pattern(pattern: Array) -> String:
	var empty := true
	
	for s in 5:
		if pattern[s]:
			empty = false
			break
	
	var vowel_phoneme: String
	if not empty:
		var vowel_translation := Persistent.get_translation("vowels", "rune", pattern.slice(0, 5))
		if vowel_translation.is_empty():
			vowel_phoneme = "?"
		else:
			vowel_phoneme = vowel_translation.phoneme
		
	empty = true
	
	for s in 6:
		if pattern[5+s]:
			empty = false
			break
	
	var consonant_phoneme: String
	if not empty:
		var consonant_translation := Persistent.get_translation("consonants", "rune", pattern.slice(5, 11))
		if consonant_translation.is_empty():
			consonant_phoneme = "?"
		else:
			consonant_phoneme = consonant_translation.phoneme

	if consonant_phoneme or vowel_phoneme:
		if consonant_phoneme and vowel_phoneme:
			if pattern[11]:
				return vowel_phoneme + "'" + consonant_phoneme
			else:
				return consonant_phoneme + "'" + vowel_phoneme
		elif not vowel_phoneme:
			return consonant_phoneme
		elif not consonant_phoneme:
			return vowel_phoneme
	
	return ""

func tab_changed(tab: int) -> void:
	if tab == get_index():
		_rebuild()
