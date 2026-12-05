class_name FerrisEnemy
extends Node2D
## Simulates a single placed DOS enemy and exposes its frame and hitbox.

## Map marker to the original monster frame offset.
const BASE_FRAMES := {
	283: 0, 287: 4, 291: 8, 295: 12, 303: 20, 307: 24, 311: 28,
	315: 32, 323: 40, 327: 44, 331: 48, 343: 60, 351: 68,
}
## Per-species collision rectangles relative to the 16-pixel frame.
const HITBOXES := {
	283: Rect2i(1, 2, 14, 12), 287: Rect2i(1, 2, 14, 14), 291: Rect2i(1, 10, 14, 6),
	295: Rect2i(2, 1, 12, 14), 303: Rect2i(2, 0, 12, 14), 307: Rect2i(1, 0, 14, 14),
	311: Rect2i(1, 5, 14, 11), 315: Rect2i(2, 2, 12, 12), 323: Rect2i(3, 4, 10, 8),
	327: Rect2i(2, 5, 10, 11), 331: Rect2i(3, 2, 10, 12), 343: Rect2i(3, 2, 10, 12),
	351: Rect2i(3, 2, 10, 12),
}
## Enemy families that take damage from a player projectile.
const SHOOTABLE := [283, 287, 291, 295, 303, 311, 323, 331]
## Enemy families vulnerable to contact while Ferris is falling.
const STOMPABLE := [283, 287, 291, 311, 331]

## Placement's original map marker.
@export var marker: int
## Atlas sprite displayed in the editor and during play.
@export var sprite: Sprite2D

var _field: FerrisField
var _art: FerrisArt
var _camera_pixels := 0
## Current sprite origin in world pixels.
var world_pixels: Vector2i
## True after Ferris defeats the enemy or it goes off the playfield.
var defeated := false
## Optional enemy helicopter projectile, displayed at this world pixel when active.
var shot_pixels := Vector2i.ZERO
## True while the helicopter projectile is in flight.
var shooting := false
## The projectile's pre-movement collision rectangle for the current tick.
var projectile_hitbox := Rect2i()
## Enemy origin used by periodic movement and respawn animations.
var _origin_pixels: Vector2i
## Current monster atlas group offset, before the animation frame.
var _base_frame: int
## Current offset from the species animation group.
var _animation_frame := 0
## Animation direction when a jump slime presses against a wall.
var _animation_step := 1
## Per-enemy animation phase for airborne and orbital movement.
var _phase_ticks := 0
## Horizontal movement per simulation tick.
var _horizontal_step_pixels := 0
## Vertical movement per simulation tick.
var _vertical_step_pixels := 0
## Number of elapsed ticks in the defeated animation.
var _defeat_ticks := 0
## World row where the defeat animation starts.
var _defeat_y_pixels := 0


## Initialize this placement using the attempt's rng and the stage's terrain and art.
func begin(rng: RandomNumberGenerator, field: FerrisField, art: FerrisArt) -> void:
	_field = field
	_art = art
	_origin_pixels = Vector2i(position) + (Vector2i(0, 16) if marker == 315 else Vector2i.ZERO)
	world_pixels = _origin_pixels
	_phase_ticks = rng.randi_range(0, 179)
	_base_frame = BASE_FRAMES[marker]
	_animation_frame = 0 if marker >= 343 else rng.randi_range(0, 3)
	_horizontal_step_pixels = -1 if rng.randi_range(0, 1) == 0 else 1
	match marker:
		295, 331:
			if _horizontal_step_pixels > 0:
				_base_frame += 4
		343:
			_horizontal_step_pixels = 1


