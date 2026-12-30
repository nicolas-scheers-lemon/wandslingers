class_name YokaiLook
extends PestLook
## What lives on the Monkey Road, to look at. Feet at the origin, facing -Z. How badly a boss is hurt shows on it: the oni's
## beads go dark one by one, the lucky cat cracks, and the fox loses its tails.

const RED := Color(0.62, 0.13, 0.1)
const THIGH := 0.52  # of the fox
const SHIN := 0.5
const PALE := Color(0.88, 0.84, 0.74)

var _ribs: Array[Node3D] = []  # of the umbrella
var _open := 62.0
var _was_high := 0.0
var _club: Node3D
var _tongue: Node3D
var _mouth: Node3D
var _beads: Array[MeshInstance3D] = []
var _cracks: Array[MeshInstance3D] = []
var _tails: Array[Array] = []
var _front: StandardMaterial3D
var _chest: Node3D
var _knees: Array[Node3D] = []
var _low := 0.0
var gaze := Vector3(0, 1.5, -5)  # what the fox looks at, from where it stands
var _paws: Array[Node3D] = []
var _tips: Array[MeshInstance3D] = []
var _pose := Vector3(1.02, 0, 0)  # how high its chest is, how far its nose is up, how much the tails stand
var _raise := 0.0  # its front paws
var _steps := 0.0
var _faced := 0.0
var _swing := 0.0  # the tails come after when it turns
var _foot := 0


func _init(what: String, luck: int) -> void:
	kind = what
	_luck.seed = luck
	_phase = _luck.randf()
	add_child(_body)
	match kind:
		"umbrella": _build_umbrella()
		"lantern": _build_lantern()
		"vendor": _build_vendor()
		"oni": _build_oni()
		"cat": _build_cat()
		"fox": _build_fox()


func act(what: String) -> void:
	super(what)
	if what == "lift":
		_foot = 1 - _foot


func move(delta: float, speed: float) -> void:
	_since += delta
	_flinch = maxf(0.0, _flinch - delta * 4.0)
	var now := Time.get_ticks_msec() / 1000.0
	var quick := 1.0 - exp(-delta * 12.0)
	match kind:
		"umbrella": _move_umbrella(quick, now)
		"lantern": _move_lantern(quick, now)
		"vendor": _move_vendor(quick, now)
		"oni": _move_oni(delta, speed, quick)
		"cat": _move_cat(quick, now)
		"fox": _move_fox(quick, now, delta, speed)
	var give := 0.22 if kind in ["umbrella", "lantern"] else 0.07
	if kind != "fox" or doing not in ["flames", "wheel"] or _since >= 0.25:
		_body.scale = Vector3(1.0 + give * _flinch, 1.0 - give * _flinch, 1.0 + give * _flinch)


# --- The small ones ---

const PANELS := 10
const LONG := 0.86  # of the umbrella's ribs


## A paper umbrella nobody came back for: open it hops about, with a leg for a handle. Shut it is a spear.
func _build_umbrella() -> void:
	var red: Color = [Color(0.85, 0.09, 0.06), Color(0.95, 0.42, 0.05), Color(0.1, 0.45, 0.75)][_luck.randi() % 3]
	var paper := _plain(red, 0.28)
	var cream := _plain(Color(0.96, 0.88, 0.68), 0.28)
	for skin: StandardMaterial3D in [paper, cream]:
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rib := _hide(Color(0.3, 0.2, 0.13), 2)
	_part(_body, _cone(0.045, 0.06, 1.06, 7), _hide(Color(0.72, 0.55, 0.28), 2), Vector3(0, 1.1, 0))  # bamboo
	_head = _pivot(_body, Vector3(0, 1.66, 0))
	_part(_head, _cone(0.02, 0.09, 0.2, 6), rib, Vector3(0, 0.06, 0))
	for i in PANELS:
		var hinge := _pivot(_pivot(_head, Vector3.ZERO, Vector3(0, 360.0 * i / PANELS, 0)), Vector3.ZERO)
		for band: Array in [[0.0, 0.48, paper], [0.48, 0.74, cream], [0.74, 1.0, paper]]:
			_part(hinge, _panel(band[0], band[1]), band[2], Vector3.ZERO)
		_part(hinge, _cone(0.012, 0.012, LONG * 1.06, 4), rib, Vector3(LONG * 0.53 * sin(PI / PANELS), -LONG * 0.53 * cos(PI / PANELS), 0.0), Vector3(0, 0, 180.0 / PANELS))
		_ribs.append(hinge)
	# One eye, a mouth and far too much tongue, on the handle
	_part(_body, _ball(), _plain(Color(0.98, 0.93, 0.78), 0.35), Vector3(0, 1.06, -0.1), Vector3.ZERO, Vector3(0.46, 0.44, 0.36))
	_eyes.append(_part(_body, _ball(), _plain(Color(0.03, 0.01, 0.02)), Vector3(0, 1.05, -0.265), Vector3.ZERO, Vector3(0.21, 0.23, 0.07)))
	_part(_body, BoxMesh.new(), rib, Vector3(0, 1.27, -0.22), Vector3(12, 0, 8), Vector3(0.4, 0.06, 0.12))
	_part(_body, _ball(), _plain(Color(0.06, 0.01, 0.02)), Vector3(0, 0.76, -0.07), Vector3.ZERO, Vector3(0.3, 0.13, 0.14))
	_tongue = _pivot(_body, Vector3(0, 0.75, -0.12))
	_part(_tongue, _ball(), _plain(Color(0.95, 0.25, 0.35), 0.15), Vector3(0, -0.16, -0.04), Vector3(14, 0, 0), Vector3(0.17, 0.46, 0.06))
	var hip := _pivot(_body, Vector3(0, 0.62, 0))
	_part(hip, _cone(0.08, 0.055, 0.52, 7), _hide(Color(0.72, 0.52, 0.4), 1), Vector3(0, -0.28, 0))
	_part(hip, _ball(), _hide(Color(0.72, 0.52, 0.4), 1), Vector3(0, -0.5, -0.05), Vector3.ZERO, Vector3(0.17, 0.12, 0.32))
	_part(hip, BoxMesh.new(), rib, Vector3(0, -0.56, -0.05), Vector3.ZERO, Vector3(0.2, 0.03, 0.36))  # a geta
	for z: float in [-0.14, 0.06]:
		_part(hip, BoxMesh.new(), rib, Vector3(0, -0.6, z), Vector3.ZERO, Vector3(0.18, 0.07, 0.04))
	_legs.append(hip)


