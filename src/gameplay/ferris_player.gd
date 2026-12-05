class_name FerrisPlayer
extends Node2D
## Simulates Ferris in integer world pixels at the original VGA gameplay tick rate.

## The upward portion of the stored DOS jump curve lasted this many ticks.
const JUMP_TICKS := 50
## The DOS camera's last pane begins at this world pixel.
const MAX_SCROLL_PIXELS := 2880
## Falling below the eleven-tile field costs a life.
const BOTTOM_PIXELS := FerrisField.ROWS * FerrisField.CELL_PIXELS

## A gameplay event with an associated sound.
signal sound_requested(cue: StringName)
## The player consumed a colored key or found a concealed block.
signal points_earned(points: int)
## A bridge can begin dissolving when Ferris crosses or lands on it.
signal bridge_touched(cell: Vector2i)

## Atlas sprite displayed in the editor and during play.
@export var sprite: Sprite2D

## Top-left of the player's original 16-pixel sprite.
var world_pixels := Vector2i.ZERO
## Current one-way camera origin, in world pixels.
var camera_x_pixels := 16
## True after the death animation starts and before it clears the viewport.
var dying := false
## True while the player is moving downward under gravity.
var falling := false
## True while the helicopter is equipped.
var flying := false
## Remaining powered invulnerability timer units.
var invulnerable_units := 0
## Total colored keys currently held, in the original palette order.
var keys := PackedInt32Array([0, 0, 0])
## True once Ferris has collected a gun during this attempt.
var armed := false
## Camera-relative player distance before the original scroll lock.
var _scroll_check_pixels := 0
## The last animation group selected by input.
var _animation_base := 12
## Offset into the current group of four player frames.
var _animation_index := 0
## Animation delay in gameplay ticks.
var _animation_ticks := 0
## Elapsed ticks since Ferris last moved.
var _idle_ticks := 0
## Last aiming direction. Zero denotes vertical climbing.
var _facing := 1
## Elapsed jump ticks. Minus one is the grounded or falling state.
var _jump_tick := -1
## World row at the beginning of a jump or death animation.
var _start_y_pixels := 0
## Short delay before falling when the jump arc ends.
var _fall_delay_ticks := 0
## Elapsed ticks since the beginning of the death animation.
var _death_ticks := 0


## Place Ferris at the attempt's spawn_pixels and restore attempt-local state.
func reset(spawn_pixels: Vector2i) -> void:
	world_pixels = spawn_pixels
	camera_x_pixels = 16
	_scroll_check_pixels = spawn_pixels.x - camera_x_pixels
	keys.fill(0)
	dying = false
	falling = false
	flying = false
	armed = false
	invulnerable_units = 0
	_jump_tick = -1
	_fall_delay_ticks = 0
	_idle_ticks = 0
	_death_ticks = 0
	_facing = 1
	_animation_base = 12
	_animation_index = 0
	_animation_ticks = 0


## Apply one tick of direction and jump input against the mutable field.
func move(field: FerrisField, direction: Vector2i, jump_held: bool) -> void:
	if dying:
		_advance_death()
		return

	# Climbing wins over horizontal input on foot. A helicopter can move diagonally.
	var climbed := direction.y != 0 and _move_vertically(field, direction.y)
	if climbed:
		_moved(0, 0)
		if flying:
			_animation_base = 16 if _facing < 0 else 20
	if direction.x != 0 and (flying or not climbed) and _move_horizontally(field, direction.x):
		_moved(16 if flying else 4, direction.x)
	if flying and direction.y > 0 and jump_held:
		flying = false
		_animation_base = 12
	elif not flying:
		_advance_jump(field, jump_held)
		_apply_gravity(field)

	if not flying:
		_idle_ticks += 1
		if _idle_ticks == 200:
			_animation_base = 12
		if _idle_ticks >= 200:
			_advance_animation(false)


## Present the current simulation frame relative to the stage's camera.
func update_view(camera_pixels: int) -> void:
	position = world_pixels - Vector2i(camera_pixels, 0)
	var index := frame()
	sprite.region_rect = Rect2((index % 16) * 16, (index / 16) * 16, 16, 16)


