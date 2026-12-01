## A level drawn as text, one character per cell, read into a Board and a spawn cell.
## Each file in levels/ is one level, so a new level is a new file, not new code.
class_name Level
extends RefCounted

const DIRECTORY := "res://levels"
## What each character means: the tile kind it makes. The spawn marks the dragon's head.
const LEGEND := {
	"#": "wall",
	".": "floor",
	"@": "floor",
}
const SPAWN := "@"

var name := ""
var board: Board
var spawn := Vector2i(-1, -1)
var error := ""  # empty when the level is good


## Every level file, sorted by name, so the order is the file names' order.
static func files() -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(DIRECTORY):
		if file.get_extension() == "txt":
			found.append(DIRECTORY.path_join(file))
	found.sort()
	return found


static func load_file(path: String) -> Level:
	var level := parse(FileAccess.get_file_as_string(path))
	level.name = path.get_file().get_basename()
	if not level.error.is_empty():
		level.error = "%s: %s" % [path, level.error]
	return level


static func parse(text: String) -> Level:
	var level := Level.new()
	var rows := PackedStringArray()
	for line in text.replace("\r", "").split("\n"):
		if not line.is_empty():
			rows.append(line)
	if rows.is_empty():
		level.error = "the level has no rows"
		return level
	var width := rows[0].length()
	level.board = Board.new()
	level.board.size = Vector2i(width, rows.size())
	var spawns: Array[Vector2i] = []
	for y in rows.size():
		if rows[y].length() != width:
			level.error = (
				"row %d is %d characters wide, but row 1 is %d" % [y + 1, rows[y].length(), width]
			)
			return level
		for x in width:
			var symbol := rows[y][x]
			if symbol not in LEGEND:
				level.error = "unknown character '%s' at row %d, column %d" % [symbol, y + 1, x + 1]
				return level
			level.board.tiles[Vector2i(x, y)] = LEGEND[symbol]
			if symbol == SPAWN:
				spawns.append(Vector2i(x, y))
	if spawns.size() != 1:
		level.error = "expected one '%s' for the dragon's head, found %d" % [SPAWN, spawns.size()]
		return level
	level.spawn = spawns[0]
	for cell in Level.start_cells(level.spawn):
		if level.board.is_solid(cell):
			level.error = (
				"the dragon at row %d, column %d needs floor from %d cells behind it to 1 ahead"
				% [level.spawn.y + 1, level.spawn.x + 1, Dragon.START_LENGTH - 1]
			)
			return level
	return level


## The cells a new dragon covers at this spawn, plus the cell it steps into first.
static func start_cells(head: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [head + Vector2i.RIGHT]
	for i in Dragon.START_LENGTH:
		cells.append(head - Vector2i.RIGHT * i)
	return cells
