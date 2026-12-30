class_name Animals
## The witch's animals a mage can be: head, paws and tail. Looks only, like the clothes.
## Heads are built round (0, 0, 0), facing -Z, and leave room on top for a hat.

const KINDS: Array[String] = ["cat", "fox", "wolf", "toad", "raven", "barn_owl", "hare", "bat", "goat", "bug", "shrimp"]

const DATA := {
	"cat": {"fur": Color(0.13, 0.11, 0.16), "light": Color(0.24, 0.21, 0.28), "dark": Color(0.08, 0.07, 0.1), "eye": Color(0.95, 0.8, 0.2)},
	"fox": {"fur": Color(0.86, 0.38, 0.12), "light": Color(0.97, 0.9, 0.8), "dark": Color(0.2, 0.12, 0.12), "eye": Color(0.95, 0.65, 0.2)},
	"wolf": {"fur": Color(0.4, 0.42, 0.48), "light": Color(0.78, 0.78, 0.8), "dark": Color(0.22, 0.23, 0.28), "eye": Color(0.65, 0.85, 0.95)},
	"toad": {"fur": Color(0.36, 0.58, 0.22), "light": Color(0.78, 0.82, 0.48), "dark": Color(0.22, 0.4, 0.16), "eye": Color(0.95, 0.7, 0.2)},
	"raven": {"fur": Color(0.1, 0.11, 0.18), "light": Color(0.2, 0.23, 0.36), "dark": Color(0.42, 0.38, 0.34), "eye": Color(0.85, 0.85, 0.95)},
	"barn_owl": {"fur": Color(0.55, 0.38, 0.23), "light": Color(0.94, 0.86, 0.72), "dark": Color(0.32, 0.21, 0.14), "eye": Color(1.0, 0.7, 0.15)},
	"hare": {"fur": Color(0.62, 0.5, 0.38), "light": Color(0.93, 0.87, 0.78), "dark": Color(0.85, 0.55, 0.55), "eye": Color(0.5, 0.3, 0.16)},
	"bat": {"fur": Color(0.33, 0.21, 0.29), "light": Color(0.55, 0.38, 0.44), "dark": Color(0.2, 0.12, 0.18), "eye": Color(0.9, 0.3, 0.25)},
	"goat": {"fur": Color(0.72, 0.65, 0.55), "light": Color(0.95, 0.92, 0.86), "dark": Color(0.36, 0.27, 0.22), "eye": Color(0.95, 0.72, 0.25)},
	"bug": {"fur": Color(0.12, 0.36, 0.42), "light": Color(0.75, 1.0, 0.3), "dark": Color(0.09, 0.13, 0.2), "eye": Color(0.75, 0.35, 0.9)},
	"shrimp": {"fur": Color(0.93, 0.42, 0.34), "light": Color(1.0, 0.78, 0.66), "dark": Color(0.66, 0.17, 0.17), "eye": Color(0.25, 0.8, 0.75)},
	"dummy": {"fur": Color(0.78, 0.66, 0.42), "light": Color(0.85, 0.74, 0.5), "dark": Color(0.35, 0.22, 0.14), "eye": Color(0.1, 0.08, 0.08)},
}


static func next(kind: String) -> String:
	return KINDS[(KINDS.find(kind) + 1) % KINDS.size()]


static func has_beak(kind: String) -> bool:
	return kind in ["raven", "barn_owl"]


