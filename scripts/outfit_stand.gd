class_name OutfitStand
extends StaticBody3D
## One thing from the tailor on show, facing +Z. The ring at its foot is gold once you own it
## and bright while you wear it.

var id := ""
var chosen := false  # you are trying this one on
var others := false
var _picked := 0.0
var _ring := MeshInstance3D.new()
var _halo := MeshInstance3D.new()
var _spot := SpotLight3D.new()
var _wood := Outfits._plain(Color(0.45, 0.3, 0.2))


func _ready() -> void:
	collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.3
	shape.shape.height = 1.4
	shape.position.y = 0.7
	add_child(shape)
	var torus := TorusMesh.new()
	torus.outer_radius = 0.52
	torus.inner_radius = 0.46
	_ring.mesh = torus
	_ring.position.y = 0.03
	add_child(_ring)
	Outfits._put(self, Outfits._tube(0.4, 0.45, 0.08), _wood, Vector3(0, 0.04, 0))
	show_state(false, false)
	var hoop := TorusMesh.new()
	hoop.outer_radius = 0.7
	hoop.inner_radius = 0.6
	_halo.mesh = hoop
	_halo.material_override = Effects.glow(Color(1.0, 0.8, 0.35))
	_halo.position.y = 0.04
	_halo.hide()
	add_child(_halo)
	_spot.position = Vector3(0, 3.7, 0.9)
	_spot.rotation_degrees.x = -72
	_spot.spot_range = 5.0
	_spot.spot_angle = 24.0
	_spot.light_color = Color(1.0, 0.9, 0.7)
	_spot.hide()
	add_child(_spot)

	# Mages face -Z, so turn everything but the cape round.
	var front := Node3D.new()
	front.rotation.y = PI
	add_child(front)
	var data: Dictionary = Outfits.DATA[id]
	match data.kind:
		"hat":
			_post(1.15)
			_head(front, 1.3)
			var hat := Node3D.new()
			hat.position.y = 1.43
			front.add_child(hat)
			Outfits.build_hat(hat, id)
		"cape":
			_post(1.6)
			Outfits._put(self, Outfits._box(0.6, 0.05, 0.05), _wood, Vector3(0, 1.62, 0))
			var cape := Node3D.new()
			cape.position.y = 1.62
			cape.scale = Vector3.ONE * 1.15
			add_child(cape)
			Outfits._put(cape, MageModel.cape_mesh(data.get("length", MageModel.CAPE_LENGTH)), Outfits.cape_cloth(data), Vector3.ZERO)
		"robe":
			_post(0.9)
			var form := Node3D.new()
			form.position.y = -0.05
			form.scale = Vector3.ONE * 1.15
			front.add_child(form)
			Outfits._put(form, Outfits._tube(0.17, 0.42, 0.62), Outfits.cloth(data, -0.31, 0.11), Vector3(0, 0.92, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
			Outfits._put(form, Outfits._tube(0.2, 0.17, 0.1), Outfits._plain(data.trim), Vector3(0, 1.23, 0))
			Outfits._put(form, Outfits._ball(0.09), _wood, Vector3(0, 1.32, 0))
			for side: float in [-1.0, 1.0]:
				Outfits._put(form, Outfits._tube(0.09, 0.17, 0.36), Outfits.cloth(data, -0.18, 0.07), Vector3(side * 0.29, 1.04, 0), Vector3(0, 0, side * 42))
		"extra":
			var on := Node3D.new()
			front.add_child(on)
			match data.on:
				"head":
					_post(1.15)
					_head(front, 1.3)
					on.position.y = 1.3
				"body":
					_post(1.35)
				_:
					_post(1.05)
					Outfits._put(self, Outfits._tube(0.22, 0.18, 0.06), _wood, Vector3(0, 1.08, 0))
					on.position.y = 1.4 if data.on == "air" else 1.1
					on.scale = Vector3.ONE * 1.5
			Outfits.build_extra(on, id)


func _process(delta: float) -> void:
	_picked = move_toward(_picked, 1.0 if chosen else 0.0, delta * 5.0)
	_halo.visible = _picked > 0.0
	_spot.visible = _picked > 0.0
	_halo.scale = Vector3(_picked, 1, _picked)
	_spot.light_energy = 14.0 * _picked


func show_state(owned: bool, worn: bool) -> void:
	_ring.material_override = Effects.glow(Color(0.5, 1.0, 0.7)) if worn else Outfits._plain(Color(0.95, 0.7, 0.2) if owned else Color(0.25, 0.2, 0.25))


func _post(height: float) -> void:
	Outfits._put(self, Outfits._tube(0.045, 0.06, height), _wood, Vector3(0, height / 2.0, 0))


func _head(front: Node3D, height: float) -> void:
	Outfits._put(front, Outfits._ball(0.25), Outfits._plain(Color(0.62, 0.46, 0.33)), Vector3(0, height, 0), Vector3.ZERO, Vector3(1.08, 0.88, 0.95))
