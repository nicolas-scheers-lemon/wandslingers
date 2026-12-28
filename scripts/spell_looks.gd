class_name SpellLooks
## What each spell is made of: fire, ice, rock, wind, ghosts or starlight. Looks only.
## body() is the shot in flight (it flies towards -Z) and impact() is what happens where a spell goes off.

const FIRE: Array[Color] = [Color(1.4, 1.1, 0.45), Color(1.35, 0.6, 0.08), Color(1.0, 0.2, 0.02), Color(0.3, 0.04, 0.02)]
const GREEN_FIRE: Array[Color] = [Color(1.1, 1.4, 0.6), Color(0.35, 1.2, 0.4), Color(0.05, 0.6, 0.3), Color(0.02, 0.2, 0.12)]
const SMOKE: Array[Color] = [Color(0.12, 0.09, 0.1, 0.0), Color(0.12, 0.09, 0.1, 0.55), Color(0.16, 0.13, 0.15, 0.0)]
const DUST: Array[Color] = [Color(0.5, 0.4, 0.29, 0.6), Color(0.42, 0.34, 0.26, 0.35), Color(0.4, 0.33, 0.25, 0.0)]
const FROST: Array[Color] = [Color(0.75, 0.93, 1.0, 0.5), Color(0.6, 0.85, 1.0, 0.25), Color(0.6, 0.85, 1.0, 0.0)]
const SHADE: Array[Color] = [Color(0.1, 0.03, 0.16, 0.8), Color(0.22, 0.08, 0.36, 0.5), Color(0.3, 0.1, 0.5, 0.0)]
const SOUL: Array[Color] = [Color(0.9, 0.55, 1.3), Color(0.5, 0.15, 1.0), Color(0.15, 0.04, 0.35)]
const LEAVES: Array[Color] = [Color(0.42, 0.72, 0.2), Color(0.25, 0.5, 0.14), Color(0.13, 0.28, 0.1)]
const PETALS: Array[Color] = [Color(1.0, 0.3, 0.42), Color(0.8, 0.1, 0.24), Color(0.35, 0.03, 0.1)]
const BREEZE: Array[Color] = [Color(0.8, 1.05, 0.95, 0.7), Color(0.6, 1.0, 0.85, 0.4), Color(0.6, 1.0, 0.85, 0.0)]