static func build_head(head: Node3D, kind: String) -> void:
	var c: Dictionary = DATA[kind]
	var fur := hide(kind, "fur")
	var light := hide(kind, "light")
	var dark := hide(kind, "dark")
	var nose := _fur(Color(0.07, 0.05, 0.07), 0.3)
	match kind:
		"cat":
			_scruff(head, fur)
			_scar(head, Vector3(-0.17, -0.09, -0.185), 0.13, Vector3(0, 40, 28))
			_skull(head, fur)
			_ears(head, fur, _fur(Color(0.55, 0.32, 0.4)), 0.115, 0.31, 0.225, 24.0)
			for side: float in [-1.0, 1.0]:
				_put(head, _ball(0.075), light, Vector3(side * 0.05, -0.085, -0.235), Vector3.ZERO, Vector3(1, 0.8, 0.8))
				for i in 3:
					_put(head, _tube(0.003, 0.004, 0.2), _fur(Color(0.8, 0.8, 0.85)), Vector3(side * 0.19, -0.075 - 0.025 * i, -0.25), Vector3(0, side * 18, 84 + side * (i - 1) * 9))
			_put(head, _ball(0.028), _fur(Color(0.75, 0.4, 0.48), 0.4), Vector3(0, -0.045, -0.3), Vector3.ZERO, Vector3(1.2, 0.8, 0.8))
			_eyes(head, c.eye, Vector3(0.13, 0.045, -0.185), 0.105, fur)
		"fox":
			_scruff(head, fur, 0.18)
			_tooth(head, Vector3(0.05, -0.125, -0.36), 0.055, 10)
			_skull(head, fur)
			_ears(head, fur, light, 0.125, 0.35, 0.215, 22.0, dark)
			_cheeks(head, light, 0.12)
			_snout(head, fur, light, nose, 0.12, 0.045, 0.27)
			_eyes(head, c.eye, Vector3(0.13, 0.055, -0.175), 0.102, fur)
		"wolf":
			_scruff(head, fur, 0.2)
			_scar(head, Vector3(0.09, -0.045, -0.31), 0.12, Vector3(-20, -30, -35))
			_tooth(head, Vector3(-0.07, -0.12, -0.37), 0.07, -8)
			_tooth(head, Vector3(0.065, -0.12, -0.35), 0.045, 14)
			_skull(head, fur, 1.06)
			_ears(head, fur, dark, 0.115, 0.31, 0.225, 22.0, dark)
			_cheeks(head, light, 0.13)
			for side: float in [-1.0, 1.0]:  # a ruff
				_put(head, _tube(0.0, 0.1, 0.24), fur, Vector3(side * 0.27, -0.12, 0.01), Vector3(0, 0, side * -128), Vector3(1, 1, 0.8))
			_snout(head, fur, light, nose, 0.13, 0.075, 0.28)
			_eyes(head, c.eye, Vector3(0.13, 0.055, -0.185), 0.1, fur)
		"toad":
			for i in 26:  # warts
				var up := 0.15 + 0.75 * absf(sin(i * 3.7))
				var round_ := i * 2.4
				_put(head, _ball(0.014 + 0.012 * absf(sin(i * 1.9))), dark if i % 3 else light, Vector3(sin(round_) * 0.31 * sqrt(1.0 - up * up), -0.02 + up * 0.2, -cos(round_) * 0.265 * sqrt(1.0 - up * up)))
			_put(head, _ball(0.27), fur, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1.18, 0.76, 1.0))
			_put(head, _ball(0.265), light, Vector3(0, -0.065, -0.012), Vector3.ZERO, Vector3(1.13, 0.62, 0.98))
			_put(head, _ball(0.27), dark, Vector3(0, -0.06, -0.008), Vector3.ZERO, Vector3(1.16, 0.035, 1.0))  # a very wide mouth
			for side: float in [-1.0, 1.0]:
				_put(head, _ball(0.1), fur, Vector3(side * 0.165, 0.1, -0.13))
				_put(head, _ball(0.013), dark, Vector3(side * 0.035, 0.025, -0.262))
				_put(head, _ball(0.035), dark, Vector3(side * 0.25, 0.04, 0.07), Vector3.ZERO, Vector3(0.7, 0.7, 1))
			_eyes(head, c.eye, Vector3(0.175, 0.105, -0.16), 0.115, fur)
		"raven":
			_scruff(head, fur, 0.16)
			_skull(head, fur, 0.96)
			var horn := _fur(Color(0.5, 0.46, 0.4), 0.45, 2)  # pale enough to see against the feathers
			_put(head, _tube(0.012, 0.085, 0.32), horn, Vector3(0, -0.045, -0.36), Vector3(-97, 0, 0), Vector3(0.85, 1, 1))
			_put(head, _tube(0.01, 0.06, 0.24), dark, Vector3(0, -0.09, -0.3), Vector3(-86, 0, 0), Vector3(0.85, 1, 0.7))
			for i in 5:  # ruffled feathers at the back
				_put(head, _tube(0.0, 0.05, 0.2), light if i % 2 else fur, Vector3((i - 2) * 0.09, -0.06 - 0.03 * absf(i - 2.0), 0.2), Vector3(118, 0, (i - 2) * -14))
			_eyes(head, c.eye, Vector3(0.135, 0.05, -0.165), 0.102, fur)
		"barn_owl":
			_scruff(head, dark, 0.13)
			_skull(head, fur)
			for side: float in [-1.0, 1.0]:
				_put(head, _ball(0.178), _fur(Color(0.42, 0.25, 0.14)), Vector3(side * 0.11, 0.0, -0.142), Vector3(0, side * -16, side * 22), Vector3(1, 1.24, 0.5))  # the heart of its face, and a dark line round it
				_put(head, _ball(0.165), _fur(c.light), Vector3(side * 0.105, -0.005, -0.168), Vector3(0, side * -16, side * 22), Vector3(1, 1.22, 0.5))
				_put(head, _tube(0.0, 0.055, 0.22), dark, Vector3(side * 0.25, 0.17, -0.06), Vector3(0, 0, side * -34))
			_put(head, _tube(0.0, 0.04, 0.12), _fur(Color(0.95, 0.65, 0.2), 0.4), Vector3(0, -0.06, -0.255), Vector3(-155, 0, 0))
			_eyes(head, c.eye, Vector3(0.12, 0.035, -0.205), 0.11, fur)
		"hare":
			_scruff(head, fur, 0.13)
			_skull(head, fur, 0.97)
			for side: float in [-1.0, 1.0]:
				var ear := _pivot(head, Vector3(side * 0.2, 0.12, 0.05), Vector3(-10, 0, side * -26 if side < 0.0 else -52.0))  # one has given up
				_put(ear, _ball(0.08), fur, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(0.95, 3.6, 0.5))
				_put(ear, _ball(0.055), dark, Vector3(0, 0.25, -0.022), Vector3.ZERO, Vector3(0.9, 3.9, 0.45))
				_put(head, _ball(0.085), light, Vector3(side * 0.055, -0.09, -0.21), Vector3.ZERO, Vector3(1, 0.85, 0.8))
			_put(head, _ball(0.03), _fur(Color(0.8, 0.45, 0.5), 0.4), Vector3(0, -0.045, -0.275), Vector3.ZERO, Vector3(1.2, 0.8, 0.8))
			_put(head, _block(0.055, 0.07, 0.02), _fur(Color(0.97, 0.95, 0.88), 0.4), Vector3(0, -0.165, -0.24))
			_eyes(head, c.eye, Vector3(0.14, 0.045, -0.175), 0.105, fur)
		"bat":
			_scruff(head, fur, 0.13)
			_skull(head, fur, 0.95)
			_ears(head, fur, light, 0.15, 0.34, 0.2, 30.0)
			_put(head, _ball(0.095), light, Vector3(0, -0.075, -0.2), Vector3.ZERO, Vector3(1.15, 0.8, 0.85))
			_put(head, _ball(0.04), dark, Vector3(0, -0.035, -0.275), Vector3.ZERO, Vector3(1.1, 0.9, 0.6))
			for side: float in [-1.0, 1.0]:
				_put(head, _tube(0.014, 0.0, 0.06), _fur(Color(0.97, 0.95, 0.88), 0.4), Vector3(side * 0.04, -0.155, -0.24))
			_eyes(head, c.eye, Vector3(0.125, 0.05, -0.175), 0.1, fur)
		"goat":
			_scruff(head, fur, 0.17)
			_tooth(head, Vector3(0.03, -0.09, -0.4), 0.04, 12)
			_skull(head, fur)
			var horn := _fur(Color(0.42, 0.35, 0.28), 0.6, 2)
			var ridge := _fur(Color(0.27, 0.21, 0.17), 0.7)
			for side: float in [-1.0, 1.0]:
				var bend: Array = [Vector3(side * 0.19, 0.1, 0.0), Vector3(side * 0.32, 0.22, 0.01), Vector3(side * 0.41, 0.38, 0.06), Vector3(side * 0.43, 0.54, 0.16)]
				if side > 0.0:  # this one broke off in a fight
					bend.resize(3)
				_rope(head, horn, bend, [0.062, 0.052, 0.036, 0.01] if side < 0.0 else [0.062, 0.052, 0.034])
				for i in 2:
					_put(head, _ball(0.062 - 0.013 * i), ridge, bend[i + 1], Vector3(0, 0, side * (-40 + i * 18)), Vector3(1, 0.35, 1))
				_put(head, _ball(0.075), fur, Vector3(side * 0.33, -0.035, 0.03), Vector3(0, side * 12, side * -24), Vector3(1.9, 0.75, 0.5))
				_put(head, _ball(0.055), _fur(Color(0.85, 0.6, 0.58)), Vector3(side * 0.335, -0.045, 0.008), Vector3(0, side * 12, side * -24), Vector3(1.8, 0.65, 0.5))
				_put(head, _ball(0.014), dark, Vector3(side * 0.035, -0.055, -0.385))
			_put(head, _tube(0.085, 0.13, 0.2), light, Vector3(0, -0.075, -0.26), Vector3(-94, 0, 0), Vector3(1, 1, 0.8))
			_put(head, _ball(0.088), light, Vector3(0, -0.08, -0.35), Vector3.ZERO, Vector3(1, 0.82, 0.6))
			_put(head, _block(0.09, 0.01, 0.02), dark, Vector3(0, -0.105, -0.395))
			_put(head, _tube(0.05, 0.0, 0.2), dark, Vector3(0, -0.23, -0.31), Vector3(10, 0, 0), Vector3(1, 1, 0.7))  # the goatee
			_eyes(head, c.eye, Vector3(0.14, 0.055, -0.175), 0.105, fur, Vector3(1.12, 0.82, 1.03))  # pupils lie flat
		"bug":
			var shell := _fur(c.fur, 0.35, 2)
			_skull(head, shell)
			for side: float in [-1.0, 1.0]:
				_rope(head, dark, [Vector3(side * 0.09, 0.1, -0.2), Vector3(side * 0.2, 0.2, -0.36), Vector3(side * 0.31, 0.38, -0.4), Vector3(side * 0.42, 0.42, -0.42)], [0.018, 0.016, 0.014, 0.014])
				_put(head, _ball(0.036), _glow(c.light, 0.7), Vector3(side * 0.44, 0.42, -0.42))
				_rope(head, dark, [Vector3(side * 0.09, -0.12, -0.2), Vector3(side * 0.1, -0.16, -0.28), Vector3(side * 0.03, -0.165, -0.33)], [0.035, 0.028, 0.008])  # pincers
			_eyes(head, c.eye, Vector3(0.16, 0.03, -0.16), 0.13, shell)
		"shrimp":
			_put(head, _ball(0.25), fur, Vector3(0, -0.01, 0.01), Vector3.ZERO, Vector3(0.94, 0.88, 1.08))
			for side: float in [-1.0, 1.0]:  # the edges of its armour
				_put(head, _ball(0.2), light, Vector3(side * 0.075, -0.075, 0.03), Vector3(0, 0, side * 24), Vector3(0.92, 0.78, 1.1))
			_put(head, _ball(0.13), fur, Vector3(0, -0.055, -0.2), Vector3.ZERO, Vector3(0.95, 0.85, 1.1))
			# The saw on its nose
			_rope(head, dark, [Vector3(0, 0.05, -0.2), Vector3(0, 0.075, -0.36), Vector3(0, 0.14, -0.52)], [0.05, 0.032, 0.006])
			for i in 4:
				_put(head, _tube(0.0, 0.017, 0.055), dark, Vector3(0, 0.103 + 0.012 * i * i * 0.6, -0.25 - 0.06 * i), Vector3(-22, 0, 0), Vector3(0.6, 1, 1))
			for side: float in [-1.0, 1.0]:
				# Feelers: one pair short, and one that goes on and on. The left one has had a knock.
				_rope(head, dark, [Vector3(side * 0.04, -0.05, -0.31), Vector3(side * 0.08, -0.09, -0.43), Vector3(side * 0.14, -0.07, -0.53)], [0.018, 0.013, 0.007])
				var long: Array = [Vector3(side * 0.09, -0.07, -0.28), Vector3(side * 0.24, -0.05, -0.42), Vector3(side * 0.42, 0.07, -0.4), Vector3(side * 0.55, 0.26, -0.2), Vector3(side * 0.61, 0.42, 0.1), Vector3(side * 0.6, 0.46, 0.4)]
				if side < 0.0:
					long[4] = Vector3(-0.72, 0.3, 0.02)
					long[5] = Vector3(-0.78, 0.06, 0.16)
				_rope(head, dark, long, [0.026, 0.021, 0.017, 0.014, 0.011, 0.006])
				for i in 3:  # a moustache of little legs
					_rope(head, light, [Vector3(side * (0.035 + 0.035 * i), -0.13, -0.26 + 0.035 * i), Vector3(side * (0.07 + 0.05 * i), -0.2, -0.31 + 0.04 * i), Vector3(side * (0.045 + 0.055 * i), -0.27, -0.29 + 0.04 * i)], [0.019, 0.015, 0.005])
				_put(head, _tube(0.055, 0.07, 0.12), fur, Vector3(side * 0.165, 0.035, -0.12), Vector3(-40, 0, side * -42))  # eyes on stalks
			_eyes(head, c.eye, Vector3(0.205, 0.06, -0.175), 0.108, fur)
		_:  # a sack with buttons sewn on
			_skull(head, fur)
			var thread := _fur(c.dark)
			for side: float in [-1.0, 1.0]:
				_put(head, _tube(0.05, 0.05, 0.03), thread, Vector3(side * 0.1, 0.03, -0.225), Vector3(90, side * -20, 0))
				_put(head, _tube(0.0, 0.05, 0.16), _fur(Color(0.85, 0.7, 0.3)), Vector3(side * 0.27, -0.06, 0), Vector3(0, 0, side * -100))
			_put(head, _block(0.2, 0.014, 0.02), thread, Vector3(0, -0.095, -0.225))
			for i in 5:
				_put(head, _block(0.012, 0.05, 0.02), thread, Vector3((i - 2) * 0.042, -0.095, -0.228), Vector3(0, 0, i * 7 - 14))


