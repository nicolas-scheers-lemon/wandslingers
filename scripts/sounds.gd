class_name Sounds
extends Node
## Plays everything you hear. Files live in res://audio and are made by tools/make_audio.py;
## replace any WAV with one of the same name to change a sound.

const SETTINGS := "user://settings.cfg"
const EFFECTS := {
	"cast_fireball": preload("res://audio/cast_fireball.wav"),
	"hit_fireball": preload("res://audio/hit_fireball.wav"),
	"cast_ice": preload("res://audio/cast_ice.wav"),
	"hit_ice": preload("res://audio/hit_ice.wav"),
	"lightning": preload("res://audio/lightning.wav"),
	"shield": preload("res://audio/shield.wav"),
	"leap": preload("res://audio/leap.wav"),
	"clash": preload("res://audio/clash.wav"),
	"hop": preload("res://audio/hop.wav"),
	"void": preload("res://audio/void.wav"),
	"page": preload("res://audio/page.wav"),
	"scratch": preload("res://audio/scratch.wav"),
	"heal": preload("res://audio/heal.wav"),
	"blink": preload("res://audio/blink.wav"),
	"ready": preload("res://audio/ready.wav"),
	"cast_spark": preload("res://audio/cast_spark.wav"),
	"hit_spark": preload("res://audio/hit_spark.wav"),
	"fire_ring": preload("res://audio/fire_ring.wav"),
	"ice_wall": preload("res://audio/ice_wall.wav"),
	"cheer": preload("res://audio/cheer.wav"),
	"hotfoot": preload("res://audio/hotfoot.wav"),
	"skate": preload("res://audio/skate.wav"),
	"smash": preload("res://audio/smash.wav"),
	"brew": preload("res://audio/brew.wav"),
	"potion": preload("res://audio/potion.wav"),
	"gunshot": preload("res://audio/gunshot.wav"),
	"ricochet": preload("res://audio/ricochet.wav"),
	"boom": preload("res://audio/boom.wav"),
	"throw": preload("res://audio/throw.wav"),
	"slap": preload("res://audio/slap.wav"),
	"drink": preload("res://audio/drink.wav"),
	"croak": preload("res://audio/croak.wav"),
	"hoot": preload("res://audio/hoot.wav"),
	"boing": preload("res://audio/boing.wav"),
	"chime": preload("res://audio/chime.wav"),
	"shriek": preload("res://audio/shriek.wav"),
	"toll": preload("res://audio/toll.wav"),
	"heart": preload("res://audio/heart.wav"),
	"stomp": preload("res://audio/stomp.wav"),
	"spur": preload("res://audio/spur.wav"),
	"grunt": preload("res://audio/grunt.wav"),
	"rattle": preload("res://audio/rattle.wav"),
	"whisper": preload("res://audio/whisper.wav"),
	"moan": preload("res://audio/moan.wav"),
	"howl": preload("res://audio/howl.wav"),
	"snarl": preload("res://audio/snarl.wav"),
	"lion": preload("res://audio/lion.wav"),
	"cackle": preload("res://audio/cackle.wav"),
	"squeak": preload("res://audio/squeak.wav"),
	"clank": preload("res://audio/clank.wav"),
	"gong": preload("res://audio/gong.wav"),
	"rooster": preload("res://audio/rooster.wav"),
	"clunk": preload("res://audio/clunk.wav"),
	"taiko": preload("res://audio/taiko.wav"),
	"oni": preload("res://audio/oni.wav"),
	"meow": preload("res://audio/meow.wav"),
	"horn": preload("res://audio/horn.wav"),
	"pachin": preload("res://audio/pachin.wav"),
	"tumble": preload("res://audio/tumble.wav"),
	"groan": preload("res://audio/groan.wav"),
	"yip": preload("res://audio/yip.wav"),
	"coo": preload("res://audio/coo.wav"),
	"baa": preload("res://audio/baa.wav"),
	"gull": preload("res://audio/gull.wav"),
	"flap": preload("res://audio/flap.wav"),
	"boil": preload("res://audio/boil.wav"),
	"clink": preload("res://audio/clink.wav"),
	"card": preload("res://audio/card.wav"),
	"dice": preload("res://audio/dice.wav"),
	"mole": preload("res://audio/mole.wav"),
	"cluck": preload("res://audio/cluck.wav"),
	"squawk": preload("res://audio/squawk.wav"),
	"snore": preload("res://audio/snore.wav"),
	"scrub": preload("res://audio/scrub.wav"),
	"reel": preload("res://audio/reel.wav"),
	"plop": preload("res://audio/plop.wav"),
	"leviathan": preload("res://audio/leviathan.wav"),
	"purr": preload("res://audio/purr.wav"),
	"splash": preload("res://audio/splash.wav"),
	"pluck": preload("res://audio/pluck.wav"),
	"coin": preload("res://audio/coin.wav"),
	"portal": preload("res://audio/portal.wav"),
	"voyage": preload("res://audio/voyage.wav"),
	"pickup": preload("res://audio/pickup.wav"),
	"cast_boulder": preload("res://audio/cast_boulder.wav"),
	"hit_boulder": preload("res://audio/hit_boulder.wav"),
	"stone_skin": preload("res://audio/stone_skin.wav"),
	"quake": preload("res://audio/quake.wav"),
	"cast_air_slash": preload("res://audio/cast_air_slash.wav"),
	"hit_air_slash": preload("res://audio/hit_air_slash.wav"),
	"whirlwind": preload("res://audio/whirlwind.wav"),
	"rune_shield": preload("res://audio/rune_shield.wav"),
	"cast_soul_drain": preload("res://audio/cast_soul_drain.wav"),
	"hit_soul_drain": preload("res://audio/hit_soul_drain.wav"),
	"cloak": preload("res://audio/cloak.wav"),
	"cast_bloodthorn": preload("res://audio/cast_bloodthorn.wav"),
	"hit_bloodthorn": preload("res://audio/hit_bloodthorn.wav"),
	"briar": preload("res://audio/briar.wav"),
	"snapjaw": preload("res://audio/snapjaw.wav"),
	"snap": preload("res://audio/snap.wav"),
	"swap": preload("res://audio/swap.wav"),
	"deflect": preload("res://audio/deflect.wav"),
	"critical": preload("res://audio/critical.wav"),
	"critical_hit": preload("res://audio/critical_hit.wav"),
	"fizzle": preload("res://audio/fizzle.wav"),
	"hurt": preload("res://audio/hurt.wav"),
	"blocked": preload("res://audio/blocked.wav"),
	"step1": preload("res://audio/step1.wav"),
	"step2": preload("res://audio/step2.wav"),
	"step3": preload("res://audio/step3.wav"),
	"round_start": preload("res://audio/round_start.wav"),
	"win": preload("res://audio/win.wav"),
	"lose": preload("res://audio/lose.wav"),
}

