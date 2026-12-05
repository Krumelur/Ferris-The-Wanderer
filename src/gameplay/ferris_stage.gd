class_name FerrisStage
extends Node2D
## Runs a stage at the original integer gameplay cadence and renders one 320×200 frame.

## Emitted after the level exit or boss defeat.
signal completed(score: int, lives: int)
## Emitted after a death animation. timed_out selects the DOS timeout panel.
signal failed(timed_out: bool)
## Emitted once per attempt when the player reaches the boss arena.
signal boss_started
## Transient sound effect event forwarded to the session.
signal sound_requested(cue: StringName)
## Loop state changes for original continuously keyed AdLib effects.
signal loop_requested(cue: StringName, playing: bool)

## Atlases and glyphs shared with the session menus.
@export var art: FerrisArt

## The authored map after applying this attempt's local state changes.
var field := FerrisField.new()
## Editable terrain with the original collision role attached to each tile.
@export var terrain: TileMapLayer
## Authored Ferris spawn and presentation node.
@export var player: FerrisPlayer
## Container of authored enemy scene instances.
@export var enemies: Node2D
## Draw layer shared by the player and cannon projectiles.
@export var projectiles: Node2D
## Authored boss scene, when this level ends with a fight.
@export var boss: FerrisBoss
## Zero-based stage shown in the DOS score panel.
@export var stage_index := 0
## Displayed score, including pickups collected since the current attempt started.
var score := 0
## Displayed extra lives, including pickups collected since the current attempt started.
var lives := 5
## Remaining original time units.
var time_units := 99
## Emitted stage state is frozen until the session prepares another attempt.
var running := false
## True once the current attempt has reached an end condition.
var _resolved := false
## The simulation clock resets when the stage is loaded.
var _tick := 0
## Each attempt gets its own random phases and boss attack decisions.
var _rng := RandomNumberGenerator.new()
## All enemy placements decoded from tile markers.
var _enemies: Array[FerrisEnemy] = []
## Fixed emitters stored as position, velocity, and cooldown dictionaries.
var _cannons: Array[Dictionary] = []
## Tile animations derived from initial tiles. Each entry holds phase and timers.
var _animations: Array[Dictionary] = []
## Melting bridge cells and the tick on which each began dissolving.
var _bridges: Dictionary[Vector2i, int] = {}
## The one available player shot and its state.
var _shot_pixels := Vector2i.ZERO
var _shot_step_pixels := 0
var _shot_age_ticks := 0
var _shot_flying := false
## Cached loop states prevent repeatedly restarting the sound players.
var _helicopter_playing := false
var _bee_playing := false


## Connect local rendering and player events for this level instance.
func _ready() -> void:
	player.sound_requested.connect(sound_requested.emit)
	player.points_earned.connect(_add_score)
	player.bridge_touched.connect(_start_bridge)
	if boss != null:
		boss.sound_requested.connect(sound_requested.emit)
	projectiles.draw.connect(_draw_projectiles)
	# Running a level directly from the editor starts it outside the campaign.
	if get_parent() == get_tree().root:
		begin(0, 5)
		set_running(true)


## Reload a directly launched level when confirm is pressed after it resolves.
func _unhandled_input(event: InputEvent) -> void:
	if _resolved and get_parent() == get_tree().root and event.is_action_pressed(&"confirm"):
		get_tree().reload_current_scene()


## Initialize the authored level with its initial_score and extra lives.
func begin(initial_score: int, initial_lives: int) -> void:
	score = initial_score
	lives = initial_lives
	player.reset(Vector2i(player.position))
	field.clear()

	# DOS assigns enemy collision priority in column-major placement order.
	# Populate the grid in that order while initializing terrain and actors.
	var enemies_by_cell: Dictionary[Vector2i, Array] = {}
	for child in enemies.get_children():
		var enemy := child as FerrisEnemy
		var cell := field.cell_at(Vector2i(enemy.position))
		if not enemies_by_cell.has(cell):
			enemies_by_cell[cell] = []
		enemies_by_cell[cell].append(enemy)
	for x in range(FerrisField.COLUMNS):
		for y in range(FerrisField.ROWS):
			var cell := Vector2i(x, y)
			var tile_data := terrain.get_cell_tile_data(cell)
			if tile_data != null:
				var coords := terrain.get_cell_atlas_coords(cell)
				field.replace(cell, coords.y * 16 + coords.x, tile_data.get_custom_data("collision_role"))
			_decode_cell(cell)
			for enemy: FerrisEnemy in enemies_by_cell.get(cell, []):
				enemy.begin(_rng, field, art)
				_enemies.append(enemy)
	if boss != null:
		boss.begin(_rng, art)
	# The map's cells now follow changes to the authoritative collision grid.
	field.cell_changed.connect(_update_terrain_cell)
	_update_view()


