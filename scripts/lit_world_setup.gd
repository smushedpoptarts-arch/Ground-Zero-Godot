extends Node2D

const LitCanvasModulateScript = preload("res://addons/lit/nodes/lit_canvas_modulate.gd")
const LitPointLight2DScript = preload("res://addons/lit/nodes/lit_point_light_2d.gd")
const LitReceiverUtil = preload("res://scripts/lit_receiver_util.gd")

@export var ambient_color: Color = Color(0.006, 0.01, 0.008, 1.0)
@export var ambient_energy: float = 0.05
@export var streetlight_energy: float = 4.2
@export var streetlight_range: float = 145.0
@export var streetlight_spacing: float = 170.0


func _ready() -> void:
	call_deferred("_setup_ambient")
	call_deferred("_setup_streetlights")
	call_deferred("_convert_world")


func _setup_ambient() -> void:
	if get_tree().get_first_node_in_group("lit_canvas_modulate") != null:
		return

	var ambient_node: LitCanvasModulate = LitCanvasModulateScript.new()
	ambient_node.name = "LitCanvasModulate"
	ambient_node.color = ambient_color
	ambient_node.ambient_energy = ambient_energy
	get_parent().add_child(ambient_node)


func _setup_streetlights() -> void:
	if get_parent().get_node_or_null("StreetLights") != null:
		return

	var lights_root := Node2D.new()
	lights_root.name = "StreetLights"
	lights_root.z_index = 30
	get_parent().add_child(lights_root)

	for pos in _streetlight_positions():
		lights_root.add_child(_create_streetlight(pos))


func _streetlight_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var town_min_x := -560.0
	var town_max_x := 560.0

	for x in range(int(town_min_x), int(town_max_x) + 1, int(streetlight_spacing)):
		positions.append(Vector2(float(x), 0.0))
		positions.append(Vector2(float(x), -180.0))
		positions.append(Vector2(float(x), 180.0))

	for y in range(-120, 121, 80):
		for cross_x in [-320.0, 0.0, 320.0]:
			positions.append(Vector2(cross_x, float(y)))

	positions.append(Vector2(360.0, -350.0))
	positions.append(Vector2(440.0, -350.0))
	return positions


func _create_streetlight(pos: Vector2) -> Node2D:
	var root := Node2D.new()
	root.position = pos

	var pole := Sprite2D.new()
	pole.name = "Pole"
	pole.texture = _create_pole_texture()
	pole.centered = true
	pole.position = Vector2(0, 6)
	root.add_child(pole)

	var lamp := Sprite2D.new()
	lamp.name = "Lamp"
	lamp.texture = _create_lamp_texture()
	lamp.centered = true
	lamp.position = Vector2(0, -10)
	root.add_child(lamp)

	var light: LitPointLight2D = LitPointLight2DScript.new()
	light.name = "Light"
	light.position = Vector2(0, -12)
	light.color = Color(1.0, 0.78, 0.38)
	light.energy = streetlight_energy
	light.range = streetlight_range
	light.falloff = 2.0
	light.height = 28.0
	root.add_child(light)

	LitReceiverUtil.make_lit(pole)
	LitReceiverUtil.make_lit(lamp)
	return root


func _create_pole_texture() -> ImageTexture:
	var image := Image.create(6, 22, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in 22:
		image.set_pixel(2, y, Color(0.22, 0.22, 0.24))
		image.set_pixel(3, y, Color(0.18, 0.18, 0.2))
	return ImageTexture.create_from_image(image)


func _create_lamp_texture() -> ImageTexture:
	var image := Image.create(14, 10, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for x in range(2, 12):
		for y in range(2, 8):
			image.set_pixel(x, y, Color(0.35, 0.34, 0.3))
	image.set_pixel(6, 1, Color(1.0, 0.85, 0.45, 0.9))
	image.set_pixel(7, 1, Color(1.0, 0.85, 0.45, 0.9))
	return ImageTexture.create_from_image(image)


func _convert_world() -> void:
	var world := get_parent()
	if world == null:
		return
	LitReceiverUtil.make_lit_recursive(world, [&"HUD", &"StreetLights", &"LitCanvasModulate"])
