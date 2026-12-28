@tool
class_name HighMoon
extends Arena
## A haunted frontier town at dusk. One street to duel in, a saloon you can walk through on one side
## and the hex marshal's office, with a roof you can climb, on the other. Mirrored along Z, so it is fair.

const SALOON := Vector3(-12.5, 0, 0)
const OFFICE := Vector3(13.2, 0, 0)
const ROOF := 3.4  # height of the office roof
const EMBER := Color(1.0, 0.62, 0.25)
const HEX := Color(0.75, 0.4, 1.0)
const BREW := Color(0.35, 1.0, 0.5)

var _canvas: StandardMaterial3D
var _cactus_green: StandardMaterial3D
var _bone: StandardMaterial3D
var _iron: StandardMaterial3D
var _weeds: Array[Node3D] = []


func _init() -> void:
	radius = 22.0
	tune = "showdown"
	spawns = [Vector3(0, 0, 15), Vector3(0, 0, -15)]
	# In the saloon, in the middle of the street and up on the office roof.
	stands = [SALOON + Vector3(0.6, 0, 0), Vector3.ZERO, OFFICE + Vector3.UP * ROOF]
	item_pairs = [Vector3(17.5, 0, 12), Vector3(-18, 0, 11)]
	finds = ["lasso"]
	prize = "pistol"
	prize_spot = Vector3(-19.5, 0, 0)  # behind the saloon
	corners = [Vector3(-8.5, 0, 13.5), Vector3(9, 0, -13), Vector3(9, 0, 13), Vector3(-8.5, 0, -13.5)]
	hunter = "gunslinger"
	hunter_doors = [Vector3(12.2, 0, 11.2), Vector3(12.2, 0, -11.2)]  # one of the graves
	test_stands = []
	for i in 7:
		test_stands.append(_on_circle(TAU * (i + 0.5) / 7.0, 3.2))


func _build(root: Node3D) -> void:
	_wood = _material(Color(0.6, 0.4, 0.27))
	_dark_wood = _material(Color(0.4, 0.25, 0.19))
	_stone = _material(Color(0.5, 0.42, 0.44))
	_canvas = _material(Color(0.85, 0.75, 0.6))
	_cactus_green = _material(Color(0.2, 0.42, 0.28))
	_bone = _material(Color(0.9, 0.84, 0.72))
	_iron = _material(Color(0.14, 0.12, 0.16))
	_horizon(root)
	_town(root)
	_fence(root)
	_edge(root, 1.35)
	thrower = Color(0.2, 0.42, 0.2)  # cactus
	_star(root)
	_saloon(root)
	_office(root)
	for side: float in [1.0, -1.0]:
		_water_tower(root, Vector3(-13.2, 0, 13.4 * side))
		_graves(root, side)
		_wagon(root, Vector3(4.4, 0, 8.6 * side), 14.0 * side)
		_trough(root, Vector3(-6.4, 0, 9.2 * side))
		_barrel(root, Vector3(-7.4, 0, 5.6 * side))
		_barrel(root, Vector3(-6.7, 0, 6.0 * side))
		_solid_box(root, Vector3(1.1, 1.1, 1.1), _wood, Vector3(7.6, 0.55, 3.4 * side), Vector3(0, 12 * side, 0))
		_solid_box(root, Vector3(0.8, 0.8, 0.8), _dark_wood, Vector3(7.7, 1.5, 3.4 * side), Vector3(0, -20 * side, 0))
		_cactus(root, Vector3(6.8, 0, 17.0 * side), 1.2, true)
		_cactus(root, Vector3(-6.0, 0, 17.6 * side), 1.0, true)
		_cactus(root, Vector3(-18.6, 0, 7.6 * side), 1.3, true)
		_street_lamp(root, Vector3(-3.6, 0, 13.0 * side))
	_scrub(root)
	_dust(root)
	for i in 4:
		_weeds.append(_tumbleweed(root, Vector3([-1.9, 2.0, 24.5, -24.0][i], 0, i * 11.0 - 20.0)))
		_carry_wear(_weeds[-1])


## The wind blows tumbleweeds down the street. They are only scenery.
func _process(delta: float) -> void:
	for i in _weeds.size():
		var weed := _weeds[i]
		weed.position.z += delta * (2.6 + i * 0.5)
		if weed.position.z > 32.0:
			weed.position.z = -32.0
		weed.position.y = 0.42 + absf(sin(weed.position.z * 0.9 + i)) * 0.35
		weed.rotate_x(delta * 5.0)


# --- Far away ---

