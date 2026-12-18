# Rationale for 0001: Godot 4.8 as the game stack and architecture

The build rules live in [index.md](index.md). This file records why.

## Context

BeGame is a 3D open world crime game for Mac and Windows, with one protagonist and one small city district in version one. It mixes walking, arcade driving, shooting, traffic, crowds, police and missions, so it needs solid physics, animation, navigation and sound from the start. The look is low poly with flat colors, and the target is 60 frames per second on an M1 Pro Mac with 32 GB of memory.

One person is building it. They know JavaScript and TypeScript, and are new to 3D and game engines. An agent will write most of the code while they play and steer, so the project must be easy to read, change and run without clicking through an editor. Their stated priority is reaching something fun quickly, ahead of endless growth or learning how engines work inside.

The repository will be public and the project has no budget. That limits which models and sounds can be stored in it.

This choice is the hardest one to undo. Changing the engine later means rewriting nearly everything except the story and the models. Without a decision, no other feature can start.

## Options considered

### Option 1: Godot 4.8 with GDScript

A small open source engine with its own simple language and text based scenes.

**Pros**:
- Scenes, data and settings are text, so an agent can edit them and git can show changes.
- It can import, run and export from the command line. *(basis: Godot command line docs)*
- MIT licensed, with no fees. *(basis: Godot licence page)*
- Jolt physics, navigation, animation and sound are built in.

**Cons**:
- Fewer ready made tools and examples for large open worlds.
- The built in vehicle has known issues and is not meant for realistic driving. *(basis: Godot VehicleBody3D docs)*
- GDScript is slower than compiled languages.

### Option 2: Unity 6 with C#

The engine with the widest pool of tutorials, assets and answers.

**Pros**:
- Huge community and asset store, with many driving and city examples.
- Strong profiling and large world tools.
- C# feels fairly close to TypeScript.

**Cons**:
- Heavier editor and slower change and test loop.
- Scene files are text, but long and fragile to edit by hand or by agent.
- Closed source, with terms that have changed before. Free only below 200 thousand dollars a year. *(basis: Unity Personal page)*

### Option 3: Unreal Engine 5.8

The strongest engine for large, realistic open worlds.

**Pros**:
- World streaming, vehicles and crowds at a level no other option matches.
- Full source access and a large industry behind it.

**Cons**:
- Much of the work lives in binary files that agents and git cannot read well.
- C++ and the editor are a steep start for someone new to games.
- Built for detail this low poly game does not need, and some major features need an M2 or newer. *(basis: Epic macOS requirements page)*

### Option 4: Three.js in a desktop shell

TypeScript, the language already known, with a 3D drawing library.

**Pros**:
- No new language, and everything is code.
- Could also run in a browser.

**Cons**:
- It draws 3D, but is not a game engine. Physics, animation control, navigation, sound and an editor must be chosen and joined by hand.
- Months of groundwork before the game is fun, which goes against the main priority.

## Rationale

Godot wins because of how this game will be made, not because it is the strongest engine. The agent writes and the person steers, so text files and command line control matter more than advanced visual tools. Unity comes second. It would be the pick if you planned to work mostly inside an editor and follow tutorials.

The priority on fast fun rules out Three.js, even though the language is familiar. Learning GDScript is a much smaller job than building an engine around a drawing library. The low poly look and the single district rule out the main reason to accept the weight of Unreal.

The weak points of Godot are large cities and heavy crowds. Version one has one small district, so they can be handled with care. If the game later grows to many districts, streaming becomes real work. That is a fair price for reaching a playable game sooner.

### Why the smaller choices

- **GDScript over C#**: no build step, the standard editor, and most Godot examples use it. C# in 4.8 also needs .NET 10. Strict types recover much of the safety that TypeScript gives.
- **4.8 over 4.7.2**: the project starts empty, so there is nothing to migrate, and 4.8 includes built in trails that suit tyre marks. The runner up is 4.7.2 if a serious 4.8 bug appears.
- **120 physics steps**: Godot's own docs suggest a higher rate for fast vehicles. Lowering it later is one setting, but driving would need tuning again.
- **CC0 only**: CC BY would widen the choice, but each missing credit in a public repository is a licence mistake. Kenney lists its packs as CC0. Quaternius uses CC0 for some packs and its own QAL licence for others, so each pack must be checked.
- **Plain git over Git LFS**: free accounts have monthly LFS limits on storage and downloads, and a public project can be downloaded by anyone.
- **Smoke check over a test tool**: on 17 December 2026 GUT listed support up to 4.7, and gdUnit4 listed only a 4.8 preview. Most early risk is broken scenes, which a smoke check finds.
- **Events through one autoload**: direct links between features are quicker at first, but crimes, police, missions and the screen display all react to the same events. The runner up, a full component system, adds wiring before there is a need.

### What the cross check changed

A second model reviewed the draft on 17 December 2026. The engine choice and overall shape held up. It added the missing project settings, export presets and check rules, and corrected the camera rule. Godot's docs recommend moving a follow camera each drawn frame.

## References

**Project sources**:
- [docs/scope/scope.md](../../scope/scope.md): the shared choices, Skateboard approach and Alpha workflow
- Your answers in the design conversation on 17 December 2026
- The installed Godot skills in `.claude/skills/`, which target 4.8

**Practices & standards**:
- Call down, signal up, for links between Godot scenes
- Measure before you optimise
- Pin the engine version during a release

**Links**:
- [Godot 4.8 download page, 10 December 2026](https://godotengine.org/download/archive/4.8-stable/)
- [Godot 4.8 release notes](https://godotengine.org/releases/4.8/)
- [Godot licence](https://godotengine.org/license/)
- [Choosing a Godot renderer](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
- [Using Jolt Physics in Godot](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html)
- [Fast vehicles and physics rate](https://docs.godotengine.org/en/stable/tutorials/physics/troubleshooting_physics_issues.html)
- [VehicleBody3D notes](https://docs.godotengine.org/en/stable/classes/class_vehiclebody3d.html)
- [Physics interpolation guide](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/physics_interpolation_quick_start_guide.html)
- [Cameras with physics interpolation](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/advanced_physics_interpolation.html)
- [Exporting for macOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html)
- [Static typing in GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)
- [Godot command line guide](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html)
- [Opening unsigned Godot apps on a Mac](https://docs.godotengine.org/en/stable/tutorials/export/running_on_macos.html)
- [Unity Personal terms](https://unity.com/products/unity-personal)
- [Unreal Engine macOS requirements](https://dev.epicgames.com/documentation/en-us/unreal-engine/macos-development-requirements-for-unreal-engine)
- [GitHub large file limits](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github)
- [Git LFS quotas](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-storage-and-bandwidth-usage)
- [Kenney licence notes](https://kenney.nl/support)
- [Quaternius licence notes](https://quaternius.com/faq.html)
- [GUT test tool](https://github.com/bitwes/Gut)
- [gdUnit4 test tool](https://github.com/godot-gdunit-labs/gdUnit4)
