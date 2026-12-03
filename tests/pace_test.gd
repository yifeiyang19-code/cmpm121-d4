extends "res://tests/test_case.gd"


func test_a_new_session_starts_at_the_starting_pace() -> void:
	var session := Session.new(Vector2i(10, 10))
	assert_almost_eq(session.tick_seconds(), Session.START_TICK_SECONDS)


func test_a_huge_score_never_goes_past_the_fastest_pace() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.score = 1000
	assert_almost_eq(session.tick_seconds(), Session.FASTEST_TICK_SECONDS)
