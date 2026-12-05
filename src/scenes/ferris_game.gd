class_name FerrisGame
extends Node2D
## Runs the DOS-style menus and connects the campaign, stage, records, and audio.

## The original progression password earned after each of the 27 stages.
const PASSWORDS := [
	"KISSME", "GEKKO", "XRATED", "DRUMBEAT", "POPCORN", "BASTARD", "SHAGGY",
	"HICHEATER", "BRAINDEAD", "SUCKER", "NOPANIC", "MIXEDUP", "SCUMM", "KICKME",
	"SWEETS", "KILLMARIO", "HEADACHE", "EXTASY", "LEVELCODE", "PASSION", "MELTDOWN",
	"KNOCKOUT", "REDROSE", "MOONWALK", "ERROR", "RESTLESS", "TOMCAT",
]
## The score list persists locally between sessions.
const RECORD_PATH := "user://high_scores.cfg"
## Outline positions around the options printed on the original title sign.
const MENU_RECTS := [Rect2i(105, 37, 110, 15), Rect2i(105, 54, 110, 15), Rect2i(105, 71, 110, 15)]
## Title-only guide positioned beside the original sign and above the logo.
const MENU_GUIDE_RECT := Rect2i(231, 33, 86, 59)
## Set by the guide's inner width and the original 8-pixel glyphs.
const MENU_GUIDE_GLYPHS := 10
## The warm edge of the sign ties the added controls to the original art.
const MENU_HIGHLIGHT := Color("#ffde8a")
## Dark blue keeps the guide legible over the original title sky.
const MENU_GUIDE_BACKGROUND := Color("#111632")
## The original menu and stage flow.
enum Screen { INTRO, TITLE, RECORDS, PASSWORD, READY, PLAY, PAUSE, CLEARED, TIMEOUT,
	GAME_OVER, ENTER_RECORD, ENDING }

## Shared original art used by the stage and menus.
@export var art: FerrisArt
## Individual level scenes ordered by their campaign progression.
@export var levels: Array[PackedScene]
## Audio routing for music and effects.
@export var audio: FerrisAudio

## The currently instantiated level, below the menu overlays.
var stage: FerrisStage

## Active screen in the original startup and game flow.
var screen := Screen.INTRO
## Elapsed seconds in the current screen.
var _screen_secs := 0.0
## Selected title menu row for keyboard and controller input.
var _menu_item := 0
## Text currently entered on the password or high-score screen.
var _entry := ""
## True when the entered level password is unknown.
var _bad_password := false
## Current stage, zero-based.
var _stage_index := 0
## Run score at the beginning of the current attempt.
var _retained_score := 0
## Extra lives at the beginning of the current attempt.
var _retained_lives := 5
## Score reached on the last completed or failed stage.
var _result_score := 0
## High scores in score order, with initials/name, level and score.
var _records: Array[Dictionary] = []
## Which of the six randomized DOS gameplay tracks is playing.
var _level_track := 1
## Gameplay screens draw the stage below this scene.
var _stage_screens := [Screen.READY, Screen.PLAY, Screen.PAUSE, Screen.CLEARED,
	Screen.TIMEOUT, Screen.GAME_OVER]


## Load records and begin the two-card Ferris startup.
func _ready() -> void:
	get_window().min_size = Vector2i(320, 200)
	_load_records()
	_show(Screen.INTRO)
	audio.set_track(0, FerrisAudio.Cue.TITLE)


## Animate splash cards, text cursors, and the original bedroom ending.
func _process(delta: float) -> void:
	_screen_secs += delta
	if screen == Screen.INTRO and _screen_secs >= 5.0:
		_show(Screen.TITLE)
	if screen == Screen.INTRO or screen == Screen.ENDING or screen in _stage_screens \
			or screen == Screen.PASSWORD or screen == Screen.ENTER_RECORD:
		queue_redraw()


