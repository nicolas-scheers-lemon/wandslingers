class_name Cauldron
extends Node3D
## The chore: the cauldron shows a rune, you draw it nearby. Three runes finish a potion, and it pays.
## The pot itself is scenery (see Arena._cauldron); this is the rune and the rules.

const REACH := 3.4
const RUNES_PER_POTION := 3
## Coins per rune, one more if it was drawn at critical accuracy, and for the finished potion.
const RUNE_COINS := 1
const POTION_COINS := 4
## One spell for each different shape.
const RUNES: Array[String] = ["fireball", "fire_ring", "heal", "ice", "ice_wall", "skate", "lightning", "boulder", "quake", "air_slash", "soul_drain", "swap", "blink"]

var game: Game
var liquid: StandardMaterial3D
var light: OmniLight3D
var rune := ""

var _done := 0
var _coins := 0
var _glyph := MeshInstance3D.new()
var _time := 0.0


func _ready() -> void:
	_glyph.position.y = 2.15
	_glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glyph)
	_next_rune()


func _process(delta: float) -> void:
	_time += delta
	_glyph.position.y = 2.15 + sin(_time * 2.0) * 0.06
	var camera := get_viewport().get_camera_3d()
	if camera:
		var to := camera.global_position
		to.y = _glyph.global_position.y
		if to.distance_to(_glyph.global_position) > 0.1:
			_glyph.look_at(to, Vector3.UP, true)


func in_reach(who: Player) -> bool:
	var away := who.global_position - global_position
	return absf(away.y) < 2.0 and Vector2(away.x, away.z).length() < REACH


## Returns the recognizer's result, for the drawing overlay.
func stir(drawn: PackedVector2Array) -> Dictionary:
	var result := judge(drawn, rune)
	if result.spell == "":
		return result
	var top := global_position + Vector3.UP * 1.1
	Effects.burst(game.effects, top, Spells.DATA[rune].color, 0.7)
	_done += 1
	_coins += RUNE_COINS + (1 if Spells.is_critical(result.accuracy) else 0)
	if _done < RUNES_PER_POTION:
		game.sounds.play_at("brew", top)
	else:
		game.sounds.play_at("potion", top)
		Effects.burst(game.effects, top, Color(1.0, 0.8, 0.3), 1.3)
		game.keeper.spill(top, _coins + POTION_COINS)
		_done = 0
		_coins = 0
	_next_rune()
	return result


## The drawing must look more like this rune than any other, or a scribble would do.
static func judge(drawn: PackedVector2Array, wanted: String) -> Dictionary:
	var result := GestureRecognizer.recognize(drawn, RUNES)
	if result.spell != wanted:
		result.spell = ""
	return result


func _next_rune() -> void:
	var before := rune
	while rune == before:
		rune = RUNES.pick_random()
	var color: Color = Spells.DATA[rune].color.lightened(0.15)
	_draw_glyph(Spells.shape_points(rune), color)
	liquid.albedo_color = color
	liquid.emission = color
	light.light_color = color


## A flat ribbon along the shape, readable from the side it faces (+Z).
func _draw_glyph(points: PackedVector2Array, color: Color) -> void:
	var mesh := ImmediateMesh.new()
	var ink := Effects.glow(color)
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, ink)
	for i in range(1, points.size()):
		var a := Vector3(points[i - 1].x - 0.5, 0.5 - points[i - 1].y, 0) * 0.95
		var b := Vector3(points[i].x - 0.5, 0.5 - points[i].y, 0) * 0.95
		var along := (b - a).normalized() * 0.035
		var side := Vector3(-along.y, along.x, 0)
		a -= along
		b += along
		for corner: Vector3 in [a + side, b + side, b - side, a + side, b - side, a - side]:
			mesh.surface_add_vertex(corner)
	mesh.surface_end()
	_glyph.mesh = mesh