## Returns null for things that are not drawn spells; items build their own.
static func body(spell: String) -> Node3D:
	var root := Node3D.new()
	match spell:
		"spark":  # a star tumbling through the air
			for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
				_part(root, _gem(), Effects.glow(Color(0.7, 0.5, 1.0)), Vector3.ZERO, Vector3.ONE * 0.07 + axis * 0.27)
			_part(root, _gem(), Effects.glow(Color(1, 0.95, 1)), Vector3.ZERO, Vector3.ONE * 0.13)
		"cinder":  # a lump of the coals in its belly
			_part(root, rock(4), _dull(Color(0.13, 0.07, 0.06)), Vector3.ZERO, Vector3.ONE * 0.42)
			for i in 6:  # still red in the cracks
				var side := Vector3.UP.rotated(Vector3.BACK, i * TAU / 6.0)
				_part(root, rock(i), Effects.glow(Color(1.0, 0.3, 0.05)), side * 0.17 + Vector3(0, 0, -0.18 + 0.16 * (i % 3)), Vector3.ONE * 0.2)
			_part(root, _ball(1.0, 14, 9), _flame(1.0), Vector3(0, 0, 0.28), Vector3(0.26, 0.26, 0.3))
		"spice":  # breath: a loose handful of flames, and peppers in it
			for i in 5:
				var side := Vector3.UP.rotated(Vector3.BACK, i * TAU / 5.0 + 0.4) * (0.24 if i else 0.0)
				_part(root, _ball(1.0, 12, 8), _flame(1.0), side + Vector3(0, 0, 0.1 * (i % 3) - 0.1), Vector3.ONE * (0.2 if i else 0.27))
			for i in 3:
				var pepper := _part(root, _spike(), _dull(Color(0.85, 0.06, 0.04), 0.9), Vector3.UP.rotated(Vector3.BACK, i * TAU / 3.0) * 0.3 + Vector3(0, 0, -0.2), Vector3(0.08, 0.3, 0.08))
				pepper.rotation = Vector3(-PI / 2 + 0.5 * i, i * 1.3, 0)
		"fireball":
			_part(root, _ball(1.0, 18, 12), _flame(1.0), Vector3.ZERO, Vector3.ONE * 0.4)
		"icicle":  # one, long and thin, off the wraith's fingers
			var needle := _part(root, _spike(), _ice(), Vector3(0, 0, -0.1), Vector3(0.1, 1.35, 0.1))
			needle.rotation.x = -PI / 2
			_part(root, _gem(), Effects.glow(Color(0.8, 0.95, 1.0)), Vector3(0, 0, 0.56), Vector3(0.12, 0.12, 0.2))
		"ice":  # a bundle of icicles
			var spike := _part(root, _spike(), _ice(), Vector3(0, 0, -0.1), Vector3(0.15, 1.05, 0.15))
			spike.rotation.x = -PI / 2
			for i in 5:
				var side := Vector3.UP.rotated(Vector3.BACK, i * TAU / 5.0)
				var chip := _part(root, _spike(), _ice(), side * 0.12 + Vector3(0, 0, 0.18), Vector3(0.08, 0.55 + 0.12 * (i % 2), 0.08))
				chip.quaternion = Quaternion(Vector3.UP, (Vector3.FORWARD + side * 0.42).normalized())
		"ember":
			_part(root, _ball(1.0, 14, 9), _flame(1.0), Vector3.ZERO, Vector3.ONE * 0.24)
		"foxfire":  # a small blue flame that looks where it goes
			_part(root, _ball(), Effects.glow(Color(0.2, 0.45, 1.0), 0.6), Vector3.ZERO, Vector3(0.3, 0.34, 0.42))
			_part(root, _ball(), Effects.glow(Color(0.85, 0.95, 1.0)), Vector3(0, 0, -0.08), Vector3.ONE * 0.17)
		"can":
			for part: Array in [[Color(0.75, 0.15, 0.2), 0.34, 0.12], [Color(0.75, 0.75, 0.8), 0.4, 0.1]]:
				var tin := CylinderMesh.new()
				tin.top_radius = part[2]
				tin.bottom_radius = part[2]
				tin.height = part[1]
				tin.radial_segments = 8
				_part(root, tin, _dull(part[0], 0.4), Vector3.ZERO, Vector3.ONE)
		"koban":  # an old gold coin, big as a plate
			_part(root, _ball(1.0, 12, 6), _dull(Color(1.0, 0.72, 0.2), 0.6), Vector3.ZERO, Vector3(0.3, 0.07, 0.46))
			_part(root, BoxMesh.new(), _dull(Color(0.6, 0.35, 0.08)), Vector3(0, 0.06, 0), Vector3(0.22, 0.03, 0.06))
		"boulder", "rubble":
			_part(root, rock(1), _stone(), Vector3.ZERO, Vector3.ONE * 0.52)
			_part(root, rock(2), _stone(), Vector3(0.3, 0.22, 0.12), Vector3.ONE * 0.26)
		"air_slash":  # a blade, and its echo
			for echo in 2:
				var blade := _part(root, _crescent(), _wind(0.9 - echo * 0.5), Vector3(0, 0, echo * 0.42), Vector3.ONE * (0.95 - echo * 0.25))
				blade.rotation.z = -0.4
		"soul_drain":
			_ghost(root)
		"clipboard":  # the list, and you are on it now
			_part(root, BoxMesh.new(), _dull(Color(0.42, 0.27, 0.15)), Vector3.ZERO, Vector3(0.62, 0.05, 0.86))
			_part(root, BoxMesh.new(), _dull(Color(0.95, 0.9, 0.75), 0.5), Vector3(0, 0.035, 0.03), Vector3(0.52, 0.02, 0.7))
			_part(root, BoxMesh.new(), Effects.glow(Color(0.8, 0.1, 0.1)), Vector3(0, 0.05, 0.03), Vector3(0.4, 0.01, 0.08))
			_part(root, BoxMesh.new(), _dull(Color(0.6, 0.6, 0.65)), Vector3(0, 0.05, -0.36), Vector3(0.24, 0.06, 0.1))
		"shadow_hand":  # it reaches for you
			var dark := Effects.glow(Color(0.42, 0.02, 0.05))
			_part(root, _ball(), dark, Vector3(0, 0, 0.1), Vector3(0.24, 0.1, 0.26))
			for i in 5:
				var finger := _part(root, _spike(), dark, Vector3(-0.22 + i * 0.11, 0, -0.22 if i in [1, 2, 3] else -0.08), Vector3(0.07, 0.5 if i in [1, 2, 3] else 0.36, 0.07))
				finger.rotation = Vector3(-PI / 2, 0.0, 0.0)
		"splinter":  # a branch it once ran through
			var stick := _part(root, _spike(), _dull(Color(0.42, 0.26, 0.14), 0.5), Vector3.ZERO, Vector3(0.13, 0.95, 0.13))
			stick.rotation.x = -PI / 2
			for i in 4:  # with thorns, and one leaf that held on
				var side := Vector3.UP.rotated(Vector3.BACK, i * 1.9)
				var thorn := _part(root, _spike(), _dull(Color(0.55, 0.36, 0.2), 0.5), side * 0.07 + Vector3(0, 0, 0.32 - 0.17 * i), Vector3(0.06, 0.24, 0.06))
				thorn.quaternion = Quaternion(Vector3.UP, (side + Vector3(0, 0, 0.5)).normalized())
			_part(root, _ball(), _dull(Color(0.3, 0.5, 0.18), 0.5), Vector3(0.08, 0.08, 0.4), Vector3(0.12, 0.03, 0.2))
		"bloodthorn":  # all you see is what comes up behind it
			pass
		_:
			root.free()
			return null
	return root


