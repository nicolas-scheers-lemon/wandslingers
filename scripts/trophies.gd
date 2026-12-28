class_name Trophies
## What you bring home from each arena the first time you win a duel there. It stands over the fire in the hall.
## Win ten times and it turns to gold. Built standing on (0, 0, 0), facing -Z, about half a metre tall.

const GOLD_AT := 10


static func build(parent: Node3D, arena: int, wins: int) -> void:
	var foot := Items._tube(0.17, 0.2, 0.07, 10)
	if wins <= 0:  # an empty foot, waiting
		Items._put(parent, foot, Items._matte(Color(0.12, 0.08, 0.07)), Vector3(0, 0.035, 0))
		return
	Items._put(parent, foot, Items._matte(Color(0.3, 0.18, 0.12)), Vector3(0, 0.035, 0))
	Items._put(parent, Items._tube(0.172, 0.172, 0.015, 10), Items._matte(Color(0.7, 0.5, 0.2)), Vector3(0, 0.07, 0))
	var thing := Node3D.new()
	thing.position.y = 0.075
	parent.add_child(thing)
	match arena:
		0: _moon(thing)
		1: _wisp(thing)
		2: _skull(thing)
		3: _globe(thing)
		4: _kebab(thing)
		5: _helmet(thing)
	if wins >= GOLD_AT:
		_gild(thing)


## Moon Ring: a piece of the moon in a ring of mushrooms.
static func _moon(to: Node3D) -> void:
	var stone := _soft(Color(0.8, 0.8, 0.95), 0.45)
	Items._put(to, Items._ball(0.17), stone, Vector3(0, 0.26, 0))
	for spot: Vector3 in [Vector3(0.05, 0.06, -0.14), Vector3(-0.08, -0.03, -0.135), Vector3(0.09, -0.07, -0.115), Vector3(-0.05, 0.11, -0.11), Vector3(0.02, -0.12, -0.11)]:
		Items._put(to, Items._ball(0.034), Items._matte(Color(0.4, 0.42, 0.55)), Vector3(0, 0.26, 0) + spot)
	for i in 7:
		var way := Vector3(sin(TAU * i / 7.0), 0, cos(TAU * i / 7.0)) * 0.125
		var tall := 0.07 + 0.03 * (i % 3)
		Items._put(to, Items._tube(0.011, 0.015, tall), Items._matte(Color(0.8, 0.75, 0.65)), way + Vector3.UP * tall / 2.0)
		Items._put(to, Items._ball(0.038), _soft(Color(0.55, 0.3, 0.95), 0.9), way + Vector3.UP * tall, Vector3.ZERO, Vector3(1, 0.6, 1))


## Witchwood: a wisp in a jar. It is not happy about it.
static func _wisp(to: Node3D) -> void:
	Items._put(to, Items._tube(0.145, 0.145, 0.3, 12), _glass(Color(0.55, 0.9, 0.7, 0.2)), Vector3(0, 0.15, 0))
	Items._put(to, Items._tube(0.11, 0.145, 0.05, 12), _glass(Color(0.55, 0.9, 0.7, 0.25)), Vector3(0, 0.325, 0))
	Items._put(to, Items._tube(0.105, 0.105, 0.07, 10), Items._matte(Color(0.5, 0.34, 0.2)), Vector3(0, 0.37, 0))
	Items._put(to, Items._tube(0.135, 0.14, 0.03, 10), Items._matte(Color(0.22, 0.32, 0.14)), Vector3(0, 0.02, 0))
	var fire := Effects.glow(Color(0.35, 1.0, 0.5))
	Items._put(to, Items._ball(0.062), fire, Vector3(0, 0.15, 0))
	Items._put(to, Items._tube(0.0, 0.05, 0.12, 7), fire, Vector3(0.012, 0.22, 0), Vector3(0, 0, -10))
	for side: float in [-1.0, 1.0]:
		Items._put(to, Items._ball(0.013), Items._matte(Color(0.03, 0.05, 0.04)), Vector3(0.024 * side, 0.155, -0.06))
		Items._put(to, BoxMesh.new(), Items._matte(Color(0.03, 0.05, 0.04)), Vector3(0.026 * side, 0.18, -0.055), Vector3(0, 0, 22 * side), Vector3(0.035, 0.009, 0.01))


