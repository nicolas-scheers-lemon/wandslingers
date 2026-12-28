class_name Player
extends CharacterBody3D
## One mage. The owning machine moves it; the server owns health, mana and hits (see main.gd).

signal drew(spell: String)  # you drew something; "" if it was no spell

const SPEED := 6.5
const JUMP := 6.5
## Timers the server counts down and copies to everyone.
const TIMERS: Array[String] = ["slow_time", "haste_time", "armor_time", "rune_time", "whirl_time", "cloak_time", "small_time", "briar_time", "root_time", "hot_time", "blaze_time"]
const GRAVITY := 16.0
const EDGES := 4  # the collision layer of what only stops mages
const EYES := Vector3(0, 1.7, 0)  # where the camera turns
const HEAD := Vector3(0, 1.55, 0)
const LOOK_UP := 1.15  # how far you can look up, in radians: enough to see the top of a tower from its foot
const MOUSE_SENSITIVITY := 0.0025
const TAP_LENGTH := 12.0
## With a spell loaded, a press shorter than this fires it however far the mouse moved.
const CLICK_MSEC := 200
const GRAB_RANGE := 1.3  # empty hands take a wand just by walking over it
const BOT_REACH := 10.0  # how far a bot walks for an item
const SWAP_RANGE := 2.2  # with a wand in hand you press a key instead

var holder: Node3D  # what carries you, instead of your feet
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
var rune_time := 0.0  # rune shield: sends shots back
var hot_time := 0.0  # Hotfoot: your steps burn
var hot_power := 1.0
var whirl_time := 0.0  # whirlwind: leaps, floats down and shoves mages away
var _landing: MeshInstance3D
var _lost_for := 0.0  # how long the mage at this machine has not been able to see this one
var blaze_time := 0.0  # the whirlwind is on fire; see NightShift.server_kindle
var _topple: Tween
var cloak_time := 0.0  # shade cloak: unseen
var briar_time := 0.0  # briar coat: a third of every hit goes back
var root_time := 0.0  # held by a snapjaw
var down := false  # out of this round
var small_time := 0.0  # shrunk by a mushroom: harder to hit
var item := ""  # what the free hand holds; see items.gd
var item_left := 0
var tome_open := false
var tome_read := 0  # pages done
var tome_rune := ""  # the one to draw now
var tome_skill := 0.0  # how well the pages were drawn, added up; server only
var _tome: TomeRune
var _hops_asked := 0  # jumps off thin air the server has not counted yet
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

var _trail := PoseTrail.new()  # where a mage from another machine has been
var ride := -1  # the train this mage stands on, or jumped off from; see MonkeyRoad.ride_offset
var carry := Vector3.ZERO  # how fast that goes
var _flew := false
var _slip := Vector3.ZERO  # fades: how far we show them from where they are, after a jump
var _motion := Vector3.ZERO  # measured velocity, so remote mages animate the same way
var _last_position := Vector3.ZERO
var _ignore_pose_until := 0
var _pass_through := 0  # physics frames in which other mages cannot bump us
var _next_grab := 0  # msec
var _next_item := 0
var _shove := Vector3.ZERO  # fading push from a hit
var _auras: MageAuras
var _lights := MageLights.new()
var _bot_sees := Vector3.ZERO
var _bot_cast := 2.5
var _bot_slap := 0.0
var _bot_turn := 0.0
var _bot_path_age := 0.0
var _bot_step := Vector3.ZERO
var _bot_was := Vector3.ZERO
var _bot_stuck := 0.0
var _bot_spot := Vector3.INF  # from where it can see a rival it cannot walk to
var _bot_spot_age := 0.0
var _bot_move := Vector3.ZERO

# A pest has none of these.
@onready var pivot: Node3D = get_node_or_null("CameraPivot")
@onready var arm: SpringArm3D = get_node_or_null("CameraPivot/Arm")
@onready var camera: Camera3D = get_node_or_null("CameraPivot/Arm/Camera")
@onready var model: MageModel = get_node_or_null("Model")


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
	add_child(_lights)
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
	ride = -1
	carry = Vector3.ZERO
	velocity = Vector3.ZERO
	_shove = Vector3.ZERO
	_last_position = where
	_motion = Vector3.ZERO
	_trail.clear()
	cancel_stroke()
	equip([])
	hold_item("", 0)
	_stand()
	_pass_mages()
	model.rotation = Vector3.ZERO


