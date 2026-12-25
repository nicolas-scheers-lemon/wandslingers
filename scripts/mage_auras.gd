class_name MageAuras
extends Node3D
## Things circling a mage: rocks for Stone Skin, wind bands for Whirlwind.

var _rocks := Node3D.new()
var _winds := Node3D.new()


func _ready() -> void:
	add_child(_rocks)
	add_child(_winds)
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
		band.material_override = Effects.glow(Spells.DATA.whirlwind.color, 0.45)
		band.position.y = 0.2 + i * 0.5
		band.rotation = Vector3(0.18, i * 1.7, 0.12)
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_winds.add_child(band)
	show_for(false, false)


func show_for(rocks: bool, winds: bool) -> void:
	_rocks.visible = rocks
	_winds.visible = winds


func _process(delta: float) -> void:
	_rocks.rotate_y(delta * 1.8)
	_winds.rotate_y(delta * 11.0)
