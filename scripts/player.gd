class_name Player
extends CharacterBody3D
## One mage. The owning machine moves it; the server owns health, mana and hits (see main.gd).

const SPEED := 6.5
const JUMP := 6.5
## Timers the server counts down and copies to everyone.
const TIMERS: Array[String] = ["slow_time", "haste_time", "armor_time", "whirl_time", "cloak_time"]
const GRAVITY := 16.0
const MOUSE_SENSITIVITY := 0.0025
const TAP_LENGTH := 12.0
## With a spell loaded, a press shorter than this fires it however far the mouse moved.
const CLICK_MSEC := 200
const GRAB_RANGE := 1.3  # empty hands take a wand just by walking over it
const SWAP_RANGE := 2.2  # with a wand in hand you press a key instead

var game: Game
var peer_id := 1
var is_local := false
var is_bot := false
var passive := false  # a training dummy: stands at home and never casts
var post := Vector3.ZERO  # where a dummy belongs
var home := Vector3.ZERO  # where it stands now; Trade Places moves it

# Owned by the server, copied to clients.
var health := 100.0
var mana := 100.0
var shield := 0.0
var shield_time := 0.0
var slow_time := 0.0
var haste_time := 0.0
var armor_time := 0.0  # stone skin: half damage, cannot be shoved
var whirl_time := 0.0  # whirlwind: sends shots back
var cloak_time := 0.0  # shade cloak: unseen
## The two wands you carry. "" is an empty slot; with that in hand you cast Magic Bolt.
var slots: Array[String] = ["", ""]
var slot := 0
var wand: String:  # the one in hand
	get: return slots[slot]
	set(value): slots[slot] = value

var loaded := ""
var loaded_accuracy := 0.0
var drawing := false
var stroke := PackedVector2Array()
var pressed_at := 0  # msec, when the current stroke began

var _net_position: Vector3
var _motion := Vector3.ZERO  # measured velocity, so remote mages animate the same way
var _last_position := Vector3.ZERO
var _net_yaw := 0.0
var _ignore_pose_until := 0
var _pass_through := 0  # physics frames in which other mages cannot bump us
var _next_grab := 0  # msec
var _shove := Vector3.ZERO  # fading push from a hit
var _glide := 0.0
var _auras: MageAuras
var _bot_sees := Vector3.ZERO
var _bot_cast := 2.5
var _bot_turn := 0.0
var _bot_path_age := 0.0
var _bot_step := Vector3.ZERO
var _bot_was := Vector3.ZERO
var _bot_stuck := 0.0
var _bot_move := Vector3.ZERO

@onready var pivot: Node3D = $CameraPivot
@onready var arm: SpringArm3D = $CameraPivot/Arm
@onready var camera: Camera3D = $CameraPivot/Arm/Camera
@onready var model: MageModel = $Model


func setup(game_: Game, id: int, local: bool, bot: bool, look: int, outfit := {}) -> void:
	game = game_
	peer_id = id
	name = str(id)
	is_local = local
	is_bot = bot
	set_multiplayer_authority(1 if bot else id)
	$Model.build(look, outfit)
	_auras = MageAuras.new()
	add_child(_auras)
	if look == 2:
		_add_dummy_pole()
	$Model.stepped.connect(func() -> void:
		if not is_airborne():
			game.sounds.footstep(global_position, is_local)
			Effects.dust(game.effects, global_position, _motion, haste_time > 0.0))


## Training dummies stand on a pole with a crossbar through the sleeves.
func _add_dummy_pole() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.2, 0.14)
	for part: Array in [[Vector3(0, 0.6, 0.16), Vector3(0.09, 1.2, 0.09)], [Vector3(0, 1.08, 0.16), Vector3(1.25, 0.08, 0.08)], [Vector3(0, 0.03, 0.1), Vector3(0.6, 0.06, 0.6)]]:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.material_override = wood
		m.position = part[0]
		m.scale = part[1]
		$Model.add_child(m)


func _ready() -> void:
	# Standing on another mage must not carry you along: two mages would lift each other into the sky.
	platform_floor_layers = 1
	platform_wall_layers = 0
	arm.add_excluded_object(get_rid())
	if is_local:
		camera.make_current()


func reset_to(where: Vector3, yaw: float) -> void:
	global_position = where
	rotation.y = yaw
	pivot.rotation.x = 0.0
	velocity = Vector3.ZERO
	_shove = Vector3.ZERO
	_glide = 0.0
	_last_position = where
	_motion = Vector3.ZERO
	_net_position = where
	_net_yaw = yaw
	cancel_stroke()
	equip([])
	_pass_mages()
	model.rotation = Vector3.ZERO


func hand_position() -> Vector3:
	return model.wand_tip.global_position


