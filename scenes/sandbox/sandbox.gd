extends Node2D

const WALL_TILE = Rect2(40, 345, 64, 64)
const GROUND_TILE = Rect2(24, 610, 116, 97)
const PLATFORM_TILE = Rect2(40, 345, 118, 24)
const TREE_REGION = Rect2(1244, 222, 258, 298)

var env_tex: Texture2D
var food_scene: PackedScene

const FOOD_SPAWNS := [
	{"pos": Vector2(350, 360), "type": 0},
	{"pos": Vector2(900, 280), "type": 3},
	{"pos": Vector2(1650, 400), "type": 1},
	{"pos": Vector2(2160, 190), "type": 2},
	{"pos": Vector2(2710, 480), "type": 0},
	{"pos": Vector2(3230, 280), "type": 3},
	{"pos": Vector2(3770, 160), "type": 1},
	{"pos": Vector2(4200, 330), "type": 2},
	{"pos": Vector2(4650, 480), "type": 0},
	{"pos": Vector2(500, 480), "type": 4},
	{"pos": Vector2(1990, 260), "type": 5},
	{"pos": Vector2(3590, 230), "type": 6},
	{"pos": Vector2(5400, 480), "type": 5},
	{"pos": Vector2(5500, 480), "type": 4},
	{"pos": Vector2(5600, 480), "type": 6},
]


func _ready() -> void:
	env_tex = preload("res://assets/sprites/environment-1.png")
	food_scene = preload("res://scenes/items/food_pickup.tscn")
	for child in get_children():
		if child is StaticBody2D:
			_replace_visual(child)
	_add_tree(Vector2(100, 480))
	_add_tree(Vector2(1450, 480))
	_add_tree(Vector2(2400, 480))
	_add_tree(Vector2(3850, 480))
	_add_tree(Vector2(4900, 480))
	_spawn_food()


func _replace_visual(body: StaticBody2D) -> void:
	var old := body.get_node_or_null("Visual")
	if old:
		old.queue_free()

	var shape_node := body.get_node_or_null("CollisionShape2D")
	if not shape_node or not shape_node.shape is RectangleShape2D:
		return

	var size: Vector2 = shape_node.shape.size
	var tile: Rect2

	if "Ground" in body.name:
		tile = GROUND_TILE
	elif "Platform" in body.name or "Top" in body.name:
		tile = PLATFORM_TILE
	else:
		tile = WALL_TILE

	var tw := tile.size.x
	var th := tile.size.y
	var cols := ceili(size.x / tw)
	var rows := ceili(size.y / th)

	var container := Node2D.new()
	container.name = "Visual"
	container.position = shape_node.position
	body.add_child(container)

	for row in range(rows):
		for col in range(cols):
			var s := Sprite2D.new()
			var a := AtlasTexture.new()
			a.atlas = env_tex
			a.region = tile
			s.texture = a
			s.position = Vector2(
				-size.x / 2.0 + tw / 2.0 + col * tw,
				-size.y / 2.0 + th / 2.0 + row * th
			)
			container.add_child(s)


func _spawn_food() -> void:
	for spawn in FOOD_SPAWNS:
		var food := food_scene.instantiate()
		food.food_type = spawn.type
		food.position = spawn.pos
		add_child(food)


func _add_tree(ground_pos: Vector2) -> void:
	var s := Sprite2D.new()
	var a := AtlasTexture.new()
	a.atlas = env_tex
	a.region = TREE_REGION
	s.texture = a
	s.position = Vector2(ground_pos.x, ground_pos.y - TREE_REGION.size.y / 2.0)
	s.z_index = -5
	add_child(s)
