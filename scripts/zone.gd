class_name Zone
extends Node3D
## A spell that stays in the arena: the Ring of Fire or the Ice Wall.
## It exists on every machine, but only the server burns, blocks shots and ends it.

const BURN_EVERY := 0.5

var game: Game
var spell := ""
var caster := 0
var id := 0
var power := 1.0
var _life := 0.0
var _burn := 0.0


func _ready() -> void:
	var data: Dictionary = Spells.DATA[spell]
	_life = data.duration * (power if spell == "ice_wall" else 1.0)
	if spell == "ice_wall":
		_build_wall(data)
	else:
		_build_ring(data)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_life -= delta
	if _life <= 0.0:
		game.server_remove_zone(id)
	elif spell == "fire_ring":
		_burn_things(delta)


func _burn_things(delta: float) -> void:
	var data: Dictionary = Spells.DATA.fire_ring
	game.server_burn_projectiles(caster, global_position, data.radius)
	_burn -= delta
	if _burn > 0.0:
		return
	for enemy in game.foes_of(caster):
		if enemy.global_position.distance_to(global_position) < data.radius:
			_burn = BURN_EVERY
			game._server_damage(enemy, data.damage * BURN_EVERY * power, power > 1.25)


func _build_ring(data: Dictionary) -> void:
	for layer: Array in [[Color(1.0, 0.35, 0.05), 0.2, 150], [Color(1.0, 0.8, 0.25), 0.11, 90]]:
		var flames := Effects._particles(layer[0], layer[1])
		flames.amount = layer[2]
		flames.lifetime = 0.7
		flames.preprocess = 0.3
		flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		flames.emission_ring_axis = Vector3.UP
		flames.emission_ring_height = 0.1
		flames.emission_ring_radius = data.radius
		flames.emission_ring_inner_radius = data.radius - 0.25
		flames.direction = Vector3.UP
		flames.spread = 12.0
		flames.gravity = Vector3.ZERO
		flames.initial_velocity_min = 1.2
		flames.initial_velocity_max = 2.8
		add_child(flames)
	var light := OmniLight3D.new()
	light.position.y = 1.0
	light.light_color = data.color
	light.light_energy = 3.5
	light.omni_range = data.radius * 2.5
	add_child(light)


func _build_wall(data: Dictionary) -> void:
	var size: Vector3 = data.size
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("zone", id)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position.y = size.y / 2.0
	body.add_child(shape)
	add_child(body)
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.6, 0.88, 1.0, 0.8)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.emission_enabled = true
	ice.emission = Color(0.2, 0.5, 0.8)
	ice.emission_energy_multiplier = 0.5
	ice.roughness = 0.15
	var rng := RandomNumberGenerator.new()
	rng.seed = id
	var count := 8
	for i in count:
		var spike := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 5
		mesh.bottom_radius = 0.42
		mesh.top_radius = 0.16
		mesh.height = size.y * rng.randf_range(0.92, 1.25)
		spike.mesh = mesh
		spike.material_override = ice
		spike.position = Vector3((float(i) / (count - 1) - 0.5) * (size.x - 0.5), mesh.height / 2.0, rng.randf_range(-0.08, 0.08))
		spike.rotation = Vector3(0, rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
		add_child(spike)
		var top := spike.position.y
		spike.position.y = -top
		create_tween().tween_property(spike, "position:y", top, 0.18 + rng.randf() * 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