func is_airborne() -> bool:
	if is_multiplayer_authority():
		return not is_on_floor()
	return _ray_down(0.3, 0.45).is_empty()


## Height of the ground, deck or roof under this mage.
func ground_below() -> float:
	var hit := _ray_down(0.5, 40.0)
	return hit.position.y if hit else 0.0


func _ray_down(above: float, length: float) -> Dictionary:
	var from := global_position + Vector3.UP * above
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * length, 1)
	return get_world_3d().direct_space_state.intersect_ray(query)


func chest_position() -> Vector3:
	return global_position + Vector3.UP


## Distance from this mage's body surface to a line segment (negative = inside).
func distance_to_segment(a: Vector3, b: Vector3) -> float:
	var pts := Geometry3D.get_closest_points_between_segments(
		a, b, global_position + Vector3.UP * 0.4, global_position + Vector3.UP * 1.5)
	return pts[0].distance_to(pts[1]) - 0.4


func _process(delta: float) -> void:
	# A cloaked enemy vanishes, but still kicks up dust and makes footsteps.
	var hidden := cloak_time > 0.0 and not is_local
	model.visible = not hidden
	model.set_ghostly(cloak_time > 0.0 and is_local)
	$Shield.visible = shield > 0.0 and not hidden
	_auras.show_for(armor_time > 0.0 and not hidden, whirl_time > 0.0 and not hidden)
	model.animate(delta, basis.inverse() * _motion, is_airborne(), drawing or model.charged)
	if is_local:
		game.sounds.set_drawing(drawing)


func _physics_process(delta: float) -> void:
	if _pass_through > 0:
		_pass_through -= 1
		if _pass_through == 0:
			collision_mask = 3
	if is_bot:
		if multiplayer.is_server():
			_bot_think(delta)
	elif is_local:
		var input := Vector2.ZERO
		if game.round_active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			input = Input.get_vector("left", "right", "forward", "back")
			if Input.is_action_just_pressed("jump") and is_on_floor():
				velocity.y = JUMP
		_move(basis * Vector3(input.x, 0, input.y), delta)
		_reach_for_wand()
		if not game.in_lair:
			_sync_pose.rpc(global_position, rotation.y)
	else:
		if global_position.distance_to(_net_position) > 4.0:
			global_position = _net_position
		global_position = global_position.lerp(_net_position, minf(1.0, delta * 18.0))
		rotation.y = lerp_angle(rotation.y, _net_yaw, minf(1.0, delta * 18.0))
	var measured := (global_position - _last_position) / delta
	_last_position = global_position
	if measured.length() < 20.0:  # ignore blinks
		_motion = measured


## An empty slot fills as you walk past; with two wands you press a key, so you never lose one by accident.
func _reach_for_wand() -> void:
	if not game.round_active or Time.get_ticks_msec() < _next_grab:
		return
	var stand := game.stand_near(global_position, SWAP_RANGE)
	if stand < 0:
		return
	var there := game.stands[stand].wand
	var pressed := Input.is_action_just_pressed("swap")
	if there in slots:
		if pressed:
			_ask_for_slot(slots.find(there))
	elif pressed or ("" in slots and global_position.distance_to(game.stands[stand].global_position) < GRAB_RANGE):
		_next_grab = Time.get_ticks_msec() + 300
		game.request_wand.rpc_id(1, stand)


func _ask_for_slot(wanted: int) -> void:
	if wanted != slot and not drawing:
		game.request_slot.rpc_id(1, wanted)


## Called on every machine when the server changes what this mage holds.
func take_wand(new_wand: String, into := slot) -> void:
	slots[into] = new_wand
	if into == slot:
		switch_to(slot)


## Both slots at once, with the preferred one in hand unless it is empty.
func equip(wands: Array, hand := 0) -> void:
	for i in 2:
		slots[i] = wands[i] if i < wands.size() else ""
	switch_to(hand if slots[hand] != "" or slots[1 - hand] == "" else 1 - hand)


func switch_to(new_slot: int) -> void:
	slot = new_slot
	loaded = ""
	model.set_wand(wand)
	show_loaded("")


func _move(direction: Vector3, delta: float) -> void:
	var speed := SPEED * (0.5 if slow_time > 0.0 else 1.0) * (Spells.DATA.skate.boost if haste_time > 0.0 else 1.0) * (0.6 if drawing else 1.0)
	var target := direction * speed
	target += _shove
	_shove = _shove.lerp(Vector3.ZERO, minf(1.0, delta * 4.0))
	velocity.x = move_toward(velocity.x, target.x, 60.0 * delta)
	velocity.z = move_toward(velocity.z, target.z, 60.0 * delta)
	velocity.y -= GRAVITY * delta
	_glide = maxf(0.0, _glide - delta)
	if _glide > 0.0:
		velocity.y = maxf(velocity.y, -2.2)
	move_and_slide()
	_keep_in_arena()