## Grows from the small of the back, dips under the cape and comes up behind it. Returns what sways, or null.
static func build_tail(body: Node3D, kind: String) -> Node3D:
	var c: Dictionary = DATA[kind]
	var fur := hide(kind, "fur")
	var tail := _pivot(body, Vector3(0, 0.62, 0.12), Vector3.ZERO)
	match kind:
		"cat":
			_rope(tail, fur, [Vector3(0, 0, 0), Vector3(0, -0.36, 0.2), Vector3(0.02, -0.46, 0.42), Vector3(0.05, -0.32, 0.62), Vector3(0.07, -0.08, 0.68), Vector3(0.05, 0.1, 0.62)], [0.045, 0.045, 0.043, 0.04, 0.036, 0.03])
		"fox":
			_rope(tail, fur, [Vector3(0, 0, 0), Vector3(0, -0.34, 0.2), Vector3(0, -0.42, 0.42), Vector3(0, -0.32, 0.64)], [0.05, 0.08, 0.125, 0.13])
			_rope(tail, _fur(c.light), [Vector3(0, -0.32, 0.64), Vector3(0, -0.16, 0.8), Vector3(0, -0.04, 0.88)], [0.128, 0.085, 0.02])
		"wolf":
			_rope(tail, fur, [Vector3(0, 0, 0), Vector3(0, -0.34, 0.2), Vector3(0, -0.43, 0.42), Vector3(0, -0.36, 0.62)], [0.05, 0.08, 0.115, 0.115])
			_rope(tail, _fur(c.dark), [Vector3(0, -0.36, 0.62), Vector3(0, -0.24, 0.77), Vector3(0, -0.14, 0.84)], [0.113, 0.075, 0.02])
		"raven", "barn_owl":
			for i in 3:
				_put(tail, _ball(0.1), fur if i == 1 else _fur(c.light if kind == "raven" else c.dark), Vector3((i - 1) * 0.09, -0.3, 0.38 - absf(i - 1.0) * 0.03), Vector3(-52, (i - 1) * 16, 0), Vector3(0.75, 0.22, 3.0))
		"hare":
			_put(tail, _ball(0.12), _fur(c.light), Vector3(0, -0.16, 0.36))
		"goat":
			_rope(tail, fur, [Vector3(0, 0, 0), Vector3(0, -0.18, 0.28), Vector3(0, -0.02, 0.4)], [0.05, 0.075, 0.03])
		"bug":  # a firefly's
			var parts: Array = [_fur(c.fur, 0.35, 2), _fur(c.dark, 0.35, 2), _glow(c.light, 0.8)]
			var spine := [Vector3(0, -0.06, 0.06), Vector3(0, -0.2, 0.17), Vector3(0, -0.32, 0.31), Vector3(0, -0.42, 0.45), Vector3(0, -0.48, 0.54)]
			var sizes := [Vector2(0.09, 0.08), Vector2(0.125, 0.105), Vector2(0.14, 0.12), Vector2(0.115, 0.1), Vector2(0.06, 0.05)]
			for i in 3:
				_put(tail, Hull.loft(spine, sizes, 12, [0.0, 0.375, 0.5][i], [0.375, 0.5, 1.0][i]), parts[i], Vector3.ZERO)
		"shrimp":  # one long tail, striped, with a fan at the end
			var spine := [Vector3(0, -0.02, 0.04), Vector3(0, -0.17, 0.16), Vector3(0, -0.28, 0.33), Vector3(0, -0.29, 0.52), Vector3(0, -0.17, 0.7)]
			var sizes := [Vector2(0.14, 0.13), Vector2(0.142, 0.138), Vector2(0.125, 0.122), Vector2(0.095, 0.09), Vector2(0.055, 0.045)]
			for i in 8:
				_put(tail, Hull.loft(spine, sizes, 14, i / 8.0, (i + 1) / 8.0), hide(kind, "light") if i % 2 else fur, Vector3.ZERO)
			for i in 4:  # and little legs under it
				for side: float in [-1.0, 1.0]:
					_put(tail, _tube(0.02, 0.005, 0.1), hide(kind, "dark"), Vector3(side * (0.07 - 0.008 * i), -0.36 - [0.0, 0.05, 0.055, 0.03][i], 0.25 + 0.09 * i), Vector3(-20, 0, side * 14), Vector3(1, 1, 0.6))
			for i in 5:
				var blade := _pivot(tail, Vector3(0, -0.16, 0.7), Vector3(-48, (i - 2) * 33, 0))
				_put(blade, _ball(0.075), hide(kind, "dark") if i % 2 else fur, Vector3(0, 0, 0.12), Vector3.ZERO, Vector3(0.72, 0.2, 1.9))
		_:
			tail.free()
			return null
	return tail


