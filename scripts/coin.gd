class_name Coin
extends Node3D
## A coin on the floor of the lair. Walk close and it hops into your purse.

const PULL := 2.2  # metres
const GRAB := 0.6

var game: Game
var velocity := Vector3.ZERO
var picked_up := Callable()  # called when taken, for coins that should not come back at once
var _age := 0.0
var _resting := false
var _body := MeshInstance3D.new()


func _ready() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.14
	mesh.bottom_radius = 0.14
	mesh.height = 0.04
	mesh.radial_segments = 10
	_body.mesh = mesh
	_body.rotation.x = PI / 2.0
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.76, 0.2)
	gold.metallic = 0.3
	gold.roughness = 0.35
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.6, 0.1)
	gold.emission_energy_multiplier = 0.7
	_body.material_override = gold
	add_child(_body)
	rotation.y = randf() * TAU


func _physics_process(delta: float) -> void:
	_age += delta
	rotate_y(delta * 3.0)
	var me := game.local_player()
	# Fresh coins spill out first, so you can see what you won.
	if me and _age > 0.5:
		var purse := me.global_position + Vector3.UP * 0.7
		var distance := global_position.distance_to(purse)
		if distance < GRAB:
			if picked_up.is_valid():
				picked_up.call()
			game.earn(1)
			queue_free()
			return
		if distance < PULL:
			_resting = false
			velocity = Vector3.ZERO
			global_position = global_position.move_toward(purse, delta * 9.0)
			return
	if _resting:
		return
	velocity.y -= 14.0 * delta
	var step := velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step + step.normalized() * 0.18, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position += step
	elif hit.normal.y > 0.6 and velocity.length() < 2.5:
		_resting = true
		global_position = hit.position + Vector3.UP * 0.18
	else:
		velocity = velocity.bounce(hit.normal) * 0.45
