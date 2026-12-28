@tool
extends Control
class_name RuneEditor

@export var active_segments : Array[bool] = [
	true, true, true, true, true,
	true, true, true, true, true, true
] : set = set_active_segments
@export var flipped: bool = false: set = set_flipped

@export var editable: bool = true

@export var thickness: float = 8: set = set_thickness
@export var radius: float = 32: set = set_radius
@export var height: float = 32: set = set_height

@export var color: Color = Color.WHITE
@export var hovered_color: Color = Color.SLATE_GRAY
@export var hovered_segment_color: Color = Color.ORANGE

@export var cut_under_line: bool = true: set = set_cut_under_line

var hovered := false
var hovered_segment := -1

signal rune_edit(pattern, flipped)

const segments : Array[Array] = [
	# Vowel
	[0,1],
	[1,2],
	[2,3],
	[3,4],
	[4,5],
	
	# Consonent
	[6,0],
	[6,1],
	[6,2],
	[7,3],
	[7,4],
	[7,5],
]

func _enter_tree() -> void:
	if Engine.is_editor_hint():
		request_ready()

func _ready() -> void:
	mouse_entered.connect(_mouse_entered)
	mouse_exited.connect(_mouse_exited)
	queue_redraw()
	
func _gui_input(event: InputEvent) -> void:
	if not editable:
		return
		
	if event is InputEventMouseButton:
		if event.pressed:
			_on_mouse_press(event.button_index)
	if event is InputEventMouseMotion:
		_on_mouse_move(event.position)


func _on_mouse_move(mouse_position: Vector2) -> void:
	hovered_segment = _get_closest_segment(mouse_position)		
	queue_redraw()

func _mouse_entered() -> void:
	if not editable:
		return
		
	hovered = true
	queue_redraw()
	
func _mouse_exited() -> void:
	if not editable:
		return
		
	hovered = false
	hovered_segment = -1
	queue_redraw()
	
func _on_mouse_press(button: int) -> void:
	if button == 1:
		active_segments[hovered_segment] = not active_segments[hovered_segment]
		accept_event()
	if button == 2:
		flipped = not flipped
		accept_event()

	var rune := owner
	var rune_index := rune.get_index() - 1
	var word : Word = rune.get_parent()
	var word_index := word.get_word_index()
	var line : Line = word.get_parent()
	var line_index := line.get_line_index()
	
	var pattern := active_segments.duplicate()
	pattern.append(flipped)
	Persistent.main_writer.patterns[line_index][word_index][rune_index] = pattern
	Persistent.data_updated.emit()

	rune_edit.emit(active_segments, flipped)
	queue_redraw()
	
func _get_closest_segment(position: Vector2) -> int:
	var half_width := _get_width_half()
	var center := size / 2
	
	var points := PackedVector2Array()
	points.append(Vector2(half_width, -.5 * (radius + height)))
	points.append(Vector2(0, -(1 * radius + .5 * height)))
	points.append(Vector2(-half_width, -.5 * (radius + height)))
	points.append(Vector2(-half_width, .5 * (radius + height)))
	points.append(Vector2(0, (1 * radius + .5 * height)))
	points.append(Vector2(half_width, .5 * (radius + height)))
	points.append(Vector2(0, -.5 * height))
	points.append(Vector2(0, .5 * height))
	
	var closest_segment := -1
	var closest_distance := INF
	
	for i in 11:
		var segment := segments[i]
		var distance := _distance_to_segment(center + points[segment[0]], center + points[segment[1]], position)
		if distance < closest_distance:
			closest_distance = distance
			closest_segment = i
	
	return closest_segment

