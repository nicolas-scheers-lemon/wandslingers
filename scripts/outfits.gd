class_name Outfits
## Everything the tailor sells. Looks only: nothing here changes how you fight.
## You wear one thing of each kind; "" is the mage's own.

const KINDS: Array[String] = ["hat", "cape", "robe", "extra"]
## Cloth patterns, see cloth.gdshader.
const DIAMONDS := 0
const STARS := 1
const STRIPES := 2
const SCALES := 3
const PLAIN := 4
const FLAMES := 5

const DATA := {
	"wide_brim": {"kind": "hat", "name": "Wide Brim", "price": 40},
	"yankee": {"kind": "hat", "name": "Yankee With No Brim", "price": 50},
	"top_hat": {"kind": "hat", "name": "Top Hat", "price": 60},
	"mushroom_cap": {"kind": "hat", "name": "Mushroom Cap", "price": 70},
	"horned_helm": {"kind": "hat", "name": "Horned Helm", "price": 90},
	"pumpkin": {"kind": "hat", "name": "Pumpkin", "price": 110},
	"crown": {"kind": "hat", "name": "Crown", "price": 250},

	"striped_cape": {"kind": "cape", "name": "Striped Cape", "price": 40, "cloth": Color(0.9, 0.85, 0.75), "trim": Color(0.15, 0.3, 0.5), "motif": STRIPES},
	"capelet": {"kind": "cape", "name": "Short Cape", "price": 40, "cloth": Color(0.85, 0.35, 0.5), "trim": Color(1.0, 0.85, 0.8), "motif": DIAMONDS, "length": 0.55},
	"leaf_cape": {"kind": "cape", "name": "Leaf Cape", "price": 60, "cloth": Color(0.25, 0.5, 0.2), "trim": Color(0.12, 0.28, 0.12), "motif": SCALES},
	"night_cape": {"kind": "cape", "name": "Starry Cape", "price": 90, "cloth": Color(0.06, 0.07, 0.25), "trim": Color(1.0, 0.9, 0.55), "motif": STARS},
	"flame_cape": {"kind": "cape", "name": "Flame Cape", "price": 110, "cloth": Color(0.15, 0.05, 0.07), "trim": Color(1.0, 0.45, 0.08), "motif": FLAMES},
	"royal_cape": {"kind": "cape", "name": "Royal Cape", "price": 160, "cloth": Color(0.6, 0.05, 0.12), "trim": Color(0.95, 0.92, 0.85), "motif": PLAIN},

	"moss_robe": {"kind": "robe", "name": "Moss Robe", "price": 40, "cloth": Color(0.35, 0.48, 0.25), "trim": Color(0.75, 0.65, 0.35), "motif": SCALES},
	"rose_robe": {"kind": "robe", "name": "Rose Robe", "price": 50, "cloth": Color(0.92, 0.5, 0.65), "trim": Color(1.0, 0.92, 0.9), "motif": DIAMONDS},
	"frost_robe": {"kind": "robe", "name": "Frost Robe", "price": 60, "cloth": Color(0.65, 0.85, 0.98), "trim": Color(0.25, 0.4, 0.8), "motif": DIAMONDS},
	"ember_robe": {"kind": "robe", "name": "Ember Robe", "price": 80, "cloth": Color(0.35, 0.08, 0.08), "trim": Color(1.0, 0.5, 0.1), "motif": FLAMES},
	"midnight_robe": {"kind": "robe", "name": "Midnight Robe", "price": 100, "cloth": Color(0.13, 0.08, 0.3), "trim": Color(0.8, 0.7, 1.0), "motif": STARS},
	"golden_robe": {"kind": "robe", "name": "Golden Robe", "price": 180, "cloth": Color(0.95, 0.72, 0.2), "trim": Color(0.98, 0.95, 0.85), "motif": STRIPES},

	"glasses": {"kind": "extra", "name": "Glasses", "price": 30, "on": "head"},
	"scarf": {"kind": "extra", "name": "Scarf", "price": 40, "on": "body"},
	"beard": {"kind": "extra", "name": "Beard", "price": 50, "on": "head"},
	"frog": {"kind": "extra", "name": "Frog", "price": 90, "on": "shoulder"},
	"owl": {"kind": "extra", "name": "Owl", "price": 120, "on": "shoulder"},
	"wisp": {"kind": "extra", "name": "Wisp", "price": 140, "on": "air"},
}


