extends Control

const BASE_HEIGHT := 720.0

const BAR_WIDTH := 160.0
const BAR_HEIGHT := 12.0
const BAR_MARGIN := 16.0
const BAR_GAP := 6.0
const BORDER := 1.0

const SLOT_SIZE := 40.0
const SLOT_GAP := 4.0
const SLOT_MARGIN := 16.0
const ICON_SCALE := 0.32
const DRINK_ICON_SCALE := 0.07

const FOOD_FULL_REGIONS := {
	0: Rect2(62, 100, 109, 116),
	1: Rect2(73, 365, 143, 113),
	2: Rect2(79, 614, 89, 104),
	3: Rect2(54, 847, 114, 107),
}

const FOOD_HALF_REGIONS := {
	0: Rect2(865, 116, 103, 106),
	1: Rect2(837, 352, 109, 137),
	2: Rect2(823, 617, 97, 100),
	3: Rect2(876, 872, 96, 79),
}

const DRINK_REGIONS := {
	4: Rect2(143, 207, 409, 545),
	5: Rect2(667, 186, 251, 598),
	6: Rect2(1112, 198, 264, 576),
}

const DRINK_TYPES := [4, 5, 6]

var player: CharacterBody2D
var food_tex: Texture2D
var drink_tex: Texture2D


func _ready() -> void:
	player = owner
	food_tex = preload("res://assets/sprites/food.png")
	drink_tex = preload("res://assets/sprites/drink.png")


func _process(_delta: float) -> void:
	queue_redraw()


func _get_scale() -> float:
	return get_viewport_rect().size.y / BASE_HEIGHT


func _draw() -> void:
	if not player:
		return

	var s := _get_scale()
	var x := BAR_MARGIN * s
	var y := BAR_MARGIN * s

	_draw_bar(x, y, player.health / player.MAX_HEALTH, Color(0.8, 0.15, 0.15), Color(0.25, 0.08, 0.08), s, Color(0, 0, 0, 0.6))

	y += (BAR_HEIGHT + BAR_GAP) * s
	var stam_ratio: float = player.stamina / player.MAX_STAMINA
	var stam_color := Color(0.9, 0.5, 0.1) if stam_ratio < 0.25 else Color(0.2, 0.75, 0.3)
	var unlimited : float = player.unlimited_stamina_timer > 0
	var border_color := Color(0.2, 0.5, 1.0) if unlimited else Color(0, 0, 0, 0.6)
	_draw_bar(x, y, stam_ratio, stam_color, Color(0.08, 0.15, 0.08), s, border_color)

	if unlimited:
		var font_size := roundi(10 * s)
		var w := BAR_WIDTH * s
		var time_str := "∞ %ds" % ceili(player.unlimited_stamina_timer)
		draw_string(ThemeDB.fallback_font, Vector2(x + w / 2.0 - 14 * s, y + BAR_HEIGHT * s - 1 * s), time_str, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color(1, 1, 1, 0.9))

	_draw_inventory(s)
	_draw_pickup_prompt(s)


func _draw_bar(bx: float, by: float, ratio: float, fill_color: Color, bg_color: Color, s: float, border_color := Color(0, 0, 0, 0.6)) -> void:
	var w := BAR_WIDTH * s
	var h := BAR_HEIGHT * s
	var b := BORDER * s
	draw_rect(Rect2(bx - b, by - b, w + b * 2, h + b * 2), border_color)
	draw_rect(Rect2(bx, by, w, h), bg_color)
	draw_rect(Rect2(bx, by, w * ratio, h), fill_color)


func _draw_inventory(s: float) -> void:
	var vp_w := get_viewport_rect().size.x
	var slot := SLOT_SIZE * s
	var gap := SLOT_GAP * s
	var margin := SLOT_MARGIN * s
	var total_w: float = slot * player.INVENTORY_SIZE + gap * (player.INVENTORY_SIZE - 1)
	var sx: float = vp_w - margin - total_w
	var sy := margin

	for i in player.INVENTORY_SIZE:
		var slot_x: float = sx + i * (slot + gap)

		draw_rect(Rect2(slot_x - s, sy - s, slot + s * 2, slot + s * 2), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(slot_x, sy, slot, slot), Color(0.2, 0.18, 0.15, 0.7))

		var item = player.inventory[i]
		if item != null:
			var is_drink: bool = item.type in DRINK_TYPES
			var atlas := AtlasTexture.new()
			var region: Rect2
			var icon_s: float

			if is_drink:
				atlas.atlas = drink_tex
				region = DRINK_REGIONS[item.type]
				icon_s = DRINK_ICON_SCALE * s
			else:
				atlas.atlas = food_tex
				region = FOOD_HALF_REGIONS[item.type] if item.half_eaten else FOOD_FULL_REGIONS[item.type]
				icon_s = ICON_SCALE * s

			atlas.region = region
			var icon_w := region.size.x * icon_s
			var icon_h := region.size.y * icon_s
			var ix: float = slot_x + (slot - icon_w) / 2.0
			var iy := sy + (slot - icon_h) / 2.0
			draw_texture_rect(atlas, Rect2(ix, iy, icon_w, icon_h), false)

		var label := str(i + 1)
		var font_size := roundi(10 * s)
		draw_string(ThemeDB.fallback_font, Vector2(slot_x + 2 * s, sy + slot - 3 * s), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.5))


func _draw_pickup_prompt(s: float) -> void:
	if not player.nearby_food or not is_instance_valid(player.nearby_food):
		return
	var vp := get_viewport_rect().size
	var prompt := "[E] Pick up"
	var font_size := roundi(14 * s)
	draw_string(ThemeDB.fallback_font, Vector2(vp.x / 2.0 - 30 * s, vp.y - 40 * s), prompt, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color(1, 1, 1, 0.9))
