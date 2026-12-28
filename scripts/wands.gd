class_name Wands
## The wands: which spells each one gives you, and what it looks like.
## Rule of thumb: one attack, one defence, one utility. "" means bare hands.

const DATA := {
	"": {"name": "Bare hands", "spells": ["spark", "leap"], "color": Color(0.8, 0.7, 1.0)},
	"fire": {"name": "Fire Wand", "spells": ["fireball", "fire_ring", "hotfoot"], "color": Color(1.0, 0.42, 0.1)},
	"ice": {"name": "Ice Wand", "spells": ["ice", "ice_wall", "skate"], "color": Color(0.45, 0.85, 1.0)},
	"zap": {"name": "Zap Wand", "spells": ["lightning", "shield", "blink"], "color": Color(1.0, 0.92, 0.35)},
	"earth": {"name": "Earth Wand", "spells": ["boulder", "stone_skin", "quake"], "color": Color(0.55, 0.8, 0.3)},
	"wind": {"name": "Wind Wand", "spells": ["air_slash", "rune_shield", "whirlwind"], "color": Color(0.7, 1.0, 0.85)},
	"shadow": {"name": "Shadow Wand", "spells": ["soul_drain", "cloak", "swap"], "color": Color(0.65, 0.25, 1.0)},
	"plant": {"name": "Bramble Wand", "spells": ["bloodthorn", "briar", "snapjaw"], "color": Color(0.95, 0.25, 0.4)},
}


static func spells(wand: String) -> Array:
	return DATA[wand].spells


## The wand that knows a spell.
static func holding(spell: String) -> String:
	for wand: String in DATA:
		if spell in DATA[wand].spells:
			return wand
	return ""


