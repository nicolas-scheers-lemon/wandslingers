class_name Spells
## Every spell in the game: balance numbers, colours and the shape that casts it.
## Drawing a spell loads it into the wand and a click casts it, except defences: those go off at once.
## Shapes use screen coordinates, so y points DOWN.

## "speed" marks projectiles, which all burst where they land, hurting mages within "splash" metres; "zone" marks spells that stay in the arena (see zone.gd).
const DATA := {
	"spark": {"name": "Magic Bolt", "slot": "Attack", "mana": 10.0,
		"damage": 10.0, "speed": 27.0, "splash": 1.5, "color": Color(0.8, 0.65, 1.0),
		"about": "A quick bolt from your fingertips. It hits for {damage} and needs no wand."},
	"leap": {"name": "Frog Leap", "slot": "Utility", "mana": 20.0,
		"lift": 10.0, "damage": 10.0, "splash": 2.5, "stomp": 18.0, "bounce": 8.0, "color": Color(0.6, 0.95, 0.4),
		"about": "Spring high into the air. The ground shakes where you land, for up to {damage} damage. Land on a head for {stomp}, and bounce on. Leap again in mid-air to land harder."},
	# Fire wand
	"fireball": {"name": "Fireball", "slot": "Attack", "mana": 25.0,
		"damage": 26.0, "speed": 22.0, "splash": 3.0, "color": Color(1.0, 0.42, 0.1),
		"about": "A ball of fire that hits for {damage}. It has the widest blast of all, melts ice walls and burns up a Snapjaw."},
	"fire_ring": {"name": "Ring of Fire", "slot": "Defence", "mana": 35.0, "zone": true,
		"damage": 12.0, "radius": 3.0, "duration": 5.0, "color": Color(1.0, 0.55, 0.15),
		"about": "Flames circle the spot where you stand for {duration} seconds. They burn up shots flying in, and anyone else inside takes {damage} damage a second."},
	"hotfoot": {"name": "Hotfoot", "slot": "Utility", "mana": 25.0,
		"boost": 1.3, "duration": 4.0, "damage": 10.0, "radius": 0.85, "lasts": 3.5, "color": Color(1.0, 0.5, 0.12),
		"about": "Your feet catch fire. For {duration} seconds you run faster and leave burning footprints, which do {damage} damage a second to anyone who follows you."},
	# Ice wand
	"ice": {"name": "Ice Shard", "slot": "Attack", "mana": 18.0,
		"damage": 14.0, "speed": 34.0, "splash": 2.0, "slow": 2.5, "color": Color(0.45, 0.85, 1.0),
		"about": "A fast splinter that hits for {damage} and halves your rival's speed for {slow} seconds. A Shield keeps the chill out."},
	"ice_wall": {"name": "Ice Wall", "slot": "Defence", "mana": 30.0, "zone": true,
		"size": Vector3(4.6, 2.6, 0.7), "ahead": 2.6, "duration": 5.0, "damage": 16.0, "frost": 6.0, "slow": 1.5, "color": Color(0.6, 0.88, 1.0),
		"about": "A wall of ice that stops shots for {duration} seconds. Rivals it comes up under take {damage} damage, and {frost} a second for touching it."},
	"skate": {"name": "Skate", "slot": "Utility", "mana": 20.0,
		"boost": 1.6, "duration": 3.5, "color": Color(0.7, 0.95, 1.0),
		"about": "Glide much faster for {duration} seconds. It also shakes off a chill."},
	# Zap wand
	"lightning": {"name": "Lightning", "slot": "Attack", "mana": 35.0,
		"damage": 22.0, "range": 45.0, "color": Color(1.0, 0.92, 0.35),
		"about": "Strikes the moment you click, for {damage} damage. It cannot be dodged or sent back, only blocked by something solid."},
	"shield": {"name": "Shield", "slot": "Defence", "mana": 30.0,
		"absorb": 20.0, "duration": 4.0, "color": Color(0.4, 0.6, 1.0),
		"about": "A bubble that soaks up {absorb} damage. It pops after {duration} seconds."},
	"blink": {"name": "Blink", "slot": "Utility", "mana": 15.0,
		"distance": 20.0, "color": Color(0.85, 0.45, 1.0),
		"about": "Vanish, and appear where you are looking, up to {distance} metres away. Aim at a roof or the top of a wall to land on it. A ring shows the spot."},
	# Earth wand. "gravity" makes a shot arc, "knock" shoves whoever it hits.
	"boulder": {"name": "Boulder", "slot": "Attack", "mana": 30.0,
		"damage": 30.0, "speed": 17.0, "splash": 2.8, "gravity": 14.0, "size": 0.5, "knock": 8.0, "color": Color(0.75, 0.55, 0.35),
		"about": "A heavy rock thrown in an arc, over walls and wagons. It hits for {damage} and shoves your rival back."},
	"stone_skin": {"name": "Stone Skin", "slot": "Defence", "mana": 30.0,
		"duration": 5.0, "color": Color(0.7, 0.65, 0.55),
		"about": "Rocks circle you for {duration} seconds. You take half the damage and nothing can shove you."},
	"quake": {"name": "Quake", "slot": "Utility", "mana": 25.0,
		"damage": 8.0, "radius": 7.5, "slow": 1.5, "color": Color(0.8, 0.6, 0.3),
		"about": "Shakes the ground {radius} metres around you. It does {damage} damage, slows, and throws people off their feet. Jump to avoid it."},
	# Wind wand
	"air_slash": {"name": "Air Slash", "slot": "Attack", "mana": 20.0,
		"damage": 13.0, "speed": 30.0, "splash": 2.0, "size": 0.5, "knock": 15.0, "skims": true, "color": Color(0.7, 1.0, 0.85),
		"about": "A blade of wind that skims over the ground, hits for {damage} and throws your rival far back."},
	"rune_shield": {"name": "Rune Shield", "slot": "Defence", "mana": 30.0,
		"duration": 3.0, "color": Color(0.45, 0.95, 0.85),
		"about": "Runes circle you for {duration} seconds and send shots back, for as much mana as they cost to cast. Out of mana? It breaks. It does not stop lightning or quakes."},
	"whirlwind": {"name": "Whirlwind", "slot": "Utility", "mana": 25.0,
		"duration": 4.0, "jump": 11.5, "reach": 2.5, "knock": 11.0, "color": Color(0.85, 1.0, 0.95),
		"about": "Wind carries you for {duration} seconds. You jump three times as high, float down slowly, and blow away anyone who comes close."},
	# Shadow wand. "homing" is how sharply a shot turns, in radians per second.
	"soul_drain": {"name": "Haunt", "slot": "Attack", "mana": 28.0,
		"damage": 18.0, "speed": 12.0, "splash": 2.0, "homing": 1.6, "life": 4.5, "color": Color(0.6, 0.2, 1.0),
		"about": "A slow ghost that bends towards your rival. It hits for {damage}."},
	"cloak": {"name": "Shade Cloak", "slot": "Defence", "mana": 35.0,
		"duration": 4.0, "color": Color(0.45, 0.25, 0.7),
		"about": "Fade from sight for {duration} seconds. Casting a spell or getting hurt gives you away. So do your footsteps."},
	"swap": {"name": "Trade Places", "slot": "Utility", "mana": 30.0,
		"color": Color(0.8, 0.3, 0.9),
		"about": "You and your rival trade places in a blink, however far apart you are."},
	# Bramble wand. "creeps" sends a shot along the ground; "leech" is the part of the harm that becomes your health.
	"bloodthorn": {"name": "Bloodthorn", "slot": "Attack", "mana": 28.0,
		"damage": 16.0, "speed": 15.0, "splash": 1.6, "size": 0.5, "life": 1.6, "creeps": true, "leech": 0.5, "color": Color(0.95, 0.2, 0.35),
		"about": "Thorns burst from the ground in a straight row. They hit for {damage}, and half of what they take becomes your health. Step aside or jump over them."},
	"briar": {"name": "Briar Coat", "slot": "Defence", "mana": 30.0,
		"duration": 5.0, "share": 0.33, "color": Color(0.45, 0.75, 0.25),
		"about": "Brambles wrap around you for {duration} seconds. They turn a third of every hit back on whoever dealt it."},
	"snapjaw": {"name": "Snapjaw", "slot": "Utility", "mana": 25.0, "zone": true,
		"damage": 6.0, "reach": 12.0, "radius": 1.0, "wakes": 0.6, "hold": 1.2, "duration": 20.0, "color": Color(1.0, 0.45, 0.6),
		"about": "Plants a hungry flower where you aim, up to {reach} metres away. It bites the first rival to step on it for {damage}, and holds them for {hold} seconds. Any attack kills it and frees them. You can have one at a time."},
}

