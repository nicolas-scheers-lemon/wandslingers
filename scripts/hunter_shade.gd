extends Hunter
## Moon Ring's hunter: the shadow of whoever it is after, a head too tall, and with eyes of its own.

const DARK := Color(0.3, 0.02, 0.05)
const DEEP := -3.1

var _of := 0  # whose shadow it is
var _mage: MageModel
var _skin := ShaderMaterial.new()
var _pool := MeshInstance3D.new()
var _echoes: Array[MeshInstance3D] = []  # where it was a moment ago
var _echo_age := 0.0


func _prepare() -> void:
	voice = "whisper"
	tread = ""


func _build() -> void:
	_skin.shader = preload("res://shaders/ghost.gdshader")
	_skin.set_shader_parameter("color", DARK)
	_skin.set_shader_parameter("sway", 0.05)
	_shine(RED, 1.2)
	_body.position.y = DEEP
	_pool.mesh = _cone(1.0, 1.0, 0.03, 18)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.05, 0.0, 0.01)
	_pool.material_override = ink
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.position.y = 0.03
	add_child(_pool)
	_become(game.hunt.quarry)


func act(what: String) -> void:
	super(what)
	match what:
		"sink", "surface": game.sounds.play_at("whisper", chest(), 3.0)
		"swing", "throw": _mage.slap()


func _become(who: int) -> void:
	var prey: Player = game.players.get(who)
	if prey == null and _mage:
		return
	if _mage:
		_mage.free()
		SpellLooks.impact(game.effects, chest(), "cloak", 0.9)
	_of = who
	_mage = MageModel.new()
	_body.add_child(_mage)
	_mage.scale = Vector3.ONE * 1.28
	_mage.build(prey.model._look if prey else 0, prey.model.worn if prey else {})
	for part: MeshInstance3D in _mage.find_children("*", "MeshInstance3D", true, false):
		if part != _mage.wand_tip:
			part.material_override = _skin
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leave_echoes()
	for side: float in [-1.0, 1.0]:
		_part(_mage._head, _ball(), _plain(Color(1.0, 0.85, 0.75), 3.0), Vector3(0.13 * side, 0.06, -0.3), Vector3(0, 0, -18 * side), Vector3(0.14, 0.075, 0.06))


## Copies of itself that hang in the air behind it and fall apart. One mesh each, so they cost next to nothing.
func _leave_echoes() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var spots := PackedVector2Array()
	var corners := PackedInt32Array()
	var shapes: Array[Mesh] = []
	var places: Array[Transform3D] = []
	for part: MeshInstance3D in _mage.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null or not part.visible or part == _mage.wand_tip:
			continue
		var at := Transform3D.IDENTITY
		var up: Node = part
		while up != _body:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		if (at.basis * part.get_aabb().size).length() < 0.12:  # nobody misses a button in a ghost of a ghost
			continue
		shapes.append(part.mesh)
		places.append(at)
	# The graphics card takes a millisecond to hand back each shape, so ask for a few per frame
	var whose := _mage
	var since := Time.get_ticks_usec()
	for i in shapes.size():
		if Time.get_ticks_usec() - since > 1500:
			await get_tree().process_frame
			if _mage != whose:  # it became someone else meanwhile
				return
			since = Time.get_ticks_usec()
		var at := places[i]
		var upright := Transform3D(at.basis.inverse().transposed(), Vector3.ZERO)
		for surface in shapes[i].get_surface_count():
			var had := shapes[i].surface_get_arrays(surface)
			var first := points.size()
			var more: PackedVector3Array = had[Mesh.ARRAY_VERTEX]
			points.append_array(at * more)
			normals.append_array(upright * (had[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			if had[Mesh.ARRAY_TEX_UV] != null:
				spots.append_array(had[Mesh.ARRAY_TEX_UV])
			spots.resize(points.size())
			if had[Mesh.ARRAY_INDEX] != null:
				for corner: int in had[Mesh.ARRAY_INDEX]:
					corners.append(first + corner)
			else:
				corners.append_array(PackedInt32Array(range(first, points.size())))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _echoes.is_empty():
		for i in 5:
			var echo := MeshInstance3D.new()
			echo.material_override = _skin.duplicate()
			echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			echo.top_level = true
			echo.hide()
			add_child(echo)
			_echoes.append(echo)
	for echo in _echoes:
		echo.mesh = mesh


func _trail_echoes(delta: float) -> void:
	_echo_age += delta
	var walks := _doing == "walk" and _speed > 1.0 and not _echoes.is_empty()
	if walks and _echo_age > 0.15:
		_echo_age = 0.0
		var last: MeshInstance3D = _echoes.pop_back()
		_echoes.push_front(last)
		last.global_transform = _mage.global_transform * _mage.transform.affine_inverse()
		last.set_meta("age", 0.0)
		last.show()
	for echo in _echoes:
		if echo.visible:
			var age: float = echo.get_meta("age") + delta
			echo.set_meta("age", age)
			(echo.material_override as ShaderMaterial).set_shader_parameter("faded", 0.35 + age * 0.9)
			if age > 0.7:
				echo.hide()


func _move(delta: float, moving: float, _ease_: float, _turn: float) -> void:
	if game.hunt.quarry != _of and game.players.has(game.hunt.quarry) and _doing != "leave":
		_become(game.hunt.quarry)
	var pool := 0.0
	var glides := moving if _doing == "walk" else 0.0
	match _doing:
		"rise":
			_body.position.y = lerpf(DEEP, 0.0, smoothstep(0.1, 1.5, _since))
			pool = 1.0 - smoothstep(1.3, 1.8, _since)
		"sink":
			_body.position.y = lerpf(0.0, DEEP, smoothstep(0.0, 0.75, _since))
			pool = smoothstep(0.0, 0.25, _since)
		"surface":
			_body.position.y = lerpf(DEEP, 0.0, smoothstep(0.15, 0.75, _since))
			pool = 1.0 - smoothstep(0.7, 0.9, _since)
		"leave": pass
		_: _body.position.y = 0.0
	pool = maxf(pool, 0.75 * glides)  # it drags its darkness along
	_pool.visible = pool > 0.01
	_pool.scale = Vector3(maxf(pool, 0.01), 1.0, maxf(pool, 0.01)) * Vector3(1.15, 1, 1.15)
	_trail_echoes(delta)
	_mage.animate(delta, Vector3(0, 0, -_speed if _doing == "leap" else 0.0), _doing == "leap", _doing in ["rise", "surface"])
	# No steps. It leans over and slides at you, and now and then it is suddenly a little closer.
	var jerk := smoothstep(0.86, 0.9, fposmod(_since * 0.75, 1.0)) * (1.0 - smoothstep(0.96, 1.0, fposmod(_since * 0.75, 1.0)))
	_body.position.z = lerpf(_body.position.z, -0.55 * jerk * glides, minf(1.0, delta * 26.0))
	_body.position.x = lerpf(_body.position.x, 0.12 * sin(_since * 1.7) * glides, minf(1.0, delta * 8.0))
	_mage.rotation.x = -0.34 * moving + 0.35 * _hit
	_mage.rotation.y = lerpf(_mage.rotation.y, _gaze.y * 0.5, minf(1.0, delta * 6.0))
	if _doing == "draw":
		_mage.rotation.x = 0.4 * smoothstep(0.0, 0.6, _since)
	if _doing == "gloat":
		_mage.rotation.z = 0.2 * sin(_since * 8.0)
	else:
		_mage.rotation.z = (0.09 * sin(_since * 1.7 + 0.7) + 0.35 * jerk) * glides
