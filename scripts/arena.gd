@tool
class_name Arena
extends Node3D
## Scenery around the duelling ring: trees, grass, mushrooms, lanterns and a hut.
## Uses a fixed seed, so both players see the same forest. Nothing here has collision.

## How far from the centre a mage can go.
var rooms: Array[AABB] = []  # where mages may be, if that is not simply everything within the radius
var walkable := AABB()  # where bots may go; empty means all of it
var radius := 18.3
var thrower := Color.TRANSPARENT  # of what throws back whoever leaps over the edge; see threw_back()
## The music that plays here; see MUSIC in sounds.gd.
var tune := "music"
## The lowest place a mage can stand.
var floor_y := 0.0
## And the highest.
var ceiling := 60.0
var spawns: Array[Vector3] = [Vector3(0, 0, 8.5), Vector3(0, 0, -8.5)]
## Where three or four mages start.
var corners: Array[Vector3] = [Vector3(-9.5, 0, 9.5), Vector3(9.5, 0, -9.5), Vector3(9.5, 0, 9.5), Vector3(-9.5, 0, -9.5)]
## Where the wands wait in a duel: equally far from both mages.
var stands: Array[Vector3] = [Vector3(-7, 0, 0), Vector3(0, 0, 0), Vector3(7, 0, 0)]
## Room for all seven wands, for the wand testing mode.
var test_stands: Array[Vector3] = [Vector3(-7.2, 0, 0), Vector3(-4.8, 0, 0), Vector3(-2.4, 0, 0), Vector3(0, 0, 0), Vector3(2.4, 0, 0), Vector3(4.8, 0, 0), Vector3(7.2, 0, 0)]

## Where items can lie: out of the way, so fetching one costs you. Each of the first ones has a twin at -Z; the prize has a spot of its own, halfway.
var item_pairs: Array[Vector3] = [Vector3(-13, 0, 10), Vector3(13, 0, 10)]
var finds: Array[String] = []  # items only found here, among the usual ones
var prize := "moonstone"
var prize_spot := Vector3(16.5, 0, 0)
## What comes when a duel takes too long, and where from; see hunt.gd. Empty means nothing does.
var hunter := "shade"
var hunter_doors: Array[Vector3] = [Vector3(9.0, 0, 13.0), Vector3(-9.0, 0, -13.0)]
var double: Node3D  # the hunter as part of the scenery; it leaves its place when it is out hunting
var moons: Array[StandardMaterial3D] = []  # painted ones, that go red then

var _rng := RandomNumberGenerator.new()
var _wood := _material(Color(0.42, 0.28, 0.2))
var _dark_wood := _material(Color(0.24, 0.16, 0.14))
var _stone := _material(Color(0.36, 0.38, 0.42))


func _ready() -> void:
	_rng.seed = 42
	var root := Node3D.new()
	root.name = "Scenery"
	add_child(root)
	_build(root)


## The bell tolls, or the hunt is over. door is where it will come from.
func witching(on: bool, _door: Vector3) -> void:
	if double:
		double.visible = not on


func _build(root: Node3D) -> void:
	var bark := _material(Color(0.2, 0.13, 0.17))
	var leaves := _material(Color(0.16, 0.2, 0.26))
	for i in 46:
		var angle := TAU * i / 46.0 + _rng.randf_range(-0.05, 0.05)
		# Leave a gap for the hut.
		if absf(angle_difference(angle, PI * 0.75)) < 0.3:
			continue
		_tree(root, _on_circle(angle, _rng.randf_range(22.0, 36.0)), bark, leaves)
	_grass(root)
	_mushrooms(root)
	_brambles(root)
	_edge(root, 1.5)
	thrower = Color(0.34, 0.16, 0.42)
	for i in 8:
		_lantern(root, _on_circle(TAU * (i + 0.5) / 8.0, 19.8), bark)
	_hut(root, _on_circle(PI * 0.75, 25.0))
	_broken_moon(root)
	_dial(root)
	for i in 6:
		_moon_stone(get_node("Pillar%d" % (i + 1)), i)


const MOON_WAY := Vector3(0.4, 0.42, -0.81)  # the Moon light shines from there
const MOONLIGHT := Color(0.72, 0.82, 1.0)


