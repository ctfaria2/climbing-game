extends CharacterBody2D

const WALK_SPEED = 200.0
const RUN_SPEED = 300.0
const JUMP_VELOCITY = -550.0
const WALL_JUMP_PUSH = 400.0
const WALL_JUMP_LIFT = -600.0
const WALL_SLIDE_SPEED = 100.0
const WALL_CLIMB_SPEED = 130.0
const GRAVITY = 980.0
const FAST_FALL_GRAVITY = 1500.0
const ACCELERATION = 1200.0
const AIR_ACCELERATION = 600.0
const COYOTE_TIME = 0.1
const JUMP_BUFFER_TIME = 0.1
const MANTLE_DURATION = 0.45

const INVENTORY_SIZE = 3
const HEAL_PERCENT = 0.2

const MAX_HEALTH = 100.0
const FALL_DAMAGE_VELOCITY_MIN = 650.0
const FALL_DAMAGE_MULTIPLIER = 0.06

const MAX_STAMINA = 100.0
const STAMINA_CLIMB_DRAIN = 25.0
const STAMINA_RUN_DRAIN = 12.0
const STAMINA_JUMP_COST = 10.0
const STAMINA_REGEN = 20.0
const STAMINA_REGEN_DELAY = 0.8

const DRINK_TYPES := [4, 5, 6]
const DRINK_DURATIONS := {4: 30.0, 5: 10.0, 6: 60.0}

var health := MAX_HEALTH
var stamina := MAX_STAMINA
var stamina_regen_timer := 0.0
var damage_tween: Tween

var inventory: Array = []
var nearby_food: Area2D = null
var unlimited_stamina_timer := 0.0

var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var was_on_floor := false
var is_mantling := false
var mantle_start_pos := Vector2.ZERO
var mantle_end_pos := Vector2.ZERO
var mantle_progress := 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var ledge_wall_check: RayCast2D = $LedgeWallCheck
@onready var ledge_floor_check: RayCast2D = $LedgeFloorCheck
@onready var pickup_zone: Area2D = $PickupZone


func _ready() -> void:
	inventory.resize(INVENTORY_SIZE)
	pickup_zone.area_entered.connect(_on_pickup_zone_entered)
	pickup_zone.area_exited.connect(_on_pickup_zone_exited)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_try_pickup()
	for i in INVENTORY_SIZE:
		if event.is_action_pressed("eat_%d" % (i + 1)):
			_eat_from_slot(i)


func _physics_process(delta: float) -> void:
	if is_mantling:
		_process_mantle(delta)
		return

	if unlimited_stamina_timer > 0:
		unlimited_stamina_timer -= delta

	var on_floor := is_on_floor()
	var on_wall := is_on_wall_only()
	var input_dir := Input.get_axis("move_left", "move_right")
	var has_stamina := stamina > 0 or unlimited_stamina_timer > 0
	var is_running := Input.is_action_pressed("run") and has_stamina

	_update_stamina(delta, on_floor, on_wall and Input.is_action_pressed("move_up"), is_running)
	var climbing := on_wall and Input.is_action_pressed("move_up") and has_stamina

	_update_timers(delta, on_floor)
	_update_ledge_raycasts(on_wall)

	_apply_gravity(delta, on_floor, on_wall, climbing)
	_handle_jump(on_floor, on_wall)
	_handle_horizontal(delta, input_dir, is_running, on_floor)

	if climbing and _check_ledge():
		_start_mantle()
		return

	_update_animation(input_dir, is_running, on_floor, on_wall, climbing)

	var pre_move_vy := velocity.y
	move_and_slide()
	_check_fall_damage(on_floor, pre_move_vy)


func _update_stamina(delta: float, on_floor: bool, wants_climb: bool, is_running: bool) -> void:
	var draining := false

	if unlimited_stamina_timer > 0:
		stamina = MAX_STAMINA
		return

	if wants_climb and stamina > 0 and not on_floor:
		stamina = maxf(0, stamina - STAMINA_CLIMB_DRAIN * delta)
		draining = true
	elif is_running and on_floor and absf(velocity.x) > WALK_SPEED * 0.5:
		stamina = maxf(0, stamina - STAMINA_RUN_DRAIN * delta)
		draining = true

	if draining:
		stamina_regen_timer = STAMINA_REGEN_DELAY
	elif on_floor:
		if stamina_regen_timer > 0:
			stamina_regen_timer -= delta
		else:
			stamina = minf(MAX_STAMINA, stamina + STAMINA_REGEN * delta)


func _check_fall_damage(was_on_floor_before: bool, pre_move_vy: float) -> void:
	if is_on_floor() and not was_on_floor_before and pre_move_vy > FALL_DAMAGE_VELOCITY_MIN:
		var damage := (pre_move_vy - FALL_DAMAGE_VELOCITY_MIN) * FALL_DAMAGE_MULTIPLIER
		_take_damage(damage)


func _take_damage(amount: float) -> void:
	health = maxf(0, health - amount)
	if damage_tween and damage_tween.is_running():
		damage_tween.kill()
	sprite.modulate = Color(1, 0.3, 0.3)
	damage_tween = create_tween()
	damage_tween.tween_property(sprite, "modulate", Color.WHITE, 0.4)


func _update_timers(delta: float, on_floor: bool) -> void:
	if was_on_floor and not on_floor and velocity.y >= 0:
		coyote_timer = COYOTE_TIME
	if coyote_timer > 0:
		coyote_timer -= delta

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER_TIME
	if jump_buffer_timer > 0:
		jump_buffer_timer -= delta

	was_on_floor = on_floor