## High Moon: the skull of a longhorn, with a sheriff's star between its eyes.
static func _skull(to: Node3D) -> void:
	var bone := Items._matte(Color(0.86, 0.79, 0.64))
	var dark := Items._matte(Color(0.05, 0.03, 0.03))
	Items._put(to, Items._tube(0.02, 0.03, 0.12), Items._matte(Color(0.3, 0.18, 0.12)), Vector3(0, 0.05, 0.03))
	Items._put(to, Items._ball(0.12), bone, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1.05, 0.85, 0.75))
	Items._put(to, Items._tube(0.1, 0.055, 0.22, 7), bone, Vector3(0, 0.18, -0.025), Vector3(8, 0, 0), Vector3(1, 1, 0.75))
	for side: float in [-1.0, 1.0]:
		Items._put(to, Items._ball(0.034), dark, Vector3(0.066 * side, 0.265, -0.075), Vector3(0, 0, 25 * side), Vector3(1, 1.25, 0.5))
		Items._put(to, Items._ball(0.013), dark, Vector3(0.02 * side, 0.095, -0.065), Vector3.ZERO, Vector3(1, 1.7, 0.6))
		var from := Vector3(0.1 * side, 0.33, 0)
		for bend: Array in [[Vector3(0.2 * side, 0.35, 0), 0.036, 0.03], [Vector3(0.27 * side, 0.42, -0.01), 0.03, 0.02], [Vector3(0.28 * side, 0.52, -0.03), 0.02, 0.003]]:
			_horn(to, bone if bend[2] > 0.01 else dark, from, bend[0], bend[1], bend[2])
			from = bend[0]
	var brass := _soft(Color(0.95, 0.68, 0.2), 0.35)
	for i in 5:
		var way := Vector3.UP.rotated(Vector3.BACK, TAU * i / 5.0)
		Items._put(to, Items._tube(0.0, 0.022, 0.055, 4), brass, Vector3(0, 0.345, -0.092) + way * 0.032, Vector3(0, 0, i * 72), Vector3(1, 1, 0.35))
		Items._put(to, Items._ball(0.008), brass, Vector3(0, 0.345, -0.092) + way * 0.06)


static func _horn(to: Node3D, bone: Material, from: Vector3, end: Vector3, wide: float, narrow: float) -> void:
	var way := end - from
	var turn := Basis(Quaternion(Vector3.UP, way.normalized())).get_euler() * 180.0 / PI
	Items._put(to, Items._tube(narrow, wide, way.length() * 1.1, 7), bone, (from + end) / 2.0, turn)