## What gave the Moon Ring its name: long ago somebody missed.
func _broken_moon(root: Node3D) -> void:
	var sky := Node3D.new()
	root.add_child(sky)
	var orb := SphereMesh.new()
	orb.radial_segments = 20
	orb.rings = 10
	var face := _sky_light(Color(0.74, 0.76, 0.93))
	var crater := _sky_light(Color(0.52, 0.52, 0.74))
	var chunk := _sky_light(Color(0.62, 0.62, 0.84))
	moons.append_array([face, crater, chunk])
	sky.position = MOON_WAY.normalized() * 92.0
	sky.basis = Basis.looking_at(MOON_WAY)  # +Z is towards the mages
	_add(sky, orb, face, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 23.0)
	for spot: Array in [[Vector3(-4.4, 4.0, 9.4), 4.2], [Vector3(3.6, -3.4, 10.2), 3.0], [Vector3(-3.0, -5.2, 9.5), 2.2], [Vector3(0.4, 1.2, 11.2), 1.6], [Vector3(-7.6, -1.4, 8.2), 1.8]]:
		_add(sky, orb, crater, spot[0], Vector3.ZERO, Vector3(spot[1], spot[1], 0.9))
	# The bite that is gone, and where it went.
	var night := _sky_light(Color(0.14, 0.1, 0.32))
	_add(sky, SpellLooks.rock(3), night, Vector3(7.4, 6.4, 8.0), Vector3(0, 0, 20), Vector3(3.9, 3.3, 3.2))
	_add(sky, SpellLooks.rock(4), night, Vector3(4.6, 8.6, 7.9), Vector3(0, 0, 60), Vector3(2.0, 1.8, 1.8))
	var chunks: Array[Transform3D] = []
	var tilt := Basis.from_euler(Vector3(0.42, 0, -0.42))
	for i in 260:
		var angle := _rng.randf() * TAU
		var out := 18.5 + _rng.randf() * _rng.randf() * 7.0
		var size := 0.25 + 1.1 * pow(_rng.randf(), 3.0)
		chunks.append(Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU).scaled(Vector3(1.3, 0.8, 1.0) * size), tilt * Vector3(sin(angle) * out, _rng.randf_range(-0.4, 0.4), cos(angle) * out)))
	for big: Array in [[0.5, 1.9], [0.85, 1.3], [2.3, 1.5], [4.4, 1.7]]:
		chunks.append(Transform3D(Basis.from_euler(Vector3(big[0], big[0] * 3.0, 0)).scaled(Vector3.ONE * float(big[1])), tilt * Vector3(sin(big[0]) * 20.0, 0, cos(big[0]) * 20.0)))
	_scatter(sky, SpellLooks.rock(2), chunk, chunks)
	for part: MeshInstance3D in sky.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # or the arena lies in its shade
	var stars: Array[Transform3D] = []
	for i in 200:
		var up := _rng.randf_range(0.2, 1.45)
		var turn := _rng.randf() * TAU
		stars.append(Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.2, 0.5)), Vector3(sin(turn) * cos(up), sin(up), cos(turn) * cos(up)) * 125.0))
	_scatter(root, BoxMesh.new(), _sky_light(Color(0.75, 0.75, 1.0)), stars)


## A round stone floor with the eight moons of a month let into it.
func _dial(root: Node3D) -> void:
	var slabs := ShaderMaterial.new()
	slabs.shader = preload("res://shaders/blocks.gdshader")
	slabs.set_shader_parameter("color", Color(0.4, 0.37, 0.52))
	slabs.set_shader_parameter("gap", Color(0.1, 0.07, 0.17))
	slabs.set_shader_parameter("size", Vector2(1.5, 1.1))
	slabs.set_shader_parameter("laid", 3)
	_add(root, _cone(4.55, 4.6, 0.05, 40), slabs, Vector3(0, 0.005, 0))
	var pale := _material(Color(0.5, 0.72, 1.0), 0.5)
	pale.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dark := _material(Color(0.07, 0.05, 0.13))
	for i in 8:
		var where := _on_circle(TAU * i / 8.0, 3.35)
		_add(root, _cone(0.52, 0.52, 0.02, 20), dark, where + Vector3.UP * 0.028)
		_add(root, _moon_phase(i), pale, where + Vector3.UP * 0.045, Vector3(-90, rad_to_deg(TAU * i / 8.0) + 180.0, 0), Vector3.ONE * 0.42)


