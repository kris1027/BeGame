# features/follow_camera

The camera that follows from behind, turns with the mouse and stays out of walls. Numbers, reasons and acceptance criteria: [spec 0004](../../docs/specs/0004-walking-camera/index.md).

## Code

- `FollowCamera` never changes its target, it only reads where it is. `main/main.gd` calls `setup()` and connects its signals and the player's.
- `CameraBlocker` sweeps a small ball to find how far the camera may go. Its mask decides what stops the camera: the layers `world`, `vehicles` and `camera_only`, not lamps or people.
- It runs in `_process()` and turns physics interpolation off for itself. Easing goes through `_ease_weight()`, so the frame rate changes nothing.
- The camera comes closer at once and goes back out slowly. After a teleport call `snap()`.

## Tuning

- Every feel number lives in `follow_camera.tres` (`FollowCameraData`). A new number gets a rule in `validate()` and a default that breaks it, so a file that leaves it out is refused. Each broken rule gives exactly one message.

## Tests

`tests/test_follow_camera.gd` (runs frames by hand on the real street) and `tests/test_feel_data.gd`.

_Drafted by /sync from the introducing change, worth a quick human pass._
