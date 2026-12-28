class_name WoodenTag
extends Node3D
## A little floating board beside the thing you are standing at: the key to press,
## and the price if it is not yours yet.

const QUILL := preload("res://fonts/quill.fnt")
const DOT := 0.04  # size of a letter's pixel, so it survives the big pixels of the screen

var price := 0
var key := ""
var _board := MeshInstance3D.new()
var _coin := MeshInstance3D.new()
var _letter := chalk(DOT)
var _number := chalk(DOT)
var _grown := 0.0  # from 0, just appeared, to 1
var _fresh := false
var _anchor := Vector3.ZERO
var _side := 0.0  # hangs a little to the right, or your own hat would hide it


## Pixel lettering for things in the world.
static func chalk(dot: float) -> Label3D:
	var label := Label3D.new()
	label.font = QUILL
	label.font_size = 10
	label.pixel_size = dot
	label.outline_size = 0
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.line_spacing = 0
	return label


func _ready() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.17, 0.1)
	wood.emission_enabled = true  # readable in the darkest corner
	wood.emission = Color(0.2, 0.1, 0.06)
	_board.mesh = BoxMesh.new()
	_board.material_override = wood
	add_child(_board)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.15
	disc.bottom_radius = 0.15
	disc.height = 0.05
	disc.radial_segments = 10
	_coin.mesh = disc
	_coin.material_override = Effects.glow(Color(0.65, 0.42, 0.08))
	_coin.rotation.x = PI / 2.0
	add_child(_coin)
	for label: Label3D in [_letter, _number]:
		add_child(label)
	hide()


## Call every frame while the mage is there. No key means you cannot have it.
func hang(where: Vector3, key_ := "", price_ := 0, over := false) -> void:
	_fresh = true
	if not visible or _anchor.distance_to(where) > 0.3:
		_grown = 0.0
	_anchor = where
	key = key_
	price = price_
	_letter.text = key
	_number.text = str(price)
	_coin.visible = price > 0
	_number.visible = price > 0
	_number.modulate = Color(1.0, 0.85, 0.45) if key != "" else Color(0.9, 0.3, 0.25)
	var key_wide := 0.36 if key != "" else 0.0
	var price_wide := 0.42 + _number.text.length() * 0.21 if price > 0 else 0.0
	var wide := key_wide + price_wide + 0.16
	_side = 0.0 if over else wide / 2.0 + 0.4  # right over a thing in a row, or it seems to belong to the next one
	_board.scale = Vector3(wide, 0.52, 0.06)
	_letter.position = Vector3(-wide / 2.0 + 0.08 + key_wide / 2.0, -0.03, 0.04)
	_coin.position = Vector3(-wide / 2.0 + 0.27 + key_wide, 0, 0.04)
	_number.position = Vector3(wide / 2.0 - 0.1 - (price_wide - 0.38) / 2.0, -0.03, 0.04)


func _process(delta: float) -> void:
	visible = _fresh
	if not visible:
		return
	_grown = minf(1.0, _grown + delta * 5.0)
	var eye := get_viewport().get_camera_3d()
	if eye:
		global_position = _anchor + eye.global_basis.x * _side + Vector3.UP * sin(Time.get_ticks_msec() / 600.0) * 0.04
		global_basis = Basis(Vector3.UP, eye.global_rotation.y) * Basis(Vector3.BACK, sin(Time.get_ticks_msec() / 500.0) * 0.03)
	scale = Vector3.ONE * maxf(0.05, _grown)


## Lets go of the tag, unless something hangs it again.
func rest() -> void:
	_fresh = false