const MUSIC := {
	"music": preload("res://audio/music.wav"),
	"showdown": preload("res://audio/showdown.wav"),
	"techno": preload("res://audio/techno.wav"),
	"gladiators": preload("res://audio/gladiators.wav"),
	"shrine": preload("res://audio/shrine.wav"),
	"neon": preload("res://audio/neon.wav"),
	"tavern": preload("res://audio/tavern.wav"),
}

var _music := {}
var _drawing: AudioStreamPlayer
var _crossing: Tween
var _settings := ConfigFile.new()
var _muffle: AudioEffectLowPassFilter


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # you can hear what the sliders do while the game is paused
	_settings.load(SETTINGS)
	if Engine.get_main_loop().get_script() != null:  # test scripts draw with a mouse of their own, in a window
		_settings.set_value("hands", "mouse", 0.5)
	elif full_screen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	for bus: String in ["Music", "Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		_apply_volume(bus, volume(bus))
	for tune: String in MUSIC:
		_music[tune] = _loop(MUSIC[tune], "Music", -9.0)
	play_music("music")
	_loop(preload("res://audio/ambience.wav"), "Effects", -10.0).play()
	_drawing = _loop(preload("res://audio/draw_loop.wav"), "Effects", -60.0)


func _process(delta: float) -> void:
	# Fade the drawing shimmer out instead of cutting it off.
	if _drawing.playing and not _drawing.has_meta("on"):
		_drawing.volume_db -= 120.0 * delta
		if _drawing.volume_db < -50.0:
			_drawing.stop()


func play_music(tune: String) -> void:
	if _crossing:
		_crossing.kill()
	for other: String in _music:
		_music[other].volume_db = -9.0
		if other != tune:
			_music[other].stop()
	if not _music[tune].playing:
		_music[tune].play()


## The tune of the new world waits until you are nearly there.
func wait_with_music(seconds: float) -> void:
	for tune: String in _music:
		if _music[tune].playing:
			if _crossing:
				_crossing.kill()
			_music[tune].volume_db = -50.0
			_crossing = create_tween()
			_crossing.tween_interval(seconds)
			_crossing.tween_property(_music[tune], "volume_db", -9.0, 0.9)


## One tune fades into the other.
func cross_to(tune: String) -> void:
	if _music[tune].playing and _music[tune].volume_db > -12.0:
		return
	if _crossing:
		_crossing.kill()
	_crossing = create_tween().set_parallel()
	if not _music[tune].playing:
		_music[tune].volume_db = -40.0
		_music[tune].play()
	_crossing.tween_property(_music[tune], "volume_db", -9.0, 1.6)
	for other: String in _music:
		if other != tune and _music[other].playing:
			_crossing.tween_property(_music[other], "volume_db", -50.0, 2.4)
			_crossing.tween_callback(_music[other].stop).set_delay(2.4)


## A tune or the sea, somewhere in the world, for ever: you hear it from as far as its reach.
func loop_at(parent: Node3D, stream: AudioStreamWAV, bus: String, where: Vector3, volume_db: float, size: float, reach: float) -> AudioStreamPlayer3D:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = bus
	p.volume_db = volume_db
	p.unit_size = size
	p.max_distance = reach
	parent.add_child(p)
	p.global_position = where
	p.play()
	return p


## The music as if from behind a door, and dragging its feet: 0 is as it should be, 1 is all the way.
func hush(much: float) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if _muffle == null:
		_muffle = AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(bus, _muffle)
	AudioServer.set_bus_effect_enabled(bus, AudioServer.get_bus_effect_count(bus) - 1, much > 0.0)
	_muffle.cutoff_hz = 9000.0 * pow(0.05, much)
	for tune: String in _music:
		_music[tune].pitch_scale = 1.0 - 0.12 * much


## How far into the tune your ears are, in seconds.
func heard(tune: String) -> float:
	return _music[tune].get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


## A sound at a place in the arena, so you can hear where the other mage is.
func play_at(sound: String, where: Vector3, volume_db := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = EFFECTS[sound]
	p.bus = "Effects"
	p.volume_db = volume_db
	p.unit_size = 9.0
	p.pitch_scale = randf_range(0.93, 1.07)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.global_position = where
	p.play()


## A sound just for this player, such as winning or fizzling.
func play(sound: String, volume_db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = EFFECTS[sound]
	p.bus = "Effects"
	p.volume_db = volume_db
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()
	return p


func footstep(where: Vector3, own: bool) -> void:
	play_at("step%d" % randi_range(1, 3), where, -9.0 if own else -3.0)


func set_drawing(on: bool) -> void:
	if on == _drawing.has_meta("on"):
		return
	if on:
		_drawing.set_meta("on", true)
		_drawing.volume_db = -8.0
		_drawing.play()
	else:
		_drawing.remove_meta("on")


## Volume from 0 to 1, remembered between sessions.
func volume(bus: String) -> float:
	return clampf(_settings.get_value("volume", bus, 0.8), 0.0, 1.0)


func set_volume(bus: String, value: float) -> void:
	_keep("volume", bus, value)
	_apply_volume(bus, value)


## How round the camera's lens is: 0 is flat, 1 a fishbowl.
func lens() -> float:
	return clampf(_settings.get_value("view", "lens", 0.6), 0.0, 1.0)


func set_lens(value: float) -> void:
	_keep("view", "lens", value)


## How fast the mouse is, for looking and for drawing: half is as it comes, the ends are three times slower and faster.
func mouse() -> float:
	return clampf(_settings.get_value("hands", "mouse", 0.5), 0.0, 1.0)


func set_mouse(value: float) -> void:
	_keep("hands", "mouse", value)


func mouse_speed() -> float:
	return pow(3.0, mouse() * 2.0 - 1.0)


func full_screen() -> bool:
	return _settings.get_value("view", "full", 0.0) > 0.5


## The window can also have been changed by its own buttons, so look at what it is now.
func turn_screen() -> void:
	var full := not is_full()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	_keep("view", "full", 1.0 if full else 0.0)


static func is_full() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


## How worn the camera's tape is: 0 is a clean picture.
func noise() -> float:
	return clampf(_settings.get_value("view", "noise", 0.5), 0.0, 1.0)


func set_noise(value: float) -> void:
	_keep("view", "noise", value)


func _keep(section: String, setting: String, value: float) -> void:
	_settings.set_value(section, setting, value)
	if Engine.get_main_loop().get_script() == null:  # test scripts must not change real settings
		_settings.save(SETTINGS)


func _apply_volume(bus: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)))
	AudioServer.set_bus_mute(index, value <= 0.0)


func _loop(stream: AudioStreamWAV, bus: String, volume_db: float) -> AudioStreamPlayer:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = bus
	p.volume_db = volume_db
	add_child(p)
	return p
