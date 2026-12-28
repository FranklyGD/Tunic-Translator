extends MenuButton

signal export_image
signal export_audio

func _ready() -> void:
	var pop_up: PopupMenu = get_popup()
	pop_up.add_item("Trunic (Image)", 0)
	pop_up.add_item("Tuneic (Audio)", 1)
	
	pop_up.id_pressed.connect(_menu_item_selected)
	
func _menu_item_selected(id: int) -> void:
	if id == 0:
		export_image.emit()
	elif id == 1:
		export_audio.emit()
