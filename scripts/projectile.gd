class_name Projectile
extends Node3D
## Flies on every machine, but only the server decides what it hits.

const HOVER := 0.6  # how high a skimming shot stays above the ground
const ROOTS := 0.3  # the same for one that creeps, low enough to jump over
const STEP := 0.5  # what a creeping one can climb
const THORNS_EVERY := 0.65

var game: Game
var spell := ""
var caster := 0
var id := 0
var accuracy := 0.0
var velocity := Vector3.ZERO
var before := Vector3.ZERO  # where the last step started
var _life := 3.5
var _facing := Vector3.ZERO  # where the caster looked, for shots that level out
var _body: Node3D
var _bare := THORNS_EVERY  # how far it crept since the last thorn came up


func _ready() -> void:
	before = global_position
	var color: Color = Items.shot(spell).color
	_life = Items.shot(spell).get("life", _life)
	if game.players.has(caster):
		_facing = -game.players[caster].global_basis.z
	_body = SpellLooks.body(spell)
	if _body == null:  # something thrown or shot, not a spell
		var thing := MeshInstance3D.new()
		thing.material_override = Effects.glow(color)
		_body = thing
		if spell in ["bullet", "slug", "fan"]:
			thing.mesh = SphereMesh.new()
			thing.scale = Vector3(0.09, 0.09, 0.9) * (1.0 if spell == "bullet" else 1.7)
		else:
			Items.build(thing, spell)
			thing.scale = Vector3.ONE * (3.0 if spell == "lasso" else 1.6)
			if spell == "trident":  # points first
				thing.rotation.x = -PI / 2.0
				_body = Node3D.new()
				_body.add_child(thing)
	if Spells.is_critical(accuracy):
		_body.scale *= 1.6
	add_child(_body)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 3.0
	light.omni_range = 6.0
	add_child(light)
	add_child(SpellLooks.trail(spell))
	if velocity.normalized().abs() != Vector3.UP:
		look_at(global_position + velocity)


## How good it is in a clash. Whatever was not drawn, such as a bomb, loses to anything that was.
func strength() -> float:
	return accuracy if Spells.DATA.has(spell) else -1.0


## Turned round by a rune shield: it now belongs to the mage who deflected it.
func deflect(new_caster: int, where: Vector3, new_velocity: Vector3) -> void:
	caster = new_caster
	global_position = where
	before = where
	velocity = new_velocity
	_facing = Vector3.ZERO
	_life = maxf(_life, 2.5)


func _physics_process(delta: float) -> void:
	var data := Items.shot(spell)
	var enemy := game.nearest_foe(caster, global_position)
	if data.has("homing") and enemy and enemy.cloak_time <= 0.0:
		var wanted := (enemy.chest_position() - global_position).normalized()
		var heading := velocity.normalized()
		var angle := heading.angle_to(wanted)
		if angle > 0.001 and angle < PI - 0.01:
			velocity = heading.slerp(wanted, minf(1.0, data.homing * delta / angle)) * data.speed
	var fall: float = data.get("gravity", 0.0) * delta
	var from := global_position
	before = from
	var to := from + velocity * delta + Vector3.DOWN * fall * delta * 0.5
	velocity.y -= fall
	if data.get("skims", false):
		to = _skim(from, to)
	elif data.has("creeps"):
		to = _creep(from, to)
	if spell == "boulder" or data.has("tumbles"):
		_body.rotate_object_local(Vector3.RIGHT, delta * 9.0)
	elif spell in ["lasso", "clipboard"]:
		_body.rotate_object_local(Vector3.UP, delta * 9.0)
	elif spell in ["ice", "icicle", "spark", "trident", "splinter"]:
		_body.rotate_object_local(Vector3.BACK, delta * 7.0)
	if spell != "lasso" and velocity.normalized().abs() != Vector3.UP:
		look_at(from + velocity)  # it may have been sent back, or be chasing someone
	global_position = to
	_life -= delta
	if not multiplayer.is_server():
		if _life < -0.5:
			queue_free()
		return
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	if data.has("creeps"):  # over bumps, not into them
		query.from = from + Vector3.UP * STEP
		query.to = Vector3(to.x, query.from.y, to.z)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if wall:
		to = wall.position - (Vector3.UP * STEP if data.has("creeps") else Vector3.ZERO)
		# Fire melts ice walls.
		if spell in ["fireball", "spice", "cinder"] and wall.collider.has_meta("zone"):
			game.server_remove_zone(wall.collider.get_meta("zone"))
	if game.crew.server_kindle(self, from, to):
		return
	enemy = _first_hit(from, to, data.get("size", 0.3))
	if enemy and enemy.rune_time > 0.0:
		if game.server_deflect(self, enemy):
			return
		enemy = _first_hit(from, to, data.get("size", 0.3))  # the runes are gone: does it still hit?
	if enemy:
		game.server_projectile_hit(self, enemy.global_position + Vector3.UP * ROOTS if data.has("creeps") else enemy.chest_position(), enemy)
		return
	var plant := game.plant_in_the_way(from, to, data.get("size", 0.3), caster)
	if plant:
		game.server_projectile_hit(self, plant.global_position + Vector3.UP * ROOTS, null)
	elif game.hunt.in_the_way(from, to, data.get("size", 0.3), caster):
		var heart := game.hunt.hunter.chest()
		game.server_projectile_hit(self, Vector3(heart.x, clampf(to.y, heart.y - 0.9, heart.y + 0.9), heart.z), null)
	elif wall or _life <= 0.0:
		game.server_projectile_hit(self, to, null)


## Levels out just above the ground instead of hitting it, and follows it uphill. Walls still stop it.
func _skim(from: Vector3, to: Vector3) -> Vector3:
	var ahead := velocity * Vector3(1, 0, 1)
	if velocity.y < 0.0 and _facing:
		# The wand is beside you, so its line to a spot on the ground runs askew. Go straight on instead.
		ahead = _facing
	if ahead.length() < 0.5:
		return to
	var above := Vector3(to.x, maxf(from.y, to.y) + 0.5, to.z)
	var query := PhysicsRayQueryParameters3D.create(above, to + Vector3.DOWN * HOVER, 1)
	var ground := get_world_3d().direct_space_state.intersect_ray(query)
	if ground.is_empty() or ground.normal.y < 0.7 or velocity.dot(ground.normal) >= 0.0:
		return to
	if velocity.y < 0.0:
		velocity = ahead.normalized() * velocity.length()
		look_at(global_position + velocity)
	return Vector3(to.x, maxf(to.y, ground.position.y + HOVER), to.z)


## Follows the ground up and down, and leaves a row of thorns behind.
func _creep(from: Vector3, to: Vector3) -> Vector3:
	var above := Vector3(to.x, from.y + STEP, to.z)
	var ground := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * 40.0, 1))
	if ground:
		to.y = ground.position.y + ROOTS
	_bare += Vector2(to.x - from.x, to.z - from.z).length()
	if _bare >= THORNS_EVERY:
		_bare = 0.0
		Plants.thorn(game.effects, to + Vector3.DOWN * ROOTS, velocity, 1.35 if Spells.is_critical(accuracy) else 1.0)
	return to


## The foe this step of the flight runs into. A rune shield catches shots from further off.
func _first_hit(from: Vector3, to: Vector3, size: float) -> Player:
	for foe in game.foes_of(caster):
		if foe.distance_to_segment(from, to) < (maxf(size, 1.2) if foe.rune_time > 0.0 else size):
			return foe
	return null
