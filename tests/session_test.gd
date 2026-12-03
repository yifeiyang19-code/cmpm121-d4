extends "res://tests/test_case.gd"


func test_a_tick_moves_the_dragon_head() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.steer(Vector2i.RIGHT)
	session.tick()
	assert_eq(session.dragon.body[0], Vector2i(6, 5))


func test_the_dragon_starts_on_open_floor_inside_a_wall() -> void:
	var session := Session.new(Vector2i(10, 10))
	assert_true(session.board.is_solid(Vector2i(0, 0)))
	assert_true(not session.board.is_solid(session.dragon.body[0]))


func test_the_first_food_is_on_open_floor_off_the_body() -> void:
	for rng_seed in 50:
		var session := Session.new(Vector2i(10, 10), rng_seed)
		assert_true(not session.board.is_solid(session.food))
		assert_true(session.food not in session.dragon.body)


func test_eating_grows_the_dragon_by_one_and_scores() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.steer(Vector2i.RIGHT)
	session.food = session.dragon.next_head()
	var length := session.dragon.body.size()
	session.tick()
	assert_eq(session.dragon.body[0], Vector2i(6, 5))
	assert_eq(session.dragon.body.size(), length + 1)
	assert_eq(session.score, 1)


func test_a_plain_move_keeps_the_length_and_score() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.steer(Vector2i.RIGHT)
	session.food = Vector2i(1, 1)
	var length := session.dragon.body.size()
	session.tick()
	assert_eq(session.dragon.body.size(), length)
	assert_eq(session.score, 0)


func test_new_food_never_lands_on_the_body_or_a_wall() -> void:
	var session := Session.new(Vector2i(20, 20))
	session.steer(Vector2i.RIGHT)
	for meal in 4:
		session.food = session.dragon.next_head()
		session.tick()
		assert_true(not session.board.is_solid(session.food))
		assert_true(session.food not in session.dragon.body)
	assert_eq(session.score, 4)


func test_nothing_moves_before_the_first_arrow_key() -> void:
	var session := Session.new(Vector2i(10, 10))
	var start := session.dragon.body.duplicate()
	session.tick()
	session.tick()
	assert_eq(session.state, Session.State.WAITING)
	assert_eq(session.dragon.body, start)


func test_pressing_the_current_heading_starts_the_run() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.steer(Vector2i.RIGHT)
	assert_eq(session.state, Session.State.RUNNING)


func test_pressing_the_reverse_direction_does_not_start_the_run() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.steer(Vector2i.LEFT)
	assert_eq(session.state, Session.State.WAITING)


func test_hitting_a_wall_ends_the_run() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.food = Vector2i(1, 1)
	session.steer(Vector2i.RIGHT)
	for step in 3:
		session.tick()
	assert_eq(session.state, Session.State.RUNNING)
	assert_eq(session.dragon.body[0], Vector2i(8, 5))
	session.tick()
	assert_eq(session.state, Session.State.OVER)
	assert_eq(session.dragon.body[0], Vector2i(8, 5))


func test_hitting_the_body_ends_the_run() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.dragon = Dragon.new(Vector2i(10, 10), 5)
	session.food = Vector2i(8, 8)
	session.steer(Vector2i.UP)
	session.tick()
	session.steer(Vector2i.LEFT)
	session.tick()
	session.steer(Vector2i.DOWN)
	session.tick()
	assert_eq(session.state, Session.State.OVER)
	assert_eq(session.dragon.body[0], Vector2i(4, 4))


func test_moving_into_the_cell_the_tail_leaves_is_safe() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.food = Vector2i(8, 8)
	session.steer(Vector2i.UP)
	session.tick()
	session.steer(Vector2i.LEFT)
	session.tick()
	var tail: Vector2i = session.dragon.body.back()
	session.steer(Vector2i.DOWN)
	session.tick()
	assert_eq(session.state, Session.State.RUNNING)
	assert_eq(session.dragon.body[0], tail)


func test_nothing_changes_after_the_run_ends() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.food = Vector2i(1, 1)
	session.steer(Vector2i.RIGHT)
	for step in 4:
		session.tick()
	var body := session.dragon.body.duplicate()
	session.steer(Vector2i.UP)
	session.tick()
	assert_eq(session.state, Session.State.OVER)
	assert_eq(session.dragon.body, body)
	assert_eq(session.score, 0)


func test_a_new_session_after_a_crash_starts_fresh() -> void:
	var crashed := Session.new(Vector2i(10, 10), 3)
	crashed.food = crashed.dragon.next_head()
	crashed.steer(Vector2i.RIGHT)
	for step in 4:
		crashed.tick()
	assert_eq(crashed.state, Session.State.OVER)
	var fresh := Session.new(Vector2i(10, 10), 3)
	assert_eq(fresh.state, Session.State.WAITING)
	assert_eq(fresh.score, 0)
	assert_eq(fresh.dragon.body, Dragon.new(Vector2i(10, 10)).body)
	assert_eq(fresh.dragon.heading, Vector2i.RIGHT)


func test_no_food_is_placed_when_no_cell_is_free() -> void:
	var session := Session.new(Vector2i(6, 3))
	assert_eq(session.food, Vector2i(4, 1))
	session.steer(Vector2i.RIGHT)
	session.tick()
	assert_eq(session.score, 1)
	assert_true(not session.has_food())


func test_the_first_arrow_key_emits_started_once() -> void:
	var session := Session.new(Vector2i(10, 10))
	var heard := [0]
	session.started.connect(func() -> void: heard[0] += 1)
	session.steer(Vector2i.LEFT)
	assert_eq(heard[0], 0)
	session.steer(Vector2i.RIGHT)
	session.steer(Vector2i.UP)
	assert_eq(heard[0], 1)


func test_eating_emits_ate_with_the_peach_cell() -> void:
	var session := Session.new(Vector2i(10, 10))
	var cells: Array[Vector2i] = []
	session.ate.connect(func(cell: Vector2i) -> void: cells.append(cell))
	session.steer(Vector2i.RIGHT)
	session.food = session.dragon.next_head()
	session.tick()
	session.tick()
	assert_eq(cells, [Vector2i(6, 5)])


func test_a_crash_emits_crashed_once() -> void:
	var session := Session.new(Vector2i(10, 10))
	var heard := [0]
	session.crashed.connect(func() -> void: heard[0] += 1)
	session.food = Vector2i(1, 1)
	session.steer(Vector2i.RIGHT)
	for step in 6:
		session.tick()
	assert_eq(session.state, Session.State.OVER)
	assert_eq(heard[0], 1)


func test_a_level_session_starts_at_the_level_spawn() -> void:
	var level := Level.parse("#########\n#.......#\n#....@..#\n#.......#\n#########")
	var session := Session.new(level.board.size, 0, level)
	assert_eq(session.dragon.body, [Vector2i(5, 2), Vector2i(4, 2), Vector2i(3, 2), Vector2i(2, 2)])
	assert_true(session.board.is_solid(Vector2i(0, 2)))


func test_a_new_session_starts_at_the_starting_pace() -> void:
	var session := Session.new(Vector2i(10, 10))
	assert_almost_eq(session.tick_seconds(), Session.START_TICK_SECONDS)


func test_a_huge_score_never_goes_past_the_fastest_pace() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.score = 1000
	assert_almost_eq(session.tick_seconds(), Session.FASTEST_TICK_SECONDS)
