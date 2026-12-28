class_name Voyage
extends ColorRect
## The trip between worlds: walls of light rush past behind you, and through your eyes. It takes three seconds, also
## when the new world is ready sooner. On the way to a friend it goes on until they open the door.

const LENGTH := 3.2
const OPENS := 0.45  # at the end, the new world comes through the middle
const HOLDS := 1.8  # as close as you come while a friend has not answered

## Tests do not wait for it, unless they ask to.
var length := LENGTH if Engine.get_main_loop().get_script() == null else 0.0
var game: Game

var _clock := 0.0
var _calling := false  # to a friend who has not answered yet
var _room: SubViewport
var _camera: Camera3D
var _you: MageModel
var _wet: Array[ShaderMaterial] = []
var _lamps: Array[OmniLight3D] = []


func _ready() -> void:
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/odyssey.gdshader")
	hide()


## Something new is being built behind it.
func set_off() -> void:
	if length <= 0.0 or visible:
		return
	_begin()


func call_friend() -> void:
	_calling = true
	if not visible:
		_begin()


## There is a world to come out in.
func arrive() -> void:
	_calling = false
	if length <= 0.0:
		_end()


func calling() -> bool:
	return visible and _calling


## Seconds until you can see where you are.
func left() -> float:
	return maxf(0.0, length - _clock) if visible else 0.0


func _begin() -> void:
	_clock = 0.0
	show()
	_step(0.0)
	if length > 0.0:
		game.sounds.play("voyage", -7.0)
		game.sounds.wait_with_music(length - 0.7)


func _end() -> void:
	hide()
	if _room:
		_room.queue_free()
		_room = null


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += minf(delta, 0.05)  # building a world holds everything up; the trip only starts after that
	if _calling:
		_clock = minf(_clock, HOLDS)
	if _clock >= length and not _calling:
		_end()
		return
	_step(_clock)


func _step(at: float) -> void:
	var time := Time.get_ticks_msec() % 600000 / 1000.0
	material.set_shader_parameter("time", time)
	material.set_shader_parameter("opening", 0.0 if _calling else smoothstep(length - OPENS, length, at))
	if _room == null and length > 0.0:
		_sit_down()
	if _room == null:
		return
	material.set_shader_parameter("seated", smoothstep(0.03, 0.2, at))
	var near := smoothstep(0.0, length, at)
	_camera.position = Vector3(0.0, 1.4, 0) + Vector3(0, 0, -lerpf(1.95, 1.05, near))
	_camera.look_at(Vector3(0, lerpf(1.37, 1.4, near), 0))
	# Nailed to the chair, shaking, and the eyes get wider and wider
	_you._head.rotation = Vector3(sin(time * 31.0) * 0.008, sin(time * 23.0) * 0.012, sin(time * 27.0) * 0.012)
	for side: int in [-1, 1]:
		var eye := _you._head.get_node_or_null("Eye%d" % side) as Node3D
		if eye:
			eye.scale = Vector3.ONE * lerpf(1.0, 1.22, near)
	for wet in _wet:
		wet.set_shader_parameter("time", time)
	for i in _lamps.size():  # colours slide past, from in front of you to behind you
		var part := fposmod(time * 0.55 + i / float(_lamps.size()), 1.0)
		_lamps[i].position = Vector3((1.0 if i % 2 else -1.0) * lerpf(0.75, 1.25, part), 1.4 + 0.45 * sin(i * 2.1), lerpf(-1.3, 0.35, part))
		_lamps[i].light_energy = 2.3 * sin(part * PI)
		_lamps[i].light_color = Color.from_hsv(fposmod(i * 0.29 + time * 0.07, 1.0), 0.8, 1.0)


## A little dark room with nobody in it but you.
func _sit_down() -> void:
	_room = SubViewport.new()
	_room.own_world_3d = true
	_room.transparent_bg = true
	_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_room.size = (get_viewport() as SubViewport).size
	add_child(_room)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.35, 0.25, 0.5)
	air.environment.ambient_light_energy = 0.12
	_room.add_child(air)
	_camera = Camera3D.new()
	_camera.fov = 38.0
	_camera.near = 0.02
	_room.add_child(_camera)
	_you = MageModel.new()
	var me := game.local_player()
	if me:
		_you.build(me.model._look, me.model.worn)
	else:
		_you.build(0, game.profile.outfit)
	_room.add_child(_you)
	_wet.clear()
	for side: int in [-1, 1]:
		var eye := _you._head.get_node_or_null("Eye%d" % side) as Node3D
		if eye == null:
			continue
		var own: Color = Animals.DATA[_you.animal].eye
		for i in 3:  # white, iris and pupil
			var wet := ShaderMaterial.new()
			wet.shader = preload("res://shaders/wet_eye.gdshader")
			wet.set_shader_parameter("color", [Color(0.5, 0.47, 0.42), own.darkened(0.35), Color(0.01, 0.0, 0.02)][i])
			wet.set_shader_parameter("shine", [0.1, 0.45, 1.5][i])
			(eye.get_child(i) as MeshInstance3D).material_override = wet
			_wet.append(wet)
	_lamps.clear()
	for i in 4:
		var lamp := OmniLight3D.new()
		lamp.omni_range = 3.0
		_room.add_child(lamp)
		_lamps.append(lamp)
	material.set_shader_parameter("face", _room.get_texture())