## One strip of paper between two ribs, hanging down from the top; wide enough to close the round when it is open.
static func _panel(from: float, to: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := PI / PANELS
	var corners: Array[Vector3] = []
	for far: float in [from, to]:
		for side: float in [-1.0, 1.0]:
			corners.append(Vector3(sin(half) * side, -cos(half), 0) * far * LONG)
	for i: int in [0, 1, 3, 0, 3, 2]:
		tool.set_normal(Vector3(0, 0, 1))
		tool.add_vertex(corners[i])
	return tool.commit()


func _move_umbrella(quick: float, now: float) -> void:
	var lean := 0.09 * sin(now * 5.0 + _phase * 6.0)
	var high := global_position.y if is_inside_tree() else 0.0
	var open := 62.0 + clampf((_was_high - high) * 160.0, -14.0, 12.0)  # it catches the air
	_was_high = high
	var spin := 0.25
	match doing:
		"wind":  # shut
			lean = 0.6
			open = 9.0
			spin = 0.0
		"lunge":  # tip first
			lean = -1.35
			open = 7.0
			spin = 9.0
		"tired":  # and blown inside out
			lean = 0.18 * sin(_since * 10.0)
			open = 118.0
			spin = -0.6
	_open = lerpf(_open, open, quick)
	for hinge in _ribs:
		hinge.rotation.x = -deg_to_rad(_open)
	_head.rotation.y += spin * 0.06
	_body.rotation.x = lerpf(_body.rotation.x, lean, quick)
	_legs[0].rotation.x = lerpf(_legs[0].rotation.x, -lean * 0.8 if doing != "lunge" else 0.0, quick)
	_tongue.rotation.x = -0.25 + 0.35 * sin(now * 7.0 + _phase * 9.0) - (0.9 if doing == "lunge" else 0.0)
	_eyes[0].position.x = 0.06 * sin(now * 1.7 + _phase * 5.0)


## It has hung outside a tavern for a hundred years, and heard everything: a tall paper lantern, white with red ends,
## torn open where the mouth is. It still has the bit of pole it hung from.
func _build_lantern() -> void:
	_front = _plain(Color(1.0, 0.86, 0.62), 0.7)
	var red := _plain(Color(0.85, 0.06, 0.04), 0.35)
	var wood := _hide(Color(0.09, 0.07, 0.08), 2)
	var gold := _plain(Color(0.9, 0.65, 0.2), 0.3)
	_head = _pivot(_body, Vector3(0, 0.46, 0))
	_mouth = _pivot(_body, Vector3(0, 0.42, 0.22))
	# Paper pulled tight over bamboo hoops. The hoops only show as thin lines.
	var hoop := _plain(Color(0.62, 0.36, 0.2), 0.25)
	var hoop_red := _plain(Color(0.36, 0.02, 0.02), 0.1)
	var tall := [Vector3(0, 0.001, 0), Vector3(0, 0.17, 0), Vector3(0, 0.34, 0), Vector3(0, 0.51, 0), Vector3(0, 0.67, 0)]
	var wide := [Vector2.ONE * 0.415, Vector2.ONE * 0.44, Vector2.ONE * 0.435, Vector2.ONE * 0.385, Vector2.ONE * 0.29]
	_part(_head, Hull.loft(tall, wide, 18, 0.0, 0.625, Callable(), false, false), _front, Vector3.ZERO)
	_part(_head, Hull.loft(tall, wide, 18, 0.625, 1.0, Callable(), false, false), red, Vector3.ZERO)
	for at: float in [0.11, 0.22, 0.33, 0.42, 0.52, 0.61]:
		_part(_head, _hoop(_girth(tall, wide, at)), hoop if at < 0.4 else hoop_red, Vector3(0, at, 0))
	_part(_head, _cone(0.27, 0.32, 0.1, 18), wood, Vector3(0, 0.69, 0))
	var deep := [Vector3(0, -0.27, -0.22), Vector3(0, -0.14, -0.22), Vector3(0, -0.001, -0.22)]
	var girth := [Vector2.ONE * 0.27, Vector2.ONE * 0.365, Vector2.ONE * 0.41]
	_part(_mouth, Hull.loft(deep, girth, 18, 0.0, 1.0, Callable(), false, false), red, Vector3.ZERO)
	for at: float in [-0.08, -0.18]:
		_part(_mouth, _hoop(_girth(deep, girth, at)), hoop_red, Vector3(0, at, -0.22))
	_part(_mouth, _cone(0.36, 0.36, 0.02, 14), _plain(Color(0.1, 0.0, 0.01)), Vector3(0, 0.005, -0.22))
	_part(_head, _cone(0.36, 0.36, 0.02, 14), _plain(Color(0.1, 0.0, 0.01)), Vector3(0, -0.005, 0))
	_part(_mouth, _cone(0.3, 0.25, 0.1, 18), wood, Vector3(0, -0.29, -0.22))
	_part(_mouth, _ball(), gold, Vector3(0, -0.4, -0.22), Vector3.ZERO, Vector3.ONE * 0.1)
	_part(_mouth, _cone(0.03, 0.07, 0.3, 6), red, Vector3(0, -0.57, -0.22))
	_tongue = _pivot(_mouth, Vector3(0, 0.03, -0.5))
	_part(_tongue, _ball(), _plain(Color(0.95, 0.25, 0.35), 0.15), Vector3(0, -0.2, -0.15), Vector3(28, 0, 0), Vector3(0.24, 0.6, 0.08))
	for side: float in [-1.0, 1.0]:
		var big := 1.0 if side < 0.0 else 0.72
		_part(_head, _ball(), _plain(Color(0.98, 0.95, 0.88), 0.45), Vector3(0.19 * side, 0.3, -0.38), Vector3.ZERO, Vector3(0.27, 0.28, 0.18) * big)
		_eyes.append(_part(_head, _ball(), _plain(Color(0.02, 0.0, 0.0)), Vector3(0.17 * side, 0.29, -0.38 - 0.1 * big), Vector3.ZERO, Vector3(0.12, 0.14, 0.05) * big))
		_part(_head, BoxMesh.new(), wood, Vector3(0.2 * side, 0.5, -0.39), Vector3(0, 0, 20 * side), Vector3(0.3, 0.06, 0.07))
		# the mark of the house, in ink
		_part(_head, _cone(0.13, 0.13, 0.02, 12), wood, Vector3(0.43 * side, 0.2, 0.06), Vector3(0, 0, 90))
		# and its handle: a wire over the top
		_part(_head, BoxMesh.new(), wood, Vector3(0.15 * side, 0.85, 0), Vector3(0, 0, 38 * side), Vector3(0.03, 0.32, 0.03))
	for i in 6:
		_part(_head, _cone(0.04, 0.0, 0.12, 4), _plain(PALE), Vector3(-0.25 + 0.1 * i, -0.05, -0.32 + 0.035 * absf(i - 2.5)))
	_part(_head, BoxMesh.new(), _plain(Color(0.75, 0.65, 0.42)), Vector3(0, 1.08, 0), Vector3.ZERO, Vector3(0.025, 0.26, 0.025))  # rope
	_part(_head, _cone(0.045, 0.045, 1.0, 6), _hide(Color(0.45, 0.42, 0.16), 1), Vector3(0.22, 1.21, 0), Vector3(0, 0, 84))
	_part(_head, _cone(0.055, 0.055, 0.05, 6), _hide(Color(0.32, 0.3, 0.1), 1), Vector3(0.4, 1.23, 0), Vector3(0, 0, 84))
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.6, 0.3)
	_light.omni_range = 5.0
	_light.position = Vector3(0, 0.4, -0.7)
	_body.add_child(_light)


