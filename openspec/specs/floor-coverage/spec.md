# Floor coverage specification

## Purpose

Specify floor coverage behavior for TileMapFluid surfaces. The [illustrated guide](../../../intents/surfaces/visual-guide.html#floor-coverage) includes diagrams and verification references.

## Requirements

### Requirement: Derive coverage from occupied atlas tiles

An enabled rectangular, stacked atlas layer SHALL supply coverage from the full cell area of each eligible tile, including its edges.

#### Scenario: Query a tile edge next to an empty cell

- **GIVEN** On an untransformed layer with no obstacles, place one eligible 32 × 32 atlas tile at cell `(0, 0)`. Leave cell `(1, 0)` empty and use a 32 px grid at origin `(0, 0)`.
- **WHEN** Call `contains_world_point` at `(32, 16)`, `(0, 0)`, and `(32.1, 16)`.
- **THEN** The right edge and top-left corner return `true`. The point `0.1` px beyond the edge returns `false`.

#### Scenario: Shift or flip artwork within its tile

- **GIVEN** Use one eligible 32 × 32 atlas tile at cell `(0, 0)`, an empty neighbor at `(1, 0)`, and an untransformed layer.
- **WHEN** Offset the tile texture `16` px to the right using its TileData texture origin. Use a horizontally flipped atlas alternative for the same cell and refresh coverage.
- **THEN** `contains_world_point((8, 16))` returns `true` in the original cell, and `contains_world_point((40, 16))` returns `false` in the artwork overhang. Check again with only the offset applied.

### Requirement: Configure which tiles receive water

The surface SHALL use the configured boolean TileSet custom-data field when present and fall back to the configured default when the field is missing or its name is empty.

#### Scenario: Switch from the default to per-tile eligibility

- **GIVEN** Place two distinct 32 × 32 atlas entries side by side. Label their centers A `(16, 16)` and B `(48, 16)`. Use default surface settings and a TileSet without a field named `receives_water`.
- **WHEN** Query both centers with `contains_world_point`. Set `receives_water_by_default = false`, refresh coverage, and query again.
- **THEN** Both are covered initially. Both are excluded with the fallback disabled.
- **WHEN** Add a boolean TileSet custom-data field named `receives_water`. Set A to `true` and B to `false` and refresh.
- **THEN** Only A is covered. Clear `receives_water_key`, refresh again, and verify both are excluded by the current fallback.

### Requirement: Retain water on surviving floor

A coverage refresh SHALL preserve water on unchanged floor, clear water from removed floor, and start newly added floor dry even beside wet floor.

#### Scenario: Add and replace tiles beside a wet tile

- **GIVEN** On an untransformed 32 px grid, place one 32 × 32 tile at cell `(0, 0)` and leave cell `(1, 0)` empty. Disable drying and deposit `0.5` at `(16, 16)`.
- **WHEN** Add an eligible tile at `(1, 0)` and call `refresh_coverage()`.
- **THEN** `(16, 16)` stays at `0.5`. The new tile is covered and reads `0.0` at `(48, 16)` and `(33, 16)` just past the shared edge.
- **WHEN** Remove the original tile and refresh, then put it back and refresh again.
- **THEN** `(16, 16)` is uncovered and reads `0.0` immediately after removal. After restoration it is covered again and still reads `0.0`.

### Requirement: Reject unsupported floor coverage

An unsupported tile layout, scene tile, non-boolean eligibility field, or invalid layer transform SHALL make coverage unavailable and produce a configuration error.

#### Scenario: Change the tile layout to isometric

- **GIVEN** Use one eligible 32 × 32 atlas tile in a square, stacked TileSet. Disable drying and deposit `0.5` at its center `(16, 16)`. Duplicate the TileSet before changing it.
- **WHEN** Set `tile_shape` to `TILE_SHAPE_ISOMETRIC` and call `refresh_coverage()`.
- **THEN** Refresh returns `false`, `validation_error()` mentions rectangular stacked tiles, the former wet point reads `0.0`, and a deposit there returns `false`.
- **WHEN** Restore `TILE_SHAPE_SQUARE` and refresh coverage again.
- **THEN** Refresh returns `true`, validation is clear, and the original point is covered and reads `0.0`.

#### Scenario: Use non-boolean water metadata

- **GIVEN** Use one eligible 32 × 32 atlas tile on a stock grid. Leave `receives_water_key` at `receives_water` and verify that the center `(16, 16)` is covered before defining that field.
- **WHEN** Add a TileSet custom-data layer with that name and set its type to Float. Call `refresh_coverage()` and try a `1.0` deposit at the center.
- **THEN** Refresh returns `false`, the error says the field must be boolean, and the deposit returns `false`. The center is uncovered and reads `0.0`.

### Requirement: Bound sparse floor coverage

The built-in grid SHALL allocate covered cells without filling empty gaps and reject coverage that exceeds the configured limit.

#### Scenario: Keep distant floor islands sparse

- **GIVEN** Use a 32 px grid at origin `(0, 0)` and just two 32 × 32 tiles at cells `(0, 0)` and `(1000, -1000)`. Set `maximum_cells = 8` and disable drying and clipping.
- **WHEN** Refresh coverage and deposit `0.5` at the first tile’s center.
- **THEN** Refresh and deposit return `true`. The grid’s `cell_count` is `2`. The first center reads `0.5`, the distant center `(32016, -31984)` reads `0.0`, and the midpoint `(16016, -15984)` is uncovered and reads `0.0`.

#### Scenario: Recover from a coverage limit failure

- **GIVEN** Use two aligned 32 × 32 tiles on a 32 px grid, with no obstacles or drying and `maximum_cells = 8`. Deposit `1.0` at the first center.
- **WHEN** Lower `maximum_cells` to `1` and call `refresh_coverage()`.
- **THEN** Refresh returns `false`, `validation_error()` names `maximum_cells`, and a deposit at the former wet point returns `false`. It reads `0.0`.
- **WHEN** Restore `maximum_cells = 8` and refresh.
- **THEN** Refresh returns `true`, validation clears, and the grid reports two cells whose centers both read `0.0`.

### Requirement: Configure the layer-local sampling grid

The built-in grid SHALL use spacing and origin measured in pixels relative to the assigned layer, and start dry when either changes.

#### Scenario: Change the sampling grid on a wet floor

- **GIVEN** Use one 32 × 32 tile with no obstacles or drying, a 32 px grid, and origin `(0, 0)`. Deposit `0.5` at the world position of layer-local `(12, 12)`.
- **WHEN** Set `sample_spacing = 16` and call `refresh_coverage()`.
- **THEN** The same world point is covered and reads `0.0`. The grid reports four cells.
- **WHEN** Deposit `0.5` again at that point, set `sample_origin = (4, 4)`, and refresh.
- **THEN** The same world point is covered and again reads `0.0`. The shifted grid intersects the tile in nine cells.

### Requirement: Keep steady grid work local and bounded

On prepared coverage, distant floor SHALL add no per-point search work, and repeated deposits and local edits SHALL keep sample allocation bounded for a fixed set of floor shapes.

#### Scenario: Query the same local floor beside a much larger map

- **GIVEN** Prepare an 8 × 8 and a 100 × 100 surface of 32 × 32 tiles with identical grid settings, no obstacles, and drying off. Use `(112, 112)` as the interior probe on both surfaces.
- **WHEN** Read each point dry, deposit `0.4` there, then repeat `saturation_at` on both surfaces with no changes in between.
- **THEN** Both initially read `0.0` and then `0.4` within `0.0001`. A diagnostic trace of a steady read checks the same local cell on both maps. At a grid edge the search may include the neighboring cell, and at a corner it may include up to four cells.

#### Scenario: Repeatedly wet and reclip the same region

- **GIVEN** Use one 32 × 32 tile, a 32 px grid, and no drying. Put a 2 × 32 solid rectangle on physics layer 1 spanning the tile’s height, centered at y = `16`. Alternate its x position between `10` and `22`.
- **WHEN** For 100 cycles move the wall, wait for physics registration, and refresh the world rectangle `(9, 0, 14, 32)` covering both positions. After each refresh deposit `0.5` at `(4, 16)`. Record the grid’s `sample_count`.
- **THEN** The deposit succeeds in both positions. Once both layouts have been exercised, later cycles stay at or below the maximum sample count from the first two cycles.