## Return the original gameplay atlas index for this tick.
func frame() -> int:
	return 235 + _animation_base + _animation_index + (24 if invulnerable_units > 0 and not dying else 0)


## Return the player's narrower DOS hitbox in world pixels.
func hitbox() -> Rect2i:
	if flying:
		return Rect2i(world_pixels + Vector2i(3, 4), Vector2i(10, 8))
	return Rect2i(world_pixels + Vector2i(3, 3), Vector2i(10, 10))


## Return the horizontal shooting direction, or zero when facing a ladder.
func aim() -> int:
	return _facing if armed and not dying else 0


## Begin the DOS hit animation once even when several hazards overlap.
func kill() -> void:
	if dying:
		return
	dying = true
	_start_y_pixels = world_pixels.y
	_death_ticks = 0
	sound_requested.emit(&"hit")


## Return the original hit reaction's vertical displacement at age_ticks.
static func death_offset(age_ticks: int) -> int:
	return -roundi(sin(age_ticks * PI * 8.0 / 180.0) * 4.0)


## Check the entering column, consuming aligned doors with a matching key.
## field is the stage grid, and step is one pixel left or right.
func _move_horizontally(field: FerrisField, step: int) -> bool:
	if (step < 0 and _scroll_check_pixels <= 0) or (step > 0 and world_pixels.x >= 3184):
		return false
	var base_cell := field.cell_at(world_pixels)
	var edge_x := world_pixels.x + (16 if step > 0 else -1)
	var edge := field.cell_at(Vector2i(edge_x, world_pixels.y))
	var door := field.tile(edge) - 52
	if (world_pixels.x & 15) == 0 and (world_pixels.y & 15) == 0 \
			and door >= 0 and door < keys.size() and keys[door] > 0:
		keys[door] -= 1
		field.replace(edge, FerrisField.EMPTY, FerrisField.Role.BACKGROUND)
	if field.role(edge) == FerrisField.Role.WALL \
			or field.role(field.cell_at(Vector2i(edge_x, world_pixels.y + 15))) == FerrisField.Role.WALL:
		return false
	if not flying:
		_touch_bridge(field, base_cell)
	world_pixels.x += step
	if step > 0 and _scroll_check_pixels >= 150 and camera_x_pixels < MAX_SCROLL_PIXELS:
		camera_x_pixels += 1
	else:
		_scroll_check_pixels += step
	return true


## Climb or fly one pixel in step's vertical direction against field.
func _move_vertically(field: FerrisField, step: int) -> bool:
	if step < 0 and world_pixels.y <= 0:
		return false
	var left := field.cell_at(world_pixels)
	var right := field.cell_at(world_pixels + Vector2i(15, 0))
	var edge_y := ((world_pixels.y + 15) >> 4) - 1 if step < 0 else left.y + 1
	var climb_y := (world_pixels.y + 15) >> 4 if step < 0 else edge_y
	if not flying:
		# A near miss of at most two pixels snaps Ferris onto a single climbing column.
		var alignment := world_pixels.x & 15
		var column := right.x if alignment >= 14 else left.x
		if alignment <= 2 or alignment >= 14:
			var ladder := field.role(Vector2i(column, climb_y)) == FerrisField.Role.CLIMB \
					or field.role(Vector2i(column, left.y)) == FerrisField.Role.CLIMB
			if ladder and field.role(Vector2i(column, edge_y)) != FerrisField.Role.WALL:
				var aligned_x := column * FerrisField.CELL_PIXELS
				_scroll_check_pixels += aligned_x - world_pixels.x
				world_pixels.x = aligned_x
				world_pixels.y += step
				return true
		var shared_ladder := _both_roles(field, left.x, right.x, climb_y, FerrisField.Role.CLIMB) \
				or _both_roles(field, left.x, right.x, left.y, FerrisField.Role.CLIMB)
		if not shared_ladder:
			return false
	if field.role(Vector2i(left.x, edge_y)) == FerrisField.Role.WALL \
			or field.role(Vector2i(right.x, edge_y)) == FerrisField.Role.WALL:
		return false
	world_pixels.y += step
	return true


## Test the two columns at row in field for a shared expected role.
func _both_roles(field: FerrisField, left: int, right: int, row: int, expected: int) -> bool:
	return field.role(Vector2i(left, row)) == expected and field.role(Vector2i(right, row)) == expected


