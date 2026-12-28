@tool
extends Control
class_name Trunic

@export var thickness: float = 8: set = set_thickness
@export var radius: float = 32: set = set_radius
@export var height: float = 32: set = set_height
@export var shear: float = 0: set = set_shear

@export var color: Color = Color.WHITE

@export var cut_under_line: bool = true: set = set_cut_under_line

var patterns := []: set = set_patterns

const INLINE_FONT: Font = preload("res://UI/Fonts/LinLibertine_R.otf")

const segments : Array[Array]= [
	# Vowels
	[0,1],
	[1,2],
	[2,3],
	[3,4],
	[4,5],
	
	# Consonants
	[6,0],
	[6,1],
	[6,2],
	[7,3],
	[7,4],
	[7,5],
]

var points: PackedVector2Array

func _enter_tree() -> void:
	if Engine.is_editor_hint():
		request_ready()
		
func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	var special_x := sin(PI/3)
	
	points = PackedVector2Array()
	points.append(Vector2(special_x * radius, -.5 * (radius + height)))
	points.append(Vector2(0, -(1 * radius + .5 * height)))
	points.append(Vector2(-special_x * radius, -.5 * (radius + height)))
	points.append(Vector2(-special_x * radius, .5 * (radius + height)))
	points.append(Vector2(0, (1 * radius + .5 * height)))
	points.append(Vector2(special_x * radius, .5 * (radius + height)))
	points.append(Vector2(0, -.5 * height))
	points.append(Vector2(0, .5 * height))

	var line_height := _get_line_height()
	var pen: Vector2 = Vector2(thickness + line_height * abs(tan(deg_to_rad(shear))) / 2, line_height / 2)
	
	for line in patterns:
		_write_line(line, pen)
		pen += Vector2(0, line_height)

func _write_line(line: Array, pen: Vector2) -> void:
	var rune_width := _get_rune_width()
	
	var sheer_transform := Transform2D(Vector2.RIGHT, Vector2(tan(deg_to_rad(shear)), 1), pen)
	draw_set_transform_matrix(sheer_transform)
	pen = Vector2.ZERO

	for word in line:
		# Under Cut
		if cut_under_line and _word_has_rune(word):
			var start := pen + Vector2(-thickness / 2, 0)
			var end := pen + Vector2(_get_word_width(word) + thickness / 2, 0)
			
			_draw_segment(start, end, thickness, color)
		
		for item in word:
			if item is String:
				_write_text_token(item, pen)
				pen += Vector2(_get_item_width(item), 0)
			else:
				_write_rune(item, pen)
				pen += Vector2(rune_width, 0)
		pen += Vector2(rune_width / 2, 0)

