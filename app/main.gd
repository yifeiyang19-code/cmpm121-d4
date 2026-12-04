## Engine adapter: keeps the clock, passes keys to the Session, and draws what it holds.
## It never decides rules: those live in core/session.gd.
extends Node3D

const GRID := Vector2i(48, 48)  # your call: bigger grids make the dragon feel finer
const CAMERA_OFFSET := Vector3(0, 11, 7.5)  # above and behind the head
const DIRECTIONS := {
	"ui_up": Vector2i.UP,
	"ui_down": Vector2i.DOWN,
	"ui_left": Vector2i.LEFT,
	"ui_right": Vector2i.RIGHT,
}

var session: Session
var levels := Level.files()
var level_index := 0
var level_name := ""
var meshes := {}  # kit piece name -> Mesh, shared by everything that shows it (Flyweight)
var segments: Array[MeshInstance3D] = []
var camera := Camera3D.new()
var food := MeshInstance3D.new()
var score_label := Label.new()
var message_label := Label.new()
var stage: Node3D
var start_sound := AudioStreamPlayer.new()
var eat_sound := AudioStreamPlayer.new()
var crash_sound := AudioStreamPlayer.new()
var game_over_screen := CenterContainer.new()
var game_over_details := Label.new()
var best := 0  # highest score since the game opened; survives restarts and level changes
var _clock := 0.0


func _ready() -> void:
	meshes = Stage.load_kit()
	_build_sounds()
	_new_session()
	_build_stage()
	_build_hud()
	_draw_dragon()
	_draw_food_and_score()


## Input arrives as events, so even a tap shorter than one frame is never missed.
func _unhandled_input(event: InputEvent) -> void:
	if _is_next_level_key(event) and session.state != Session.State.RUNNING:
		_next_level()
		return
	if session.state == Session.State.OVER:
		if event.is_action_pressed("ui_accept"):
			_restart()
		return
	for action in DIRECTIONS:
		if event.is_action_pressed(action):
			session.steer(DIRECTIONS[action])
			_draw_food_and_score()


func _process(delta: float) -> void:
	if session.state == Session.State.RUNNING:
		_clock += delta
	# The session sets the pace, so ask it every step: a peach can speed up the next one.
	while _clock >= session.tick_seconds() and session.state == Session.State.RUNNING:
		_clock -= session.tick_seconds()
		session.tick()
		_draw_dragon()
		_draw_food_and_score()
	_follow(delta)


## Sky, light, and tiles live in app/stage.gd; the camera follows the head.
func _build_stage() -> void:
	_show_board()
	add_child(camera)
	_snap_camera()


## Jump straight to the head with no glide, for when the dragon appears somewhere new.
func _snap_camera() -> void:
	camera.position = _center(session.dragon.body[0]) + CAMERA_OFFSET


## Ease toward the head each frame, so the camera glides while the dragon steps.
func _follow(delta: float) -> void:
	var target := _center(session.dragon.body[0]) + CAMERA_OFFSET
	camera.position = camera.position.lerp(target, 1 - exp(-3 * delta))
	camera.look_at(camera.position - CAMERA_OFFSET)


func _draw_dragon() -> void:
	var body := session.dragon.body
	while segments.size() < body.size():
		var segment := MeshInstance3D.new()
		add_child(segment)
		segments.append(segment)
	var placed := Kit.layout(body)
	for i in segments.size():
		var segment := segments[i]
		segment.visible = i < body.size()
		if not segment.visible:
			continue
		var cell := body[i]
		segment.mesh = meshes[Kit.Piece.keys()[placed[i][0]].to_lower()]
		segment.position = _center(cell)
		segment.rotation.y = placed[i][1] * PI / 2


func _build_hud() -> void:
	food.mesh = meshes["food"]
	add_child(food)
	var hud := CanvasLayer.new()
	add_child(hud)
	_style_label(score_label)
	score_label.position = Vector2(16, 16)
	hud.add_child(score_label)
	_style_label(message_label)
	message_label.position = Vector2(16, 64)
	hud.add_child(message_label)
	_build_game_over_screen(hud)


