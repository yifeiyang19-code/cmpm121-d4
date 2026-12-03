## One run at the game: the board and the dragon on it, from the first tick until the
## run ends. Rules that involve more than the dragon (food, score, what the dragon can
## run into) belong here, so Dragon stays about movement and app/ only draws.
class_name Session
extends RefCounted

signal started
signal ate(cell: Vector2i)
signal crashed

enum State { WAITING, RUNNING, OVER }

const NO_FOOD := Vector2i(-1, -1)
## Pace of the run: each peach shaves SPEEDUP_PER_PEACH off the time between steps,
## until the dragon reaches FASTEST_TICK_SECONDS (score 13 with these numbers).
const START_TICK_SECONDS := 0.1
const FASTEST_TICK_SECONDS := 0.05
const SPEEDUP_PER_PEACH := 0.004

var board: Board
var dragon: Dragon
var food := NO_FOOD
var score := 0
var state := State.WAITING
var _rng := RandomNumberGenerator.new()


func _init(grid_size: Vector2i, rng_seed := 0, level: Level = null) -> void:
	if level:
		board = level.board
		dragon = Dragon.new(level.board.size)
		dragon.place(level.spawn)
	else:
		board = Board.bordered(grid_size)
		dragon = Dragon.new(grid_size)
	_rng.seed = rng_seed
	food = _free_cell()


func steer(direction: Vector2i) -> void:
	if state == State.OVER:
		return
	if state == State.WAITING and direction == -dragon.heading:
		return
	dragon.turn(direction)
	if state == State.WAITING:
		state = State.RUNNING
		started.emit()


func has_food() -> bool:
	return food != NO_FOOD


## Seconds between steps right now. The run gets faster as the score grows, so a long
## run keeps getting harder, but never faster than FASTEST_TICK_SECONDS.
func tick_seconds() -> float:
	return maxf(FASTEST_TICK_SECONDS, START_TICK_SECONDS - score * SPEEDUP_PER_PEACH)


## One step of the rules: move, eat, or crash into a solid tile or the dragon's own body.
## Each of these needs the dragon and something else, which is why they live here
## rather than in Dragon.tick.
func tick() -> void:
	if state != State.RUNNING:
		return
	var next := dragon.next_head()
	var eats := next == food
	if board.is_solid(next) or _runs_into_body(next, eats):
		state = State.OVER
		crashed.emit()
		return
	dragon.tick(eats)
	if eats:
		score += 1
		food = _free_cell()
		ate.emit(next)


func _runs_into_body(next: Vector2i, eats: bool) -> bool:
	var staying: Array[Vector2i] = dragon.body if eats else dragon.body.slice(0, -1)
	return next in staying


func _free_cell() -> Vector2i:
	var free: Array[Vector2i] = []
	for x in board.size.x:
		for y in board.size.y:
			var cell := Vector2i(x, y)
			if not board.is_solid(cell) and cell not in dragon.body:
				free.append(cell)
	if free.is_empty():
		return NO_FOOD
	return free[_rng.randi_range(0, free.size() - 1)]
