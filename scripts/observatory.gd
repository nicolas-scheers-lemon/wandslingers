class_name Observatory
extends GameTable
## The telescope: every arena hangs in the sky as a small world, and the one you stop at is where the duel portal goes.
## Also the owls. One has a letter, and the biggest takes you down to the garden, if you hold on to its feet.

const FAR := 78.0
const REACH := 0.075  # how close to the middle, in radians
const FLIGHT := 6.5
## Where the big one flies. The first is the railing, the last is where it lets go.
const WAY_DOWN: Array[Vector3] = [Vector3(-19.65, 16.4, -9.4), Vector3(-22.0, 17.6, -15.0), Vector3(-15.0, 15.0, -25.0), Vector3(-3.0, 11.0, -27.0), Vector3(1.5, 7.0, -20.0), Vector3(-5.0, 2.6, -14.5), Vector3(-9.0, 0.35, -15.5)]
const NOOK := Rect2(-23.5, -8.5, 13.0, 13.0)  # nobody can walk out of there
const SPOTS: Array[Array] = [[0, 1.3], [0, -1.6], [1, 0.6], [1, -1.9], [2, 1.7], [2, -0.7], [3, 0.2]]  # which beam, and where on it

const GARDEN := Vector3(-11.0, 0.35, -15.0)

var _been: Array[Vector3] = []  # where you were the last few seconds, when that was somewhere
var _looked := 0
var worlds: Array[Node3D] = []
var aim := Vector2(0.4, 0.62)  # round and up
var at_world := -1

var _tube := Node3D.new()
var _owls: Array[OwlLook] = []
var _postman: OwlLook
var _brother: OwlLook
var _flights := {}  # who -> {time, owl, way, hands}
var _vignette := Node3D.new()
var _asked_lift := -99999
var _next_hoot := 6.0


func _ready() -> void:
	place = "tower"
	super()
	_camera.fov = 18.0
	_camera.far = 400.0
	_telescope()
	for i in Lair.WORLDS.size():
		worlds.append(_world(i))
	for i in SPOTS.size():
		var beam: Vector2 = LairTower.RAFTERS[SPOTS[i][0]]
		var owl := OwlLook.new(i, 0.95 + 0.25 * (i % 3))
		add_child(owl)
		owl.position = LairTower.TOWER + Basis(Vector3.UP, beam.y) * Vector3(SPOTS[i][1], 0, 0) + Vector3.UP * (beam.x + 0.13)
		owl.rotation.y = i * 1.3
		_owls.append(owl)
	_postman = OwlLook.new(3, 1.25)
	add_child(_postman)
	_postman.position = LairTower.LETTER_PERCH + Vector3.UP * 1.4
	_postman.rotation.y = 0.35
	_owls.append(_postman)
	_brother = OwlLook.new(0, 3.1)
	add_child(_brother)
	_brother.position = LairTower.RIDE_PERCH - Vector3.UP * 0.35
	_brother.rotation.y = LairTower._ride_angle() + PI
	_owls.append(_brother)


func _exit_tree() -> void:
	super()
	for who: int in _flights:
		var p: Player = game.players.get(who)
		if p:
			p.holder = null