func can_act() -> bool:
	return game.round_active and not down


## Fallen in the Night Shift, and waiting for a friend: you float about, but can only draw your own rune.
func is_soul() -> bool:
	return down and not is_bot and game.crew.on and game.round_active


## Out of the round: others walk and shoot over you, and you watch them until the next one.
func fall() -> void:
	down = true
	cancel_stroke()
	loaded = ""
	show_loaded("")
	collision_layer = 0
	_topple = create_tween()
	_topple.tween_property(model, "rotation:x", PI / 2, 0.5)
	if game.crew.on:  # and what is left of you gets up again
		_topple.tween_property(model, "rotation:x", 0.0, 0.7).set_delay(0.6)


## Once the duel is over.
func get_up() -> void:
	if down:
		if _topple:
			_topple.kill()
		_stand()
		create_tween().tween_property(model, "rotation:x", 0.0, 0.4)


func _stand() -> void:
	down = false
	collision_layer = 2
	pivot.transform = Transform3D(Basis(Vector3.RIGHT, pivot.rotation.x), EYES)


## Your eyes follow whoever is nearest and still standing; the mouse turns them.
func _watch(delta: float) -> void:
	var best: Player = null
	for other: Player in game.players.values():
		if not other.down and not other is Pest and (best == null or other.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = other
	if best and game.round_active:
		pivot.global_position = pivot.global_position.lerp(best.global_position + EYES, minf(1.0, delta * 5.0))


func hand_position() -> Vector3:
	return model.wand_tip.global_position


func item_position() -> Vector3:
	return model.item_place.global_position


## 1, or less while a mushroom has shrunk you.
func body_size() -> float:
	return ItemRules.SMALL if small_time > 0.0 else 1.0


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
	return global_position + Vector3.UP * body_size()


## Where somebody who comes down there would land on it. Only the skeleton has more than one place.
func below(_who: Vector3) -> Vector3:
	return global_position


## How high the top of this mage is, in the world, and how wide.
func crown() -> float:
	return global_position.y + 1.75 * body_size()


func girth() -> float:
	return 0.4 * body_size()


## Distance from this mage's body surface to a line segment (negative = inside).
func distance_to_segment(a: Vector3, b: Vector3) -> float:
	var size := body_size()
	var pts := Geometry3D.get_closest_points_between_segments(
		a, b, global_position + Vector3.UP * 0.4 * size, global_position + Vector3.UP * 1.5 * size)
	return pts[0].distance_to(pts[1]) - 0.4 * size


func _process(delta: float) -> void:
	# A cloaked enemy vanishes, but still kicks up dust and makes footsteps.
	# So does one behind a wall, even if your camera can peek round it.
	var hidden := not is_local and (cloak_time > 0.0 or _lost_for > 0.25)
	if is_local and game.keeper.is_reading() and not game.keeper.shows_you():
		hidden = true  # or your own hat would be in the way
	model.visible = not hidden
	model.scale = Vector3.ONE * lerpf(model.scale.x, body_size(), minf(1.0, delta * 9.0))
	model.set_ghostly(cloak_time > 0.0 and is_local or is_soul())
	model.position.y = lerpf(model.position.y, 0.35 + 0.1 * sin(Time.get_ticks_msec() / 400.0) if is_soul() else 0.0, minf(1.0, delta * 3.0))
	$Shield.visible = shield > 0.0 and not hidden
	_auras.show_for(armor_time > 0.0 and not hidden, whirl_time > 0.0 and not hidden, rune_time > 0.0 and not hidden, briar_time > 0.0 and not hidden, hot_time > 0.0 and not hidden)
	_auras.set_alight(blaze_time > 0.0)
	_show_lights(delta, hidden)
	if _tome:
		_tome.show_state(delta, tome_open and not hidden and not down, tome_read, tome_rune)
	model.animate(delta, basis.inverse() * _motion, is_airborne(), drawing or model.charged)
	if is_local:
		game.sounds.set_drawing(drawing)


## Health shows on the clothes, mana only while some is missing.
func _show_lights(delta: float, hidden: bool) -> void:
	_lights.visible = not hidden
	_lights.show_state(delta, mana if is_local and mana < 99.5 else -1.0)
	model.show_wins(delta, 0 if game.training else int(game.scores.get(peer_id, 0)))
	model.show_health(delta, health)


func _look_for_others(delta: float) -> void:
	var foggy := can_act() and not game.in_lair and not game.crew.on  # you never lose sight of a friend
	for other: Player in game.players.values():
		if other != self:
			other._lost_for = other._lost_for + delta if foggy and not can_see(other) else 0.0


## Whether any part of another mage is in plain view. Magic ice is see-through.
func can_see(other: Player) -> bool:
	var eyes := global_position + Vector3.UP * 1.5
	var side := (other.global_position - global_position).cross(Vector3.UP).normalized() * 0.4
	for spot: Vector3 in [Vector3.UP * 1.6, Vector3.UP + side, Vector3.UP - side, Vector3.UP * 0.3]:
		var query := PhysicsRayQueryParameters3D.create(eyes, other.global_position + spot * other.body_size(), 1)
		var wall := get_world_3d().direct_space_state.intersect_ray(query)
		if wall.is_empty() or wall.collider.has_meta("zone"):
			return true
	return false


func _physics_process(delta: float) -> void:
	if is_local:
		if down and not is_soul():
			_watch(delta)
		_look_for_others(delta)
		_show_landing_spot()
	if _pass_through > 0:
		_pass_through -= 1
		if _pass_through == 0:
			collision_mask = 3 | EDGES
	if is_bot and multiplayer.is_server():
		_bot_think(delta)
		for id: int in game.listeners():
			_sync_pose.rpc_id(id, Engine.get_physics_frames(), global_position, rotation.y)
	elif is_local:
		var input := Vector2.ZERO
		if (can_act() or is_soul() or game.match_over and not down) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not game.keeper.is_reading() and not game.talk.writing and game.hud.on_the_way() <= 0.0:
			input = Input.get_vector("left", "right", "forward", "back")
			if Input.is_action_just_pressed("jump") and not down:
				jump()
		if is_instance_valid(holder):  # hanging from an owl, or sitting in a boat
			velocity = Vector3.ZERO
			global_position = holder.global_position
		else:
			_move(basis * Vector3(input.x, 0, input.y), delta)
		_reach_for_wand()
		_reach_for_item()
		var where := game.climb.place().off_ride(ride, global_position) if ride >= 0 and game.climb.on else global_position
		for id: int in game.listeners():
			_sync_pose.rpc_id(id, Engine.get_physics_frames(), where, rotation.y)
	else:
		_follow(delta)
		if is_instance_valid(holder):
			global_position = holder.global_position
	var measured := (global_position - _last_position) / delta
	_last_position = global_position
	if measured.length() < 20.0:  # ignore blinks
		_motion = measured - carry


## An empty slot fills as you walk past; with two wands you press a key, so you never lose one by accident.
func _reach_for_wand() -> void:
	if not can_act() or game.talk.writing or Time.get_ticks_msec() < _next_grab:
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


## Walk over an item with a free hand to take it, or press the key to trade.
func _reach_for_item() -> void:
	if not can_act() or game.talk.writing or Time.get_ticks_msec() < _next_item:
		return
	var spot := game.items.nearest(global_position, SWAP_RANGE)
	if spot < 0:
		return
	var close := global_position.distance_to(game.items.spots[spot].global_position) < GRAB_RANGE
	if (item == "" and close) or (item != "" and Input.is_action_just_pressed("swap")):
		_next_item = Time.get_ticks_msec() + 300
		game.items.request_item.rpc_id(1, spot)


## Called on every machine when the server changes what is in the free hand.
func hold_item(new_item: String, left: int) -> void:
	_hops_asked = maxi(0, _hops_asked - 1) if new_item == "boots" and item == "boots" and left == item_left - 1 else 0
	item = new_item
	item_left = left
	model.set_item(item, left)
	tome_skill = 0.0
	read_tome(false, 0, "")


## No use drinking when nothing is missing.
func can_use_item() -> bool:
	return item != "" and item != "boots" and not (item == "potion" and health >= 100.0) and not (item == "moonwater" and mana >= 99.0)


func read_tome(open: bool, read: int, rune: String) -> void:
	tome_open = open
	tome_read = read
	tome_rune = rune
	if item == "tome":
		model.open_tome(open)
		if _tome == null:
			_tome = TomeRune.new()
			_tome.position = Vector3(-1.2, 1.75, -0.35)
			add_child(_tome)


## All its runes are drawn: the next click opens the black hole.
func tome_ready() -> bool:
	return item == "tome" and tome_open and tome_read >= ItemRules.PAGES


func use_item(target: Vector3) -> void:
	if item == "" or not can_act() or drawing:
		return
	if can_use_item():
		game.items.request_use.rpc_id(1, target)
	else:
		game.sounds.play("fizzle", -8.0)


func _ask_for_slot(wanted: int) -> void:
	if wanted != slot and not drawing:
		game.request_slot.rpc_id(1, wanted)


## Called on every machine when the server changes what this mage holds.
func take_wand(new_wand: String, into := slot) -> void:
	slots[into] = new_wand
	model.set_spare(slots[1 - slot])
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
	model.set_spare(slots[1 - slot])
	show_loaded("")


func _move(direction: Vector3, delta: float) -> void:
	if is_soul() and game.climb.on:
		game.climb.drift(self, direction, delta)
		return
	var speed := SPEED * (0.5 if slow_time > 0.0 else 1.0) * (Spells.DATA.skate.boost if haste_time > 0.0 else Spells.DATA.hotfoot.boost if hot_time > 0.0 else 1.0) * (0.6 if drawing else 1.0) * (0.0 if root_time > 0.0 else 1.0)
	var target := direction * speed
	target += _shove
	if carry != Vector3.ZERO:
		if not is_on_floor():
			target += carry
		elif _flew:  # from here on the roof takes you along by itself
			velocity -= carry * Vector3(1, 0, 1)
	_flew = not is_on_floor()
	_shove = _shove.lerp(Vector3.ZERO, minf(1.0, delta * 4.0))
	velocity.x = move_toward(velocity.x, target.x, 60.0 * delta)
	velocity.z = move_toward(velocity.z, target.z, 60.0 * delta)
	velocity.y -= GRAVITY * delta
	if whirl_time > 0.0:
		velocity.y = maxf(velocity.y, -2.2)
	move_and_slide()
	_keep_in_arena()


func jump() -> void:
	if root_time > 0.0 or is_instance_valid(holder):
		return
	if is_on_floor():
		velocity.y = Spells.DATA.whirlwind.jump if whirl_time > 0.0 else JUMP
	elif item == "boots" and item_left > _hops_asked:
		velocity.y = maxf(velocity.y, Items.DATA.boots.jump)
		if is_bot:
			game.items.server_hop(peer_id)
		else:
			_hops_asked += 1
			game.items.request_hop.rpc_id(1)


## Shoved by a hit, a quake or a whirlwind. Runs on the machine that moves this mage.
func push(force: Vector3) -> void:
	_shove += force * Vector3(1, 0, 1)
	velocity.x += force.x
	velocity.z += force.z
	if force.y > 0.0:
		velocity.y = maxf(velocity.y, 0.0) + force.y


## Moves at once on every machine. Position updates sent before the jump are ignored,
## or the other mage would seem to snap back onto the spot you just landed on.
func jump_to(where: Vector3) -> void:
	global_position = where
	_trail.clear()
	_ignore_pose_until = Time.get_ticks_msec() + 250
	velocity = Vector3.ZERO
	_shove = Vector3.ZERO
	ride = -1
	carry = Vector3.ZERO
	_pass_mages()


## The physics engine needs a moment to notice a jump. Until then the mage who just left this spot
## still seems to be here, and bumping into them throws you across the arena.
func _pass_mages() -> void:
	collision_mask = 1 | EDGES
	_pass_through = 4


func _keep_in_arena() -> void:
	var here := game.arena.confine(global_position) if is_bot else game.arena.keep(global_position)
	game.arena.threw_back(self, (global_position - here) * Vector3(1, 0, 1))
	global_position = Vector3(here.x, clampf(here.y, game.arena.floor_y, game.arena.ceiling), here.z)


## Not "ordered": Steam makes such messages wait for lost ones, and then they all come at once. The frame number
## puts them in order instead.
@rpc("authority", "call_remote", "unreliable")
func _sync_pose(frame: int, where: Vector3, yaw: float) -> void:
	if Time.get_ticks_msec() < _ignore_pose_until:
		return
	var fresh := _trail.is_empty()
	_trail.add(frame, where, yaw)
	if fresh:
		_slip = global_position - _really(where)


## Moves a mage from another machine along their trail.
func _follow(delta: float) -> void:
	var pose := _trail.play(delta)
	if pose.is_empty():
		return
	_slip = _slip.lerp(Vector3.ZERO, minf(1.0, delta * 12.0)) if _slip.length() < PoseTrail.LEAP else Vector3.ZERO
	global_position = _really(pose.where) + _slip
	rotation.y = pose.yaw


## Somebody on a train sends where they are on that train, or they would seem to run after it.
func _really(where: Vector3) -> Vector3:
	carry = Vector3.ZERO
	if where.y < 2000.0 or not game.climb.on:
		return where
	carry = game.climb.place().rides.speed(roundi(where.y / RoadRides.STEP) - 1, game.climb.clock)
	return game.climb.place().on_ride(where)


# --- Drawing and casting (local player only) ---

func _unhandled_input(event: InputEvent) -> void:
	if not is_local or game.hud.on_the_way() > 0.0 and not event.is_action_pressed("ui_cancel"):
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
		elif event.pressed and (can_act() or is_soul()):
			drawing = true
			stroke = PackedVector2Array([Vector2.ZERO])
			pressed_at = Time.get_ticks_msec()
		elif not event.pressed and drawing:
			finish_stroke()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			use_item(aim_point())
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: Vector2 = event.relative * game.sounds.mouse_speed()
		if drawing:
			stroke.append(stroke[stroke.size() - 1] + motion)
			game.hud.show_stroke(stroke)
		else:
			_look(motion)


func _look(motion: Vector2) -> void:
	if down and not is_soul():
		pivot.rotation.y -= motion.x * MOUSE_SENSITIVITY
	else:
		rotate_y(-motion.x * MOUSE_SENSITIVITY)
	pivot.rotation.x = clampf(pivot.rotation.x - motion.y * MOUSE_SENSITIVITY, -1.1, LOOK_UP)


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
	if tome_ready() and (quick or length < GestureRecognizer.MIN_LENGTH):
		use_item(aim_point())
		_look(drawn[drawn.size() - 1] - drawn[0])
		return
	# Anything too quick or too small to be a shape is a click when a spell is waiting.
	if loaded != "" and (quick or length < GestureRecognizer.MIN_LENGTH):
		fire_at(aim_point())
		# The camera held still during the press, so catch up with the mouse now.
		_look(drawn[drawn.size() - 1] - drawn[0])
		return
	if length < TAP_LENGTH:
		slap()
		return
	var soul := game.crew.soul_near(self)
	if soul:  # a rune that you and the ghost both draw
		var rune := Cauldron.judge(drawn, game.crew.souls[soul])
		if rune.spell != "":
			game.hud.show_result(drawn, rune)
			game.crew.request_raise.rpc_id(1, soul)
			return
	if down:
		return
	if item == "tome" and tome_open and not tome_ready():
		var rune := Cauldron.judge(drawn, tome_rune)
		if rune.spell == "" and quick:
			slap()
			_look(drawn[drawn.size() - 1] - drawn[0])
			return
		game.hud.show_result(drawn, rune)
		game.items.request_rune.rpc_id(1, maxf(rune.accuracy, 0.01) if rune.spell != "" else 0.0)
		return
	if game.in_lair and game.keeper.cauldron.in_reach(self):
		# Chores first: here your drawings go into the potion.
		game.hud.show_result(drawn, game.keeper.cauldron.stir(drawn))
		return
	var result := GestureRecognizer.recognize(drawn, Wands.spells(wand))
	if result.spell == "" and quick:  # a click while turning, not a drawing
		slap()
		_look(drawn[drawn.size() - 1] - drawn[0])
		return
	game.hud.show_result(drawn, result)
	drew.emit(result.spell)
	if result.spell == "":
		return
	if Spells.is_instant(result.spell):
		# Whatever was loaded stays loaded, so you can defend and then fire.
		_request(result.spell, aim_point(), result.accuracy)
		return
	loaded = result.spell
	loaded_accuracy = result.accuracy
	game.announce_loaded.rpc(loaded, Spells.is_critical(loaded_accuracy))
	if Spells.is_critical(loaded_accuracy):
		game.did("perfect")


## A click with nothing ready is a slap round the ears.
func slap() -> void:
	if can_act():
		game.request_slap.rpc_id(1)


func fire_at(target: Vector3) -> void:
	if loaded == "blink":
		target = blink_target(Spells.blink_distance(loaded_accuracy))
	if _request(loaded, target, loaded_accuracy):
		loaded = ""
		game.announce_loaded.rpc("", false)


func _request(spell: String, target: Vector3, accuracy: float) -> bool:
	if not can_act():
		return false
	if mana < Spells.DATA[spell].mana:
		_lights.refuse()
		game.sounds.play("fizzle", -8.0)
		return false
	game.request_cast.rpc_id(1, spell, target, accuracy)
	return true


## The world point under the crosshair.
func aim_point() -> Vector3:
	var hit := _aim_ray(3)
	return hit.position if hit.has("normal") else hit.end


func _aim_ray(mask: int) -> Dictionary:
	var forward := -camera.global_basis.z
	# Start level with the mage so a pillar behind you can't catch the ray.
	var from := camera.global_position + forward * arm.get_hit_length()
	var end := from + forward * 80.0
	var hit := _ray(from, end, mask)
	hit.end = end
	return hit


func _ray(from: Vector3, to: Vector3, mask := 1) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()]))


