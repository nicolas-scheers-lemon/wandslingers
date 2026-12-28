class_name Items
## Things you find lying around in a duel. You carry one, in your free hand, and use it with the right
## mouse button; boots go on your feet instead. The first five turn up everywhere; the rest belong to one arena (see "finds" and
## "prize" in the arena scripts). What they do is in item_rules.gd.

const EVERYWHERE: Array[String] = ["potion", "moonwater", "bomb", "boots", "tome"]
## How often one turns up compared with the others; 1 if not listed.
const CHANCE := {"potion": 0.25, "moonwater": 0.75, "boots": 0.8, "tome": 0.35}

## "uses" is how often you can use it, "every" the seconds in between.
const DATA := {
	"potion": {"name": "Healing brew", "amount": 30.0, "color": Color(1.0, 0.25, 0.3)},
	"moonwater": {"name": "Moon water", "color": Color(0.35, 0.65, 1.0)},
	"bomb": {"name": "Skull bomb", "shot": "bomb", "color": Color(1.0, 0.55, 0.15)},
	"boots": {"name": "Rune boots", "uses": 4, "jump": 8.0, "color": Color(0.3, 1.0, 0.75)},
	# Draw every rune in it right and it opens a black hole, which drags everyone but you in and then bursts.
	"tome": {"name": "Tome of the void", "damage": 70.0, "splash": 5.5, "reach": 11.0, "pulls": 2.2, "every": 0.25, "color": Color(0.7, 0.35, 1.0)},
	# High Moon
	"pistol": {"name": "Hex pistol", "shot": "bullet", "uses": 6, "every": 0.35, "color": Color(0.75, 0.4, 1.0)},
	"lasso": {"name": "Lasso", "shot": "lasso", "color": Color(1.0, 0.8, 0.4)},
	# Witchwood
	"mushroom": {"name": "Shrinking mushroom", "duration": 8.0, "color": Color(1.0, 0.35, 0.3)},
	# Rimehold
	"snowball": {"name": "Everlasting snowball", "shot": "snowball", "uses": 5, "every": 0.5, "color": Color(0.8, 0.92, 1.0)},
	# Hexenkiez. With everything, extra hot: every bite is a breath of fire, and fills you up a little.
	"kebab": {"name": "Kebab, extra hot", "shot": "spice", "uses": 4, "every": 0.6, "amount": 4.0, "color": Color(1.0, 0.42, 0.1)},
	# Spellosseum. Whoever it hits is stuck to the sand for a moment.
	"trident": {"name": "Trident", "shot": "trident", "uses": 3, "every": 0.8, "color": Color(1.0, 0.72, 0.3)},
	# The cart in the Night Garden. Every seed is a Snapjaw that stays all night and bites more than once.
	"seed": {"name": "Snapjaw seeds", "uses": 2, "every": 0.5, "color": Color(1.0, 0.45, 0.6)},
	# Moon Ring
	"moonstone": {"name": "Moonstone", "shot": "moonstone", "color": Color(0.8, 0.9, 1.0)},
}