## A framed card in the middle of the screen after a crash: the result, how to go on,
## and a Play Again button for players who reach for the mouse.
func _build_game_over_screen(hud: CanvasLayer) -> void:
	game_over_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_over_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE  # only the button takes clicks
	game_over_screen.visible = false
	hud.add_child(game_over_screen)

	var frame := StyleBoxFlat.new()  # dark lacquer card with a gold rim, like the dragon
	frame.bg_color = Color(0.08, 0.03, 0.04, 0.88)
	frame.border_color = Color("f2bf3a")
	frame.set_border_width_all(4)
	frame.set_corner_radius_all(12)
	frame.set_content_margin_all(32)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", frame)
	game_over_screen.add_child(card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	card.add_child(column)

	var title := Label.new()
	title.text = "Game Over"
	_style_label(title)
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color("f2bf3a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	_style_label(game_over_details)
	game_over_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(game_over_details)

	var hint := Label.new()
	hint.text = "Press Space or Enter to play again, or N for the next level"
	_style_label(hint)
	hint.add_theme_font_size_override("font_size", 20)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)

	var play_again := Button.new()
	play_again.text = "Play Again"
	play_again.add_theme_font_size_override("font_size", 28)
	play_again.custom_minimum_size = Vector2(240, 56)
	play_again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# No keyboard focus: arrows and Space keep going to _unhandled_input, not the button.
	play_again.focus_mode = Control.FOCUS_NONE
	play_again.pressed.connect(_restart)
	column.add_child(play_again)


## Large white text with a thick black outline, readable over sky, grass and dragon alike.
func _style_label(label: Label) -> void:
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)


func _draw_food_and_score() -> void:
	food.visible = session.has_food()
	food.position = _center(session.food)
	best = maxi(best, session.score)
	score_label.text = "Score: %d   Best: %d" % [session.score, best]
	game_over_screen.visible = session.state == Session.State.OVER
	match session.state:
		Session.State.WAITING:
			message_label.text = (
				"%s. Press an arrow key to start, or N for the next level." % level_name
			)
		Session.State.RUNNING:
			message_label.text = level_name
		Session.State.OVER:
			message_label.text = level_name  # the game over card carries the rest
			game_over_details.text = "Final score: %d   Best: %d" % [session.score, best]
			if session.score > 0 and session.score == best:
				game_over_details.text += "\nA new best!"


func _restart() -> void:
	_new_session()
	_snap_camera()
	_draw_dragon()
	_draw_food_and_score()


func _next_level() -> void:
	if levels.is_empty():
		return
	level_index = (level_index + 1) % levels.size()
	_new_session()
	_snap_camera()
	_show_board()
	_draw_dragon()
	_draw_food_and_score()


func _is_next_level_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == KEY_N


func _new_session() -> void:
	var level: Level = null
	level_name = "Open courtyard"
	if not levels.is_empty():
		level = Level.load_file(levels[level_index])
		if level.error.is_empty():
			level_name = "Level %d of %d: %s" % [level_index + 1, levels.size(), level.name]
		else:
			push_error(level.error)
			level = null
	session = Session.new(GRID, randi(), level)
	session.started.connect(start_sound.play)
	session.ate.connect(func(_cell: Vector2i) -> void: eat_sound.play())
	session.crashed.connect(crash_sound.play)
	_clock = 0.0


func _show_board() -> void:
	if stage:
		stage.queue_free()
	stage = Stage.new(session.board.tiles, meshes)
	add_child(stage)


func _build_sounds() -> void:
	start_sound.stream = load("res://sounds/start.wav")
	eat_sound.stream = load("res://sounds/eat.wav")
	crash_sound.stream = load("res://sounds/crash.wav")
	for player in [start_sound, eat_sound, crash_sound]:
		add_child(player)


func _center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, 0, cell.y + 0.5)