## Blink takes you where you look: onto the ground, a roof, or the ledge above a wall.
func blink_target(reach: float) -> Vector3:
	var spot := _blink_spot(reach)
	var allowed := game.arena.confine(spot)
	return spot if allowed.is_equal_approx(spot) else _ground_under(allowed)


func _blink_spot(reach: float) -> Vector3:
	var hit := _aim_ray(1)
	var spot: Vector3 = hit.get("position", hit.end)
	var away := spot - global_position
	if away.length() > reach:
		return _ground_under(global_position + away.normalized() * reach)
	var normal: Vector3 = hit.normal
	if normal.y > 0.6:
		return spot
	var level := (normal * Vector3(1, 0, 1)).normalized()
	var ledge := _ledge_above(spot, level)
	if ledge != Vector3.INF and ledge.distance_to(global_position) <= reach:
		return ledge
	return _ground_under(spot + level * 0.6)


## The top of a wall, if you aim no more than 2.5 m below it.
func _ledge_above(spot: Vector3, out: Vector3) -> Vector3:
	var start := spot + out * 0.3
	for step: float in [0.5, 1.5, 2.5]:
		var above := start + Vector3.UP * step
		var over := above - out * 1.0
		if _ray(start, above + Vector3.UP * 0.2) or _ray(above, over):
			continue
		var top := _ray(over, over + Vector3.DOWN * (step + 1.5))
		if top and top.normal.y > 0.6 and _fits(top.position):
			return top.position
	return Vector3.INF


