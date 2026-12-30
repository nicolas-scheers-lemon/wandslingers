class_name Profile
extends RefCounted
## What you own: coins, clothes, wands and the two you carry. Kept on this computer between sessions.

const PRICES := {"fire": 100, "ice": 100, "zap": 100, "earth": 130, "wind": 130, "shadow": 160, "plant": 160}

var coins := 0
var owned: Array[String] = []
var loadout: Array[String] = ["", ""]  # the wands you take into a duel

var clothes: Array[String] = []  # from the tailor
var outfit := Outfits.clean({})  # kind -> what you wear

var wins := {}  # arena -> duels won there, or nights and climbs you saw the end of; see trophies.gd
var fresh: Array[int] = []  # trophies you have not seen on the shelf yet

var luck := 0  # what the tavern has won from you today, or lost when it is above zero
var luck_day := 0

var dare_day := 0  # the last day you did something for the owl; see dares.gd
var dare_count := 0
var dare_paid := false
var taught := false  # the tortoise showed you how it works; see teacher.gd

var _path: String
var _saving: bool


## Test scripts run the game too; they must never touch a real save.
func _init(path := "user://save.cfg", saving := Engine.get_main_loop().get_script() == null) -> void:
	_path = path
	_saving = saving
	_load()


func earn(amount: int) -> void:
	_load()  # another window of the game may have saved since
	coins += amount
	_save()


func win(arena: int) -> void:
	_load()
	wins[arena] = wins.get(arena, 0) + 1
	if wins[arena] in [1, Trophies.gold_at(arena)]:
		fresh.append(arena)
	_save()


## For things you do not keep, such as a wish.
func spend(amount: int) -> bool:
	_load()
	if coins < amount:
		return false
	coins -= amount
	_save()
	return true


## The tavern stops playing once you have won this much in a day.
const HOUSE := 100


static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


func house_left() -> int:
	return HOUSE - maxi(0, luck) if luck_day == today() else HOUSE


## Coins that went over the table: below zero when you put them down, above when they came back.
func gamble(net: int) -> void:
	_load()
	if luck_day != today():
		luck_day = today()
		luck = 0
	luck += net
	_save()


## One step towards the dare of the day, which takes this many. True when that was the last.
func dare_step(needs: int) -> bool:
	_load()
	if dare_day != today():
		dare_day = today()
		dare_count = 0
		dare_paid = false
	if dare_count >= needs:
		return false
	dare_count += 1
	_save()
	return dare_count == needs


## "" is still to do, then "done", and "paid" when you have had your coins.
func dare_state(needs: int) -> String:
	if dare_day != today() or dare_count < needs:
		return ""
	return "paid" if dare_paid else "done"


func dare_pay(coins_: int) -> void:
	_load()
	dare_paid = true
	coins += coins_
	_save()


## Pays for a wand and puts it in a free slot, if there is one.
func buy(wand: String) -> bool:
	_load()
	if wand in owned or not PRICES.has(wand) or coins < PRICES[wand]:
		return false
	coins -= PRICES[wand]
	owned.append(wand)
	if "" in loadout:
		loadout[loadout.find("")] = wand
	_save()
	return true


## Buys something from the tailor and puts it on.
func buy_clothes(id: String) -> bool:
	_load()
	if id in clothes or not Outfits.DATA.has(id) or coins < Outfits.DATA[id].price:
		return false
	coins -= Outfits.DATA[id].price
	clothes.append(id)
	outfit[Outfits.DATA[id].kind] = id
	_save()
	return true


## Puts it on, or takes it off if you were wearing it.
func wear(id: String) -> void:
	if id in clothes:
		var kind: String = Outfits.DATA[id].kind
		outfit[kind] = "" if outfit[kind] == id else id
		_save()


## Never had a wand, never won anything, and never been taught.
func is_new() -> bool:
	return not taught and owned.is_empty() and wins.is_empty()


func learn() -> void:
	_load()
	taught = true
	_save()


