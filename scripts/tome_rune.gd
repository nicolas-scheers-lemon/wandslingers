class_name TomeRune
extends Node3D
## What floats over an open tome: the rune to draw next, a bead for each page, and once it is read,
## the spell itself, waiting for a click. Everyone can see how far a reader has got.

var _glyph := MeshInstance3D.new()
var _beads: Array[MeshInstance3D] = []
var _hole := BlackHole.new()
var _shown := ""
var _pop := 0.0


func _ready() -> void:
	_glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glyph)
	for i in ItemRules.PAGES:
		var bead := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.05
		mesh.height = 0.1
		mesh.radial_segments = 6
		mesh.rings = 3
		bead.mesh = mesh
		bead.position = Vector3((i - (ItemRules.PAGES - 1) / 2.0) * 0.2, -0.52, 0)
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bead)
		_beads.append(bead)
	add_child(_hole)


## read is how many pages are done.
func show_state(delta: float, open: bool, read: int, rune: String) -> void:
	visible = open
	if not open:
		_shown = ""
		return
	var done := read >= ItemRules.PAGES
	var now := "%s %d" % [rune, read]
	if now != _shown:
		_shown = now
		_pop = 1.0
		if not done:
			_glyph.mesh = Effects.glyph(Spells.shape_points(rune), Spells.DATA[rune].color.lightened(0.2), 0.8)
		for i in _beads.size():
			_beads[i].material_override = Effects.glow(Items.DATA.tome.color if i < read else Color(0.1, 0.07, 0.13))
	_pop = maxf(0.0, _pop - delta * 4.0)
	_glyph.visible = not done
	_glyph.scale = Vector3.ONE * (1.0 + _pop * 0.5)
	_hole.visible = done
	_hole.scale = Vector3.ONE * (0.2 + 0.02 * sin(Time.get_ticks_msec() / 110.0)) * (1.0 - _pop * 0.8)
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(global_position) > 0.2:
		look_at(camera.global_position, Vector3.UP, true)