## Handle project Input Map actions and send character entry only to the active DOS prompt.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fullscreen"):
		var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen
				else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if event.is_action_pressed(&"toggle_sound"):
		audio.toggle_effects()
		return
	if event.is_action_pressed(&"toggle_music"):
		audio.toggle_music()
		return
	if event.is_action_pressed(&"toggle_soundtrack"):
		audio.toggle_soundtrack()
		return
	if event.is_action_pressed(&"quit_run") and screen in _stage_screens:
		_return_to_title()
		return
	if event.is_action_pressed(&"pause"):
		if screen == Screen.PLAY:
			_show(Screen.PAUSE)
			return
		if screen == Screen.PAUSE:
			_show(Screen.PLAY)
			return
	if screen == Screen.RECORDS and event.is_action_pressed(&"ui_cancel"):
		_show(Screen.TITLE)
		return
	if screen == Screen.PASSWORD or screen == Screen.ENTER_RECORD:
		if event.is_action_pressed(&"confirm") or event.is_action_pressed(&"menu_confirm"):
			_submit_entry()
			return
		if event.is_action_pressed(&"ui_cancel"):
			_return_to_title()
			return
		if event is InputEventKey and event.pressed:
			_handle_text_key(event)
		return
	if screen == Screen.TITLE:
		# Use the action's edge so stick motion above the deadzone moves one row per tilt.
		var up := int(Input.is_action_just_pressed_by_event(&"move_up", event, true))
		var down := int(Input.is_action_just_pressed_by_event(&"move_down", event, true))
		if up != down:
			_menu_item = posmod(_menu_item + down - up, MENU_RECTS.size())
			queue_redraw()
			return
	var accepted := event.is_action_pressed(&"confirm") or event.is_action_pressed(&"menu_confirm") \
			or event.is_action_pressed(&"jump") or event.is_action_pressed(&"shoot")
	if accepted:
		_confirm()


## Draw the selected DOS presentation, or overlay the active stage.
func _draw() -> void:
	match screen:
		Screen.INTRO:
			_draw_intro()
		Screen.TITLE:
			_draw_title_menu()
		Screen.RECORDS, Screen.ENTER_RECORD:
			_draw_records()
		Screen.PASSWORD:
			draw_texture(art.password, Vector2.ZERO)
			_draw_entry(Vector2i(123, 101))
			if _bad_password:
				art.draw_text(self, "UNKNOWN PASSWORD", Vector2i(96, 130))
		Screen.ENDING:
			_draw_ending()
		Screen.READY, Screen.PAUSE, Screen.TIMEOUT, Screen.GAME_OVER:
			var frame: int = {Screen.READY: 1, Screen.GAME_OVER: 2, Screen.TIMEOUT: 3, Screen.PAUSE: 4}[screen]
			art.draw_frame(self, art.panel, frame, Vector2i(94, 97), Vector2i(320, 32))
		Screen.CLEARED:
			draw_rect(Rect2(66, 138, 194, 21), Color.BLACK)
			art.draw_text(self, "PASSWORD FOR NEXT LEVEL", Vector2i(70, 140))
			var password: String = PASSWORDS[_stage_index]
			art.draw_text(self, password, Vector2i(160 - password.length() * 4, 150))


## Move between screens and synchronize the stage's visibility and simulation.
func _show(next: Screen) -> void:
	screen = next
	_screen_secs = 0.0
	if stage != null:
		stage.visible = next in _stage_screens
		stage.set_running(next == Screen.PLAY)
	audio.set_music_paused(next == Screen.READY or next == Screen.PAUSE or next == Screen.CLEARED)
	queue_redraw()


## Draw the original sign, a one-pixel selection outline, and the active keyboard guide.
func _draw_title_menu() -> void:
	draw_texture(art.title, Vector2.ZERO)
	var selected: Rect2i = MENU_RECTS[_menu_item]
	draw_rect(Rect2(selected.grow(1)), MENU_GUIDE_BACKGROUND, false)
	draw_rect(Rect2(selected), MENU_HIGHLIGHT, false)

	draw_rect(Rect2(MENU_GUIDE_RECT), MENU_GUIDE_BACKGROUND)
	draw_rect(Rect2(MENU_GUIDE_RECT), MENU_HIGHLIGHT, false)
	var text_origin := MENU_GUIDE_RECT.position + Vector2i(4, 5)
	art.draw_text(self, "MOVE", text_origin, MENU_HIGHLIGHT)
	art.draw_text(self, _menu_key_hint(&"move_up"), text_origin + Vector2i(0, 10))
	art.draw_text(self, _menu_key_hint(&"move_down"), text_origin + Vector2i(0, 20))
	art.draw_text(self, "SELECT", text_origin + Vector2i(0, 34), MENU_HIGHLIGHT)
	art.draw_text(self, _menu_key_hint(&"confirm"), text_origin + Vector2i(0, 44))


