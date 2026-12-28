class_name SteamDoor
extends Node
## Finds your friends through Steam, so nobody has to know an address or open a port. Whoever has the game open can
## see whose fire burns; see friend_slate.gd. Without Steam, or without the plug-in, this stays shut and the game
## works as before. The plug-in is only named in strings here, so that the scripts load without it.

signal called(friend_name: String)  # a friend has just lit their fire

const APP := 480  # Valve's own test game, until Wandslingers has a number of its own
const FRIENDS := 4  # k_EFriendFlagImmediate: people who are really on your list
const FIRE := "wandslingers_fire"
const LOOK_EVERY := 1.5

var game: Game
var on := false
var callers: Array[Dictionary] = []  # friends whose fire burns: "id" and "name"

var _steam: Object
var _next_look := 0.0
var _asked := {}
var _at := 0  # which friend is next
var _found: Array[Dictionary] = []
var _shown := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # friends can knock while you pause
	# Tests and servers have no window, and should not turn up on Steam.
	if DisplayServer.get_name() != "headless" or "--steam" in OS.get_cmdline_user_args():
		_start()


func _start() -> void:
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer"):
		print("Steam: no plug-in")
		return
	_steam = Engine.get_singleton("Steam")
	if _steam.steamInitEx(APP, true).get("status", -1) != 0:
		print("Steam: closed")
		return
	print("Steam: open")
	on = true
	_steam.initRelayNetworkAccess()
	_steam.connect("join_game_requested", _asked_to_join)
	_steam.connect("steam_shutdown", func() -> void:
		on = false
		callers.clear())


func _process(delta: float) -> void:
	if not on:
		return
	_next_look -= delta
	if _next_look <= 0.0:
		_next_look = LOOK_EVERY
		_show_fire(game.has_room())
	if not game.together():
		_look_around()


## What friends can see of you. "connect" also gives them a "Join game" in Steam's own friends list.
func _show_fire(burning: bool) -> void:
	if burning == _shown:
		return
	_shown = burning
	_steam.setRichPresence(FIRE, "1" if burning else "")
	_steam.setRichPresence("connect", "--visit=%d" % _steam.getSteamID() if burning else "")


## One friend per frame, as asking Steam about a long list at once makes the picture stutter.
func _look_around() -> void:
	if _at <= 0:
		_heard(_found)
		_found = []
		_at = _steam.getFriendCount(FRIENDS)
		return
	_at -= 1
	var id: int = _steam.getFriendByIndex(_at, FRIENDS)
	if _steam.getFriendGamePlayed(id).get("id", 0) != APP:
		_asked.erase(id)
		return
	if not _asked.has(id):
		_asked[id] = true
		_steam.requestFriendRichPresence(id)
	if _steam.getFriendRichPresence(id, FIRE) == "1":
		_found.append({"id": id, "name": readable(_steam.getFriendPersonaName(id))})


func _heard(found: Array[Dictionary]) -> void:
	var before := callers.map(func(c: Dictionary) -> int: return c.id)
	callers = found
	for caller in callers:
		if not caller.id in before:
			called.emit(caller.name)


## Names can hold anything, but the slate is written in our own letters.
static func readable(name_: String) -> String:
	var out := ""
	for letter in name_:
		if WoodenTag.QUILL.has_char(letter.unicode_at(0)):
			out += letter
	out = out.strip_edges().left(16)
	return out if out != "" else "A friend"


## Your own door, for friends to come in by. Null if it will not open.
func open() -> MultiplayerPeer:
	var peer: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	peer.set("server_relay", true)  # guests only know the host, who passes everything on
	return peer if peer.call("create_host", 0) == OK else null


## The way to a friend's door.
func reach(friend: int) -> MultiplayerPeer:
	var peer: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
	peer.set("server_relay", true)
	return peer if peer.call("create_client", friend, 0) == OK else null


## Only friends of the host come in. Anyone who knows your Steam number could knock.
func knows(peer: MultiplayerPeer, id: int) -> bool:
	return _steam.hasFriend(peer.call("get_steam_id_for_peer_id", id), FRIENDS)


## "Join game" was pressed in Steam's friends list.
func _asked_to_join(_friend: int, connect: String) -> void:
	var id := int(connect.trim_prefix("--visit="))
	if connect.begins_with("--visit=") and _steam.hasFriend(id, FRIENDS):
		game.visit(id)
