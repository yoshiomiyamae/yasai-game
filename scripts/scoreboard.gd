class_name Scoreboard
extends RefCounted
## Tracks the current run's score and a high score per difficulty level.
##
## Each difficulty keeps its own record. High scores are persisted to user://
## so they survive between sessions. Difficulty is identified by an opaque key
## (the caller passes GameDifficulty.Level), keeping this class scene-agnostic.

signal score_changed(score: int)
signal high_score_changed(level: int, high_score: int)

const _SAVE_PATH := "user://highscore.cfg"
const _SECTION := "score"
const _KEY := "high_scores"

var score := 0

# level (int) -> best score for that difficulty.
var _high_scores: Dictionary = {}
# Difficulty the in-progress run is scored against.
var _active_level := 0


func _init() -> void:
	_load()


## Best recorded score for a difficulty level (0 if never played).
func high_score_for(level: int) -> int:
	return _high_scores.get(level, 0)


## Begin a new run scored against `level`, clearing the current score.
func begin_run(level: int) -> void:
	_active_level = level
	score = 0
	score_changed.emit(score)


## Award points, updating (and persisting) the active level's record when beaten.
func add(points: int) -> void:
	score += points
	score_changed.emit(score)
	if score > high_score_for(_active_level):
		_high_scores[_active_level] = score
		high_score_changed.emit(_active_level, score)
		_save()


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(_SAVE_PATH) == OK:
		_high_scores = config.get_value(_SECTION, _KEY, {})


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value(_SECTION, _KEY, _high_scores)
	config.save(_SAVE_PATH)