## Simulate this enemy against field and the current player position on tick.
func advance(field: FerrisField, player: FerrisPlayer, tick: int) -> void:
	projectile_hitbox = Rect2i()
	if defeated:
		if world_pixels.y < FerrisPlayer.BOTTOM_PIXELS:
			_defeat_ticks += 1
			if _defeat_ticks <= 22:
				world_pixels.y = maxi(0, _defeat_y_pixels + FerrisPlayer.death_offset(_defeat_ticks))
			else:
				world_pixels.y += 4
		return

	_phase_ticks = (_phase_ticks + 1) % 180
	# Pascal runs the first tick with an animation delay of zero and resets at 12.
	var animation_delay := (tick - 1) % 12
	var animate := (animation_delay & 7) == 0
	var camera_pixels := player.camera_x_pixels
	var close_to_camera := (world_pixels.x >> 4) <= (camera_pixels >> 4) + 25
	var angle := _phase_ticks * TAU / 180.0
	match marker:
		283, 323:
			if close_to_camera:
				world_pixels.x -= 1
			world_pixels.y = _origin_pixels.y + roundi(sin(angle * (2 if marker == 283 else 1))
					* (8 if marker == 283 else 36))
			if marker == 323:
				_advance_shot(player)
			world_pixels.y = maxi(0, world_pixels.y)
			animate = (_phase_ticks & 7) == 0
		287, 327:
			_advance_bounce(animate if marker == 287 else (animation_delay & 3) == 0)
			animate = false
		291:
			_advance_worm(field, close_to_camera, tick)
		295, 311:
			_advance_walker(field, player)
		303:
			_advance_ceiling_slime(field, player)
		307:
			world_pixels = _origin_pixels + Vector2i(roundi(cos(angle) * 45), roundi(sin(angle) * 47))
			world_pixels.y = maxi(0, world_pixels.y)
			animate = (_phase_ticks & 7) == 0
		315:
			var previous_y := world_pixels.y
			world_pixels.y = _origin_pixels.y + roundi(sin(angle * 2.0) * 40) - 40
			if world_pixels.y != previous_y:
				_base_frame = 36 if world_pixels.y > previous_y else 32
		331:
			_advance_sweety(field)
		343:
			_advance_jump_slime(field, animate)
			animate = false
		351:
			_advance_drop(field, animate)
			animate = false
	if animate:
		_animation_frame = (_animation_frame + 1) & 3
	var left_limit := camera_pixels - world_pixels.x
	if (marker == 283 and left_limit >= 14) or (marker == 291 and left_limit >= 12) \
			or (marker == 315 and left_limit > 12) or (marker == 323 and left_limit >= 16) \
			or (marker in [291, 303, 331] and world_pixels.y >= FerrisPlayer.BOTTOM_PIXELS):
		world_pixels.y = FerrisPlayer.BOTTOM_PIXELS
		defeated = true
		shooting = false


## Present the current enemy frame relative to the stage's camera.
func update_view(camera_pixels: int) -> void:
	_camera_pixels = camera_pixels
	position = world_pixels - Vector2i(camera_pixels, 0)
	sprite.visible = world_pixels.y < FerrisPlayer.BOTTOM_PIXELS and position.x >= -12 \
			and position.x <= 320
	var index := frame()
	sprite.region_rect = Rect2((index % 16) * 16, (index / 16) * 16, 16, 16)
	queue_redraw()


## Draw the fish's foreground water tile and the helicopter's independent shot.
func _draw() -> void:
	if _art == null:
		return
	if marker == 315 and position.x >= -12 and position.x <= 320:
		# The original renderer draws water over the fish as it returns to the surface.
		var water := _field.cell_at(_origin_pixels)
		var tile_id := _field.tile(water)
		if tile_id != FerrisField.EMPTY:
			_art.draw_frame(self, _art.game, tile_id, water * 16 - world_pixels)
	if shooting and shot_pixels.x >= _camera_pixels - 12 and shot_pixels.x <= _camera_pixels + 320:
		_art.draw_frame(self, _art.game, 232, shot_pixels - world_pixels)


## Return this enemy's frame in the combined game atlas.
func frame() -> int:
	return 283 + _base_frame + _animation_frame


## Return the original enemy collision rectangle in world coordinates.
func hitbox() -> Rect2i:
	var shape: Rect2i = HITBOXES[marker]
	shape.position += world_pixels
	return shape