func _write_text_token(text: String, pen: Vector2) -> void:
	if text.is_empty():
		return

	var font_size := _get_text_font_size()
	var font_ascent := INLINE_FONT.get_ascent(font_size)
	var font_descent := INLINE_FONT.get_descent(font_size)
	var baseline := pen.y + (font_ascent - font_descent) / 2
	draw_string(INLINE_FONT, Vector2(pen.x + _get_text_padding(), baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	
func _write_rune(rune_pattern: Array, pen: Vector2) -> void:
	var center := pen + Vector2(_get_rune_width_half(), 0)
	
	var used_points := []
		
	# Main Segments
	for i in 11:
		if rune_pattern[i]:
			var segment := segments[i]
			for p in 2:
				var point_index : int = segment[p]
				if not used_points.has(point_index):
					used_points.append(point_index)
					
			if not (i == 2 and cut_under_line):
				_draw_segment(center + points[segment[0]], center + points[segment[1]], thickness, color)

	if rune_pattern[2] and cut_under_line:
		_draw_segment(center + points[2], center + (points[2] + points[3]) / 2, thickness, color)
		_draw_segment(center + points[3], center + lerp(points[3], points[2], .5 * radius / (radius + height)), thickness, color)

	# Bridge
	var top_part := false
	for i in 3:
		if rune_pattern[i+5]:
			top_part = true
			
	var bottom_part := false
	for i in 3:
		if rune_pattern[i+8]:
			bottom_part = true
		
	if rune_pattern[6] and bottom_part or rune_pattern[9] and top_part:
		if cut_under_line:
			_draw_segment(center + points[6], center, thickness, color)
		else:
			_draw_segment(center + points[6], center + points[7], thickness, color)
			
	# Endpoint Caps
	for point_index in used_points:
		draw_circle(center + points[point_index], thickness / 2, color)
	
	if rune_pattern[2] and cut_under_line:
		draw_circle(center + lerp(points[3], points[2], .5 * radius / (radius + height)), thickness / 2, color)
	
	# Flipped
	if rune_pattern[11]:
		_draw_ring(center + points[4] + Vector2(0, radius / 4), radius / 4 - 0.5 * thickness, radius / 4 + 0.5 * thickness, color)

func _draw_segment(p0: Vector2, p1: Vector2, width: float, color: Color) -> void:
	var orthogonal := (p1 - p0).normalized()
	var normal := Vector2(-orthogonal.y, orthogonal.x) * width / 2
	
	var points := PackedVector2Array()
	points.append(p0 + normal)
	points.append(p1 + normal)
	points.append(p1 - normal)
	points.append(p0 - normal)
	
	var colors := PackedColorArray([color])
	
	draw_polygon(points, colors, PackedVector2Array())

func _draw_ring(center: Vector2, inner_radius: float, outer_radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 33:
		var theta := float(i) / 32 * 2 * PI
		points.append(center + Vector2(cos(theta) * outer_radius, sin(theta) * outer_radius))

	for i in 33:
		var theta := -float(i) / 32 * 2 * PI
		points.append(center + Vector2(cos(theta) * inner_radius, sin(theta) * inner_radius))
			
	var colors := PackedColorArray([color])
	
	draw_polygon(points, colors, PackedVector2Array())

func set_patterns(value: Array) -> void:
	patterns = value
	queue_redraw()
	
func set_thickness(pixels: float) -> void:
	thickness = max(pixels, 1)
	queue_redraw()

func set_radius(pixels: float) -> void:
	radius = max(pixels, thickness/2)
	queue_redraw()
	
func set_height(pixels: float) -> void:
	height = max(pixels, 0)
	queue_redraw()

func set_shear(angle: float) -> void:
	shear = clamp(angle, -45, 45)

func set_cut_under_line(toggle: bool) -> void:
	cut_under_line = toggle
	queue_redraw()
	
func _get_rune_width_half() -> float:
	return sin(PI/3) * radius
	
func _get_rune_width() -> float:
	return _get_rune_width_half() * 2
	
func _get_line_height() -> float:
	return height + 3 * radius + 2 * thickness

func _get_text_font_size() -> int:
	return int(height + radius + thickness)

func _get_text_padding() -> float:
	return max(thickness / 2, radius / 12)

func _get_item_width(item: Variant) -> float:
	if item is String:
		if item.is_empty():
			return 0

		var text_width := INLINE_FONT.get_string_size(item, HORIZONTAL_ALIGNMENT_LEFT, -1, _get_text_font_size()).x
		return text_width + 2 * _get_text_padding()

	return _get_rune_width()

func _get_word_width(word: Array) -> float:
	var width := 0
	for item in word:
		width += _get_item_width(item)
	return width

func _word_has_rune(word: Array) -> bool:
	for item in word:
		if item is Array:
			return true

	return false

func _get_minimum_size() -> Vector2:
	var max_width := 0
	
	for line in patterns:
		var width := 0
		for word in line:
			width += _get_word_width(word)
		
		if len(line) > 1:
			width += (len(line) - 1) * _get_rune_width() / 2
		
		if width > max_width:
			max_width = width
	
	var min_height := _get_line_height() * len(patterns)
	return Vector2(max_width + thickness + abs(tan(deg_to_rad(shear))) * min_height, min_height)

func get_rune_position(line: int, word: int, rune: int) -> Vector2:
	var half_width := _get_rune_width_half()
	var x := 0
	var y := _get_line_height() * line

	for w in word:
		x += (len(patterns[line][w]) * 2 + 1) * half_width

	x += rune * 2 * half_width

	return Vector2(x, y)

func save() -> void:
	var file_dialog := Persistent.file_dialog
	file_dialog.filters = ["*.svg ; Scalable Vector file"]
	file_dialog.file_selected.connect(_write_file)
	file_dialog.close_requested.connect(_file_dialog_close)
	file_dialog.popup_centered()

func _file_dialog_close() -> void:
	var file_dialog := Persistent.file_dialog
	file_dialog.file_selected.disconnect(_write_file)
	file_dialog.close_requested.disconnect(_file_dialog_close)

func _write_file(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	
	file.store_line('<?xml version="1.0" encoding="UTF-8" standalone="no"?>')
	
	var minimum_size := get_minimum_size()
	file.store_line('<svg width="%f" height="%f"  xmlns="http://www.w3.org/2000/svg">' % [minimum_size.x, minimum_size.y])
	
	var line_height := _get_line_height()
	var pen: Vector2 = Vector2(thickness + line_height * abs(tan(deg_to_rad(shear))) / 2, line_height / 2)
	
	for line in patterns:
		_store_line(file, line, pen)
		pen += Vector2(0, _get_line_height())

	file.store_line('</svg>')
	
	file.close()
	
func _store_line(file: FileAccess, line: Array, pen: Vector2) -> void:
	var rune_width := _get_rune_width()

	file.store_line('<g id="line" stroke="#%s" transform="translate(%f,%f) skewX(%f)">' % [color.to_html(), pen.x, pen.y, shear])	
	pen = Vector2.ZERO

	for word in line:
		file.store_line('<g id="word">')
			
		# Under Cut
		if cut_under_line and _word_has_rune(word):
			var start := pen
			var end := pen + Vector2(_get_word_width(word), 0)
			
			file.store_line('<line x1="%f" y1="%f" x2="%f" y2="%f" stroke-width="%f" stroke-linecap="round"/>' % [start.x, start.y, end.x, end.y, thickness])
		
		for item in word:
			if item is String:
				_store_text_token(file, item, pen)
				pen += Vector2(_get_item_width(item), 0)
			else:
				file.store_line('<g id="rune">')
				_store_rune(file, item, pen)
				file.store_line('</g>')
				
				pen += Vector2(rune_width, 0)
		pen += Vector2(rune_width / 2, 0)
		
		file.store_line('</g>')
		
	file.store_line('</g>')

func _store_text_token(file: FileAccess, item: String, pen: Vector2) -> void:
	if item.is_empty():
		return
		
	var font_size := _get_text_font_size()
	var font_ascent := INLINE_FONT.get_ascent(font_size)
	var font_descent := INLINE_FONT.get_descent(font_size)
	var baseline := pen.y + (font_ascent - font_descent) / 2
	var safe_text := item.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace('"', "&quot;")
	file.store_line('<text id="text" x="%f" y="%f" fill="#%s" stroke="none" font-family="LinLibertine, Liberation Serif, serif" font-size="%f" xml:space="preserve">%s</text>' % [pen.x + _get_text_padding(), baseline, color.to_html(), font_size, safe_text])
	
func _store_rune(file: FileAccess, rune_pattern: Array, pen: Vector2) -> void:
	var center := pen + Vector2(_get_rune_width_half(), 0)
	
	var used_points := []
		
	# Main Segments
	for i in 11:
		if rune_pattern[i]:
			var segment := segments[i]
			for p in 2:
				var point_index : int = segment[p]
				if not used_points.has(point_index):
					used_points.append(point_index)
					
			if not (i == 2 and cut_under_line):
				_store_segment(file, center + points[segment[0]], center + points[segment[1]], thickness)

	if rune_pattern[2] and cut_under_line:
		_store_segment(file, center + points[2], center + (points[2] + points[3]) / 2, thickness)
		_store_segment(file, center + points[3], center + lerp(points[3], points[2], .5 * radius / (radius + height)), thickness)

	# Bridge
	var top_part := false
	for i in 3:
		if rune_pattern[i+5]:
			top_part = true
			
	var bottom_part := false
	for i in 3:
		if rune_pattern[i+8]:
			bottom_part = true
		
	if rune_pattern[6] and bottom_part or rune_pattern[9] and top_part:
		if cut_under_line:
			_store_segment(file, center + points[6], center, thickness)
		else:
			_store_segment(file, center + points[6], center + points[7], thickness)
	
	# Flipped
	if rune_pattern[11]:
		_store_ring(file, center + points[4] + Vector2(0, radius / 4), radius / 4 - 0.5 * thickness, radius / 4 + 0.5 * thickness)

func _store_segment(file: FileAccess, p0: Vector2, p1: Vector2, width: float) -> void:
	file.store_line('<line x1="%f" y1="%f" x2="%f" y2="%f" stroke-width="%f" stroke-linecap="round" />' % [p0.x, p0.y, p1.x, p1.y, width])

func _store_ring(file: FileAccess, center: Vector2, inner_radius: float, outer_radius: float) -> void:
	file.store_line('<circle cx="%f" cy="%f" r="%f" fill="none" stroke-width="%f" />' % [center.x, center.y, (outer_radius + inner_radius) / 2, outer_radius - inner_radius])
