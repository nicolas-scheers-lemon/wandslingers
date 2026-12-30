class_name MageModel
extends Node3D
## A mage: one of the animals in robe, cape and hat, built from simple shapes. Feet at the origin, facing -Z.

## A foot touched the ground.
signal stepped

const HIP := Vector3(0.13, 0.685, 0.0)
const BONE := 0.28  # length of the thigh, and of the shin
const ANKLE := 0.14
const TOP_SPEED := 6.5
const CAPE_LENGTH := 0.92

## The ones friends wear, in the order they arrive.
const PLAYER_LOOKS: Array[int] = [0, 1, 5, 6]
const LOOKS := [
	{"cloth": Color(0.93, 0.55, 0.16), "trim": Color(0.5, 0.1, 0.3), "animal": "cat"},
	{"cloth": Color(0.2, 0.66, 0.55), "trim": Color(0.95, 0.8, 0.35), "animal": "fox"},
	# A training dummy of sackcloth and straw, and the shopkeeper.
	{"cloth": Color(0.72, 0.55, 0.3), "trim": Color(0.55, 0.2, 0.15), "animal": "dummy"},
	{"cloth": Color(0.3, 0.16, 0.5), "trim": Color(0.95, 0.72, 0.25), "animal": "barn_owl"},
	# The tailor
	{"cloth": Color(0.75, 0.3, 0.45), "trim": Color(0.98, 0.88, 0.7), "animal": "hare"},
	# The third and fourth mage
	{"cloth": Color(0.35, 0.45, 0.95), "trim": Color(0.9, 0.9, 1.0), "animal": "wolf"},
	{"cloth": Color(0.85, 0.25, 0.55), "trim": Color(0.2, 0.12, 0.3), "animal": "toad"},
]

var wand_tip: MeshInstance3D
var charged := false
var item_place: Node3D  # in the free hand

var _ghostly := false
var worn := {}
var animal := ""
var _look := 0
var _holding := ""
var _spare := ""
var _item := ""
var _item_left := 0
var _hold := 0.0  # how far the free arm is up to carry something
var _reach := 0.0  # and to use it, fading
var _kick := Vector2.ZERO
var _drinking := false
var _slap := 0.0  # from 1, winding up, to 0
var _whip := Vector2.ZERO  # the head after being slapped
var _belt: Node3D
var _charge := [false, false, Color.WHITE]
var _pet: Node3D
var _pet_height := 0.0

var _light: OmniLight3D
var _legs: Array[Dictionary] = []
var _head: Node3D
var _hat: Node3D
var _robe: ShaderMaterial
var _burning: Array[ShaderMaterial] = []  # everything the damage shows on
var _burnt := 0.0  # from 0 to 1
var _smoke: CPUParticles3D
var _wins := 0  # what the eyes show
var _eye_fire: StandardMaterial3D
var _eye_color := Color.WHITE
var _eye_light: OmniLight3D
var _flare := 0.0
var _cape: Node3D
var _cape_cloth: ShaderMaterial
var _wand_arm: Node3D
var _wand: Node3D
var _free_arm: Node3D
var _body: Node3D
var _hat_tip: Node3D
var _flops: Array = []  # two springs for each joint of the tip
var _tail: Node3D
var _flow := Vector3.ZERO  # smoothed movement, in the mage's own space
var _phase := 0.0  # run cycle, 0..1
var _raise := 0.0
var _air := 0.0
var _was_airborne := false
var _twist := 0.0
var _squash := Vector2.ZERO  # springs: x is the value, y its speed
var _hat_x := Vector2.ZERO
var _hat_z := Vector2.ZERO
var _cape_x := Vector2(-0.08, 0.0)
var _cape_z := Vector2.ZERO
var _sway_x := Vector2.ZERO
var _sway_z := Vector2.ZERO
var _time := 0.0


## Changes clothes at once. See Outfits for what there is.
func dress(outfit: Dictionary) -> void:
	for part in get_children():
		part.free()
	_legs.clear()
	var ghostly := _ghostly
	var holding := _holding
	var spare := _spare
	var charge := _charge
	_ghostly = false
	build(_look, outfit)
	set_wand(holding)
	set_spare(spare)
	var item := _item
	_item = ""
	set_item(item, _item_left)
	set_charge(charge[0], charge[1], charge[2])
	set_ghostly(ghostly)


