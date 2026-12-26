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
| E | Buy, pick up, use |
| T | Make a training dummy fight back |
| R / B | Rematch / go home after a duel, or walk through one of the portals that open |
| Esc | Pause and volume |

Earn coins from duels, the cauldron, pots and loose coins, and spend them on wands and clothes.
Coins and purchases are saved on your own computer, not in this repository.

**What you see:** a mage's clothes burn away from the hem up as they lose health. The blue drops beside you are your
mana, and hide when it is full. Each gold star is a round won. The shapes your wand knows are on the right, and the one that is ready to fire glows.

**Playing each other:** one of you lights the signal fire beside the orange portal (press E again to pick the arena,
and a last time to put it out). The slate on the other side of the portal then shows your address. The other writes
that address on their own slate and walks through the portal. This works on the same network. From different houses, use something like Tailscale, or forward
UDP port 7777 on the host's router. You both need the same version of the game, so pull first.

## Where things are

| File | What to change there |
| --- | --- |
| `scripts/spells.gd` | Spell damage, mana, colours and shapes |
| `scripts/wands.gd` | Which spells each wand has, and its look |
| `scripts/outfits.gd` | Hats, capes, robes, extras and their prices |
| `scripts/profile.gd` | Wand prices and what gets saved |
| `scripts/mage_lights.gd`, `scripts/wooden_tag.gd`, `scripts/friend_slate.gd` | Mana and stars, the tags on things, and the slate for addresses |
| `scripts/items.gd`, `scripts/item_rules.gd` | Items you find: numbers and looks, and what they do |
| `scripts/main.gd` | Matches, online play and spell effects (the host decides hits) |
| `scripts/player.gd`, `scripts/mage_model.gd` | Movement and drawing; the mage's body and animation |
| `scripts/lair.gd`, `scripts/lair_keeper.gd`, `scripts/spellbook.gd` | The lair, what happens in it, and the book in the reading room |
| `scripts/arena.gd`, `scripts/witchwood.gd`, `scripts/high_moon.gd` | The arenas |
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