## Return the keyboard bindings for action, including an alternate when it fits.
func _menu_key_hint(action: StringName) -> String:
	var hint := ""
	for binding in InputMap.action_get_events(action):
		var key := binding as InputEventKey
		if key == null:
			continue
		# Resolve physical bindings to printed keys on the current keyboard layout.
		var keycode := key.get_keycode_with_modifiers()
		if key.physical_keycode != KEY_NONE:
			keycode = key.get_physical_keycode_with_modifiers()
			if DisplayServer.get_name() != "headless":
				var layout_key := DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode)
				keycode = (layout_key | key.get_modifiers_mask()) as Key
		elif key.keycode == KEY_NONE:
			keycode = key.get_key_label_with_modifiers()
		var label := OS.get_keycode_string(keycode).replace("+", " ")
		if hint.is_empty():
			hint = label.left(MENU_GUIDE_GLYPHS)
		elif hint.length() + 4 + label.length() <= MENU_GUIDE_GLYPHS:
			return hint + " OR " + label
	return hint if not hint.is_empty() else "NO KEY"


## Handle confirmation for all screens that do not accept typed characters.
func _confirm() -> void:
	match screen:
		Screen.INTRO:
			_show(Screen.TITLE)
		Screen.TITLE:
			match _menu_item:
				0:
					_entry = ""
					_bad_password = false
					audio.set_track(-1)
					_show(Screen.PASSWORD)
				1:
					_show(Screen.RECORDS)
				2:
					get_tree().quit()
		Screen.RECORDS:
			_show(Screen.TITLE)
		Screen.READY, Screen.PAUSE:
			_show(Screen.PLAY)
		Screen.CLEARED:
			if _screen_secs >= 0.2:
				_advance_stage()
		Screen.TIMEOUT:
			_finish_failed_attempt()
		Screen.GAME_OVER, Screen.ENDING:
			_offer_record()


## Edit the active password or name buffer from a Godot key event.
func _handle_text_key(event: InputEventKey) -> void:
	if event.keycode == KEY_BACKSPACE:
		_entry = _entry.left(maxi(0, _entry.length() - 1))
		_bad_password = false
	elif event.unicode != 0:
		var character := String.chr(event.unicode).to_upper()
		var allowed := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
		var limit := 9
		if screen == Screen.ENTER_RECORD:
			allowed += "0123456789 -"
			limit = 13
		if _entry.length() < limit and allowed.contains(character):
			_entry += character
			_bad_password = false
	queue_redraw()


## Validate a level password or persist the high score name when entering a record.
func _submit_entry() -> void:
	if screen == Screen.ENTER_RECORD:
		var name := _entry.strip_edges()
		if name.is_empty():
			name = "FERRIS"
		_records.append({"name": name, "level": _stage_index, "score": _result_score})
		_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.score) > int(b.score))
		_records.resize(15)
		_save_records()
		_return_to_title()
		_show(Screen.RECORDS)
		return

	var start := 0 if _entry.is_empty() else PASSWORDS.find(_entry) + 1
	if not _entry.is_empty() and start == 0:
		_bad_password = true
		queue_redraw()
		return
	_retained_score = 0
	_result_score = 0
	_retained_lives = 5
	if start == PASSWORDS.size():
		_stage_index = start - 1
		_show(Screen.ENDING)
	else:
		_stage_index = start
		_level_track = _choose_track(-1)
		_begin_stage()


## Prepare the current stage in Get Ready, with the original first and last track assignments.
func _begin_stage() -> void:
	# Create each attempt from the authored scene, including pickups and actor spawns.
	if stage != null:
		stage.set_running(false)
		stage.hide()
		stage.queue_free()
	stage = levels[_stage_index].instantiate() as FerrisStage
	stage.completed.connect(_on_stage_completed)
	stage.failed.connect(_on_stage_failed)
	stage.boss_started.connect(_on_boss_started)
	stage.sound_requested.connect(audio.play_effect)
	stage.loop_requested.connect(audio.set_loop)
	add_child(stage)
	stage.begin(_retained_score, _retained_lives)
	audio.set_track(-1)
	_show(Screen.READY)
	audio.set_track(_stage_music_number(), FerrisAudio.Cue.STAGE)


