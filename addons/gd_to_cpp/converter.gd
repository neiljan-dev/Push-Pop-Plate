@tool
extends RefCounted

const TYPES = {"int":"int64_t", "float":"double", "bool":"bool", "String":"String", "Vector2":"Vector2", "Vector3":"Vector3", "void":"void"}
const BASES = ["Node", "Node2D", "Node3D", "Control", "CharacterBody2D", "CharacterBody3D", "RefCounted"]
const ID = "[A-Za-z_][A-Za-z_0-9]*"
const VAR_PATTERN = "^var (" + ID + ")\\s*:\\s*(" + ID + ")(?:\\s*=\\s*(.+))?$"
const FUNC_PATTERN = "^func (" + ID + ")\\s*\\(([^()]*)\\)\\s*(?:->\\s*(" + ID + ")\\s*)?:$"
var patterns := {}
var notes := PackedStringArray()

func match_text(pattern: String, value: String) -> RegExMatch:
	if not patterns.has(pattern):
		var regex := RegEx.new()
		regex.compile(pattern)
		patterns[pattern] = regex
	return patterns[pattern].search(value)

# Only accept complete tokens. Strings are kept separate from operators.
func expression(value: String) -> String:
	var source := value.strip_edges()
	var parts := PackedStringArray()
	var offset := 0
	while offset < source.length():
		var token := match_text('^(?:[ \\t]+|"[^"\\\\]*"|[0-9]+(?:\\.[0-9]+)?|[A-Za-z_][A-Za-z0-9_]*|==|!=|<=|>=|[()+*/%,.<>-])', source.substr(offset))
		if token == null:
			return ""
		var word := token.get_string()
		offset += word.length()
		if word in ["if","else","in","is","as","await","self","super","null","and_then"]:
			return ""
		if word.begins_with('"'):
			word = "String(" + word + ")"
		parts.append({"and":"&&","or":"||","not":"!","print":"UtilityFunctions::print"}.get(word, word))
	return "".join(parts)

func variable(line: String) -> String:
	var found := match_text(VAR_PATTERN, line)
	if found == null or not TYPES.has(found.get_string(2)) or found.get_string(2) == "void":
		return ""
	var declaration: String = TYPES[found.get_string(2)] + " " + found.get_string(1)
	if found.get_string(3).is_empty():
		return declaration + "{};"
	var value := expression(found.get_string(3))
	return "" if value.is_empty() else declaration + " = " + value + ";"

func signature(line: String) -> Dictionary:
	var found := match_text(FUNC_PATTERN, line)
	if found == null:
		return {}
	var method := found.get_string(1)
	var returns := found.get_string(3)
	if returns.is_empty() and method in ["_ready","_process","_physics_process"]:
		returns = "void"
	if not TYPES.has(returns):
		return {}
	var args := PackedStringArray()
	var names := PackedStringArray()
	for arg in found.get_string(2).split(",", false):
		var field := match_text("^(" + ID + ")\\s*:\\s*(" + ID + ")$", arg.strip_edges())
		if field == null or not TYPES.has(field.get_string(2)) or field.get_string(2) == "void":
			return {}
		args.append(TYPES[field.get_string(2)] + " " + field.get_string(1))
		names.append('"' + field.get_string(1) + '"')
	return {"method":method,"type":TYPES[returns],"args":", ".join(args),"names":names}

func statement(line: String) -> String:
	if line in ["return","break","continue"]:
		return line + ";"
	if line == "pass":
		return ";"
	if line == "else:":
		return "else {"
	for keyword: String in ["if","elif","while"]:
		if line.begins_with(keyword + " ") and line.ends_with(":"):
			var condition := expression(line.substr(keyword.length()+1).trim_suffix(":"))
			if not condition.is_empty():
				return ("else if" if keyword == "elif" else keyword) + " (" + condition + ") {"
			return ""
	if line.begins_with("return "):
		var value := expression(line.substr(7))
		return "" if value.is_empty() else "return " + value + ";"
	if line.begins_with("var "):
		return variable(line)
	var assign := match_text("^(" + ID + ")\\s*([+*/-]?=)(?!=)\\s*(.+)$", line)
	if assign != null:
		var rhs := expression(assign.get_string(3))
		return "" if rhs.is_empty() else assign.get_string(1) + " " + assign.get_string(2) + " " + rhs + ";"
	if match_text("^" + ID + "\\(.*\\)$", line) != null:
		var call := expression(line)
		return "" if call.is_empty() else call + ";"
	return ""

