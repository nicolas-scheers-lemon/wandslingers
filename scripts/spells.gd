class_name Spells
## Every spell in the game: balance numbers, colours and the shape that casts it.
## Drawing a spell loads it into the wand and a click casts it, except defences: those go off at once.
## Shapes use screen coordinates, so y points DOWN.

## "speed" marks projectiles; "zone" marks spells that stay in the arena (see zone.gd).
const DATA := {
	"spark": {"name": "Magic Bolt", "slot": "Attack", "mana": 10.0,
		"damage": 10.0, "speed": 27.0, "color": Color(0.8, 0.65, 1.0)},
	# Fire wand
	"fireball": {"name": "Fireball", "slot": "Attack", "mana": 25.0,
		"damage": 26.0, "speed": 22.0, "splash": 3.0, "color": Color(1.0, 0.42, 0.1)},
	"fire_ring": {"name": "Ring of Fire", "slot": "Defence", "mana": 35.0, "zone": true,
		"damage": 12.0, "radius": 3.0, "duration": 5.0, "color": Color(1.0, 0.55, 0.15)},
	"heal": {"name": "Rekindle", "slot": "Utility", "mana": 35.0,
		"amount": 25.0, "color": Color(0.4, 1.0, 0.5)},
	# Ice wand
	"ice": {"name": "Ice Shard", "slot": "Attack", "mana": 18.0,
		"damage": 14.0, "speed": 34.0, "slow": 2.5, "color": Color(0.45, 0.85, 1.0)},
	"ice_wall": {"name": "Ice Wall", "slot": "Defence", "mana": 30.0, "zone": true,
		"size": Vector3(4.6, 2.6, 0.7), "ahead": 2.6, "duration": 5.0, "color": Color(0.6, 0.88, 1.0)},
	"skate": {"name": "Skate", "slot": "Utility", "mana": 20.0,
		"boost": 1.6, "duration": 3.5, "color": Color(0.7, 0.95, 1.0)},
	# Zap wand
	"lightning": {"name": "Lightning", "slot": "Attack", "mana": 35.0,
		"damage": 22.0, "range": 45.0, "color": Color(1.0, 0.92, 0.35)},
	"shield": {"name": "Shield", "slot": "Defence", "mana": 30.0,
		"absorb": 40.0, "duration": 4.0, "color": Color(0.4, 0.6, 1.0)},
	"blink": {"name": "Blink", "slot": "Utility", "mana": 15.0,
		"distance": 8.0, "color": Color(0.85, 0.45, 1.0)},
	# Earth wand. "gravity" makes a shot arc, "knock" shoves whoever it hits.
	"boulder": {"name": "Boulder", "slot": "Attack", "mana": 30.0,
		"damage": 30.0, "speed": 17.0, "gravity": 14.0, "size": 0.5, "knock": 8.0, "color": Color(0.75, 0.55, 0.35)},
	"stone_skin": {"name": "Stone Skin", "slot": "Defence", "mana": 30.0,
		"duration": 5.0, "color": Color(0.7, 0.65, 0.55)},
	"quake": {"name": "Quake", "slot": "Utility", "mana": 25.0,
		"damage": 8.0, "radius": 7.5, "slow": 1.5, "color": Color(0.8, 0.6, 0.3)},
	# Wind wand
	"air_slash": {"name": "Air Slash", "slot": "Attack", "mana": 20.0,
		"damage": 13.0, "speed": 30.0, "size": 0.5, "knock": 15.0, "color": Color(0.7, 1.0, 0.85)},
	"whirlwind": {"name": "Whirlwind", "slot": "Defence", "mana": 30.0,
		"duration": 3.0, "color": Color(0.7, 1.0, 0.85)},
	"updraft": {"name": "Updraft", "slot": "Utility", "mana": 15.0,
		"lift": 11.0, "glide": 3.0, "color": Color(0.85, 1.0, 0.95)},
	# Shadow wand. "homing" is how sharply a shot turns, in radians per second.
	"soul_drain": {"name": "Soul Drain", "slot": "Attack", "mana": 28.0,
		"damage": 18.0, "speed": 12.0, "homing": 1.6, "life": 4.5, "leech": 0.5, "color": Color(0.6, 0.2, 1.0)},
	"cloak": {"name": "Shade Cloak", "slot": "Defence", "mana": 35.0,
		"duration": 4.0, "color": Color(0.45, 0.25, 0.7)},
	"swap": {"name": "Trade Places", "slot": "Utility", "mana": 30.0,
		"color": Color(0.8, 0.3, 0.9)},
}

## Drawings at least this accurate are critical casts, multiplied by CRITICAL_BONUS.
const CRITICAL_ACCURACY := 0.75
const CRITICAL_BONUS := 1.5


static func is_instant(spell: String) -> bool:
	return DATA[spell].slot == "Defence"


static func is_critical(accuracy: float) -> bool:
	return accuracy >= CRITICAL_ACCURACY


## Multiplier for damage, healing and shielding.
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
		"air_slash":
			return PackedVector2Array([Vector2(0, 0), Vector2(1, 0.5), Vector2(0, 1)])
		"swap":
			return PackedVector2Array([Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(0, 0)])
		"blink", "updraft":
			return PackedVector2Array([Vector2(0, 1), Vector2(0.5, 0), Vector2(1, 1)])
	var pts := PackedVector2Array()
	if id == "skate":  # a wave: up, then down
		for i in 33:
			pts.append(Vector2(i / 32.0, 0.5 - 0.3 * sin(TAU * i / 32.0)))
		return pts
	if id == "soul_drain":  # an S: over the top to the left, then round the bottom to the right
		for i in 25:
			var a := deg_to_rad(lerpf(-30.0, -270.0, i / 24.0))
			pts.append(Vector2(0.5 + 0.4 * cos(a), 0.25 + 0.25 * sin(a)))
		for i in range(1, 25):
			var a := deg_to_rad(lerpf(-90.0, 150.0, i / 24.0))
			pts.append(Vector2(0.5 + 0.4 * cos(a), 0.75 + 0.25 * sin(a)))
		return pts
	for i in 49:
		var a := TAU * i / 48.0
		if id != "heal":  # every other round shape is a circle
			pts.append(Vector2(0.5 + 0.5 * sin(a), 0.5 - 0.5 * cos(a)))
		else:
			pts.append(Vector2(0.5 + 0.5 * sin(a), 0.5 + 0.25 * sin(2.0 * a)))
	return pts
