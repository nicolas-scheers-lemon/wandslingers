class_name FloorMarks
extends Node3D
## What the bosses of the Monkey Road draw on the floor. A mark fills up, and when it is full something comes out of it:
## fire, rocks or a coin as big as a table. Get off it in time. A wheel of fire turns round and round: jump. Everyone
## draws them for themselves; only the server says who was on one.

const COLORS := {"fire": Color(0.25, 0.55, 1.0), "crack": Color(1.0, 0.35, 0.1), "coin": Color(1.0, 0.72, 0.2), "sweep": Color(0.45, 0.6, 1.0),
	"roll": Color(1.0, 0.16, 0.08), "bone": Color(0.55, 0.8, 1.0), "bones": Color(0.45, 0.75, 1.0), "doll": Color(1.0, 0.22, 0.12),
	"jaw": Color(0.25, 1.0, 0.75), "boot": Color(1.0, 0.6, 0.25)}
const LASTS := 0.22  # how long it can still catch you
const FADES := 0.45
const HIGH := 1.7  # not even in the air above it

var game: Game
var _marks: Array[Dictionary] = []
var _wheels: Array[Dictionary] = []
var _shapes := {}


## Each mark is [x, z, yaw, size, wide, wait]: a disc if it has no width, or a line from there on.
## "lead" is how long before it goes off you can see it.
@rpc("authority", "call_local", "reliable")
func lay(owner_: int, kind: String, high: float, marks: Array, lead: float, damage: float) -> void:
	var had := {}
	for m: Array in marks:
		var mark := {"owner": owner_, "kind": kind, "at": Vector3(m[0], high, m[1]), "yaw": m[2], "size": m[3], "wide": m[4], "wait": m[5], "lead": lead,
			"damage": damage, "age": 0.0, "had": had.get_or_add(m[5], {}), "out": false}
		_draw_mark(mark)
		_marks.append(mark)
	for wait: float in had:
		_sound(kind, marks, high, wait)


## Lines of fire from one spot that go round like the hands of a clock.
@rpc("authority", "call_local", "reliable")
func turn(owner_: int, at: Vector3, yaw: float, hands: int, long: float, speed: float, wait: float, lasts: float, damage: float) -> void:
	var wheel := {"owner": owner_, "at": at, "yaw": yaw, "hands": hands, "long": long, "speed": speed, "wait": wait, "lasts": lasts, "damage": damage, "age": 0.0, "had": {}}
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	var skins: Array[ShaderMaterial] = []
	var fires: Array[Node3D] = []
	for i in hands:
		var arm := Node3D.new()
		arm.rotation.y = TAU * i / hands
		root.add_child(arm)
		var skin := _skin("fire", true, long, 0.42)
		_sheet(arm, skin, true, long, 0.42)
		skins.append(skin)
		var many := int(long / 0.75)
		for k in range(1, many):
			var fire := _flame(arm, 0.62 + 0.2 * (k % 3))
			fire.position.z = -k * 0.75
			fire.scale = Vector3.ONE * 0.01
			fires.append(fire)
	wheel.merge({"node": root, "skins": skins, "fires": fires})
	_wheels.append(wheel)


static func yaw_of(wheel: Dictionary) -> float:
	return wheel.yaw + wheel.speed * maxf(0.0, wheel.age - wheel.wait)


## All of them, or those of one boss.
func clear(owner_ := 0) -> void:
	for list: Array[Dictionary] in [_marks, _wheels]:
		for it: Dictionary in list.duplicate():
			if owner_ == 0 or it.owner == owner_:
				it.node.queue_free()
				list.erase(it)


static func is_on(mark: Dictionary, where: Vector3) -> bool:
	var gap: Vector3 = where - mark.at
	if gap.y < -1.0 or gap.y > HIGH:
		return false
	if mark.wide <= 0.0:
		return Vector2(gap.x, gap.z).length() < mark.size
	var way := Vector3(-sin(mark.yaw), 0, -cos(mark.yaw))
	var along := gap.dot(way)
	return along > 0.0 and along < mark.size and absf(gap.dot(way.cross(Vector3.UP))) < mark.wide