## Lit part of the moon on day which of eight, in the XY plane; 0 is new and 4 is full.
func _moon_phase(which: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := cos(PI * (which if which <= 4 else 8 - which) / 4.0)  # where the shadow begins: 1 to -1
	var side := 1.0 if which <= 4 else -1.0
	if which == 0:
		edge = 0.86
	for i in 12:
		var spots: Array[Vector3] = []
		for k in 2:
			var angle := -PI / 2.0 + PI * (i + k) / 12.0
			spots.append(Vector3(cos(angle) * side, sin(angle), 0))
			spots.append(Vector3(cos(angle) * side * edge, sin(angle), 0))
		for n: int in [0, 1, 2, 2, 1, 3]:
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(spots[n])
	return tool.commit()


## The pillars were here before the forest. Each keeps one night of the month, and lights up its moon.
func _moon_stone(pillar: Node3D, which: int) -> void:
	var stone := _material([Color(0.42, 0.39, 0.54), Color(0.36, 0.35, 0.5), Color(0.46, 0.41, 0.52)][which % 3])
	var moss := _material(Color(0.16, 0.34, 0.34))
	for part in ["Shaft", "Base", "Cap"]:
		(pillar.get_node(part) as MeshInstance3D).material_override = stone
	var cap := pillar.get_node("Cap") as MeshInstance3D
	cap.rotation_degrees = Vector3(0, _rng.randf_range(-14, 14), _rng.randf_range(2, 5) * (1 if which % 2 else -1))
	for high: float in [0.55, 4.55]:
		_add(pillar, _cone(0.98 - high * 0.028, 1.02 - high * 0.028, 0.24, 10), stone, Vector3(0, high, 0))
	_add(pillar, _blob(), moss, Vector3(0, 0.36, 0), Vector3(0, which * 50, 0), Vector3(2.15, 0.3, 2.0))
	_add(pillar, _blob(), moss, Vector3(0.4, 5.36, 0.3), Vector3.ZERO, Vector3(1.5, 0.22, 1.2))
	var glow := _material(Color(0.5, 0.72, 1.0), 0.8)
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dark := _material(Color(0.09, 0.07, 0.16))
	var inward := rad_to_deg(atan2(-pillar.position.x, -pillar.position.z))
	for i in 2:  # towards the middle, and the other way
		var angle := inward + i * 180.0
		var way := _on_circle(deg_to_rad(angle), 1.0)
		var turn := Vector3(0, angle, 0)
		_add(pillar, _cone(0.66, 0.7, 0.3, 8), stone, way * 0.78 + Vector3.UP * 3.3, Vector3(90, angle, 0))
		_add(pillar, _cone(0.58, 0.58, 0.02, 16), dark, way * 0.935 + Vector3.UP * 3.3, Vector3(90, angle, 0))
		_add(pillar, _moon_phase(which + 1), glow, way * 0.955 + Vector3.UP * 3.3, turn, Vector3.ONE * 0.5)
	for i in 4:
		var where := _on_circle(which + i * 1.7, _rng.randf_range(1.35, 1.8))
		_add(pillar, SpellLooks.rock(i), stone, where + Vector3.UP * 0.08, Vector3(i * 40, i * 70, 0), Vector3.ONE * _rng.randf_range(0.14, 0.3))
	_glow_light(pillar, Vector3(0, 3.4, 0) + pillar.position.direction_to(Vector3.ZERO) * 1.9, MOONLIGHT, 1.3, 5.0)


func _on_circle(angle: float, radius: float) -> Vector3:
	return Vector3(sin(angle) * radius, 0, cos(angle) * radius)


## Which way you look when you start on this spot.
func looks_from(spot: Vector3) -> float:
	return atan2(spot.x, spot.z)


## Wood, stone, bark and iron, all a little worn; what glows stays clean. Things that travel get their wear stuck to
## them with _carry_wear().
func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	elif color.get_luminance() > 0.03:
		wear(m)
	return m


static var _worn: ImageTexture


## Blotches and scratches, laid over things in world space so that no two look the same.
static func wear(m: StandardMaterial3D) -> void:
	if _worn == null:
		const SIDE := 128
		var noise := FastNoiseLite.new()
		noise.seed = 5
		noise.frequency = 0.035
		noise.fractal_octaves = 4
		var blots := noise.get_seamless_image(SIDE, SIDE)
		noise.seed = 11
		noise.frequency = 0.22
		noise.fractal_octaves = 2
		var specks := noise.get_seamless_image(SIDE, SIDE)
		var image := Image.create(SIDE, SIDE, false, Image.FORMAT_RGB8)
		for y in SIDE:
			for x in SIDE:
				var dirt := smoothstep(0.3, 0.68, blots.get_pixel(x, y).r)
				var shade := lerpf(0.66, 0.93, dirt) + 0.2 * (specks.get_pixel(x, y).r - 0.5)
				if specks.get_pixel(x * 5 % SIDE, y / 3).r > 0.74:
					shade += 0.12  # a scratch
				shade = clampf(shade, 0.45, 1.0)
				image.set_pixel(x, y, Color(shade, shade * lerpf(0.95, 1.0, dirt), shade * lerpf(0.9, 1.0, dirt)))
		image.generate_mipmaps()
		_worn = ImageTexture.create_from_image(image)
	m.albedo_texture = _worn
	m.albedo_color = Color(m.albedo_color.r / 0.7, m.albedo_color.g / 0.7, m.albedo_color.b / 0.7, m.albedo_color.a).clamp()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.4


## For what travels, turns or swings: its wear goes along, instead of the world's sliding over it.
func _carry_wear(thing: Node3D) -> void:
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false) + ([thing] if thing is MeshInstance3D else []):
		var skin := part.material_override as StandardMaterial3D
		if skin and skin.uv1_world_triplanar:
			skin = skin.duplicate()
			skin.uv1_world_triplanar = false
			skin.uv1_scale = Vector3.ONE * 1.5
			part.material_override = skin


