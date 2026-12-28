class_name Taproom
extends LairPlace
## What the tavern sounds like, inside and through the trees, and the purse on the bar: that is what the house can still
## lose to you today.

const PURSE := LairTavern.INN + Vector3(-1.2, 1.16, 2.45)

var _far: AudioStreamPlayer3D
var _coins: MultiMeshInstance3D
var _in := false
var _blink := 0.0


func _ready() -> void:
	place = "tavern"
	super()
	_far = game.sounds.loop_at(self, Sounds.MUSIC.tavern, "Music", LairTavern.INN + Vector3(9.0, 2.0, 1.0), -4.0, 5.0, 46.0)
	_far.attenuation_filter_cutoff_hz = 1400.0
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = cone(0.055, 0.055, 0.018, 9)
	many.instance_count = Profile.HOUSE / 2
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	for i in many.instance_count:
		var angle := luck.randf() * TAU
		var out := sqrt(luck.randf()) * 0.24 * (1.0 - i / 80.0)
		many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(luck.randf_range(-0.3, 0.3), 0, luck.randf_range(-0.3, 0.3))), PURSE + Vector3(cos(angle) * out, 0.02 + i * 0.0042, sin(angle) * out)))
	_coins = MultiMeshInstance3D.new()
	_coins.multimesh = many
	_coins.material_override = paint(Color(1.0, 0.72, 0.2), 0.4)
	add_child(_coins)
	part(self, cone(0.34, 0.24, 0.06, 12), paint(Color(0.36, 0.22, 0.13)), PURSE)


func _exit_tree() -> void:
	if _in and game.sounds.is_inside_tree():
		game.sounds.cross_to("music")


func _process(delta: float) -> void:
	_coins.multimesh.visible_instance_count = ceili(game.profile.house_left() / 2.0)
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var here := LairTavern.in_tavern(eye.global_position)
	if here != _in:
		_in = here
		game.sounds.cross_to("tavern" if here else "music")
	_far.volume_db = move_toward(_far.volume_db, -60.0 if here else -4.0, delta * 40.0)
	for mage in (game.arena as Lair).drinkers:
		mage.animate(delta, Vector3.ZERO, false, false)
