extends RefCounted

static var _solid_textures: Dictionary = {}
static var _receiver_shader: Shader
static var _shared_material: ShaderMaterial


static func get_receiver_material() -> ShaderMaterial:
	if _shared_material == null:
		if _receiver_shader == null:
			_receiver_shader = load(LitShaderLibrary.ENTRY_PATHS[0])
		_shared_material = ShaderMaterial.new()
		_shared_material.resource_local_to_scene = false
		_shared_material.shader = _receiver_shader
	return _shared_material


static func make_lit(canvas_item: CanvasItem) -> void:
	if canvas_item == null:
		return
	if not _should_receive_light(canvas_item):
		return

	var existing := canvas_item.material
	if existing is ShaderMaterial:
		var shader_mat := existing as ShaderMaterial
		if shader_mat.shader != null and LitShaderLibrary.flags_of(shader_mat.shader) >= 0:
			return

	canvas_item.material = get_receiver_material()
	_wrap_texture(canvas_item)


static func _should_receive_light(canvas_item: CanvasItem) -> bool:
	return (
		canvas_item is Sprite2D
		or canvas_item is AnimatedSprite2D
		or canvas_item is Polygon2D
		or canvas_item is TileMapLayer
	)


static func make_lit_recursive(root: Node, skip: Array[StringName] = []) -> void:
	if root == null:
		return
	if root.name in skip:
		return
	if root is CanvasLayer:
		return

	if root is CanvasItem:
		make_lit(root as CanvasItem)

	for child in root.get_children():
		make_lit_recursive(child, skip)


static func get_solid_texture(size: Vector2i, color: Color) -> ImageTexture:
	var key := "%dx%d_%s" % [size.x, size.y, color.to_html(false)]
	if _solid_textures.has(key):
		return _solid_textures[key]

	var image := Image.create(max(size.x, 1), max(size.y, 1), false, Image.FORMAT_RGBA8)
	image.fill(color)
	var texture := ImageTexture.create_from_image(image)
	_solid_textures[key] = texture
	return texture


static func _wrap_texture(canvas_item: CanvasItem) -> void:
	if not canvas_item.has_method("get"):
		return
	var tex = canvas_item.get("texture")
	if tex is Texture2D and not tex is CanvasTexture:
		var wrapped := CanvasTexture.new()
		wrapped.diffuse_texture = tex
		canvas_item.set("texture", wrapped)
