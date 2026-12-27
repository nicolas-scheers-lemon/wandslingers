class_name MageAuras
extends Node3D
## Things circling a mage: rocks for Stone Skin, wind bands for Whirlwind, runes for Rune Shield, brambles for Briar Coat. And burning feet for Hotfoot.

var _rocks := Node3D.new()
var _winds := Node3D.new()
var _wind_ink := Effects.glow(Spells.DATA.whirlwind.color, 0.45)
var _flames: CPUParticles3D  # in the wind, once somebody set it alight
var _runes := Node3D.new()
var _briars := Node3D.new()
var _feet := SpellLooks.burning_feet()


func _ready() -> void:
	add_child(_rocks)
	add_child(_winds)
	add_child(_runes)
	add_child(_briars)
	add_child(_feet)
	Plants.coat(_briars)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.52, 0.46, 0.42)
	for i in 9:
		var angle := TAU * i / 9.0
		var rock := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.13 + 0.05 * (i % 3)
		mesh.height = mesh.radius * 1.7
		mesh.radial_segments = 6
		mesh.rings = 3
		rock.mesh = mesh
		rock.material_override = stone
		rock.position = Vector3(sin(angle) * 0.85, 0.45 + 0.4 * (i % 3), cos(angle) * 0.85)
		_rocks.add_child(rock)
	for i in 4:
		var band := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.outer_radius = 0.65 + i * 0.17
		mesh.inner_radius = mesh.outer_radius - 0.05
		band.mesh = mesh
		band.material_override = _wind_ink
		band.position.y = 0.2 + i * 0.5
		band.rotation = Vector3(0.18, i * 1.7, 0.12)
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_winds.add_child(band)
	var color: Color = Spells.DATA.rune_shield.color
	var signs: Array[String] = ["boulder", "quake", "hotfoot", "ice_wall", "lightning", "soul_drain", "swap"]
	for i in signs.size():
		var angle := TAU * i / signs.size()
		var rune := MeshInstance3D.new()
		rune.mesh = Effects.glyph(Spells.shape_points(signs[i]), color, 0.42)
		rune.position = Vector3(sin(angle) * 1.15, 1.0 + 0.35 * (i % 3 - 1), cos(angle) * 1.15)
		rune.rotation.y = angle
		rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_runes.add_child(rune)
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.15
	ball.height = 2.3
	dome.mesh = ball
	dome.material_override = Effects.glow(color, 0.02)
	dome.position.y = 1.0
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_runes.add_child(dome)
	show_for(false, false, false, false, false)


func show_for(rocks: bool, winds: bool, runes: bool, briars: bool, feet: bool) -> void:
	_rocks.visible = rocks
	_winds.visible = winds
	_runes.visible = runes
	_briars.visible = briars
	_feet.visible = feet


func set_alight(on: bool) -> void:
	if on == (_flames != null and _flames.emitting):
		return
	if _flames == null:
		_flames = SpellLooks._spray(SpellLooks._tongue(), SpellLooks.FIRE, 90, 0.6, 0.12, 0.42, 2.2, Vector3.ZERO)
		SpellLooks._circle(_flames, NightShift.BLAZE.reach * 0.75, 14.0)
		_flames.emission_ring_height = 0.5
		_flames.position.y = 0.2
		add_child(_flames)
	_flames.emitting = on
	_wind_ink.albedo_color = Color(Color(1.0, 0.45, 0.1) * 1.6 if on else Spells.DATA.whirlwind.color * 1.6, 0.45)
	_winds.scale = Vector3.ONE * (1.5 if on else 1.0)


func _process(delta: float) -> void:
	_rocks.rotate_y(delta * 1.8)
	_winds.rotate_y(delta * 11.0)
	_runes.rotate_y(delta * 1.2)
	_briars.rotate_y(delta * 0.9)
