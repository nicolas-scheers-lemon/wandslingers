class_name DishSink
extends GameTable
## For whoever has lost everything: the washing-up. Rub a plate clean with the mouse down; every plate pays a little.

const PER_PLATE := 2
const SPOTS := 9
const TOP := 1.02

var washed := 0

var _plate := Node3D.new()
var _sponge := Node3D.new()
var _dirt: Array[MeshInstance3D] = []
var _hold := Vector2.ZERO  # where the sponge is on the plate
var _next_scrub := 0
var _pile := Node3D.new()


func _ready() -> void:
	place = "sink"
	position = LairTavern.SINK
	super()
	_plate.position = Vector3(0.1, TOP + 0.1, 0.1)
	add_child(_plate)
	part(_plate, cone(0.36, 0.22, 0.05, 18), paint(Color(0.82, 0.82, 0.78)))
	part(_plate, cone(0.27, 0.27, 0.052, 18), paint(Color(0.74, 0.76, 0.76)), Vector3(0, 0.002, 0))
	add_child(_sponge)
	part(_sponge, box(), paint(Color(0.9, 0.75, 0.3)), Vector3(0, 0.05, 0), Vector3(0, 12, 0), Vector3(0.16, 0.07, 0.11))
	for i in 5:
		part(_sponge, ball(6), paint(Color(0.92, 0.96, 1.0), 0.3), Vector3(0.08 * sin(i * 1.3), 0.03, 0.07 * cos(i * 1.3)), Vector3.ZERO, Vector3.ONE * 0.06)
	add_child(_pile)
	for i in 9:  # there is always more
		part(_pile, cone(0.32, 0.2, 0.05, 14), paint(Color(0.6, 0.56, 0.48).darkened(0.05 * (i % 3))), Vector3(0.05 + 0.03 * sin(i * 2.1), TOP + 0.02 + 0.06 * i, 1.0 + 0.03 * cos(i * 1.7)), Vector3(3 * sin(i * 1.1), 0, 4 * cos(i * 2.0)))
	_next()


func _next() -> void:
	for old in _dirt:
		old.queue_free()
	_dirt.clear()
	for i in SPOTS:
		var angle := randf() * TAU
		var spot_ := Vector3(cos(angle), 0, sin(angle)) * sqrt(randf()) * 0.29
		_dirt.append(part(_plate, ball(7), paint([Color(0.35, 0.22, 0.1), Color(0.3, 0.36, 0.12), Color(0.45, 0.14, 0.08)].pick_random()), spot_ + Vector3.UP * 0.028, Vector3(0, randf() * 180, 0), Vector3(randf_range(0.07, 0.15), 0.025, randf_range(0.07, 0.12))))


func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	if flat(me.global_position, position + Vector3(0.9, 0, 0.3)) > 1.3:
		return
	tag.hang(position + Vector3(0.1, 1.9, 0.1), key)
	if pressed:
		me.rotation.y = PI / 2.0
		sit(position + Vector3(0.8, 2.0, 0.1), position + Vector3(0.05, TOP, 0.1))


func rub(motion: Vector2) -> void:
	# You look at it from the right, so what is right for you is away from you for the plate
	_hold = (_hold + Vector2(motion.y, -motion.x) * 0.0016).limit_length(0.32)
	if Time.get_ticks_msec() > _next_scrub and motion.length() > 2.0:
		_next_scrub = Time.get_ticks_msec() + 170
		game.sounds.play("scrub", -8.0)
	for i in range(_dirt.size() - 1, -1, -1):
		var spot_ := _dirt[i]
		if Vector2(spot_.position.x, spot_.position.z).distance_to(_hold) < 0.11:
			spot_.scale -= Vector3(1, 0, 1) * motion.length() * 0.00045
			if spot_.scale.x < 0.035 or spot_.scale.z < 0.025:
				spot_.queue_free()
				_dirt.remove_at(i)
	if _dirt.is_empty():
		washed += 1
		game.did("dishes")
		Effects.glint(game.effects, _plate.global_position + Vector3.UP * 0.1)
		pay(PER_PLATE, false)
		_next()


func _process(_delta: float) -> void:
	_plate.visible = true
	var on := Vector3(_hold.x, 0.03, _hold.y)
	_sponge.position = _sponge.position.lerp(_plate.position + on if seated else Vector3(-0.3, TOP - 0.05, 0.1), 0.4)
