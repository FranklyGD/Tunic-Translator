extends Node

func _ready() -> void:
	call_deferred("_rebuild")

func _rebuild() -> void:
	%Lines.clear()
	
	var lines := Persistent.main_writer.patterns
	
	for line in lines:
		var new_line: Line = %Lines.add_line()
		
		for word in line:
			var new_word := new_line.add_word()
		
			for rune : Variant in word:
				if rune is String:
					new_word.add_text(rune)
					continue
				
				if rune is Array:
					var new_rune := new_word.add_rune()
					var rune_gen: RuneEditor = new_rune.get_node("Rune Generator")
					
					var segments : Array[bool] = [] 
					segments.assign(rune.slice(0, 11))
					rune_gen.active_segments = segments
					rune_gen.flipped = rune[11]
					rune_gen.rune_edit.emit(segments, rune[11])

func tab_changed(tab: int) -> void:
	if tab == get_index():
		_rebuild()