static func _skull(head: Node3D, fur: Material, size := 1.0) -> void:
	_put(head, _ball(0.25), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.06, 0.88, 0.95) * size)


## Beside the hat rather than under it.
static func _ears(head: Node3D, fur: Material, inside: Material, wide: float, tall: float, out: float, lean: float, tip: Material = null) -> void:
	for side: float in [-1.0, 1.0]:
		var ear := _pivot(head, Vector3(side * out, 0.11, 0.0), Vector3(0, side * -14, side * -lean))
		_put(ear, _tube(0.012, wide, tall), fur, Vector3(0, tall / 2.0, 0), Vector3.ZERO, Vector3(1, 1, 0.55))
		_put(ear, _tube(0.006, wide * 0.68, tall * 0.76), inside, Vector3(0, tall * 0.4, -wide * 0.27), Vector3.ZERO, Vector3(1, 1, 0.45))
		if tip:
			_put(ear, _tube(0.01, wide * 0.42, tall * 0.4), tip, Vector3(0, tall * 0.815, 0), Vector3.ZERO, Vector3(1, 1, 0.6))


## Matted clumps sticking out round the jaw and the back of the neck, no two the same.
static func _scruff(head: Node3D, fur: Material, long := 0.15) -> void:
	for i in 17:
		var around := deg_to_rad(58.0 + 244.0 * i / 16.0)  # from cheek to cheek, round the back
		var odd := sin(i * 5.3)
		var way := Vector3(sin(around), -0.45 - 0.35 * odd, -cos(around)).normalized()
		var clump := _put(head, _tube(0.0, 0.06, long * (1.35 + 0.5 * odd)), fur, Vector3(way.x * 0.235, -0.1 + 0.03 * odd, way.z * 0.21))
		clump.basis = Basis(Quaternion(Vector3.UP, way)).scaled_local(Vector3(1.3, 1, 0.8))


