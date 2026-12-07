class_name KitchenQueue
extends RefCounted

var _items: Array = []

func enqueue(value: Variant) -> void:
	_items.push_back(value)

func front() -> Variant:
	return null if is_empty() else _items.front()

func dequeue() -> Variant:
	return null if is_empty() else _items.pop_front()

func is_empty() -> bool:
	return _items.is_empty()

func size() -> int:
	return _items.size()

func snapshot() -> Array:
	return _items.duplicate()

# A timed-out customer can withdraw a ticket from anywhere in the line.
func withdraw(value: Variant) -> void:
	_items.erase(value)