static func _hoop(radius: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = radius - 0.008
	m.outer_radius = radius + 0.005
	m.rings = 18
	m.ring_segments = 4
	return m


## How wide the paper is at this height.
static func _girth(spine: Array, sizes: Array, at: float) -> float:
	for i in spine.size() - 1:
		if at <= spine[i + 1].y:
			var part: float = (at - spine[i].y) / (spine[i + 1].y - spine[i].y)
			return (sizes[i] as Vector2).cubic_interpolate(sizes[i + 1], sizes[maxi(i - 1, 0)], sizes[mini(i + 2, sizes.size() - 1)], part).x
	return sizes[-1].x


func _move_lantern(quick: float, now: float) -> void:
	var open := 0.12 + 0.05 * sin(now * 2.2 + _phase * 6.0)
	var glow := 0.75 + 0.15 * sin(now * 3.1 + _phase * 4.0)
	if doing == "wind":  # it breathes in
		open = 0.05 if _since < 0.3 else 0.75
		glow = 0.8 + _since * 1.8
	_mouth.rotation.x = lerpf(_mouth.rotation.x, -open, quick)
	_body.rotation = Vector3(0.12 * sin(now * 1.3 + _phase), 0, 0.14 * sin(now * 1.7 + _phase * 3.0))
	_tongue.rotation.x = 0.25 * sin(now * 4.0)
	_front.emission_energy_multiplier = lerpf(_front.emission_energy_multiplier, glow, quick)
	_light.light_energy = 1.2 * glow


## Hot and cold drinks, and a grudge.
func _build_vendor() -> void:
	vending(_body, self)
	var dark := _hide(Color(0.1, 0.1, 0.13), 2)
	for side: float in [-1.0, 1.0]:
		var hip := _pivot(_body, Vector3(0.27 * side, 0.12, 0))
		_part(hip, BoxMesh.new(), dark, Vector3(0, -0.02, -0.05), Vector3.ZERO, Vector3(0.26, 0.2, 0.42))
		_legs.append(hip)
		var eye := _part(_body, PrismMesh.new(), _plain(Color(1.0, 0.25, 0.15), 2.0), Vector3(0.24 * side, 1.66, -0.44), Vector3(0, 0, 180 + 16 * side), Vector3(0.28, 0.17, 0.05))
		_eyes.append(eye)
	_mouth = _pivot(_body, Vector3(0, 0.52, -0.42))
	_part(_mouth, BoxMesh.new(), dark, Vector3.ZERO, Vector3.ZERO, Vector3(0.7, 0.28, 0.05))
	for i in 7:
		_part(_mouth, PrismMesh.new(), _plain(PALE), Vector3(-0.3 + 0.1 * i, 0.1, -0.03), Vector3(0, 0, 180), Vector3(0.09, 0.12, 0.03))
		_part(_mouth, PrismMesh.new(), _plain(PALE), Vector3(-0.3 + 0.1 * i, -0.1, -0.03), Vector3.ZERO, Vector3(0.09, 0.12, 0.03))
	_light = OmniLight3D.new()
	_light.light_color = Color(0.6, 0.85, 1.0)
	_light.light_energy = 1.2
	_light.omni_range = 4.0
	_light.position = Vector3(0, 1.3, -1.1)
	_body.add_child(_light)


## The machine itself. There are also real ones on the road.
static func vending(parent: Node3D, maker: PestLook, color := Color(0.62, 0.1, 0.12)) -> void:
	var tin := _hide(color, 2)
	maker._part(parent, BoxMesh.new(), tin, Vector3(0, 1.08, 0), Vector3.ZERO, Vector3(1.12, 1.95, 0.8))
	maker._part(parent, BoxMesh.new(), _plain(Color(0.75, 0.9, 1.0), 0.85), Vector3(0, 1.48, -0.39), Vector3.ZERO, Vector3(0.94, 0.86, 0.04))
	var tins: Array[Color] = [Color(0.8, 0.15, 0.15), Color(0.15, 0.5, 0.25), Color(0.95, 0.7, 0.2), Color(0.2, 0.3, 0.7), Color(0.4, 0.25, 0.15)]
	for row in 3:
		for i in 6:
			maker._part(parent, _cone(0.045, 0.045, 0.17, 6), _plain(tins[(i * 2 + row) % 5], 0.3), Vector3(-0.36 + i * 0.145, 1.19 + row * 0.28, -0.43))
		maker._part(parent, BoxMesh.new(), tin, Vector3(0, 1.08 + row * 0.28, -0.42), Vector3.ZERO, Vector3(0.94, 0.03, 0.06))
	maker._part(parent, BoxMesh.new(), _plain(Color(0.05, 0.05, 0.07)), Vector3(0, 0.42, -0.4), Vector3.ZERO, Vector3(0.6, 0.18, 0.03))
	# The side nobody is meant to see: a grille, a fan, and what people stuck on it.
	var dark := _plain(Color(0.06, 0.06, 0.08))
	maker._part(parent, BoxMesh.new(), _hide(color.darkened(0.45), 2), Vector3(0, 1.1, 0.4), Vector3.ZERO, Vector3(1.0, 1.75, 0.03))
	for i in 6:
		maker._part(parent, BoxMesh.new(), dark, Vector3(0, 0.36 + i * 0.09, 0.425), Vector3.ZERO, Vector3(0.78, 0.035, 0.02))
	maker._part(parent, _cone(0.24, 0.24, 0.03, 12), dark, Vector3(-0.18, 1.55, 0.42), Vector3(90, 0, 0))
	for i in 4:
		maker._part(parent, BoxMesh.new(), _hide(Color(0.5, 0.5, 0.55), 2), Vector3(-0.18, 1.55, 0.44), Vector3(0, 0, i * 45 + 10), Vector3(0.42, 0.05, 0.02))
	for sticker: Array in [[Vector3(0.28, 1.68, 0), 8, Color(0.95, 0.85, 0.3)], [Vector3(0.32, 1.38, 0), -12, Color(0.95, 0.4, 0.6)], [Vector3(0.12, 1.12, 0), 4, Color(0.85, 0.9, 0.95)]]:
		maker._part(parent, BoxMesh.new(), _plain(sticker[2], 0.12), sticker[0] + Vector3(0, 0, 0.425), Vector3(0, 0, sticker[1]), Vector3(0.24, 0.17, 0.01))


func _move_vendor(quick: float, now: float) -> void:
	var awake := doing != "sleep"
	for eye in _eyes:
		eye.visible = awake
	_mouth.visible = awake
	_mouth.scale.y = lerpf(_mouth.scale.y, 1.5 if doing == "fire" else 0.45 if doing == "wind" else 0.9, quick)
	var lean := 0.0
	var rise := 0.0
	match doing:
		"wake":
			_body.rotation.z = 0.12 * sin(_since * 26.0)
			rise = 0.12
		"wind":
			lean = 0.22 + 0.03 * sin(_since * 40.0)
		"fire":
			lean = -0.12 + 0.1 * sin(_since * TAU / 0.28)
		"walk":
			_body.rotation.z = 0.05 * sin(now * 3.0 + _phase * 5.0)
	if not awake:
		_body.rotation.z = 0.0
	_body.rotation.x = lerpf(_body.rotation.x, lean, quick)
	_body.position.y = lerpf(_body.position.y, rise, quick)


# --- The oni ---

## Two heads taller than you are with your hat on.
func _build_oni() -> void:
	var skin := _hide(RED, 1)
	var dark := _hide(RED.darkened(0.45), 1)
	var horn := _hide(Color(0.8, 0.72, 0.52), 2)
	var hair := _hide(Color(0.07, 0.05, 0.06), 0)
	var tiger := _hide(Color(0.8, 0.52, 0.14), 0)
	var iron := _hide(Color(0.2, 0.2, 0.24), 2)
	for side: float in [-1.0, 1.0]:
		var hip := _pivot(_body, Vector3(0.36 * side, 1.12, 0))
		_part(hip, Hull.limb(Vector3(0, 0.1, 0), Vector3(0, -0.6, 0), [0.27, 0.3, 0.25, 0.18], 12), skin, Vector3.ZERO)
		var knee := _pivot(hip, Vector3(0, -0.55, 0))
		_part(knee, Hull.loft([Vector3(0, 0.04, 0), Vector3(0, -0.14, 0.03), Vector3(0, -0.32, 0.01), Vector3(0, -0.46, 0)], [Vector2(0.17, 0.18), Vector2(0.185, 0.21), Vector2(0.14, 0.15), Vector2(0.13, 0.14)], 12), skin, Vector3.ZERO)
		_part(knee, _ball(), skin, Vector3(0, -0.47, -0.13), Vector3.ZERO, Vector3(0.38, 0.24, 0.62))
		for k in 3:
			_part(knee, _cone(0.0, 0.05, 0.16, 5), horn, Vector3((k - 1) * 0.11, -0.52, -0.44), Vector3(-100, 0, 0))
		_legs.append(hip)
		_knees.append(knee)
	_part(_body, _cone(0.55, 0.72, 0.5, 10), tiger, Vector3(0, 1.1, 0))
	for i in 9:  # stripes, and a ragged hem
		var angle := TAU * i / 9.0
		_part(_body, BoxMesh.new(), hair, Vector3(sin(angle) * 0.63, 1.12, cos(angle) * 0.63), Vector3(14, rad_to_deg(angle), 12), Vector3(0.09, 0.34, 0.04))
		_part(_body, _cone(0.16, 0.0, 0.3, 4), tiger, Vector3(sin(angle + 0.3) * 0.62, 0.76, cos(angle + 0.3) * 0.62), Vector3.ZERO, Vector3(1, 1, 0.5))
	_chest = _pivot(_body, Vector3(0, 1.3, 0))
	# From the belt to the neck in one piece: a hard belly, a broad chest, and shoulders that run up into the neck
	_part(_chest, Hull.loft([Vector3(0, -0.25, 0), Vector3(0, 0.08, -0.05), Vector3(0, 0.4, -0.03), Vector3(0, 0.72, 0.0), Vector3(0, 0.98, 0.03), Vector3(0, 1.24, -0.08)],
		[Vector2(0.54, 0.44), Vector2(0.56, 0.5), Vector2(0.62, 0.46), Vector2(0.8, 0.46), Vector2(0.62, 0.36), Vector2(0.27, 0.26)], 24, 0.0, 1.0, _brawn), skin, Vector3.ZERO)
	for i in 9:  # a string of beads that glow while it lives
		var angle := -1.25 + 2.5 * i / 8.0
		var bead := _part(_chest, _ball(), _plain(Color(1.0, 0.45, 0.1), 1.8), Vector3(sin(angle) * 0.52, 0.98 - cos(angle) * 0.42, -0.36 - cos(angle) * 0.16), Vector3.ZERO, Vector3.ONE * 0.17)
		_beads.append(bead)
	_head = _pivot(_chest, Vector3(0, 1.2, -0.22))
	_part(_head, Hull.loft([Vector3(0, -0.2, -0.15), Vector3(0, -0.06, -0.09), Vector3(0, 0.14, -0.01), Vector3(0, 0.32, 0.02)], [Vector2(0.24, 0.22), Vector2(0.32, 0.3), Vector2(0.36, 0.33), Vector2(0.26, 0.26)], 16), skin, Vector3.ZERO)
	_part(_head, _ball(), dark, Vector3(0, 0.08, -0.36), Vector3.ZERO, Vector3(0.24, 0.17, 0.18))
	_part(_head, BoxMesh.new(), _plain(Color(0.06, 0.01, 0.02)), Vector3(0, -0.13, -0.37), Vector3(-6, 0, 0), Vector3(0.4, 0.12, 0.08))
	for i in 12:
		var angle := 0.9 + (TAU - 1.8) * i / 11.0
		_part(_head, _cone(0.0, 0.15, 0.55, 5), hair, Vector3(-sin(angle) * 0.3, 0.26, -cos(angle) * 0.28), Vector3(-cos(angle) * 58.0 + 30.0, 0, sin(angle) * 58.0))
	for side: float in [-1.0, 1.0]:
		_part(_head, _cone(0.0, 0.1, 0.52 if side > 0.0 else 0.3, 7), horn, Vector3(0.19 * side, 0.52, -0.16), Vector3(-14, 0, -14 * side))  # one broke off
		_part(_head, _cone(0.0, 0.045, 0.2, 5), horn, Vector3(0.15 * side, -0.04, -0.42), Vector3(-10, 0, -8 * side))
		_eyes.append(_part(_head, _ball(), _plain(Color(1.0, 0.85, 0.25), 1.8), Vector3(0.16 * side, 0.18, -0.29), Vector3(0, 0, -16 * side), Vector3(0.17, 0.1, 0.08)))
		_part(_head, BoxMesh.new(), hair, Vector3(0.17 * side, 0.29, -0.32), Vector3(0, 0, 24 * side), Vector3(0.28, 0.09, 0.1))
		_part(_head, _cone(0.0, 0.08, 0.3, 5), skin, Vector3(0.4 * side, 0.12, 0), Vector3(0, 0, -70 * side), Vector3(1, 1, 0.5))
		var arm := _pivot(_chest, Vector3(0.82 * side, 0.85, 0))
		_part(arm, Hull.loft([Vector3(-0.2 * side, 0.1, 0), Vector3(-0.03 * side, 0.02, 0), Vector3(0, -0.24, -0.01), Vector3(0, -0.46, -0.02), Vector3(0, -0.7, 0)],
			[Vector2(0.17, 0.2), Vector2(0.23, 0.25), Vector2(0.21, 0.22), Vector2(0.185, 0.21), Vector2(0.15, 0.15)], 14), skin, Vector3.ZERO)
		var elbow := _pivot(arm, Vector3(0, -0.66, 0))
		_part(elbow, Hull.limb(Vector3(0, 0.03, 0), Vector3(0, -0.6, 0), [0.15, 0.19, 0.165, 0.13], 12), skin, Vector3.ZERO)
		_part(elbow, _cone(0.21, 0.21, 0.18, 9), iron, Vector3(0, -0.42, 0))
		_part(elbow, _ball(), skin, Vector3(0, -0.66, 0), Vector3.ZERO, Vector3(0.36, 0.34, 0.36))
		_arms.append(arm)
		_plates.append(elbow)
	_club = _pivot(_plates[1], Vector3(0, -0.68, 0), Vector3(-90, 0, 0))
	_part(_club, _cone(0.06, 0.07, 0.6, 7), _hide(Color(0.3, 0.12, 0.1), 3), Vector3(0, 0, 0))
	_part(_club, _cone(0.27, 0.13, 1.5, 8), iron, Vector3(0, 0.98, 0))
	for ring in 4:
		for i in 6:
			var angle := TAU * i / 6.0 + ring * 0.5
			var out := 0.17 + ring * 0.033
			_part(_club, _cone(0.0, 0.05, 0.13, 4), horn, Vector3(sin(angle) * out, 0.5 + ring * 0.3, cos(angle) * out), Vector3(cos(angle) * 90.0, 0, -sin(angle) * 90.0))
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.4, 0.15)
	_light.light_energy = 2.2
	_light.omni_range = 5.0
	_light.position = Vector3(0, 2.2, -1.1)
	_body.add_child(_light)