func _ground_under(spot: Vector3) -> Vector3:
	var hit := _ray(spot + Vector3.UP * 0.3, spot + Vector3.DOWN * 60.0)
	return hit.position if hit else spot


func _fits(spot: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = $Shape.shape
	query.transform = Transform3D(Basis.IDENTITY, spot + $Shape.position + Vector3.UP * 0.12)
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func blink_to(target: Vector3) -> void:
	var back := ((global_position - target) * Vector3(1, 0, 1)).limit_length(0.4)
	for i in 4:  # a little nearer if there is no room
		if _fits(target + back * i):
			global_position = target + back * i
			velocity = Vector3.ZERO
			break
	_pass_mages()
	_keep_in_arena()


## With Blink prepared, a ring on the ground shows where you will land.
func _show_landing_spot() -> void:
	var ready := loaded == "blink"
	if ready and _landing == null:
		_landing = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.outer_radius = 0.6
		ring.inner_radius = 0.5
		_landing.mesh = ring
		_landing.material_override = Effects.glow(Spells.DATA.blink.color)
		_landing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_landing.top_level = true
		add_child(_landing)
	if _landing:
		_landing.visible = ready
	if ready:
		_landing.global_position = blink_target(Spells.blink_distance(loaded_accuracy)) + Vector3.UP * 0.05


func show_loaded(spell: String, critical := false) -> void:
	model.set_charge(spell != "", critical, Spells.DATA[spell].color if spell != "" else Color.WHITE)


# --- Practice opponent ---

func _bot_think(delta: float) -> void:
	var enemy := game.opponent_of(peer_id)
	if enemy == null and game.in_lair:  # nobody down here: back to its place
		home = post
		_go_home(delta)
		return
	if enemy == null or not can_act():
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
	var part := Vector3.UP  # what it aims at: your chest, or your head if that is all that shows over a wall
	var sees := _can_see(_bot_sees + part)
	if not sees:
		part = HEAD
		sees = _can_see(_bot_sees + part)
	var goal := game.nearest_wand(global_position) if wand == "" else -1
	if goal >= 0:
		# Fetch a wand first, throwing magic bolts on the way.
		var spot := game.stands[goal].global_position
		_bot_move = _walk_to(spot, delta) * 0.85
		_bot_turn = 0.0
		if global_position.distance_to(spot) < GRAB_RANGE * 0.9:
			game.server_take_wand(peer_id, goal)
	elif _bot_wants_item():
		var spot := game.items.spots[game.items.nearest(global_position, BOT_REACH)].global_position
		_bot_move = _walk_to(spot, delta) * 0.85
		_bot_turn = 0.0
		if global_position.distance_to(spot) < GRAB_RANGE * 0.9:
			game.items.server_take(peer_id, game.items.nearest(global_position, GRAB_RANGE))
	elif not sees:
		_bot_move = _walk_to(_bot_lookout(delta), delta) * 0.8
		_bot_turn = 0.0
	elif _bot_turn <= 0.0:
		_bot_turn = randf_range(0.7, 1.8)
		var approach := clampf((to_enemy.length() - 11.0 - maxf(0.0, _bot_sees.y - global_position.y) * 0.5) / 6.0, -1.0, 1.0)
		_bot_move = basis * Vector3([-1.0, 1.0].pick_random(), 0, -approach).normalized() * 0.7
		if item == "boots" and randf() < 0.4:
			jump()
	if item == "boots" and not is_on_floor() and velocity.y < 0.5 and randf() < 0.04:
		jump()  # and perhaps once more from the top
	if game.hunt.danger(self) < 7.0:  # run!
		var away := (global_position - game.hunt.hunter.global_position) * Vector3(1, 0, 1)
		_bot_move = _walk_to(game.arena.confine(global_position + away.normalized().rotated(Vector3.UP, 0.5) * 7.0), delta)
		_bot_turn = 0.0
	_move(_bot_move, delta)
	_bot_slap -= delta
	if _bot_slap <= 0.0 and sees and to_enemy.length() < Game.SLAP.reach:
		_bot_slap = randf_range(1.0, 2.0)
		game.server_slap(peer_id)
	_bot_cast -= delta
	if _bot_cast <= 0.0 and _bot_use_item(to_enemy.length(), sees):
		return
	if _bot_cast <= 0.0 and sees:
		_bot_cast = randf_range(2.2, 3.6)
		var spells := Wands.spells(wand)
		var spell: String = spells[0]
		if spells.size() > 1:
			var roll := randf()
			if wand == "":
				if to_enemy.length() < 4.0 and roll < 0.4:
					spell = "leap"
			elif wand == "fire" and to_enemy.length() < 7.0 and roll < 0.3:
				spell = "hotfoot"
			elif wand == "earth" and to_enemy.length() < 7.0 and roll < 0.35:
				spell = "quake"
			elif wand == "wind" and to_enemy.length() < 4.0 and roll < 0.35:
				spell = "whirlwind"
			elif roll > 0.88 and wand not in ["fire", "earth", "wind"]:
				spell = spells[2]
			elif roll > 0.7:
				spell = spells[1]
		var aim := _bot_sees + part + Vector3(randf_range(-1.4, 1.4), randf_range(-0.4, 0.4), randf_range(-1.4, 1.4))
		if spell == "blink":
			aim = global_position + basis.x * [-1.0, 1.0].pick_random() * 8.0
		game.server_cast(peer_id, spell, aim, randf_range(0.0, 0.5))


## Where to go to see its rival: up to them, or if they are out of reach on a tower, somewhere with a view of it.
func _bot_lookout(delta: float) -> Vector3:
	_bot_spot_age -= delta
	if _bot_spot_age > 0.0:
		return _bot_sees if _bot_spot == Vector3.INF else _bot_spot
	_bot_spot_age = 1.0
	_bot_spot = Vector3.INF
	var map := get_world_3d().navigation_map
	var path := NavigationServer3D.map_get_path(map, global_position, _bot_sees, true)
	if _bot_sees.y - global_position.y < 2.0 or path.is_empty() or absf(path[-1].y - _bot_sees.y) < 1.5:
		return _bot_sees
	var spots: Array[Vector3] = []
	for stand in game.arena.stands:
		spots.append(stand)
	for away: float in [8.0, 12.0, 16.0, 20.0, 24.0]:
		for i in 12:
			var way := Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0)) * away
			spots.append(game.arena.confine(Vector3(_bot_sees.x, game.arena.floor_y, _bot_sees.z) + way))
	var nearest := INF
	for spot in spots:
		spot = NavigationServer3D.map_get_closest_point(map, spot)
		var far := spot.distance_to(global_position)
		if far < nearest and _ray(spot + chest_position() - global_position, _bot_sees + HEAD).is_empty():
			nearest = far
			_bot_spot = spot
	return _bot_sees if _bot_spot == Vector3.INF else _bot_spot