## Change the visible tile at cell after its tile_id or role_id changed in the field.
func _update_terrain_cell(cell: Vector2i, tile_id: int, role_id: int) -> void:
	if tile_id == FerrisField.EMPTY:
		terrain.erase_cell(cell)
	else:
		terrain.set_cell(cell, 0, Vector2i(tile_id % 16, tile_id / 16), role_id + 1)


## Start or suspend simulation and the effects coupled to it.
func set_running(value: bool) -> void:
	running = value and not _resolved
	if not running:
		_set_loops(false, false)


## Sample controls once per fixed physics tick and update the displayed scene.
func _physics_process(_delta: float) -> void:
	if not running:
		return
	var direction := Vector2i(int(Input.is_action_pressed(&"move_right"))
			- int(Input.is_action_pressed(&"move_left")), int(Input.is_action_pressed(&"move_down"))
			- int(Input.is_action_pressed(&"move_up")))
	simulate(direction, Input.is_action_pressed(&"jump"), Input.is_action_pressed(&"shoot"),
			Input.is_action_just_pressed(&"restart"))
	_update_view()


## Run one gameplay tick with direction, jump, shoot and restart inputs.
func simulate(direction: Vector2i, jump_held: bool, shoot_held: bool, restart_pressed: bool) -> void:
	if not running:
		return
	_tick += 1
	_update_tiles()
	_update_cannons()
	_update_shot()
	for enemy in _enemies:
		enemy.advance(field, player, _tick)
	if boss != null:
		var was_active := boss.active
		boss.advance(player, _tick)
		if boss.active and not was_active:
			boss_started.emit()
		if boss.finished:
			_win()
			return
	if not player.dying and restart_pressed:
		player.kill()
	_resolve_combat()

	if not player.dying and _tick % 100 == 1 and _tick > 1:
		if time_units > 0:
			time_units -= 1
			player.invulnerable_units = maxi(0, player.invulnerable_units - 1)
		else:
			player.kill()

	player.move(field, direction, jump_held)
	if shoot_held and _shot_step_pixels == 0 and player.aim() != 0:
		_fire()
	if not player.dying and player.world_pixels.y < FerrisPlayer.BOTTOM_PIXELS:
		_collect_cell()
	if not _resolved and player.world_pixels.y >= FerrisPlayer.BOTTOM_PIXELS:
		_resolved = true
		set_running(false)
		failed.emit(time_units == 0)
		return
	_set_loops(running and player.flying and not player.dying, running and boss != null \
			and boss.kind == 0 and boss.active)


## Update the visible node transforms from the simulation's integer camera and actor state.
func _update_view() -> void:
	var camera_pixels := player.camera_x_pixels
	var shake := boss.camera_shake_pixels() if boss != null else 0
	# Shake only the world canvas so the HUD keeps its original fixed position.
	terrain.position = Vector2i(-camera_pixels, shake)
	enemies.position.y = shake
	for enemy in _enemies:
		enemy.update_view(camera_pixels)
	if boss != null:
		boss.update_view(camera_pixels)
		boss.position.y = shake
	player.update_view(camera_pixels)
	player.position.y += shake
	projectiles.position.y = shake
	projectiles.queue_redraw()
	queue_redraw()


## Draw the stationary HUD and earned invulnerability counter above the world.
func _draw() -> void:
	if field.tiles.is_empty():
		return
	if player.invulnerable_units > 0 and not player.dying:
		art.draw_text(self, "%02d" % player.invulnerable_units, Vector2i(2, 2))
	_draw_hud()


## Draw cannon rounds and the active player shot between enemies and Ferris.
func _draw_projectiles() -> void:
	var camera := Vector2i(player.camera_x_pixels, 0)
	for cannon in _cannons:
		var cannon_shot: Vector2i = cannon.position
		if cannon.delay == 0 and _in_view(cannon_shot.x):
			art.draw_frame(projectiles, art.game, 230 if cannon.step < 0 else 231, cannon_shot - camera)
	if _shot_step_pixels != 0:
		var frame := 234
		if _shot_flying:
			frame = 232 if _shot_step_pixels < 0 else 233
		art.draw_frame(projectiles, art.game, frame, _shot_pixels - camera)


