class_name Thrift
## Saves the graphics card work that nobody would see: things too far off to fill a single big pixel,
## the shadows of crumbs, and lights that are a long way away. Every arena goes through here once it is built.

const LAMPS_OUT := 34.0  # metres; the fog has long swallowed the glow of a small lamp by then


static func apply(arena: Node3D) -> void:
	for sun: DirectionalLight3D in arena.find_children("*", "DirectionalLight3D", true, false):
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 60.0
	for lamp: OmniLight3D in arena.find_children("*", "OmniLight3D", true, false):
		if lamp.omni_range <= 9.0:
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = LAMPS_OUT - 10.0
			lamp.distance_fade_length = 10.0
	for thing: GeometryInstance3D in arena.find_children("*", "MeshInstance3D", true, false):
		var size := thing.get_aabb().size * thing.global_basis.get_scale().abs() if thing.is_inside_tree() else thing.get_aabb().size
		var wide := maxf(size.x, maxf(size.y, size.z))
		if wide <= 0.0:
			continue
		if wide < 0.22:
			thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if wide < 0.5 and not _shines(thing) and thing.visibility_range_end == 0.0:
			thing.visibility_range_end = wide * 230.0  # less than one of the 300 rows from here on
			thing.visibility_range_end_margin = 1.0


## A spark in the dark shows from much further away than its size says.
static func _shines(thing: GeometryInstance3D) -> bool:
	var skin := thing.material_override as BaseMaterial3D
	return skin != null and (skin.emission_enabled or skin.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
