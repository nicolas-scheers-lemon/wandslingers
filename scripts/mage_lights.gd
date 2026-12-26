class_name MageLights
extends Node3D
## Floating beside the mage: five drops of mana, while some is missing, and a gold star over the hat for
## each round won. Health shows on the clothes; see show_health in mage_model.gd.

const COUNT := 5
const DROP := Color(0.25, 0.5, 1.0)

var _drops: Array[MeshInstance3D] = []
var _empty: Array[MeshInstance3D] = []  # where a drop is missing
var _stars: Array[Node3D] = []
var _shown := {}  # what each light shows now, so it can glide to what it should
var _drop_ink := Effects.glow(DROP)


func _ready() -> void:
	var burnt := Effects.glow(Color(0.13, 0.07, 0.12))
	for i in COUNT:
		var angle := deg_to_rad(-50.0 + 25.0 * i)
		var where := Vector3(0.3 + 0.42 * cos(angle), 0.86 + 0.68 * sin(angle), 0.1)
		_empty.append(_bead(burnt, where, Vector3.ONE * 0.05))
		_drops.append(_bead(_drop_ink, where, Vector3.ONE))
		_shown[_drops[i]] = 1.0
	for i in Game.WINS_NEEDED:
		var star := Node3D.new()
		star.position = Vector3((i - (Game.WINS_NEEDED - 1) / 2.0) * 0.34, 2.65, 0)
		for turn: float in [0.0, 60.0, 120.0]:
			var ray := MeshInstance3D.new()
			ray.mesh = PrismMesh.new()
			ray.mesh.size = Vector3(0.09, 0.3, 0.07)
			ray.material_override = Effects.glow(Color(1.0, 0.68, 0.15))
			ray.rotation_degrees.z = turn
			ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			star.add_child(ray)
		star.hide()
		add_child(star)
		_stars.append(star)


func _bead(material: Material, where: Vector3, size: Vector3) -> MeshInstance3D:
	var bead := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 3
	bead.mesh = mesh
	bead.material_override = material
	bead.position = where
	bead.scale = size
	bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bead)
	return bead


## Mana runs from 0 to 100; less than 0 hides it.
func show_state(delta: float, mana: float, wins: int) -> void:
	for i in COUNT:
		var drop := _drops[i]
		_shown[drop] = move_toward(_shown[drop], clampf(mana * COUNT / 100.0 - i, 0.0, 1.0), delta * 5.0)
		var full: float = _shown[drop]
		drop.visible = mana >= 0.0 and full > 0.02
		drop.scale = Vector3(0.13, 0.17 + 0.006 * sin(Time.get_ticks_msec() / 90.0 + i * 1.9), 0.13) * (0.35 + 0.65 * full)
		_empty[i].visible = mana >= 0.0
	for i in _stars.size():
		if _stars[i].visible != (i < wins):
			_stars[i].visible = i < wins
			_stars[i].scale = Vector3.ONE * 2.5
		_stars[i].scale = _stars[i].scale.lerp(Vector3.ONE, minf(1.0, delta * 6.0))
		_stars[i].rotation.y += delta * 2.0


## The drops flare red when a spell asks for more than you have.
func refuse() -> void:
	_drop_ink.albedo_color = Color(2.0, 0.2, 0.2)
	create_tween().tween_property(_drop_ink, "albedo_color", DROP * 1.6, 0.6)
