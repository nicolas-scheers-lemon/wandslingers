# Wandslingers

A 3D third-person duel between goofy mages who cast by drawing their spells.

![A fox throws a fireball at a wolf, across the street from a kebab shop](docs/duel.jpg)

## Just want to play?

Download the newest version from [Releases](../../releases/latest):

- **Windows:** `Wandslingers-Windows.zip`. Unzip it and open `Wandslingers.exe`. If Windows warns you, choose
  **More info**, then **Run anyway**.
- **Mac:** `Wandslingers-Mac.zip`. Unzip it and open Wandslingers. macOS blocks it the first time: go to
  **System Settings > Privacy & Security** and choose **Open Anyway**.

GitHub makes both again after every push to `main`, in about five minutes. You can follow it under **Actions**.

## What it looks like

| | |
| :---: | :---: |
| ![The hall of the lair, with the cauldron and the duel portal](docs/lair.jpg)<br>Your lair, where every trip starts | ![Fire and ice meet in the snow, under the northern lights](docs/rimehold.jpg)<br>A duel in Rimehold |
| ![A square in the sky with cherry trees, high above a city at night](docs/road.jpg)<br>The Monkey Road, different every time | ![A skeleton as big as a building leans over a crossing in Shibuya](docs/skeleton.jpg)<br>Somebody who lives along it |
| ![Liar's dice against a goat and a wolf](docs/tavern.jpg)<br>Liar's dice in the tavern | ![A sea serpent rises above a mage on a rock](docs/sea.jpg)<br>What lives in the sea |
| ![A mage looks up at the telescope and the small worlds that hang above it](docs/observatory.jpg)<br>The observatory: pick a world for the duel | ![The face of a fox, with a tunnel of light in its eyes](docs/voyage.jpg)<br>On the way there |

## Working on the game

1. Install [Godot 4.8](https://godotengine.org/download) (the standard version, not .NET). Use the same version on both computers.
2. Clone this repository.
3. In Godot's project list, choose **Import** and pick `project.godot`. The first time takes a moment.
4. Press **F5** to play.

## Playing

| Key | What it does |
| --- | --- |
| WASD (by position), Space | Move, jump |
| Hold left mouse and draw | Prepare a spell; defences go off at once |
| Click | Fire the prepared spell, or slap whoever is in front of you when none is ready |
| Q or mouse wheel, 1 / 2 | Switch wands |
| Right mouse button | Use the item in your other hand; walk over one to pick it up, E trades it |
| Space in the air | Jump again, while you wear rune boots |
| Right mouse button with a tome | Open it, then draw the runes over it; when they are done, click to let the spell go |
| E | Buy, pick up, use |
| T | Write in the air: everyone sees each letter as you type it. Enter leaves the words hanging, Esc wipes them out |
| F | Make a training dummy fight back |
| R / B | Rematch / go home after a duel, or walk through one of the portals that open |
| Esc | Pause and volume |

Earn coins from duels, the cauldron, the garden behind the house and pots, and spend them on wands and clothes.
Coins and purchases are saved on your own computer, not in this repository.

**What you see:** a mage's clothes burn away from the hem up as they lose health. The blue drops beside you are your
mana, and hide when it is full. Two rounds win a duel, and the eyes of a mage who has won one glow. The shapes your wand knows are on the right, and the one that is ready to fire glows.

**The Witching Hour:** after 90 seconds without anyone falling, the moon goes red and a bell tolls. Ten seconds later something comes that you cannot
kill, only shove back. It goes after whoever has done the least harm, and for a few seconds after whoever was just hit.
Every arena has its own: your own shadow in Moon Ring, a wolf in Witchwood, a dead gunslinger in High Moon, a frozen professor in Rimehold, the
club's bouncer in Hexenkiez and a lion in the Spellosseum. Each has one trick, and each trick can be dodged. Keep running for more than five seconds and it throws something at where you are going. To meet it sooner, start with `-- --arena=4 --hunt-after=5`.

**The Night Shift:** guard the cauldron together, with one to four mages. Ring the bell in the garden with everyone beside it. Pests come out of the
forest in five waves: imps steal your coins, armoured pumpkins mostly shrug off a hit until their plates fall off, but not a blast (a fireball, a quake, a frog jump), and ghosts can only be hit while they attack.
The fifth wave brings one of the hunters, and this one can be killed. In between, a cart sells wands for the night, a healing brew and Snapjaw seeds; ring the bell there to go on sooner.
If you fall you become a ghost: you and a friend beside you both draw the rune over your head to bring you back. If nobody is left standing, the cauldron pays for it. Fire on a friend's
whirlwind sets it alight, and lightning leaps between chilled pests. To start right away: `-- --night`, or `-- --night=5` for the boss. To meet all six bosses one after the other: `-- --bosses`, or `-- --bosses=wolf` to begin with that one
(bouncer, gunslinger, shade, wraith, lion). On a Mac, `bosses.command` lets you pick one from a list.

**The Monkey Road:** climb a road in the sky, alone or with up to four, through the red gate between the well and the bench in the garden (stand by it together, then E). It is a different road every time and
goes back and forth between old Japan and Shibuya. Beat what lives on a square and the next stretch comes up out of the mist. Falling costs a little health and puts you back. Hot springs full of snow monkeys heal you and
are where you wake when all of you are down; whoever fell on the way gets up when a friend reaches one, or a boss is beaten. Three bosses, the last of them at the top. On the path of a thousand torii (there really are a thousand) the foxes send their fires down at you: hop over them, or step aside. Other stretches go over the roofs of a running train, up steam vents under a paper umbrella (they take turns, sway, or have crows and parcel drones in between, which fold your umbrella; if the steam stops you land in the hot spring below and wait for the next puff), up a pachinko machine while the balls come down, or up a waterfall on the backs of leaping carp. The bosses draw on the floor: get off whatever fills up, and jump over what runs at you. The daruma can only be hurt while it lies on its back, and gets up angrier each time. The skeleton at the top has two loose hands: break both, and only then can you hurt the skull, which tears itself off its neck and comes to bite. To start right away: `-- --climb`,
`-- --climb=2` or `=3` for a later stage, `-- --climb=oni` (or `cat`, `daruma`, `fox`, `gasha`) for a boss, `-- --climb=torii` for the gates (or `steps`, `vanish`, `movers`, `ring`, `beam`, `drums`, `tower`, `scaffold`, `train`, `updraft`, `pachinko`, `koi`).

**The tavern:** follow the crooked lanterns through the forest, or your ears. Blackjack against a mole (click for coins, wave your wand to be dealt in; then click for a card and wave to stop), liar's dice against friends or the regulars
(W/S and A/D choose how many and which, click says it, a wave says "liar"), chickens that know one spell each, and a snail race, where you can throw drinks from the bar. All for coins you earn in the game.
The house has 100 coins a day to lose; the pile on the bar is what is left of it. Broke? There are always dishes to wash.

**The observatory:** the crooked tower beside the garden. Each arena hangs in front of the telescope as a small world, and clicking on one points the duel portal there. The owl downstairs has one dare a day, for 25 coins. The big owl on the balcony flies you down.

**The sea:** follow the fish on the signposts through the forest, walk through the whale and up the white path to the fire, then down the ledges. To get back up, stand on the hole in the beach that breathes. Fish from the jetty (click to throw, click again when the float goes under), or take the rowing boat out to the rock, where something lives. Nobody dies there: you wash up on the beach.

To go straight to any of these: `-- --visit=tavern` (or `teacher`, `cards`, `dice`, `pit`, `snails`, `sink`, `tower`, `loft`, `cliffs`, `beach`, `jetty`, `skerry`).

**Talking:** press T and write in the air. The letters appear over your head as you type them, on every screen; to friends who cannot see you, the words come to them.

**Playing each other:** one of you lights the bowl on the rune altar (E, and E again to put it out).
With Steam open on both computers, your Steam friends who have the game running see your name on their own rune stone. They press E there,
pick you with the arrow keys and press Enter, and appear on the altar in your lair. Until Wandslingers has its own place on Steam, it shows up there as
"Spacewar", Valve's test game. Without Steam, use addresses (Tab turns the stone over): your stone shows yours, and the other writes it on theirs. Up to four mages fit. Stand in the same portal together to go there together; the last
one standing wins the round, and afterwards you all come back to the same lair. Whoever arrives during a duel waits at the door until then. On the Night Shift and the Monkey Road a friend can step in halfway, beside the cauldron or at your last hot spring; only during a boss fight do they wait. A visitor goes home by putting out the bowl. Steam works from anywhere. Addresses work on the same network; from different houses, forward
UDP port 7777 on the host's router. You both need the same version of the game, so pull first; if they differ, a letter tells you.

## Where things are

| File | What to change there |
| --- | --- |
| `scripts/spells.gd` | Spell damage, mana, colours and shapes |
| `scripts/wands.gd` | Which spells each wand has, and its look |
| `scripts/outfits.gd` | Hats, capes, robes, extras and their prices |
| `scripts/profile.gd` | Wand prices and what gets saved |
| `scripts/mage_lights.gd`, `scripts/wooden_tag.gd`, `scripts/friend_slate.gd` | Mana, the tags on things, and the rune stone for finding friends |
| `scripts/steam_door.gd` | Finding friends through Steam, with the GodotSteam plug-in in `addons/godotsteam` |
| `scripts/pose_trail.gd` | Smooth movement of other players over the internet |
| `scripts/items.gd`, `scripts/item_rules.gd` | Items you find: numbers and looks, and what they do |
| `scripts/main.gd` | Visiting friends, matches, online play and spell effects (the host decides hits) |
| `scripts/player.gd`, `scripts/mage_model.gd` | Movement and drawing; the mage's body and animation |
| `scripts/lair.gd`, `scripts/lair_keeper.gd`, `scripts/spellbook.gd` | The lair, what happens in it, and the book in the reading room |
| `scripts/lair_grounds.gd`, `scripts/garden.gd` | The garden behind the house, and what grows, runs and purrs there |
| `scripts/lair_tavern.gd`, `scripts/taproom.gd`, `scripts/table_*.gd`, `scripts/hen_*.gd`, `scripts/snail_*.gd`, `scripts/dish_sink.gd` | The tavern and everything you can bet on there |
| `scripts/lair_tower.gd`, `scripts/observatory.gd`, `scripts/dares.gd` | The observatory: telescope, owls and the dare of the day |
| `scripts/lair_shore.gd`, `scripts/shore_life.gd` | The way to the sea, what lies on the beach, and the sheep, gulls and crabs |
| `scripts/lair_cliffs.gd`, `scripts/seaside.gd`, `scripts/serpent_look.gd`, `scripts/fishing.gd` | The cliffs, the beach, and what lives in the sea |
| `scripts/teacher.gd`, `scripts/tortoise_look.gd` | The tortoise in the hall who teaches you to draw. `-- --first-time` shows the game as a new player sees it, without touching your own things |
| `scripts/edition.gd`, `tools/stamp.gd` | Which version of the game this is, so two different ones do not play together |
| `scripts/lair_place.gd`, `scripts/game_table.gd` | What all of those have in common: the host decides, everyone sees it |
| `scripts/voyage.gd`, `shaders/odyssey.gdshaderinc` | The three seconds between worlds, and your face in them |
| `scripts/trophies.gd` | What stands over the fire in the hall for each arena you have won in, each night you lasted and each climb to the top |
| `scripts/animals.gd` | The animals a mage can be; the mirror at the tailor's changes yours |
| `scripts/thrift.gd` | Leaves out what is too small or too far off to see, in every arena |
| `scripts/picture.gd` | Draws the world small and blows it up at the end, which is what makes the game fast |
| `scripts/spell_looks.gd`, `scripts/plants.gd` | What each spell looks like in flight and where it lands |
| `scripts/hunt.gd`, `scripts/hunter*.gd` | The Witching Hour: what hunts you when a duel takes too long, and what it looks like |
| `scripts/night_shift.gd`, `scripts/pest*.gd`, `scripts/night_garden.gd` | The Night Shift: the waves, what comes in them, and the garden you guard |
| `scripts/monkey_route.gd`, `scripts/climb.gd`, `scripts/monkey_road.gd` | The Monkey Road: where it goes, its rules, and how it looks |
| `scripts/yokai*.gd`, `scripts/snow_monkey.gd` | What lives along that road, and who only bathes there |
| `scripts/floor_marks.gd` | What the bosses of that road draw on the floor |
| `scripts/air_talk.gd`, `scripts/air_ink.gd` | Words you write in the air |
| `scripts/footprints.gd` | The burning footsteps of Hotfoot |
| `shaders/lens.gdshader` | The camera: a round lens and worn tape; both have a slider in the pause menu |
| `shaders/hide.gdshader` | Worn fur, skin, shell and leather; `cloth.gdshader` does the same for robes and capes |
| `scripts/lair_forest.gd`, `scripts/woodland.gd` | The forest behind the garden, and what bounces, stares and leads you astray there |
| `scripts/arena.gd`, `scripts/witchwood.gd`, `scripts/high_moon.gd`, `scripts/rimehold.gd`, `scripts/hexenkiez.gd`, `scripts/spellosseum.gd` | The arenas |
| `tools/make_audio.py` | Makes every sound: `python3 tools/make_audio.py coin portal` |
| `tools/make_techno.py` | Makes the music for Hexenkiez, which needs a proper synthesiser |

## Working together

- Pull before you start, and push when something works.
- For bigger things, make a branch and open a pull request.
- Two people editing the same `.tscn` scene at once is hard to merge, so agree who does it.
- Commit the `.uid` and `.import` files Godot makes next to scripts and sounds.

## Tests

Run these in this folder. Each prints PASS or FAIL lines, and none of them touch your save.

```
godot --headless --path . --import
godot --headless --path . -s tests/test_lair.gd
godot --headless --path . -s tests/test_steam_door.gd
godot --headless --path . -s tests/test_pose_trail.gd
```

The other `tests/test_*.gd` files work the same way. The online test needs two terminals:

```
godot --headless --path . -s tests/net_match.gd -- role=host
godot --headless --path . -s tests/net_match.gd -- role=join
```
