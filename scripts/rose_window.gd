@tool
class_name RoseWindow
extends Node3D
## The stained glass over the cellar stairs: a moon in the middle and a medallion for each arena round it. The one the
## duel portal leads to shines, and the moon outside throws all of it on the floor. It looks along its own +z.

const SIZE := 160  # pixels of glass, big ones like everything else
const WIDE := 3.8
const OUT := 0.62  # how far from the middle the medallions sit, and how big they are, with the window's edge at 1
const ROUND := 0.27

static var _painted: ImageTexture
static var _thrown: ImageTexture  # the same, for the floor

var _chosen := -1
var _glass := ShaderMaterial.new()
var _moonlight := SpotLight3D.new()


func _init(colors: Array[Color]) -> void:
	if _painted == null:
		var image := _paint(colors)
		_painted = ImageTexture.create_from_image(image)
		image.flip_x()  # a lamp shows its picture as seen from the lamp
		_thrown = ImageTexture.create_from_image(image)
	_glass.shader = preload("res://shaders/stained_glass.gdshader")
	_glass.set_shader_parameter("glass", _painted)
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * WIDE
	quad.material = _glass
	pane.mesh = quad
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	# The moon stands behind the wall, high up. Its light ends before the cellar.
	_moonlight.light_projector = _thrown
	_moonlight.spot_angle = 13.0
	_moonlight.spot_angle_attenuation = 0.2
	_moonlight.spot_range = 17.0
	_moonlight.spot_attenuation = 0.3
	_moonlight.shadow_enabled = true  # without it there is no picture in the light; but nothing casts one, it comes through a wall
	_moonlight.shadow_caster_mask = 0
	_moonlight.light_energy = 22.0
	_moonlight.light_specular = 0.2
	_moonlight.position = Vector3(0, 4.6, -4.2)
	_moonlight.rotation_degrees = Vector3(-38, 180, 0)
	add_child(_moonlight)


func show_world(index: int, color: Color) -> void:
	if index == _chosen:  # the keeper says it all the time
		return
	_chosen = index
	_glass.set_shader_parameter("chosen", index)
	_moonlight.light_color = Color(0.85, 0.88, 1.0).lerp(color, 0.35)


## Where a medallion sits, y up. The first is at the top, and then clockwise.
static func _seat(i: int) -> Vector2:
	return Vector2(sin(TAU * i / 6.0), cos(TAU * i / 6.0)) * OUT


static func _paint(colors: Array[Color]) -> Image:
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var lead := Color(0.0, 0.0, 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var tints: Array[float] = []
	for i in 97:
		tints.append(rng.randf_range(0.65, 1.15))
	for y in SIZE:
		for x in SIZE:
			var p := Vector2(x + 0.5 - SIZE / 2.0, SIZE / 2.0 - y - 0.5) / (SIZE / 2.0)
			var far := p.length()
			if far > 1.0:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var turn := fposmod(atan2(p.x, p.y) / TAU, 1.0)
			var six := int(roundf(turn * 6.0)) % 6
			var q := (p - _seat(six)) / ROUND
			var color: Color
			if q.length() < 1.0:
				color = colors[six].lerp(Color(0.05, 0.04, 0.16), 0.45 + 0.25 * q.y)
				var ink := _picture(six, q)
				if ink > 0:
					color = Color(1.0, 0.95, 0.8) if ink == 1 else colors[six].lerp(Color.WHITE, 0.25) if ink == 2 else Color(0.04, 0.03, 0.07)
				if q.length() > 0.88:
					color = lead
			elif far < 0.29:  # the moon, with its craters
				color = Color(1.0, 0.93, 0.72)
				for crater: Vector3 in [Vector3(0.08, 0.07, 0.06), Vector3(-0.1, 0.03, 0.045), Vector3(0.0, -0.12, 0.05), Vector3(-0.05, 0.14, 0.03)]:
					if p.distance_to(Vector2(crater.x, crater.y)) < crater.z:
						color = Color(0.85, 0.7, 0.48)
				if far > 0.255:
					color = lead
			else:  # loose panes between them
				var ring := 0 if far < 0.62 else 1 if far < 0.86 else 2
				var many: int = [12, 18, 36][ring]
				var at := turn * many + (0.5 if ring == 0 else 0.0)
				var pane := int(at) % many
				color = [Color(0.5, 0.12, 0.42), Color(0.16, 0.2, 0.62), Color(0.62, 0.3, 0.1)][ring]
				if ring == 2 and pane % 2:
					color = Color(0.2, 0.12, 0.45)
				color *= tints[(pane * 7 + ring * 31) % 97]
				color.a = 1.0
				var seam := absf(at - roundf(at)) / many * TAU * far
				if seam < 0.011 or absf(far - 0.62) < 0.011 or absf(far - 0.86) < 0.013 or q.length() < 1.05 or far > 0.97:
					color = lead
			image.set_pixel(x, y, color)
	return image


## What is on a medallion: 0 nothing, 1 pale glass, 2 coloured glass, 3 lead.
static func _picture(which: int, q: Vector2) -> int:
	match which:
		0:  # Moon Ring: a crescent between two standing stones
			if q.distance_to(Vector2(0, 0.2)) < 0.4 and q.distance_to(Vector2(0.18, 0.28)) > 0.34:
				return 1
			return 3 if absf(absf(q.x) - 0.56) < 0.1 and q.y < 0.1 or q.y < -0.5 else 0
		1:  # Witchwood: a fir
			for tier in 3:
				var low := -0.42 + tier * 0.32
				if q.y > low and q.y < low + 0.5 and absf(q.x) < (low + 0.5 - q.y) * (1.05 - tier * 0.15):
					return 2
			return 3 if absf(q.x) < 0.08 and q.y < -0.4 or q.y < -0.66 else 0
		2:  # High Moon: a cactus before the sun
			var arm := absf(q.y + 0.1) < 0.08 and q.x > -0.42 and q.x < 0.0 or absf(q.x + 0.38) < 0.08 and q.y > -0.18 and q.y < 0.22
			var other := absf(q.y - 0.08) < 0.08 and q.x < 0.42 and q.x > 0.0 or absf(q.x - 0.38) < 0.08 and q.y > 0.0 and q.y < 0.4
			if absf(q.x) < 0.12 and q.y < 0.58 or arm or other or q.y < -0.6:
				return 3
			return 1 if q.length() < 0.62 else 0
		3:  # Rimehold: a snowflake
			var turn := fposmod(atan2(q.x, q.y), TAU / 6.0)
			turn = minf(turn, TAU / 6.0 - turn)
			var along := cos(turn) * q.length()
			var aside := sin(turn) * q.length()
			return 1 if along < 0.72 and (aside < 0.06 or absf(along - aside * 0.7 - 0.36) < 0.06 and aside < 0.24) else 0
		4:  # Hexenkiez: the television tower
			if q.distance_to(Vector2(0, 0.2)) < 0.19:
				return 2 if absf(q.y - 0.2) < 0.04 else 1
			return 1 if absf(q.x) < 0.05 + maxf(0.0, -q.y) * 0.12 and q.y < 0.75 else 3 if q.y < -0.45 + 0.12 * (int(q.x * 6.0 + 9.0) % 2) else 0
	# The Spellosseum: arches under a black sun
	var sun := q.distance_to(Vector2(0, 0.38))
	if sun < 0.34:
		return 3 if sun < 0.24 else 1
	if q.y < 0.0 and q.y > -0.7:
		var bay := absf(fposmod(q.x + 0.2, 0.4) - 0.2)
		return 0 if bay < 0.12 and q.y < -0.2 - bay else 2
	return 0
