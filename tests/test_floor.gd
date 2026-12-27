extends SceneTree
## godot --headless --path . -s tests/test_floor.gd -- oni   (or cat, or fox)
## What the bosses draw on the floor: it hurts if you stay, and somebody with only legs can always get out of the way.

const TIMES := 6

var game: Game
var climb: Climb
var me: Player
var boss: Yokai
var failed := false
var deck: Dictionary


func _initialize() -> void:
	create_timer(600.0).timeout.connect(quit.bind(2))
	var which: String = OS.get_cmdline_user_args()[0]
	Engine.time_scale = 6.0  # six times as many steps a second, each as long as in the game
	Engine.physics_ticks_per_second = 360
	Engine.max_physics_steps_per_frame = 32
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7650 + ["oni", "cat", "fox"].find(which)
	root.add_child(game)
	await process_frame
	climb = game.climb
	climb.begin_at(which)
	game._server_start_night(Game.CLIMB)
	while not game.round_active:
		await physics_frame
	me = game.local_player()
	me.set_physics_process(false)
	deck = climb.road.legs[climb.front].deck
	climb.place().show_legs(climb.front - 1, climb.front, false)
	climb.foothold = deck.middle
	me.jump_to(deck.middle + Vector3(0, 0.1, 5))
	while climb.boss == null:
		await physics_frame
	boss = climb.boss
	for angry: bool in [false, true]:
		for what: String in {"oni": ["slam", "stomps"], "cat": ["bounce", "rain"], "fox": ["star", "wheel", "sweep"]}[which]:
			var stood := 0
			var ran := 0
			for i in TIMES:
				stood += 1 if await _try(what, angry, false) else 0
				ran += 1 if await _try(what, angry, true) else 0
			_check("%s%s: hits %d of %d who stay, and %d of %d who get away" % [what, ", angry" if angry else "", stood, TIMES, ran, TIMES], stood >= (3 if what == "rain" else TIMES - 1) and ran <= 1)
	climb.server_hurt(boss, 99999.0, false, me, true)
	for i in 5:
		await physics_frame
	_check("with the boss its marks are gone", climb.marks._marks.is_empty() and climb.marks._wheels.is_empty() and climb.marks.get_child_count() == 0)
	quit(1 if failed else 0)


## Whether that hit me.
func _try(what: String, angry: bool, runs: bool) -> bool:
	climb._rings.clear()
	climb.marks.clear()
	for pest: Pest in climb.pests():
		if pest != boss:
			climb.server_hurt(pest, 9999.0, false, null, true)
	boss.health = boss.full * (0.4 if angry else 1.0)
	boss._raged = true  # no lanterns now
	boss._enter("walk", 0.0)
	boss._next = 99.0
	boss._count = 0
	boss.global_position = deck.middle + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	var away := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * (3.0 if what in ["slam", "sweep"] else 5.5)
	var to: Vector3 = (boss.global_position + away - deck.middle).limit_length(9.0)
	me.jump_to(deck.middle + to + Vector3.UP * 0.05)
	me.health = 100.0
	for i in 5:
		await physics_frame
		me._move(Vector3.ZERO, 1.0 / 60.0)
	match what:
		"slam":
			boss._count = 1 if angry else 0
			boss._enter("wind", Yokai.SLAM_.wind)
		"stomps": boss._enter("lift", Yokai.STOMPS.wind)
		"bounce": boss._enter("crouch", Yokai.POUNCE_.wind)
		"rain": boss._call_the_coins()
		"star": boss._draw_star(boss._flat_to(me.global_position))
		"wheel": boss._vanish("wheel")
		"sweep":
			boss._next = 0.0
			boss._chase = 0.0
			while boss.state == "walk":
				boss._chase = 0.0
				await physics_frame
			boss._next = 99.0
	var steps := 0
	while (boss.state != "walk" or not climb._rings.is_empty() or not climb.marks._marks.is_empty()) and steps < 900:
		await physics_frame
		steps += 1
		if boss.state == "walk":
			boss._next = 99.0
			boss._chase = -99.0
		if runs:
			_dodge(what)
		else:
			me._move(Vector3.ZERO, 1.0 / 60.0)
		if me.health < 100.0:
			return true
	return false


func _dodge(what: String) -> void:
	var here := me.global_position
	var best := here
	var least := INF
	for i in 121:
		var spot := here if i == 0 else here + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * (0.7 + 1.0 * ((i - 1) / 24))
		var way := Vector2(spot.x - here.x, spot.z - here.z).length() + _danger(spot)
		if way < least:
			least = way
			best = spot
	if me.is_on_floor() and _soon(here):
		me.jump()
	var go := (best - here) * Vector3(1, 0, 1)
	me._move((go * 4.0).limit_length(1.0), 1.0 / 60.0)


func _danger(spot: Vector3) -> float:
	var bad := 0.0
	var out: Vector3 = spot - deck.middle
	if Vector2(out.x, out.z).length() > 9.6:
		bad += 40.0
	var near := (spot - boss.global_position) * Vector3(1, 0, 1)
	if boss.kind == "oni" and near.length() < 3.0 or near.length() < 1.6:
		bad += 20.0
	if boss.state == "wind" and boss.kind == "oni" and near.length() < 4.4:  # the club is up
		bad += 25.0
	if boss.state == "leap" and ((spot - boss._goal) * Vector3(1, 0, 1)).length() < 3.2:
		bad += 30.0
	for mark: Dictionary in climb.marks._marks:
		var left: float = mark.wait - mark.age
		if left > mark.lead - 0.3 or left < -FloorMarks.LASTS:  # you need a moment to see it
			continue
		var grown := mark.duplicate()
		grown.size += 0.25
		if grown.wide > 0.0:
			grown.wide += 0.25
		if FloorMarks.is_on(grown, Vector3(spot.x, mark.at.y, spot.z)):
			bad += 30.0
	return bad


## A ring or a hand of the wheel is almost here.
func _soon(here: Vector3) -> bool:
	for ring: Dictionary in climb._rings:
		var far: float = ((here - ring.at) * Vector3(1, 0, 1)).length()
		var comes: float = (far - 0.8) / (ring.reach - 0.8) * ring.lasts - ring.age
		if comes > 0.1 and comes < 0.34 and far < ring.reach + 0.5:
			return true
	# You see the club, or the cat, on its way down
	var falls := {}
	if boss.kind == "oni" and boss.state == "wind":
		falls = {"at": boss.global_position - boss.global_basis.z * 1.9, "reach": Yokai.SLAM_.ring, "lasts": Yokai.SLAM_.ring_lasts}
	elif boss.state == "leap":
		falls = {"at": boss._goal, "reach": 9.0, "lasts": 1.05}
	if not falls.is_empty():
		var far: float = ((here - falls.at) * Vector3(1, 0, 1)).length()
		var comes: float = boss._left + maxf(0.0, far - 0.8) / (falls.reach - 0.8) * falls.lasts
		if comes > 0.1 and comes < 0.34:
			return true
	for wheel: Dictionary in climb.marks._wheels:
		var later := wheel.duplicate()
		for t: float in [0.16, 0.24, 0.32]:
			later.age = wheel.age + t
			if later.age > wheel.wait and FloorMarks.touches(later, Vector3(here.x, wheel.at.y, here.z)):
				return true
	return false


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed = failed or not ok