## What flies when you throw or shoot one. These work like the attacks in spells.gd.
const SHOTS := {
	"heal": {"color": Color(0.4, 1.0, 0.5)},  # flies nowhere: the glow of getting better
	"bullet": {"damage": 8.0, "speed": 75.0, "splash": 0.05, "burst": 0.35, "size": 0.15, "knock": 2.0, "life": 1.2,
		"sound": "gunshot", "hit_sound": "ricochet", "color": Color(1.0, 0.8, 0.35)},
	"slug": {"damage": 24.0, "speed": 75.0, "splash": 0.05, "burst": 0.7, "size": 0.2, "knock": 7.0, "life": 1.2,  # the gunslinger's; see hunt.gd
		"sound": "gunshot", "hit_sound": "ricochet", "color": Color(0.6, 1.0, 0.45)},
	"bomb": {"damage": 26.0, "speed": 15.0, "splash": 3.6, "burst": 2.6, "gravity": 16.0, "knock": 9.0, "tumbles": true,
		"sound": "throw", "hit_sound": "boom", "color": Color(1.0, 0.5, 0.12)},
	"lasso": {"damage": 4.0, "speed": 28.0, "splash": 0.05, "burst": 0.6, "size": 0.7, "pull": 48.0, "life": 0.9,
		"sound": "throw", "hit_sound": "blocked", "color": Color(1.0, 0.8, 0.4)},
	"snowball": {"damage": 6.0, "speed": 24.0, "splash": 0.8, "burst": 0.7, "size": 0.4, "gravity": 12.0, "slow": 1.5, "knock": 5.0, "tumbles": true,
		"sound": "throw", "hit_sound": "hit_ice", "color": Color(0.8, 0.92, 1.0)},
	# What the hunters throw at whoever keeps running; see Hunt.RANGED
	"clipboard": {"damage": 18.0, "speed": 18.0, "splash": 0.05, "burst": 0.7, "size": 0.45, "knock": 9.0, "life": 2.5,
		"sound": "throw", "hit_sound": "slap", "color": Color(0.85, 0.65, 0.4)},
	"fan": {"damage": 11.0, "speed": 60.0, "splash": 0.05, "burst": 0.5, "size": 0.2, "knock": 3.0, "life": 1.2,
		"sound": "gunshot", "hit_sound": "ricochet", "color": Color(0.55, 1.0, 0.45)},
	"shadow_hand": {"damage": 12.0, "speed": 11.0, "splash": 0.05, "burst": 0.8, "size": 0.4, "homing": 1.1, "slow": 1.0, "life": 3.6,
		"sound": "whisper", "hit_sound": "hit_soul_drain", "color": Color(0.9, 0.1, 0.12)},
	"splinter": {"damage": 9.0, "speed": 21.0, "splash": 0.05, "burst": 0.4, "size": 0.25, "life": 1.6,
		"sound": "throw", "hit_sound": "hit_bloodthorn", "color": Color(1.0, 0.55, 0.2)},
	"icicle": {"damage": 9.0, "speed": 27.0, "splash": 0.05, "burst": 0.7, "size": 0.25, "slow": 1.5, "life": 2.0,
		"sound": "cast_ice", "hit_sound": "hit_ice", "color": Color(0.45, 0.85, 1.0)},
	"cinder": {"damage": 20.0, "speed": 18.0, "splash": 2.4, "gravity": 9.0, "size": 0.45, "knock": 6.0, "life": 3.0,
		"sound": "cast_fireball", "hit_sound": "hit_fireball", "color": Color(1.0, 0.42, 0.1)},
	"spice": {"damage": 9.0, "speed": 17.0, "splash": 1.3, "burst": 1.1, "size": 0.6, "knock": 4.0, "life": 0.6,
		"sound": "cast_fireball", "hit_sound": "hit_fireball", "color": Color(1.0, 0.42, 0.1)},
	"trident": {"damage": 15.0, "speed": 32.0, "splash": 0.05, "burst": 0.5, "size": 0.35, "gravity": 5.0, "pins": 1.1, "life": 2.0,
		"sound": "throw", "hit_sound": "clash", "color": Color(1.0, 0.72, 0.3)},
	# From the Monkey Road
	"ember": {"damage": 8.0, "speed": 11.0, "splash": 0.05, "burst": 0.6, "size": 0.3, "knock": 5.0, "life": 2.6,
		"sound": "cast_spark", "hit_sound": "hit_spark", "color": Color(1.0, 0.45, 0.12)},
	"can": {"damage": 7.0, "speed": 17.0, "splash": 0.05, "burst": 0.4, "size": 0.25, "gravity": 8.0, "knock": 4.0, "life": 2.5, "tumbles": true,
		"sound": "clunk", "hit_sound": "clank", "color": Color(0.35, 0.8, 1.0)},
	"koban": {"damage": 9.0, "speed": 15.0, "splash": 0.05, "burst": 0.5, "size": 0.4, "knock": 4.0, "life": 2.2, "tumbles": true,
		"sound": "coin", "hit_sound": "clank", "color": Color(1.0, 0.75, 0.2)},
	"rubble": {"damage": 18.0, "speed": 17.0, "splash": 2.2, "size": 0.5, "gravity": 11.0, "knock": 8.0, "life": 3.0, "tumbles": true,
		"sound": "cast_boulder", "hit_sound": "hit_boulder", "color": Color(0.75, 0.55, 0.35)},
	"foxfire": {"damage": 9.0, "speed": 8.5, "splash": 0.05, "burst": 0.8, "size": 0.35, "homing": 0.9, "life": 4.5,
		"sound": "cast_soul_drain", "hit_sound": "hit_soul_drain", "color": Color(0.35, 0.65, 1.0)},
	"moonstone": {"damage": 30.0, "speed": 18.0, "splash": 3.6, "gravity": 14.0, "falls": 1.1, "tumbles": true,
		"sound": "throw", "hit_sound": "ready", "color": Color(0.8, 0.9, 1.0)},
}