func _draw() -> void:
	var half_width := _get_width_half()
	var center := size / 2
	
	var points := PackedVector2Array()
	points.append(Vector2(half_width, -.5 * (radius + height)))
	points.append(Vector2(0, -(1 * radius + .5 * height)))
	points.append(Vector2(-half_width, -.5 * (radius + height)))
	points.append(Vector2(-half_width, .5 * (radius + height)))
	points.append(Vector2(0, (1 * radius + .5 * height)))
	points.append(Vector2(half_width, .5 * (radius + height)))
	points.append(Vector2(0, -.5 * height))
	points.append(Vector2(0, .5 * height))
	
	var used_points := []
	
	# Main Segments (Hovered)
	if hovered:
		for segment in segments:
			_draw_segment(center + points[segment[0]], center + points[segment[1]], 1.5 * thickness, hovered_color)
		
		for point in points:
			draw_circle(center + point, 1.5 * thickness / 2, hovered_color)
		
	# Main Segments
	for i in 11:
		if active_segments[i]:
			var segment := segments[i]
			for p in 2:
				var point_index :int = segment[p]
				if not used_points.has(point_index):
					used_points.append(point_index)
					
			if not (i == 2 and cut_under_line):
				_draw_segment(center + points[segment[0]], center + points[segment[1]], thickness, color)

	if active_segments[2] and cut_under_line:
		_draw_segment(center + points[2], center + (points[2] + points[3]) / 2, thickness, color)
		_draw_segment(center + points[3], center + lerp(points[3], points[2], .5 * radius / (radius + height)), thickness, color)

	# Bridge
	var top_part := false
	for i in 3:
		if active_segments[i+5]:
			top_part = true
			
	var bottom_part := false
	for i in 3:
		if active_segments[i+8]:
			bottom_part = true
		
	if active_segments[6] and bottom_part or active_segments[9] and top_part:
		if cut_under_line:
			_draw_segment(center + points[6], center, thickness, color)
		else:
			_draw_segment(center + points[6], center + points[7], thickness, color)
			
	# Endpoint Caps
	for point_index in used_points:
		draw_circle(center + points[point_index], thickness / 2, color)
	
	if active_segments[2] and cut_under_line:
		draw_circle(center + lerp(points[3], points[2], .5 * radius / (radius + height)), thickness / 2, color)
	
	# Extra
	if cut_under_line:
		_draw_segment(center + (points[2] + points[3]) / 2, center + (points[0] + points[5]) / 2, thickness, color)
		draw_circle(center + (points[2] + points[3]) / 2, thickness / 2, color)
		draw_circle(center + (points[0] + points[5]) / 2, thickness / 2, color)
	
	if flipped:
		_draw_ring(center + points[4] + Vector2(0, radius / 4), radius / 4 - 0.5 * thickness, radius / 4 + 0.5 * thickness, color)
		
	# Highlight Main Segments
	if hovered_segment > -1:
		var segment := segments[hovered_segment]
		for p in 2:
			var point_index : int = segment[p]
			
			draw_circle(center + points[point_index], thickness / 4, hovered_segment_color)
			_draw_segment(center + points[segment[0]], center + points[segment[1]], thickness / 2, hovered_segment_color)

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

func _distance_to_segment(p0: Vector2, p1: Vector2, position: Vector2) -> float:
	var local_pos := position - p0
	var vector := p1 - p0
	var orthogonal := vector.normalized()
	var t := vector.dot(local_pos) / vector.length_squared()
	
	var distance
	if t < 0:
		distance = position.distance_to(p0)
	elif t > 1:
		distance = position.distance_to(p1)
	else:
		distance = abs(local_pos.x * -orthogonal.y + local_pos.y * orthogonal.x)
	
	return distance

# Set/Get

func set_active_segments(toggles: Array[bool]) -> void:
	toggles.resize(11)
	active_segments = toggles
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

func set_cut_under_line(toggle: bool) -> void:
	cut_under_line = toggle
	queue_redraw()
	
func set_flipped(toggle: bool) -> void:
	flipped = toggle
	queue_redraw()

func _get_width_half() -> float:
	return sin(PI/3) * radius
	
func get_width() -> float:
	return _get_width_half() * 2
	
func _get_minimum_size() -> Vector2:
	var special_x := sin(PI/3)
	return Vector2(ceil(special_x * 2 * radius), height + 3 * radius + 2 * thickness)