## Bright whatever the fog does.
func _sky_light(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_color = color
	return m


func _add(parent: Node, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)
	return m


func _cone(top: float, bottom: float, height: float, sides := 7) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


func _blob() -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = 8
	m.rings = 4
	return m


func _tree(parent: Node, where: Vector3, bark: Material, leaves: Material) -> void:
	var tree := Node3D.new()
	tree.position = where
	tree.rotation_degrees = Vector3(_rng.randf_range(-9, 9), _rng.randf_range(0, 360), _rng.randf_range(-9, 9))
	tree.scale = Vector3.ONE * _rng.randf_range(0.8, 1.5)
	parent.add_child(tree)
	_add(tree, _cone(0.28, 0.6, 4.0), bark, Vector3(0, 2, 0))
	_add(tree, _cone(0.12, 0.28, 3.0), bark, Vector3(0.35, 5.3, 0), Vector3(0, 0, -14))
	_add(tree, _cone(0.06, 0.18, 2.6), bark, Vector3(-0.9, 4.6, 0), Vector3(0, 0, 48))
	for i in 5:
		var spot := Vector3(_rng.randf_range(-2, 2), _rng.randf_range(5.5, 7.8), _rng.randf_range(-2, 2))
		_add(tree, _blob(), leaves, spot, Vector3(0, _rng.randf_range(0, 90), 0), Vector3(3.2, 1.7, 3.0) * _rng.randf_range(0.7, 1.2))


func _scatter(parent: Node, mesh: Mesh, material: Material, places: Array[Transform3D]) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _grass(parent: Node) -> void:
	var places: Array[Transform3D] = []
	for i in 5000:
		# Sparse and short inside the ring so it never hides the fight.
		var outside := i > 900
		var distance := _rng.randf_range(radius + 0.9, radius + 15.7) if outside else sqrt(_rng.randf()) * (radius - 0.3)
		var tall := _rng.randf_range(0.5, 1.2) if outside else _rng.randf_range(0.12, 0.28)
		var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)))
		var where := _on_circle(_rng.randf() * TAU, distance) + Vector3.UP * tall * 0.45
		places.append(Transform3D(tilt.scaled_local(Vector3(1, tall, 1)), where))
	_scatter(parent, _cone(0.0, 0.05, 1.0, 3), _material(Color(0.27, 0.27, 0.42)), places)


## A fairy ring of glowing mushrooms marks the edge of the arena.
func _mushrooms(parent: Node) -> void:
	var caps: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	for i in 90:
		var size := _rng.randf_range(0.6, 1.5)
		var where := _on_circle(TAU * i / 90.0 + _rng.randf_range(-0.02, 0.02), radius + 0.05 + _rng.randf_range(-0.15, 0.2))
		stems.append(Transform3D(Basis.from_scale(Vector3.ONE * size), where + Vector3.UP * 0.12 * size))
		caps.append(Transform3D(Basis.from_scale(Vector3.ONE * size), where + Vector3.UP * 0.28 * size))
	_scatter(parent, _cone(0.03, 0.05, 0.26, 6), _material(Color(0.7, 0.65, 0.8)), stems)
	_scatter(parent, _cone(0.02, 0.17, 0.14, 8), _material(Color(0.2, 0.85, 0.8), 1.4), caps)


func _lantern(parent: Node, where: Vector3, wood: Material) -> void:
	var post := Node3D.new()
	post.position = where
	parent.add_child(post)
	post.rotation.y = atan2(where.x, where.z)
	_add(post, _cone(0.07, 0.11, 3.4), wood, Vector3(0, 1.7, 0), Vector3(4, 0, 3))
	_add(post, _cone(0.04, 0.06, 1.1), wood, Vector3(0, 3.3, -0.45), Vector3(80, 0, 0))
	_add(post, _cone(0.01, 0.01, 0.5), wood, Vector3(0, 3.1, -0.9))
	_add(post, _blob(), _material(Color(1.0, 0.62, 0.25), 3.0), Vector3(0, 2.7, -0.9), Vector3.ZERO, Vector3.ONE * 0.42)
	_add(post, _cone(0.05, 0.2, 0.14), wood, Vector3(0, 2.93, -0.9))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.6, -1.0)
	light.light_color = Color(1.0, 0.6, 0.28)
	light.light_energy = 3.0
	light.omni_range = 10.0
	post.add_child(light)