## Muscle: two slabs of chest with a groove between, a spine down the back, and ridges over the belly.
static func _brawn(along: float, around: float) -> float:
	var much := 1.0
	for side: float in [-1.0, 1.0]:
		much += 0.13 * Hull.bump(along, around, 0.6, 0.55 * side, 0.11, 0.42)
		much += 0.07 * Hull.bump(along, around, 0.62, PI - 0.6 * side, 0.16, 0.4)
		for row in 2:
			much += 0.035 * Hull.bump(along, around, 0.2 + 0.13 * row, 0.24 * side, 0.045, 0.2)
	much -= 0.05 * Hull.bump(along, around, 0.45, 0.0, 0.3, 0.12)
	much -= 0.08 * Hull.bump(along, around, 0.55, PI, 0.4, 0.2)
	return much


func _move_oni(delta: float, speed: float, quick: float) -> void:
	var moving := clampf(speed / 1.6, 0.0, 1.0) if doing == "walk" else 0.0
	_phase += delta * speed / 3.0
	var turn := _phase * TAU
	var side := sin(turn)
	var beat := fposmod(_phase * 2.0, 1.0)
	var thump := exp(-beat * 6.0) * moving
	var left := Vector3(0.3 - side * 0.6 * moving, 0, -0.35)
	var right := Vector3(0.2 + side * 0.35 * moving, 0, 0.3)
	var bend := Vector2(0.6, 0.8)
	var lean := 0.18 + 0.1 * moving + 0.08 * thump
	var twist := side * 0.22 * moving
	var low := 0.06 + 0.08 * thump
	var club := -1.55
	match doing:
		"wind":  # up over his head, and he leans back under it
			var up := smoothstep(0.0, 0.5, _since)
			left = Vector3(2.9 * up, 0, 0.25)
			right = Vector3(2.9 * up, 0, -0.25)
			bend = Vector2(0.7, 0.7)
			lean = -0.4 * up
			club = -0.7
		"swing":
			left = Vector3(0.75, 0, 0.35)
			right = Vector3(0.75, 0, -0.35)
			bend = Vector2(0.15, 0.15)
			lean = 0.85 - 0.5 * smoothstep(0.6, 1.1, _since)
			low = 0.32
			club = -0.35
			quick = 1.0 - exp(-delta * 34.0) if _since < 0.3 else quick
		"twist":
			right = Vector3(1.3, 0, 0.6)
			left = Vector3(1.2, 0, -0.5)
			twist = -1.1
			low = 0.25
			club = -1.0
		"spin":
			right = Vector3(1.45, 0, 1.4)
			left = Vector3(1.45, 0, -1.4)
			bend = Vector2(0.1, 0.1)
			club = -0.2
			lean = 0.1
		"lift":
			left = Vector3(0.5, 0, -1.2)
			right = Vector3(0.5, 0, 1.2)
			lean = -0.2
			club = -0.4
		"stomp":
			left = Vector3(0.2, 0, -0.7)
			right = Vector3(0.2, 0, 0.7)
			lean = 0.4
			low = 0.3
			quick = 1.0 - exp(-delta * 34.0)
		"dizzy":
			lean = 0.3 + 0.15 * sin(_since * 4.0)
			twist = 0.3 * sin(_since * 3.0)
			low = 0.2
		"heave":
			left = Vector3(2.9, 0, -0.1)
			bend.x = 0.5
			lean = -0.25
			twist = 0.5 * smoothstep(0.2, 0.9, _since)
		"thrown":
			left = Vector3(1.0, 0, 0.2)
			bend.x = 0.1
			lean = 0.5
			twist = -0.5
	_body.rotation.y = _body.rotation.y + delta * 13.0 if doing == "spin" else lerp_angle(_body.rotation.y, 0.0, quick)
	_low = lerpf(_low, low, quick)
	_body.position = Vector3(-side * 0.1 * moving, -_low, 0)
	_chest.rotation = _chest.rotation.lerp(Vector3(-lean, twist, side * 0.08 * moving), quick)
	_head.rotation = Vector3(lean * 0.8, -twist * 0.8, 0.0 if doing != "dizzy" else 0.35 * sin(_since * 5.0))
	_arms[0].rotation = _arms[0].rotation.lerp(left, quick)
	_arms[1].rotation = _arms[1].rotation.lerp(right, quick)
	_plates[0].rotation.x = lerpf(_plates[0].rotation.x, bend.x, quick)
	_plates[1].rotation.x = lerpf(_plates[1].rotation.x, bend.y, quick)
	_club.rotation.x = lerpf(_club.rotation.x, club, quick)
	for i in 2:
		var to := Hunter.foot(_phase + 0.5 * i, 0.55, 1.4 * moving, 0.35 * moving, 1.5)
		if doing == "lift" and i == _foot:
			to = Vector2(0.45, 0.7 * smoothstep(0.0, 0.35, _since))
		var high := 1.12 - _low - 0.13
		var far := clampf(Vector2(to.x, high - to.y).length(), 0.3, 1.02)
		var hip := atan2(to.x, high - to.y) + acos(clampf((0.3025 + far * far - 0.2209) / (1.1 * far), -1.0, 1.0))
		var knee := acos(clampf((0.3025 + 0.2209 - far * far) / (2.0 * 0.55 * 0.47), -1.0, 1.0)) - PI
		_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, hip, quick)
		_knees[i].rotation.x = lerp_angle(_knees[i].rotation.x, knee, quick)
		_knees[i].get_child(1).rotation.x = -_legs[i].rotation.x - _knees[i].rotation.x
	for i in _beads.size():
		var lit := float(i) < (1.0 - hurt) * _beads.size()
		(_beads[i].material_override as StandardMaterial3D).emission_energy_multiplier = lerpf((_beads[i].material_override as StandardMaterial3D).emission_energy_multiplier, 1.8 if lit else 0.0, 0.1)
		(_beads[i].material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.45, 0.1) if lit else Color(0.12, 0.08, 0.07)


