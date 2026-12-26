class_name ShapeView
extends Control
## Draws a spell shape or a hand-drawn stroke as a glowing line.

var points := PackedVector2Array()
var color := Color.WHITE
var width := 5.0
var glow := 0.0  # from 0 to 1

static var _dot: GradientTexture2D


func show_points(p: PackedVector2Array, c: Color) -> void:
	points = p
	color = c
	modulate.a = 1.0
	queue_redraw()


func set_glow(amount: float) -> void:
	if amount != glow:
		glow = amount
		queue_redraw()


func _draw() -> void:
	if points.size() < 2:
		return
	draw_polyline(points, Color(color, 0.25), width * 3.0, true)
	if glow > 0.0:
		_draw_halo()
		draw_polyline(points, color.lerp(Color.WHITE, 0.8), width * 1.2, true)
		return
	draw_polyline(points, color, width, true)


## Soft dots close together along the shape, so the light has no corners.
func _draw_halo() -> void:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.gradient = Gradient.new()
		_dot.gradient.set_color(0, Color.WHITE)
		_dot.gradient.set_color(1, Color(1, 1, 1, 0))
	var reach := width * 6.0
	for i in range(1, points.size()):
		var steps := maxi(1, roundi(points[i - 1].distance_to(points[i]) / (width * 0.8)))
		for k in steps:
			var spot := points[i - 1].lerp(points[i], float(k) / steps)
			draw_texture_rect(_dot, Rect2(spot - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, Color(color, 0.16 * glow))
