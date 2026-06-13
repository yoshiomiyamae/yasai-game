extends Node2D
## The drop cursor. Moves horizontally within the basket and emits `drop` while
## the action button is held; the cooldown that limits the drop rate lives in
## the game coordinator.

## Emitted while the drop button is held (rate-limited by the coordinator).
signal drop

@export var speed: float = 400.0

## Horizontal movement limits (basket inner walls).
const _BOUNDARY_LEFT := 104.0
const _BOUNDARY_RIGHT := 432.0

var _locked := false


func _process(delta: float) -> void:
	if _locked:
		return

	var direction := 0.0
	if Input.is_action_pressed("ui_left"):
		direction -= 1.0
	if Input.is_action_pressed("ui_right"):
		direction += 1.0
	if Input.is_action_pressed("button_a"):
		drop.emit()

	position.x += direction * speed * delta
	position.x = clampf(position.x, _BOUNDARY_LEFT, _BOUNDARY_RIGHT)


func lock() -> void:
	_locked = true


func unlock() -> void:
	_locked = false