## Shoved by a hit, or lifted by an updraft. Runs on the machine that moves this mage.
func push(force: Vector3, glide: float) -> void:
	_shove += force * Vector3(1, 0, 1)
	velocity.x += force.x
	velocity.z += force.z
	if force.y > 0.0:
		velocity.y = maxf(velocity.y, 0.0) + force.y
	_glide = maxf(_glide, glide)


## Moves at once on every machine. Position updates sent before the jump are ignored,
## or the other mage would seem to snap back onto the spot you just landed on.
func jump_to(where: Vector3) -> void:
	global_position = where
	_net_position = where
	_ignore_pose_until = Time.get_ticks_msec() + 250
	velocity = Vector3.ZERO
	_shove = Vector3.ZERO
	_pass_mages()


## The physics engine needs a moment to notice a jump. Until then the mage who just left this spot
## still seems to be here, and bumping into them throws you across the arena.
func _pass_mages() -> void:
	collision_mask = 1
	_pass_through = 4


func _keep_in_arena() -> void:
	var flat := Vector2(global_position.x, global_position.z).limit_length(game.arena.radius)
	global_position = Vector3(flat.x, maxf(global_position.y, game.arena.floor_y), flat.y)


@rpc("authority", "call_remote", "unreliable_ordered")
func _sync_pose(where: Vector3, yaw: float) -> void:
	if Time.get_ticks_msec() < _ignore_pose_until:
		return
	_net_position = where
	_net_yaw = yaw


# --- Drawing and casting (local player only) ---