func _hut(parent: Node, where: Vector3) -> void:
	var hut := Node3D.new()
	hut.position = where
	hut.rotation.y = atan2(where.x, where.z)
	parent.add_child(hut)
	var plank := _material(Color(0.33, 0.22, 0.24))
	var glow := _material(Color(1.0, 0.6, 0.25), 2.2)
	var box := BoxMesh.new()
	_add(hut, box, plank, Vector3(0, 1.6, 0), Vector3(0, 0, 2), Vector3(5.5, 3.2, 4))
	var roof := PrismMesh.new()
	_add(hut, roof, _material(Color(0.36, 0.2, 0.38)), Vector3(0.1, 4.3, 0), Vector3(0, 0, -4), Vector3(7.2, 2.6, 5.4))
	_add(hut, box, _material(Color(0.12, 0.08, 0.12)), Vector3(0, 1.1, -2.0), Vector3.ZERO, Vector3(1.1, 2.2, 0.15))
	for side: float in [-1.0, 1.0]:
		_add(hut, box, glow, Vector3(side * 1.75, 1.8, -2.0), Vector3(0, 0, side * 4), Vector3(0.9, 0.9, 0.15))
	_add(hut, box, plank, Vector3(1.7, 5.0, 0.6), Vector3(0, 0, -6), Vector3(0.7, 2.4, 0.7))


# --- Building blocks ---

## One solid wall, drawn as uneven boards.
func _planks(parent: Node3D, where: Vector3, size: Vector3) -> void:
	var rows := maxi(1, roundi(size.y / 0.33))
	var board := BoxMesh.new()
	for i in rows:
		var y := where.y - size.y / 2.0 + size.y * (i + 0.5) / rows
		var jitter := _rng.randf_range(-0.02, 0.02)
		_add(parent, board, _wood if (i + rows) % 2 == 0 else _dark_wood, Vector3(where.x + (jitter if size.x < size.z else 0.0), y, where.z + (jitter if size.z < size.x else 0.0)),
			Vector3.ZERO, Vector3(size.x, size.y / rows - 0.02, size.z))
	var shape := BoxShape3D.new()
	shape.size = size
	_collider(parent, shape, where)


func _solid_box(parent: Node3D, size: Vector3, material: Material, where: Vector3, degrees := Vector3.ZERO) -> void:
	_add(parent, BoxMesh.new(), material, where, degrees, size)
	var shape := BoxShape3D.new()
	shape.size = size
	_collider(parent, shape, where, degrees)


func _tube_shape(size: float, height: float) -> CylinderShape3D:
	var shape := CylinderShape3D.new()
	shape.radius = size
	shape.height = height
	return shape


## The nearest spot where a mage may be. A spot in one of the rooms stays as it is; heights never change.
func confine(where: Vector3) -> Vector3:
	if rooms.is_empty():
		var flat := Vector2(where.x, where.z).limit_length(radius)
		return Vector3(flat.x, where.y, flat.y)
	var best := where
	var nearest := INF
	for room in rooms:
		if where.y < room.position.y or where.y > room.end.y:
			continue
		var inside := Vector3(clampf(where.x, room.position.x, room.end.x), where.y, clampf(where.z, room.position.z, room.end.z))
		var away := inside.distance_squared_to(where)
		if away < nearest:
			nearest = away
			best = inside
	return best


## Where somebody stays who goes there. The lair lets you walk on, and has you fetched.
func keep(where: Vector3) -> Vector3:
	return confine(where)