static func uses(item: String) -> int:
	return DATA[item].get("uses", 1) if item != "" else 0


## The numbers of anything that flies, whether it is a spell or came from an item.
static func shot(id: String) -> Dictionary:
	return SHOTS[id] if SHOTS.has(id) else Spells.DATA[id]


## Adds the item's parts to a node: standing up along +Y, facing -Z, held around the origin.
static func build(parent: Node3D, item: String, left := 6) -> void:
	if item == "":
		return
	var glow := Effects.glow(DATA[item].color)
	match item:
		"potion":  # a round flask with a cork
			var glass := _glass(Color(1.0, 0.75, 0.75))
			_put(parent, _ball(0.13), glass, Vector3(0, 0.04, 0))
			_put(parent, _ball(0.108), glow, Vector3(0, 0.015, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
			_put(parent, _tube(0.042, 0.05, 0.12), glass, Vector3(0, 0.18, 0))
			_put(parent, _tube(0.055, 0.055, 0.02), _matte(Color(0.8, 0.55, 0.5)), Vector3(0, 0.235, 0))
			_put(parent, _tube(0.05, 0.036, 0.07), _matte(Color(0.55, 0.36, 0.2), 3), Vector3(0, 0.265, 0))
			for i in 2:  # string and a label
				_put(parent, _tube(0.058, 0.058, 0.012), _matte(Color(0.7, 0.6, 0.4), 3), Vector3(0, 0.15 + 0.02 * i, 0), Vector3(6 - 12 * i, 0, 0))
			for side: float in [-1.0, 1.0]:  # a heart on it, front and back
				for lobe: float in [-1.0, 1.0]:
					_put(parent, _ball(0.026), _matte(Color(0.95, 0.85, 0.7)), Vector3(lobe * 0.018, 0.055, side * 0.125), Vector3(0, 0, lobe * 38), Vector3(0.8, 1.4, 0.35))
		"moonwater":  # a tall blue bottle with a moon on the stopper
			var glass := _glass(Color(0.7, 0.85, 1.0))
			_put(parent, _tube(0.075, 0.09, 0.26, 6), glass, Vector3(0, 0.05, 0))
			_put(parent, _tube(0.058, 0.07, 0.16, 6), glow, Vector3(0, 0.01, 0))
			_put(parent, _tube(0.03, 0.07, 0.07, 6), glass, Vector3(0, 0.215, 0))
			_put(parent, _tube(0.04, 0.036, 0.03, 6), _matte(Color(0.6, 0.62, 0.72)), Vector3(0, 0.26, 0))
			for foot in 2:  # silver round the glass
				_put(parent, _tube(0.082 + 0.014 * foot, 0.084 + 0.014 * foot, 0.022, 6), _matte(Color(0.6, 0.62, 0.72)), Vector3(0, 0.175 - 0.25 * foot, 0))
			for i in 7:  # a crescent
				var bend := -1.25 + i * 2.5 / 6.0
				_put(parent, _ball(0.024 * cos(bend * 0.95) + 0.006), _matte(Color(0.98, 0.93, 0.7)), Vector3(cos(bend) * 0.05 - 0.02, 0.335 + sin(bend) * 0.055, 0))
		"bomb":  # grins, and its fuse is already burning
			var iron := _matte(Color(0.17, 0.15, 0.2))
			var bone := _matte(Color(0.95, 0.9, 0.78))
			_put(parent, _ball(0.15), iron, Vector3(0, 0.05, 0))
			_put(parent, _tube(0.05, 0.05, 0.05), iron, Vector3(0, 0.2, 0))
			_put(parent, _tube(0.012, 0.012, 0.12), bone, Vector3(0.03, 0.26, 0), Vector3(0, 0, -28))
			_put(parent, _ball(0.035), glow, Vector3(0.06, 0.32, 0))
			for back: float in [-1.0, 1.0]:  # a face on both sides
				for side: float in [-1.0, 1.0]:
					_put(parent, _ball(0.036), bone, Vector3(side * 0.055, 0.08, back * 0.128))
				_put(parent, BoxMesh.new(), bone, Vector3(0, -0.01, back * 0.135), Vector3.ZERO, Vector3(0.11, 0.03, 0.02))
		"boots":  # a pair, with a rune on them for each jump that is left
			var hide := _matte(Color(0.42, 0.26, 0.16), 3)
			for side: float in [-1.0, 1.0]:
				_put(parent, _tube(0.075, 0.065, 0.2), hide, Vector3(side * 0.1, 0.08, 0.03))
				_put(parent, _ball(0.085), hide, Vector3(side * 0.1, -0.03, -0.03), Vector3.ZERO, Vector3(0.9, 0.7, 1.5))
				_put(parent, _tube(0.088, 0.088, 0.035), glow, Vector3(side * 0.1, 0.17, 0.03))
				boot_runes(parent, left, Vector3(side * 0.1, 0.05, 0.03), 0.075, side)
		"tome":  # shut, or lying open when nothing is left to unlock (see MageModel.open_tome)
			var skin := _matte(Color(0.3, 0.12, 0.38), 3)
			var paper := _matte(Color(0.85, 0.75, 0.55))
			var brass := _matte(Color(0.8, 0.58, 0.25))
			if left > 0:
				_put(parent, BoxMesh.new(), skin, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(0.26, 0.34, 0.11))
				_put(parent, BoxMesh.new(), paper, Vector3(0.012, 0.08, 0), Vector3.ZERO, Vector3(0.26, 0.31, 0.075))
				for face: float in [-1.0, 1.0]:
					_put(parent, _ball(0.05), glow, Vector3(0, 0.08, face * 0.055), Vector3.ZERO, Vector3(1, 1.5, 0.5))
					for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
						_put(parent, BoxMesh.new(), brass, Vector3(corner.x * 0.11, 0.08 + corner.y * 0.15, face * 0.05), Vector3.ZERO, Vector3(0.05, 0.05, 0.025))
				_put(parent, BoxMesh.new(), brass, Vector3(0.135, 0.08, 0), Vector3.ZERO, Vector3(0.02, 0.06, 0.13))
			else:
				for side: float in [-1.0, 1.0]:
					_put(parent, BoxMesh.new(), skin, Vector3(side * 0.14, 0.04, 0), Vector3(0, 0, side * 14), Vector3(0.28, 0.025, 0.36))
					_put(parent, BoxMesh.new(), paper, Vector3(side * 0.13, 0.065, 0), Vector3(0, 0, side * 14), Vector3(0.25, 0.04, 0.33))
					for line in 4:
						_put(parent, BoxMesh.new(), glow, Vector3(side * 0.13, 0.09, (line - 1.5) * 0.07), Vector3(0, 0, side * 14), Vector3(0.17, 0.008, 0.018))
		"pistol":  # far too big, with a drum whose rounds go dark as you spend them
			var steel := _matte(Color(0.3, 0.28, 0.36))
			var brass := _matte(Color(0.75, 0.52, 0.2))
			_put(parent, BoxMesh.new(), _matte(Color(0.4, 0.2, 0.12)), Vector3(0, -0.02, 0.05), Vector3(-22, 0, 0), Vector3(0.075, 0.24, 0.1))
			_put(parent, BoxMesh.new(), steel, Vector3(0, 0.14, -0.06), Vector3.ZERO, Vector3(0.07, 0.1, 0.26))
			_put(parent, _tube(0.12, 0.12, 0.16, 10), steel, Vector3(0, 0.14, -0.08), Vector3(90, 0, 0))
			_put(parent, _tube(0.042, 0.042, 0.42), steel, Vector3(0, 0.17, -0.36), Vector3(90, 0, 0))
			_put(parent, _tube(0.06, 0.06, 0.05), brass, Vector3(0, 0.17, -0.56), Vector3(90, 0, 0))
			_put(parent, BoxMesh.new(), brass, Vector3(0, 0.25, 0.07), Vector3(-30, 0, 0), Vector3(0.03, 0.1, 0.04))
			for i in 6:
				var turn := TAU * i / 6.0
				_put(parent, _ball(0.036), Effects.glow(Color(1.0, 0.7, 0.2)) if i < left else _matte(Color(0.05, 0.04, 0.06)), Vector3(sin(turn) * 0.08, 0.14 + cos(turn) * 0.08, 0.005))
		"lasso":  # three loops of rope
			var rope := _matte(Color(0.85, 0.64, 0.36), 0)
			for i in 3:
				var loop := TorusMesh.new()
				loop.inner_radius = 0.15
				loop.outer_radius = 0.19
				loop.rings = 14
				loop.ring_segments = 6
				_put(parent, loop, rope if i != 1 else glow, Vector3(0, i * 0.035 - 0.03, 0), Vector3(i * 6 - 6, 0, 5 - i * 5))
			_put(parent, _tube(0.018, 0.018, 0.2), rope, Vector3(0.19, -0.08, 0), Vector3(0, 0, 14))
		"mushroom":
			var spots := _matte(Color(0.98, 0.93, 0.82))
			_put(parent, _tube(0.05, 0.07, 0.2), spots, Vector3(0, 0, 0))
			_put(parent, _tube(0.05, 0.17, 0.12, 9), glow, Vector3(0, 0.14, 0))
			_put(parent, _ball(0.05), glow, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
			for i in 5:
				_put(parent, _ball(0.028), spots, Vector3(sin(i * 1.26) * 0.115, 0.15, cos(i * 1.26) * 0.115))
		"snowball":  # packed by hand, and never quite round
			var packed := _matte(Color(0.82, 0.92, 1.0))
			_put(parent, _ball(0.15), packed, Vector3(0, 0.05, 0), Vector3(0, 0, 25), Vector3(1, 0.9, 0.95))
			for spot: Vector3 in [Vector3(0.09, 0.11, 0.06), Vector3(-0.09, 0.04, 0.08), Vector3(0.02, -0.02, -0.11)]:
				_put(parent, _ball(0.07), packed, spot)
			_put(parent, _ball(0.03), glow, Vector3(-0.03, 0.17, 0.05))
		"kebab":  # a wedge of flatbread, a paper sleeve and a bit less filling with every bite
			var bread := _matte(Color(0.86, 0.6, 0.32), 1)
			var crust := _matte(Color(0.5, 0.28, 0.12))
			for side: float in [-1.0, 1.0]:
				_put(parent, PrismMesh.new(), bread, Vector3(0, 0.03, 0.052 * side), Vector3(180 - 9 * side, 0, 0), Vector3(0.4, 0.3, 0.035))
				_put(parent, _tube(0.022, 0.022, 0.39, 6), crust, Vector3(0, 0.18, 0.076 * side), Vector3(0, 0, 90))
				for i in 4:
					_put(parent, _ball(0.022), crust, Vector3(-0.1 + 0.07 * i, 0.1 + 0.035 * (i % 2), 0.085 * side), Vector3.ZERO, Vector3(1, 0.7, 0.4))
			_put(parent, PrismMesh.new(), _matte(Color(0.86, 0.85, 0.8)), Vector3(0, -0.05, 0), Vector3(180, 0, 0), Vector3(0.27, 0.2, 0.15))
			_put(parent, PrismMesh.new(), _matte(Color(0.8, 0.1, 0.1)), Vector3(0, -0.055, 0), Vector3(180, 0, 0), Vector3(0.17, 0.12, 0.156))
			for i in left * 4:
				var stuff: Color = [Color(0.45, 0.2, 0.08), Color(0.3, 0.7, 0.15), Color(0.5, 0.24, 0.1), Color(0.9, 0.15, 0.08), Color(0.5, 0.12, 0.5), Color(0.45, 0.2, 0.08), Color(0.95, 0.92, 0.8)][i % 7]
				_put(parent, _ball(0.05), _matte(stuff, 1), Vector3(-0.15 + 0.06 * (i % 6), 0.18 + 0.035 * (i / 6), 0.03 * (i % 3 - 1)), Vector3(0, i * 40, i * 25), Vector3(1.2, 0.6, 1))
			_put(parent, _tube(0.004, 0.02, 0.12, 5), glow, Vector3(0.08, 0.26, 0.03), Vector3(0, 0, -35))
		"seed":  # a bag of them, and some have not waited
			var cloth := _matte(Color(0.5, 0.4, 0.24), 0)
			_put(parent, _ball(0.13), cloth, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 1.05, 0.9))
			_put(parent, _tube(0.1, 0.06, 0.08), cloth, Vector3(0, 0.15, 0))
			_put(parent, _tube(0.068, 0.068, 0.025), _matte(Color(0.7, 0.2, 0.2)), Vector3(0, 0.115, 0))
			for i in left:
				var out := Vector3(0.045 * (1 if i % 2 else -1), 0.22 + 0.05 * i, 0)
				_put(parent, _tube(0.012, 0.016, 0.14, 5), _matte(Color(0.25, 0.5, 0.18)), out + Vector3(0, -0.05, 0), Vector3(0, 0, 14 if i % 2 == 0 else -14))
				for jaw: float in [-1.0, 1.0]:
					_put(parent, _ball(0.05), glow if jaw > 0.0 else _matte(Color(0.3, 0.6, 0.2)), out + Vector3(0.028 * jaw, 0.04, 0), Vector3(0, 0, -35 * jaw), Vector3(0.5, 1.0, 0.9))
		"trident":  # three points on a pole, and a ribbon
			var bronze := _matte(Color(0.8, 0.52, 0.2))
			_put(parent, _tube(0.017, 0.02, 0.85, 6), _matte(Color(0.36, 0.2, 0.12)), Vector3(0, 0.02, 0))
			_put(parent, _tube(0.018, 0.018, 0.24, 6), bronze, Vector3(0, 0.45, 0), Vector3(0, 0, 90))
			for i in 3:
				var x := (i - 1) * 0.11
				var long := 0.3 if i == 1 else 0.22
				_put(parent, _tube(0.012, 0.018, long, 5), bronze, Vector3(x, 0.45 + long / 2.0, 0))
				_put(parent, _tube(0.0, 0.034, 0.09, 4), glow, Vector3(x, 0.48 + long, 0))
			for i in 2:
				_put(parent, BoxMesh.new(), _matte(Color(0.6, 0.06, 0.1)), Vector3(0.05 + 0.02 * i, 0.32 - 0.05 * i, 0.02), Vector3(0, 0, -30 - 25 * i), Vector3(0.05, 0.17, 0.012))
		"moonstone":  # a lump of moon, craters and all
			_put(parent, _ball(0.15), glow, Vector3(0, 0.05, 0), Vector3(0, 0, 20), Vector3(1, 0.85, 0.95))
			for spot: Vector3 in [Vector3(0.08, 0.12, 0.1), Vector3(-0.1, 0.05, 0.1), Vector3(0.1, 0.02, -0.1), Vector3(-0.06, 0.13, -0.09), Vector3(0.0, -0.03, 0.13)]:
				_put(parent, _ball(0.036), _matte(Color(0.45, 0.5, 0.62)), spot)


## Three studs up the outside of a boot; they go dark one by one.
static func boot_runes(parent: Node3D, left: int, where: Vector3, out: float, side: float) -> void:
	for i in DATA.boots.uses:
		var ink: Material = Effects.glow(DATA.boots.color) if i < left else _matte(Color(0.06, 0.07, 0.08))
		_put(parent, BoxMesh.new(), ink, where + Vector3(side * out, (i - (DATA.boots.uses - 1) / 2.0) * out * 0.65, 0), Vector3(45, 0, 0), Vector3.ONE * out * 0.36)


## Scratched and scuffed, like everything else that has been carried around; kind as in hide.gdshader.
static func _matte(color: Color, kind := 2) -> ShaderMaterial:
	var m: ShaderMaterial = Outfits._hide(color, 0.8, kind)
	m.set_shader_parameter("lit", 0.3)  # a touch, so it can be seen in the dark
	return m


## Coloured glass; you see what is in it.
static func _glass(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color, 0.3)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.15
	m.rim_enabled = true
	m.emission_enabled = true
	m.emission = color * 0.15
	return m


static func _tube(top: float, bottom: float, height: float, sides := 8) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


static func _ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	return mesh


static func _put(parent: Node3D, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)