## What a shot leaves behind it. Added to the shot, so it stops when the shot does.
static func trail(spell: String) -> CPUParticles3D:
	var p: CPUParticles3D
	match spell:
		"spark":
			p = _spray(_gem(), [Color(1, 0.9, 1.2), Color(0.6, 0.4, 1.0), Color(0.3, 0.15, 0.6)], 26, 0.4, 0.09, 0.2, 1.0, Vector3(0, -1.5, 0))
		"fireball", "spice", "cinder", "ember":
			p = _spray(_tongue(), FIRE, 60, 0.42, 0.2, 0.6, 2.4, Vector3(0, 2.5, 0))
			p.direction = Vector3.BACK
			p.spread = 28.0
			p.particle_flag_align_y = true
			var smoke := _spray(_ball(), SMOKE, 16, 0.9, 0.24, 0.1, 0.5, Vector3(0, 1.2, 0), true)
			_stretch(smoke, 0.2)
			p.add_child(smoke)
		"splinter", "clipboard":  # dust and bark
			p = _spray(_ball(), DUST, 12, 0.45, 0.1, 0.1, 0.4, Vector3(0, -1, 0), true)
		"ice", "icicle":
			p = _spray(_ball(), FROST, 24, 0.6, 0.14, 0.05, 0.4, Vector3(0, -0.6, 0), true)
			var flakes := _spray(_gem(), [Color(0.9, 1.0, 1.1), Color(0.55, 0.85, 1.0)], 18, 0.7, 0.055, 0.2, 0.9, Vector3(0, -3, 0))
			_stretch(flakes, 0.12)
			p.add_child(flakes)
		"foxfire":
			p = _spray(_tongue(), [Color(0.8, 1.0, 1.4), Color(0.2, 0.5, 1.2), Color(0.05, 0.1, 0.5)], 26, 0.6, 0.15, 0.2, 0.8, Vector3(0, 2.0, 0))
			p.particle_flag_align_y = true
		"can", "koban":
			p = _spray(_ball(), DUST, 8, 0.35, 0.07, 0.1, 0.3, Vector3(0, -1, 0), true)
		"boulder", "rubble":
			p = _spray(_ball(), DUST, 20, 0.7, 0.24, 0.1, 0.5, Vector3(0, -0.4, 0), true)
			var grit := _spray(rock(3), [Color(0.5, 0.4, 0.3)], 16, 0.6, 0.08, 0.3, 1.4, Vector3(0, -9, 0), false, true)
			_stretch(grit, 0.3)
			p.add_child(grit)
		"air_slash":
			p = _spray(_needle(), BREEZE, 22, 0.32, 1.0, 1.5, 4.0, Vector3.ZERO)
			p.direction = Vector3.BACK
			p.spread = 6.0
			p.particle_flag_align_y = true
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(0.75, 0.15, 0.3)
			return p
		"soul_drain":
			p = _spray(_tongue(), SOUL, 30, 0.8, 0.13, 0.2, 0.7, Vector3(0, 1.6, 0))
			p.particle_flag_align_y = true
		"bloodthorn":  # the ground breaks open
			p = _spray(rock(3), [Color(0.4, 0.3, 0.2)], 26, 0.5, 0.09, 1.0, 2.6, Vector3(0, -9, 0), false, true)
			p.direction = Vector3.UP
			p.spread = 50.0
			p.add_child(_spray(_ball(), DUST, 14, 0.7, 0.24, 0.2, 0.7, Vector3(0, 0.3, 0), true))
		_:
			return Effects.trail(Items.shot(spell).color)
	_stretch(p, 0.12)
	return p