# --- The lucky cat ---

## Porcelain, two tonnes, and it wants your money after all.
func _build_cat() -> void:
	var white := _hide(Color(0.9, 0.87, 0.8), 2)
	var red := _hide(Color(0.72, 0.1, 0.1), 3)
	var gold := _hide(Color(0.95, 0.68, 0.2), 2)
	var black := _plain(Color(0.04, 0.03, 0.05))
	_part(_body, Hull.loft([Vector3(0, 0.03, 0.02), Vector3(0, 0.1, 0.02), Vector3(0, 0.45, 0.03), Vector3(0, 0.95, 0.06), Vector3(0, 1.4, 0.05), Vector3(0, 1.8, 0.0)],
		[Vector2(0.1, 0.1), Vector2(0.86, 0.8), Vector2(1.08, 1.0), Vector2(1.02, 0.95), Vector2(0.84, 0.8), Vector2(0.66, 0.62)], 20), white, Vector3.ZERO)
	_part(_body, _ball(), _hide(Color(0.75, 0.42, 0.14), 2), Vector3(0.55, 1.15, 0.45), Vector3.ZERO, Vector3(1.0, 1.0, 1.1))
	for side: float in [-1.0, 1.0]:
		_part(_body, _ball(), white, Vector3(0.52 * side, 0.2, -0.82), Vector3.ZERO, Vector3(0.62, 0.42, 0.8))
		for k in 2:
			_part(_body, BoxMesh.new(), black, Vector3((0.52 + 0.1 * (k * 2 - 1)) * side, 0.22, -1.19), Vector3.ZERO, Vector3(0.03, 0.16, 0.05))
	_part(_body, _cone(0.76, 0.86, 0.2, 14), red, Vector3(0, 1.72, 0))
	_part(_body, _ball(), gold, Vector3(0, 1.55, -0.85), Vector3.ZERO, Vector3.ONE * 0.36)
	_part(_body, BoxMesh.new(), black, Vector3(0, 1.48, -1.03), Vector3.ZERO, Vector3(0.05, 0.16, 0.04))
	_head = _pivot(_body, Vector3(0, 2.2, -0.05))
	_part(_head, _ball(), white, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1.6, 1.3, 1.35))
	for side: float in [-1.0, 1.0]:
		_part(_head, _cone(0.0, 0.32, 0.6, 5), white if side < 0.0 else _hide(Color(0.12, 0.1, 0.12), 2), Vector3(0.5 * side, 0.74, 0), Vector3(0, 0, -20 * side), Vector3(1, 1, 0.6))
		_part(_head, _cone(0.0, 0.18, 0.36, 5), red, Vector3(0.49 * side, 0.7, -0.13), Vector3(0, 0, -20 * side), Vector3(1, 1, 0.5))
		_eyes.append(_part(_head, _ball(), _plain(Color(1.0, 0.75, 0.2), 1.2), Vector3(0.32 * side, 0.2, -0.57), Vector3(0, 0, -8 * side), Vector3(0.34, 0.3, 0.16)))
		_part(_head, _ball(), black, Vector3(0.31 * side, 0.2, -0.65), Vector3.ZERO, Vector3(0.09, 0.26, 0.06))
		for k in 3:
			_part(_head, BoxMesh.new(), black, Vector3(0.66 * side, -0.06 - 0.09 * k, -0.42), Vector3(0, 28 * side, (k - 1) * 11 * side), Vector3(0.42, 0.025, 0.025))
		_part(_head, _ball(), white, Vector3(0.13 * side, -0.1, -0.62), Vector3.ZERO, Vector3(0.32, 0.24, 0.24))
	_part(_head, _ball(), red, Vector3(0, 0.02, -0.72), Vector3.ZERO, Vector3(0.14, 0.1, 0.1))
	for i in 6:  # nobody ever sees it smile from below
		_part(_head, _cone(0.045, 0.0, 0.15, 4), _plain(PALE), Vector3(-0.2 + i * 0.08, -0.23, -0.6))
	# The left paw holds a coin, the right one waves
	var hold := _pivot(_body, Vector3(-0.85, 1.35, -0.4))
	_part(hold, _ball(), white, Vector3(0.12, -0.12, -0.3), Vector3(-40, 0, 0), Vector3(0.5, 0.85, 0.5))
	_part(hold, _ball(), gold, Vector3(0.4, -0.15, -0.66), Vector3(-8, 0, 0), Vector3(0.62, 0.95, 0.1))
	_part(hold, BoxMesh.new(), black, Vector3(0.4, -0.12, -0.72), Vector3(-8, 0, 0), Vector3(0.05, 0.5, 0.03))
	var wave := _pivot(_body, Vector3(0.92, 1.45, -0.25))
	_part(wave, _cone(0.24, 0.28, 0.95, 9), white, Vector3(0, 0.42, 0))
	var paw := _pivot(wave, Vector3(0, 0.9, 0))
	_part(paw, _ball(), white, Vector3(0, 0.14, -0.05), Vector3.ZERO, Vector3(0.62, 0.62, 0.55))
	for k in 3:
		_part(paw, _cone(0.0, 0.05, 0.26, 5), _plain(PALE), Vector3((k - 1) * 0.15, 0.2, -0.36), Vector3(-90, 0, 0))
	_arms.append(hold)
	_arms.append(wave)
	_arms.append(paw)
	for i in 12:  # hidden until it takes a beating
		var angle := _luck.randf_range(-1.6, 1.6)
		var up := _luck.randf_range(0.5, 1.5)
		var crack := _part(_body, BoxMesh.new(), _plain(Color(1.0, 0.45, 0.12), 1.6), Vector3(sin(angle) * 1.0, up, -cos(angle) * 0.95 + 0.06), Vector3(0, -rad_to_deg(angle), _luck.randf_range(-60, 60)), Vector3(0.05, _luck.randf_range(0.35, 0.8), 0.1))
		crack.hide()
		_cracks.append(crack)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.75, 0.35)
	_light.light_energy = 2.0
	_light.omni_range = 5.5
	_light.position = Vector3(0, 2.2, -1.6)
	_body.add_child(_light)