func _horizon(root: Node3D) -> void:
	var moon := _material(Color(1.0, 0.86, 0.66), 1.3)
	var crater := _material(Color(0.9, 0.68, 0.52), 1.0)
	for m: StandardMaterial3D in [moon, crater]:
		m.disable_fog = true
		moons.append(m)
	var centre := Vector3(-9, 23, -66)
	var ball := SphereMesh.new()
	_add(root, ball, moon, centre, Vector3.ZERO, Vector3.ONE * 25.0)
	for spot: Vector3 in [Vector3(-4, 4, 3.4), Vector3(4.5, -1.5, 2.2), Vector3(-2, -5, 2.4), Vector3(3, 6, 1.7), Vector3(-7.5, -1, 1.8)]:
		var out := Vector3(spot.x, spot.y, sqrt(12.4 * 12.4 - spot.x * spot.x - spot.y * spot.y))
		_add(root, ball, crater, centre + out * 0.985, Vector3.ZERO, Vector3.ONE * spot.z)
	var rock := _material(Color(0.62, 0.3, 0.25))
	var band := _material(Color(0.74, 0.42, 0.3))
	for i in 11:
		var where := _on_circle(TAU * i / 11.0 + 0.45, _rng.randf_range(48.0, 60.0))
		var wide := _rng.randf_range(4.0, 8.0)
		var tall := _rng.randf_range(8.0, 15.0)
		_add(root, _cone(wide * 1.25, wide * 1.8, tall * 0.4, 9), rock, where + Vector3.UP * tall * 0.2)
		_add(root, _cone(wide, wide * 1.1, tall * 0.25, 9), band, where + Vector3.UP * tall * 0.5)
		_add(root, _cone(wide * 0.85, wide * 0.95, tall * 0.4, 9), rock, where + Vector3.UP * tall * 0.8)
	for i in 34:
		_cactus(root, _on_circle(_rng.randf() * TAU, _rng.randf_range(33.0, 46.0)), _rng.randf_range(0.9, 1.9), false)


## Empty houses round the edge, with someone still burning candles in them.
func _town(root: Node3D) -> void:
	var paints: Array[Color] = [Color(0.55, 0.32, 0.28), Color(0.36, 0.42, 0.45), Color(0.6, 0.46, 0.28), Color(0.45, 0.32, 0.45)]
	var i := 0
	for degrees: float in [22.0, 40.0, 58.0, 90.0, 122.0, 140.0, 158.0, 202.0, 220.0, 238.0, 270.0, 302.0, 320.0, 338.0]:
		var angle := deg_to_rad(degrees)
		var house := Node3D.new()
		house.position = _on_circle(angle, 28.0)
		house.rotation.y = angle + PI
		root.add_child(house)
		_house(house, _material(paints[i % 4]), _rng.randf_range(4.6, 6.6), i % 3)
		i += 1


func _house(house: Node3D, paint: Material, tall: float, style: int) -> void:
	var box := BoxMesh.new()
	var glow := _material(HEX if style == 1 else EMBER, 2.0)
	_add(house, box, paint, Vector3(0, tall * 0.4, -1.6), Vector3.ZERO, Vector3(6.2, tall * 0.8, 3.2))
	_add(house, box, paint, Vector3(0, tall / 2.0, 0.1), Vector3(0, 0, _rng.randf_range(-1.5, 1.5)), Vector3(6.6, tall, 0.25))
	_add(house, box, _dark_wood, Vector3(0, tall, 0.15), Vector3.ZERO, Vector3(7.0, 0.3, 0.5))
	if style != 0:
		_add(house, box, paint, Vector3(0, tall + 0.5, 0.1), Vector3.ZERO, Vector3(3.2, 0.9, 0.25))
		_add(house, box, _dark_wood, Vector3(0, tall + 1.0, 0.15), Vector3.ZERO, Vector3(3.6, 0.22, 0.5))
	_add(house, box, _dark_wood, Vector3(0, 1.1, 0.25), Vector3.ZERO, Vector3(1.2, 2.2, 0.1))
	_add(house, box, _dark_wood, Vector3(0, 2.75, 1.0), Vector3(12, 0, 0), Vector3(6.8, 0.12, 2.0))
	for x: float in [-3.1, 3.1]:
		_add(house, box, _dark_wood, Vector3(x, 1.3, 1.8), Vector3.ZERO, Vector3(0.16, 2.6, 0.16))
	for x: float in [-2.0, 2.0]:
		for y: float in [1.4, tall - 1.1]:
			_add(house, box, glow if _rng.randf() < 0.65 else _iron, Vector3(x, y, 0.25), Vector3.ZERO, Vector3(0.9, 1.1, 0.06))
			_add(house, box, _dark_wood, Vector3(x, y, 0.29), Vector3.ZERO, Vector3(0.08, 1.1, 0.05))