static func impact(parent: Node3D, where: Vector3, spell: String, radius: float) -> void:
	var color: Color = Items.shot(spell).color
	match spell:
		"fireball", "bomb", "spice", "cinder", "ember":
			_explode(parent, where, radius)
		"ice", "icicle", "ice_wall":
			_shatter(parent, where, radius)
		"boulder", "stone_skin", "rubble":
			_crumble(parent, where, radius)
		"air_slash", "whirlwind":
			_gust(parent, where, radius)
		"soul_drain":
			_haunt(parent, where, radius)
		"snowball":
			_once(parent, where, _spray(_ball(), [Color(0.9, 0.96, 1.0), Color(0.7, 0.85, 1.0)], 22, 0.7, 0.1, 1.5, 4.0, Vector3(0, -9, 0), false, true))
			_once(parent, where, _round(_spray(_ball(), FROST, 9, 0.7, 0.3, 0.3, 1.0, Vector3.ZERO, true), 0.2))
		"spark":
			twinkle(parent, where, color, radius)
		"bloodthorn":
			Plants.thicket(parent, where + Vector3.DOWN * Projectile.ROOTS, radius)
			_once(parent, where, _spray(_petal(), PETALS, 26, 1.1, 0.12, radius * 1.5, radius * 3.5, Vector3(0, -3.5, 0)))
			_flash(parent, where, color, 3.0)
		"briar", "snapjaw":  # leaves and petals fly
			_once(parent, where, _round(_spray(_petal(), LEAVES, 26, 0.9, 0.12, 0.8, 2.6, Vector3(0, -3, 0)), 0.45 * radius))
			_once(parent, where, _round(_spray(_petal(), PETALS, 9, 1.1, 0.1, 0.8, 2.2, Vector3(0, -2.5, 0)), 0.45 * radius))
		"heal":  # green flames climb up around you
			_once(parent, where + Vector3.DOWN * 0.6, _circle(_spray(_tongue(), GREEN_FIRE, 34, 0.8, 0.17, 1.2, 2.8, Vector3(0, 1.0, 0)), 0.6, 8.0))
			_flash(parent, where, color, 4.0)
		"hotfoot":  # fire runs out from under your shoes
			_once(parent, where + Vector3.UP * 0.1, _circle(_spray(_tongue(), FIRE, 40, 0.6, 0.2, 1.0, 3.0, Vector3(0, 2.0, 0)), 0.5, 60.0))
			_flash(parent, where + Vector3.UP * 0.4, color, 4.0)
		"skate":
			_once(parent, where + Vector3.UP * 0.15, _circle(_spray(_ball(), FROST, 20, 0.7, 0.28, 0.5, 1.4, Vector3.ZERO, true), 0.5, 80.0))
			_once(parent, where + Vector3.UP * 0.15, _circle(_spray(_gem(), [Color(0.95, 1.05, 1.1), Color(0.5, 0.8, 1.0)], 24, 0.8, 0.06, 1.0, 3.0, Vector3(0, -4, 0)), 0.5, 40.0))
		"cloak":
			_once(parent, where, _round(_spray(_ball(), SHADE, 34, 1.0, 0.42, 0.4, 1.6, Vector3(0, 0.6, 0), true), 0.5))
		"leap":  # like jumping out of a pond
			_once(parent, where + Vector3.UP * 0.1, _circle(_spray(_tongue(), [Color(0.8, 1.2, 0.5), Color(0.3, 0.85, 0.25), Color(0.1, 0.4, 0.15)], 30, 0.7, 0.1, 2.5, 4.5, Vector3(0, -10, 0)), 0.4, 22.0))
			Effects.shockwave(parent, where, color, 1.3)
		"blink":  # here one moment
			_once(parent, where, _round(_spray(_needle(), [Color(1.2, 0.8, 1.3), Color(0.75, 0.3, 1.0), Color(0.3, 0.05, 0.5)], 26, 0.45, 0.9, 0.5, 5.0, Vector3.ZERO), 0.45, Vector3.UP, 4.0))
			twinkle(parent, where, color, 0.8)
		"swap":
			_once(parent, where, _round(_spray(_ball(), SHADE, 20, 0.8, 0.36, 0.3, 1.2, Vector3(0, 0.8, 0), true), 0.4))
			_gust(parent, where, 0.9, Color(0.8, 0.3, 0.9))
		_:
			Effects.burst(parent, where, color, radius)


