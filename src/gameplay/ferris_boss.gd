class_name FerrisBoss
extends Node2D
## Simulates the Bee, Foot, or Carpet fight at the original final camera position.

## Campaign levels that finish through a boss rather than an exit tile.
const STAGES := [8, 17, 26]
## Hit counts for the Bee, Foot, and Carpet in order.
const REQUIRED_HITS := [10, 15, 15]

## A boss floor impact or Carpet sound.
signal sound_requested(cue: StringName)

## Boss type in STAGES order.
@export var kind: int
## Representative frame shown when this boss scene is opened by itself.
@export var preview: Sprite2D

var _art: FerrisArt
## Current sprite origin in native world pixels.
var world_pixels: Vector2i
## True once the camera has reached the boss arena.
var active := false
## True once the player has dealt enough shots.
var defeated := false
## True once the exit animation has completed.
var finished := false
## World position for the Carpet's projectile.
var shot_pixels := Vector2i.ZERO
## True while the Carpet projectile is travelling.
var shooting := false
## Current boss animation frame or extension phase.
var _frame := 0
## Total successful player shots in this attempt.
var _hits := 0
## Bee growth state that advances only on its ten-tick animation beat.
var _bee_size := 0
## Number of game timer steps since the Bee became visible.
var _bee_wait := 0
## Position in the Carpet's 180-tick hover cycle.
var _hover_ticks := 0
## Ticks elapsed in a movement or display phase.
var _phase_ticks := 0
## Horizontal movement per tick.
var _horizontal_step_pixels := 0
## Vertical movement per step for the Foot.
var _lift_step_pixels := 0
## Alternating screen offset while the Foot holds its stomp.
var _foot_shake := -1
## The Carpet projectile's horizontal movement per alternate tick.
var _shot_step_pixels := 0
## Position of this encounter at the beginning of the fight.
var _origin_pixels: Vector2i
## Vertical position where the Bee's defeat begins.
var _defeat_y_pixels := 0
## Per-stage random source for the three boss attacks.
var _rng: RandomNumberGenerator


## Initialize the fight from its placed scene using the stage's rng and art.
func begin(rng: RandomNumberGenerator, art: FerrisArt) -> void:
	_rng = rng
	_art = art
	_origin_pixels = Vector2i(position)
	world_pixels = _origin_pixels
	preview.hide()


## Position the boss canvas relative to camera_pixels and redraw the current pose.
func update_view(camera_pixels: int) -> void:
	# Boss components and projectiles use world coordinates in the original drawing rules.
	position = Vector2i(-camera_pixels, 0)
	queue_redraw()


## Return the original one-pixel camera shake while the Foot is fully extended.
func camera_shake_pixels() -> int:
	if kind == 1 and active and not defeated and world_pixels.y == 32:
		return _foot_shake
	return 0


## Advance the boss against player on the stage's fixed simulation tick.
func advance(player: FerrisPlayer, tick: int) -> void:
	if finished:
		return
	if kind == 0 and active and tick > 1 and tick % 100 == 1:
		_bee_wait += 1
	if player.camera_x_pixels >= FerrisPlayer.MAX_SCROLL_PIXELS:
		active = true
	if defeated:
		_advance_defeat()
		return
	match kind:
		0:
			_advance_bee(player.camera_x_pixels, tick)
		1:
			_advance_foot(player)
		2:
			if active:
				_advance_carpet(player, tick)


## Apply shot damage when shot_box intersects this boss's weak point. Return whether it was hit.
func hit_by(shot_box: Rect2i) -> bool:
	if not active or defeated:
		return false
	var weak_points := [Rect2i(20, 5, 24, 41), Rect2i(10, 96, 60, 30), Rect2i(28, -12, 16, 22)]
	var weak_point: Rect2i = weak_points[kind]
	weak_point.position += world_pixels
	if not weak_point.grow(1).intersects(shot_box):
		return false
	_hits += 1
	if kind == 0 and _bee_size == 0:
		_bee_size = 1
	sound_requested.emit(&"hit")
	if _hits >= REQUIRED_HITS[kind]:
		defeated = true
		shooting = false
		match kind:
			0:
				_phase_ticks = 0
				_defeat_y_pixels = world_pixels.y
			1:
				_frame = 5
				_horizontal_step_pixels = -1
	return true


## Test the player's body against the boss or its active projectile.
func hurts(player_box: Rect2i) -> bool:
	if not active or finished or (defeated and kind != 0):
		return false
	# Pascal's rectangle collision test includes touching edges.
	var body := player_box.grow(1)
	match kind:
		0:
			return body.intersects(Rect2i(world_pixels + Vector2i(20, 5), Vector2i(24, 41)))
		1:
			return world_pixels.y > 0 and body.intersects(
					Rect2i(world_pixels + Vector2i(10, 100), Vector2i(60, 28)))
		2:
			return body.intersects(Rect2i(shot_pixels, Vector2i(10, 10)))
	return false