func _move_cat(quick: float, now: float) -> void:
	var tall := 1.0 + 0.012 * sin(now * 2.0)
	var lean := 0.0
	var wave := 0.18 * sin(now * 3.0)
	var paw := 0.5 + 0.5 * sin(now * 3.0)
	match doing:
		"crouch":
			tall = 0.72
			lean = 0.1
		"leap":
			tall = 1.22
			lean = -0.25
			wave = 0.4
		"land":
			tall = lerpf(0.68, 1.0, smoothstep(0.0, 0.5, _since))
		"call":  # and here comes the money
			tall = 1.06
			wave = 0.5
			paw = 0.4 + 1.1 * sin(_since * 9.0)
			lean = -0.1
		"beckon":  # come here
			wave = 0.1
			paw = 0.7 + 0.9 * sin(_since * 7.0)
			lean = 0.06
		"swipe":
			wave = -1.7 if _since < 0.35 else -0.4
			paw = 0.3
			lean = -0.3 if _since < 0.35 else 0.0
			quick = minf(1.0, quick * 2.0)
		"toss":
			_arms[0].rotation.x = lerpf(_arms[0].rotation.x, 0.9, quick)
			lean = 0.14
		"rest":
			_arms[0].rotation.x = lerpf(_arms[0].rotation.x, -0.5 if _since < 0.3 else 0.0, quick)
	_body.scale = Vector3(2.0 - tall, tall, 2.0 - tall)
	_low = lerpf(_low, tall, quick)
	_body.rotation.x = lerpf(_body.rotation.x, lean, quick)
	_arms[1].rotation.x = lerpf(_arms[1].rotation.x, wave, quick)
	_arms[2].rotation.x = lerpf(_arms[2].rotation.x, -paw, quick)
	_head.rotation = Vector3(0, 0, 0.12 * sin(now * 1.1))
	for i in _cracks.size():
		_cracks[i].visible = hurt > (i + 0.6) / (_cracks.size() + 1.0)
	for eye in _eyes:
		(eye.material_override as StandardMaterial3D).emission_energy_multiplier = 1.2 + 1.4 * hurt