## Round the ankles while Hotfoot lasts.
static func burning_feet() -> Node3D:
	var feet := Node3D.new()
	var fire := _circle(_spray(_tongue(), FIRE, 34, 0.4, 0.17, 0.6, 1.8, Vector3(0, 2.0, 0)), 0.24, 20.0)
	fire.position.y = 0.12
	feet.add_child(fire)
	var light := OmniLight3D.new()
	light.position.y = 0.5
	light.light_color = FIRE[1] / 1.35
	light.light_energy = 2.0
	light.omni_range = 3.5
	feet.add_child(light)
	return feet


## One burning step: a scorched sole with flames on it.
static func footprint(left: bool, lit: bool) -> Node3D:
	var step := Node3D.new()
	var side := -0.13 if left else 0.13
	for part: Array in [[0.15, -0.07, 1.35], [0.1, 0.17, 1.0]]:
		for glowing: bool in [false, true]:
			var sole := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.height = 0.015 if glowing else 0.01
			mesh.top_radius = part[0] * (1.0 if glowing else 1.5)
			mesh.bottom_radius = mesh.top_radius
			mesh.radial_segments = 9
			sole.mesh = mesh
			sole.material_override = Effects.glow(Color(1.0, 0.3, 0.04) if glowing else Color(0.05, 0.02, 0.02))
			sole.position = Vector3(side, 0.015, part[1])
			sole.scale.z = part[2]
			sole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			step.add_child(sole)
	var fire := _circle(_spray(_tongue(), FIRE, 12, 0.55, 0.19, 0.5, 1.5, Vector3(0, 1.2, 0)), 0.2, 14.0)
	fire.position = Vector3(side, 0.05, 0)
	step.add_child(fire)
	if lit:
		var light := OmniLight3D.new()
		light.position.y = 0.4
		light.light_color = FIRE[1] / 1.35
		light.light_energy = 1.4
		light.omni_range = 2.6
		step.add_child(light)
	return step


## Rocks thrown up out of the ground, all round a circle.
static func erupt(parent: Node3D, where: Vector3, radius: float) -> void:
	_once(parent, where, _circle(_spray(rock(3), [Color(0.5, 0.4, 0.3)], 34, 0.9, 0.17, 3.0, 6.0, Vector3(0, -14, 0), false, true), radius, 18.0))
	_once(parent, where, _circle(_spray(_ball(), DUST, 26, 1.0, 0.45, 0.5, 1.6, Vector3(0, 0.5, 0), true), radius, 40.0))


static func twinkle(parent: Node3D, where: Vector3, color: Color, radius: float) -> void:
	var star := Node3D.new()
	parent.add_child(star)
	star.global_position = where
	star.rotation = Vector3(randf(), randf(), randf()) * TAU
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		_part(star, _gem(), Effects.glow(color), Vector3.ZERO, Vector3.ONE * 0.08 + axis)
	star.scale = Vector3.ONE * 0.2
	var tween := star.create_tween()
	tween.tween_property(star, "scale", Vector3.ONE * radius * 1.3, 0.09)
	tween.tween_property(star, "scale", Vector3.ONE * 0.01, 0.16)
	tween.tween_callback(star.queue_free)
	_once(parent, where, _spray(_gem(), [Color(1.2, 1.1, 1.3), color, color * 0.4], 16, 0.5, 0.08, radius * 2.0, radius * 4.0, Vector3(0, -4, 0)))
	_flash(parent, where, color, 4.0)


# --- One for each element ---

