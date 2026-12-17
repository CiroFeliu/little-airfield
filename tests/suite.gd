class_name Suite
extends RefCounted

var failures: Array[String] = []
var _current: String = ""


func begin(test_name: String) -> void:
	_current = test_name


func fail(message: String) -> void:
	failures.append("%s: %s" % [_current, message])


func assert_true(condition: bool, message: String = "expected true") -> void:
	if not condition:
		fail(message)


func assert_false(condition: bool, message: String = "expected false") -> void:
	if condition:
		fail(message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		fail("expected %s, got %s %s" % [var_to_str(expected), var_to_str(actual), message])
