class_name IngredientStack
extends RefCounted

var _layers: Array[int] = []

func push(layer: int) -> void:
	_layers.push_back(layer)

func pop() -> int:
	return _layers.pop_back()

func top() -> int:
	return -1 if is_empty() else _layers.back()

func is_empty() -> bool:
	return _layers.is_empty()

func layers() -> Array[int]:
	return _layers.duplicate()
