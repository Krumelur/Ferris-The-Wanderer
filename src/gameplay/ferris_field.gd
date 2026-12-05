class_name FerrisField
extends RefCounted
## Owns the mutable tiles and collision roles for a single attempt at a stage.

## Emitted when gameplay changes the visible or interactive contents of cell.
signal cell_changed(cell: Vector2i, tile_id: int, role_id: int)

## Cells across the playable DOS grid.
const COLUMNS := 200
## Cells above the HUD.
const ROWS := 11
## Extent of one original square tile.
const CELL_PIXELS := 16
## Tile ID for an empty background cell.
const EMPTY := 124
## Original per-cell interaction codes.
enum Role { WALL, HAZARD, BACKGROUND, CLIMB, COLLECT }

## Runtime tile IDs, indexed by row then column.
var tiles: PackedInt32Array
## Runtime roles, indexed in the same order as tiles.
var settings: PackedByteArray


## Initialize an empty collision grid before populating it from the level's tile layer.
func clear() -> void:
	tiles.resize(ROWS * COLUMNS)
	tiles.fill(EMPTY)
	settings.resize(ROWS * COLUMNS)
	settings.fill(Role.BACKGROUND)


## Convert a world position in native pixels to the containing cell, including off-map cells.
func cell_at(world_pixels: Vector2i) -> Vector2i:
	return Vector2i(world_pixels.x >> 4, world_pixels.y >> 4)


## Return the tile ID at cell or the empty tile outside the stage.
func tile(cell: Vector2i) -> int:
	if not _contains(cell):
		return EMPTY
	return tiles[cell.y * COLUMNS + cell.x]


## Return the original collision role at cell. Space past the bottom remains open.
func role(cell: Vector2i) -> int:
	if not _contains(cell):
		return Role.BACKGROUND
	return settings[cell.y * COLUMNS + cell.x]


## Replace cell's artwork and collision role together.
func replace(cell: Vector2i, tile_id: int, tile_role: int) -> void:
	if _contains(cell):
		tiles[cell.y * COLUMNS + cell.x] = tile_id
		settings[cell.y * COLUMNS + cell.x] = tile_role
		cell_changed.emit(cell, tile_id, tile_role)


## Tell whether cell identifies one of the recorded playable tiles.
func _contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLUMNS and cell.y >= 0 and cell.y < ROWS