## Drawings at least this accurate are critical casts, multiplied by CRITICAL_BONUS.
const CRITICAL_ACCURACY := 0.75
const CRITICAL_BONUS := 1.5


## What the spellbook says, with the numbers filled in from the data above.
static func about(spell: String) -> String:
	var numbers := {}
	for key: String in DATA[spell]:
		if DATA[spell][key] is float:
			numbers[key] = String.num(DATA[spell][key], 1).trim_suffix(".0")
	return DATA[spell].about.format(numbers)


static func is_instant(spell: String) -> bool:
	return DATA[spell].slot == "Defence"


static func is_critical(accuracy: float) -> bool:
	return accuracy >= CRITICAL_ACCURACY


## Multiplier for damage, shielding and how long things last.
static func power(accuracy: float) -> float:
	return lerpf(0.8, 1.25, accuracy) * (CRITICAL_BONUS if is_critical(accuracy) else 1.0)


static func blink_distance(accuracy: float) -> float:
	return DATA.blink.distance * (CRITICAL_BONUS if is_critical(accuracy) else 1.0)


static func shape_points(id: String) -> PackedVector2Array:
	match id:
		"spark":
			return PackedVector2Array([Vector2(0, 0.75), Vector2(1, 0.25)])
		"boulder":
			return PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1), Vector2(0, 0)])
		"ice_wall":
			return PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)])
		"fireball":
			return PackedVector2Array([Vector2(0.5, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0.5, 0)])
		"ice":
			return PackedVector2Array([Vector2(0, 0), Vector2(0.5, 1), Vector2(1, 0)])
		"lightning":
			return PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
		"quake":
			return PackedVector2Array([Vector2(0, 1), Vector2(0.25, 0), Vector2(0.5, 0.75), Vector2(0.75, 0), Vector2(1, 1)])
		"bloodthorn":
			return PackedVector2Array([Vector2(0, 0), Vector2(0.25, 1), Vector2(0.5, 0.2), Vector2(0.75, 1), Vector2(1, 0)])
		"air_slash":
			return PackedVector2Array([Vector2(0, 0), Vector2(1, 0.5), Vector2(0, 1)])
		"swap":
			return PackedVector2Array([Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(0, 0)])
		"blink", "whirlwind", "leap":
			return PackedVector2Array([Vector2(0, 1), Vector2(0.5, 0), Vector2(1, 1)])
	var pts := PackedVector2Array()
	if id == "skate":  # a wave: up, then down
		for i in 33:
			pts.append(Vector2(i / 32.0, 0.5 - 0.3 * sin(TAU * i / 32.0)))
		return pts
	if id == "snapjaw":  # a stalk that loops over itself at the top
		for i in 33:
			var t := i / 16.0 - 1.0
			pts.append(Vector2(0.5 + t * (t * t - 0.72) / 0.56, t * t))
		return pts
	if id == "soul_drain":
		return s_points(240.0, 240.0, 0.5)
	for i in 49:
		var a := TAU * i / 48.0
		if is_circle(id):
			pts.append(Vector2(0.5 + 0.5 * sin(a), 0.5 - 0.5 * cos(a)))
		else:
			pts.append(Vector2(0.5 + 0.5 * sin(a), 0.5 + 0.25 * sin(2.0 * a)))
	return pts


static func is_circle(id: String) -> bool:
	return id in ["fire_ring", "shield", "stone_skin", "rune_shield", "cloak", "briar"]


## An S: over the top to the left, then round the bottom to the right. How far each bend curls, in degrees, and where they meet.
static func s_points(top: float, bottom: float, middle: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 25:
		var a := deg_to_rad(lerpf(top - 270.0, -270.0, i / 24.0))
		pts.append(Vector2(0.5 + 0.4 * cos(a), middle * (0.5 + 0.5 * sin(a))))
	for i in range(1, 25):
		var a := deg_to_rad(lerpf(-90.0, bottom - 90.0, i / 24.0))
		pts.append(Vector2(0.5 + 0.4 * cos(a), lerpf(middle, 1.0, 0.5 + 0.5 * sin(a))))
	return pts