func _bot_wants_item() -> bool:
	return item == "" and game.items.nearest(global_position, BOT_REACH) >= 0


## Uses what it holds when that makes sense, instead of a spell.
func _bot_use_item(away: float, sees: bool) -> bool:
	var good := false
	match item:
		"potion": good = health < 65.0
		"moonwater": good = mana < 30.0
		"mushroom": good = sees and health < 75.0
		"lasso": good = sees and away > 5.0 and away < 18.0
		"bomb", "moonstone": good = sees and away > 4.0 and away < 18.0 and randf() < 0.5
		"pistol": good = sees and randf() < 0.75
		"trident": good = sees and away > 2.5 and away < 24.0 and randf() < 0.75
		"snowball": good = sees and away > 2.5 and away < 20.0 and randf() < 0.75
		"kebab": good = sees and away < 9.0 and randf() < 0.75
		"tome":  # reads it a page at a time, and now and then gets one wrong
			if tome_open and not tome_ready():
				_bot_cast = randf_range(1.3, 2.2)
				game.items.server_rune(peer_id, 0.5 if randf() < 0.75 else 0.0)
				return true
			good = sees or not tome_open
	if not good or not can_use_item():
		return false
	_bot_cast = randf_range(0.6, 1.1) if item in ["pistol", "snowball", "kebab", "trident"] else randf_range(1.2, 2.0)
	var off := 0.4 if item == "lasso" else 0.9
	game.items.server_use(peer_id, _bot_sees + Vector3(randf_range(-off, off), 0.9 + randf_range(-0.4, 0.4), randf_range(-off, off)))
	return true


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