## Nobody walks through the edge: something stands there. Who leaps over it is thrown back, by something you can see.
func threw_back(who: Player, out: Vector3) -> bool:
	if thrower == Color.TRANSPARENT or out.length() < 0.02 or not _throws(who, out.normalized()):
		return false
	var way := out.normalized()
	who.push(-way * 11.0 - who.velocity * Vector3(1, 0, 1) + Vector3.UP * 3.0)
	var foot := who.global_position * Vector3(1, 0, 1) + way * 0.9
	var tall := maxf(3.4, who.global_position.y + 2.6)
	for i in 5:
		var lash := Node3D.new()  # stands on the ground, or it would grow both ways
		lash.position = foot + way.cross(Vector3.UP) * (i - 2) * 0.42
		add_child(lash)
		_add(lash, _cone(0.0, 0.24, tall, 5), _material(thrower, 0.25), Vector3.UP * tall / 2.0)
		lash.basis = Basis(way.cross(Vector3.UP).normalized(), 0.3 + 0.1 * (i % 2)) * Basis(way, (i - 2) * 0.16)
		var whole := lash.basis
		lash.basis = whole.scaled_local(Vector3(1, 0.05, 1))
		var move := lash.create_tween()
		move.tween_property(lash, "basis", whole, 0.09 + 0.02 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		move.tween_interval(0.25)
		move.tween_property(lash, "basis", whole.scaled_local(Vector3(0.4, 0.03, 0.4)), 0.35)
		move.tween_callback(lash.queue_free)
	Effects.sparks(self, who.chest_position() + way * 0.5, thrower * 1.6, thrower, 14)
	who.game.sounds.play_at("snap", who.global_position)
	return true


## Not when you simply stand against a wall.
func _throws(who: Player, way: Vector3) -> bool:
	if who.is_on_floor() and who.global_position.y < 0.5:
		return false
	var from := who.global_position + Vector3.UP * 0.4
	return who._ray(from, from + way * 1.5, 1 | Player.EDGES).is_empty()


## A row of bushes too thick to push through, from here to there.
func _hedge_row(root: Node3D, from: Vector3, to: Vector3, seed_: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_
	var line := to - from
	var bushes: Array[Transform3D] = []
	var count := int(line.length() / 0.8)
	for i in count:
		var size := luck.randf_range(1.5, 2.5)
		var where := from + line * (i + 0.5) / count + Vector3(luck.randf_range(-0.4, 0.4), size * 0.3, luck.randf_range(-0.4, 0.4))
		bushes.append(Transform3D(Basis.from_euler(Vector3(luck.randf(), luck.randf() * TAU, 0)).scaled_local(Vector3(size, size * 0.85, size)), where))
	_scatter(root, _blob(), _material(Color(0.07, 0.13, 0.12)), bushes)
	var shape := BoxShape3D.new()
	shape.size = Vector3(maxf(0.9, absf(line.x)), 2.4, maxf(0.9, absf(line.z)))
	_collider(root, shape, from + line / 2.0 + Vector3.UP * 1.2, Vector3.ZERO, Player.EDGES)


## What makes the edge solid, for mages only: shots, pests and your camera pass.
func _edge(root: Node3D, high: float) -> void:
	var parts := 48
	var shape := BoxShape3D.new()
	shape.size = Vector3(TAU * (radius + 0.8) / parts + 0.1, high, 0.8)
	for i in parts:
		var angle := TAU * i / parts
		_collider(root, shape, _on_circle(angle, radius + 0.75) + Vector3.UP * high / 2.0, Vector3(0, rad_to_deg(angle), 0), Player.EDGES)


## Thorns behind the ring of mushrooms, higher than you can jump.
func _brambles(root: Node3D) -> void:
	var before := _rng.state
	var bushes: Array[Transform3D] = []
	var arms: Array[Transform3D] = []
	var thorns: Array[Transform3D] = []
	for i in 120:
		var angle := TAU * i / 120.0
		var size := _rng.randf_range(1.2, 1.75)
		bushes.append(Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, 0)).scaled_local(Vector3(size, size * 0.85, size)), _on_circle(angle, radius + 1.0 + _rng.randf_range(-0.1, 0.4)) + Vector3.UP * size * 0.32))
	for i in 150:
		var angle := TAU * i / 150.0
		var lean := Basis.from_euler(Vector3(_rng.randf_range(-0.7, 0.3), angle + _rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.9, 0.9)))
		var tall := _rng.randf_range(1.2, 2.3)
		var foot := _on_circle(angle, radius + _rng.randf_range(0.6, 1.2))
		arms.append(Transform3D(lean.scaled_local(Vector3(1, tall, 1)), foot + lean.y * tall / 2.0))
		for k in 4:
			var out := lean * Basis.from_euler(Vector3(0, k * 2.1, 0)) * Basis.from_euler(Vector3(1.2, 0, 0))
			thorns.append(Transform3D(out, foot + lean.y * tall * (0.3 + 0.18 * k) + out.y * 0.1))
	_scatter(root, _blob(), _material(Color(0.13, 0.1, 0.22)), bushes)
	_scatter(root, _cone(0.02, 0.075, 1.0, 5), _material(Color(0.3, 0.17, 0.33)), arms)
	_scatter(root, _cone(0.0, 0.045, 0.24, 4), _material(Color(0.6, 0.42, 0.62)), thorns)
	_rng.state = before


func _collider(parent: Node3D, shape: Shape3D, where: Vector3, degrees := Vector3.ZERO, layer := 1) -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.collision_layer = layer
	body.position = where
	body.rotation_degrees = degrees
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	parent.add_child(body)