## A rail fence with candlelit skulls marks the edge of the arena.
func _fence(root: Node3D) -> void:
	var box := BoxMesh.new()
	var posts := 56
	for i in posts:
		var angle := TAU * i / posts
		var where := _on_circle(angle, radius + 0.7)
		var next := _on_circle(angle + TAU / posts, radius + 0.7)
		_add(root, box, _dark_wood, where + Vector3.UP * 0.6, Vector3(_rng.randf_range(-4, 4), rad_to_deg(angle), _rng.randf_range(-4, 4)), Vector3(0.2, 1.3, 0.2))
		for y: float in [0.45, 0.95]:
			_add(root, box, _wood, (where + next) / 2.0 + Vector3.UP * (y + _rng.randf_range(-0.05, 0.05)), Vector3(0, rad_to_deg(angle + PI / posts), _rng.randf_range(-3, 3)), Vector3(where.distance_to(next) + 0.1, 0.13, 0.07))
		if i % 7 == 0:
			_skull(root, where + Vector3.UP * 1.42, rad_to_deg(angle) + 180.0, HEX)
			_glow_light(root, where * 0.96 + Vector3.UP * 1.6, HEX, 1.6, 5.0)


# --- The street ---

## A marshal's badge as wide as the street, drawn the way a sorcerer would.
func _star(root: Node3D) -> void:
	var rune := _material(Color(1.0, 0.66, 0.2), 1.7)
	for size: float in [3.9, 3.6]:
		var ring := TorusMesh.new()
		ring.outer_radius = size
		ring.inner_radius = size - 0.07
		ring.rings = 64
		_add(root, ring, rune, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	for i in 5:
		var tip := _on_circle(TAU * i / 5.0 + PI / 2.0, 3.3)
		var way := tip.normalized()
		for turn: float in [-1.0, 1.0]:  # the outline of a star, not crossing lines
			_line(root, rune, tip, _on_circle(TAU * (i + 0.5 * turn) / 5.0 + PI / 2.0, 1.4))
			_line(root, rune, way * 1.0, _on_circle(TAU * (i + turn) / 5.0 + PI / 2.0, 1.0))
		_add(root, _cone(0.16, 0.16, 0.03, 12), rune, way * 3.42 + Vector3.UP * 0.02)


func _line(root: Node3D, material: Material, from: Vector3, to: Vector3) -> void:
	_add(root, BoxMesh.new(), material, (from + to) / 2.0 + Vector3.UP * 0.01, Vector3(0, rad_to_deg(atan2(to.x - from.x, to.z - from.z)), 0), Vector3(0.07, 0.03, from.distance_to(to)))


func _wagon(root: Node3D, where: Vector3, turn: float) -> void:
	var wagon := Node3D.new()
	wagon.position = where
	wagon.rotation_degrees.y = turn
	root.add_child(wagon)
	_solid_box(wagon, Vector3(1.7, 0.75, 3.5), _wood, Vector3(0, 0.95, 0))
	_add(wagon, _cone(1.0, 1.0, 3.3, 14), _canvas, Vector3(0, 1.5, 0), Vector3(90, 0, 0), Vector3(1, 1, 1.15))
	_collider(wagon, _tube_shape(1.0, 3.3), Vector3(0, 1.5, 0), Vector3(90, 0, 0))
	# Below the bed too, so nobody shoots or crawls under it.
	var under := BoxShape3D.new()
	under.size = Vector3(1.7, 0.6, 3.5)
	_collider(wagon, under, Vector3(0, 0.3, 0))
	for x: float in [-0.95, 0.95]:
		for z: float in [-1.15, 1.15]:
			var rim := TorusMesh.new()
			rim.outer_radius = 0.6
			rim.inner_radius = 0.48
			rim.rings = 16
			_add(wagon, rim, _dark_wood, Vector3(x, 0.6, z), Vector3(0, 0, 90))
			for i in 3:
				_add(wagon, BoxMesh.new(), _dark_wood, Vector3(x, 0.6, z), Vector3(i * 60, 0, 0), Vector3(0.07, 1.1, 0.07))
	# A moon painted on the canvas, facing the street.
	_add(wagon, _cone(0.42, 0.42, 0.04, 14), _material(HEX, 1.2), Vector3(-1.02, 1.6, 0), Vector3(0, 0, 90))
	_add(wagon, _cone(0.36, 0.36, 0.05, 14), _canvas, Vector3(-1.025, 1.7, 0.18), Vector3(0, 0, 90))


## Mages do not ride horses: brooms wait at the rail.
func _trough(root: Node3D, where: Vector3) -> void:
	_solid_box(root, Vector3(0.8, 0.7, 2.6), _dark_wood, where + Vector3.UP * 0.35)
	_add(root, BoxMesh.new(), _material(BREW, 1.3), where + Vector3.UP * 0.69, Vector3.ZERO, Vector3(0.6, 0.06, 2.4))
	var straw := _material(Color(0.8, 0.6, 0.28))
	for z: float in [-1.4, 1.4]:
		_add(root, _cone(0.07, 0.08, 1.3), _dark_wood, where + Vector3(-1.0, 0.65, z))
	_add(root, _cone(0.06, 0.06, 3.1), _wood, where + Vector3(-1.0, 1.2, 0), Vector3(90, 0, 0))
	for i in 3:
		var broom := Node3D.new()
		broom.position = where + Vector3(-1.15, 0, -0.85 + i * 0.85)
		broom.rotation_degrees = Vector3(_rng.randf_range(-6, 6), 0, -12)
		root.add_child(broom)
		_add(broom, _cone(0.03, 0.03, 1.5), _wood, Vector3(0, 1.2, 0))
		_add(broom, _cone(0.05, 0.2, 0.55), straw, Vector3(0, 0.3, 0))


func _barrel(root: Node3D, where: Vector3) -> void:
	_add(root, _cone(0.36, 0.42, 0.5, 12), _wood, where + Vector3.UP * 0.75)
	_add(root, _cone(0.42, 0.36, 0.5, 12), _wood, where + Vector3.UP * 0.25)
	for y: float in [0.2, 0.8]:
		_add(root, _cone(0.42, 0.42, 0.07, 12), _iron, where + Vector3.UP * y)
	_collider(root, _tube_shape(0.42, 1.0), where + Vector3.UP * 0.5)


func _street_lamp(root: Node3D, where: Vector3) -> void:
	_add(root, _cone(0.06, 0.1, 3.0), _iron, where + Vector3.UP * 1.5)
	_add(root, _blob(), _material(EMBER, 3.0), where + Vector3.UP * 3.15, Vector3.ZERO, Vector3.ONE * 0.4)
	_add(root, _cone(0.03, 0.28, 0.2), _iron, where + Vector3.UP * 3.42)
	_glow_light(root, where + Vector3.UP * 3.0, EMBER, 3.0, 9.0)


# --- Saloon: a doorway at each end and one onto the street ---

func _saloon(root: Node3D) -> void:
	var hall := Node3D.new()
	hall.position = SALOON
	root.add_child(hall)
	var box := BoxMesh.new()
	var half := Vector2(4.0, 4.5)
	var tall := 3.2
	for side: float in [1.0, -1.0]:
		# The ends, with a doorway each
		_planks(hall, Vector3(-2.375, tall / 2.0, half.y * side), Vector3(3.25, tall, 0.2))
		_planks(hall, Vector3(2.375, tall / 2.0, half.y * side), Vector3(3.25, tall, 0.2))
		_planks(hall, Vector3(0, 2.8, half.y * side), Vector3(1.5, 0.8, 0.2))
		# The front: doorway in the middle, then a window on each side you can shoot through
		_planks(hall, Vector3(half.x, tall / 2.0, 1.45 * side), Vector3(0.2, tall, 0.9))
		_planks(hall, Vector3(half.x, 0.5, 2.7 * side), Vector3(0.2, 1.0, 1.6))
		_planks(hall, Vector3(half.x, 2.8, 2.7 * side), Vector3(0.2, 0.8, 1.6))
		_planks(hall, Vector3(half.x, tall / 2.0, 4.0 * side), Vector3(0.2, tall, 1.0))
		# Swing doors: they hang open and stop nothing
		_add(hall, box, _wood, Vector3(half.x + 0.35, 1.15, 0.95 * side), Vector3(0, -20 * side, 0), Vector3(0.7, 1.1, 0.07))
		# A round table with a hand of glowing cards over it
		var table := Vector3(1.9, 0, 2.9 * side)
		_add(hall, _cone(0.75, 0.75, 0.1, 14), _wood, table + Vector3.UP * 0.85)
		_add(hall, _cone(0.1, 0.3, 0.8), _dark_wood, table + Vector3.UP * 0.4)
		_collider(hall, _tube_shape(0.72, 0.9), table + Vector3.UP * 0.45)
		for i in 5:
			_add(hall, box, _material(HEX if i % 2 else EMBER, 1.5), table + Vector3((i - 2) * 0.22, 1.3 + 0.07 * (2 - absi(i - 2)), 0), Vector3(0, 0, (2 - i) * 10), Vector3(0.17, 0.27, 0.02))
		_add(hall, box, _dark_wood, Vector3(half.x + 2.0, 1.55, 4.3 * side), Vector3.ZERO, Vector3(0.18, 3.1, 0.18))
		_collider(hall, _tube_shape(0.12, 3.1), Vector3(half.x + 2.0, 1.55, 4.3 * side))
	_planks(hall, Vector3(half.x, 2.8, 0), Vector3(0.2, 0.8, 2.0))
	_planks(hall, Vector3(-half.x, tall / 2.0, 0), Vector3(0.2, tall, 9.2))
	_solid_box(hall, Vector3(8.3, 0.2, 9.4), _dark_wood, Vector3(0, tall + 0.1, 0))
	_solid_box(hall, Vector3(2.4, 0.15, 9.2), _dark_wood, Vector3(half.x + 1.2, tall + 0.05, 0))
	# The tall false front, stepped at the top
	_planks(hall, Vector3(half.x, 4.6, 0), Vector3(0.25, 2.5, 9.4))
	_planks(hall, Vector3(half.x, 6.25, 0), Vector3(0.25, 0.8, 4.6))
	_add(hall, box, _dark_wood, Vector3(half.x, 6.75, 0), Vector3.ZERO, Vector3(0.6, 0.22, 5.0))
	for z: float in [-3.4, 3.4]:
		_add(hall, box, _dark_wood, Vector3(half.x, 5.95, z), Vector3.ZERO, Vector3(0.55, 0.2, 2.7))
		_add(hall, box, _material(HEX, 1.6), Vector3(half.x + 0.14, 4.5, z), Vector3.ZERO, Vector3(0.06, 1.1, 0.9))
	# The sign: a bubbling brew
	var sign := Node3D.new()
	sign.position = Vector3(half.x + 0.35, 5.0, 0)
	hall.add_child(sign)
	_add(sign, _blob(), _iron, Vector3.ZERO, Vector3.ZERO, Vector3(0.5, 1.4, 1.7))
	_add(sign, _cone(0.8, 0.8, 0.16, 14), _iron, Vector3(0, 0.55, 0), Vector3.ZERO, Vector3(0.35, 1, 1))
	for i in 5:
		_add(sign, _blob(), _material(BREW, 2.2), Vector3(0.05, 0.75 + 0.22 * (i % 3), -0.5 + i * 0.25), Vector3.ZERO, Vector3.ONE * (0.3 - 0.03 * i))
	_glow_light(hall, Vector3(half.x + 1.5, 5.4, 0), BREW, 2.0, 6.0)
	for i in 15:  # floorboards, out to the edge of the porch
		_add(hall, box, _wood if i % 2 else _dark_wood, Vector3(1.2, 0.0, -4.25 + i * 0.607), Vector3.ZERO, Vector3(10.4, 0.03, 0.59))
	# Bar and bottles
	_solid_box(hall, Vector3(0.7, 1.05, 5.0), _dark_wood, Vector3(-2.3, 0.525, 0))
	_add(hall, box, _wood, Vector3(-2.3, 1.08, 0), Vector3.ZERO, Vector3(0.95, 0.1, 5.3))
	for level in 3:
		_add(hall, box, _dark_wood, Vector3(-3.7, 1.2 + level * 0.6, 0), Vector3.ZERO, Vector3(0.35, 0.06, 6.0))
		for i in 11:
			_add(hall, _cone(0.03, 0.1, 0.36), _material(Color.from_hsv(_rng.randf(), 0.7, 1.0), 1.3), Vector3(-3.7, 1.42 + level * 0.6, -2.7 + i * 0.54))
	# A crystal ball on the bar
	_add(hall, _blob(), _material(HEX, 1.8), Vector3(-2.3, 1.36, 1.6), Vector3.ZERO, Vector3.ONE * 0.45)
	_glow_light(hall, Vector3(0.2, 2.6, 0), EMBER, 3.5, 9.0)


# --- Marshal's office: solid, with a ramp up to the roof at each end ---

func _office(root: Node3D) -> void:
	var office := Node3D.new()
	office.position = OFFICE
	root.add_child(office)
	var box := BoxMesh.new()
	var half := Vector2(3.0, 3.2)
	for side: float in [1.0, -1.0]:
		_planks(office, Vector3(0, ROOF / 2.0 - 0.1, (half.y - 0.1) * side), Vector3(half.x * 2.0, ROOF - 0.2, 0.2))
		_planks(office, Vector3((half.x - 0.1) * side, ROOF / 2.0 - 0.1, 0), Vector3(0.2, ROOF - 0.2, half.y * 2.0 - 0.4))
	_solid_box(office, Vector3(half.x * 2.0, 0.2, half.y * 2.0), _wood, Vector3(0, ROOF - 0.1, 0))
	for i in 10:
		_add(office, box, _dark_wood, Vector3(-2.7 + i * 0.6, ROOF + 0.002, 0), Vector3.ZERO, Vector3(0.04, 0.012, half.y * 2.0))
	# Low in front, to shoot over. High at the back.
	_planks(office, Vector3(-half.x + 0.08, ROOF + 0.32, 0), Vector3(0.16, 0.65, half.y * 2.0))
	_planks(office, Vector3(half.x - 0.08, ROOF + 1.0, 0), Vector3(0.16, 2.0, half.y * 2.0))
	for side: float in [1.0, -1.0]:
		_planks(office, Vector3(1.6, ROOF + 0.32, (half.y - 0.08) * side), Vector3(2.6, 0.65, 0.14))
		# Ramp, 5.2 m along the ground
		var run := 5.2
		var slope := atan2(ROOF, run)
		var tilt := Vector3(rad_to_deg(slope) * side, 0, 0)
		var normal := Vector3(0, cos(slope), sin(slope) * side)
		var middle := Vector3(-1.3, ROOF / 2.0, (half.y + run / 2.0) * side)
		_solid_box(office, Vector3(2.4, 0.2, Vector2(ROOF, run).length()), _wood, middle - normal * 0.1, tilt)
		for i in 11:
			var along := (i + 0.5) / 11.0 - 0.5
			_add(office, box, _dark_wood, middle + Vector3(0, -ROOF * along, run * along * side) + normal * 0.03, tilt, Vector3(2.4, 0.07, 0.1))
		for x: float in [-2.4, -0.2]:
			_add(office, _cone(0.1, 0.12, ROOF * 0.5), _dark_wood, Vector3(x, ROOF * 0.25, (half.y + 2.4) * side))
		# Barred windows, with something glowing inside the cells
		_add(office, box, _material(HEX, 1.8), Vector3(-half.x - 0.01, 1.7, 1.9 * side), Vector3.ZERO, Vector3(0.06, 1.0, 1.2))
		for i in 4:
			_add(office, _cone(0.03, 0.03, 1.1, 6), _iron, Vector3(-half.x - 0.07, 1.7, 1.9 * side - 0.42 + i * 0.28))
		_add(office, _cone(0.08, 0.1, 3.1), _dark_wood, Vector3(-half.x + 0.1, ROOF + 1.5, 2.6 * side))
	_add(office, box, _dark_wood, Vector3(-half.x - 0.02, 1.15, 0), Vector3.ZERO, Vector3(0.08, 2.3, 1.2))
	_skull(office, Vector3(-half.x - 0.15, 2.75, 0), -90.0, HEX)
	_glow_light(office, Vector3(-half.x - 1.2, 2.0, 0), HEX, 2.2, 6.0)
	# The badge hangs over the roof, watching the street
	_add(office, box, _dark_wood, Vector3(-half.x + 0.1, ROOF + 3.0, 0), Vector3.ZERO, Vector3(0.14, 0.14, 5.6))
	var gold := _material(Color(1.0, 0.75, 0.3), 0.7)
	for i in 5:
		var angle := TAU * i / 5.0
		_add(office, _cone(0.0, 0.33, 0.75, 4), gold, Vector3(-half.x + 0.1, ROOF + 3.0 + cos(angle) * 0.62, sin(angle) * 0.62), Vector3(rad_to_deg(angle), 0, 0), Vector3(0.35, 1, 1))
	_add(office, _cone(0.42, 0.42, 0.24, 14), gold, Vector3(-half.x + 0.1, ROOF + 3.0, 0), Vector3(0, 0, 90))
	_add(office, _blob(), _bone, Vector3(-half.x - 0.05, ROOF + 3.0, 0), Vector3.ZERO, Vector3(0.12, 0.34, 0.56))
	_add(office, _blob(), _material(HEX, 2.0), Vector3(-half.x - 0.12, ROOF + 3.0, 0), Vector3.ZERO, Vector3(0.07, 0.26, 0.26))


# --- Corners ---

func _water_tower(root: Node3D, where: Vector3) -> void:
	var tower := Node3D.new()
	tower.position = where
	root.add_child(tower)
	for x: float in [-1.2, 1.2]:
		for z: float in [-1.2, 1.2]:
			_add(tower, _cone(0.12, 0.16, 3.6), _dark_wood, Vector3(x, 1.8, z))
			_collider(tower, _tube_shape(0.16, 3.6), Vector3(x, 1.8, z))
	for side: float in [1.0, -1.0]:
		_add(tower, BoxMesh.new(), _dark_wood, Vector3(1.2 * side, 1.9, 0), Vector3(48, 0, 0), Vector3(0.09, 3.3, 0.09))
		_add(tower, BoxMesh.new(), _dark_wood, Vector3(0, 1.9, 1.2 * side), Vector3(0, 0, 48), Vector3(3.3 * 0.09 / 3.3, 3.3, 0.09))
	_add(tower, _cone(1.85, 1.85, 0.2, 14), _dark_wood, Vector3(0, 3.65, 0))
	_add(tower, _cone(1.6, 1.75, 2.4, 14), _wood, Vector3(0, 4.9, 0))
	_collider(tower, _tube_shape(1.75, 2.6), Vector3(0, 4.85, 0))
	for y: float in [4.2, 5.5]:
		_add(tower, _cone(1.76, 1.76, 0.1, 14), _iron, Vector3(0, y, 0))
	_add(tower, _cone(0.0, 2.05, 1.1, 14), _dark_wood, Vector3(0, 6.6, 0))
	# It holds potion, and it leaks
	var brew := _material(BREW, 1.8)
	_add(tower, _cone(0.05, 0.05, 3.5, 6), brew, Vector3(0, 1.8, 0))
	_add(tower, _cone(0.85, 0.95, 0.03, 14), brew, Vector3(0, 0.015, 0))
	_glow_light(tower, Vector3(0, 1.2, 0), BREW, 2.6, 7.0)


func _graves(root: Node3D, side: float) -> void:
	for spot: Array in [[Vector3(12.0, 0, 12.6), 8.0], [Vector3(14.4, 0, 12.2), -10.0], [Vector3(16.6, 0, 11.0), 5.0], [Vector3(11.2, 0, 15.4), -6.0], [Vector3(13.8, 0, 15.0), 12.0]]:
		var where: Vector3 = spot[0] * Vector3(1, 1, side)
		var tilt := Vector3(_rng.randf_range(-5, 5), spot[1] * side, _rng.randf_range(-5, 5))
		_solid_box(root, Vector3(1.0, 1.0, 0.28), _stone, where + Vector3.UP * 0.5, tilt)
		_add(root, _cone(0.5, 0.5, 0.28, 14), _stone, where + Vector3.UP * 1.0, tilt + Vector3(90, 0, 0))
		_add(root, _blob(), _material(Color(0.5, 0.35, 0.3)), where + Vector3(0, 0, -0.9 * side), Vector3.ZERO, Vector3(1.0, 0.3, 1.7))
	# A crooked tree with a lantern where a rope would be
	var foot := Vector3(16.6, 0, 7.8 * side)
	_add(root, _cone(0.2, 0.4, 3.4), _dark_wood, foot + Vector3.UP * 1.7, Vector3(5 * side, 0, 6))
	_collider(root, _tube_shape(0.35, 3.4), foot + Vector3.UP * 1.7)
	_add(root, _cone(0.06, 0.18, 2.8), _dark_wood, foot + Vector3(-0.6, 4.1, 0.8 * side), Vector3(42 * side, 0, 24))
	_add(root, _cone(0.04, 0.14, 2.2), _dark_wood, foot + Vector3(0.4, 3.9, -0.4 * side), Vector3(-30 * side, 0, -34))
	_add(root, _cone(0.01, 0.01, 1.0), _iron, foot + Vector3(-1.0, 4.2, 1.6 * side))
	_add(root, _blob(), _material(HEX, 2.6), foot + Vector3(-1.0, 3.6, 1.6 * side), Vector3.ZERO, Vector3(0.35, 0.45, 0.35))
	_glow_light(root, Vector3(13.8, 1.8, 13.0 * side), HEX, 2.6, 8.0)
	var wisps := Effects._particles(HEX.lightened(0.3), 0.05)
	wisps.amount = 14
	wisps.lifetime = 4.0
	wisps.preprocess = 4.0
	wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wisps.emission_box_extents = Vector3(2.8, 0.2, 2.0)
	wisps.direction = Vector3.UP
	wisps.gravity = Vector3.ZERO
	wisps.initial_velocity_min = 0.2
	wisps.initial_velocity_max = 0.6
	wisps.position = Vector3(13.8, 0.3, 13.6 * side)
	root.add_child(wisps)


# --- Small things ---

func _cactus(root: Node3D, where: Vector3, size: float, solid: bool) -> void:
	var cactus := Node3D.new()
	cactus.position = where
	cactus.rotation.y = _rng.randf() * TAU
	cactus.scale = Vector3.ONE * size
	root.add_child(cactus)
	var trunk := CapsuleMesh.new()
	trunk.radius = 0.32
	trunk.height = 2.8
	trunk.radial_segments = 8
	trunk.rings = 2
	var arm := CapsuleMesh.new()
	arm.radius = 0.2
	arm.height = 1.2
	arm.radial_segments = 8
	arm.rings = 2
	_add(cactus, trunk, _cactus_green, Vector3(0, 1.35, 0))
	for side: float in [1.0, -1.0]:
		var y := 1.3 + 0.35 * side
		_add(cactus, arm, _cactus_green, Vector3(0.5 * side, y, 0), Vector3(0, 0, 90), Vector3(1, 0.8, 1))
		_add(cactus, arm, _cactus_green, Vector3(0.82 * side, y + 0.45, 0))
	if solid:
		_add(cactus, _blob(), _material(Color(1.0, 0.35, 0.75), 1.8), Vector3(0, 2.8, 0), Vector3.ZERO, Vector3(0.36, 0.22, 0.36))
		_collider(root, _tube_shape(0.36 * size, 2.7 * size), where + Vector3.UP * 1.35 * size)


## Looks along its own +Z.
func _skull(parent: Node3D, where: Vector3, turn: float, eyes: Color) -> void:
	var skull := Node3D.new()
	skull.position = where
	skull.rotation_degrees.y = turn
	parent.add_child(skull)
	_add(skull, _blob(), _bone, Vector3.ZERO, Vector3.ZERO, Vector3(0.42, 0.36, 0.4))
	_add(skull, BoxMesh.new(), _bone, Vector3(0, -0.2, 0.12), Vector3(-15, 0, 0), Vector3(0.2, 0.3, 0.2))
	for side: float in [1.0, -1.0]:
		_add(skull, _blob(), _material(eyes, 3.0), Vector3(0.1 * side, 0.02, 0.17), Vector3.ZERO, Vector3.ONE * 0.11)
		_add(skull, _cone(0.0, 0.07, 0.45, 6), _bone, Vector3(0.36 * side, 0.14, 0), Vector3(0, 0, -62 * side))


func _tumbleweed(root: Node3D, where: Vector3) -> Node3D:
	var weed := Node3D.new()
	weed.position = where
	root.add_child(weed)
	var twig := _material(Color(0.62, 0.45, 0.26))
	for i in 7:
		var loop := TorusMesh.new()
		loop.outer_radius = _rng.randf_range(0.32, 0.45)
		loop.inner_radius = loop.outer_radius - 0.035
		loop.rings = 10
		loop.ring_segments = 4
		_add(weed, loop, twig, Vector3.ZERO, Vector3(_rng.randf_range(0, 180), _rng.randf_range(0, 180), 0))
	return weed


func _scrub(root: Node3D) -> void:
	var tufts: Array[Transform3D] = []
	var pebbles: Array[Transform3D] = []
	for i in 900:
		var where := _on_circle(_rng.randf() * TAU, sqrt(_rng.randf()) * 40.0)
		if absf(where.x) < 4.0 and absf(where.z) < 26.0:
			continue  # the street is trodden bare
		if absf(where.x - SALOON.x - 1.0) < 5.8 and absf(where.z) < 5.0:
			continue
		var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf() * TAU, _rng.randf_range(-0.6, 0.6)))
		var tall := _rng.randf_range(0.2, 0.45)
		for k in 3:
			tufts.append(Transform3D(tilt.rotated(Vector3.UP, k * 2.1).scaled_local(Vector3(1, tall, 1)), where + Vector3.UP * tall * 0.4))
		if i % 3 == 0:
			pebbles.append(Transform3D(tilt.scaled(Vector3.ONE * _rng.randf_range(0.1, 0.3)), where + Vector3(0.4, 0, 0.3)))
	_scatter(root, _cone(0.0, 0.05, 1.0, 3), _material(Color(0.72, 0.56, 0.32)), tufts)
	_scatter(root, _blob(), _stone, pebbles)


func _dust(root: Node3D) -> void:
	var dust := Effects._particles(Color(0.75, 0.5, 0.35), 0.03)
	dust.amount = 90
	dust.lifetime = 5.0
	dust.preprocess = 5.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(radius, 1.2, radius)
	dust.position.y = 1.3
	dust.gravity = Vector3.ZERO
	dust.direction = Vector3.BACK
	dust.spread = 14.0
	dust.initial_velocity_min = 1.5
	dust.initial_velocity_max = 3.0
	root.add_child(dust)
