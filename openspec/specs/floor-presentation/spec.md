# Floor presentation specification

## Purpose

Specify floor presentation behavior for TileMapFluid surfaces. The [illustrated guide](../../../intents/surfaces/visual-guide.html#floor-presentation) includes diagrams and verification references.

## Requirements

### Requirement: Draw current water on wettable floor

The built-in presenter SHALL draw water only on wet, exposed floor, fade it as saturation falls, and remove it where floor coverage disappears.

#### Scenario: Render water beside a wall while the floor dries

- **GIVEN** Use two adjacent 32 × 32 tiles in a transparent viewport with floor artwork hidden. Put a 2 px solid wall at x = `15` across the first tile and enable clipping. Use a fully opaque white water texture, tint alpha `0.8`, and manual simulation and presentation updates.
- **WHEN** After physics registers the wall, refresh coverage, deposit `1.0` at `(8, 16)`, and refresh the presenter. Capture a rendered frame.
- **THEN** The alpha at `(8, 16)` is about `0.8`. The pixels at `(15, 16)` under the wall and `(24, 16)` on the dry side are transparent.
- **WHEN** Deposit `1.0` at the second center `(48, 16)` and refresh. Then advance `0.5` seconds at a drying time of `1.0` and refresh again. Finally erase the second tile, refresh coverage and presentation, and capture each state.
- **THEN** At `(48, 16)` the overlay has alpha above `0.7` when wet and between `0.3` and `0.5` after drying halfway. The pixel is transparent after removal.

### Requirement: Respect floor transforms and draw order

The default presenter SHALL align water to the tile layer and place its rows in the nearest Y-sorted ancestor when present so hosts can sort water alongside objects above the authored floor.

#### Scenario: Draw wet floor among Y-sorted objects

- **GIVEN** Put a floor at `z_index = -1` under a room with `y_sort_enabled = true`. Put a solid opaque prop in the room at `z_index = 0`, with its Y sort point at y = `48` and artwork covering `(24, 40)`. Leave nearby floor `(8, 40)` exposed. Use 32 px tiles and grid spacing, and the automatically created presenter.
- **WHEN** Capture the dry view. Wet the second floor row at both test points and call `presentation.refresh()`. Capture the wet view.
- **THEN** The water row has a sort anchor at y = `32` and is drawn under the prop and above the floor. The pixel at `(24, 40)` matches the dry view. The exposed pixel at `(8, 40)` changes.

#### Scenario: Transform the tile layer independently of the presenter

- **GIVEN** Use an unobstructed tile at cell `(0, 0)` on a 32 px grid with a zero origin. Wake the presenter with a deposit of `0.75` at the tile center and disable drying.
- **WHEN** Give the tile layer translation `(120, 80)`, rotation `0.2` radians, and scale `(1.4, 0.8)`. Independently rotate the presenter by `0.4` radians and translate it by `(20, 40)`. Call `presentation.refresh()`.
- **THEN** The row at local anchor `(0, 0)` has the layer’s global transform. The overlay stays on the tile around its transformed center and follows the layer’s rotation and scale.

### Requirement: Group rows when Y sorting is disabled

The presenter SHALL keep one drawing band per grid row with its Y sorting enabled, and honor the configured row grouping when Y sorting is disabled.

#### Scenario: Group rows in a single drawing layer

- **GIVEN** Author a presenter that owns its drawing bands directly. Use 32 px grid spacing, zero origin, and tiles in cells `(0, -2)` and `(0, -1)`. Set `appearance.rows_per_batch = 8` and leave the presenter’s `y_sort_enabled` on.
- **WHEN** Refresh and compare the band handles from `band_for_cell` for the two cells.
- **THEN** The handles are distinct, with layer-local Y anchors at `-64` and `-32`.
- **WHEN** Turn off the presenter’s Y sorting and refresh.
- **THEN** The handles now point to one band with local Y anchor `-256`, the start of the eight-row group containing both negative rows.

### Requirement: Change appearance independently of water

An appearance rebuild SHALL apply the configured water artwork and tint while preserving floor wetness and simulation geometry.

#### Scenario: Change the tint of an already wet floor

- **GIVEN** On one 32 × 32 tile with drying off, deposit `0.75` at its center and refresh. Use a white water texture, a blue tint, and a transparent viewport with the floor artwork hidden. Record the center pixel and grid geometry revision.
- **WHEN** Duplicate the presenter’s appearance, change its tint to opaque red, assign it, and call `presentation.rebuild()`.
- **THEN** The water pixel at the center is red, its floor boundary stays aligned, the center still reads `0.75`, and the simulation’s geometry revision is unchanged.

### Requirement: Reuse drawing geometry for water changes

The presenter SHALL reuse drawing meshes for unchanged floor, update wetness without rebuilding those meshes, and replace only affected drawing bands on a regional edit.

#### Scenario: Dry and rewet without rebuilding floor geometry

- **GIVEN** Use one unobstructed tile on a 32 px grid with manual updates. Deposit `0.75` at its center, refresh, and record its band, mesh, `diagnostics().uploads`, and grid geometry revision.
- **WHEN** Advance `1.0` second with a drying time of `1.0` second and refresh.
- **THEN** The center reads `0.0` and the band is hidden. The band, mesh, revision, and upload count stay the same.
- **WHEN** Deposit `0.25` at the same center and refresh.
- **THEN** The center reads `0.25` and the same band and mesh draw the overlay again. The upload count increases by one and the geometry revision stays the same.

#### Scenario: Refresh an edited region beside a distant render band

- **GIVEN** Prepare 32 × 32 tiles at grid cells `(0, 0)` and `(0, 4)` with one drawing band per row and drying off. Wet the distant center `(16, 144)` to `0.5`. Refresh and record both band handles and the distant mesh.
- **WHEN** Add a solid 8 × 8 rectangle centered at `(16, 16)` on the surface’s obstacle mask. Wait for physics to register it, refresh obstacles around `(12, 12, 8, 8)`, and refresh the presenter.
- **THEN** The near band has a different handle and water can no longer be deposited under the obstacle. The distant band and its mesh retain their identities and the distant center still reads `0.5`.