## Return whether a falling player or a projectile can defeat this enemy.
## by_stomp selects the stomp rule. Bouncing mushrooms are only vulnerable on the ground.
func vulnerable(by_stomp: bool) -> bool:
	if defeated or (marker == 287 and _vertical_step_pixels != 0):
		return false
	return marker in (STOMPABLE if by_stomp else SHOOTABLE)


## Start the enemy's death animation and remove its associated projectile.
func defeat() -> void:
	defeated = true
	shooting = false
	_defeat_y_pixels = world_pixels.y


## Move a mushroom or ball through a 32-pixel bounce. pulse advances its pose.
func _advance_bounce(pulse: bool) -> void:
	if _vertical_step_pixels == 0 and pulse:
		if _animation_frame < 3:
			_animation_frame += 1
		else:
			_vertical_step_pixels = -1
			if marker == 327:
				_animation_frame = 0

	if _vertical_step_pixels == -1:
		if marker == 287 and pulse and _animation_frame > 0:
			_animation_frame -= 1
		if world_pixels.y > _origin_pixels.y - 32:
			world_pixels.y -= 1
		else:
			_vertical_step_pixels = 1

	if _vertical_step_pixels == 1:
		if world_pixels.y < _origin_pixels.y:
			world_pixels.y += 1
		else:
			_vertical_step_pixels = 0


## Move a worm on alternate ticks near the camera and down through openings in field.
func _advance_worm(field: FerrisField, near_camera: bool, tick: int) -> void:
	if (world_pixels.x & 15) == 0 and (world_pixels.y & 15) == 0 \
			and field.role(field.cell_at(world_pixels) + Vector2i.DOWN) != FerrisField.Role.WALL:
		_vertical_step_pixels = 1
	if near_camera and _vertical_step_pixels == 0 and (tick & 1) == 0:
		world_pixels.x -= 1
	world_pixels.y += _vertical_step_pixels
	if (world_pixels.y & 15) == 0:
		_vertical_step_pixels = 0


## Move a crawler or alien and turn at the edge of its platform in field.
## Aliens accelerate when the player is in front within their detection distance.
func _advance_walker(field: FerrisField, player: FerrisPlayer) -> void:
	var step := _horizontal_step_pixels
	var distance := player.world_pixels.x - world_pixels.x
	if marker == 295 and ((step < 0 and distance < 0 and distance >= -80) \
			or (step > 0 and distance > 0 and distance <= 64)):
		step *= 2
	world_pixels.x += step
	# The right edge is tested even if this tick's left check has just turned the actor.
	var feet := world_pixels + Vector2i(0, 16)
	if _horizontal_step_pixels < 0 and field.role(field.cell_at(feet)) != FerrisField.Role.WALL:
		_horizontal_step_pixels = 1
	if _horizontal_step_pixels > 0 and field.role(field.cell_at(feet + Vector2i(15, 0))) != FerrisField.Role.WALL:
		_horizontal_step_pixels = -1
	if marker == 295:
		_base_frame = 16 if _horizontal_step_pixels > 0 else 12


## Follow a ceiling in field until the player passes below this slime.
func _advance_ceiling_slime(field: FerrisField, player: FerrisPlayer) -> void:
	# The original checks Ferris's left edge and the point ten pixels to its right.
	var offset_x := player.world_pixels.x - world_pixels.x
	if player.world_pixels.y > world_pixels.y and (offset_x in range(0, 11)
			or offset_x + 10 in range(0, 16)):
		_vertical_step_pixels = 1
		_horizontal_step_pixels = 0
	world_pixels += Vector2i(_horizontal_step_pixels, _vertical_step_pixels)
	if field.role(field.cell_at(world_pixels) + Vector2i.UP) != FerrisField.Role.WALL \
			or field.role(field.cell_at(world_pixels + Vector2i(15, -16))) != FerrisField.Role.WALL:
		_horizontal_step_pixels = -_horizontal_step_pixels


