class_name WandStand
extends Node3D
## A rune stone with a wand floating over it. The server decides what it holds (see main.gd).

var wand := ""
var lift := 0.0  # raises the wand, for the one over the cauldron
var on_stone := true
var spins := true
var _float := Node3D.new()
var _light := OmniLight3D.new()
var _time := 0.0


func _ready() -> void:
	var stone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.6
	mesh.bottom_radius = 0.72
	mesh.height = 0.1
	mesh.radial_segments = 9
	stone.mesh = mesh
	stone.position.y = 0.05
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.42, 0.38, 0.52)
	stone.material_override = material
	stone.visible = on_stone
	add_child(stone)
	_float.scale = Vector3.ONE * 1.5
	add_child(_float)
	_light.position.y = 1.3
	_light.omni_range = 4.5
	_light.light_energy = 2.0
	add_child(_light)
	hold("")


func hold(new_wand: String) -> void:
	wand = new_wand
	for part in _float.get_children():
		part.queue_free()
	visible = true
	_light.visible = wand != ""
	if wand != "":
		Wands.build(_float, wand)
		_light.light_color = Wands.DATA[wand].color


func _process(delta: float) -> void:
	if not spins:
		_float.position.y = 1.0 + lift
		return
	_time += delta
	_float.position.y = 0.85 + lift + sin(_time * 2.0) * 0.1
	_float.rotation = Vector3(0, _time * 1.4, 0.25)
