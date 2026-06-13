class_name YasaiFactory
extends RefCounted
## Builds yasai instances from the merge-chain catalog and supplies preview
## textures for the HUD.
##
## Centralising instantiation here keeps the difficulty rules in one place and
## lets the (small) set of textures be cached instead of re-loaded every merge.

const _TEXTURE_PATH := "res://objects/yasai/%d.png"
const _ICON_PATH := "res://objects/yasai/icons/%d.png"

var _scenes: Array[PackedScene]
var _texture_cache: Dictionary = {}


func _init(scenes: Array[PackedScene]) -> void:
	_scenes = scenes


func is_valid_index(index: int) -> bool:
	return index >= 0 and index < _scenes.size()


## Instantiate the yasai at the given catalog index, configured for difficulty.
## Returns null on an out-of-range index.
func build(index: int, difficulty: GameDifficulty) -> RigidBody2D:
	if not is_valid_index(index):
		push_error("Invalid yasai index: %d" % index)
		return null
	return _configure(_scenes[index].instantiate(), difficulty)


## Instantiate an explicit scene (used for the next link in a merge chain),
## configured for difficulty.
func build_from_scene(scene: PackedScene, difficulty: GameDifficulty) -> RigidBody2D:
	if scene == null:
		return null
	return _configure(scene.instantiate(), difficulty)


func _configure(yasai: RigidBody2D, difficulty: GameDifficulty) -> RigidBody2D:
	yasai.physics_material_override = difficulty.physics_material()
	var size := difficulty.scale_factor()
	yasai.set_size_scale(Vector2(size, size))
	return yasai


## Full-size sprite texture for the preview of the yasai about to drop.
func texture(index: int) -> Texture2D:
	return _load_cached(_TEXTURE_PATH % (index + 1))


## Small icon texture for the "next yasai" indicator.
func icon(index: int) -> Texture2D:
	return _load_cached(_ICON_PATH % (index + 1))


func _load_cached(path: String) -> Texture2D:
	if _texture_cache.has(path):
		return _texture_cache[path]
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("Failed to load texture: " + path)
		return null
	_texture_cache[path] = texture
	return texture