func _physics_process(delta: float) -> void:
	for mark: Dictionary in _marks.duplicate():
		mark.age += delta
		var late: float = mark.age - mark.wait
		if late > FADES:
			mark.node.queue_free()
			_marks.erase(mark)
			continue
		mark.node.visible = late > -mark.lead
		mark.skin.set_shader_parameter("fill", clampf(1.0 + late / mark.lead, 0.0, 1.0))
		mark.skin.set_shader_parameter("spent", clampf(late / FADES, 0.0, 1.0))
		if not mark.out and late > (-0.5 if mark.kind in ["coin", "doll", "bones", "boot"] else 0.0):
			mark.out = true
			_come_out(mark)
		if late >= 0.0 and late < LASTS and mark.damage > 0.0 and multiplayer.is_server():
			for p in game.foes_of(0):
				if not mark.had.has(p.peer_id) and is_on(mark, p.global_position):
					mark.had[p.peer_id] = true
					if p.armor_time <= 0.0:
						game._push.rpc(p.peer_id, Vector3.UP * 6.0)
					game._server_damage(p, mark.damage)
	for wheel: Dictionary in _wheels.duplicate():
		wheel.age += delta
		var on: float = wheel.age - wheel.wait
		if on > wheel.lasts + 0.4:
			wheel.node.queue_free()
			_wheels.erase(wheel)
			continue
		wheel.node.rotation.y = yaw_of(wheel)
		for skin: ShaderMaterial in wheel.skins:
			skin.set_shader_parameter("fill", clampf(wheel.age / wheel.wait, 0.0, 0.99))
		var high := clampf(on / 0.25, 0.01, 1.0) * clampf((wheel.lasts + 0.4 - on) / 0.4, 0.01, 1.0)
		for i in wheel.fires.size():
			wheel.fires[i].scale = Vector3(1, maxf(0.01, high * (1.0 + 0.3 * sin(wheel.age * 11.0 + i * 1.9))), 1)
			wheel.fires[i].visible = on > 0.0
		if on > 0.0 and on < wheel.lasts and multiplayer.is_server():
			_burn(wheel)


func _burn(wheel: Dictionary) -> void:
	for p in game.foes_of(0):
		if p.is_airborne() or wheel.had.get(p.peer_id, -9.0) > wheel.age - 0.9 or not touches(wheel, p.global_position):
			continue
		wheel.had[p.peer_id] = wheel.age
		if p.armor_time <= 0.0:
			game._push.rpc(p.peer_id, Vector3.UP * 5.0)
		game._server_damage(p, wheel.damage)


static func touches(wheel: Dictionary, where: Vector3) -> bool:
	var gap: Vector3 = (where - wheel.at) * Basis(Vector3.UP, yaw_of(wheel))
	if absf(gap.y) > 0.9 or Vector2(gap.x, gap.z).length() > wheel.long or Vector2(gap.x, gap.z).length() < 0.9:
		return false
	for i: int in wheel.hands:
		var one := gap * Basis(Vector3.UP, TAU * i / wheel.hands)
		if one.z < 0.0 and absf(one.x) < 0.36:
			return true
	return false


# --- How it looks ---

func _draw_mark(mark: Dictionary) -> void:
	var node := Node3D.new()
	add_child(node)
	node.global_position = mark.at
	node.rotation.y = mark.yaw
	node.visible = false
	mark.node = node
	mark.skin = _skin(mark.kind, mark.wide > 0.0, mark.size, mark.wide)
	_sheet(node, mark.skin, mark.wide > 0.0, mark.size, mark.wide)


func _skin(kind: String, line: bool, size: float, wide: float) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/floor_mark.gdshader")
	for what: Array in [["line", line], ["size", size], ["wide", wide], ["jagged", kind == "crack"], ["color", COLORS[kind]], ["salt", randf() * 40.0]]:
		skin.set_shader_parameter(what[0], what[1])
	return skin


func _sheet(parent: Node3D, skin: Material, line: bool, size: float, wide: float) -> void:
	var sheet := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(wide * 2.0 + 1.0, size) if line else Vector2.ONE * (size * 2.0 + 0.3)
	sheet.mesh = mesh
	sheet.material_override = skin
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position = Vector3(0, 0.07, -size / 2.0 if line else 0.0)
	parent.add_child(sheet)


## Meshes and paint are made once, or a floor full of coins would make the game stumble.
func _shape(what: String) -> Array:
	if not _shapes.has(what):
		match what:
			"flame": _shapes[what] = [PestLook._cone(0.0, 0.26, 1.0, 5), Effects.glow(Color(0.2, 0.5, 1.0), 0.85)]
			"heart": _shapes[what] = [PestLook._cone(0.0, 0.13, 0.7, 5), Effects.glow(Color(0.65, 0.85, 1.0))]
			"spike": _shapes[what] = [PestLook._cone(0.0, 0.34, 1.0, 5), PestLook._hide(Color(0.2, 0.17, 0.18), 1)]
			"ember": _shapes[what] = [PestLook._cone(0.0, 0.2, 0.7, 5), Effects.glow(Color(1.0, 0.35, 0.08))]
			"coin": _shapes[what] = [PestLook._cone(0.86, 0.9, 0.16, 14), PestLook._plain(Color(0.95, 0.64, 0.16), 0.35)]
			"shaft": _shapes[what] = [PestLook._cone(0.13, 0.13, 1.7, 6), PestLook._hide(Color(0.84, 0.78, 0.64), 2)]
			"knob": _shapes[what] = [PestLook._ball(), PestLook._hide(Color(0.84, 0.78, 0.64), 2)]
			"doll": _shapes[what] = [PestLook._ball(), PestLook._hide(Color(0.78, 0.07, 0.05), 2)]
			"face": _shapes[what] = [PestLook._ball(), PestLook._plain(Color(0.95, 0.84, 0.66), 0.25)]
			"hole": _shapes[what] = [BoxMesh.new(), PestLook._plain(Color(0.25, 0.12, 0.04))]
	return _shapes[what]


