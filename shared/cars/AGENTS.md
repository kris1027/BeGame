# shared/cars

Cars you can drive: a physics body on four springs with our own grip rules. Order of the forces, numbers, reasons and acceptance criteria: [spec 0006](../../docs/specs/0006-arcade-driving/index.md).

## Adding or tuning a car

- A new car is one `VehicleData` file in `shared/data/vehicles/` plus one scene here that inherits `car.tscn` and adds the `Model` and the boxes `Lower` and `Cabin`. The model needs meshes named `*FrontLeftWheel*`, `*FrontRightWheel*` and `*BackWheels*`, and a material called `TailLights`.
- What differs per car lives in its `VehicleData`, what all cars share in `car_feel.tres`, and shared sounds and loudness in `car_sounds.tres`. A new number gets a default that breaks its rule in `validate()`, so a file that leaves it out is refused. An empty sound is fine, it stays silent.
- Never change these files while playing.

## Code

- `Car` runs its parts (`CarSprings`, `CarSteering`, `CarGrip`, `CarAir`, `CarDamage`, `CarBumper`, `CarRecovery`, `CarHeading`, `CarFeedback`, `CarSleep`) in a fixed order in `_physics_process()`. Each part is a `RefCounted` with one job. `CarFeedback` runs what you see and hear: `CarLook`, `CarEffects` and `CarSound`. Read from a part directly (`car.springs`, `car.steering`, `car.damage`, `car.heading`) instead of adding a call to `Car` that only passes it on.
- This folder knows no feature. Whoever makes a car calls `setup()` with one `CarWorld` for all of them (feel, sounds, roads and water), whoever drives it calls `set_driven()` and `set_controls()`. Traffic and police are meant to use the same calls.
- Move a car only with `place_at()`, never by setting its position. It also stops the car, ignores crashes for a moment and tells the camera through `placed`.
- `ParkedCar.SIZE` is the size of the biggest car. The bumper, the recovery and the street plan count on it, so a bigger car starts there.
- Parked cars sleep and cost no physics work. Any force wakes them, so a new part must do nothing while the car sleeps.
- Health changes only the smoke, never how a car drives.
- `Puffs` uses `CPUParticles3D` on purpose: particles on the graphics card froze the game for a moment at every new source. `CarEffects.make_samples()` gets the looks ready while the game loads.
- What a fast car knocks over is a `BreakablePart` (`shared/props/`), on the layer `breakable` on top of its own.

## Who uses it

- `features/driving/`: `CarFleet` makes the parked cars from the markers in the district and finds the nearest one, `CarDriver` turns keys into controls and counts the distance.
- `main/car_swap.gd` (`CarSwap`) joins hero, camera and cars on F. Feature 8 in the scope replaces it.

## Tests

`tests/test_car_*.gd`, `test_parked_cars.gd`, `test_drive_camera.gd`, `test_breakable_parts.gd`, `test_road_finder.gd`, `test_test_drive.gd` and `test_district_drive.gd`. `tests/support/car_stage.gd` gives a flat floor and counts physics steps, `main_stage.gd` starts the real game, `car_pilot.gd` drives a car along a line. To measure speed in a build, run it with `-- --measure-drive=zakopianska` or `=wilgi` (`main/frame_meter.gd`).

_Drafted by /sync from the introducing change, worth a quick human pass._