## Rimehold: the college in a snow globe.
static func _globe(to: Node3D) -> void:
	var rock := _soft(Color(0.38, 0.45, 0.62), 0.3)
	var snow := _soft(Color(0.85, 0.92, 1.0), 0.25)
	Items._put(to, Items._tube(0.13, 0.16, 0.06, 12), Items._matte(Color(0.16, 0.14, 0.2)), Vector3(0, 0.03, 0))
	Items._put(to, Items._ball(0.185), _glass(Color(0.6, 0.85, 1.0, 0.16)), Vector3(0, 0.22, 0))
	Items._put(to, Items._ball(0.15), snow, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	Items._put(to, Items._tube(0.034, 0.042, 0.2), rock, Vector3(0, 0.23, 0.02))
	Items._put(to, Items._tube(0.0, 0.05, 0.06), snow, Vector3(0, 0.355, 0.02))
	Items._put(to, Items._ball(0.013), Effects.glow(Color(0.35, 0.8, 1.0)), Vector3(0, 0.285, -0.022))
	for side: float in [-1.0, 1.0]:
		Items._put(to, Items._tube(0.022, 0.026, 0.1), rock, Vector3(0.08 * side, 0.18, 0))
		Items._put(to, Items._tube(0.0, 0.033, 0.04), snow, Vector3(0.08 * side, 0.25, 0))
		Items._put(to, BoxMesh.new(), rock, Vector3(0.045 * side, 0.165, 0), Vector3.ZERO, Vector3(0.08, 0.05, 0.025))
	for i in 14:
		var way := Vector3(sin(i * 2.4), 0.9 * sin(i * 1.7), cos(i * 2.4)).normalized() * (0.1 + 0.05 * absf(sin(i * 3.1)))
		Items._put(to, Items._ball(0.007), snow, Vector3(0, 0.25, 0) + way)


## Hexenkiez: never eaten, never cold.
static func _kebab(to: Node3D) -> void:
	var held := Node3D.new()
	held.position = Vector3(0, 0.23, 0)
	held.rotation_degrees = Vector3(0, 0, 8)
	held.scale = Vector3.ONE * 1.1
	to.add_child(held)
	Items.build(held, "kebab", 4)
	for side: float in [-1.0, 1.0]:  # a little rack to stand in
		Items._put(to, Items._tube(0.012, 0.012, 0.16), Items._matte(Color(0.7, 0.5, 0.2)), Vector3(0.09 * side, 0.07, 0), Vector3(0, 0, -14 * side))


## Spellosseum: the helmet of somebody who came second.
static func _helmet(to: Node3D) -> void:
	var bronze := _soft(Color(0.72, 0.44, 0.18), 0.2)
	var dark := Items._matte(Color(0.03, 0.02, 0.02))
	Items._put(to, Items._tube(0.03, 0.05, 0.1), Items._matte(Color(0.3, 0.18, 0.12)), Vector3(0, 0.05, 0))
	Items._put(to, Items._ball(0.145), bronze, Vector3(0, 0.27, 0))
	Items._put(to, Items._tube(0.145, 0.115, 0.17, 10), bronze, Vector3(0, 0.175, 0))
	Items._put(to, Items._tube(0.205, 0.205, 0.018, 14), bronze, Vector3(0, 0.255, -0.01), Vector3(-8, 0, 0))
	for side: float in [-1.0, 1.0]:
		Items._put(to, BoxMesh.new(), dark, Vector3(0.052 * side, 0.205, -0.122), Vector3(0, -22 * side, 0), Vector3(0.065, 0.045, 0.03))
	for i in 3:
		Items._put(to, BoxMesh.new(), dark, Vector3(0, 0.15 - i * 0.024, -0.122), Vector3.ZERO, Vector3(0.08, 0.009, 0.02))
	for i in 6:  # the crest runs from front to back
		var angle := -1.0 + i * 0.4
		Items._put(to, BoxMesh.new(), _soft(Color(0.7, 0.07, 0.12), 0.35), Vector3(0, 0.27 + cos(angle) * 0.185, sin(angle) * 0.185), Vector3(rad_to_deg(angle), 0, 0), Vector3(0.045, 0.11, 0.085))


static func _gild(thing: Node3D) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.7, 0.2)
	gold.metallic = 0.55
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(0.9, 0.5, 0.08)
	gold.emission_energy_multiplier = 0.35
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var skin := part.material_override as StandardMaterial3D
		if skin and (skin.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or skin.albedo_color.get_luminance() < 0.02):
			continue  # glass stays glass, and eyes stay dark
		var worn := part.material_override as ShaderMaterial
		if worn and worn.get_shader_parameter("color") is Color and (worn.get_shader_parameter("color") as Color).get_luminance() < 0.02:
			continue
		part.material_override = gold


static func _soft(color: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = glow
	return m


static func _glass(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	return m
