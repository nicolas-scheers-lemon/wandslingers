extends SceneTree
## godot --headless --path . -s tests/test_outfits.gd
## The tailor: getting there, trying on, buying, wearing, saving, and wearing it in a duel.

const SAVE := "user://test_outfits.cfg"

var game: Game
var me: Player
var failed := false


func _initialize() -> void:
	create_timer(50.0).timeout.connect(quit.bind(2))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	game = load("res://scenes/main.tscn").instantiate()
	game.profile = Profile.new(SAVE, true)
	root.add_child(game)
	await create_timer(0.4).timeout
	me = game.local_player()
	var lair: Lair = game.arena

	var bare := _parts(me.model)
	var plain := []
	for id: String in Outfits.DATA:
		me.model.dress({Outfits.DATA[id].kind: id})
		me.model.animate(0.016, Vector3(0, 0, -5), false, false)
		var same: bool = _parts(me.model) == bare and Outfits.DATA[id].kind in ["hat", "extra"]
		if same or me.model.worn[Outfits.DATA[id].kind] != id:
			plain.append(id)
	_check("all %d things can be worn %s" % [Outfits.DATA.size(), plain], plain.is_empty())
	me.model.dress({})
	_check("undressing leaves nothing behind", _parts(me.model) == bare)
	_check("a stand for everything", lair.wardrobe.size() == Outfits.DATA.size())

	# Through the door on foot, and past every stand
	me.is_local = false
	me.set_physics_process(false)
	await _walk(Vector3(5, 0, 4))
	await _walk(Vector3(5, 0, 10.5))
	_check("the doorway leads into the tailor's room", me.global_position.z > 10.0 and absf(me.global_position.y) < 0.1)
	var missed := []
	for stand in lair.wardrobe:
		var path := NavigationServer3D.map_get_path(game.get_world_3d().navigation_map, me.global_position, stand.global_position + stand.global_basis.z * 0.9, true)
		if path.is_empty() or path[path.size() - 1].distance_to(stand.global_position) > 1.2:
			missed.append(stand.id)
	_check("every stand can be reached %s" % [missed], missed.is_empty())
	me.is_local = true
	me.set_physics_process(true)
	_check("the mirror is on", lair.mirror.render_target_update_mode == SubViewport.UPDATE_ALWAYS)

	await _go("top_hat")
	_check("walking up tries it on", me.model.worn.hat == "top_hat" and game.profile.outfit.hat == "")
	await _use()
	_check("no coins, no hat", game.profile.clothes.is_empty())
	await _go("night_cape")
	_check("you can try several things together", me.model.worn.hat == "top_hat" and me.model.worn.cape == "night_cape")
	me.jump_to(Vector3(5, 0, 5))
	await create_timer(0.2).timeout
	_check("leaving without paying gives them back", me.model.worn.hat == "" and me.model.worn.cape == "")
	_check("the mirror is off", lair.mirror.render_target_update_mode == SubViewport.UPDATE_DISABLED)

	game.earn(200)
	await _go("top_hat")
	await _use()
	_check("bought the top hat (%d left)" % game.profile.coins, game.profile.coins == 140 and game.profile.outfit.hat == "top_hat")
	await _use()
	_check("E takes it off", me.model.worn.hat == "" and game.profile.outfit.hat == "" and game.profile.coins == 140)
	await _use()
	await _go("owl")
	await _use()
	me.jump_to(Vector3(5, 0, 5))
	await create_timer(0.2).timeout
	_check("what you bought stays on", me.model.worn.hat == "top_hat" and me.model.worn.extra == "owl" and game.profile.coins == 20)

	me.wand = "fire"
	me.model.set_wand("fire")
	me.show_loaded("fireball", true)
	me.model.dress(game.profile.outfit)
	_check("changing keeps the wand and its glow", me.model.charged and me.model._wand.get_child_count() > 3)

	# The mirror
	_check("you start as a cat", me.model.animal == "cat")
	me.jump_to(Lair.MIRROR + Vector3.UP * 0.02)
	await create_timer(0.2).timeout
	await _use()
	_check("E at the mirror makes you a fox, clothes and all", me.model.animal == "fox" and me.model.worn.hat == "top_hat" and me.model._tail != null)
	var seen := {}
	for i in Animals.KINDS.size():
		await _use()
		seen[me.model.animal] = true
	_check("and on through all of them (%d)" % seen.size(), seen.size() == Animals.KINDS.size() and me.model.animal == "fox")
	var again := Profile.new(SAVE, true)
	_check("which animal you are is saved", again.outfit.animal == "fox")
	_check("made-up animals are not", Outfits.clean({"animal": "dummy"}).animal == "" and Outfits.clean({"animal": 4}).animal == "")
	_check("clothes are saved", again.clothes == ["top_hat", "owl"] and again.outfit.hat == "top_hat" and again.outfit.extra == "owl")
	_check("nonsense is cleaned up", Outfits.clean({"hat": "owl", "cape": 7, "robe": "x", "nose": "crown"}) == {"hat": "", "cape": "", "robe": "", "extra": "", "animal": ""} and Outfits.clean(3).hat == "")

	game.practice(0)
	me = game.local_player()
	await create_timer(0.3).timeout
	_check("you are a fox in a duel too", me.model.animal == "fox")
	_check("you wear it in a duel", me.model.worn.hat == "top_hat" and me.model.worn.extra == "owl")
	game.leave("")
	await create_timer(0.3).timeout
	_check("and back home", game.local_player().model.worn.hat == "top_hat")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	quit(1 if failed else 0)


func _parts(model: MageModel) -> int:
	return model.find_children("*", "MeshInstance3D", true, false).size()


func _go(id: String) -> void:
	for stand: OutfitStand in game.arena.wardrobe:
		if stand.id == id:
			me.jump_to(stand.global_position + stand.global_basis.z * 0.9)
			me.rotation.y = stand.global_rotation.y  # and looks at it
	await create_timer(0.2).timeout


func _walk(to: Vector3) -> void:
	for i in 240:
		var way := (to - me.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.3:
			return
		me._move(way.normalized(), 1.0 / 60.0)
		await physics_frame


func _use() -> void:
	Input.action_press("swap")
	await create_timer(0.1).timeout
	Input.action_release("swap")
	await create_timer(0.1).timeout


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
