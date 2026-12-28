class_name LairPlace
extends Node3D
## Somewhere in or round the lair where something goes on that everybody has to agree about. You ask() for things, the
## host decides in asked(), and what it then tells everyone arrives in happen(). See ask_place in main.gd.

var game: Game
var place := ""  # its name, the same on every machine


func _ready() -> void:
	add_to_group("lair_things")
	if not multiplayer.is_server():
		ask("state")


func ask(what: String, data: Variant = null) -> void:
	game.ask_place(place, what, data)


## On the host. only: just for this one.
func tell(what: String, data: Variant = null, only := 0) -> void:
	game.tell_place(place, what, data, only)


## On the host: somebody wants something. Never trust the data to be what you expect.
func asked(_who: int, _what: String, _data: Variant) -> void:
	pass


## Everywhere: something is so.
func happen(_what: String, _data: Variant) -> void:
	pass


## Called every frame while you are home and not busy.
func visit(_me: Player, _pressed: bool, _tag: WoodenTag, _key: String) -> void:
	pass


## Coins on the table: yours are taken here, at once. The house stops when it has lost enough for today.
func stake(coins: int, from_house := true) -> bool:
	if from_house and game.profile.house_left() <= 0 or not game.profile.spend(coins):
		game.sounds.play("fizzle", -6.0)
		return false
	if from_house:
		game.profile.gamble(-coins)
	game.keeper._restock()
	game.sounds.play("clink", -4.0)
	return true


## And this is what comes back. A stake that did not count is returned the same way.
func pay(coins: int, from_house := true) -> void:
	if coins <= 0:
		return
	if from_house:
		game.profile.gamble(coins)
	game.earn(coins)


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Building ---

static func paint(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


static func part(to: Node3D, mesh: Mesh, skin: Material, where := Vector3.ZERO, degrees := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = skin
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	to.add_child(m)
	return m


static func cone(top: float, bottom: float, height: float, sides := 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


static func ball(sides := 8) -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = sides
	m.rings = sides / 2
	return m


static func box() -> BoxMesh:
	return BoxMesh.new()