func _telescope() -> void:
	var brass := paint(Color(0.72, 0.5, 0.2))
	var dark := paint(Color(0.2, 0.13, 0.12))
	Arena.wear(brass)
	brass.uv1_world_triplanar = false
	_tube.position = LairTower.SPYGLASS
	add_child(_tube)
	part(_tube, ball(9), dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.6)
	for piece: Array in [[0.3, 0.26, 1.7, -1.2], [0.2, 0.2, 1.3, 0.3], [0.12, 0.13, 0.6, 1.15]]:
		part(_tube, cone(piece[1], piece[0], piece[2], 12), brass, Vector3(0, 0, piece[3]), Vector3(90, 0, 0))
	for ring: Array in [[0.34, -2.05], [0.3, -0.4], [0.24, 0.9], [0.17, 1.45]]:
		part(_tube, cone(ring[0], ring[0], 0.1, 12), dark, Vector3(0, 0, ring[1]), Vector3(90, 0, 0))
	part(_tube, cone(0.25, 0.25, 0.02, 12), paint(Color(0.5, 0.75, 1.0), 1.2), Vector3(0, 0, -2.1), Vector3(90, 0, 0))
	for side: float in [-1.0, 1.0]:
		part(_tube, cone(0.05, 0.05, 0.5, 6), dark, Vector3(0.24 * side, -0.05, 0.2), Vector3(0, 0, 90))
	# What you see through it is round
	var hole := SurfaceTool.new()
	hole.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		var a := Vector3(cos(TAU * i / 40.0), sin(TAU * i / 40.0), 0)
		var b := Vector3(cos(TAU * (i + 1) / 40.0), sin(TAU * (i + 1) / 40.0), 0)
		for v: Vector3 in [a * 0.07, b * 0.07, b, a * 0.07, b, a]:
			hole.add_vertex(v)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.012, 0.008, 0.012)
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	black.disable_fog = true
	part(_vignette, hole.commit(), black)
	_vignette.position.z = -0.48
	_vignette.visible = false
	_camera.add_child(_vignette)


## Which way a world hangs, as round and up.
static func seat_of(i: int) -> Vector2:
	return Vector2(0.42 + (i - 2.5) * 0.36, 0.5 + 0.2 * sin(i * 2.4))


static func way(aim_: Vector2) -> Vector3:
	return Vector3(-sin(aim_.x) * cos(aim_.y), sin(aim_.y), -cos(aim_.x) * cos(aim_.y))


func _world(i: int) -> Node3D:
	var world := Node3D.new()
	add_child(world)
	world.position = _eye() + way(seat_of(i)) * FAR
	world.visible = false
	var tint := Lair.WORLDS[i]
	var soil: Color = [Color(0.32, 0.27, 0.45), Color(0.1, 0.27, 0.16), Color(0.72, 0.38, 0.2), Color(0.75, 0.86, 0.95), Color(0.26, 0.25, 0.3), Color(0.72, 0.56, 0.36)][i]
	var ground := paint(soil, 0.22)
	Arena.wear(ground)
	ground.uv1_world_triplanar = false
	ground.uv1_scale = Vector3.ONE * 2.0
	part(world, ball(16), ground, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 6.4)
	var luck := RandomNumberGenerator.new()
	luck.seed = 40 + i
	for k in 16:  # seas, craters or woods
		var out := Vector3(luck.randfn(0, 1), luck.randfn(0, 1), luck.randfn(0, 1)).normalized()
		part(world, ball(8), paint(soil.lerp(tint, 0.45).darkened(luck.randf() * 0.35), 0.25), out * 2.82, Vector3.ZERO, Vector3.ONE * luck.randf_range(0.8, 1.9))
	for k in 5:  # what is there, standing about on it
		var turn := TAU * k / 5.0 + i
		var spot := Node3D.new()
		var out := (Vector3.UP * (1.0 if k else 3.0) + Vector3(cos(turn), 0.0, sin(turn)) * (1.1 if k else 0.0)).normalized()
		spot.position = out * (4.6 if k == 0 else 3.8)
		spot.basis = Basis(Quaternion(Vector3.UP, out)).rotated(out, 0.0).scaled(Vector3.ONE * (3.0 if k == 0 else 1.5))
		world.add_child(spot)
		(game.arena as Lair)._emblem(spot, "duel %d" % i)
	match i:
		0:  # its ring
			var ring := TorusMesh.new()
			ring.inner_radius = 4.2
			ring.outer_radius = 5.2
			ring.rings = 30
			ring.ring_segments = 4
			part(world, ring, paint(Color(0.75, 0.68, 1.0), 0.7), Vector3.ZERO, Vector3(-14, 0, 16), Vector3(1, 0.3, 1))
		3:
			for k in 24:
				part(world, box(), paint(Color(0.9, 0.96, 1.0), 0.8), Vector3(luck.randfn(0, 1), luck.randfn(0, 1), luck.randfn(0, 1)).normalized() * luck.randf_range(3.8, 5.0), Vector3(luck.randf() * 90, luck.randf() * 90, 0), Vector3.ONE * 0.13)
		_:
			part(world, ball(8), paint(tint, 0.6), Vector3(4.6, 1.4, 1.0), Vector3.ZERO, Vector3.ONE * 0.8)
	var halo := Effects.glow(tint, 0.35)
	halo.disable_fog = true
	var glow := part(world, cone(3.9, 3.9, 0.02, 26), halo, Vector3.ZERO, Vector3(90, 0, 0))
	glow.name = "Halo"
	glow.visible = false
	for piece in world.find_children("*", "MeshInstance3D", true, false):
		if piece.material_override is BaseMaterial3D:
			piece.material_override.disable_fog = true
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return world