## Adds the wand's parts to a node. The grip is at the origin and it points along +Y.
static func build(parent: Node3D, wand: String) -> void:
	var gem := Effects.glow(DATA[wand].color)
	match wand:
		"fire":  # charred twig with embers caught in the fork
			var wood := _matte(Color(0.14, 0.08, 0.07))
			_tube(parent, 0.03, 0.022, 0.4, wood, Vector3(0, 0.12, 0))
			_tube(parent, 0.022, 0.014, 0.26, wood, Vector3(-0.05, 0.42, 0), 20)
			_tube(parent, 0.018, 0.01, 0.24, wood, Vector3(0.07, 0.41, 0), -32)
			_ball(parent, 0.06, gem, Vector3(0, 0.45, 0), Vector3(1, 1.5, 1))
			_ball(parent, 0.03, gem, Vector3(-0.1, 0.56, 0))
			_ball(parent, 0.025, gem, Vector3(0.14, 0.53, 0))
		"ice":  # frosted stick ending in a cluster of icicles
			_tube(parent, 0.03, 0.026, 0.42, _matte(Color(0.62, 0.72, 0.88), 2), Vector3(0, 0.12, 0))
			for i in 2:  # frozen drips
				_tube(parent, 0.0, 0.018, 0.09, gem, Vector3(0.028 - 0.056 * i, 0.22 - 0.09 * i, 0))
			_tube(parent, 0.05, 0.0, 0.34, gem, Vector3(0, 0.49, 0))
			_tube(parent, 0.035, 0.0, 0.22, gem, Vector3(-0.07, 0.4, 0), 35)
			_tube(parent, 0.035, 0.0, 0.2, gem, Vector3(0.07, 0.39, 0.02), -38)
		"zap":  # brass rod and coil rings, and at the end a bolt that was caught
			var brass := _matte(Color(0.72, 0.5, 0.2), 2)
			_tube(parent, 0.026, 0.026, 0.46, brass, Vector3(0, 0.12, 0))
			for i in 3:
				_tube(parent, 0.055, 0.055, 0.02, gem, Vector3(0, 0.2 + i * 0.06, 0))
			_ball(parent, 0.045, brass, Vector3(0, 0.37, 0))
			var bolt: Array[Vector3] = [Vector3(0, 0.37, 0), Vector3(-0.07, 0.47, 0), Vector3(0.055, 0.51, 0), Vector3(-0.035, 0.6, 0), Vector3(0.05, 0.71, 0)]
			for i in 4:
				var way := bolt[i + 1] - bolt[i]
				_tube(parent, 0.032 - 0.006 * i, 0.026 - 0.008 * i, way.length() + 0.012, gem, (bolt[i] + bolt[i + 1]) / 2.0, rad_to_deg(Vector2.UP.angle_to(Vector2(way.x, -way.y))) * -1.0)
		"earth":  # thick root gripping a mossy rock
			var root := _matte(Color(0.36, 0.24, 0.13))
			_tube(parent, 0.04, 0.032, 0.42, root, Vector3(0, 0.12, 0))
			for side: float in [-1.0, 1.0]:
				_tube(parent, 0.028, 0.012, 0.24, root, Vector3(side * 0.07, 0.42, 0), side * -14)
			_ball(parent, 0.1, _matte(Color(0.5, 0.48, 0.46), 1), Vector3(0, 0.46, 0), Vector3(1, 0.9, 1))
			_ball(parent, 0.07, gem, Vector3(0, 0.53, 0), Vector3(1.1, 0.5, 1.1))
			_tube(parent, 0.012, 0.004, 0.12, gem, Vector3(-0.09, 0.2, 0), 55)
		"wind":  # pale birch with three feathers and a floating ring
			_tube(parent, 0.024, 0.018, 0.5, _matte(Color(0.85, 0.83, 0.75)), Vector3(0, 0.15, 0))
			for i in 3:
				var feather := Vector3((i - 1) * 0.075, 0.47 + (0.05 if i == 1 else 0.0), 0)
				_ball(parent, 0.05, _matte(Color(0.8, 0.92, 0.9)), feather, Vector3(0.6, 2.6, 0.25), (i - 1) * -28.0)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.085
			ring.outer_radius = 0.105
			_add(parent, ring, gem, Vector3(0, 0.36, 0), 18.0, Vector3.ONE)
		"shadow":  # black claw closing round a violet eye
			var black := _matte(Color(0.15, 0.1, 0.2), 2)
			_tube(parent, 0.032, 0.024, 0.42, black, Vector3(0, 0.12, 0))
			for side: float in [-1.0, 1.0]:
				_tube(parent, 0.022, 0.02, 0.16, black, Vector3(side * 0.06, 0.38, 0), side * -48)
				_tube(parent, 0.02, 0.003, 0.24, black, Vector3(side * 0.085, 0.52, 0), side * 20)
			_ball(parent, 0.06, gem, Vector3(0, 0.46, 0))
			_ball(parent, 0.03, black, Vector3(0, 0.46, 0.045), Vector3(0.5, 1.4, 1))
		"plant":  # a crooked briar with a rose on top
			var stem := _matte(Color(0.2, 0.34, 0.13))
			_tube(parent, 0.03, 0.024, 0.3, stem, Vector3(0, 0.06, 0))
			_tube(parent, 0.024, 0.018, 0.26, stem, Vector3(0.025, 0.31, 0), -12)
			for i in 5:
				var side := 1.0 if i % 2 else -1.0
				_tube(parent, 0.014, 0.0, 0.075, _matte(Color(0.5, 0.3, 0.2)), Vector3(side * 0.04 + i * 0.006, 0.02 + i * 0.085, 0), side * -65)
			_ball(parent, 0.055, stem, Vector3(-0.05, 0.36, 0), Vector3(1.6, 0.35, 0.8), -30)
			for i in 5:
				var way := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5.0)
				_ball(parent, 0.055, _matte(Color(0.6, 0.07, 0.17)), Vector3(0.05, 0.46, 0) + way * 0.055, Vector3(0.9, 1.1, 0.9))
			_ball(parent, 0.05, gem, Vector3(0.05, 0.5, 0))


## Worn by many hands; kind as in hide.gdshader.
static func _matte(color: Color, kind := 0) -> ShaderMaterial:
	var m: ShaderMaterial = Outfits._hide(color, 0.9, kind)
	m.set_shader_parameter("lit", 0.12)
	return m


static func _tube(parent: Node3D, bottom: float, top: float, height: float, material: Material, where: Vector3, tilt := 0.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 8
	_add(parent, mesh, material, where, tilt, Vector3.ONE)


static func _ball(parent: Node3D, radius: float, material: Material, where: Vector3, size := Vector3.ONE, tilt := 0.0) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	_add(parent, mesh, material, where, tilt, size)


static func _add(parent: Node3D, mesh: Mesh, material: Material, where: Vector3, tilt: float, size: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees.z = tilt
	m.scale = size
	parent.add_child(m)
