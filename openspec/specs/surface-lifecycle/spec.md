# Surface lifecycle specification

## Purpose

Specify surface lifecycle behavior for TileMapFluid surfaces. The [illustrated guide](../../../intents/surfaces/visual-guide.html#surface-lifecycle) includes diagrams and verification references.

## Requirements

### Requirement: Expose coverage and water updates

The surface SHALL report tile coverage invalidation and forward backend change notifications so a host can observe both coverage edits and water writes.

#### Scenario: Edit a tile and then deposit water

- **GIVEN** Start a grid surface with one 32 × 32 tile at cell `(0, 0)`, cell `(1, 0)` empty, and drying off. Connect listeners to `coverage_changed` and `changed`.
- **WHEN** Add an eligible tile at `(1, 0)`. After the layer reports its edit, query `(48, 16)` without calling `refresh_coverage()` yourself.
- **THEN** The surface reports `coverage_changed`. The query prepares the changed floor on demand and the new center is covered and reads `0.0`. Preparing the grid can also emit `changed`.
- **WHEN** With coverage now prepared, clear the signal counts and deposit `0.4` at `(48, 16)`.
- **THEN** The deposit succeeds, emits one `changed` and no `coverage_changed`, and the new center reads `0.4` within `0.0001`.

### Requirement: Prepare a surface in stages

A staged grid surface SHALL let the host prepare coverage a row at a time and keep automatic drying suspended until preparation finishes.

#### Scenario: Prepare a surface in steps and compare it with immediate setup

- **GIVEN** Instantiate two copies of `wet_surface.tscn` with tiles at `(0, 0)` and `(0, 1)`, grid spacing 32 px and origin `(0, 0)`. Disable drying and clipping. Set `lifecycle.staged = true` on B before adding it to the tree.
- **WHEN** On B, call `advance_initialization()` once to initialize the empty grid. Then call it once for each of the two rows and again to observe completion.
- **THEN** The first call returns `false` and the grid has zero covered cells. The next two calls each add one row and return `false`. The fourth returns `true` and clears staged mode.
- **WHEN** Deposit `0.5` into both centers, `(16, 16)` and `(16, 48)`, on each completed surface.
- **THEN** Both surfaces have two covered grid cells, reject a dose at empty point `(48, 16)`, and accept the covered doses. Their two center readings match at `0.5` and `0.5`.

#### Scenario: Hold automatic drying during preparation

- **GIVEN** Use a staged `wet_surface.tscn` with two separated 32 × 32 tiles at `(0, 0)` and `(0, 2)`, 32 px grid spacing, and `dry_seconds = 1.0`. Enable automatic physics processing. Call `advance_initialization()` twice to initialize the empty grid and prepare row 0.
- **WHEN** Deposit `0.75` at the prepared center `(16, 16)` and let at least three physics ticks complete without advancing preparation.
- **THEN** The prepared center keeps `0.75`. A deposit at the unprepared center `(16, 80)` returns `false`.
- **WHEN** Keep advancing initialization until it returns `true`, then allow one or more completed surface physics ticks without adding water.
- **THEN** The center at `(16, 16)` is below `0.75`. The second center now accepts a new deposit.

#### Scenario: Stage a floor without wiring a lifecycle

- **GIVEN** Place a bare surface under a layer with one 32 × 32 tile. Enable `staged_initialization` and leave `lifecycle` unset.
- **WHEN** Add the layer to the scene and allow deferred setup to run.
- **THEN** The surface connects its own lifecycle and presenter. The grid has zero cells and the presenter waits for manual refreshes.
- **WHEN** Call `surface.lifecycle.advance_initialization()` three times.
- **THEN** The calls return false, false and true. The grid has one cell and automatic presentation resumes.

### Requirement: Batch obstacle requests after physics

The lifecycle SHALL merge queued obstacle bounds into one refresh after physics processes the changes, with an empty request selecting the whole floor.

#### Scenario: Queue several changes to a doorway

- **GIVEN** Use an immediate `wet_surface.tscn` with 32 px tiles at `(0, 0)` and `(0, 8)`, a 32 px grid, and drying off. Wait for startup refreshes, record `coverage_changed` payloads, and wet the first center `(16, 16)` to `0.75`.
- **WHEN** Enable a 32 × 32 solid door collider over the first tile on the surface’s mask. In the same turn, request world regions `Rect2(0, 0, 16, 32)` and `Rect2(16, 0, 16, 32)` through `lifecycle.request_obstacles`.
- **THEN** There is no synchronous refresh. After the next physics frame and the following process-frame callback, one refresh reports `Rect2(0, 0, 32, 32)`, and the door center reads `0.0`.
- **WHEN** Repeat the batch with an empty `Rect2()` request added before it flushes.
- **THEN** There is one refresh with an empty bounds payload, indicating that it covered the whole floor, including the distant tile.

### Requirement: Rebuild or detach a surface cleanly

A lifecycle rebuild SHALL clear water and prepare floor using the current configuration. Detaching SHALL disconnect scene bindings and release owned overlay bands.

#### Scenario: Rebuild a wet surface

- **GIVEN** Use an immediately prepared `wet_surface.tscn` with a 32 × 32 tile at cell `(0, 0)`, no obstacles, and drying off. Deposit `0.75` at its center, refresh the presenter, and record the visible band.
- **WHEN** Call `lifecycle.rebuild()` and refresh presentation after setup.
- **THEN** The center is covered, reads `0.0`, and has no visible overlay. The old wet band is released. A new dose of `0.25` at the center succeeds and produces `0.25`.

#### Scenario: Remove and reattach the surface

- **GIVEN** Use an immediate surface with a lifecycle child and an owned presenter whose water bands are parented to a Y-sorted room. Keep the assigned tile layer in the room during the test. Wet its first tile at `(16, 16)`, refresh, record the band, and connect a `coverage_changed` listener.
- **WHEN** After startup settles, request a regional obstacle refresh and remove the surface subtree before the next physics frame. Emit a layer change while it is detached and wait through physics and process frames.
- **THEN** The recorded band disappears, the pending refresh produces no notification, and the layer change produces no notification while detached.
- **WHEN** Reattach the same subtree, let startup notifications settle, clear the listener’s record, and emit `tile_layer.changed` once.
- **THEN** The listener records one `coverage_changed` for that layer notification.
