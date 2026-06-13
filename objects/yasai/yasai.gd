extends RigidBody2D
## A single vegetable in the merge chain.
##
## When two yasai of the same type collide, they merge into the next vegetable
## up the chain. This node reports outcomes through signals instead of calling
## its parent directly, so it stays decoupled from whatever manages the game.

## Emitted when this yasai merges with a same-type yasai below it. The manager
## is responsible for spawning `next_scene` at `spawn_position`/`spawn_rotation`
## and awarding `gained_score`.
signal merged(next_scene: PackedScene, spawn_position: Vector2, spawn_rotation: float, gained_score: int)

## Emitted when this yasai comes to rest against the top boundary (game over).
signal topped_out

# NOTE: these export names are referenced by every yasai .tscn — renaming them
# would break the scene bindings, so they intentionally keep their original casing.
@export var NextYasai: PackedScene  ## Next vegetable in the chain (null == max level).
@export var groupName := "yasai"    ## Per-type group used to match merges.
@export var score := 0              ## Points awarded when this yasai merges.

## Grace period after spawning before a yasai can merge or end the game. Stops a
## freshly dropped yasai from instantly triggering game over against the top.
const _ARM_DELAY := 0.3

const _FULL_GROUP := "full"  ## Group on the top boundary collider.
const _BASE_GROUP := "yasai" ## Shared group used to clear the field on restart.

var _is_merging := false
var _size_scale := Vector2.ONE
var _armed := false


## Set the visual/collision scale to apply once added to the tree. Called by the
## factory before the node enters the scene (so before `_ready`).
func set_size_scale(size_scale: Vector2) -> void:
	_size_scale = size_scale


func is_merging() -> bool:
	return _is_merging


func mark_merging() -> void:
	_is_merging = true


func _ready() -> void:
	add_to_group(_BASE_GROUP)
	add_to_group(groupName)
	_apply_size_scale()

	await get_tree().create_timer(_ARM_DELAY).timeout
	_armed = true


func _apply_size_scale() -> void:
	if _size_scale == Vector2.ONE:
		return
	# Scale the visuals and collider only — never the RigidBody2D itself, which
	# Godot warns against because it distorts physics behaviour.
	for child in get_children():
		if child is Sprite2D or child is CollisionShape2D:
			child.scale = _size_scale


func _on_body_entered(body: Node) -> void:
	if NextYasai == null:
		# Max-level yasai: a colliding same-type pair pops and disappears.
		if body.is_in_group(groupName):
			body.queue_free()
			queue_free()
		return

	if _can_merge_with(body):
		_merge_with(body)
	elif _is_topped_out(body):
		topped_out.emit()


## True when `body` is a same-type yasai sitting below this one and neither side
## is already merging. The upper yasai is the one that performs the merge.
func _can_merge_with(body: Node) -> bool:
	return not _is_merging \
		and body is Node2D \
		and body.is_in_group(groupName) \
		and body.position.y > position.y \
		and body.has_method("is_merging") and not body.is_merging()


func _merge_with(body: Node2D) -> void:
	mark_merging()
	body.mark_merging()

	var spawn_position := (body.position + position) / 2.0
	var spawn_rotation := (body.rotation + rotation) / 2.0
	merged.emit(NextYasai, spawn_position, spawn_rotation, score)

	body.queue_free()
	queue_free()


func _is_topped_out(body: Node) -> bool:
	return _armed and not _is_merging and body.is_in_group(_FULL_GROUP)
