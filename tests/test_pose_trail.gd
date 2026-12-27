extends SceneTree
## Other players walk evenly, however badly their messages arrive. Run with: godot --headless --path . -s tests/test_pose_trail.gd

const ROADS := {"home": [2.0, 1.0, 0.0, 0.0], "town": [25.0, 8.0, 0.01, 0.01], "bad wifi": [35.0, 18.0, 0.02, 0.03]}


func _initialize() -> void:
	var truth := PackedVector3Array()
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	for i in 2400:
		var want := Vector3(sin(i * 0.013), 0, cos(i * 0.021)).normalized() * (6.0 if (i / 150) % 4 != 3 else 0.0)
		speed = speed.move_toward(want, 1.0)
		at += speed / 60.0
		truth.append(at)
	var real := _shake(truth, 240)
	for road: String in ROADS:
		var shown := _travel(truth, ROADS[road])
		var behind := 0.0
		for i in range(240, 2400):
			behind += shown[i].distance_to(truth[i]) / 2160.0
		var limit := 0.2 if road == "home" else 0.65
		_check("%s: as even as the real walk (%.2f, really %.2f), %.2f m behind" % [road, _shake(shown, 240), real, behind], _shake(shown, 240) < real * 1.5 and behind < limit)

	var trail := PoseTrail.new()
	_check("nothing to show before the first message", trail.play(0.1).is_empty())
	for i in 30:
		trail.add(i, Vector3.ZERO if i < 15 else Vector3(30, 0, 0), 0.0)
	var between := 0
	for i in 60:
		var x: float = trail.play(1.0 / 60.0).where.x
		between += int(x > 0.1 and x < 29.9)
	_check("a jump is not a glide", between == 0 and trail.play(0.0).where.x == 30.0)
	trail = PoseTrail.new()
	for i in 30:
		trail.add(i, Vector3(i * 0.1, 0, 0), 0.0)
		trail.play(1.0 / 60.0)
	for i in 120:
		trail.play(1.0 / 60.0)
	_check("who falls silent stops nearby (%.1f)" % trail.play(0.0).where.x, trail.play(0.0).where.x < 3.6)
	quit()


## What you see of a walk sent over a road: delay, unevenness, lost messages, hiccups.
func _travel(truth: PackedVector3Array, road: Array) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var post := []
	var clump := 0.0
	for i in truth.size():
		if rng.randf() < road[3]:
			clump = 70.0
		clump = maxf(0.0, clump - 16.7)
		if rng.randf() >= road[2]:
			post.append([i / 60.0 + (road[0] + absf(rng.randfn(0, road[1])) + clump) / 1000.0, i])
	post.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var trail := PoseTrail.new()
	var shown := PackedVector3Array()
	var k := 0
	for i in truth.size():
		while k < post.size() and post[k][0] <= i / 60.0:
			trail.add(post[k][1] + 5000, truth[post[k][1]], 0.0)  # their clock is not ours
			k += 1
		shown.append(trail.play(1.0 / 60.0).get("where", Vector3.ZERO))
	return shown


## How much the speed changes from one frame to the next.
func _shake(walk: PackedVector3Array, from: int) -> float:
	var sum := 0.0
	for i in range(from, walk.size()):
		sum += ((walk[i] - walk[i - 1]) - (walk[i - 1] - walk[i - 2])).length_squared() * 3600.0
	return sqrt(sum / (walk.size() - from))


func _check(what: String, ok: bool) -> void:
	print("PASS " if ok else "FAIL ", what)