const FLOPS := 4  # joints in the tip of a pointy hat


static func of_kind(kind: String) -> Array:
	return DATA.keys().filter(func(id: String) -> bool: return DATA[id].kind == kind)


## Only real things, each in its own place, whatever another computer or a damaged file claims.
static func clean(outfit: Variant) -> Dictionary:
	var out := {}
	for kind in KINDS:
		var id: Variant = outfit.get(kind, "") if outfit is Dictionary else ""
		out[kind] = id if id is String and DATA.has(id) and DATA[id].kind == kind else ""
	# Which animal you are goes along with your clothes. "" is the one your place in the game comes with.
	var animal: Variant = outfit.get("animal", "") if outfit is Dictionary else ""
	out.animal = animal if animal is String and animal in Animals.KINDS else ""
	return out


## Robe and cape fabric. hem_y is the lower edge in mesh space; band is the trim height.
static func cloth(look: Dictionary, hem_y: float, band: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/cloth.gdshader")
	m.set_shader_parameter("cloth", look.cloth)
	m.set_shader_parameter("trim", look.trim)
	m.set_shader_parameter("motif", look.get("motif", DIAMONDS))
	m.set_shader_parameter("hem_y", hem_y)
	m.set_shader_parameter("band", band)
	m.set_shader_parameter("patched", not look.has("price"))  # what you buy is whole
	return m


static func cape_cloth(look: Dictionary) -> ShaderMaterial:
	var length: float = look.get("length", MageModel.CAPE_LENGTH)
	var m := cloth(look, -length, 0.12)
	m.set_shader_parameter("loose_top", 0.0)
	m.set_shader_parameter("loose_length", length)
	return m


## The origin sits just inside the top of the head, facing -Z. Returns the floppy tip, if it has one.
static func build_hat(hat: Node3D, id: String) -> Node3D:
	match id:
		"wide_brim":
			var felt := _plain(Color(0.16, 0.12, 0.2))
			_put(hat, _tube(0.5, 0.52, 0.03), felt, Vector3(0, 0.03, 0), Vector3(0, 0, 3))
			_put(hat, _tube(0.17, 0.28, 0.36), felt, Vector3(0, 0.2, 0))
			_put(hat, _tube(0.268, 0.285, 0.07), _plain(Color(0.6, 0.25, 0.75)), Vector3(0, 0.08, 0))
			_put(hat, _box(0.11, 0.1, 0.03), _shiny(Color(1.0, 0.78, 0.25)), Vector3(0, 0.09, -0.28))
			return floppy_tip(hat, 0.38, 0.17, 0.56, felt)
		"yankee":
			var navy := _plain(Color(0.08, 0.15, 0.42))
			_put(hat, _tube(0.275, 0.3, 0.16), navy, Vector3(0, 0.06, 0))
			var top := _ball(0.275)
			top.is_hemisphere = true
			top.height = 0.17
			_put(hat, top, navy, Vector3(0, 0.14, 0))
			_put(hat, _ball(0.03), navy, Vector3(0, 0.31, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
			# A W for Wandslingers.
			var white := _plain(Color(0.95, 0.95, 0.97))
			var logo := Node3D.new()
			logo.position = Vector3(0, 0.09, -0.287)
			logo.rotation_degrees.x = 9.0
			hat.add_child(logo)
			for side: float in [-1.0, 1.0]:
				_put(logo, _box(0.026, 0.15, 0.03), white, Vector3(side * 0.06, -0.005, 0), Vector3(0, 0, side * -15))
				_put(logo, _box(0.026, 0.12, 0.03), white, Vector3(side * 0.021, -0.018, -0.003), Vector3(0, 0, side * 21))
		"top_hat":
			var silk := _plain(Color(0.09, 0.08, 0.12), 0.35)
			_put(hat, _tube(0.4, 0.4, 0.03), silk, Vector3(0, 0.03, 0))
			_put(hat, _tube(0.29, 0.25, 0.46), silk, Vector3(0, 0.26, 0))
			_put(hat, _tube(0.262, 0.257, 0.09), _plain(Color(0.75, 0.12, 0.2)), Vector3(0, 0.1, 0))
		"mushroom_cap":
			_put(hat, _tube(0.26, 0.28, 0.12), _plain(Color(0.92, 0.86, 0.75)), Vector3(0, 0.03, 0))
			var cap := _ball(0.5)
			cap.is_hemisphere = true
			cap.height = 0.42
			_put(hat, cap, _plain(Color(0.8, 0.13, 0.12), 0.5), Vector3(0, 0.05, 0))
			for i in 9:
				var around := i * 2.4
				var up := 0.25 + 0.16 * (i % 4)
				var out := cos(up * 1.5) * 0.49
				_put(hat, _ball(0.055 + 0.015 * (i % 3)), _plain(Color(0.97, 0.93, 0.85)), Vector3(sin(around) * out, 0.05 + sin(up * 1.5) * 0.41, cos(around) * out), Vector3.ZERO, Vector3(1, 0.6, 1))
		"horned_helm":
			var iron := _shiny(Color(0.5, 0.52, 0.6))
			var dome := _ball(0.31)
			dome.is_hemisphere = true
			dome.height = 0.3
			_put(hat, dome, iron, Vector3(0, -0.02, 0))
			_put(hat, _tube(0.32, 0.32, 0.07), _shiny(Color(0.75, 0.55, 0.25)), Vector3(0, 0.0, 0))
			_put(hat, _box(0.05, 0.2, 0.03), iron, Vector3(0, -0.06, -0.32))
			var horn := _plain(Color(0.9, 0.84, 0.7), 0.5)
			for side: float in [-1.0, 1.0]:
				_put(hat, _tube(0.065, 0.085, 0.2), horn, Vector3(side * 0.36, 0.11, 0), Vector3(0, 0, side * -65))
				_put(hat, _ball(0.066), horn, Vector3(side * 0.45, 0.155, 0))
				_put(hat, _tube(0.005, 0.064, 0.3), horn, Vector3(side * 0.485, 0.3, 0), Vector3(0, 0, side * -14))
		"pumpkin":
			var skin := _plain(Color(0.95, 0.45, 0.08), 0.6)
			for i in 8:
				var around := TAU * i / 8.0
				_put(hat, _ball(0.2), skin, Vector3(sin(around) * 0.17, 0.2, cos(around) * 0.17), Vector3.ZERO, Vector3(1, 1.25, 1))
			_put(hat, _tube(0.03, 0.05, 0.16), _plain(Color(0.3, 0.42, 0.15)), Vector3(0.01, 0.49, 0), Vector3(0, 0, -14))
			var fire := Effects.glow(Color(1.0, 0.8, 0.25))
			for side: float in [-1.0, 1.0]:
				_put(hat, _prism(0.12, 0.1), fire, Vector3(side * 0.12, 0.27, -0.355), Vector3(0, side * -14, 0))
			_put(hat, _box(0.24, 0.05, 0.03), fire, Vector3(0, 0.12, -0.365))
			for side: float in [-1.0, 1.0]:
				_put(hat, _box(0.05, 0.07, 0.03), fire, Vector3(side * 0.13, 0.145, -0.35), Vector3(0, 0, side * 25))
		"crown":
			var gold := _shiny(Color(1.0, 0.75, 0.2))
			_put(hat, _tube(0.27, 0.25, 0.13), gold, Vector3(0, 0.09, 0))
			_put(hat, _tube(0.2, 0.22, 0.2), _plain(Color(0.6, 0.06, 0.15)), Vector3(0, 0.12, 0))
			for i in 8:
				var around := TAU * i / 8.0
				var where := Vector3(sin(around) * 0.255, 0.22, cos(around) * 0.255)
				_put(hat, _tube(0.005, 0.055, 0.17), gold, where)
				_put(hat, _ball(0.028), gold, where + Vector3.UP * 0.095)
				_put(hat, _ball(0.03), Effects.glow([Color(1.0, 0.2, 0.3), Color(0.3, 0.6, 1.0)][i % 2]), Vector3(where.x * 1.03, 0.09, where.z * 1.03))
	return null


## The end of a pointy hat: joints inside each other, so it can fold over. Returns the lowest.
static func floppy_tip(hat: Node3D, height: float, wide: float, long: float, stuff: Material) -> Node3D:
	var first: Node3D
	var parent := hat
	for i in FLOPS:
		var joint := Node3D.new()
		joint.name = "Flop"
		joint.position.y = height if i == 0 else long / FLOPS
		joint.rotation = Vector3(0.28, 0, -0.3)
		parent.add_child(joint)
		var from := lerpf(wide, 0.02, float(i) / FLOPS)
		_put(joint, _ball(from), stuff, Vector3.ZERO)  # hides the bend
		_put(joint, _tube(lerpf(wide, 0.02, float(i + 1) / FLOPS), from, long / FLOPS), stuff, Vector3(0, long / FLOPS / 2.0, 0))
		if i == 0:
			first = joint
		parent = joint
	return first


## "head" things sit round the head's centre, "body" ones on the feet's origin, pets on their own.
static func build_extra(parent: Node3D, id: String) -> void:
	match id:
		"glasses":
			var wire := _shiny(Color(1.0, 0.78, 0.3))
			for side: float in [-1.0, 1.0]:
				var rim := TorusMesh.new()
				rim.inner_radius = 0.105
				rim.outer_radius = 0.13
				_put(parent, rim, wire, Vector3(side * 0.135, 0.03, -0.27), Vector3(90, 0, 0))
				_put(parent, _box(0.015, 0.02, 0.28), wire, Vector3(side * 0.265, 0.05, -0.13))
			_put(parent, _box(0.06, 0.02, 0.02), wire, Vector3(0, 0.05, -0.28))
		"beard":
			var hair := _plain(Color(0.9, 0.9, 0.95))
			for side: float in [-1.0, 1.0]:
				_put(parent, _ball(0.07), hair, Vector3(side * 0.075, -0.09, -0.24), Vector3(0, 0, side * -18), Vector3(1.5, 0.55, 0.7))
				_put(parent, _ball(0.1), hair, Vector3(side * 0.13, -0.15, -0.16))
				_put(parent, _ball(0.1), hair, Vector3(side * 0.07, -0.24, -0.2), Vector3.ZERO, Vector3(1, 1.3, 0.8))
			_put(parent, _tube(0.13, 0.015, 0.36), hair, Vector3(0, -0.36, -0.22), Vector3(-8, 0, 0), Vector3(1, 1, 0.7))
		"scarf":
			for part: Array in [[Color(0.8, 0.15, 0.15), 1.2, 0.0], [Color(0.95, 0.85, 0.6), 1.15, 20.0]]:
				var loop := TorusMesh.new()
				loop.inner_radius = 0.13
				loop.outer_radius = 0.26
				_put(parent, loop, _plain(part[0]), Vector3(0, part[1], 0), Vector3(6, part[2], 0), Vector3(1, 0.75, 1))
			for i in 5:
				_put(parent, _box(0.13, 0.09, 0.035), _plain([Color(0.8, 0.15, 0.15), Color(0.95, 0.85, 0.6)][i % 2]), Vector3(-0.12, 1.08 - i * 0.085, -0.25 - i * 0.022), Vector3(14, 0, -4))
		"frog":
			var green := _plain(Color(0.35, 0.75, 0.25), 0.4)
			_put(parent, _ball(0.12), green, Vector3(0, 0.09, 0), Vector3.ZERO, Vector3(1.05, 0.75, 1.1))
			_put(parent, _ball(0.09), _plain(Color(0.8, 0.9, 0.55)), Vector3(0, 0.07, -0.06), Vector3.ZERO, Vector3(1.0, 0.65, 0.9))
			for side: float in [-1.0, 1.0]:
				_put(parent, _ball(0.05), green, Vector3(side * 0.065, 0.17, -0.05))
				_put(parent, _ball(0.036), _plain(Color(1.0, 0.95, 0.7), 0.2), Vector3(side * 0.07, 0.18, -0.075))
				_put(parent, _ball(0.018), _plain(Color(0.02, 0.02, 0.03), 0.2), Vector3(side * 0.07, 0.18, -0.106))
				_put(parent, _ball(0.055), green, Vector3(side * 0.12, 0.035, 0.04), Vector3.ZERO, Vector3(0.8, 0.6, 1.5))
		"owl":
			var brown := _plain(Color(0.45, 0.3, 0.2))
			_put(parent, _ball(0.12), brown, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3(0.95, 1.3, 0.9))
			_put(parent, _ball(0.09), _plain(Color(0.85, 0.72, 0.5)), Vector3(0, 0.11, -0.045), Vector3.ZERO, Vector3(0.9, 1.2, 0.8))
			_put(parent, _ball(0.11), brown, Vector3(0, 0.31, 0))
			_put(parent, _tube(0.0, 0.02, 0.05), _plain(Color(1.0, 0.65, 0.15)), Vector3(0, 0.29, -0.12), Vector3(-120, 0, 0))
			for side: float in [-1.0, 1.0]:
				_put(parent, _ball(0.045), _plain(Color(1.0, 0.85, 0.25), 0.2), Vector3(side * 0.048, 0.33, -0.08))
				_put(parent, _ball(0.024), _plain(Color(0.02, 0.02, 0.03), 0.2), Vector3(side * 0.048, 0.33, -0.115))
				_put(parent, _tube(0.0, 0.03, 0.09), brown, Vector3(side * 0.07, 0.43, 0), Vector3(0, 0, side * -18))
				_put(parent, _ball(0.08), _plain(Color(0.33, 0.21, 0.15)), Vector3(side * 0.11, 0.14, 0.02), Vector3.ZERO, Vector3(0.35, 1.3, 0.9))
		"wisp":
			var glow := Effects.glow(Color(0.45, 0.9, 1.0))
			_put(parent, _ball(0.09), glow, Vector3.ZERO)
			_put(parent, _tube(0.0, 0.08, 0.2), glow, Vector3(0, 0.11, 0.02), Vector3(12, 0, 0))
			for side: float in [-1.0, 1.0]:
				_put(parent, _ball(0.018), _plain(Color(0.02, 0.05, 0.12)), Vector3(side * 0.035, 0.01, -0.08), Vector3.ZERO, Vector3(1, 1.6, 1))
			var light := OmniLight3D.new()
			light.light_color = Color(0.45, 0.9, 1.0)
			light.light_energy = 1.2
			light.omni_range = 2.5
			parent.add_child(light)


static func _put(parent: Node3D, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)


static func _tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 14
	return m


static func _ball(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	return m


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func _prism(width: float, height: float) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(width, height, 0.03)
	return m


static func _plain(color: Color, roughness := 0.9) -> ShaderMaterial:
	return _hide(color, roughness, 3)


## Weathered stuff, see hide.gdshader for the kinds.
static func _hide(color: Color, roughness: float, kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/hide.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("rough", roughness)
	m.set_shader_parameter("kind", kind)
	return m


static func _shiny(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.15)
	m.roughness = 0.45
	m.metallic = 0.35
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.12
	return m
