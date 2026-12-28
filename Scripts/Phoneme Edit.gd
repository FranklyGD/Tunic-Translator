@tool
extends TextEdit

var code_highlighter := CodeHighlighter.new()

func _ready() -> void:
	syntax_highlighter = code_highlighter

	text_changed.connect(_text_changed)
	
	for entry in Persistent.translations.vowels:
		code_highlighter.add_keyword_color(entry.phoneme, Color.LIGHT_CORAL)
		code_highlighter.add_keyword_color(entry.phoneme.to_lower(), Color.LIGHT_CORAL)
	for entry in Persistent.translations.consonants:
		code_highlighter.add_keyword_color(entry.phoneme, Color.LIGHT_GREEN)
		code_highlighter.add_keyword_color(entry.phoneme.to_lower(), Color.LIGHT_GREEN)
	
	code_highlighter.symbol_color = Color.WHITE
	
	queue_redraw()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_EDITOR_PRE_SAVE:
			syntax_highlighter = null
		NOTIFICATION_EDITOR_POST_SAVE:
			syntax_highlighter = code_highlighter

func _text_changed() -> void:
	Persistent.main_writer.patterns = _parse_text(text)
	Persistent.data_updated.emit()

## Parses the same phoneme notation the editor already uses:
##   single space  separates items in a word
##   double space  separates words
##   newline       separates lines
## Punctuation becomes literal text automatically. Wrap a run of plain text
## text in {braces} to keep it as one literal token (spaces inside are kept).
func _parse_text(contents: String) -> Array:
	var result := []
	
	for line in contents.split("\n", true):
		result.append(_parse_line(line))
	
	return result

func _parse_line(line: String) -> Array:
	var words := []
	var current_word := []
	var token_buffer := ""
	var i := 0
	var length := len(line)
	
	while i < length:
		var char := line[i]
		
		if char == "{":
			if not token_buffer.is_empty():
				current_word.append(_phoneme_item(token_buffer))
				token_buffer = ""
			
			var close_index := line.find("}", i + 1)
			if close_index == -1:
				var literal := line.substr(i + 1)
				if not literal.is_empty():
					current_word.append(literal)
				i = length
			else:
				var literal := line.substr(i + 1, close_index - i - 1)
				if not literal.is_empty():
					current_word.append(literal)
				i = close_index + 1
		
		elif char == " " or char == "\t":
			if not token_buffer.is_empty():
				current_word.append(_phoneme_item(token_buffer))
				token_buffer = ""
			
			var space_start := i
			while i < length and (line[i] == " " or line[i] == "\t"):
				i += 1
			
			# Two or more spaces start a new Trunic word.
			if i - space_start >= 2 and not current_word.is_empty():
				words.append(current_word)
				current_word = []
		
		elif char == "}":
			if not token_buffer.is_empty():
				current_word.append(_phoneme_item(token_buffer))
				token_buffer = ""
			i += 1
		
		elif _is_phoneme_character(char):
			token_buffer += char
			i += 1
		
		else:
			if not token_buffer.is_empty():
				current_word.append(_phoneme_item(token_buffer))
				token_buffer = ""
			
			# Keep a run of punctuation together (for example "..." or "?!").
			var literal_start := i
			while i < length and not _is_phoneme_character(line[i]) and line[i] != "{" and line[i] != "}" and line[i] != " " and line[i] != "\t":
				i += 1
			
			if i == literal_start:
				i += 1
			
			var literal := line.substr(literal_start, i - literal_start)
			if not literal.is_empty():
				current_word.append(literal)
	
	if not token_buffer.is_empty():
		current_word.append(_phoneme_item(token_buffer))
	if not current_word.is_empty():
		words.append(current_word)
	
	return words

func _phoneme_item(token: String) -> Variant:
	var pattern := _get_pattern_from_phonemes(token)

	if not pattern.is_empty():
		return pattern
		
	return token

func _is_phoneme_character(ch: String) -> bool:
	if ch == "'" or ch == "_":
		return true
	var code := ch.unicode_at(0)
	return (code >= 0x30 and code <= 0x39) or (code >= 0x41 and code <= 0x5A) or (code >= 0x61 and code <= 0x7A)

func _get_pattern_from_phonemes(phoneme_pair: String) -> Array[bool]:
	var pattern : Array[bool] = []
		
	if not phoneme_pair.is_empty():
		pattern.resize(12)
		pattern.fill(false)

		# Split Text
		var phonemes := phoneme_pair.to_upper().split("'")
		
		# Find Correct Patterns
		var flipped := false
		
		var translation_c: Dictionary
		var translation_v: Dictionary
		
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
		if not translation_v.is_empty():
			for i in 5:
				pattern[i] = translation_v.rune[i]
				
		if not translation_c.is_empty():
			for i in 6:
				pattern[i + 5] = translation_c.rune[i]

		pattern[11] = flipped
		
	return pattern