## You look out from above the dome, or you would see its inside.
static func _eye() -> Vector3:
	return LairTower.TOWER + Vector3.UP * (LairTower.LOFT + 9.5)


# --- You ---

func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	var at := me.global_position
	if flat(at, LairTower.SPYGLASS) < 2.1 and absf(at.y - LairTower.LOFT) < 1.0:
		tag.hang(LairTower.SPYGLASS + Vector3.UP * 0.75, key)
		if pressed:
			look_through()
	elif at.distance_to(LairTower.LETTER_PERCH) < 1.7:
		tag.hang(_postman.position + Vector3.UP * 1.25, key)
		if pressed:
			_read_letter(me)
	elif at.distance_to(LairTower.RIDE_PERCH) < 2.6 and at.y > LairTower.LOFT - 1.0:
		tag.hang(_brother.position + Vector3.UP * 2.9, key)
		if pressed:
			ask("fly")
	_come_for(me)


## You jumped off the tower on the wrong side, or walked out of the world. It puts you back where you were.
func _come_for(me: Player) -> void:
	var at := me.global_position
	var lost: bool = game.arena.strayed(at) and at.z > LairCliffs.STRAND - 12.5
	if not me.is_local or me.holder:
		return
	if (lost or me.is_on_floor() and _is_stuck(at)) and Time.get_ticks_msec() - _asked_lift > 3000:
		_asked_lift = Time.get_ticks_msec()
		var back: Vector3 = _been[0] if lost and not _been.is_empty() else GARDEN
		ask("fetch", back if back.y < at.y + 2.5 else GARDEN)
	elif not lost and me.is_on_floor() and Time.get_ticks_msec() - _looked > 400 and not _is_stuck(at) and game.arena.confine(at).distance_to(at) < 0.01:
		_looked = Time.get_ticks_msec()
		_been.append(at)
		if _been.size() > 6:
			_been.pop_front()


## Down behind the tower. The doorway is in that corner as well, but from there you can walk.
func _is_stuck(at: Vector3) -> bool:
	var in_door := absf(at.x - LairTower.TOWER.x) < LairTower.TOWER_DOOR / 2.0 + 0.5 and at.z < LairTower.TOWER.z
	return NOOK.has_point(Vector2(at.x, at.z)) and absf(at.y) < 1.0 and not in_door and not LairTower.in_tower(at)


