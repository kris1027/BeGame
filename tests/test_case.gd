extends RefCounted
## Base for every test file in `tests/`. Extend it with
## `extends "res://tests/test_case.gd"`, then add methods named `test_<what>()`
## that return `true` on their last line, so a test that stops on a runtime error
## is still counted as failed by the runner.
##
## Use the `expect_*` helpers, never bare `assert()`: a failed assert halts the
## headless run before it can exit with a failing code.

## Checks that passed in this file.
var passed := 0
## Checks that failed in this file.
var failed := 0


## Passes when `actual == expected`. `label` names the check in the failure line.
func expect_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		_fail("%s: expected %s, got %s" % [label, expected, actual])


## Passes when `condition` is true.
func expect_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		_fail("%s: expected true" % label)


## Passes when two floats differ by at most `tolerance`.
func expect_near(actual: float, expected: float, tolerance: float, label: String) -> void:
	if absf(actual - expected) <= tolerance:
		passed += 1
	else:
		_fail("%s: expected %s (within %s), got %s" % [label, expected, tolerance, actual])


func _fail(message: String) -> void:
	failed += 1
	push_error("FAIL %s" % message)
