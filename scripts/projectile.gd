class_name Projectile
extends Node3D
## Flies on every machine, but only the server decides what it hits.

var game: Game
var spell := ""
var caster := 0
var id := 0
var accuracy := 0.0
var velocity := Vector3.ZERO
var _life := 3.5
var _body: MeshInstance3D


func _ready() -> void:
	var color: Color = Spells.DATA[spell].color
	_life = Spells.DATA[spell].get("life", _life)
	var body := MeshInstance3D.new()
	_body = body
	body.material_override = Effects.glow(color)
	if spell == "ice":
		var shard := CylinderMesh.new()
		shard.top_radius = 0.0
		shard.bottom_radius = 0.15
		shard.height = 0.9
		shard.radial_segments = 6
		body.mesh = shard
		body.rotation.x = -PI / 2
	elif spell == "air_slash":
		var ring := TorusMesh.new()
		ring.inner_radius = 0.42
		ring.outer_radius = 0.55
		body.mesh = ring
		body.scale = Vector3(1.3, 1, 0.5)
	elif spell == "boulder":
		var rock := SphereMesh.new()
		rock.radius = 0.5
		rock.height = 0.9
		rock.radial_segments = 7
		rock.rings = 3
		body.mesh = rock
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.48, 0.4, 0.34)
		body.material_override = stone
	else:
		var ball := SphereMesh.new()
		ball.radius = 0.17 if spell == "spark" else 0.32
		ball.height = ball.radius * 2.0
		body.mesh = ball
	if Spells.is_critical(accuracy):
		body.scale *= 1.6
	add_child(body)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 3.0
	light.omni_range = 6.0
	add_child(light)
	add_child(Effects.trail(color))
	if velocity.normalized().abs() != Vector3.UP:
		look_at(global_position + velocity)


## Turned round by a whirlwind: it now belongs to the mage who deflected it.
func deflect(new_caster: int, where: Vector3, new_velocity: Vector3) -> void:
	caster = new_caster
	global_position = where
	velocity = new_velocity
	_life = maxf(_life, 2.5)


func _physics_process(delta: float) -> void:
	var data: Dictionary = Spells.DATA[spell]
	var enemy := game.nearest_foe(caster, global_position)
	if data.has("homing") and enemy and enemy.cloak_time <= 0.0:
		var wanted := (enemy.chest_position() - global_position).normalized()
		var heading := velocity.normalized()
		var angle := heading.angle_to(wanted)
		if angle > 0.001 and angle < PI - 0.01:
			velocity = heading.slerp(wanted, minf(1.0, data.homing * delta / angle)) * data.speed
	var fall: float = data.get("gravity", 0.0) * delta
	var from := global_position
	var to := from + velocity * delta + Vector3.DOWN * fall * delta * 0.5
	velocity.y -= fall
	if spell in ["boulder", "air_slash"]:
		_body.rotate_object_local(Vector3.RIGHT if spell == "boulder" else Vector3.UP, delta * 9.0)
	global_position = to
	_life -= delta
	if not multiplayer.is_server():
		if _life < -0.5:
			queue_free()
		return
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if wall:
		to = wall.position
		# Fire melts ice walls.
		if spell == "fireball" and wall.collider.has_meta("zone"):
			game.server_remove_zone(wall.collider.get_meta("zone"))
	enemy = _first_hit(from, to, data.get("size", 0.3))
	if enemy and enemy.whirl_time > 0.0:
		game.server_deflect(self, enemy)
	elif enemy:
		game.server_projectile_hit(self, enemy.chest_position(), enemy)
	elif wall or _life <= 0.0:
		game.server_projectile_hit(self, to, null)


## The foe this step of the flight runs into. A whirlwind catches shots from further off.
func _first_hit(from: Vector3, to: Vector3, size: float) -> Player:
	for foe in game.foes_of(caster):
		if foe.distance_to_segment(from, to) < (maxf(size, 1.2) if foe.whirl_time > 0.0 else size):
			return foe
	return null