func _update_ledge_raycasts(on_wall: bool) -> void:
	if not on_wall:
		return
	var wall_n := get_wall_normal()
	ledge_wall_check.target_position = Vector2(-wall_n.x * 25, 0)
	ledge_floor_check.position = Vector2(-wall_n.x * 20, -75)
	ledge_floor_check.target_position = Vector2(0, 40)


func _check_ledge() -> bool:
	ledge_wall_check.force_raycast_update()
	ledge_floor_check.force_raycast_update()
	return not ledge_wall_check.is_colliding() and ledge_floor_check.is_colliding()


func _start_mantle() -> void:
	is_mantling = true
	mantle_progress = 0.0
	mantle_start_pos = global_position
	velocity = Vector2.ZERO

	var wall_n := get_wall_normal()
	var floor_point := ledge_floor_check.get_collision_point()
	mantle_end_pos = Vector2(global_position.x - wall_n.x * 25, floor_point.y)

	sprite.play("mantle")
	sprite.flip_h = wall_n.x > 0


func _process_mantle(delta: float) -> void:
	mantle_progress += delta / MANTLE_DURATION
	if mantle_progress >= 1.0:
		is_mantling = false
		global_position = mantle_end_pos
		velocity = Vector2.ZERO
		return

	var t := mantle_progress
	var ease_t := 1.0 - (1.0 - t) * (1.0 - t)
	global_position = mantle_start_pos.lerp(mantle_end_pos, ease_t)


func _apply_gravity(delta: float, on_floor: bool, on_wall: bool, climbing: bool) -> void:
	if on_floor:
		return

	if climbing:
		velocity.y = -WALL_CLIMB_SPEED
		return

	if on_wall and velocity.y > 0:
		velocity.y = min(velocity.y + GRAVITY * delta, WALL_SLIDE_SPEED)
		return

	var grav := GRAVITY
	if velocity.y < 0 and not Input.is_action_pressed("jump"):
		grav = FAST_FALL_GRAVITY
	velocity.y += grav * delta


func _handle_jump(on_floor: bool, on_wall: bool) -> void:
	var can_floor_jump := on_floor or coyote_timer > 0
	var wants_jump := Input.is_action_just_pressed("jump") or jump_buffer_timer > 0

	if not wants_jump:
		return

	var can_afford := stamina >= STAMINA_JUMP_COST or unlimited_stamina_timer > 0

	if can_floor_jump and can_afford:
		velocity.y = JUMP_VELOCITY
		if unlimited_stamina_timer <= 0:
			stamina -= STAMINA_JUMP_COST
			stamina_regen_timer = STAMINA_REGEN_DELAY
		coyote_timer = 0.0
		jump_buffer_timer = 0.0
	elif on_wall and can_afford:
		var wall_n := get_wall_normal()
		velocity.x = wall_n.x * WALL_JUMP_PUSH
		velocity.y = WALL_JUMP_LIFT
		if unlimited_stamina_timer <= 0:
			stamina -= STAMINA_JUMP_COST
			stamina_regen_timer = STAMINA_REGEN_DELAY
		jump_buffer_timer = 0.0


func _handle_horizontal(delta: float, input_dir: float, is_running: bool, on_floor: bool) -> void:
	var speed := RUN_SPEED if is_running else WALK_SPEED
	var accel := ACCELERATION if on_floor else AIR_ACCELERATION
	velocity.x = move_toward(velocity.x, input_dir * speed, accel * delta)


func _update_animation(input_dir: float, is_running: bool, on_floor: bool, on_wall: bool, climbing: bool) -> void:
	if on_wall and not on_floor:
		if climbing:
			sprite.play("wall_climb")
		else:
			if sprite.animation != &"wall_climb":
				sprite.play("wall_climb")
			sprite.pause()
		sprite.flip_h = get_wall_normal().x > 0
		return

	if not on_floor:
		sprite.play("jump" if velocity.y < 0 else "fall")
	elif absf(velocity.x) > 10.0:
		sprite.play("run" if is_running and absf(velocity.x) > WALK_SPEED * 0.8 else "walk")
	else:
		sprite.play("idle")

	if input_dir > 0:
		sprite.flip_h = false
	elif input_dir < 0:
		sprite.flip_h = true


func _on_pickup_zone_entered(area: Area2D) -> void:
	if area.has_method("_get_food_type"):
		nearby_food = area


func _on_pickup_zone_exited(area: Area2D) -> void:
	if area == nearby_food:
		nearby_food = null


func _try_pickup() -> void:
	if not nearby_food or not is_instance_valid(nearby_food):
		nearby_food = null
		return
	for i in INVENTORY_SIZE:
		if inventory[i] == null:
			inventory[i] = {"type": nearby_food.food_type, "half_eaten": false}
			nearby_food.queue_free()
			nearby_food = null
			return


func _eat_from_slot(index: int) -> void:
	if index >= inventory.size() or inventory[index] == null:
		return
	var item: Dictionary = inventory[index]
	if item.type in DRINK_TYPES:
		unlimited_stamina_timer = maxf(unlimited_stamina_timer, DRINK_DURATIONS[item.type])
		inventory[index] = null
	else:
		health = minf(MAX_HEALTH, health + MAX_HEALTH * HEAL_PERCENT)
		stamina = minf(MAX_STAMINA, stamina + MAX_STAMINA * 0.25)
		if item.half_eaten:
			inventory[index] = null
		else:
			item.half_eaten = true