func _glow_light(parent: Node3D, where: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = where
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	parent.add_child(light)
	return light


## Returns the liquid's material and the light over it, so both can change colour.
func _cauldron(root: Node3D, where: Vector3) -> Array:
	var pot := Node3D.new()
	pot.position = where
	root.add_child(pot)
	var liquid := _material(Color(0.3, 1.0, 0.4), 2.2)
	var iron := _material(Color(0.1, 0.1, 0.13))
	_add(pot, _blob(), iron, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1.35, 1.0, 1.35))
	_add(pot, _cone(0.66, 0.56, 0.2, 12), iron, Vector3(0, 0.86, 0))
	_add(pot, _cone(0.55, 0.55, 0.04, 12), liquid, Vector3(0, 0.96, 0))
	_collider(pot, _tube_shape(0.62, 1.0), Vector3(0, 0.5, 0))
	var bubbles := Effects._particles(Color(0.35, 1.0, 0.45), 0.07)
	bubbles.amount = 14
	bubbles.lifetime = 1.1
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.35
	bubbles.direction = Vector3.UP
	bubbles.spread = 15.0
	bubbles.gravity = Vector3.ZERO
	bubbles.initial_velocity_min = 0.3
	bubbles.initial_velocity_max = 0.8
	bubbles.position.y = 0.95
	pot.add_child(bubbles)
	var light := _glow_light(pot, Vector3(0, 1.6, 0), Color(0.35, 1.0, 0.5), 3.0, 9.0)
	return [liquid, light]


## A swirling gate, with a carving on top that says where it goes.
func _portal(root: Node3D, portal: Dictionary) -> Node3D:
	var gate := Node3D.new()
	gate.position = portal.where
	gate.rotation_degrees.y = portal.turn
	root.add_child(gate)
	var middle := Vector3(0, 1.75, -0.35)
	var disc := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.5, 3.1)
	disc.mesh = quad
	disc.position = middle
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var swirl := ShaderMaterial.new()
	swirl.shader = preload("res://shaders/portal.gdshader")
	swirl.set_shader_parameter("color", portal.color)
	disc.material_override = swirl
	gate.add_child(disc)
	var rune := _material(portal.color, 2.0)
	for i in 16:  # an arch of uneven stones
		var angle := TAU * i / 16.0
		var where := middle + Vector3(sin(angle) * 1.38, cos(angle) * 1.68, 0.05)
		_add(gate, BoxMesh.new(), _stone, where, Vector3(0, 0, -rad_to_deg(angle) + _rng.randf_range(-5, 5)), Vector3(0.62, 0.36, 0.42) * _rng.randf_range(0.92, 1.12))
		if i % 4 == 2:
			_add(gate, BoxMesh.new(), rune, where + Vector3(0, 0, 0.24), Vector3(0, 0, 45), Vector3(0.14, 0.14, 0.03))
	_glow_light(gate, Vector3(0, 1.8, 0.9), portal.color, 2.2, 5.5)
	var emblem := Node3D.new()
	emblem.position = Vector3(0, 4.1, 0.05)
	gate.add_child(emblem)
	_emblem(emblem, portal.to)
	return gate