# --- The fox ---

## White, very old, and wearing a mask of itself.
func _build_fox() -> void:
	var white := _hide(Color(0.86, 0.85, 0.88), 0)
	var red := _hide(Color(0.7, 0.1, 0.12), 3)
	var black := _hide(Color(0.1, 0.08, 0.12), 0)
	var gold := _plain(Color(0.6, 0.42, 0.12), 0.2)
	_chest = _pivot(_body, Vector3(0, 1.1, 0))
	_part(_chest, Hull.loft([Vector3(0, 0.02, 0.76), Vector3(0, 0.03, 0.5), Vector3(0, 0.06, 0.1), Vector3(0, 0.06, -0.3), Vector3(0, 0.22, -0.52), Vector3(0, 0.44, -0.56)],
		[Vector2(0.17, 0.18), Vector2(0.27, 0.27), Vector2(0.23, 0.22), Vector2(0.3, 0.33), Vector2(0.27, 0.27), Vector2(0.21, 0.2)], 16), white, Vector3.ZERO)
	_part(_chest, _cone(0.3, 0.34, 0.12, 12), red, Vector3(0, 0.42, -0.5), Vector3(-38, 0, 0))
	_part(_chest, _ball(), gold, Vector3(0, 0.27, -0.8), Vector3.ZERO, Vector3.ONE * 0.12)  # its bell
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.42, 0.55]:
			var leg := _pivot(_chest, Vector3(0.2 * side, -0.1, z))
			var thick := 0.15 if z < 0.0 else 0.21
			_part(leg, Hull.loft([Vector3(-0.05 * side, 0.1, 0), Vector3(0, -0.08, 0), Vector3(0, -0.3, 0), Vector3(0, -0.53, 0)], [Vector2(0.1, thick * 0.8), Vector2(0.115, thick), Vector2(0.09, 0.115), Vector2(0.07, 0.07)], 10), white, Vector3.ZERO)
			var knee := _pivot(leg, Vector3(0, -THIGH, 0))
			_part(knee, _cone(0.075, 0.05, SHIN, 7), black, Vector3(0, -SHIN / 2.0, 0))
			var paw := _pivot(knee, Vector3(0, -SHIN, 0))
			_part(paw, _ball(), black, Vector3(0, 0, -0.06), Vector3.ZERO, Vector3(0.16, 0.11, 0.26))
			_legs.append(leg)
			_knees.append(knee)
			_paws.append(paw)
	_head = _pivot(_chest, Vector3(0, 0.72, -0.62))
	_part(_head, _cone(0.16, 0.24, 0.5, 8), white, Vector3(0, -0.2, 0.08), Vector3(-30, 0, 0))
	_part(_head, _ball(), white, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(0.54, 0.48, 0.5))
	_part(_head, _cone(0.03, 0.17, 0.44, 7), white, Vector3(0, 0.02, -0.36), Vector3(-96, 0, 0))
	_part(_head, _ball(), black, Vector3(0, 0.03, -0.58), Vector3.ZERO, Vector3.ONE * 0.09)
	_part(_head, _ball(), red, Vector3(0, 0.3, -0.18), Vector3.ZERO, Vector3(0.1, 0.16, 0.08))
	for side: float in [-1.0, 1.0]:
		_part(_head, _cone(0.0, 0.13, 0.46, 5), white, Vector3(0.17 * side, 0.42, 0.03), Vector3(8, 0, -14 * side), Vector3(1, 1, 0.6))
		_part(_head, _cone(0.0, 0.07, 0.3, 5), red, Vector3(0.165 * side, 0.39, -0.03), Vector3(8, 0, -14 * side), Vector3(1, 1, 0.5))
		_part(_head, _ball(), red, Vector3(0.145 * side, 0.14, -0.2), Vector3(0, -24 * side, 30 * side), Vector3(0.25, 0.15, 0.1))  # painted round
		_eyes.append(_part(_head, _ball(), _plain(Color(0.1, 0.5, 1.0), 0.9), Vector3(0.14 * side, 0.135, -0.235), Vector3(0, -24 * side, 30 * side), Vector3(0.18, 0.08, 0.08)))
		for k in 2:  # painted cheeks
			_part(_head, BoxMesh.new(), red, Vector3(0.21 * side, 0.02 - 0.06 * k, -0.17), Vector3(0, 40 * side, 14 * side), Vector3(0.13, 0.025, 0.02))
	var tufts: Array[Mesh] = []  # the same for all nine
	for fat: Array in [[0.05, 0.085, 0.12], [0.12, 0.15, 0.175], [0.175, 0.185, 0.18], [0.18, 0.165, 0.135], [0.135, 0.095, 0.02]]:
		tufts.append(Hull.limb(Vector3.ZERO, Vector3(0, 0, 0.325 if tufts.size() < 4 else 0.4), fat, 10, true))
	for i in 9:
		var links: Array[Node3D] = []
		var on: Node3D = _pivot(_chest, Vector3(0, 0.1, 0.72))
		links.append(on)
		for k in 5:
			var tuft := _part(on, tufts[k], white if k < 4 else _plain(Color(0.2, 0.5, 1.0), 0.6), Vector3.ZERO)
			if k == 4:
				_tips.append(tuft)
			if k < 4:
				on = _pivot(on, Vector3(0, 0, 0.32), Vector3(-9, 0, 0))
				links.append(on)
		_tails.append(links)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.45, 0.7, 1.0)
	_light.light_energy = 1.6
	_light.omni_range = 6.0
	_light.position = Vector3(0, 1.7, 1.9)  # off its tails: any closer and its face is one white spot
	_body.add_child(_light)


