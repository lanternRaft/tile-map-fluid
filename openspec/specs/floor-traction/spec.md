# Floor traction specification

## Purpose

Specify floor traction behavior for TileMapFluid surfaces. The [illustrated guide](../../../intents/surfaces/visual-guide.html#floor-traction) includes diagrams and verification references.

## Requirements

### Requirement: Blend damping with floor saturation

An enabled surface SHALL blend linearly between a dry multiplier of one and the configured fully wet multiplier, and return one when traction is disabled.

#### Scenario: Read damping for dry, half-wet, and fully wet contacts

- **GIVEN** Enable surface traction and set `wet_drag_multiplier = 0.2`.
- **WHEN** Call `traction_multiplier` with `0.0`, `0.5`, `1.0`, and `NaN`.
- **THEN** The results are `1.0`, `0.6`, `0.2`, and `1.0` respectively, within `0.0001`.
- **WHEN** Disable traction and repeat the calls.
- **THEN** All results are `1.0`.

### Requirement: Restore the body’s dry damping

An opted-in rigid body SHALL apply the floor multiplier to linear damping and optionally angular damping, and restore its latest dry damping when wet contact ends.

#### Scenario: Enter wet contact and then lift the body

- **GIVEN** Use a frozen rigid body with `linear_damp = 8.0` and `angular_damp = 4.0`. Assign it as a wettable node’s `traction_body` and set the wettable’s contact to a floor point at saturation `1.0`. Enable surface traction with `wet_drag_multiplier = 0.1` and disable drying.
- **WHEN** Advance the wettable by `0.1` seconds with `traction_affects_rotation = false`.
- **THEN** The body’s linear damping reads `0.8` and angular damping reads `4.0`.
- **WHEN** Enable rotation response and repeat the update. Then set `body.linear_damp = 12.0` and update again while it is grounded.
- **THEN** Angular damping becomes `0.4`. Linear damping becomes `1.2` after the edit while grounded.
- **WHEN** Set `contact_enabled = false` and update once more.
- **THEN** The body uses `12.0` linear and `4.0` angular damping.

### Requirement: Let objects absorb without draining floor

A grounded wettable object SHALL absorb toward the floor’s saturation at its configured rate while the floor keeps its own water.

#### Scenario: Absorb water from fully saturated floor

- **GIVEN** Saturate the tiled floor to `1.0` at `(16, 16)` and disable floor drying. Place a dry `TileFluidWettable2D` with an enabled ground contact marker at that point and assign the surface. Set its `ground_absorption = 1.0` and `dry_seconds = 0`.
- **WHEN** Call the wettable’s `advance(0.5)` once, with no direct water or automatic updates.
- **THEN** The wettable’s `surface_saturation` is `1.0`, its own saturation is `0.5`, and the floor still reads `1.0` at the marker.