## Initialize animation or cannon state for the terrain at cell.
func _decode_cell(cell: Vector2i) -> void:
	var tile_id := field.tile(cell)
	if tile_id >= 59 and tile_id <= 62:
		_animations.append({"cell": cell, "kind": 0, "frame": tile_id - 59, "age": 0, "step": 1})
	elif tile_id == 63:
		_animations.append({"cell": cell, "kind": 1, "frame": _rng.randi_range(0, 3), "age": 0})
	elif tile_id >= 67 and tile_id < 123:
		var random_phase := ((tile_id - 67) >> 2) not in [5, 13]
		_animations.append({"cell": cell, "kind": 2, "base": tile_id,
				"frame": _rng.randi_range(0, 3) if random_phase else 0})
		if tile_id in [67, 71]:
			var direction := -1 if tile_id == 67 else 1
			var origin := cell * FerrisField.CELL_PIXELS + Vector2i(-8 if direction < 0 else 11, 0)
			_cannons.append({"origin": origin, "position": origin, "step": direction * 2,
					"delay": _rng.randi_range(0, 40)})


## Advance looping tiles, regenerating barriers, steam and bridge collapse on their DOS beats.
func _update_tiles() -> void:
	for animation in _animations:
		var cell: Vector2i = animation.cell
		match int(animation.kind):
			0:
				animation.age += 1
				var delay := 250 if animation.frame in [0, 4] else 110
				if animation.age >= delay:
					animation.age = 0
					animation.frame += animation.step
					if animation.frame in [0, 4]:
						animation.step = -animation.step
					var open := int(animation.frame) == 4
					field.replace(cell, FerrisField.EMPTY if open else 59 + int(animation.frame),
							FerrisField.Role.BACKGROUND if open else FerrisField.Role.WALL)
			1:
				animation.age += 1
				var delay := 250 if animation.frame == 4 else 20
				if animation.age >= delay:
					animation.age = 0
					animation.frame += 1
					if animation.frame == 5:
						animation.frame = -1
					var open := int(animation.frame) in [-1, 4]
					field.replace(cell, FerrisField.EMPTY if open else 63 + int(animation.frame),
							FerrisField.Role.BACKGROUND if open else FerrisField.Role.HAZARD)
			2:
				if _tick % 12 == 0:
					animation.frame = (int(animation.frame) + 1) & 3
					field.replace(cell, int(animation.base) + int(animation.frame), field.role(cell))
	for cell in _bridges.keys():
		var age := _tick - _bridges[cell]
		if age >= 18:
			field.replace(cell, FerrisField.EMPTY, FerrisField.Role.BACKGROUND)
			_bridges.erase(cell)
		else:
			field.replace(cell, 56 + floori(age / 6.0), field.role(cell))


## Start a single collapse timer for the tile at cell.
func _start_bridge(cell: Vector2i) -> void:
	if not _bridges.has(cell):
		_bridges[cell] = _tick


## Advance existing cannon projectiles until they reach a wall or leave the playfield.
func _update_cannons() -> void:
	for cannon in _cannons:
		if cannon.delay > 0:
			cannon.delay -= 1
		var shot: Vector2i = cannon.position
		var sample := shot + Vector2i(7 if cannon.step < 0 else 5, 0)
		if field.role(field.cell_at(sample)) == FerrisField.Role.WALL \
				or sample.x < 0 or sample.x >= FerrisField.COLUMNS * FerrisField.CELL_PIXELS:
			cannon.position = cannon.origin
			cannon.delay = 40
		elif cannon.delay == 0:
			cannon.position = shot + Vector2i(cannon.step, 0)


## Fire the one player projectile along the DOS direction appropriate to the equipped vehicle.
func _fire() -> void:
	var direction := player.aim()
	_shot_flying = player.flying
	_shot_age_ticks = 0
	_shot_step_pixels = direction * 3
	_shot_pixels = player.world_pixels + Vector2i(12 if direction > 0 else (-15 if _shot_flying else 2), 0)
	sound_requested.emit(&"shoot")


## Advance the current shot, including its original sinusoidal offset relative to Ferris.
func _update_shot() -> void:
	if _shot_step_pixels == 0:
		return
	_shot_pixels.x += _shot_step_pixels
	if not _shot_flying:
		_shot_pixels.y = player.world_pixels.y + roundi(sin(_shot_age_ticks * TAU / 180.0) * 9.0)
	_shot_age_ticks += 1
	if _shot_pixels.x < player.camera_x_pixels - 12 or _shot_pixels.x > player.camera_x_pixels + 323:
		_shot_step_pixels = 0


