# features/player

The hero: running, jumping and their animations. Numbers, reasons and acceptance criteria: [spec 0004](../../docs/specs/0004-walking-camera/index.md).

## Code

- `Player` (`player.gd`, `player.tscn`) moves the body. Only the `Hero` model turns, the body never does.
- `JumpTimer` forgives late and early jump presses. `HeroAnimation` picks the clip from the real speed, never from the keys.
- `main/main.gd` calls `setup()` and joins the signals to the follow camera. `main/car_swap.gd` gives control with `set_control()`, and takes the hero out of the world with `set_in_car()` while they drive. This folder must not know the camera feature: it only gets a `Camera3D`.
- Without control, or while another camera is current, the keys do nothing.
- Move the hero with `place_at()`, never by setting the position. It also clears the speed and tells the camera through `teleported`.

## Tuning

- Every feel number lives in `hero_move.tres` (`HeroMoveData`). A new number starts at 0.0 in the script and gets a rule in `validate()`, so a file that leaves it out is refused. Each broken rule gives exactly one message.

## Tests

`tests/test_player_move.gd`, `tests/test_player_jump.gd`, `tests/test_hero_animation.gd` and `tests/test_feel_data.gd`. `tests/support/walk_stage.gd` gives a place to walk in and counts physics steps, not seconds.

_Drafted by /sync from the introducing change, worth a quick human pass._
