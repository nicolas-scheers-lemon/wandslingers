class_name Profile
extends RefCounted
## What you own: coins, clothes, wands and the two you carry. Kept on this computer between sessions.

const PRICES := {"fire": 100, "ice": 100, "zap": 100, "earth": 130, "wind": 130, "shadow": 160, "plant": 160}

var coins := 0
var owned: Array[String] = []
var loadout: Array[String] = ["", ""]  # the wands you take into a duel

var clothes: Array[String] = []  # from the tailor
var outfit := Outfits.clean({})  # kind -> what you wear

var wins := {}  # arena -> duels won there; see trophies.gd
var fresh: Array[int] = []  # trophies you have not seen on the shelf yet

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
	if wins[arena] in [1, Trophies.GOLD_AT]:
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


func _load() -> void:
	if not _saving:
		return
	var file := ConfigFile.new()
	if file.load(_path) != OK:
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
			if arena is int and arena >= 0 and arena < Game.LAIR and won[arena] is int and won[arena] > 0:
				wins[arena] = won[arena]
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
	file.save(_path)