func build(look: int, outfit := {}) -> void:
	_look = look
	worn = Outfits.clean(outfit)
	var colors: Dictionary = LOOKS[look % LOOKS.size()].duplicate()
	if worn.robe != "":
		colors.merge(Outfits.DATA[worn.robe], true)
	animal = worn.animal if worn.animal != "" else colors.animal
	var skin := Animals.hide(animal, "fur")
	var paw := Animals.hide(animal, "dark") if animal in ["fox", "wolf", "bat"] else skin
	var trim := Outfits._plain(colors.trim)
	var boot := Outfits._plain(colors.cloth.darkened(0.45))

	for side: float in [-1.0, 1.0]:
		var thigh := _pivot(self, Vector3.ZERO)
		_part(thigh, _tube(0.075, 0.06, BONE), skin, Vector3(0, -BONE / 2, 0))
		var shin := _pivot(self, Vector3.ZERO)
		_part(shin, _ball(0.062), skin, Vector3.ZERO)
		_part(shin, _tube(0.055, 0.05, BONE), skin, Vector3(0, -BONE / 2, 0))
		var foot := _pivot(self, Vector3.ZERO)
		_part(foot, _tube(0.1, 0.09, 0.18), boot, Vector3(0, 0.02, 0))
		_part(foot, _ball(0.12), boot, Vector3(0, -0.05, -0.07), Vector3.ZERO, Vector3(0.9, 0.75, 1.5))
		_legs.append({"side": side, "thigh": thigh, "shin": shin, "foot": foot, "runes": _pivot(foot, Vector3.ZERO)})

	_body = _pivot(self, Vector3.ZERO)
	# What is left when the clothes have burned: a round belly and spotted shorts.
	var shorts := Outfits.cloth({"cloth": Color(0.92, 0.88, 0.8), "trim": Color(0.85, 0.15, 0.2)}, -9.0, 0.0)
	_part(_body, _tube(0.13, 0.21, 0.42), skin, Vector3(0, 0.95, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	_part(_body, _ball(0.235), skin, Vector3(0, 0.8, -0.01), Vector3.ZERO, Vector3(1, 0.85, 0.85))
	_part(_body, _tube(0.242, 0.225, 0.17), shorts, Vector3(0, 0.69, 0), Vector3.ZERO, Vector3(1, 1, 0.85))
	_part(_body, _ball(0.225), shorts, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(1, 0.5, 0.85))
	# Short enough to show the knees.
	_robe = Outfits.cloth(colors, -0.31, 0.11)
	var robe := _tube(0.17, 0.42, 0.62)
	robe.rings = 6
	_part(_body, robe, _robe, Vector3(0, 0.86, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	_part(_body, _tube(0.2, 0.17, 0.1), trim, Vector3(0, 1.17, 0))
	# The cape swaps the robe's two colours, so it stands out against it.
	_cape = _pivot(_body, Vector3(0, 1.16, 0.02))
	var fabric: Dictionary = Outfits.DATA[worn.cape] if worn.cape != "" else {"cloth": colors.trim, "trim": colors.cloth}
	_cape_cloth = Outfits.cape_cloth(fabric)
	_part(_cape, cape_mesh(fabric.get("length", CAPE_LENGTH)), _cape_cloth, Vector3.ZERO)
	# Bow at the collar with two loose strings.
	for side: float in [-1.0, 1.0]:
		var loop := TorusMesh.new()
		loop.inner_radius = 0.03
		loop.outer_radius = 0.05
		_part(_body, loop, trim, Vector3(side * 0.055, 1.06, -0.2), Vector3(80, 0, side * 20), Vector3(1.3, 1, 0.8))
		_part(_body, _tube(0.012, 0.012, 0.26), trim, Vector3(side * 0.045, 0.92, -0.25), Vector3(22, 0, side * 16))

	var head := _pivot(_body, Vector3(0, 1.36, 0))
	_head = head
	_wins = 0
	_eye_fire = null
	_eye_light = null
	Animals.build_head(head, animal)
	_tail = Animals.build_tail(_body, animal)

	var hat := _pivot(head, Vector3(0, 0.13, 0.02), Vector3(6, 0, 0))
	_hat = hat
	if worn.hat != "":
		_hat_tip = Outfits.build_hat(hat, worn.hat)
	else:
		_own_hat(hat, colors, trim)

	_flops.clear()
	if _hat_tip:
		for i in Outfits.FLOPS:
			_flops.append([Vector2(0.28, 0), Vector2(-0.3, 0)])

	_pet = null
	if worn.extra != "":
		var on: String = Outfits.DATA[worn.extra].on
		if on == "head":
			Outfits.build_extra(head, worn.extra)
		elif on == "body":
			Outfits.build_extra(_body, worn.extra)
		else:
			_pet_height = 1.62 if on == "air" else 1.16
			_pet = _pivot(_body, Vector3(-0.58 if on == "air" else -0.25, _pet_height, 0.04))
			Outfits.build_extra(_pet, worn.extra)

	_free_arm = _arm(-1.0, colors, skin, paw)
	item_place = _pivot(_free_arm, Vector3(0, -0.5, 0), Vector3(-90, 0, 0))
	_wand_arm = _arm(1.0, colors, skin, paw)
	_wand = _pivot(_wand_arm, Vector3(0, -0.47, 0), Vector3(-75, 0, 0))
	wand_tip = _part(_wand_arm, _ball(0.09), null, Vector3.ZERO)
	_belt = _pivot(_body, Vector3(-0.33, 0.62, 0.02), Vector3(8, 0, 24))
	_belt.scale = Vector3.ONE * 0.85
	set_wand("")
	wand_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new()
	_light.light_energy = 2.5
	_light.omni_range = 5.0
	wand_tip.add_child(_light)
	set_charge(false, false, Color.WHITE)
	_make_burnable([skin, paw, shorts])


## The tall pointy hat every mage starts with, in the colours of the robe.
func _own_hat(hat: Node3D, colors: Dictionary, trim: Material) -> void:
	_part(hat, _tube(0.285, 0.3, 0.07), trim, Vector3(0, 0.02, 0))
	_part(hat, _tube(0.15, 0.28, 0.46), Outfits.cloth(colors, -0.23, 0.09), Vector3(0, 0.26, 0))
	_hat_tip = Outfits.floppy_tip(hat, 0.48, 0.152, 0.6, Outfits.cloth(colors, -9.0, 0.0))


## "" leaves the hand empty, so spells gather at the fingertips instead.
func set_wand(wand: String) -> void:
	_holding = wand
	for part in _wand.get_children():
		part.queue_free()
	Wands.build(_wand, wand)
	wand_tip.position = _wand.transform * Vector3(0, 0.64, 0) if wand != "" else Vector3(0, -0.62, -0.03)


## Clothes burn, faces do not. Wands and pets are left alone too.
func _make_burnable(spared: Array) -> void:
	_burning.clear()
	var scorch := ShaderMaterial.new()
	scorch.shader = preload("res://shaders/scorch.gdshader")
	_burning.append(scorch)
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var stuff := part.material_override
		if part == wand_tip or stuff in spared or part.has_meta("animal") or _wand.is_ancestor_of(part) or _belt.is_ancestor_of(part) or (_pet and _pet.is_ancestor_of(part)):
			continue
		if stuff is ShaderMaterial and stuff.shader == preload("res://shaders/cloth.gdshader"):
			_burning.append(stuff)
			if _hat.is_ancestor_of(part):
				stuff.set_shader_parameter("tatters", 0.0)  # there is no head up there to show
		else:
			part.material_overlay = scorch
	_smoke = Effects._particles(Color(0.07, 0.06, 0.08), 0.09)
	_smoke.amount = 12
	_smoke.lifetime = 1.3
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 0.25
	_smoke.direction = Vector3.UP
	_smoke.spread = 12.0
	_smoke.gravity = Vector3(0, 0.6, 0)
	_smoke.initial_velocity_min = 0.5
	_smoke.initial_velocity_max = 1.0
	_smoke.position.y = 1.9
	_smoke.emitting = false
	add_child(_smoke)


## Damage chars your clothes from the hem up to the tip of your hat; healing makes them whole again.
func show_health(delta: float, health: float) -> void:
	_burnt = move_toward(_burnt, 1.0 - clampf(health / 100.0, 0.0, 1.0), delta * 1.2)
	var line := -1000.0
	if _burnt > 0.01:
		# First the robe and cape, then the hat; the face in between does not burn.
		line = (get_parent() as Node3D).global_position.y + scale.y * (remap(_burnt, 0.0, 0.55, 0.35, 1.2) if _burnt < 0.55 else remap(_burnt, 0.55, 1.0, 1.52, 2.35))
	for cloth in _burning:
		cloth.set_shader_parameter("burn_line", line)
	_smoke.emitting = _burnt > 0.68 and is_visible_in_tree()


## The other wand you carry hangs on your belt.
## Win a round and your eyes catch fire. Win two and they blaze.
func show_wins(delta: float, wins: int) -> void:
	if wins != _wins:
		if wins == 0 or _eye_fire == null and _wins > 0:
			_wins = 0
			dress(worn)  # fresh eyes
			return
		if _eye_fire == null:
			_eye_fire = Animals.light_eyes(_head, animal)
			_eye_color = _eye_fire.albedo_color
			_eye_light = OmniLight3D.new()  # so you can tell from behind as well
			_eye_light.position = Vector3(0, -0.55, -1.5)
			_eye_light.light_color = _eye_color / 1.6
			_eye_light.omni_range = 2.6
			_eye_light.light_specular = 0.0
			_head.add_child(_eye_light)
		_wins = wins
		_flare = 1.0
	if _eye_fire:
		_flare = maxf(0.0, _flare - delta * 1.2)
		var burn := (0.75 + 0.45 * (_wins - 1) + 0.1 * sin(_time * 7.0) + 0.06 * sin(_time * 17.0)) * (1.0 + 2.0 * _flare)
		_eye_fire.albedo_color = Color(_eye_color * burn, 1.0)
		_eye_light.light_energy = 1.5 * burn


func set_spare(wand: String) -> void:
	if wand == _spare and _belt.get_child_count() > 0:
		return
	_spare = wand
	for part in _belt.get_children():
		part.free()
	if wand != "":
		Wands.build(_belt, wand)


func set_item(item: String, left: int) -> void:
	if item == _item and left == _item_left:
		return
	_item = item
	_item_left = left
	for part in item_place.get_children():
		part.free()
	for leg in _legs:  # boots go on your feet
		var runes: Node3D = leg.runes
		for part in runes.get_children():
			part.free()
		if item == "boots":
			Items._put(runes, Items._tube(0.112, 0.112, 0.045), Effects.glow(Items.DATA.boots.color), Vector3(0, 0.1, 0))
			Items.boot_runes(runes, left, Vector3(0, 0.02, 0), 0.105, leg.side)
	if item != "boots":
		Items.build(item_place, item, left)
	if _ghostly:
		for part: MeshInstance3D in item_place.get_children():
			part.transparency = 0.7


func open_tome(open: bool) -> void:
	for part in item_place.get_children():
		part.free()
	Items.build(item_place, "tome", 0 if open else 1)


## A second jump, off nothing: the legs snap up and the hat is left behind.
func hop() -> void:
	_squash.y -= 2.4
	_press_hat()


func _press_hat() -> void:
	for joint: Array in _flops:
		joint[0].y += 11.0
		joint[1].y -= 3.0


## The arm goes out to throw or shoot, or up to the mouth.
func use_item(item: String) -> void:
	_reach = 1.0
	_drinking = item == "kebab" or not Items.DATA[item].has("shot")
	if item == "pistol":
		_kick.y += 9.0


## The free hand swings from far out to across the body.
func slap() -> void:
	_slap = 1.0


func get_slapped() -> void:
	_whip.y = -26.0


## See-through, for your own view of your own cloak.
func set_ghostly(on: bool) -> void:
	if on == _ghostly:
		return
	_ghostly = on
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if part != wand_tip:
			part.transparency = 0.7 if on else 0.0


func set_charge(on: bool, critical: bool, color: Color) -> void:
	charged = on
	_charge = [on, critical, color]
	wand_tip.material_override = Effects.glow(color)
	wand_tip.transparency = 0.0 if on else 1.0
	_light.visible = on
	_light.light_color = color
	wand_tip.scale = Vector3.ONE * (1.8 if critical else 1.0)
	_light.light_energy = 6.0 if critical else 2.5


## Call every frame. motion is the velocity in the mage's own space (-Z is forward).
func animate(delta: float, motion: Vector3, airborne: bool, raise_wand: bool) -> void:
	_time += delta
	var before := _flow
	_flow = _flow.lerp(Vector3(motion.x, 0, motion.z).limit_length(TOP_SPEED * 1.2), _ease(delta, 12.0))
	var speed := _flow.length()
	var run := clampf(speed / TOP_SPEED, 0.0, 1.0)
	var moving := clampf(speed / 2.0, 0.0, 1.0)
	var push := (_flow - before) / maxf(delta, 0.001)  # acceleration drives the loose bits
	_air = lerpf(_air, 1.0 if airborne else 0.0, _ease(delta, 14.0))
	_hold = lerpf(_hold, 1.0 if _item not in ["", "boots"] else 0.0, _ease(delta, 10.0))
	_reach = maxf(0.0, _reach - delta * 1.8)
	_slap = maxf(0.0, _slap - delta * 3.0)
	_whip = _spring(_whip, 0.0, 110.0, 7.0, delta)
	_kick = _spring(_kick, 0.0, 180.0, 14.0, delta)
	_raise = lerpf(_raise, 1.0 if raise_wand else 0.0, _ease(delta, 10.0))
	if _was_airborne and not airborne:
		_squash.y -= 3.2
		stepped.emit()
	if airborne and not _was_airborne and motion.y > 1.0:
		_press_hat()  # the jump leaves the tip behind
	_was_airborne = airborne

	# Turn the hips toward diagonal and sideways movement; the head keeps facing the enemy.
	var heading := 0.0
	if speed > 0.5:
		var ahead := -_flow.z if _flow.z <= 0.5 else _flow.z
		var side := _flow.x if _flow.z <= 0.5 else -_flow.x
		heading = clampf(-atan2(side, maxf(ahead, 0.0)), -0.7, 0.7)
	_twist = lerpf(_twist, heading, _ease(delta, 9.0))

	var beat := sin(_phase * TAU)
	var bounce := absf(cos(_phase * TAU)) * 0.075 * run * (1.0 - _air)
	_squash = _spring(_squash, 0.0, 260.0, 17.0, delta)
	_body.position.y = bounce - 0.035 * run + sin(_time * 2.0) * 0.008 * (1.0 - moving) + minf(_squash.x, 0.05)
	_body.scale = Vector3(1.0 - _squash.x * 0.8, 1.0 + _squash.x, 1.0 - _squash.x * 0.8)
	# Lean into the run, and further while speeding up or braking.
	_body.rotation.x = _flow.z / TOP_SPEED * 0.24 + clampf(push.z * 0.004, -0.16, 0.16)
	_body.rotation.z = -_flow.x / TOP_SPEED * 0.2 - clampf(push.x * 0.004, -0.16, 0.16) + beat * 0.05 * run
	_body.rotation.y = _twist * 0.5 + beat * 0.16 * run * (1.0 - _raise)
	var swing := smoothstep(0.95, 0.45, _slap)  # 0 is wound up, 1 is all the way through
	var slapping := smoothstep(0.0, 0.3, _slap)
	_body.rotation.y += lerpf(0.5, -0.8, swing) * slapping
	_head.rotation = Vector3(-_body.rotation.x * 0.8, -_body.rotation.y - _whip.x, -_body.rotation.z * 0.7 - _whip.x * 0.3)

	_move_legs(delta, speed, run, moving, motion.y)
	_move_arms(beat * run * (1.0 - _air), motion.y)
	_move_cloth(delta, push, run, motion.y)


func _move_legs(delta: float, speed: float, run: float, moving: float, rise: float) -> void:
	if speed > 0.4 and _air < 0.5:
		_phase = fposmod(_phase + delta * (1.15 + speed * 0.23), 1.0)
	var direction := _flow.normalized()
	# Shorter sideways steps, so the boots do not cross.
	var reach := lerpf(0.1, 0.36, run) * moving * lerpf(1.0, 0.6, absf(direction.x))
	var grounded := lerpf(0.58, 0.4, run)  # share of the cycle with the foot down
	var hips := Basis(Vector3.UP, _twist)
	for leg in _legs:
		var p := fposmod(_phase + (0.5 if leg.side > 0.0 else 0.0), 1.0)
		var along := 0.0
		var lift := 0.0
		var pitch := 0.0
		if p < grounded:
			along = lerpf(1.0, -1.0, p / grounded)
			pitch = -0.35 * maxf(0.0, -along)  # push off the toes
		else:
			var q := (p - grounded) / (1.0 - grounded)
			along = -cos(q * PI)
			lift = sin(q * PI) * lerpf(0.08, 0.27, run)
			pitch = lerpf(-1.0, 0.35, q) * sin(clampf(q * 1.3, 0.0, 1.0) * PI * 0.5) * run
		if not leg.has("down"):
			leg.down = true
		if (p < grounded) != leg.down:
			leg.down = p < grounded
			if leg.down and speed > 1.0 and _air < 0.3:
				stepped.emit()
		var stand := hips * Vector3(leg.side * 0.13, ANKLE, 0.02 * leg.side)
		var ankle := stand + direction * along * reach + Vector3.UP * lift * moving
		# In the air: one knee tucked going up, legs reaching for the ground coming down.
		var tuck := clampf(rise / 5.0, -1.0, 1.0) * 0.5 + 0.5
		var tucked := hips * Vector3(leg.side * 0.14, 0.42 if leg.side > 0.0 else 0.26, -0.2 if leg.side > 0.0 else 0.22)
		var reaching := hips * Vector3(leg.side * 0.2, 0.12, -0.1 if leg.side > 0.0 else 0.08)
		ankle = ankle.lerp(reaching.lerp(tucked, tuck), _air)
		pitch = lerpf(pitch * moving, -0.5 * tuck, _air)
		_pose_leg(leg, _body.transform * (Vector3(leg.side * HIP.x, HIP.y, 0)), ankle, hips, pitch)


## Two-bone leg: bends the knee forward so the boot lands exactly on its target.
func _pose_leg(leg: Dictionary, hip: Vector3, ankle: Vector3, hips: Basis, pitch: float) -> void:
	var line := ankle - hip
	var length := clampf(line.length(), 0.08, BONE * 1.995)
	var down := line.normalized()
	ankle = hip + down * length
	var forward := hips * Vector3.FORWARD
	var bend := (forward - down * forward.dot(down)).normalized()
	var knee := hip + down * length * 0.5 + bend * sqrt(maxf(0.0, BONE * BONE - length * length * 0.25))
	leg.thigh.transform = _bone(hip, knee, -forward)
	leg.shin.transform = _bone(knee, ankle, -forward)
	leg.foot.transform = Transform3D(hips * Basis(Vector3.RIGHT, pitch), ankle)


func _bone(from: Vector3, to: Vector3, back: Vector3) -> Transform3D:
	var up := (from - to).normalized()
	var right := up.cross(back)
	# A bone lying flat along the facing direction has no usable cross product.
	right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
	return Transform3D(Basis(right, up, right.cross(up)), from)


func _move_arms(swing: float, rise: float) -> void:
	# Arms swing against the legs, and fly up when falling.
	var fling := _air * clampf(0.5 - rise * 0.12, 0.0, 1.2)
	var idle := sin(_time * 1.3) * 0.06
	_free_arm.rotation.x = 0.45 + idle + swing * 1.05
	_free_arm.rotation.z = -0.73 - absf(swing) * 0.15 - fling
	_free_arm.rotation.x = lerpf(_free_arm.rotation.x, 1.0 + idle * 0.5, _hold)
	_free_arm.rotation.z = lerpf(_free_arm.rotation.z, -1.0, _hold)  # out to the side, where you can see it from behind
	var used := smoothstep(0.0, 0.6, _reach)
	_free_arm.rotation.x = lerpf(_free_arm.rotation.x, 2.3 if _drinking else 1.4, used) + _kick.x * 0.5
	_free_arm.rotation.z = lerpf(_free_arm.rotation.z, 0.25 if _drinking else -0.8, used)
	var slapping := smoothstep(0.0, 0.3, _slap)
	_free_arm.rotation.x = lerpf(_free_arm.rotation.x, 1.6, slapping)
	_free_arm.rotation.z = lerpf(_free_arm.rotation.z, lerpf(-1.7, 0.7, smoothstep(0.95, 0.45, _slap)), slapping)
	item_place.basis = _free_arm.basis.inverse() * Basis(Vector3.RIGHT, _kick.x).scaled(Vector3.ONE * 1.35)  # upright, facing ahead
	_wand_arm.rotation.x = lerpf(0.65 - idle - swing * 0.8, 1.5, _raise)
	_wand_arm.rotation.z = 0.73 + (absf(swing) * 0.1 + fling) * (1.0 - _raise)


func _move_cloth(delta: float, push: Vector3, run: float, rise: float) -> void:
	# Each loose part is a spring that trails behind the movement and overshoots on stops.
	_sway_x = _spring(_sway_x, clampf(-_flow.x * 0.016 - push.x * 0.002, -0.2, 0.2), 120.0, 9.0, delta)
	_sway_z = _spring(_sway_z, clampf(-_flow.z * 0.016 - push.z * 0.002, -0.2, 0.2), 120.0, 9.0, delta)
	_robe.set_shader_parameter("sway", Vector2(_sway_x.x, _sway_z.x))
	_robe.set_shader_parameter("flap", 0.006 + run * 0.022 + _air * 0.03)
	_robe.set_shader_parameter("puff", clampf(-rise * 0.012, -0.03, 0.12) * _air)
	_hat_x = _spring(_hat_x, 0.2 - _flow.z * 0.04 - push.z * 0.006 + sin(_phase * TAU * 2.0) * 0.14 * run, 90.0, 6.5, delta)
	_hat_z = _spring(_hat_z, -0.2 + _flow.x * 0.06 + push.x * 0.006 + sin(_time * 1.7) * 0.03, 90.0, 6.5, delta)
	if _tail:  # swishes when you stand still, streams out behind a run
		_tail.rotation = Vector3(clampf(_hat_x.x * -0.25 - run * 0.2 - _air * 0.3, -0.6, 0.3), sin(_time * 1.9) * 0.22 * (1.0 - run) + sin(_phase * TAU) * 0.3 * run, -_sway_x.x)
	if _pet:
		_pet.position.y = _pet_height + sin(_time * 2.6) * (0.05 if _pet_height > 1.4 else 0.006)
	# Every joint of the tip chases the one below it, so a flop travels up to the point.
	# Going up presses all of it down at once, falling lifts it.
	var aim := Vector2(_hat_x.x * 1.15 + 0.08, _hat_z.x * 1.15 - 0.08) * lerpf(1.0, clampf(1.0 + rise * 0.1, 0.05, 1.0), _air)
	var press := clampf(rise * 0.13, 0.0, 0.75) * _air
	aim += Vector2(press, -press * 0.35)
	var joint := _hat_tip
	for i in _flops.size():
		_flops[i][0] = _spring(_flops[i][0], clampf(maxf(aim.x, press), -0.8, 0.95), 75.0 + press * 300.0 + clampf(-rise, 0.0, 6.0) * 14.0 * _air, 4.5 + press * 12.0 + _air * 3.0, delta)
		_flops[i][1] = _spring(_flops[i][1], clampf(aim.y, -0.8, 0.8), 75.0, 4.5, delta)
		aim = Vector2(_flops[i][0].x, _flops[i][1].x)
		joint.rotation = Vector3(aim.x, 0, aim.y)
		joint = joint.get_node_or_null("Flop")
	# The cape swings from the shoulders: out behind a run, up on a fall, close when backing off.
	var stream := -0.08 + minf(_flow.z, 0.0) * 0.085 + push.z * 0.005 - _air * clampf(-rise * 0.09, -0.1, 0.6)
	_cape_x = _spring(_cape_x, clampf(stream, -1.15, -0.05), 60.0, 7.5, delta)
	_cape_z = _spring(_cape_z, clampf(-_flow.x * 0.045 - push.x * 0.003, -0.35, 0.35), 60.0, 7.5, delta)
	_cape.rotation = Vector3(clampf(_cape_x.x, -1.3, -0.04), 0, _cape_z.x)
	_cape_cloth.set_shader_parameter("wave", 0.008 + run * 0.05 + _air * 0.03)
	_cape_cloth.set_shader_parameter("flap", 0.004 + run * 0.015)
	# The hat floats up a little on the way down from a jump.
	_hat.position.y = lerpf(_hat.position.y, 0.13 + clampf(-rise * 0.014, 0.0, 0.1) * _air, _ease(delta, 16.0))


func _ease(delta: float, rate: float) -> float:
	return 1.0 - exp(-rate * delta)


func _spring(state: Vector2, target: float, stiffness: float, damping: float, delta: float) -> Vector2:
	# Small fixed steps keep it stable when the frame rate drops.
	var steps := clampi(ceili(delta / 0.01), 1, 10)
	var dt := minf(delta, 0.1) / steps
	for i in steps:
		state.y += ((target - state.x) * stiffness - state.y * damping) * dt
		state.x += state.y * dt
	return state


func _arm(side: float, colors: Dictionary, skin: Material, paw: Material) -> Node3D:
	var arm := _pivot(_body, Vector3(side * 0.17, 1.08, 0), Vector3(40, 0, side * 42))
	_part(arm, _tube(0.09, 0.17, 0.36), Outfits.cloth(colors, -0.18, 0.07), Vector3(0, -0.18, 0))
	_part(arm, _ball(0.075), skin, Vector3.ZERO)
	_part(arm, _tube(0.045, 0.06, 0.46), skin, Vector3(0, -0.23, 0))
	_part(arm, _ball(0.075), paw, Vector3(0, -0.47, 0))
	if animal == "shrimp":  # pincers, one half fatter than the other
		_part(arm, _ball(0.09), paw, Vector3(0, -0.49, -0.005), Vector3.ZERO, Vector3(1.1, 1.05, 0.8))
		for claw: float in [-1.0, 1.0]:
			var fat := 1.0 if claw == side else 0.72
			_part(arm, _tube(0.05 * fat, 0.035 * fat, 0.1), paw, Vector3(claw * 0.068, -0.565, -0.01), Vector3(0, 0, claw * 16))
			_part(arm, _ball(0.036 * fat), paw, Vector3(claw * 0.082, -0.612, -0.01))
			_part(arm, _tube(0.034 * fat, 0.004, 0.12), paw, Vector3(claw * 0.056, -0.665, -0.01), Vector3(0, 0, claw * -27))
		return arm
	for finger in 3:
		_part(arm, _ball(0.032), paw, Vector3((finger - 1) * 0.045, -0.53, -0.03), Vector3.ZERO, Vector3(1, 1.7, 1))
	return arm


func _pivot(parent: Node, where: Vector3, degrees := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = where
	n.rotation_degrees = degrees
	parent.add_child(n)
	return n


func _part(parent: Node, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)
	return m


## A sheet curved round the back, from the shoulders (y = 0) down to the ankles.
static func cape_mesh(length := CAPE_LENGTH) -> ArrayMesh:
	var columns := 14
	var rows := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows + 1:
		var down := float(row) / rows
		var radius := lerpf(0.21, 0.46, pow(down, 0.8))
		var spread := lerpf(1.35, 1.1, down)
		for column in columns + 1:
			var angle := lerpf(-spread, spread, float(column) / columns)
			st.add_vertex(Vector3(sin(angle) * radius, -down * length, cos(angle) * radius * 0.9))
	for row in rows:
		for column in columns:
			var i := row * (columns + 1) + column
			for corner: int in [i, i + 1, i + columns + 1, i + 1, i + columns + 2, i + columns + 1]:
				st.add_index(corner)
	st.generate_normals()
	return st.commit()


func _tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 12
	return m


func _ball(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	return m
