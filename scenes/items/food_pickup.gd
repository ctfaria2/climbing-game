extends Area2D

enum ItemType { APPLE, BANANA, EGG, COOKIE, COFFEE, ORANGE_JUICE, ENERGY_DRINK }

const FOOD_REGIONS := {
	ItemType.APPLE: Rect2(62, 100, 109, 116),
	ItemType.BANANA: Rect2(73, 365, 143, 113),
	ItemType.EGG: Rect2(79, 614, 89, 104),
	ItemType.COOKIE: Rect2(54, 847, 114, 107),
}

const DRINK_REGIONS := {
	ItemType.COFFEE: Rect2(143, 207, 409, 545),
	ItemType.ORANGE_JUICE: Rect2(667, 186, 251, 598),
	ItemType.ENERGY_DRINK: Rect2(1112, 198, 264, 576),
}

@export var food_type: ItemType = ItemType.APPLE

var bob_time := 0.0
var base_y := 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	base_y = position.y
	var atlas := AtlasTexture.new()
	if food_type in DRINK_REGIONS:
		atlas.atlas = preload("res://assets/sprites/drink.png")
		atlas.region = DRINK_REGIONS[food_type]
		sprite.scale = Vector2(0.12, 0.12)
	else:
		atlas.atlas = preload("res://assets/sprites/food.png")
		atlas.region = FOOD_REGIONS[food_type]
		sprite.scale = Vector2(0.5, 0.5)
	sprite.texture = atlas


func _process(delta: float) -> void:
	bob_time += delta * 2.0
	position.y = base_y + sin(bob_time) * 4.0


func _get_food_type() -> ItemType:
	return food_type
