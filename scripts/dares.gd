class_name Dares
## What the owl in the tower brings: one dare a day, the same for everyone. Whoever does it gets coins from the owl.

const PAYS := 25
## What has to happen, how often, and what the letter says.
const ALL: Array[Array] = [
	["bare", 1, "Win a duel with no wand in your hands. Good luck."],
	["unhurt", 1, "Win a round without a scratch on you."],
	["close", 1, "Win a round while you are nearly dead."],
	["slap", 5, "Slap somebody. Five times. They know why."],
	["perfect", 8, "Draw eight spells so well that they crackle."],
	["night", 1, "Ring the bell at night and live to see the third wave."],
	["bath", 1, "Take a bath with the monkeys."],
	["boot", 2, "The sea has my boots. Both of them. Fish them up."],
	["snail", 1, "Win some money on a snail."],
	["serpent", 1, "Something in the sea bit my cousin. Bite it back."],
	["dishes", 3, "Three clean plates. The barkeep is crying."],
	["glide", 2, "Fly with my big brother. Twice. He is lonely."],
]


static func today() -> Array:
	return ALL[Profile.today() % ALL.size()]


## The key says something happened. True when it finishes today's dare.
static func did(profile: Profile, what: String) -> bool:
	var dare := today()
	if dare[0] != what:
		return false
	return profile.dare_step(dare[1])
