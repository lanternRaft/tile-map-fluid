# Intent glossary

Use the [browser glossary](glossary.html) when reading the visual guide.

## Surface

The component that tracks water on one assigned tile layer and answers floor wetness queries.

## Floor coverage

The area defined by the eligible tiles in a layer. Solid obstacles can cut away parts of this area before it can hold water.

## Wettable floor

The part of a tile floor that can receive water and hold saturation.

## Saturation

How wet the floor is at a given point. A value of `0.0` means dry, and `1.0` means fully saturated.

## Simulation time

Elapsed time used to update wetness, measured in seconds. Tests can advance simulation time directly.

## Drying time

The number of simulation seconds it takes uniformly wet floor to go from fully saturated to dry without receiving more water. A drying time of `0` disables drying.

## Dose

A quantity of added water measured in saturation units. A dose of `0.25` raises a dry sample that receives the full dose to `0.25` saturation.

## Footprint

The area covered by all enabled shapes that deliver one dose together. Two shapes covering the same sample still deliver one dose there.

## Deposit

A dose aimed at one point. On the built-in grid, it wets the patch containing that point.

## Stamp

One application of a water dose over a footprint. Each reachable sample selected by the stamp gets the dose once, even where shapes overlap. On the built-in grid, a small footprint can wet a patch between samples.

## Splash

A water dose centered on one point that can reach nearby floor, with weaker wetting at the outer edge. The surface lets it spread farther from a wetter center.

## Simulation grid

The squares used to track floor saturation. Their spacing and origin are measured in pixels relative to the tile layer and can be configured independently of the tile size.

## Sample

A stored saturation value tied to a floor position. A floor query can blend nearby samples to report the saturation between them.

## Patch

A connected piece of wettable floor within one cell of the simulation grid. A wall can divide one grid cell into multiple patches.

## Obstacle mask

The set of Godot physics collision layers a water operation checks for solid barriers. The floor and a water source can have separate masks.

## Traction

The effect of floor saturation on movement. The built-in rigid-body response adjusts damping, which controls how much the body's translation or rotation slows.
