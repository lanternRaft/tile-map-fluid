# Floor wetting specification

## Purpose

Specify floor wetting behavior for TileMapFluid surfaces. The [illustrated guide](../../../intents/surfaces/visual-guide.html#floor-wetting) includes diagrams and verification references.

## Requirements

### Requirement: Accumulate point doses up to saturation

A point deposit SHALL add its dose to current water in the addressed patch, up to a saturation of one.

#### Scenario: Add repeated doses at one point

- **GIVEN** Use one dry 32 × 32 tile aligned to a 32 px grid, with no obstacles and `dry_seconds = 0`. Use center `(16, 16)` as the world probe.
- **WHEN** Call `deposit` there with `0.4`, `0.4`, and `0.5` in that order. Read the center after each call.
- **THEN** Each call returns `true`. The readings are `0.4`, `0.8`, and `1.0`, within `0.0001`.

### Requirement: Reject invalid deposits and queries

Point deposits SHALL require finite coordinates, a finite positive dose, and wettable floor. Invalid or uncovered saturation queries SHALL return zero.

#### Scenario: Try to deposit outside the floor or with invalid input

- **GIVEN** Use a tile at cell `(0, 0)` and leave `(1, 0)` empty on an untransformed 32 px grid. Disable drying and deposit `0.4` at `(16, 16)`.
- **WHEN** Try doses of `0`, `-1`, `INF`, and `NaN` at `(16, 16)`. Try a `0.25` dose at `(INF, 16)`, `(NaN, 16)`, and `(48, 16)`.
- **THEN** Each deposit returns `false` and the valid wet point remains at `0.4` within `0.0001`. Saturation queries at both non-finite points and the empty cell return `0.0`.

### Requirement: Apply one dose per footprint sample

A footprint SHALL dose each affected floor sample once across all enabled shapes, including by wetting an intersected patch when none of its samples lie inside the footprint.

#### Scenario: Stamp a small overlapping footprint between samples

- **GIVEN** Use one dry 32 × 32 tile on a 32 px grid with samples at its four corners. Give a `TileFluidFootprint2D` two enabled 2 px radius circles at `(15, 16)` and `(17, 16)`. The circles overlap and contain no corner samples.
- **WHEN** Call `surface.stamp(footprint, 0.2, Vector2(16, 16), 0)` once, with drying disabled.
- **THEN** The stamp returns `true` and the tile center reads `0.2` within `0.0001`, one dose from the combined footprint.

#### Scenario: Enlarge the footprint while keeping the same dose

- **GIVEN** Prepare two identical surfaces, each with two 32 × 32 tiles at cells `(0, 0)` and `(2, 0)`, a 32 px grid, and no drying or obstacles. Both circles are centered at `(16, 16)`.
- **WHEN** Stamp `0.25` on each dry surface, with circle radius `2` on A and `84` on B. Use the center as the source and mask `0`.
- **THEN** Both stamps succeed and both near centers read `0.25`. The distant center `(80, 16)` reads `0.0` on A and `0.25` on B.

### Requirement: Spread a splash farther from a wetter center

A soft splash SHALL scale its radius between the configured limits using center saturation plus the dose, capped at one, and apply reduced wetting near its outer edge.

#### Scenario: Splash the same dose on a dry and a wet center

- **GIVEN** Prepare two identical rows of three 32 × 32 tiles on a 32 px grid. Disable drying and obstacles. Set `splash_initial_radius = 8` and `splash_maximum_radius = 64`. Deposit `0.9` at `(16, 16)` on B and leave A dry.
- **WHEN** Call `splash(Vector2(16, 16), 0.2)` on both surfaces.
- **THEN** A’s center reaches `0.2` and its third center `(80, 16)` stays at `0.0`. B’s center reaches `1.0` and its third center reads greater than `0.0` and less than `0.2`. That reading blends the nearer wet corners and farther dry corners of the third tile.

### Requirement: Blend saturation across open floor seams

The grid SHALL blend surrounding samples on connected floor and keep samples separated by solid walls independent.

#### Scenario: Read a wet tile next to connected dry floor

- **GIVEN** Use two side-by-side dry 32 × 32 tiles aligned to a 32 px grid at origin `(0, 0)`, with no obstacles or drying.
- **WHEN** Deposit `0.4` at the left center `(16, 16)`. Read saturation along y = `16` at x = `16`, `32`, `48`, and `60`.
- **THEN** The readings are `0.40`, `0.40`, `0.20`, and `0.05` within `0.0001`. The center of the right tile blends the wet shared edge and the dry outer edge.

### Requirement: Reach receivers near the spray axis

A spray SHALL discover eligible receivers within its eight-pixel minimum half-width, subject to radial reach, scope and obstructions.

#### Scenario: Discover a receiver beside a narrow spray

- **GIVEN** A spray points right from (0, 16) with reach 160 px and a 1° half-angle. Two dry receivers on its surface have markers at (48, 22) and (48, 25). The receiver list is empty and no walls intervene.
- **WHEN** Apply one dose of 0.1.
- **THEN** The receiver 6 px from the axis reads 0.1. The receiver 9 px from the axis stays dry.

### Requirement: Control continuous and manual doses

A spray SHALL signal each change of activation once and report whether a manual dose was accepted even while inactive.

#### Scenario: Control a spray between physics ticks

- **GIVEN** An inactive spray has a valid surface and a dry receiver on its axis.
- **WHEN** Call `set_active(true)`, assign `active = true`, then call `set_active(false)` before the next physics tick.
- **THEN** `active_changed` reports true then false. No water is added.
- **WHEN** Try `emit_dose(0.5)` at a 90° half-angle, then set the half-angle to 0° and call `emit_dose(1.5)`.
- **THEN** The invalid angle produces a settings validation error and the first call returns false. The second returns true, emits the requested dose of 1.5 once and saturates the receiver at 1.0.
