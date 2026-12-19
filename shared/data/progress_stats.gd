class_name ProgressStats
extends RefCounted
## The player's lifetime stats. Nothing public can lower them, and changing them
## emits no signal. `PlayerProgress` owns exactly one, for its whole life.

var _cars_stolen := 0
var _distance_driven_m := 0.0
var _times_busted := 0
var _times_wasted := 0


## Counts `count` stolen cars (one by default). Refuses 0 or less with `push_error`.
func add_car_stolen(count: int = 1) -> void:
	if _is_above_zero(count, "add_car_stolen"):
		_cars_stolen += count


## Counts `count` busts (one by default). Refuses 0 or less with `push_error`.
func add_busted(count: int = 1) -> void:
	if _is_above_zero(count, "add_busted"):
		_times_busted += count


## Counts `count` deaths (one by default). Refuses 0 or less with `push_error`.
func add_wasted(count: int = 1) -> void:
	if _is_above_zero(count, "add_wasted"):
		_times_wasted += count


## Adds driven distance. Refuses 0 or less, NaN and infinity with `push_error`.
func add_distance_driven(metres: float) -> void:
	if not is_finite(metres) or metres <= 0.0:
		push_error(
			"ProgressStats.add_distance_driven: metres must be finite and above 0, got %s" % metres
		)
		return
	_distance_driven_m += metres


## Cars stolen so far.
func get_cars_stolen() -> int:
	return _cars_stolen


## Metres driven so far.
func get_distance_driven_m() -> float:
	return _distance_driven_m


## Times busted so far.
func get_times_busted() -> int:
	return _times_busted


## Times wasted so far.
func get_times_wasted() -> int:
	return _times_wasted


## Sets every stat back to 0. Used when a new game starts.
func reset() -> void:
	_cars_stolen = 0
	_distance_driven_m = 0.0
	_times_busted = 0
	_times_wasted = 0


## Copies every stat from `other`. Used when a new game or a load is applied.
func copy_from(other: ProgressStats) -> void:
	if other == null:
		push_error("ProgressStats.copy_from: other is null")
		return
	_cars_stolen = other.get_cars_stolen()
	_distance_driven_m = other.get_distance_driven_m()
	_times_busted = other.get_times_busted()
	_times_wasted = other.get_times_wasted()


func _is_above_zero(count: int, function_name: String) -> bool:
	if count <= 0:
		push_error("ProgressStats.%s: count must be above 0, got %d" % [function_name, count])
	return count > 0
