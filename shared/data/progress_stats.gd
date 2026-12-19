class_name ProgressStats
extends RefCounted
## The player's lifetime stats. They only ever go up, and changing them emits no
## signal. `PlayerProgress` owns exactly one, for its whole life.

var _cars_stolen := 0
var _distance_driven_m := 0.0
var _times_busted := 0
var _times_wasted := 0


## Counts one stolen car.
func add_car_stolen() -> void:
	_cars_stolen += 1


## Counts one bust.
func add_busted() -> void:
	_times_busted += 1


## Counts one death.
func add_wasted() -> void:
	_times_wasted += 1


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
	restore(0, 0.0, 0, 0)


## Copies every stat from `other`. Used when a new game or a load is applied.
func copy_from(other: ProgressStats) -> void:
	if other == null:
		push_error("ProgressStats.copy_from: other is null")
		return
	restore(other._cars_stolen, other._distance_driven_m, other._times_busted, other._times_wasted)


## Sets all four stats at once. Only for filling a fresh object from checked
## data (a load); normal play uses the `add_*` functions. Refuses negative or
## not finite values with `push_error` and changes nothing.
func restore(
	cars_stolen: int, distance_driven_m: float, times_busted: int, times_wasted: int
) -> void:
	if (
		cars_stolen < 0
		or times_busted < 0
		or times_wasted < 0
		or not is_finite(distance_driven_m)
		or distance_driven_m < 0.0
	):
		push_error("ProgressStats.restore: stats must be finite and 0 or more")
		return
	_cars_stolen = cars_stolen
	_distance_driven_m = distance_driven_m
	_times_busted = times_busted
	_times_wasted = times_wasted
