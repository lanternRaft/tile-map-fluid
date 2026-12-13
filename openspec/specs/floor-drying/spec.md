# Floor drying specification

## Purpose

Specify floor drying behavior for TileMapFluid surfaces. The [illustrated guide](../../../intents/surfaces/visual-guide.html#floor-drying) includes diagrams and verification references.

## Requirements

### Requirement: Dry wet floor at a steady rate

On the built-in grid, uniformly wet floor SHALL lose saturation at a rate of one divided by the drying time per simulation second, down to zero.

#### Scenario: A fully saturated floor tile dries

- **GIVEN** Use one unobstructed 32 × 32 tile aligned to a 32 px grid at origin `(0, 0)`. Turn off automatic physics processing, set `dry_seconds = 2.0`, and deposit `1.0` at its center `(16, 16)`.
- **WHEN** Advance the simulation by `0.5` seconds at the configured drying time.
- **THEN** `saturation_at((16, 16))` reads `0.75`.
- **WHEN** Advance another `2.0` seconds without adding water.
- **THEN** The same point reads `0.0` after `2.5` seconds total.

#### Scenario: Dry for the same time in different tick sizes

- **GIVEN** Prepare two identical floors with an unobstructed 32 × 32 tile on a 32 px grid. Disable automatic physics processing, set the drying time to `2.0` seconds, and deposit `1.0` at the center of each.
- **WHEN** Advance one simulation by `1.0` second in one step and the other by `1/120` second in each of 120 steps. Add no water during either run.
- **THEN** Each center reads `0.5` within `0.0001`.

### Requirement: Allow evaporation to be disabled or paused

The built-in grid SHALL stop drying when the drying time is zero, and a pausable surface SHALL use scaled physics time for automatic drying.

#### Scenario: Turn drying on after a period with drying disabled

- **GIVEN** Deposit `0.75` at the center of one unobstructed 32 × 32 tile on a 32 px grid. Turn off automatic physics processing and set `dry_seconds = 0`.
- **WHEN** Advance the simulation by `9.0` seconds using the current setting, then set `dry_seconds = 1.0`.
- **THEN** The center reads `0.75` both before and immediately after the setting changes.
- **WHEN** Advance the simulation another `0.25` seconds using the new setting.
- **THEN** The center reads `0.5`.

#### Scenario: Pause automatic drying with the scene

- **GIVEN** Set the surface to inherit a pausable parent’s process mode, enable its physics processing, and set `dry_seconds = 1.0`. On an unobstructed 32 px grid, deposit `0.8` at a tile center just before pausing the scene tree.
- **WHEN** Let at least three process frames pass while paused, with no deposits or manual clock advances.
- **THEN** The center remains at `0.8`.
- **WHEN** Unpause and count completed surface physics ticks, with `Engine.time_scale = 2.0` and 60 physics ticks per second.
- **THEN** After three ticks the center reads approximately `0.70` within `0.0001`, from `3 × 2/60` simulation seconds of drying.

### Requirement: Add water to the remaining saturation

A new dose SHALL add to the saturation remaining at the time of deposit, up to full saturation.

#### Scenario: Rewet a tile that has partly dried

- **GIVEN** With automatic physics processing off, deposit `0.5` at the center of an unobstructed 32 × 32 tile aligned to a 32 px grid. Set `dry_seconds = 72`.
- **WHEN** Advance the simulation by `18` seconds at that rate.
- **THEN** The center reads `0.25`.
- **WHEN** Deposit `0.5` again at the same point, with no intervening time step.
- **THEN** The center reads `0.75`.

### Requirement: Dry samples before blending them

A grid query SHALL blend current sample values, treating each expired sample as zero before interpolation.

#### Scenario: Read the midpoint after one side dries out

- **GIVEN** Start with two adjacent 32 × 32 tiles on a 32 px grid at origin `(0, 0)`, with no obstacles or automatic time steps. Deposit `0.2` at `(16, 16)` and `0.6` at `(48, 16)`. On the left tile, the centerline samples at x = `0` and x = `32` are now `0.20` and `0.80`.
- **WHEN** Advance the simulation `0.4` seconds with a drying time of `1.0` second.
- **THEN** Along y = `16`, x = `0` reads `0.00`, x = `32` reads `0.40`, and x = `16` reads their average, `0.20`, within `0.0001`.
