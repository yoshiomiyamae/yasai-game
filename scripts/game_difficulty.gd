class_name GameDifficulty
extends RefCounted
## Holds the difficulty presets and the currently selected level.
##
## Pure logic — it has no dependency on the scene tree, so the spawning and UI
## code can ask it for the values it needs (scale, physics, vegetable range)
## without knowing how those values are stored.

enum Level { EASY, NORMAL, HARD }

# scale            : visual / collision size multiplier applied to each yasai
# bounce, friction : physics material applied to each yasai
# max_yasai_index  : highest yasai index that may drop (fewer types == harder)
const _PRESETS := {
	Level.EASY:   {"scale": 0.85, "bounce": 0.02, "friction": 0.5, "max_yasai_index": 5, "name": "EASY"},
	Level.NORMAL: {"scale": 1.00, "bounce": 0.05, "friction": 1.0, "max_yasai_index": 4, "name": "NORMAL"},
	Level.HARD:   {"scale": 1.15, "bounce": 0.15, "friction": 1.5, "max_yasai_index": 3, "name": "HARD"},
}

var level := Level.NORMAL


## Move to the next/previous difficulty, wrapping around at both ends.
func cycle(direction: int) -> void:
	level = wrapi(level + direction, 0, _PRESETS.size())


func display_name() -> String:
	return _PRESETS[level]["name"]


func scale_factor() -> float:
	return _PRESETS[level]["scale"]


func max_yasai_index() -> int:
	return _PRESETS[level]["max_yasai_index"]


## A fresh physics material configured for the current difficulty.
func physics_material() -> PhysicsMaterial:
	var material := PhysicsMaterial.new()
	material.bounce = _PRESETS[level]["bounce"]
	material.friction = _PRESETS[level]["friction"]
	return material


## A random droppable yasai index within the current difficulty's range.
func random_yasai_index() -> int:
	return randi_range(0, max_yasai_index())