func _put(parent: Node3D, what: String, where := Vector3.ZERO) -> MeshInstance3D:
	var it := MeshInstance3D.new()
	it.mesh = _shape(what)[0]
	it.material_override = _shape(what)[1]
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.position = where
	parent.add_child(it)
	return it


## Stands on its foot, so it can grow.
func _flame(parent: Node3D, tall: float) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	_put(root, "flame", Vector3(0, tall / 2.0, 0)).scale = Vector3(1, tall, 1)
	_put(root, "heart", Vector3(0, tall * 0.3, 0)).scale = Vector3(1, tall * 0.8, 1)
	return root


func _come_out(mark: Dictionary) -> void:
	var node: Node3D = mark.node
	match mark.kind:
		"coin":
			var coin := Node3D.new()
			node.add_child(coin)
			_put(coin, "coin")
			_put(coin, "hole", Vector3(0, 0.08, 0)).scale = Vector3(0.34, 0.03, 0.34)
			coin.scale = Vector3.ONE * mark.size
			coin.position.y = 11.0
			coin.rotation = Vector3(randf_range(-0.12, 0.12), randf() * TAU, randf_range(-0.12, 0.12))
			var tween := coin.create_tween()
			tween.tween_property(coin, "position:y", 0.12, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_property(coin, "scale", Vector3(mark.size, 0.01, mark.size), 0.2).set_delay(0.22)
		"bones":
			var bone := Node3D.new()
			node.add_child(bone)
			_put(bone, "shaft", Vector3(0, 0.9, 0))
			for k in 4:
				_put(bone, "knob", Vector3(0.14 if k % 2 else -0.14, 0.08 if k < 2 else 1.75, 0)).scale = Vector3.ONE * 0.38
			bone.scale = Vector3.ONE * 1.25
			bone.position.y = 13.0
			bone.rotation = Vector3(randf_range(-0.4, 0.4), randf() * TAU, randf_range(-0.4, 0.4))
			var tween := bone.create_tween()
			tween.tween_property(bone, "position:y", -0.3, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_property(bone, "position:y", -3.0, 0.3).set_delay(0.45)
		"doll":
			var doll := Node3D.new()
			node.add_child(doll)
			_put(doll, "doll").scale = Vector3(1.15, 1.1, 1.1)
			_put(doll, "face", Vector3(0, 0.12, -0.3)).scale = Vector3(0.7, 0.6, 0.6)
			for side: float in [-0.15, 0.15]:
				_put(doll, "hole", Vector3(side, 0.16, -0.58)).scale = Vector3(0.09, 0.09, 0.06)
			doll.position.y = 11.0
			doll.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
			var tween := doll.create_tween()
			tween.tween_property(doll, "position:y", 0.55, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_property(doll, "scale", Vector3(1.5, 0.05, 1.5), 0.16).set_delay(0.18)
		"boot":  # it had a good many of them in there
			var boot := SerpentLook._boot(node, Vector3(0, 12.0, 0), 4.2)
			boot.rotation = Vector3(randf_range(-0.6, 0.6), randf() * TAU, randf_range(-0.6, 0.6))
			var tween := boot.create_tween()
			tween.tween_property(boot, "position:y", 0.25, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_property(boot, "scale", Vector3(4.6, 0.6, 4.6), 0.12).set_delay(0.1)
		"fire", "crack":
			var rock: bool = mark.kind == "crack"
			var step := 0.8 if rock else 0.95
			for k in range(1, int(mark.size / step)):
				var it: Node3D
				if rock:
					it = Node3D.new()
					node.add_child(it)
					var tall := randf_range(0.6, 1.3)
					_put(it, "spike", Vector3(0, tall / 2.0, 0)).scale = Vector3(1, tall, 1)
					_put(it, "ember", Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.3, 0.3)))
					it.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))
				else:
					it = _flame(node, randf_range(1.2, 2.0))
				it.position = Vector3(randf_range(-0.15, 0.15), 0, -k * step)
				it.scale = Vector3(1, 0.01, 1)
				var tween := it.create_tween()
				tween.tween_property(it, "scale:y", 1.0, 0.07)
				tween.tween_property(it, "scale", Vector3(0.6, 0.01, 0.6), 0.2).set_delay(0.13)


func _sound(kind: String, marks: Array, high: float, wait: float) -> void:
	var middle := Vector3.ZERO
	var many := 0
	for m: Array in marks:
		if m[5] == wait:
			middle += Vector3(m[0], high, m[1])
			many += 1
	var sounds: Array = {"fire": ["fire_ring"], "crack": ["quake"], "coin": ["stomp", "coin"], "doll": ["clunk"], "boot": ["clunk"], "bones": ["clunk"]}.get(kind, [])
	# Bound to the first mark: if the boss dies before, so does the noise
	var mark: Dictionary = _marks.filter(func(m: Dictionary) -> bool: return m.wait == wait and m.age == 0.0)[0]
	(mark.node as Node3D).create_tween().tween_callback(func() -> void:
		for sound: String in sounds:
			game.sounds.play_at(sound, middle / many, 0.0)).set_delay(wait)
