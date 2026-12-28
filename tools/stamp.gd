extends SceneTree
## Only for the build on GitHub: writes into the project which version it is. See scripts/edition.gd.
##   godot --headless --path . -s tools/stamp.gd -- 12


func _initialize() -> void:
	var edition: GDScript = load("res://scripts/edition.gd")
	var stamp := "%d:%s" % [int(OS.get_cmdline_user_args()[0]), edition.fingerprint()]
	ProjectSettings.set_setting(edition.STAMP, stamp)
	print("stamp ", stamp)
	quit(ProjectSettings.save())
