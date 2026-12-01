extends "res://tests/test_case.gd"


func test_there_are_at_least_three_levels() -> void:
	assert_true(Level.files().size() >= 3)


func test_every_level_file_parses() -> void:
	for path in Level.files():
		var level := Level.load_file(path)
		assert_eq(level.error, "")
		assert_true(level.board != null)


func test_every_level_starts_the_whole_body_on_floor() -> void:
	for path in Level.files():
		var level := Level.load_file(path)
		var session := Session.new(level.board.size, 0, level)
		assert_eq(session.dragon.body[0], level.spawn)
		assert_eq(session.dragon.body.size(), Dragon.START_LENGTH)
		for cell in session.dragon.body:
			assert_true(not session.board.is_solid(cell))
		assert_true(not session.board.is_solid(session.dragon.next_head()))


func test_every_level_places_its_first_peach_on_free_floor() -> void:
	for path in Level.files():
		var level := Level.load_file(path)
		for rng_seed in 20:
			var session := Session.new(level.board.size, rng_seed, level)
			assert_true(not session.board.is_solid(session.food))
			assert_true(session.food not in session.dragon.body)


func test_the_legend_builds_walls_floor_and_the_spawn() -> void:
	var level := Level.parse("######\n#....#\n#...@#\n#....#\n######\n")
	assert_eq(
		level.error,
		"the dragon at row 3, column 5 needs floor from 3 cells behind it to 1 ahead",
	)
	level = Level.parse("#######\n#.....#\n#...@.#\n#######")
	assert_eq(level.error, "")
	assert_eq(level.board.size, Vector2i(7, 4))
	assert_eq(level.spawn, Vector2i(4, 2))
	assert_eq(level.board.kind_at(Vector2i(0, 0)), "wall")
	assert_eq(level.board.kind_at(Vector2i(1, 1)), "floor")
	assert_eq(level.board.kind_at(level.spawn), "floor")


func test_an_unknown_character_is_reported() -> void:
	var level := Level.parse("#####\n#.@x#\n#####")
	assert_eq(level.error, "unknown character 'x' at row 2, column 4")


func test_rows_of_different_widths_are_reported() -> void:
	var level := Level.parse("######\n#....@.#\n######")
	assert_eq(level.error, "row 2 is 8 characters wide, but row 1 is 6")


func test_a_level_needs_exactly_one_spawn() -> void:
	assert_eq(
		Level.parse("#####\n#...#\n#####").error,
		"expected one '@' for the dragon's head, found 0",
	)
	assert_eq(
		Level.parse("########\n#...@..#\n#...@..#\n########").error,
		"expected one '@' for the dragon's head, found 2",
	)


func test_an_empty_level_is_reported() -> void:
	assert_eq(Level.parse("\n\n").error, "the level has no rows")
