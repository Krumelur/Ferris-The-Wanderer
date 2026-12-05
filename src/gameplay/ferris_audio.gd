class_name FerrisAudio
extends Node
## Plays restored FM effects, bundled music, and optional local Ferris music renders.

## Bundled music cues available for each part of the game.
enum Cue { NONE, TITLE, STAGE, FIRST_BOSS }

## Where a player can place rendered versions of their original MOD files.
const LOCAL_MUSIC_DIRECTORY := "user://music/"

## PCM effects derived from the DOS patch bank and notes.
@export var effects: Dictionary[StringName, AudioStream]
## The session's music player.
@export var music: AudioStreamPlayer
## Bundled streams indexed by their cue.
@export var music_cues: Dictionary[int, AudioStream]
## Pool for simultaneous short sound effects.
@export var voices: Array[AudioStreamPlayer]
## Independent outputs for the helicopter and the Bee.
@export var helicopter: AudioStreamPlayer
@export var bee: AudioStreamPlayer

## Loop players indexed by their source effect names.
@onready var loop_voices := {&"helicopter": helicopter, &"boss_bee": bee}

## Global player preferences for the current process.
var effects_enabled := true
var music_enabled := true
## The requested DOS track number, or -1 during silent screens.
var _current_track := -1
## Bundled cue for the current screen or encounter.
var _cue := Cue.NONE
## Local soundtrack selection lasts for the current session.
var _prefer_local := false
var _playing_local := false
## Screen pause is independent of the player's music toggle.
var _music_paused := false
## Current round-robin index in the voice pool.
var _voice_index := 0


## Play a named short cue once on the next available voice in the pool.
func play_effect(cue: StringName) -> void:
	if not effects_enabled or not effects.has(cue):
		return
	var voice := voices[_voice_index]
	_voice_index = (_voice_index + 1) % voices.size()
	voice.stream = effects[cue]
	voice.play()


## Start or stop the sustained cue and remember that state across the sound toggle.
func set_loop(cue: StringName, playing: bool) -> void:
	if not loop_voices.has(cue):
		return
	var voice: AudioStreamPlayer = loop_voices[cue]
	voice.set_meta(&"requested", playing)
	if not playing:
		voice.stop()
	elif effects_enabled and not voice.playing:
		# Duplicate the WAV so the loop flag never mutates the shared imported asset.
		var sample := effects[cue].duplicate() as AudioStreamWAV
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sample.loop_end = sample.data.size() >> (2 if sample.stereo else 1)
		voice.stream = sample
		voice.play()


## Enable or disable effects, including loops currently requested by the stage.
func toggle_effects() -> void:
	effects_enabled = not effects_enabled
	if not effects_enabled:
		for voice in voices:
			voice.stop()
	for cue in loop_voices:
		var active: bool = loop_voices[cue].get_meta(&"requested", false)
		if effects_enabled and active:
			set_loop(cue, true)
		else:
			loop_voices[cue].stop()


## Request the original track number and the corresponding bundled cue.
func set_track(number: int, cue: Cue = Cue.NONE) -> void:
	if number == _current_track and cue == _cue:
		return
	var keep_local := number == _current_track and _playing_local
	_current_track = number
	_cue = cue
	if not keep_local:
		_refresh_music()


## Switch between the bundled soundtrack and any locally installed DOS renders.
func toggle_soundtrack() -> void:
	_prefer_local = not _prefer_local
	_refresh_music()


## Select the active stream, falling back to the bundled cue for a missing WAV.
func _refresh_music() -> void:
	var stream: AudioStream = music_cues.get(_cue)
	_playing_local = false
	if _prefer_local and _current_track >= 0:
		var path := LOCAL_MUSIC_DIRECTORY + "ferris_%d.wav" % _current_track
		if FileAccess.file_exists(path):
			var local_stream := AudioStreamWAV.load_from_file(path)
			if local_stream != null:
				stream = local_stream
				_playing_local = true
	if stream == music.stream:
		return
	music.stop()
	music.stream = stream
	if stream != null and music_enabled:
		music.play()
	set_music_paused(_music_paused)


## Pause or resume the active track in step with the game pause state.
func set_music_paused(paused: bool) -> void:
	_music_paused = paused
	music.stream_paused = paused or not music_enabled


## Toggle music without losing its playback position.
func toggle_music() -> void:
	music_enabled = not music_enabled
	if music_enabled and music.stream != null and not music.playing:
		music.play()
	set_music_paused(_music_paused)


## Loop the active music after reaching the end of the track.
func _on_music_finished() -> void:
	if music_enabled and music.stream != null:
		music.play()
		set_music_paused(_music_paused)
