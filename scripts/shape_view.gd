class_name ShapeView
extends Control
## Draws a spell shape or a hand-drawn stroke as a glowing line.

var points := PackedVector2Array()
var color := Color.WHITE
var width := 5.0


func show_points(p: PackedVector2Array, c: Color) -> void:
	points = p
	color = c
	modulate.a = 1.0
	queue_redraw()


func _draw() -> void:
	if points.size() < 2:
		return
	draw_polyline(points, Color(color, 0.25), width * 3.0, true)
	draw_polyline(points, color, width, true)
