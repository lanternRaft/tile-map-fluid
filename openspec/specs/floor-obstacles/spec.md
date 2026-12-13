# Floor obstacles specification

## Purpose

Specify floor obstacles behavior for TileMapFluid surfaces. The [illustrated guide](../../../intents/surfaces/visual-guide.html#floor-obstacles) includes diagrams and verification references.

## Requirements

### Requirement: Block water at solid barriers

The built-in grid SHALL clip solid rectangles and convex polygons on its obstacle mask, keep split floor patches independent, and exclude affected cells when a solid cannot be clipped.

#### Scenario: Water one side of a thin wall

- **GIVEN** Use a dry 32 × 32 tile aligned to a 32 px grid with drying off. Put a solid 2 px wide wall at x = `15`, spanning the tile vertically. Set both the surface and the stamp mask to physics layer 1. Center a 32 × 32 rectangle footprint at `(16, 16)`.
- **WHEN** After physics registers the wall, refresh coverage and stamp a dose of `1.0` from `(8, 16)`.
- **THEN** The stamp succeeds. `(8, 16)` reads `1.0` within `0.001`, `(12, 16)` is wet, and `(15, 16)` under the wall and `(24, 16)` on the far side both read `0.0`. A point deposit under the wall returns `false`.

#### Scenario: Encounter a collider shape the surface cannot clip

- **GIVEN** Use two adjacent dry 32 × 32 tiles on a 32 px grid. Place a solid `CircleShape2D` of radius `4` at `(16, 16)` on physics layer 1. Include layer 1 in the surface mask.
- **WHEN** Wait for physics registration, refresh obstacles, and try point doses of `0.4` at `(4, 16)` and `(48, 16)`.
- **THEN** Refresh succeeds. The deposit in the circle’s grid cell returns `false` and reads `0.0` even at `(4, 16)`, outside the circle. The other cell accepts the dose and reads `0.4` within `0.0001`.

### Requirement: Support floor water beneath selected bodies

A solid body marked `water_underpaint` SHALL leave supporting floor wettable and allow water rays ending inside its supported shape when the path is otherwise clear.

#### Scenario: Reach under a body without passing through it

- **GIVEN** Use a dry row of three 32 × 32 tiles on a 16 px grid, with drying off. Use physics layer 1 for the surface and stamp masks. Place a solid rectangle from x = `24` to `60` and y = `-8` to `40`, with `water_underpaint = true` on the body.
- **WHEN** After physics registration and refresh, stamp `0.4` from `(8, 8)` with a 2 px radius circle centered at `(40, 8)`. Repeat with the circle centered at `(72, 8)`, beyond the body.
- **THEN** The first stamp succeeds and `(40, 8)` reads `0.4` within `0.0001`. The second returns `false` and `(72, 8)` reads `0.0`.
- **WHEN** Repeat the inside stamp on a fresh dry copy with a solid 2 px wall at x = `16` spanning the tile height. Wait for physics registration and refresh first.
- **THEN** The wall blocks the inside stamp. `(40, 8)` still reads `0.0`.

### Requirement: Refresh a changed obstacle region

A regional obstacle refresh SHALL update the affected floor and nearby seams, start newly exposed patches dry, and preserve distant water.

#### Scenario: Close and reopen a door on wet floor

- **GIVEN** Use 32 × 32 tiles at cells `(0, 0)` and `(0, 4)` on an unobstructed 32 px grid. Disable drying and deposit `0.75` at doorway center `(16, 16)` and `0.5` at distant center `(16, 144)`.
- **WHEN** Close the door by enabling a solid 32 × 32 rectangle centered at `(16, 16)` on the surface’s obstacle mask. After physics registers it, call `refresh_obstacles(Rect2(0, 0, 32, 32))`.
- **THEN** The doorway reads `0.0` and rejects a point deposit. The distant center still reads `0.5`.
- **WHEN** Disable the collider, wait for physics again, and refresh the same bounds.
- **THEN** The doorway starts at `0.0`, accepts a new dose of `0.25`, and then reads `0.25`. The distant center still reads `0.5`.