static func _explode(parent: Node3D, where: Vector3, radius: float) -> void:
	var fire := _flame(0.0)
	var ball := _part(parent, _ball(1.0, 20, 14), fire, Vector3.ZERO, Vector3.ONE * radius * 0.35)
	ball.global_position = where
	ball.rotation = Vector3(-PI / 2, 0, 0)  # the tongues stream upwards
	var tween := ball.create_tween().set_parallel()
	tween.tween_property(ball, "scale", Vector3.ONE * radius * 0.78, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_method(func(v: float) -> void: fire.set_shader_parameter("burnt", v), 0.0, 1.0, 0.4).set_delay(0.08)
	tween.chain().tween_callback(ball.queue_free)
	var flames := _spray(_tongue(), FIRE, 44, 0.75, 0.09 * radius + 0.08, radius * 0.8, radius * 2.4, Vector3(0, 3.5, 0))
	flames.direction = Vector3.UP
	flames.spread = 75.0
	flames.particle_flag_align_y = true
	_once(parent, where, flames)
	_once(parent, where, _spray(_gem(), [Color(1.4, 0.9, 0.3), Color(1.2, 0.35, 0.05), Color(0.3, 0.05, 0.02)], 26, 1.0, 0.055, radius * 1.5, radius * 3.6, Vector3(0, -5, 0)))
	_once(parent, where + Vector3.UP * 0.3, _round(_spray(_ball(), SMOKE, 14, 1.5, 0.26 * radius, 0.3, 1.2, Vector3(0, 1.4, 0), true), radius * 0.35))
	_flash(parent, where, Color(1.0, 0.5, 0.15), 8.0)


## A flower of ice shoots up where it hits, stands a moment and is gone.
static func _shatter(parent: Node3D, where: Vector3, radius: float) -> void:
	for i in 11:
		var way := Vector3(sin(i * 2.4), randf_range(0.1, 1.3), cos(i * 2.4)).normalized()
		var long := radius * randf_range(0.55, 1.05)
		var spike := _part(parent, _spike(), _ice(), Vector3.ZERO, Vector3(0.12, 0.01, 0.12))
		spike.quaternion = Quaternion(Vector3.UP, way)
		spike.global_position = where
		var wide := randf_range(0.08, 0.15)
		var tween := spike.create_tween()
		tween.tween_property(spike, "scale", Vector3(wide, long, wide), 0.07)
		tween.parallel().tween_property(spike, "global_position", where + way * long * 0.5, 0.07)
		tween.tween_interval(randf_range(0.25, 0.45))
		tween.tween_property(spike, "scale", Vector3(0.01, long * 0.6, 0.01), 0.2)
		tween.tween_callback(spike.queue_free)
	_once(parent, where, _spray(_gem(), [Color(0.7, 0.92, 1.0), Color(0.45, 0.75, 0.95)], 28, 0.8, 0.085, radius * 1.5, radius * 4.0, Vector3(0, -11, 0), false, true))
	_once(parent, where, _round(_spray(_ball(), FROST, 14, 0.9, 0.4, 0.3, 1.2, Vector3(0, -0.3, 0), true), radius * 0.4))
	_flash(parent, where, Color(0.45, 0.85, 1.0), 4.0)


static func _crumble(parent: Node3D, where: Vector3, radius: float) -> void:
	var chunks := _spray(rock(3), [Color(0.52, 0.42, 0.31)], 22, 0.95, 0.2, radius * 1.4, radius * 3.4, Vector3(0, -13, 0), false, true)
	chunks.direction = Vector3.UP
	chunks.spread = 80.0
	_once(parent, where, chunks)
	_once(parent, where, _round(_spray(_ball(), DUST, 22, 1.1, 0.42, 0.6, 2.2, Vector3(0, 0.4, 0), true), radius * 0.35))


static func _gust(parent: Node3D, where: Vector3, radius: float, color := Color(0.7, 1.0, 0.85)) -> void:
	for i in 5:
		var air := _wind(0.8, color)
		var blade := _part(parent, _crescent(), air, Vector3.ZERO, Vector3.ONE * radius * 0.3)
		blade.global_position = where + Vector3.UP * (i - 2) * 0.24
		blade.rotation = Vector3(randf_range(-0.35, 0.35), i * 2.5, randf_range(-0.35, 0.35))
		var tween := blade.create_tween().set_parallel()
		tween.tween_property(blade, "rotation:y", blade.rotation.y + 4.5, 0.5).set_ease(Tween.EASE_OUT)
		tween.tween_property(blade, "scale", Vector3.ONE * radius * randf_range(0.9, 1.3), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(air, "albedo_color:a", 0.0, 0.35).set_delay(0.15)
		tween.chain().tween_callback(blade.queue_free)
	var streaks := _spray(_needle(), [Color(color, 0.8), Color(color, 0.0)], 18, 0.4, 0.8, radius * 2.0, radius * 4.5, Vector3.ZERO)
	streaks.particle_flag_align_y = true
	_once(parent, where, streaks)


## It lets go of you and goes up, howling.
static func _haunt(parent: Node3D, where: Vector3, radius: float) -> void:
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = where
	_ghost(root, true)
	var camera := parent.get_viewport().get_camera_3d()
	if camera:  # its face to you
		var way := (camera.global_position - where) * Vector3(1, 0, 1)
		root.rotation = Vector3(0, atan2(-way.x, -way.z), 0)
	var tween := root.create_tween().set_parallel()
	tween.tween_property(root, "global_position", where + Vector3.UP * 1.7, 0.9).set_ease(Tween.EASE_OUT)
	tween.tween_property(root, "scale", Vector3.ONE * (1.0 + radius * 0.6), 0.9)
	for part in root.get_children():
		if part is MeshInstance3D and part.material_override is ShaderMaterial:
			tween.tween_method(func(v: float) -> void: part.material_override.set_shader_parameter("faded", v), 0.0, 1.0, 0.7).set_delay(0.2)
		elif part is MeshInstance3D:
			tween.tween_property(part, "scale", Vector3.ONE * 0.001, 0.25).set_delay(0.6)
	tween.chain().tween_callback(root.queue_free)
	var souls := _circle(_spray(_tongue(), SOUL, 30, 1.0, 0.17, 0.6, 1.8, Vector3(0, 1.5, 0)), radius * 0.6, 25.0)
	souls.tangential_accel_min = 4.0
	souls.tangential_accel_max = 8.0
	_once(parent, where + Vector3.DOWN * 0.3, souls)
	_once(parent, where, _round(_spray(_ball(), SHADE, 14, 0.8, 0.36, 0.3, 1.0, Vector3(0, 0.6, 0), true), radius * 0.4))


# --- Building blocks ---

static func _ghost(root: Node3D, upright := false) -> void:
	var tail_mesh := CylinderMesh.new()
	tail_mesh.top_radius = 0.03
	tail_mesh.bottom_radius = 0.27
	tail_mesh.height = 1.1
	tail_mesh.radial_segments = 10
	tail_mesh.rings = 8
	tail_mesh.cap_top = false
	tail_mesh.cap_bottom = false
	for part: Array in [[_ball(1.0, 12, 8), Vector3.ZERO, Vector3(0.3, 0.33, 0.3), 0.0], [tail_mesh, Vector3(0, -0.55, 0) if upright else Vector3(0, 0, 0.55), Vector3.ONE, 0.22]]:
		var pale := ShaderMaterial.new()
		pale.shader = preload("res://shaders/ghost.gdshader")
		pale.set_shader_parameter("sway", part[3])
		var node := _part(root, part[0], pale, part[1], part[2])
		if part[3] > 0.0:
			node.rotation.x = PI if upright else PI / 2  # hangs down, or streams off the back
	var dark := Effects.glow(Color(0.01, 0, 0.02))
	for side: float in [-1.0, 1.0]:
		_part(root, _ball(), dark, Vector3(side * 0.12, 0.07, -0.25), Vector3(0.075, 0.11, 0.06))
	_part(root, _ball(), dark, Vector3(0, -0.13, -0.24), Vector3(0.07, 0.11, 0.06))


static func _part(root: Node3D, mesh: Mesh, material: Material, where: Vector3, size: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = where
	node.scale = size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node


static func _spray(mesh: Mesh, colors: Array, amount: int, life: float, size: float, slow: float, fast: float, pull: Vector3, swells := false, lit := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	if lit:
		skin.emission_enabled = true  # so it keeps its colour in purple light
		skin.emission = colors[0] * 0.22
	else:
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if colors.any(func(c: Color) -> bool: return c.a < 1.0):
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.mesh = mesh
	p.material_override = skin
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return float(i) / maxi(1, colors.size() - 1)))
	ramp.colors = PackedColorArray(colors)
	p.color_ramp = ramp
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.45 if swells else 1.0))
	if not swells:
		curve.add_point(Vector2(0.55, 0.75))
	curve.add_point(Vector2(1, 1.0 if swells else 0.0))
	p.scale_amount_curve = curve
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.3
	p.amount = amount
	p.lifetime = life
	p.spread = 180.0
	p.initial_velocity_min = slow
	p.initial_velocity_max = fast
	p.gravity = pull
	if not swells:
		p.angle_max = 360.0
	return p