func _unhandled_input(event: InputEvent) -> void:
	if not is_local:
		return
	if event.is_action_pressed("switch") or (event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]):
		_ask_for_slot(1 - slot)
	elif event.is_action_pressed("slot1"):
		_ask_for_slot(0)
	elif event.is_action_pressed("slot2"):
		_ask_for_slot(1)
	elif event.is_action_pressed("ui_cancel"):
		cancel_stroke()
		game.set_mouse_captured(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			if event.pressed:
				game.set_mouse_captured(true)
		elif event.pressed and game.round_active:
			drawing = true
			stroke = PackedVector2Array([Vector2.ZERO])
			pressed_at = Time.get_ticks_msec()
		elif not event.pressed and drawing:
			finish_stroke()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if drawing:
			stroke.append(stroke[stroke.size() - 1] + event.relative)
			game.hud.show_stroke(stroke)
		else:
			_look(event.relative)


func _look(motion: Vector2) -> void:
	rotate_y(-motion.x * MOUSE_SENSITIVITY)
	pivot.rotation.x = clampf(pivot.rotation.x - motion.y * MOUSE_SENSITIVITY, -1.1, 0.7)


func cancel_stroke() -> void:
	drawing = false
	stroke = PackedVector2Array()
	if is_local:
		game.hud.show_stroke(stroke)


func finish_stroke() -> void:
	var drawn := stroke
	cancel_stroke()
	var length := GestureRecognizer.stroke_length(drawn)
	var quick := Time.get_ticks_msec() - pressed_at < CLICK_MSEC
	# Anything too quick or too small to be a shape is a click when a spell is waiting.
	if loaded != "" and (quick or length < GestureRecognizer.MIN_LENGTH):
		fire_at(aim_point())
		# The camera held still during the press, so catch up with the mouse now.
		_look(drawn[drawn.size() - 1] - drawn[0])
		return
	if length < TAP_LENGTH:
		return
	if game.in_lair and game.keeper.cauldron.in_reach(self):
		# Chores first: here your drawings go into the potion.
		game.hud.show_result(drawn, game.keeper.cauldron.stir(drawn))
		return
	var result := GestureRecognizer.recognize(drawn, Wands.spells(wand))
	game.hud.show_result(drawn, result)
	if result.spell == "":
		return
	if Spells.is_instant(result.spell):
		# Whatever was loaded stays loaded, so you can defend and then fire.
		_request(result.spell, aim_point(), result.accuracy)
		return
	loaded = result.spell
	loaded_accuracy = result.accuracy
	game.announce_loaded.rpc(loaded, Spells.is_critical(loaded_accuracy))


func fire_at(target: Vector3) -> void:
	if loaded == "blink":
		target = blink_target(loaded_accuracy)
	if _request(loaded, target, loaded_accuracy):
		loaded = ""
		game.announce_loaded.rpc("", false)


func _request(spell: String, target: Vector3, accuracy: float) -> bool:
	if not game.round_active:
		return false
	if mana < Spells.DATA[spell].mana:
		game.hud.show_no_mana()
		return false
	game.request_cast.rpc_id(1, spell, target, accuracy)
	return true


## The world point under the crosshair.
func aim_point() -> Vector3:
	var forward := -camera.global_basis.z
	# Start level with the mage so a pillar behind you can't catch the ray.
	var from := camera.global_position + forward * arm.get_hit_length()
	var to := from + forward * 80.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 3, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else to


## Blink goes the way you are walking, or forward when standing still.
func blink_target(accuracy: float) -> Vector3:
	var input := Input.get_vector("left", "right", "forward", "back")
	if input == Vector2.ZERO:
		input = Vector2(0, -1)
	return global_position + (basis * Vector3(input.x, 0, input.y)).normalized() * Spells.blink_distance(accuracy)


func blink_to(target: Vector3) -> void:
	var motion := target - global_position
	var collision := KinematicCollision3D.new()
	if test_move(global_transform.translated(Vector3.UP * 0.1), motion, collision):
		motion = collision.get_travel()
	global_position += motion
	_pass_mages()
	_keep_in_arena()


func show_loaded(spell: String, critical := false) -> void:
	model.set_charge(spell != "", critical, Spells.DATA[spell].color if spell != "" else Color.WHITE)


# --- Practice opponent ---

func _bot_think(delta: float) -> void:
	var enemy := game.opponent_of(peer_id)
	if enemy == null and game.in_lair:  # nobody down here: back to its place
		home = post
		_go_home(delta)
		return
	if enemy == null or not game.round_active:
		_move(Vector3.ZERO, delta)
		return
	if enemy.cloak_time <= 0.0:
		_bot_sees = enemy.global_position  # a cloaked mage is only remembered
	var to_enemy := _bot_sees - global_position
	to_enemy.y = 0.0
	rotation.y = atan2(-to_enemy.x, -to_enemy.z)
	if passive:
		_go_home(delta)
		return
	_bot_turn -= delta
	var sees := _can_see(_bot_sees + Vector3.UP)
	var goal := game.nearest_wand(global_position) if wand == "" else -1
	if goal >= 0:
		# Fetch a wand first, throwing magic bolts on the way.
		var spot := game.stands[goal].global_position
		_bot_move = _walk_to(spot, delta) * 0.85
		_bot_turn = 0.0
		if global_position.distance_to(spot) < GRAB_RANGE * 0.9:
			game.server_take_wand(peer_id, goal)
	elif not sees:
		_bot_move = _walk_to(_bot_sees, delta) * 0.8
		_bot_turn = 0.0
	elif _bot_turn <= 0.0:
		_bot_turn = randf_range(0.7, 1.8)
		var approach := clampf((to_enemy.length() - 11.0) / 6.0, -1.0, 1.0)
		_bot_move = basis * Vector3([-1.0, 1.0].pick_random(), 0, -approach).normalized() * 0.7
	_move(_bot_move, delta)
	_bot_cast -= delta
	if _bot_cast <= 0.0 and sees:
		_bot_cast = randf_range(2.2, 3.6)
		var spells := Wands.spells(wand)
		var spell: String = spells[0]
		if spells.size() > 1:
			var roll := randf()
			if wand == "fire" and health < 45.0 and roll < 0.5:
				spell = "heal"
			elif wand == "earth" and to_enemy.length() < 7.0 and roll < 0.35:
				spell = "quake"
			elif roll > 0.88 and wand not in ["fire", "earth"]:
				spell = spells[2]
			elif roll > 0.7:
				spell = spells[1]
		var aim := _bot_sees + Vector3.UP + Vector3(randf_range(-1.4, 1.4), randf_range(-0.4, 0.4), randf_range(-1.4, 1.4))
		if spell == "blink":
			aim = global_position + basis.x * [-1.0, 1.0].pick_random() * 8.0
		game.server_cast(peer_id, spell, aim, 0.25)


func _go_home(delta: float) -> void:
	var away := (home - global_position) * Vector3(1, 0, 1)
	_move(_walk_to(home, delta) * 0.6 if away.length() > 0.6 else Vector3.ZERO, delta)


func _can_see(target: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(chest_position(), target, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Direction to walk to get somewhere, round walls and up ramps.
func _walk_to(goal: Vector3, delta: float) -> Vector3:
	_bot_path_age -= delta
	if _bot_path_age <= 0.0:
		_bot_path_age = 0.2
		_bot_step = goal
		for point in NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, goal, true):
			if Vector2(point.x - global_position.x, point.z - global_position.z).length() > 0.5:
				_bot_step = point
				break
	# Caught on a ledge or a log? Hop over it.
	_bot_stuck += delta
	if global_position.distance_to(_bot_was) > 0.4:
		_bot_was = global_position
		_bot_stuck = 0.0
	elif _bot_stuck > 0.4 and is_on_floor():
		velocity.y = JUMP
		_bot_stuck = 0.0
	var way := _bot_step - global_position
	way.y = 0.0
	return way.normalized()