func _read_letter(me: Player) -> void:
	var dare := Dares.today()
	match game.profile.dare_state(dare[1]):
		"done":
			game.profile.dare_pay(Dares.PAYS)
			game.keeper._restock()
			game.sounds.play("coin", -3.0)
			game.sounds.play("win", -10.0)
			Effects.glint(game.effects, me.chest_position() + Vector3.UP * 0.4)
			for i in 6:
				Effects.glint(game.effects, _postman.global_position + Vector3(randf_range(-0.5, 0.5), randf_range(0, 0.8), randf_range(-0.5, 0.5)))
			game.hud.show_letter("Well done! Here are %d coins. Come back tomorrow." % Dares.PAYS)
		"paid":
			game.sounds.play_at("hoot", _postman.global_position)
			game.hud.show_letter("No more post today.")
		_:
			game.sounds.play("page", -4.0)
			game.hud.show_letter(dare[2])


func look_through() -> void:
	aim = seat_of(game.arena_choice) + Vector2(0.08, -0.05)
	var eye := _eye()
	sit(eye, eye + way(aim))
	_leaning.kill()  # nobody wants to fly through the roof
	_camera.global_transform = Transform3D(Basis.IDENTITY, eye)
	_vignette.visible = true
	game.sounds.play("page", -10.0)
	for world in worlds:
		world.visible = true


func stand_up() -> void:
	if not seated or closed_at > Time.get_ticks_msec():
		return
	seated = false
	closed_at = Time.get_ticks_msec()
	_vignette.visible = false
	for world in worlds:
		world.visible = false
	game.hud.set_reading(false)
	game.local_player().camera.make_current()


func _input(event: InputEvent) -> void:
	if seated and not game.talk.writing and event is InputEventMouseMotion:
		swing(event.relative * 0.0011)
	super(event)


func swing(by: Vector2) -> void:
	aim.x = clampf(aim.x - by.x, -1.0, 1.8)
	aim.y = clampf(aim.y - by.y, 0.12, 1.05)


func turn(by: Vector2i) -> void:
	aim = seat_of(posmod((at_world if at_world >= 0 else game.arena_choice) - by.x - by.y, worlds.size()))


func tap() -> void:
	if at_world >= 0:
		game.point_portal(at_world)
		game.sounds.play("chime", -4.0)


func wave() -> void:
	tap()


# --- The host ---

func asked(who: int, what: String, data: Variant) -> void:
	if not game.players.has(who) or _flights.has(who):
		return
	match what:
		"fly":
			tell("fly", {"who": who, "way": WAY_DOWN})
		"fetch":
			var from: Vector3 = game.players[who].global_position
			tell("fly", {"who": who, "way": [from + Vector3.UP * 0.1, from + Vector3(-1.0, 7.0, -1.0), Vector3(-21.8, 9.0, -8.0), Vector3(-18.0, 5.0, -13.0), GARDEN] if data == GARDEN and _is_stuck(from) else
				[from + Vector3.UP * 0.1, from.lerp(data, 0.2) + Vector3.UP * 5.0, from.lerp(data, 0.75) + Vector3.UP * 5.5, data + Vector3.UP * 0.3]})


func happen(what: String, data: Variant) -> void:
	if what != "fly":
		return
	var p: Player = game.players.get(data.who)
	if p == null or _flights.has(data.who):
		return
	var owl := OwlLook.new(0, 3.1)
	add_child(owl)
	owl.flying = true
	var hands := Node3D.new()
	add_child(hands)
	hands.position = data.way[0]
	_flights[data.who] = {"time": 0.0, "owl": owl, "hands": hands, "way": data.way, "flap": 0.0}
	p.holder = hands
	game.sounds.play_at("hoot", p.global_position + Vector3.UP * 2.0)


static func along(points: Array, part_: float) -> Vector3:
	var last := points.size() - 1
	var where := clampf(part_, 0.0, 0.9999) * last
	var i := int(where)
	return (points[i] as Vector3).cubic_interpolate(points[i + 1], points[maxi(0, i - 1)], points[mini(last, i + 2)], where - i)


