# Surface setup specification

## Purpose

Specify surface setup behavior for TileMapFluid surfaces. The [illustrated guide](../../../intents/surfaces/visual-guide.html#surface-setup) includes diagrams and verification references.

## Requirements

### Requirement: Set up a surface from a tile layer

A surface SHALL supply a stock simulation and presenter when the host leaves them unset, and use the host’s dedicated simulation and bound presenter when supplied.

#### Scenario: Start with a plain tile layer

- **GIVEN** Place a `TileFluidSurface2D` directly under an enabled rectangular atlas `TileMapLayer` with one 32 × 32 tile at cell `(0, 0)`. Set drying and the obstacle mask to zero. Leave `tile_layer`, the simulation and the presenter unset.
- **WHEN** Add the scene to the tree and allow deferred setup to run.
- **THEN** The surface uses its parent for coordinates and has a `TileFluidGridSimulation` child and a presenter bound to it. The world point at layer-local `(16, 16)` is covered and reads `0.0`.
- **WHEN** Deposit `0.4` there and call `surface.presentation.refresh()`.
- **THEN** The deposit returns `true`, the center reads `0.4` within `0.0001`, and a water overlay appears on the tile.

#### Scenario: Use an authored simulation and presenter

- **GIVEN** Assign a surface an unobstructed 32 × 32 tile layer, its own `TileFluidGridSimulation` child, and an authored `TileFluidSurfacePresentation` whose `surface` points back to it. Disable drying.
- **WHEN** Start the scene, wait for deferred setup, deposit `0.4` at the tile center, and refresh the presenter.
- **THEN** `surface.simulation` and `surface.presentation` refer to the authored nodes. The center reads `0.4` within `0.0001` and exactly one bound presenter draws the overlay.

### Requirement: Keep water local to each surface

Each surface SHALL own its runtime saturation independently of overlapping surfaces and shared authored resources.

#### Scenario: Wet one of two overlapping surfaces

- **GIVEN** Prepare two aligned layers with a 32 × 32 tile at cell `(0, 0)` on each. Use the same TileSet and settings resource, with drying off. Record the tile’s authored modulation color and the settings.
- **WHEN** Deposit `0.4` through surface A at the shared center `(16, 16)`.
- **THEN** A reads `0.4` within `0.0001`, B reads `0.0`, and the shared tile color and settings retain the recorded values.

### Requirement: Use the referenced layer’s coordinates

World-space deposits and queries SHALL use the assigned layer’s transform.

#### Scenario: Query a tile in a transformed layer

- **GIVEN** Place a 32 × 32 tile at cell `(-1, -1)` on a layer translated to `(-200, 90)`, rotated by `0.3` radians and scaled by `(2, 1.5)`. Set the surface’s own local position to `(100, 200)`, disable drying, and use a 32 px grid at origin `(0, 0)`.
- **WHEN** Compute `p = layer.to_global(Vector2(-16, -16))`. Check coverage, deposit `0.5` at p, and read saturation at p.
- **THEN** The coverage check and deposit return `true`, and p reads `0.5` within `0.0001`.

### Requirement: Reject invalid surface dependencies

A surface SHALL report invalid layer, settings, or simulation dependencies, reject deposits, and return zero saturation until the configuration is valid.

#### Scenario: Assign another surface's simulation

- **GIVEN** Prepare two surfaces, A and B, with separate simulation children. Put `1.0` saturation at the shared tile center on B and disable its automatic physics processing.
- **WHEN** Assign B’s simulation to A. Try `A.deposit(center, 1.0)` and read both surfaces.
- **THEN** The deposit returns `false`. A’s validation error names the requirement for its own `TileFluidSurfaceSimulation` child. A reads `0.0` and B retains `1.0`, including after A processes a physics tick.

#### Scenario: Lose the assigned layer or simulation

- **GIVEN** In each of two fresh scenes, use a wet 32 × 32 tile whose surface and assigned layer are siblings, so the surface can outlive the layer. Record the tile’s world center.
- **WHEN** Free the assigned layer in one scene and the simulation child in the other. Call `validation_error()`, `deposit(center, 1.0)`, and `saturation_at(center)` in each.
- **THEN** The error names the missing `TileMapLayer` or `Simulation child`, respectively. Each deposit returns `false` and each saturation query returns `0.0`.

### Requirement: Allow a host to supply a simulation

A surface SHALL pass layer-local geometry and point coordinates to its custom simulation and expose finite saturation in the range zero to one.

#### Scenario: Query floor water through a custom simulation

- **GIVEN** Put a 32 × 32 tile at cell `(0, 0)` and translate the layer by `(100, 40)`. Assign a dedicated custom simulation that records its configured floor polygon, pose, and the arguments to `deposit` and `sample`. Make its deposit return `true`.
- **WHEN** Deposit `0.4` at world point `(116, 56)`, then query it repeatedly while the backend returns `0.7`, `1.2`, `-0.1`, and `NaN`.
- **THEN** The backend sees a polygon from `(0, 0)` to `(32, 32)`, the layer pose, and point `(16, 16)` for both operations. The deposit returns `true` and the public readings are `0.7`, `1.0`, `0.0`, and `0.0`.
