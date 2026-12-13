# Surface intents

A surface is the part of TileMapFluid that tracks and displays water on a Godot tile floor and exposes floor saturation to other components.

Open the [visual guide](visual-guide.html) in a browser to read all the scenarios. Each iframe loads its own HTML file from [scenarios/](scenarios/). Edit that file directly to change the scenario, its diagram, or the TOML under **Implementation and tests**.

| Capability | Behavior |
| --- | --- |
| [Surface setup](visual-guide.html#surface-setup) | Attach a surface to a tile layer and keep its water independent. |
| [Floor coverage](visual-guide.html#floor-coverage) | Decide which floor can hold water and preserve saturation across tile edits. |
| [Floor obstacles](visual-guide.html#floor-obstacles) | Block water at walls and update coverage when colliders change. |
| [Floor wetting](visual-guide.html#floor-wetting) | Add water at a point, over a footprint, or with a splash. |
| [Floor drying](visual-guide.html#floor-drying) | Evaporate floor water as simulation time passes. |
| [Floor presentation](visual-guide.html#floor-presentation) | Draw floor water and keep it aligned with gameplay and world draw order. |
| [Floor traction](visual-guide.html#floor-traction) | Let hosts and opted-in rigid bodies respond to wet ground. |
| [Surface lifecycle](visual-guide.html#surface-lifecycle) | Prepare, refresh, rebuild, and detach a surface. |

See the [intent glossary](../glossary.md) for shared terms. The embedded TOML uses repository-relative paths and lists the implementation and any related existing tests. A related test can cover part of a scenario.

The [OpenSpec specs](../../openspec/specs/) are generated from the requirements and steps in the HTML scenarios. After editing those fields, run `python3 tools/sync_surface_specs.py` from the repository root. Run the same command with `--check` to check that the generated specs and mapped paths are current.