## A fast shot moves further in one frame than its trail is wide, so spread the trail out along the way.
static func _stretch(p: CPUParticles3D, wide: float) -> void:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(wide, wide, 0.25)


static func _circle(p: CPUParticles3D, radius: float, spread: float) -> CPUParticles3D:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.1
	p.emission_ring_radius = radius
	p.emission_ring_inner_radius = radius * 0.6
	p.direction = Vector3.UP
	p.spread = spread
	p.angle_max = 0.0
	return p


static func _round(p: CPUParticles3D, radius: float, way := Vector3.ZERO, spread := 180.0) -> CPUParticles3D:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	if way:
		p.direction = way
		p.spread = spread
		p.angle_max = 0.0
	return p


static func _once(parent: Node3D, where: Vector3, p: CPUParticles3D) -> void:
	p.one_shot = true
	p.explosiveness = 0.92
	p.position = where  # before it starts, or the first bits come out in the middle of the arena
	parent.add_child(p)
	p.create_tween().tween_callback(p.queue_free).set_delay(p.lifetime * 2.0)


static func _flash(parent: Node3D, where: Vector3, color: Color, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 8.0
	light.position = where
	parent.add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.4)
	tween.tween_callback(light.queue_free)


static func _flame(tail: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	m.set_shader_parameter("tail", tail)
	return m


static func _ice() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.88, 1.0)
	m.roughness = 0.12
	m.emission_enabled = true
	m.emission = Color(0.12, 0.45, 0.8)
	m.emission_energy_multiplier = 0.8
	return m