## Advance the DOS jump table. held indicates whether jump is still pressed.
func _advance_jump(field: FerrisField, held: bool) -> void:
	if held and _jump_tick < 0 and not falling and _check_ceiling(field):
		_jump_tick = 0
		_start_y_pixels = world_pixels.y
		_idle_ticks = 0
		_animation_index = 1 if _facing < 0 else 2
		sound_requested.emit(&"jump")
	elif not held and _jump_tick >= 0 and (world_pixels.y & 15) == 0:
		_jump_tick = -1
	if _jump_tick < 0:
		return
	_jump_tick += 1
	world_pixels.y = maxi(0, _start_y_pixels - roundi(sin(_jump_tick * PI / 198.0) * 68.0))
	# The original checks the row overhead at the seams of its discrete jump arc.
	var at_seam := _jump_tick == 15 or _jump_tick == 31
	if (at_seam and not _check_ceiling(field)) or _jump_tick >= JUMP_TICKS or world_pixels.y == 0:
		_jump_tick = -1
		_fall_delay_ticks = 2


## Test the row above Ferris and reveal any bump blocks in field.
func _check_ceiling(field: FerrisField) -> bool:
	if world_pixels.y <= 0:
		return false
	var left := field.cell_at(world_pixels) - Vector2i(0, 1)
	var right := field.cell_at(world_pixels + Vector2i(15, 0)) - Vector2i(0, 1)
	var clear := true
	for column in range(left.x, right.x + 1):
		var cell := Vector2i(column, left.y)
		var tile_id := field.tile(cell)
		if tile_id == 50 or tile_id == 51:
			field.replace(cell, tile_id - 23, field.role(cell))
			points_earned.emit(200)
			sound_requested.emit(&"collect")
		clear = clear and field.role(cell) != FerrisField.Role.WALL
	return clear


## Advance falling by one native pixel unless field supports Ferris.
func _apply_gravity(field: FerrisField) -> void:
	var supported := false
	var left := field.cell_at(world_pixels)
	var right := field.cell_at(world_pixels + Vector2i(15, 0))
	for column in range(left.x, right.x + 1):
		var cell := Vector2i(column, left.y)
		var below := field.role(cell + Vector2i(0, 1))
		supported = supported or below == FerrisField.Role.WALL or below == FerrisField.Role.CLIMB \
				or field.role(cell) == FerrisField.Role.CLIMB
	if _fall_delay_ticks > 0:
		_fall_delay_ticks -= 1
	if not supported and _jump_tick < 0:
		falling = true
		if _fall_delay_ticks == 0:
			world_pixels.y += 1
	elif falling:
		falling = false
		_idle_ticks = 180
		_touch_bridge(field, left)
		sound_requested.emit(&"land")


## Notify the stage of breakable bridge cells under the player's span in field at left.
func _touch_bridge(field: FerrisField, left: Vector2i) -> void:
	var right := field.cell_at(world_pixels + Vector2i(15, 0))
	for column in range(left.x, right.x + 1):
		var below := Vector2i(column, left.y + 1)
		if field.tile(below) == 55:
			bridge_touched.emit(below)


## Set movement animation from group and direction, then advance its frame timing.
func _moved(group: int, direction: int) -> void:
	_idle_ticks = 0
	_facing = direction if direction != 0 or not flying else _facing
	_animation_base = group + (4 if direction > 0 else 0)
	_advance_animation(direction != 0 and not flying)


## Animate every eighth eligible tick, optionally playing the step sound.
func _advance_animation(play_step: bool) -> void:
	if _jump_tick >= 0 or falling:
		return
	_animation_ticks += 1
	if _animation_ticks < 8:
		return
	_animation_ticks = 0
	_animation_index = (_animation_index + 1) & 3
	if play_step:
		sound_requested.emit(&"step")


## Apply the DOS death arc and fall until the stage controller can retry.
func _advance_death() -> void:
	_death_ticks += 1
	if _death_ticks <= 22:
		world_pixels.y = maxi(0, _start_y_pixels + death_offset(_death_ticks))
	else:
		world_pixels.y += 4