## Resolve damage using the original separately sized, inclusive sprite hitboxes.
func _resolve_combat() -> void:
	var player_box := player.hitbox()
	var inclusive_body := player_box.grow(1)
	# Enemy projectiles strike before Ferris's shot can defeat the firing enemy.
	if not player.dying and player.invulnerable_units == 0:
		for enemy in _enemies:
			if enemy.projectile_hitbox.has_area() and inclusive_body.intersects(enemy.projectile_hitbox):
				player.kill()
				break
		for cannon in _cannons:
			var cannon_shot: Vector2i = cannon.position
			if cannon.delay == 0 and inclusive_body.intersects(
					Rect2i(cannon_shot + Vector2i(0, 6), Vector2i(16, 3))):
				player.kill()
				break

	if _shot_step_pixels != 0:
		var shot_box := Rect2i(_shot_pixels, Vector2i(8, 8))
		if _shot_flying:
			shot_box = Rect2i(_shot_pixels + Vector2i(0, 3), Vector2i(16, 6))
		for enemy in _enemies:
			if not enemy.defeated and enemy.hitbox().grow(1).intersects(shot_box):
				if enemy.vulnerable(false):
					enemy.defeat()
					_shot_step_pixels = 0
					_add_score(100)
					sound_requested.emit(&"hit")
				break
		if _shot_step_pixels != 0 and boss != null and boss.hit_by(shot_box):
			_shot_step_pixels = 0

	if player.dying or player.invulnerable_units > 0:
		return
	for enemy in _enemies:
		if not enemy.defeated and enemy.hitbox().intersects(inclusive_body):
			if player.falling and enemy.vulnerable(true):
				enemy.defeat()
				_shot_step_pixels = 0
				_add_score(100)
				sound_requested.emit(&"hit")
			else:
				player.kill()
			break
	if boss != null and boss.hurts(player_box):
		player.kill()


## Apply the hazard or collectible at the center of Ferris's 16-pixel frame.
func _collect_cell() -> void:
	var cell := field.cell_at(player.world_pixels + Vector2i(8, 8))
	var role := field.role(cell)
	if role == FerrisField.Role.HAZARD:
		player.kill()
	if role != FerrisField.Role.COLLECT:
		return

	var tile_id := field.tile(cell)
	_add_score(150)
	sound_requested.emit(&"collect")
	match tile_id:
		124:
			field.replace(cell, 27, FerrisField.Role.WALL)
			return
		220:
			lives = mini(99, lives + 1)
		221:
			player.armed = true
		222, 223, 224:
			player.keys[tile_id - 222] += 1
		225:
			player.flying = true
			player.falling = false
		226:
			player.invulnerable_units = 20
		227:
			time_units = mini(99, time_units + 20)
		228, 229:
			_win()
	field.replace(cell, FerrisField.EMPTY, FerrisField.Role.BACKGROUND)


## Add points to the attempt score.
func _add_score(points: int) -> void:
	score += points


## Close the attempt successfully and award the remaining time bonus.
func _win() -> void:
	if _resolved:
		return
	_add_score(time_units * 100)
	time_units = 0
	_resolved = true
	set_running(false)
	completed.emit(score, lives)


## Update helicopter and bee loops only when the corresponding state changes.
func _set_loops(helicopter: bool, bee: bool) -> void:
	if helicopter != _helicopter_playing:
		_helicopter_playing = helicopter
		loop_requested.emit(&"helicopter", helicopter)
	if bee != _bee_playing:
		_bee_playing = bee
		loop_requested.emit(&"boss_bee", bee)


## Check whether an object's left edge at x_pixels can intersect the camera.
func _in_view(x_pixels: int) -> bool:
	return x_pixels >= player.camera_x_pixels - 16 and x_pixels < player.camera_x_pixels + 320


## Draw the original panel and counters under the scrolling stage.
func _draw_hud() -> void:
	draw_rect(Rect2(0, 176, 320, 24), Color.BLACK)
	art.draw_frame(self, art.panel, 0, Vector2i(0, 176), Vector2i(320, 32))
	art.draw_text(self, "%06d" % score, Vector2i(52, 185))
	art.draw_text(self, "%02d" % lives, Vector2i(156, 185))
	art.draw_text(self, "%02d" % stage_index, Vector2i(227, 185))
	art.draw_text(self, "%02d" % time_units, Vector2i(292, 185))
