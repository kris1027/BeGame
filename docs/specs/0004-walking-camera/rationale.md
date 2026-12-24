# 0004. Walking and camera: rationale

The decision record behind [index.md](index.md). `/develop` builds from `index.md` and can skip this file.

## Context

The game has a street but nobody to control. Walking and the camera come first in Release 1, because driving, fighting and escaping all lean on them. If moving around feels slow or the view gets stuck in walls, nothing built on top will feel good.

Some forces were settled earlier. Physics runs 120 times per second and the picture is smoothed between those steps, so anything that follows the hero has to respect that or it shakes. The street has true to life sizes: a 6 m road, 2 m pavements, 0.11 m kerbs and garden fences up to 1.35 m. That leaves little room behind the hero. The model comes with walk, run and roll clips, but no jump.

You are new to games and tune by playing, so numbers must be easy to change. The build approach asks for the smallest version that is fun.

## Options considered

### Option 1: Our own small character and camera on `CharacterBody3D`

Godot's ready made character body does the moving and sliding. We write speed, jumping and a short camera script that checks for walls on every drawn frame.

**Pros**:
- Smallest number of parts, no add on, easy to read and tune.
- The camera and the wall check happen at the same moment, so the picture stays smooth.

**Cons**:
- We own the camera code (about 200 lines) and its odd corners.
- Godot has no step climbing, so stairs need extra work later.

### Option 2: `CharacterBody3D` with Godot's `SpringArm3D`

The same hero, but a ready made arm node shortens itself when it hits something.

**Pros**:
- Very little code, and the usual choice in tutorials.

**Cons**:
- As far as we know the arm updates with physics steps, while the mouse and the smoothed hero update with drawn frames. Its documentation does not settle this.
- No easing back out and no hiding of the hero, so we would write around it anyway.

### Option 3: The Phantom Camera add on

A free add on with follow styles, blending and wall handling.

**Pros**:
- Many features, useful for cutscenes later.

**Cons**:
- The first outside code in the project, tied to its own update schedule while Godot 4.8 is days old.
- Far more than one follow camera needs.

### Option 4: A physics driven hero (`RigidBody3D`)

The hero is a simulated body pushed around by forces.

**Pros**:
- Cars and explosions would throw the hero around for free.

**Cons**:
- Quick starts, clean stops and kerbs are hard to get right, which goes against the main goal of this feature.

## Rationale

Quick response is the first promise of this feature, and a character moved by code gives it directly. That rules out Option 4. Being hit by a car can be handled when health arrives in feature 11.

For the camera, the deciding force is smoothness. The wall check was tried between physics steps on the real street and works, costing at most 0.07 ms in the test. So the camera can do everything in one place, once per drawn frame. Options 2 and 3 save some code but bring their own timing.

Hero and camera are separate features joined by `main`, because driving will need the same camera without the hero.

**Smaller choices made here**:

| Choice | Why | Runner up |
|---|---|---|
| 50° slope limit instead of step climbing code | Solves kerbs with one number | Step climbing code, needed only for stairs |
| `AnimationPlayer` with blending | Four clips, one at a time | `AnimationTree`, better once upper and lower body move apart (feature 12) |
| Leap pose made by code from `Run` | No new file, and never edits the `.glb` | A hand made clip saved as a file |
| Lamps ignored by the camera | A thin post would make the view jump on every pass | Treat all solid things the same |
| Extra building shapes that only the camera notices | Keeps the camera out of roofs and porches without catching cars | Make them solid for everything |
| Car shapes in the sample street only | Feature 7 decides real car bodies | Put them in the shared car models |
| Mouse in its own class under `main` | Menus and driving will need it too | Inside the camera |

## Your choices

Camera B from three rendered pictures, free turning, run by default with sprint and walk keys, a jump that clears fences, no stamina, gentle drift, some air control, forgiving jump timing, safe falls, return to the start after falling out, a wider view while sprinting, no crouching.

## Evidence

Tried on 2026-12-23 in a throwaway copy of the project with Godot 4.8 and the real street.

| Question | Result |
|---|---|
| Kerb of 0.11 m, capsule radius 0.3 and 0.35 | At a 45° slope limit the hero stops at every speed. At 50° and 55° they go up |
| Kerb with 40 m/s² acceleration, 0° to 80°, all speeds | No speed lost, never leaves the floor |
| Fence of 1.35 m with jump speed 8 and gravity 22 | Highest point about 1.5 m. Cleared at 5 and 7.5 m/s from every takeoff point tried (0.36 to 3 m away). At 1.6 m/s cleared from 0.9 m or closer, also from standing |
| Clip speed without sliding | `Walk` 1.1 to 1.3 m/s, `Run` 3.0 m/s |
| Leap clip copied from `Run` at 0.3 s | Within 0.1° of the original on every bone |
| Camera sweep outside a physics step | Works. Slowest single sweep 0.065 ms |
| Building collision | Only the walls are solid. Roofs, porches and balconies are not, found by the cross check |
| Camera between a hero and a house wall | Length drops to about 0.2 m, so hiding the hero is needed |