static func _stone() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.4, 0.3)
	m.roughness = 1.0
	m.emission_enabled = true  # so it stays brown in purple light
	m.emission = Color(0.09, 0.06, 0.035)
	return m


static func _wind(alpha: float, color := Color(0.7, 1.0, 0.85)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(color * 1.1, alpha)
	return m


static func _ball(radius := 1.0, segments := 8, rings := 4) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	return mesh


static func _dull(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	m.emission_enabled = glow > 0.0
	m.emission = color
	m.emission_energy_multiplier = glow
	return m


## Eight flat sides.
static func _gem() -> SphereMesh:
	return _ball(1.0, 4, 1)


static func _petal() -> SphereMesh:
	var mesh := _ball(0.5, 4, 1)
	mesh.height = 2.0
	return mesh


static func _spike() -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 1.0
	mesh.height = 1.0
	mesh.radial_segments = 5
	mesh.rings = 0
	return mesh


## One lick of flame: a drop, pointing up.
static func _tongue() -> ArrayMesh:
	var shape := _ball(0.75, 6, 6).get_mesh_arrays()
	var points: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var up := maxf(0.0, points[i].y / 0.75)
		points[i] = Vector3(points[i].x * (1.0 - 0.45 * up), points[i].y * (1.0 + 1.5 * up), points[i].z * (1.0 - 0.45 * up))
	shape[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shape)
	return mesh


static func _needle() -> CylinderMesh:
	var mesh := _spike()
	mesh.bottom_radius = 0.025
	mesh.radial_segments = 3
	return mesh


## A blade of wind: round at the front (-Z), pointed at both ends and thickest in the middle.
static func _crescent() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 14
	for i in steps:
		var ring: Array[Vector3] = []
		for k in 2:
			var t := float(i + k) / steps * 2.0 - 1.0
			var a := t * 1.45
			var way := Vector3(sin(a), 0, -cos(a))
			var thick := cos(t * PI / 2.0)
			ring.append(way)
			ring.append(way * (1.0 - 0.42 * thick) + Vector3.UP * 0.1 * thick)
			ring.append(way * (1.0 - 0.42 * thick) + Vector3.DOWN * 0.1 * thick)
		for corner: int in [0, 3, 1, 1, 3, 4, 0, 2, 3, 2, 5, 3, 1, 4, 2, 2, 4, 5]:
			tool.add_vertex(ring[corner])
	return tool.commit()


## A rough lump with flat faces, a little different for every seed.
static func rock(which: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = which
	var ball := _ball(1.0, 7, 4).get_mesh_arrays()
	var points: PackedVector3Array = ball[Mesh.ARRAY_VERTEX]
	var moved := {}  # corners that lie on the same spot have to stay together
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for i: int in ball[Mesh.ARRAY_INDEX]:
		var key := (points[i] * 50.0).round()
		if not moved.has(key):
			moved[key] = points[i] * rng.randf_range(0.72, 1.12)
		tool.set_color(Color.WHITE)
		tool.add_vertex(moved[key])
	tool.generate_normals()
	return tool.commit()