static func _scar(head: Node3D, where: Vector3, long: float, degrees: Vector3) -> void:
	var sore := _fur(Color(0.62, 0.36, 0.33), 0.6, 1)
	_put(head, _ball(0.012), sore, where, degrees, Vector3(0.9, long / 0.024, 0.7))
	for i in 2:
		_put(head, _ball(0.007), sore, where + Basis.from_euler(degrees * PI / 180.0) * Vector3(0, long * (0.22 - 0.44 * i), 0), degrees + Vector3(0, 0, 90), Vector3(1, 3.4, 0.8))


static func _tooth(head: Node3D, where: Vector3, long: float, lean: float) -> void:
	_put(head, _tube(0.0, 0.013, long), _fur(Color(0.85, 0.75, 0.5), 0.45, 3), where, Vector3(0, 0, lean))


static func _cheeks(head: Node3D, light: Material, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		_put(head, _ball(size), light, Vector3(side * 0.13, -0.095, -0.125), Vector3(0, 0, side * 28), Vector3(1.1, 0.72, 0.85))


static func _snout(head: Node3D, fur: Material, light: Material, nose: Material, back: float, front: float, long: float) -> void:
	_put(head, _tube(front, back, long), fur, Vector3(0, -0.05, -0.16 - long / 2.0), Vector3(-94, 0, 0), Vector3(1, 1, 0.75))
	_put(head, _ball(front), fur, Vector3(0, -0.058, -0.16 - long), Vector3.ZERO, Vector3(1, 0.8, 0.7))
	_put(head, _tube(front * 0.85, back * 0.92, long * 0.86), light, Vector3(0, -0.095, -0.15 - long * 0.43), Vector3(-90, 0, 0), Vector3(1, 1, 0.6))
	_put(head, _ball(0.036), nose, Vector3(0, -0.03, -0.17 - long - front * 0.5), Vector3.ZERO, Vector3(1.15, 0.85, 0.8))


## Bug eyes: big and white round a huge pupil with a ring of colour, one bigger than the other.
static func _eyes(head: Node3D, color: Color, where: Vector3, size: float, skin: Material, pupil := Vector3.ONE) -> void:
	var white := _fur(Color(0.93, 0.9, 0.8), 0.25, 4)
	var iris := _wet(color.darkened(0.12))
	var black := _wet(Color(0.02, 0.01, 0.03))
	for side: float in [-1.0, 1.0]:
		var r := size * (1.08 if side < 0.0 else 0.92)
		var eye := _pivot(head, Vector3(where.x * side, where.y, where.z), Vector3(0, side * -6, 0))
		_put(eye, _ball(r), white, Vector3.ZERO)
		_put(eye, _ball(r * 0.88), iris, Vector3(0, 0, -r * 0.3), Vector3.ZERO, Vector3(1, 1, 0.84))
		var hole := _put(eye, _ball(r * 0.75), black, Vector3(0, 0, -r * 0.5), Vector3.ZERO, Vector3(1, 1, 0.8) * pupil)
		eye.name = "Eye%d" % int(side)
		eye.set_meta("pupil", hole)
		# Sagging skin: a heavy rim above, bags below, and one side more tired than the other.
		_put(eye, _ball(r * 0.95), skin, Vector3(0, r * 0.34, r * 0.24), Vector3(-14, 0, side * -8), Vector3(1.12, 0.86, 0.95))
		for fold in 2:
			_put(eye, _ball(r * (0.74 - 0.12 * fold)), skin, Vector3(side * r * 0.1, -r * (0.74 + 0.3 * fold), -r * (0.2 - 0.06 * fold)), Vector3(0, 0, side * (9 + fold * 5)), Vector3(1.05, 0.38, 0.95))


## Eyes that burn from within: no pupils, and sparks trail away. Returns what glows, to fan it.
static func light_eyes(head: Node3D, kind: String) -> StandardMaterial3D:
	var own: Color = DATA[kind].eye
	var color := Color.from_hsv(own.h, clampf(own.s * 1.1, 0.35, 0.9), 1.0)
	var fire := Effects.glow(color)
	for side: int in [-1, 1]:
		var eye := head.get_node_or_null("Eye%d" % side) as Node3D
		if eye == null:
			continue
		var hole: MeshInstance3D = eye.get_meta("pupil")
		eye.get_child(0).material_override = fire
		eye.get_child(1).material_override = fire
		hole.hide()
		var sparks := Effects._particles(color, 0.035)
		sparks.name = "Sparks"
		sparks.amount = 18
		sparks.lifetime = 0.8
		sparks.direction = Vector3(side, 0.35, 0.25)
		sparks.spread = 18.0
		sparks.initial_velocity_min = 0.35
		sparks.initial_velocity_max = 0.75
		sparks.gravity = Vector3(0, 1.3, 0)
		sparks.position = Vector3(side * 0.09, 0.02, -0.03)
		eye.add_child(sparks)
	return fire


static func _rope(parent: Node3D, fur: Material, points: Array, sizes: Array) -> void:
	for i in points.size():
		_put(parent, _ball(sizes[i]), fur, points[i])
		if i > 0:
			var way: Vector3 = points[i] - points[i - 1]
			var up := way.normalized()
			var part := _put(parent, _tube(sizes[i], sizes[i - 1], way.length()), fur, (points[i] + points[i - 1]) / 2.0)
			part.basis = Basis(Quaternion(Vector3.UP, up))


static func _pivot(parent: Node, where: Vector3, degrees: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = where
	n.rotation_degrees = degrees
	parent.add_child(n)
	return n


static func _put(parent: Node3D, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	m.set_meta("animal", true)  # fur does not burn
	parent.add_child(m)
	return m


static func _tube(top: float, bottom: float, height: float) -> CylinderMesh:
	return Outfits._tube(top, bottom, height)


static func _ball(radius: float) -> SphereMesh:
	return Outfits._ball(radius)


static func _block(x: float, y: float, z: float) -> BoxMesh:
	return Outfits._box(x, y, z)


## See hide.gdshader for the kinds.
static func _fur(color: Color, roughness := 0.9, kind := 0) -> ShaderMaterial:
	return Outfits._hide(color, roughness, kind)


## What an animal is covered in; which is fur, light or dark.
static func hide(kind: String, which: String) -> ShaderMaterial:
	return _fur(DATA[kind][which], {"toad": 0.55, "shrimp": 0.4}.get(kind, 0.9), {"toad": 1, "bug": 2, "shrimp": 2, "dummy": 3}.get(kind, 0))


static func _wet(color: Color) -> StandardMaterial3D:
	return _glow(color, 0.06, 0.15)


static func _glow(color: Color, strength: float, roughness := 0.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = strength
	return m