## Return the original track number for the current stage.
func _stage_music_number() -> int:
	if _stage_index == 0:
		return 1
	if _stage_index == FerrisBoss.STAGES[-1]:
		return 7
	return _level_track


## Switch the bundled music when the first boss becomes active.
func _on_boss_started() -> void:
	if _stage_index == FerrisBoss.STAGES[0]:
		audio.set_track(_stage_music_number(), FerrisAudio.Cue.FIRST_BOSS)


## Save stage completion totals before showing the next password.
func _on_stage_completed(new_score: int, new_lives: int) -> void:
	_retained_score = new_score
	_result_score = new_score
	_retained_lives = new_lives
	_show(Screen.CLEARED)


## Preserve the visible final score while the attempt resolves.
func _on_stage_failed(timed_out: bool) -> void:
	_result_score = stage.score
	if timed_out:
		_show(Screen.TIMEOUT)
	else:
		_finish_failed_attempt()


## Use one life and roll the attempt back, or enter the original Game Over flow.
func _finish_failed_attempt() -> void:
	_retained_lives -= 1
	if _retained_lives < 0:
		audio.set_track(-1)
		_show(Screen.GAME_OVER)
	else:
		_begin_stage()


## Start the next map, or play the ending after the final boss.
func _advance_stage() -> void:
	if _stage_index == PASSWORDS.size() - 1:
		audio.set_track(-1)
		_show(Screen.ENDING)
		return
	_stage_index += 1
	_level_track = _choose_track(_level_track)
	_begin_stage()


## Choose a stage track from 1 to 6, skipping previous when it is a stage track.
func _choose_track(previous: int) -> int:
	var track := randi_range(1, 6)
	if track == previous:
		return (track % 6) + 1
	return track


## Ask for a name only when the run score belongs on the original 15-row board.
func _offer_record() -> void:
	if _result_score > int(_records.back().score):
		_entry = ""
		_show(Screen.ENTER_RECORD)
	else:
		_return_to_title()


## Reset to the title for a new run, keeping the startup cards skippable on first boot.
func _return_to_title() -> void:
	_entry = ""
	_show(Screen.TITLE)
	audio.set_track(0, FerrisAudio.Cue.TITLE)


## Fill the records with DOS defaults, then restore valid saved entries.
func _load_records() -> void:
	for rank in range(1, 16):
		_records.append({"name": "MEGAHACK 1993", "level": 16 - rank, "score": (16 - rank) * 10000})
	var config := ConfigFile.new()
	if config.load(RECORD_PATH) != OK:
		return
	for index in _records.size():
		var saved: Variant = config.get_value("records", str(index), null)
		if saved is Dictionary and saved.has_all(["name", "level", "score"]):
			_records[index] = saved


## Store the full high-score board as local player data.
func _save_records() -> void:
	var config := ConfigFile.new()
	for index in _records.size():
		config.set_value("records", str(index), _records[index])
	var result := config.save(RECORD_PATH)
	if result != OK:
		push_warning("Ferris could not save high scores: %s" % error_string(result))


## Draw the original two presentation cards and slide the original title into view.
func _draw_intro() -> void:
	draw_rect(Rect2(0, 0, 320, 200), Color.BLACK)
	if _screen_secs < 1.6:
		draw_texture(art.intro_team, Vector2.ZERO)
	elif _screen_secs < 3.2:
		draw_texture(art.intro_logo, Vector2.ZERO)
	else:
		var offset := 200 - roundi(clampf((_screen_secs - 3.2) / 1.8, 0.0, 1.0) * 200)
		draw_texture(art.title, Vector2(0, -offset))


