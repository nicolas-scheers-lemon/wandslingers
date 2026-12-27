# Wandslingers

A 3D third-person duel between goofy mages who cast by drawing their spells.

## Just want to play?

Download the newest version from [Releases](../../releases/latest):

- **Windows:** `Wandslingers-Windows.zip`. Unzip it and open `Wandslingers.exe`. If Windows warns you, choose
  **More info**, then **Run anyway**.
- **Mac:** `Wandslingers-Mac.zip`. Unzip it and open Wandslingers. macOS blocks it the first time: go to
  **System Settings > Privacy & Security** and choose **Open Anyway**.

GitHub makes both again after every push to `main`, in about five minutes. You can follow it under **Actions**.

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
| T | Make a training dummy fight back |
| R / B | Rematch / go home after a duel, or walk through one of the portals that open |
| Esc | Pause and volume |

Earn coins from duels, the cauldron, the garden behind the house and pots, and spend them on wands and clothes.
Coins and purchases are saved on your own computer, not in this repository.

**What you see:** a mage's clothes burn away from the hem up as they lose health. The blue drops beside you are your
mana, and hide when it is full. Two rounds win a duel, and the eyes of a mage who has won one glow. The shapes your wand knows are on the right, and the one that is ready to fire glows.

**Playing each other:** one of you lights the bowl on the rune altar (E, and E again to put it out).
With Steam open on both computers, your Steam friends who have the game running see your name on their own rune stone. They press E there,
pick you with the arrow keys and press Enter, and appear on the altar in your lair. Until Wandslingers has its own place on Steam, it shows up there as
"Spacewar", Valve's test game. Without Steam, use addresses (Tab turns the stone over): your stone shows yours, and the other writes it on theirs. Up to four mages fit. Stand in the same portal together to go there together; the last
one standing wins the round, and afterwards you all come back to the same lair. Whoever arrives during a duel waits at the door until then. A visitor goes home by putting out the bowl. Steam works from anywhere. Addresses work on the same network; from different houses, forward
UDP port 7777 on the host's router. You both need the same version of the game, so pull first.

## Where things are

| File | What to change there |
| --- | --- |
| `scripts/spells.gd` | Spell damage, mana, colours and shapes |
| `scripts/wands.gd` | Which spells each wand has, and its look |
| `scripts/outfits.gd` | Hats, capes, robes, extras and their prices |
| `scripts/profile.gd` | Wand prices and what gets saved |
| `scripts/mage_lights.gd`, `scripts/wooden_tag.gd`, `scripts/friend_slate.gd` | Mana, the tags on things, and the rune stone for finding friends |
| `scripts/steam_door.gd` | Finding friends through Steam, with the GodotSteam plug-in in `addons/godotsteam` |
| `scripts/items.gd`, `scripts/item_rules.gd` | Items you find: numbers and looks, and what they do |
| `scripts/main.gd` | Visiting friends, matches, online play and spell effects (the host decides hits) |
| `scripts/player.gd`, `scripts/mage_model.gd` | Movement and drawing; the mage's body and animation |
| `scripts/lair.gd`, `scripts/lair_keeper.gd`, `scripts/spellbook.gd` | The lair, what happens in it, and the book in the reading room |
| `scripts/lair_grounds.gd`, `scripts/garden.gd` | The garden behind the house, and what grows, runs and purrs there |
| `scripts/trophies.gd` | What stands over the fire in the hall for each arena you have won in |
| `scripts/animals.gd` | The animals a mage can be; the mirror at the tailor's changes yours |
| `scripts/thrift.gd` | Leaves out what is too small or too far off to see, in every arena |
| `scripts/picture.gd` | Draws the world small and blows it up at the end, which is what makes the game fast |
| `scripts/spell_looks.gd`, `scripts/plants.gd` | What each spell looks like in flight and where it lands |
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
```

The other `tests/test_*.gd` files work the same way. The online test needs two terminals:

```
godot --headless --path . -s tests/net_match.gd -- role=host
godot --headless --path . -s tests/net_match.gd -- role=join
```