func _process(delta: float) -> void:
	var at_home: Vector2 = seat_of(game.arena_choice)
	if seated:
		_look()
	var shown := aim if seated else at_home
	_tube.basis = _tube.basis.slerp(Basis.looking_at(way(shown)), minf(1.0, delta * 3.0)).orthonormalized()
	_mind_the_owls(delta)
	for who: int in _flights.keys():
		_carry(who, delta)
	_brother.visible = not _flights.values().any(func(f: Dictionary) -> bool: return f.way.size() == WAY_DOWN.size())


func _look() -> void:
	at_world = -1
	var least := REACH
	for i in worlds.size():
		var off := way(aim).angle_to(way(seat_of(i)))
		if off < least:
			least = off
			at_world = i
	for i in worlds.size():
		worlds[i].rotation.y += 0.0022
		var big := 1.18 if i == at_world else 1.0
		worlds[i].scale = worlds[i].scale.lerp(Vector3.ONE * big, 0.15)
		var halo: MeshInstance3D = worlds[i].get_node("Halo")
		halo.visible = i == game.arena_choice
		if halo.visible:
			halo.global_basis = _camera.global_basis * Basis.from_euler(Vector3(PI / 2.0, 0, 0))
			halo.global_position = worlds[i].global_position + way(seat_of(i)) * 4.0
	if at_world >= 0:  # it is easier to stop at one than to pass it
		aim = aim.lerp(seat_of(at_world), 0.03)
	_camera.global_transform = Transform3D(Basis.looking_at(way(aim)), _eye())


func _mind_the_owls(delta: float) -> void:
	var near: Player = null
	var least := 24.0
	for p: Player in game.players.values():
		var away := p.global_position.distance_to(LairTower.TOWER + Vector3.UP * p.global_position.y)
		if away < least and not p.is_bot:
			near = p
			least = away
	for i in _owls.size():
		_owls[i].watches = null if near == null else near.chest_position() + Vector3.UP * 0.5
	_postman.hold_letter(game.profile.dare_state(Dares.today()[1]) == "")
	_next_hoot -= delta
	if _next_hoot < 0.0 and near:
		_next_hoot = randf_range(5.0, 14.0)
		var one := _owls[randi() % _owls.size()]
		game.sounds.play_at("coo" if randf() < 0.4 else "hoot", one.global_position, -7.0)


func _carry(who: int, delta: float) -> void:
	var f: Dictionary = _flights[who]
	var p: Player = game.players.get(who)
	f.time += delta
	var part_: float = f.time / (FLIGHT * (f.way.size() / 7.0))
	if p == null or part_ >= 1.0:
		_flights.erase(who)
		var owl: OwlLook = f.owl
		owl.create_tween().tween_property(owl, "position", owl.position + Vector3(-9, 16, -14), 2.4)
		owl.create_tween().tween_callback(owl.queue_free).set_delay(2.4)
		f.hands.queue_free()
		if p:
			p.holder = null
			if p.is_local:
				p.jump_to(f.way.back())
				if f.way.size() == WAY_DOWN.size():
					game.did("glide")
		return
	var eased := part_ * part_ * (1.6 - 0.6 * part_) if part_ < 0.5 else part_ - 0.175 * (1.0 - part_) / 0.5
	var here := along(f.way, eased)
	var ahead := along(f.way, minf(1.0, eased + 0.03)) - here
	f.hands.position = here
	f.owl.position = here + Vector3.UP * 2.0
	if Vector2(ahead.x, ahead.z).length() > 0.01:
		var yaw := atan2(-ahead.x, -ahead.z)
		f.owl.rotation.y = lerp_angle(f.owl.rotation.y, yaw, minf(1.0, delta * 4.0))
		f.owl.rotation.z = lerpf(f.owl.rotation.z, clampf(wrapf(yaw - f.owl.rotation.y, -PI, PI), -0.6, 0.6), delta * 3.0)
	f.flap -= delta
	if f.flap < 0.0:
		f.flap = 0.84
		game.sounds.play_at("flap", here + Vector3.UP * 2.0, -4.0)