## Move a walking sweet along its platform and through vertical gaps in field.
func _advance_sweety(field: FerrisField) -> void:
	var cell := field.cell_at(world_pixels)
	var below := field.role(cell + Vector2i.DOWN)
	if (world_pixels.x & 15) == 0 and (world_pixels.y & 15) == 0 \
			and below != FerrisField.Role.WALL and below != FerrisField.Role.CLIMB:
		_vertical_step_pixels = 1
		_horizontal_step_pixels = 0
	world_pixels += Vector2i(_horizontal_step_pixels, _vertical_step_pixels)
	if _vertical_step_pixels == 1 and (world_pixels.y & 15) == 0:
		_horizontal_step_pixels = 1
		_vertical_step_pixels = 0
		_base_frame = 48

	# Only the left-wall check waits for the sprite to line up with a tile.
	cell = field.cell_at(world_pixels)
	if _horizontal_step_pixels < 0 and (world_pixels.x & 15) == 0 \
			and field.role(cell + Vector2i.LEFT) == FerrisField.Role.WALL:
		_horizontal_step_pixels = 1
		_base_frame = 52
	if _horizontal_step_pixels > 0 and field.role(cell + Vector2i.RIGHT) == FerrisField.Role.WALL:
		_horizontal_step_pixels = -1
		_base_frame = 48


## Traverse the corridor in field and turn at walls on the animate beat.
func _advance_jump_slime(field: FerrisField, animate: bool) -> void:
	var cell := field.cell_at(world_pixels)
	var right_wall := field.role(cell + Vector2i.RIGHT) == FerrisField.Role.WALL
	if _horizontal_step_pixels != 0 and (world_pixels.x & 15) == 0 \
			and field.role(cell + Vector2i(_horizontal_step_pixels, 0)) == FerrisField.Role.WALL:
		_horizontal_step_pixels = 0
		_base_frame = 64 if right_wall else 56
		_animation_frame = 0
		_animation_step = 1
	if animate:
		if _horizontal_step_pixels != 0:
			_animation_frame = (_animation_frame + 1) & 3
		else:
			_animation_frame += _animation_step
			if _animation_frame == 3 or _animation_frame == 0:
				_animation_step = -_animation_step
			if _animation_frame == 0:
				_horizontal_step_pixels = -1 if right_wall else 1
				_base_frame = 60
	world_pixels.x += _horizontal_step_pixels


## Move a drip through windup, fall, and splash states on the shared animation beat.
func _advance_drop(field: FerrisField, animate: bool) -> void:
	world_pixels.y += _vertical_step_pixels
	if _vertical_step_pixels > 0 and (world_pixels.y & 15) == 0 \
			and field.role(field.cell_at(world_pixels) + Vector2i.DOWN) == FerrisField.Role.WALL:
		_vertical_step_pixels = 0
		_base_frame = 76
		_animation_frame = 0
	if not animate:
		return
	_animation_frame = (_animation_frame + 1) & 3
	if _animation_frame == 0 and _base_frame == 68:
		_base_frame = 72
		_vertical_step_pixels = 1
	elif _animation_frame == 0 and _base_frame == 76:
		world_pixels = _origin_pixels
		_base_frame = 68


## Move helicopter projectiles toward the left, firing when the player is at its elevation.
func _advance_shot(player: FerrisPlayer) -> void:
	if shooting:
		# The DOS collision test sees the shot before it moves this tick.
		projectile_hitbox = Rect2i(shot_pixels + Vector2i(0, 6), Vector2i(16, 10))
		if (shot_pixels.x >> 4) <= (player.camera_x_pixels >> 4) + 24:
			shot_pixels.x -= 2
		if shot_pixels.x <= player.camera_x_pixels - 16:
			shooting = false
	if not shooting and world_pixels.y - player.world_pixels.y in range(5, 11):
		shot_pixels = world_pixels - Vector2i(12, 0)
		shooting = true
