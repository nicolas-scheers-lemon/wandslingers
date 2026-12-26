extends SceneTree
## godot --headless --path . -s tests/test_gestures.gd
## Draws hundreds of wobbly versions of each shape and checks what gets recognised.

func _init() -> void:
	seed(7)
	var failed := false
	for id: String in Spells.DATA:
		var tally := {}
		for n in 200:
			var r := GestureRecognizer.recognize(_sloppy(Spells.shape_points(id)), Wands.spells(Wands.holding(id)))
			tally[r.spell] = tally.get(r.spell, 0) + 1
		var wrong := 0
		for k: String in tally:
			if k != id and k != "":
				wrong += tally[k]
		var ok: bool = tally.get(id, 0) >= 184 and wrong <= 6
		failed = failed or not ok
		print("%s %-10s %s" % ["PASS" if ok else "FAIL", id, tally])
	# An S by hand curls, leans and is lopsided, and must never turn into the circle on the same wand.
	for id: String in ["soul_drain", "cloak"]:
		var tally := {}
		for n in 400:
			var shape := Spells.s_points(randf_range(170, 290), randf_range(170, 290), randf_range(0.36, 0.6)) if id == "soul_drain" else _loop()
			var r := GestureRecognizer.recognize(_by_hand(shape), Wands.spells("shadow"))
			tally[r.spell] = tally.get(r.spell, 0) + 1
		var ok: bool = tally.get(id, 0) >= 388 and not tally.has("cloak" if id == "soul_drain" else "soul_drain")
		failed = failed or not ok
		print("%s by hand %-10s %s" % ["PASS" if ok else "FAIL", id, tally])
	var junk := {
		"line": PackedVector2Array([Vector2(0, 0), Vector2(300, 20)]),
		"vertical": PackedVector2Array([Vector2(0, 0), Vector2(10, 300)]),
		"dot": PackedVector2Array([Vector2(0, 0), Vector2(3, 3)]),
		"L": PackedVector2Array([Vector2(0, 0), Vector2(0, 200), Vector2(200, 200)]),
	}
	for k: String in junk:
		for wand: String in Wands.DATA:
			var r := GestureRecognizer.recognize(junk[k], Wands.spells(wand))
			# Bare hands cast with a straight line, so those two are meant to work there.
			var want := "spark" if wand == "" and k in ["line", "vertical"] else ""
			var ok: bool = r.spell == want
			failed = failed or not ok
			print("%s junk %-8s with '%s' -> '%s' error %.3f" % ["PASS" if ok else "FAIL", k, wand, r.spell, r.error])
	quit(1 if failed else 0)


## A circle that stops short or goes on too long, and spirals a little.
func _loop() -> PackedVector2Array:
	var from := randf_range(0, TAU)
	var sweep := deg_to_rad(randf_range(300, 410))
	var spiral := randf_range(-0.3, 0.3)
	var out := PackedVector2Array()
	for i in 49:
		out.append(Vector2(0.5, 0.5) + Vector2.from_angle(from + sweep * i / 48.0) * 0.5 * (1.0 + spiral * (i / 48.0 - 0.5)))
	return out


func _by_hand(shape: PackedVector2Array) -> PackedVector2Array:
	var size := Vector2(randf_range(90, 300), 0)
	size.y = size.x * randf_range(0.8, 1.8)
	var lean := randf_range(-0.1, 0.35)
	var angle := randf_range(-0.2, 0.2)
	var out := PackedVector2Array()
	for p in shape:
		var at := (p - Vector2(0.5, 0.5)) * size
		at.x -= at.y * lean
		out.append(at.rotated(angle) + Vector2(randf_range(-3, 3), randf_range(-3, 3)))
	return out


func _sloppy(shape: PackedVector2Array) -> PackedVector2Array:
	var size := Vector2(randf_range(120, 350), 0)
	size.y = size.x * randf_range(0.75, 1.3)
	var angle := deg_to_rad(randf_range(-12, 12))
	var corners := PackedVector2Array()
	for p in shape:
		# Few-point shapes get badly placed corners; curves get a little jitter.
		var wobble := 0.07 if shape.size() < 10 else 0.012
		corners.append(((p + Vector2(randf_range(-wobble, wobble), randf_range(-wobble, wobble))) * size).rotated(angle))
	if randf() < 0.5:
		corners.reverse()
	var out := PackedVector2Array()
	for i in range(1, corners.size()):
		var steps := 12 if shape.size() < 10 else 2
		for s in steps:
			out.append(corners[i - 1].lerp(corners[i], float(s) / steps) + Vector2(randf_range(-3, 3), randf_range(-3, 3)))
	out.append(corners[corners.size() - 1])
	return out