## Draw the original high-score image and all 15 score rows.
func _draw_records() -> void:
	draw_texture(art.records, Vector2.ZERO)
	for index in _records.size():
		var row := 26 + index * 10
		var record := _records[index]
		art.draw_text(self, "%2d" % (index + 1), Vector2i(33, row))
		art.draw_text(self, String(record.name), Vector2i(73, row))
		art.draw_text(self, "%2d" % int(record.level), Vector2i(198, row))
		art.draw_text(self, "%6d" % int(record.score), Vector2i(239, row))
	if screen == Screen.ENTER_RECORD:
		draw_rect(Rect2(48, 76, 224, 52), Color.BLACK)
		art.draw_text(self, "ENTER YOUR NAME", Vector2i(100, 86))
		_draw_entry(Vector2i(108, 108))


## Draw the active entry at origin with its blinking original-style underline.
func _draw_entry(origin: Vector2i) -> void:
	art.draw_text(self, _entry, origin)
	if int(_screen_secs * 3.0) % 2 == 0:
		draw_rect(Rect2(origin + Vector2i(_entry.length() * 8, 7), Vector2i(7, 1)), Color.WHITE)


## Draw the original bedroom and advance its two characters through the closing poses.
func _draw_ending() -> void:
	draw_texture(art.bedroom, Vector2.ZERO)
	var message := _draw_ending_characters()
	draw_rect(Rect2(0, 180, 320, 8), Color.BLACK)
	art.draw_text(self, message, Vector2i(160 - message.length() * 4, 180))


## Draw the timed DOS ending poses and return the caption for the current phase.
func _draw_ending_characters() -> String:
	# The original cutscene mixes fixed holds with motion at 70 or 35 pixels per second.
	if _screen_secs < 1.2:
		art.draw_frame(self, art.ending, floori(_screen_secs * 10.0), Vector2i(70, 110))
		return "WELL...YOU DID IT!"
	var ferris_walk := floori((_screen_secs - 1.2) * 70.0)
	if ferris_walk < 116:
		art.draw_frame(self, art.ending, 11, Vector2i(70, 110))
		art.draw_frame(self, art.ending, 12 + floori(ferris_walk / 8.0) % 3,
				Vector2i(75 + ferris_walk, 110 - floori(ferris_walk / 10.0)))
		return "FERRIS WILL GO TO BED NOW!"

	var companion_secs := _screen_secs - 1.2 - (116.0 / 70.0)
	art.draw_frame(self, art.ending, 44 if companion_secs < 6.1 else 45, Vector2i(191, 94))
	if companion_secs < 1.6:
		art.draw_frame(self, art.ending, 15 + floori(companion_secs * 5.0), Vector2i(70, 110))
		return "GOOD NIGHT, FERRIS!"
	var companion_walk := floori((companion_secs - 1.6) * 35.0)
	if companion_walk < 108:
		art.draw_frame(self, art.ending, 23 + floori(companion_walk / 8.0) % 4,
				Vector2i(71 + companion_walk, 110 - floori(companion_walk / 10.0)))
		return "GOOD NIGHT, FERRIS!"

	var bedtime_secs := companion_secs - 1.6 - (108.0 / 35.0)
	if bedtime_secs < 1.4:
		art.draw_frame(self, art.ending, 27 + floori(bedtime_secs / 0.35), Vector2i(177, 100))
		return "GOOD NIGHT, FERRIS!"
	var walk_to_bed := floori((bedtime_secs - 1.4) * 35.0)
	if walk_to_bed < 15:
		art.draw_frame(self, art.ending, 31 + floori(walk_to_bed / 8.0), Vector2i(178 + walk_to_bed, 100))
		return "GOOD NIGHT, FERRIS!"
	art.draw_frame(self, art.ending, 43, Vector2i(200, 97))
	art.draw_frame(self, art.ending, 39, Vector2i(219, 109))
	if walk_to_bed < 36:
		var step := walk_to_bed - 15
		art.draw_frame(self, art.ending, 35 + (step >> 3), Vector2i(193 + step, 101 + (step >> 2)))
		return "GOOD NIGHT, FERRIS!"
	art.draw_frame(self, art.ending, 40, Vector2i(235, 109))
	if walk_to_bed < 89:
		return "GOOD NIGHT, FERRIS!"
	art.draw_frame(self, art.ending, 41, Vector2i(227, 95))
	art.draw_frame(self, art.ending, 42, Vector2i(243, 95))
	return "PUNCH A KEY! BYE, BYE!"
