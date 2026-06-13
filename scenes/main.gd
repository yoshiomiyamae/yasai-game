extends Node
## Top-level game coordinator.
##
## Owns the game-state machine and the on-screen preview, and wires the pure
## logic helpers (difficulty, scoreboard, factory) to the scene's nodes. The
## yasai instances report back through signals, so this is the only place that
## knows how dropping, merging, scoring and game-over fit together.

## Merge chain, lowest level first. Assigned in main.tscn.
@export var Yasais: Array[PackedScene]

enum GameState { TITLE, PLAYING, GAME_OVER }

const _DROP_COOLDOWN := 1.0       ## Pause between drops.
const _GAME_OVER_DELAY := 2.0     ## How long the game-over banner stays up.
const _START_INPUT_DELAY := 0.2   ## Delay before controls unlock, so the start press isn't read as a drop.

var _state := GameState.TITLE
var _difficulty := GameDifficulty.new()
var _scoreboard := Scoreboard.new()
var _factory: YasaiFactory

# Preview selection: which yasai drops next and which one follows it.
var _current_index := 0
var _current_rotation := 0.0
var _next_index := 0
var _next_rotation := 0.0

@onready var _player: Node2D = $Player
@onready var _current_preview: Sprite2D = $CurrentYasai
@onready var _next_preview: Sprite2D = $NextYasai
@onready var _score_label: Label = $ScoreLabel
@onready var _high_score_label: Label = $HighScoreLabel
@onready var _title_label: Label = $TitleLabel
@onready var _game_over_label: Label = $GameOverLabel
@onready var _difficulty_label: Label = $DifficultyLabel
@onready var _difficulty_hint: Label = $DifficultyHint
@onready var _drop_sound: AudioStreamPlayer = $DropSound


func _ready() -> void:
	_factory = YasaiFactory.new(Yasais)
	_scoreboard.score_changed.connect(_on_score_changed)
	_scoreboard.high_score_changed.connect(_on_high_score_changed)

	_roll_preview()
	_refresh_preview()
	_on_score_changed(_scoreboard.score)
	_enter_title()


func _process(_delta: float) -> void:
	# Keep the held preview centred on the player.
	_current_preview.position = _player.position


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("start"):
		_start_game()
		# Consume it so the same press isn't also read as a drop (button_a).
		get_viewport().set_input_as_handled()
		return

	# Difficulty can only change on the title screen.
	if _state == GameState.TITLE:
		if event.is_action_pressed("ui_left"):
			_change_difficulty(-1)
		elif event.is_action_pressed("ui_right"):
			_change_difficulty(1)


# --- State transitions -------------------------------------------------------

func _enter_title() -> void:
	_state = GameState.TITLE
	_player.lock()
	_title_label.show()
	_game_over_label.hide()
	_set_title_ui_visible(true)
	_update_difficulty_label()
	_update_high_score_label()


func _start_game() -> void:
	if _state != GameState.TITLE:
		return
	_state = GameState.PLAYING

	_title_label.hide()
	_set_title_ui_visible(false)
	get_tree().call_group("yasai", "queue_free")
	_scoreboard.begin_run(_difficulty.level)

	# Briefly delay control so the start press doesn't immediately drop a yasai.
	await get_tree().create_timer(_START_INPUT_DELAY).timeout
	if _state == GameState.PLAYING:
		_player.unlock()


func _game_over() -> void:
	if _state != GameState.PLAYING:
		return
	_state = GameState.GAME_OVER

	_player.lock()
	_game_over_label.show()
	await get_tree().create_timer(_GAME_OVER_DELAY).timeout
	_enter_title()


# --- Dropping & merging ------------------------------------------------------

func _on_player_drop() -> void:
	if _state != GameState.PLAYING or not _current_preview.visible:
		return

	_drop_sound.play()
	var yasai := _factory.build(_current_index, _difficulty)
	if yasai == null:
		return
	yasai.position = _player.position
	yasai.rotation = _current_rotation
	_add_yasai(yasai)

	# Hide the preview during the cooldown, then advance to the next yasai.
	_current_preview.visible = false
	await get_tree().create_timer(_DROP_COOLDOWN).timeout
	if _state != GameState.PLAYING:
		return
	_current_preview.visible = true
	_advance_preview()


func _on_yasai_merged(next_scene: PackedScene, spawn_position: Vector2, spawn_rotation: float, gained_score: int) -> void:
	var yasai := _factory.build_from_scene(next_scene, _difficulty)
	if yasai != null:
		yasai.position = spawn_position
		yasai.rotation = spawn_rotation
		_add_yasai(yasai)
	_scoreboard.add(gained_score)


## Add a yasai to the field and listen for what it reports. Connections are
## deferred so the handlers run after the physics step that triggered them.
func _add_yasai(yasai: RigidBody2D) -> void:
	yasai.merged.connect(_on_yasai_merged, CONNECT_DEFERRED)
	yasai.topped_out.connect(_game_over, CONNECT_DEFERRED)
	add_child(yasai)


# --- Preview -----------------------------------------------------------------

## Roll independent current/next yasai. Used on start-up and difficulty changes,
## where indices must be re-picked to stay inside the new difficulty's range.
func _roll_preview() -> void:
	_current_index = _difficulty.random_yasai_index()
	_current_rotation = _random_rotation()
	_next_index = _difficulty.random_yasai_index()
	_next_rotation = _random_rotation()


## Promote the previewed "next" yasai to current and roll a new next. Used after
## a drop so the indicator's prediction is the one that actually comes up.
func _advance_preview() -> void:
	_current_index = _next_index
	_current_rotation = _next_rotation
	_next_index = _difficulty.random_yasai_index()
	_next_rotation = _random_rotation()
	_refresh_preview()


func _refresh_preview() -> void:
	var size := _difficulty.scale_factor()

	var current_texture := _factory.texture(_current_index)
	if current_texture != null:
		_current_preview.texture = current_texture
		_current_preview.rotation = _current_rotation
		_current_preview.scale = Vector2(size, size)

	var next_texture := _factory.icon(_next_index)
	if next_texture != null:
		_next_preview.texture = next_texture
		_next_preview.rotation = _next_rotation
		_next_preview.scale = Vector2(size, size)


func _random_rotation() -> float:
	return randf_range(0.0, TAU)


# --- UI ----------------------------------------------------------------------

func _change_difficulty(direction: int) -> void:
	_difficulty.cycle(direction)
	_update_difficulty_label()
	_update_high_score_label()
	# Re-roll so the previewed indices stay within the new difficulty's range.
	_roll_preview()
	_refresh_preview()


## Show/hide the title-screen-only UI (difficulty selector and high score).
func _set_title_ui_visible(value: bool) -> void:
	_difficulty_label.visible = value
	_difficulty_hint.visible = value
	_high_score_label.visible = value


func _update_difficulty_label() -> void:
	_difficulty_label.text = "難易度: " + _difficulty.display_name()


func _on_score_changed(score: int) -> void:
	_score_label.text = str(score)


## Refresh the (title-screen) high score to match the selected difficulty.
func _update_high_score_label() -> void:
	_high_score_label.text = "ハイスコア: " + str(_scoreboard.high_score_for(_difficulty.level))


# A record can fall during a run; the label is hidden then, but refresh so it's
# current the moment we return to the title screen.
func _on_high_score_changed(_level: int, _high_score: int) -> void:
	_update_high_score_label()