## A small carving over each portal, so you can tell them apart from across the hall.
func _emblem(top: Node3D, to: String) -> void:
	match to:
		"duel 0":  # a crescent moon
			_add(top, _blob(), _material(Color(0.85, 0.82, 1.0), 1.6), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.75)
			_add(top, _blob(), _material(Color(0.12, 0.09, 0.18)), Vector3(0.2, 0.08, 0.2), Vector3.ZERO, Vector3.ONE * 0.66)
		"duel 1":  # a tree
			_add(top, _cone(0.07, 0.09, 0.4), _dark_wood, Vector3(0, -0.2, 0))
			for i in 3:
				_add(top, _cone(0.0, 0.42 - i * 0.09, 0.4), _material(Color(0.25, 0.75, 0.4), 0.7), Vector3(0, 0.1 + i * 0.22, 0))
		"duel 2":  # a cactus against the moon
			_add(top, _cone(0.46, 0.46, 0.04, 18), _material(Color(1.0, 0.7, 0.4), 1.3), Vector3(0, 0.08, -0.1), Vector3(90, 0, 0))
			var green := _material(Color(0.12, 0.4, 0.22), 0.3)
			for part: Array in [[Vector3(0, 0.02, 0), 0.075, 0.75], [Vector3(-0.22, 0.12, 0), 0.055, 0.26], [Vector3(0.22, 0.2, 0), 0.055, 0.26]]:
				_add(top, _cone(part[1], part[1], part[2], 8), green, part[0])
			_add(top, _cone(0.05, 0.05, 0.24, 8), green, Vector3(-0.12, 0.02, 0), Vector3(0, 0, 90))
			_add(top, _cone(0.05, 0.05, 0.24, 8), green, Vector3(0.12, 0.1, 0), Vector3(0, 0, 90))
		"duel 3":  # a snowflake
			var frost := _material(Color(0.75, 0.93, 1.0), 1.3)
			for i in 3:
				_add(top, BoxMesh.new(), frost, Vector3(0, 0.04, 0), Vector3(0, 0, i * 60), Vector3(0.07, 0.95, 0.07))
			for i in 6:
				for side: float in [-1.0, 1.0]:
					var way := Vector3.UP.rotated(Vector3.BACK, i * TAU / 6.0)
					_add(top, BoxMesh.new(), frost, Vector3(0, 0.04, 0) + way * 0.33 + way.rotated(Vector3.BACK, side * PI / 2.0) * 0.07, Vector3(0, 0, i * 60 - side * 50), Vector3(0.05, 0.2, 0.05))
		"duel 4":  # the television tower
			var pale := _material(Color(0.85, 0.85, 0.95), 0.6)
			_add(top, _cone(0.03, 0.09, 0.7), pale, Vector3(0, -0.12, 0))
			_add(top, _blob(), _material(Color(1.0, 0.8, 0.3), 1.4), Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE * 0.3)
			for i in 3:
				_add(top, _cone(0.024, 0.028, 0.13), pale if i % 2 else _material(Color(0.95, 0.12, 0.1), 1.0), Vector3(0, 0.4 + i * 0.13, 0))
		"duel 5":  # a gladiator's helmet
			var bronze := _material(Color(0.95, 0.62, 0.22), 0.7)
			_add(top, _blob(), bronze, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(0.6, 0.6, 0.5))
			_add(top, _cone(0.3, 0.24, 0.32, 9), bronze, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(1, 1, 0.85))
			_add(top, _cone(0.42, 0.42, 0.04, 14), bronze, Vector3(0, 0.02, 0.02), Vector3(8, 0, 0))
			for side: float in [-1.0, 1.0]:
				_add(top, BoxMesh.new(), _material(Color(0.03, 0.02, 0.03)), Vector3(side * 0.1, -0.1, 0.24), Vector3(0, side * 22, 0), Vector3(0.12, 0.09, 0.04))
			for i in 5:
				var angle := -0.9 + i * 0.45
				_add(top, BoxMesh.new(), _material(Color(0.9, 0.12, 0.2), 0.9), Vector3(sin(angle) * 0.36, 0.08 + cos(angle) * 0.38, 0), Vector3(0, 0, -rad_to_deg(angle)), Vector3(0.18, 0.22, 0.09))
		"online":  # two mages' hats
			for side: float in [-1.0, 1.0]:
				var cloth := _material(Color(0.95, 0.5, 0.15) if side < 0.0 else Color(0.2, 0.7, 0.58), 0.6)
				_add(top, _cone(0.0, 0.2, 0.62), cloth, Vector3(0.36 * side, 0.08, 0), Vector3(0, 0, -10 * side))
				_add(top, _cone(0.34, 0.34, 0.05, 12), cloth, Vector3(0.32 * side, -0.22, 0), Vector3(12, 0, -10 * side))
		"training":  # a target
			for ring: Array in [[0.42, Color(0.85, 0.8, 0.7)], [0.28, Color(0.7, 0.15, 0.15)], [0.13, Color(0.85, 0.8, 0.7)]]:
				_add(top, _cone(ring[0], ring[0], 0.06, 16), _material(ring[1], 0.4), Vector3(0, 0, (0.42 - ring[0]) * 0.2), Vector3(90, 0, 0))
		"home":  # a little house
			var plaster := _material(Color(0.95, 0.75, 0.5), 0.7)
			_add(top, BoxMesh.new(), plaster, Vector3(0, -0.14, 0), Vector3.ZERO, Vector3(0.55, 0.42, 0.3))
			_add(top, _cone(0.0, 0.52, 0.42, 4), _material(Color(0.6, 0.2, 0.15), 0.5), Vector3(0, 0.28, 0), Vector3(0, 45, 0))
			_add(top, BoxMesh.new(), _dark_wood, Vector3(0, -0.22, 0.15), Vector3.ZERO, Vector3(0.15, 0.26, 0.04))
		"rematch":  # crossed wands
			for side: float in [-1.0, 1.0]:
				_add(top, _cone(0.035, 0.055, 0.95), _wood, Vector3.ZERO, Vector3(0, 0, 45 * side))
				_add(top, _blob(), _material(Color(1.0, 0.55, 0.2) if side < 0.0 else Color(0.4, 0.8, 1.0), 2.0), Vector3(-0.36 * side, 0.36, 0), Vector3.ZERO, Vector3.ONE * 0.2)
