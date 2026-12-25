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
| Click | Fire the prepared spell |
| Q or mouse wheel, 1 / 2 | Switch wands |
| E | Buy, pick up, use |
| T | Make a training dummy fight back |
| R / B | Rematch / go home after a duel |
| Esc | Pause and volume |

Earn coins from duels, the cauldron, pots and loose coins, and spend them on wands and clothes.
Coins and purchases are saved on your own computer, not in this repository.

**Playing each other:** walk into the "Play a friend" portal. One of you hosts, the other types in the host's
IP address. This works on the same network. From different houses, use something like Tailscale, or forward
UDP port 7777 on the host's router. You both need the same version of the game, so pull first.

## Where things are

| File | What to change there |
| --- | --- |
| `scripts/spells.gd` | Spell damage, mana, colours and shapes |
| `scripts/wands.gd` | Which spells each wand has, and its look |
| `scripts/outfits.gd` | Hats, capes, robes, extras and their prices |
| `scripts/profile.gd` | Wand prices and what gets saved |
| `scripts/main.gd` | Matches, online play and spell effects (the host decides hits) |
| `scripts/player.gd`, `scripts/mage_model.gd` | Movement and drawing; the mage's body and animation |
| `scripts/lair.gd`, `scripts/lair_keeper.gd` | The lair, and what happens in it |
| `scripts/arena.gd`, `scripts/witchwood.gd` | The arenas |
| `tools/make_audio.py` | Makes every sound: `python3 tools/make_audio.py coin portal` |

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
```

The other `tests/test_*.gd` files work the same way. The online test needs two terminals:

```
godot --headless --path . -s tests/net_match.gd -- role=host
godot --headless --path . -s tests/net_match.gd -- role=join
```