## Draw the active boss and its independent parts at their world positions.
func _draw() -> void:
	if _art == null or not active or finished:
		return
	var screen := world_pixels
	match kind:
		0:
			if _bee_size == 0:
				_art.draw_frame(self, _art.game, 283 + _frame, screen)
			else:
				var bee_frame := 3 + _bee_size if _bee_size < 3 else _frame
				_art.draw_frame(self, _art.bee, bee_frame, screen, Vector2i(64, 64))
		1:
			if defeated:
				_art.draw_frame(self, _art.foot, _frame,
						screen + Vector2i(0, 96), Vector2i(96, 128))
			else:
				_art.draw_frame(self, _art.foot, 0, screen, Vector2i(96, 128))
				if world_pixels.y > 0:
					_art.draw_frame(self, _art.foot, world_pixels.y >> 3,
							Vector2i(screen.x + 64, 0), Vector2i(96, 128))
		2:
			var size := Vector2i(112, 32)
			if defeated:
				_art.draw_frame(self, _art.carpet, 2, screen + Vector2i(28, 0), size)
			else:
				_art.draw_frame(self, _art.carpet, 4, screen, size)
				_art.draw_frame(self, _art.carpet, _frame, screen + Vector2i(28, -12), size)
				_art.draw_frame(self, _art.carpet, 3, shot_pixels, size)
				if shot_pixels.y > 130:
					_art.draw_frame(self, _art.carpet, 3, screen + Vector2i(34, -20), size)


## Hover and animate on the stage tick, then charge relative to the camera when visible.
func _advance_bee(camera_x_pixels: int, tick: int) -> void:
	world_pixels.y = _origin_pixels.y + roundi(sin((tick % 180) * TAU / 90.0) * 8.0)
	if active:
		if _rng.randi_range(0, 59) == 0 and _horizontal_step_pixels == 0 \
				and _bee_wait > 2 and _bee_size == 3:
			_horizontal_step_pixels = -8
		world_pixels.x += _horizontal_step_pixels
		if world_pixels.x < camera_x_pixels + 100:
			_horizontal_step_pixels = 3
		if world_pixels.x >= _origin_pixels.x:
			world_pixels.x = _origin_pixels.x
			_horizontal_step_pixels = 0
	if tick % 10 == 0:
		if _bee_size in [1, 2]:
			_bee_size += 1
		_frame = [0, 1, 2, 3, 2, 1][(tick / 10) % 6]


## Move the Foot over player and alternate between descent, impact, and retraction.
func _advance_foot(player: FerrisPlayer) -> void:
	if active:
		_foot_shake = -_foot_shake
	if _rng.randi_range(0, 149) == 0 and world_pixels.y == 0:
		_horizontal_step_pixels = 0
		_lift_step_pixels = 8
	if active and (_rng.randi_range(0, 99) == 0 or world_pixels.x <= player.camera_x_pixels + 5
			or world_pixels.x >= player.camera_x_pixels + 200):
		if _horizontal_step_pixels == 0:
			_horizontal_step_pixels = -1 if player.world_pixels.x < world_pixels.x else 1
		else:
			_horizontal_step_pixels = -_horizontal_step_pixels

	# The original byte counter keeps advancing between attacks and wraps at 256.
	_phase_ticks = (_phase_ticks + 1) & 255
	if (_phase_ticks == 3 and world_pixels.y < 32 and _lift_step_pixels == 8) \
			or (_phase_ticks == 7 and world_pixels.y > 0 and _lift_step_pixels == -8):
		_phase_ticks = 0
		world_pixels.y += _lift_step_pixels
		if active and world_pixels.y == 32:
			sound_requested.emit(&"boss_foot")
	elif _phase_ticks == 20 and world_pixels.y == 32:
		_lift_step_pixels = -8
		_phase_ticks = 0
	if world_pixels.y == 0:
		world_pixels.x += _horizontal_step_pixels


## Hover and launch toward player. The projectile moves on even stage ticks.
func _advance_carpet(player: FerrisPlayer, tick: int) -> void:
	_hover_ticks = (_hover_ticks + 1) % 180
	world_pixels.y = _origin_pixels.y + roundi(sin(_hover_ticks * TAU / 90.0) * 8.0)
	if _hover_ticks == 0:
		sound_requested.emit(&"boss_carpet")
	if not shooting:
		shot_pixels = world_pixels + Vector2i(34, -20)
	if _rng.randi_range(0, 29) == 0 and not shooting and player.world_pixels.y > world_pixels.y + 16:
		var aim := player.world_pixels - world_pixels
		_shot_step_pixels = aim.x / aim.y
		shooting = true
		_phase_ticks = 0
	if shooting and (tick & 1) == 0:
		shot_pixels += Vector2i(_shot_step_pixels, 1)
		if shot_pixels.y > 176 or shot_pixels.x < player.camera_x_pixels + 16:
			shooting = false
		_phase_ticks = (_phase_ticks + 1) & 255
		if _phase_ticks == 6:
			_frame = (_frame + 1) % 3
			if _frame != 0:
				_phase_ticks = 0


## Finish the fight once the defeated boss has left the playfield.
func _advance_defeat() -> void:
	match kind:
		0:
			_phase_ticks += 1
			if _phase_ticks <= 22:
				world_pixels.y = _defeat_y_pixels + FerrisPlayer.death_offset(_phase_ticks)
			else:
				world_pixels.y += 4
			finished = world_pixels.y >= 135
		1:
			_phase_ticks = (_phase_ticks + 1) & 255
			if _phase_ticks > 10:
				_phase_ticks = 0
				_frame = 5 + (_frame - 4) % 8
			world_pixels.x += _horizontal_step_pixels
			finished = world_pixels.x < FerrisPlayer.MAX_SCROLL_PIXELS - 15 \
					or world_pixels.x > FerrisPlayer.MAX_SCROLL_PIXELS + 246
		2:
			world_pixels.y += 2
			finished = world_pixels.y >= 176
