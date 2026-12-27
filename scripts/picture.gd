class_name Picture
extends CanvasLayer
## The picture of the world. You only ever see 300 rows of big pixels, so it is made small, with everything done to
## it (lens, tape, big pixels) done small as well, and blown up once at the very end. That is most of the
## speed of the game: a big sharp screen costs hardly more than a little one.

const ROWS := 600  # two for each big pixel, so the lens has something to bend

var sharp := false  # an open book has finer pixels than the world

@onready var view: SubViewport = $View
@onready var filter: ShaderMaterial = $View/Filter.material


func _ready() -> void:
	var sheet := TextureRect.new()
	sheet.texture = view.get_texture()
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.world_3d = get_viewport().find_world_3d()
	get_viewport().disable_3d = true
	get_window().size_changed.connect(fit)
	fit()


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func set_sharp(on: bool) -> void:
	if on != sharp:
		sharp = on
		fit()


func fit() -> void:
	if not is_inside_tree():
		return
	var window := Vector2(get_window().size)
	var rows := window.y if sharp else minf(window.y, ROWS)
	view.size = Vector2i(maxi(2, roundi(window.x * rows / maxf(1.0, window.y))), maxi(2, roundi(rows)))
	view.size_2d_override = Vector2i(get_viewport().get_visible_rect().size)


## Looks through the same eyes as the rest of the game.
func look(camera: Camera3D) -> void:
	RenderingServer.viewport_attach_camera(view.get_viewport_rid(), camera.get_camera_rid() if camera else RID())
