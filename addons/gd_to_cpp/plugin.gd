@tool
extends EditorPlugin

const Converter = preload("converter.gd")
const MENU = "Convert GDScript to C++"
var picker := EditorFileDialog.new()
var result := AcceptDialog.new()

func _enter_tree() -> void:
	add_child(picker)
	add_child(result)
	picker.title = "Choose a saved GDScript"
	picker.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	picker.access = EditorFileDialog.ACCESS_RESOURCES
	picker.add_filter("*.gd", "GDScript")
	picker.file_selected.connect(_convert)
	add_tool_menu_item(MENU, func(): picker.popup_centered_ratio(0.65))

func _exit_tree() -> void:
	remove_tool_menu_item(MENU)
	picker.queue_free()
	result.queue_free()

func _convert(path: String) -> void:
	var input := FileAccess.open(path, FileAccess.READ)
	if input == null:
		_show("Could not read " + path)
		return
	var data := Converter.new().convert(input.get_as_text(), path)
	var root := "res://cpp_drafts"
	if DirAccess.make_dir_recursive_absolute(root) != OK:
		_show("Could not create " + root)
		return
	var folder := root.path_join(path.get_file().get_basename().validate_filename())
	var target := folder
	var index := 2
	while DirAccess.dir_exists_absolute(target) or FileAccess.file_exists(target):
		target = folder + "_" + str(index)
		index += 1
	if DirAccess.make_dir_absolute(target) != OK:
		_show("Could not create " + target)
		return
	for filename in data.files:
		var file := FileAccess.open(target.path_join(filename), FileAccess.WRITE)
		if file == null:
			_show("Write failed for " + filename + " in " + target)
			return
		if not file.store_string(data.files[filename]):
			_show("Incomplete write in " + target)
			return
	EditorInterface.get_resource_filesystem().scan()
	_show("Saved in " + target + "\nLines flagged for review: " + str(data.count) + "\nOpen review.txt for the conversion notes.")

func _show(message: String) -> void:
	result.title = MENU
	result.dialog_text = message
	result.popup_centered()