## The mirror turns you into another animal.
func become(animal: String) -> void:
	outfit.animal = animal
	_save()


## "" empties the slot.
func carry(wand: String, slot: int) -> void:
	if wand == "" or (wand in owned and not wand in loadout):
		loadout[slot] = wand
		_save()


## Two different real wands at most, whatever another computer or a damaged file claims.
static func clean_loadout(wands: Array) -> Array[String]:
	var out: Array[String] = ["", ""]
	for i in mini(2, wands.size()):
		if wands[i] is String and PRICES.has(wands[i]) and not wands[i] in out:
			out[i] = wands[i]
	return out


## What you have, or if something went wrong while that was written, what you had just before. Null if there is nothing.
func _whole_file() -> ConfigFile:
	for path: String in [_path, _path + ".new", _path + ".old"]:
		var file := ConfigFile.new()
		if FileAccess.file_exists(path) and file.load(path) == OK and file.has_section("mage") \
				and (path == _path or file.get_value("mage", "whole", false)):
			return file
	return null


## As if nobody ever played: the save, and what is kept beside it.
static func forget(path: String) -> void:
	for end: String in ["", ".new", ".old"]:
		if FileAccess.file_exists(path + end):
			DirAccess.remove_absolute(path + end)


func _load() -> void:
	if not _saving:
		return
	var file := _whole_file()
	if file == null:
		return
	coins = maxi(0, int(file.get_value("mage", "coins", 0)))
	owned.clear()
	for wand: Variant in file.get_value("mage", "wands", []):
		if wand is String and PRICES.has(wand) and not wand in owned:
			owned.append(wand)
	loadout = clean_loadout(file.get_value("mage", "loadout", []))
	for i in 2:
		if not loadout[i] in owned:
			loadout[i] = ""
	clothes.clear()
	for id: Variant in file.get_value("mage", "clothes", []):
		if id is String and Outfits.DATA.has(id) and not id in clothes:
			clothes.append(id)
	wins.clear()
	var won: Variant = file.get_value("mage", "wins", {})
	if won is Dictionary:
		for arena: Variant in won:
			if arena is int and arena in Trophies.PLACES and won[arena] is int and won[arena] > 0:
				wins[arena] = won[arena]
	luck = int(file.get_value("mage", "luck", 0))
	luck_day = int(file.get_value("mage", "luck_day", 0))
	dare_day = int(file.get_value("mage", "dare_day", 0))
	dare_count = int(file.get_value("mage", "dare_count", 0))
	dare_paid = bool(file.get_value("mage", "dare_paid", false))
	taught = bool(file.get_value("mage", "taught", false))
	outfit = Outfits.clean(file.get_value("mage", "outfit", {}))
	for kind in Outfits.KINDS:
		if not outfit[kind] in clothes:
			outfit[kind] = ""


func _save() -> void:
	if not _saving:
		return
	var file := ConfigFile.new()
	file.set_value("mage", "coins", coins)
	file.set_value("mage", "wands", owned)
	file.set_value("mage", "loadout", loadout)
	file.set_value("mage", "clothes", clothes)
	file.set_value("mage", "outfit", outfit)
	file.set_value("mage", "wins", wins)
	file.set_value("mage", "luck", luck)
	file.set_value("mage", "luck_day", luck_day)
	file.set_value("mage", "dare_day", dare_day)
	file.set_value("mage", "dare_count", dare_count)
	file.set_value("mage", "dare_paid", dare_paid)
	file.set_value("mage", "taught", taught)
	file.set_value("mage", "whole", true)  # the last line, so a file with this in it is not cut short
	# Written beside the real one first: whatever happens on the way, one of them is good.
	if file.save(_path + ".new") != OK:
		return
	var now := ConfigFile.new()
	if FileAccess.file_exists(_path) and now.load(_path) == OK and now.get_value("mage", "whole", false):
		DirAccess.rename_absolute(_path, _path + ".old")
	DirAccess.rename_absolute(_path + ".new", _path)
