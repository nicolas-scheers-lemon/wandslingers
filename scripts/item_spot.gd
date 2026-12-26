class_name ItemSpot
extends Node3D
## A place where an item floats, waiting to be picked up. The server decides what it holds (see item_rules.gd).

var item := ""
var left := 0  # how many uses are in it
var due := 0.0  # server only: when something new appears here
var prize := false  # the special one of the arena
var _float := Node3D.new()
var _light := OmniLight3D.new()
var _ring := MeshInstance3D.new()
var _time := 0.0


func _ready() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.42
	mesh.outer_radius = 0.48
	_ring.mesh = mesh
	_ring.position.y = 0.04
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	add_child(_float)
	_light.position.y = 1.0
	_light.omni_range = 3.0
	_light.light_energy = 1.3
	add_child(_light)
	hold("", 0)


func hold(new_item: String, new_left: int) -> void:
	item = new_item
	left = new_left
	for part in _float.get_children():
		part.queue_free()
	visible = item != ""
	if visible:
		Items.build(_float, item, left)
		_light.light_color = Items.DATA[item].color
		_ring.material_override = Effects.glow(Items.DATA[item].color, 0.5)
		_float.scale = Vector3.ONE * 0.1
		_float.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_float, "scale", Vector3.ONE * 1.7, 0.4)


func _process(delta: float) -> void:
	_time += delta
	_float.position.y = 0.6 + sin(_time * 2.4) * 0.08
	_float.rotation = Vector3(0, _time * 1.8, 0.15)
