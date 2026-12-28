extends Node

@export var filedialog_path: NodePath

var generator_index : int = 0
var generator_thread : Thread
var semitone : int = 0: set = set_semitone
var nps : int = 12: set = set_nps

var changed := true
var will_play := -1
var currently_playing := -1

signal audio_played
signal audio_finished

func _ready() -> void:
	Persistent.data_updated.connect(_on_lines_changed)

func _process(_delta: float) -> void:
	if will_play != -1:
		if generator_thread and not generator_thread.is_alive():
			generator_thread.wait_to_finish()
			generator_thread = null
		
		if not generator_thread:
			if currently_playing != -1:
				get_child(currently_playing).stop()

			var audio_player: AudioStreamPlayer = get_child(will_play)
			audio_player.play()
			
			audio_played.emit()
			if not audio_player.is_connected("finished", Callable(self, "_finished")):
				audio_player.finished.connect(_finished)
			
			currently_playing = will_play
			will_play = -1

func _finished() -> void:
	var audio_player: AudioStreamPlayer = get_child(currently_playing)
	audio_player.finished.disconnect(_finished)

	currently_playing = -1
	audio_finished.emit()

func play() -> void:
	if will_play != -1:
		return
		
	if changed:
		_generate()
	will_play = generator_index
		
func _generate() -> void:
	var notes := _build_notes()
	
	generator_thread = Thread.new()
	generator_thread.start(Callable(get_child(generator_index), &"generate").bind({"notes": notes, "nps": nps}))
	
	changed = false

func save_audio() -> void:
	var file_dialog := Persistent.file_dialog
	file_dialog.filters = ["*.wav ; Audio file"]
	file_dialog.file_selected.connect(_export_audio_dialog_file_selected)
	file_dialog.close_requested.connect(_file_dialog_close)
	file_dialog.popup_centered()

func _file_dialog_close() -> void:
	var file_dialog := Persistent.file_dialog
	file_dialog.file_selected.disconnect(_export_audio_dialog_file_selected)
	file_dialog.close_requested.disconnect(_file_dialog_close)
	
func _export_audio_dialog_file_selected(path: String) -> void:
	if changed:
		_generate()
	var stream: AudioStreamWAV = get_child(generator_index).stream
	stream.save_to_wav(path)

func _build_notes() -> PackedInt32Array:
	var notes := PackedInt32Array()
	var base_tone := semitone
	
	for line in Persistent.main_writer.patterns:
		for word in line:
			for rune in word:
				if rune is not Array:
					continue

				for tone in _build_from_pattern(rune):
					notes.append(base_tone + tone)
			
			base_tone += 1
	
	return notes

func _build_from_pattern(pattern: Array) -> Array:
	var tune := PackedInt32Array([0]) # Base line
	var empty := true
	
	for s in 5:
		if pattern[s]:
			empty = false
			break
	
	var vowel_tune: PackedInt32Array
	if not empty:
		var vowel_translation := Persistent.get_translation("vowels", "rune", pattern.slice(0, 5))
		if vowel_translation.is_empty():
			vowel_tune = []
		else:
			vowel_tune = vowel_translation.tune
		
	empty = true
	
	for s in 6:
		if pattern[5+s]:
			empty = false
			break
	
	var consonant_tune: PackedInt32Array
	if not empty:
		var consonant_translation := Persistent.get_translation("consonants", "rune", pattern.slice(5, 11))
		if consonant_translation.is_empty():
			consonant_tune = []
		else:
			consonant_tune = consonant_translation.tune

	tune.append_array(consonant_tune)
	tune.append_array(vowel_tune)
	
	if pattern[11]:
		var reverse_tune := PackedInt32Array()
		reverse_tune.resize(len(tune))
		
		for ii in len(tune):
			reverse_tune[ii] = tune[len(tune) - 1 - ii]
		return reverse_tune
		
	return tune

func generator_index_item_selected(value: int) -> void:
	generator_index = value
	changed = true

func set_semitone(value: int) -> void:
	semitone = value
	changed = true

func set_nps(value: int) -> void:
	nps = value
	changed = true

func _on_lines_changed() -> void:
	changed = true