func _move_fox(quick: float, now: float, delta: float, speed: float) -> void:
	_body.visible = doing != "gone"
	if doing in ["flames", "wheel"] and _since < 0.25:  # back out of nowhere, and it has to grow into itself
		_body.scale = Vector3(1.3 - 1.2 * _since, _since * 4.0, 1.3 - 1.2 * _since)
	var facing := global_rotation.y
	var turned := clampf(angle_difference(_faced, facing) / maxf(delta, 0.001), -8.0, 8.0)
	_faced = facing
	_swing = lerpf(_swing, turned, 1.0 - exp(-delta * 5.0))
	var pace := speed + absf(turned) * 0.45
	var moving := clampf(pace / 0.8, 0.0, 1.0) if doing in ["walk", "wheel"] else 0.0
	var span := clampf(0.35 + 0.16 * pace, 0.0, 1.1)
	_steps = fposmod(_steps + delta * pace * 0.55 / span, 1.0)
	var beat := sin(_steps * TAU * 2.0)
	var pose := Vector3(0.97 + 0.015 * sin(now * 1.8) * (1.0 - moving) + 0.03 * beat * moving, 0.02 * sin(_steps * TAU * 2.0 + 0.9) * moving, 0.0)
	var raise := 0.0
	var coil := 0.0
	var head := Vector2(clampf(atan2(gaze.y - 1.7, Vector2(gaze.x, gaze.z).length()), -0.5, 0.5), clampf(atan2(-gaze.x, -gaze.z), -1.35, 1.35))
	var fast := 1.0
	var hold := quick
	match doing:
		"wind":  # winds itself up, tails to one side
			pose = Vector3(0.72, -0.1, 0.15)
			coil = -0.75 * smoothstep(0.0, 0.45, _since)
		"sweep":  # and once all the way round
			pose = Vector3(0.78, 0.05, -0.35)
			coil = lerpf(-0.75, TAU, smoothstep(0.0, 0.42, _since)) if _since < 0.42 else 0.0
			hold = 1.0 if _since < 0.45 else quick
		"flames":  # sits up, and lights its tails one by one
			pose = Vector3(0.86, 0.42, 1.0)
			fast = 1.7
		"rear":
			var up := smoothstep(0.0, 0.7, _since)
			pose = Vector3(0.97 + 0.22 * up, 0.85 * up, 0.8)
			raise = up
			fast = 1.5
		"pound":
			pose = Vector3(0.74, -0.16, 0.9) if _since < 0.5 else Vector3(0.92, 0.0, 0.7)
			hold = 1.0 - exp(-delta * 34.0) if _since < 0.3 else quick
		"wheel":
			pose = Vector3(0.9, 0.0, 1.0)
			head = Vector2(-0.15, 0.0)
			fast = 1.6
	_pose = _pose.lerp(pose, hold)
	_raise = lerpf(_raise, raise, hold)
	_body.position = Vector3(0, 0, 0.35 * _raise)
	_body.rotation.y = coil if hold == 1.0 else lerp_angle(_body.rotation.y, coil, hold)
	_chest.position.y = _pose.x + 0.1
	_chest.rotation = Vector3(_pose.y, 0.05 * sin(_steps * TAU) * moving, 0.035 * sin(_steps * TAU) * moving + clampf(-_swing * 0.05, -0.16, 0.16) * moving)
	var ease_ := 1.0 - exp(-delta * 7.0)
	_head.rotation.x = lerp_angle(_head.rotation.x, head.x - _pose.y * 0.9 - 0.03 * beat * moving, ease_)
	_head.rotation.y = lerp_angle(_head.rotation.y, head.y, ease_)
	_head.rotation.z = 0.06 * sin(now * 1.3)
	for i in 4:
		_step_fox(i, moving, span, quick if doing != "pound" else hold)
	_wag(now, fast)


## Its four legs: diagonal pairs go together, front paws bend back when they come up and hocks point behind.
func _step_fox(i: int, moving: float, span: float, quick: float) -> void:
	var front := i % 2 == 0
	var to := Hunter.foot(_steps + [0.0, 0.57, 0.5, 0.07][i], 0.55, span, 0.24 if front else 0.18) * moving
	if front and _raise > 0.02:
		to = to.lerp(Vector2(0.38 if i else 0.28, 0.95 if i else 0.8), _raise)
	var z := -0.42 if front else 0.55
	var pitch := _chest.rotation.x
	var high := _chest.position.y - 0.1 * cos(pitch) - sin(pitch) * z - 0.05 - to.y
	var ahead := to.x - z + cos(pitch) * z - sin(pitch) * 0.1
	var far := clampf(Vector2(ahead, high).length(), 0.3, THIGH + SHIN - 0.004)
	var hip := acos(clampf((THIGH * THIGH + far * far - SHIN * SHIN) / (2.0 * THIGH * far), -1.0, 1.0))
	var knee := PI - acos(clampf((THIGH * THIGH + SHIN * SHIN - far * far) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var way := 1.0 if front else -1.0
	_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, atan2(ahead, high) + hip * way - pitch, minf(1.0, quick * 2.0))
	_knees[i].rotation.x = lerp_angle(_knees[i].rotation.x, -knee * way, minf(1.0, quick * 2.0))
	_paws[i].rotation.x = -_legs[i].rotation.x - _knees[i].rotation.x - pitch - (0.7 * to.y if moving > 0.0 else 0.0)


## Nine tails that stream out behind it, or stand up like a fan.
func _wag(now: float, fast: float) -> void:
	var left := ceili((1.0 - hurt) * 9.0)
	var stands := clampf(_pose.z, 0.0, 1.0)
	for i in 9:
		# The outer ones go first
		_tails[i][0].visible = absi(i - 4) * 2 - (1 if i > 4 else 0) < left
		var out := (i - 4) / 4.0
		var low := Vector3(sin(out * 0.85), 0.42 - 0.3 * absf(out) + minf(_pose.z, 0.0) * 0.9, cos(out * 0.85)).normalized()
		var up := Vector3(sin(out * 1.3), cos(out * 1.3) + 0.15, 0.4).normalized()
		var way := Basis(Vector3.RIGHT, -_chest.rotation.x) * low.slerp(up, stands)  # whatever its back does
		_tails[i][0].rotation = Vector3(-asin(clampf(way.y, -1.0, 1.0)), atan2(way.x, way.z), 0)
		for k in range(1, 5):
			_tails[i][k].rotation.y = 0.12 * sin(now * 2.1 * fast + i * 0.8 - k * 0.9) - clampf(_swing * 0.07, -0.3, 0.3)
			_tails[i][k].rotation.x = lerpf([0.0, 0.16, 0.1, -0.16, -0.26][k], 0.07, stands) + 0.08 * sin(now * 1.5 * fast + i * 1.3 - k * 0.8)
		var lit := 0.6
		if doing in ["flames", "rear", "wheel", "pound"]:
			lit = 2.4 if _since > i * 0.08 else 0.6
		var skin := _tips[i].material_override as StandardMaterial3D
		skin.emission_energy_multiplier = lerpf(skin.emission_energy_multiplier, lit, 0.15)
