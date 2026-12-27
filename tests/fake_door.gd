extends SteamDoor
## Stands in for Steam in the tests: the same doors, but between games on this computer.

var port := 7791
var friends: Array[Dictionary] = []
var burning := false
var trusted := true
var silent := false  # the friend never answers


func _start() -> void:
	pass


func _ready() -> void:
	on = true


func _show_fire(lit: bool) -> void:
	burning = lit


func _look_around() -> void:
	_heard(friends.duplicate())


func open() -> MultiplayerPeer:
	var peer := WebSocketMultiplayerPeer.new()
	return peer if peer.create_server(port) == OK else null


func reach(_friend: int) -> MultiplayerPeer:
	var peer := WebSocketMultiplayerPeer.new()
	peer.handshake_timeout = 60.0
	return peer if peer.create_client("ws://127.0.0.1:%d" % (port + 1 if silent else port)) == OK else null


func knows(_peer: MultiplayerPeer, _id: int) -> bool:
	return trusted