func convert(source: String, path: String) -> Dictionary:
	notes.clear()
	var base := "RefCounted"
	var klass := "Draft" + path.get_file().get_basename().validate_node_name().to_pascal_case()
	var clean := ""
	for c in klass:
		if c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":
			clean += c
	klass = clean
	var fields := PackedStringArray()
	var declarations := PackedStringArray()
	var bindings := PackedStringArray()
	var body := PackedStringArray()
	var blocks: Array[int] = []
	var skip_indent := -1
	var lines := source.replace("\r\n","\n").split("\n")
	for i in lines.size():
		var raw: String = lines[i].replace("\t","    ")
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var indent := raw.length() - raw.lstrip(" ").length()
		if skip_indent >= 0 and indent > skip_indent:
			notes.append("Line %d: %s" % [i+1,line])
			continue
		skip_indent = -1
		while not blocks.is_empty() and blocks.back() >= indent:
			blocks.pop_back()
			body.append("    ".repeat(blocks.size()) + "}")
		var translated := ""
		if indent == 0:
			if line.begins_with("extends ") and line.substr(8) in BASES:
				base = line.substr(8)
				continue
			var decl := variable(line)
			if not decl.is_empty():
				fields.append("    " + decl)
				continue
			var sig := signature(line)
			if not sig.is_empty():
				var tail: String = sig.method + "(" + sig.args + ")"
				declarations.append("    " + sig.type + " " + tail + ";")
				body.append("\n" + sig.type + " " + klass + "::" + tail + " {")
				blocks.append(0)
				if not sig.method in ["_ready","_process","_physics_process"]:
					var params := PackedStringArray(['"' + sig.method + '"'])
					params.append_array(sig.names)
					bindings.append("    ClassDB::bind_method(D_METHOD(" + ", ".join(params) + "), &" + klass + "::" + sig.method + ");")
				continue
		elif not blocks.is_empty():
			translated = statement(line)
		if translated.is_empty():
			notes.append("Line %d: %s" % [i+1,line])
			skip_indent = indent
			translated = "// TODO: translate GDScript line %d (see review.txt)" % (i+1)
		body.append("    ".repeat(blocks.size()) + translated)
		if translated.ends_with("{"):
			blocks.append(indent)
	while not blocks.is_empty():
		blocks.pop_back()
		body.append("    ".repeat(blocks.size()) + "}")
	var base_file: String = {"Node2D":"node2d","Node3D":"node3d","CharacterBody2D":"character_body2d","CharacterBody3D":"character_body3d"}.get(base,base.to_snake_case())
	var header := "#pragma once\n#include <cstdint>\n#include <godot_cpp/classes/%s.hpp>\n#include <godot_cpp/core/class_db.hpp>\n#include <godot_cpp/variant/utility_functions.hpp>\n#include <godot_cpp/variant/vector2.hpp>\n#include <godot_cpp/variant/vector3.hpp>\n\nnamespace godot {\nclass %s : public %s {\n    GDCLASS(%s, %s)\n%s\nprotected:\n    static void _bind_methods();\npublic:\n%s\n};\n}\n" % [base_file,klass,base,klass,base,"\n".join(fields),"\n".join(declarations)]
	var cpp := '#include "draft.hpp"\n\nusing namespace godot;\n\nvoid %s::_bind_methods() {\n%s\n}\n%s\n' % [klass,"\n".join(bindings),"\n".join(body)]
	var report := "Source: %s\nNative class: %s\nBase: %s\n\nCheck all engine calls, property access, scopes, types, callbacks and arithmetic semantics before compiling. A zero flag count means the patterns were recognized, not that behavior was verified.\n\nFlagged source lines: %d\n%s\n" % [path,klass,base,notes.size(),"\n".join(notes)]
	return {"files":{"draft.hpp":header,"draft.cpp":cpp,"review.txt":report},"count":notes.size()}
