class_name FerrisArt
extends Resource
## Provides the extracted DOS textures and their native frame dimensions.

## The 16-pixel world tiles, projectiles, and actor frames share one atlas.
@export var game: Texture2D
## The 8-pixel bitmap glyphs used for the HUD and menus.
@export var font: Texture2D
## The HUD and gameplay prompt panels.
@export var panel: Texture2D
## The title art contains the original menu lettering.
@export var title: Texture2D
## The high-score screen background.
@export var records: Texture2D
## The level password entry screen background.
@export var password: Texture2D
## The two splash cards follow the original order.
@export var intro_team: Texture2D
@export var intro_logo: Texture2D
## The ending set contains the bedroom and animated characters.
@export var bedroom: Texture2D
@export var ending: Texture2D
## The three bosses use atlases sized to the largest frames in their groups.
@export var bee: Texture2D
@export var foot: Texture2D
@export var carpet: Texture2D


## Draw one frame of atlas on canvas at origin. Frame index is zero-based.
## frame_size_pixels is the source cell size, and tint multiplies the sampled color.
func draw_frame(canvas: CanvasItem, atlas: Texture2D, frame: int, origin: Vector2i,
		frame_size_pixels: Vector2i = Vector2i(16, 16), tint: Color = Color.WHITE) -> void:
	# Derive the frame grid from the serialized texture so each atlas needs only its cell size.
	var columns := floori(float(atlas.get_width()) / frame_size_pixels.x)
	var source := Vector2i(frame % columns, floori(float(frame) / columns)) * frame_size_pixels
	canvas.draw_texture_rect_region(atlas, Rect2(origin, frame_size_pixels),
			Rect2(source, frame_size_pixels), tint, false)


## Draw text in the original 8-pixel font on canvas from origin. Tint can recolor its glyphs.
func draw_text(canvas: CanvasItem, value: String, origin: Vector2i, tint: Color = Color.WHITE) -> void:
	# The original font stores letters, digits, and five punctuation glyphs in this order.
	var glyphs := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.!?'-"
	for index in value.length():
		var glyph := glyphs.find(value[index].to_upper())
		if glyph >= 0:
			draw_frame(canvas, font, glyph, origin + Vector2i(index * 8, 0), Vector2i(8, 8), tint)
