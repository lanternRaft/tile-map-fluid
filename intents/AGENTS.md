# Intent guidance

Intents document what TileMapFluid promises to do. They describe observable
behavior for players, scene authors, and host code through concrete scenarios.
Each scenario illustrates a requirement and points to the implementation and
related tests. A family groups related capabilities, as in the
[Surface guide](surfaces/visual-guide.html).

## When to update Intents

- For a new feature, add a scenario under the capability that owns the behavior.
  Use an existing family when it fits. Add a family guide if the feature
  introduces a distinct area of behavior.
- When behavior changes, update the affected scenarios in the same change.
  Search for the affected capability, requirement IDs, and implementation paths
  to find scenarios in other capabilities that also depend on the behavior.
- For a behavior-preserving refactor, keep the requirement and scenario wording
  and update any implementation or test paths that moved.
- Record intended behavior awaiting implementation in the capability's
  `.gaps.md` file. Update the guide when that behavior ships.

## How to write a scenario

1. Follow the [scenario format](writing_intents.md) and use terms from the
   [glossary](glossary.md). Keep existing requirement IDs stable. Reuse an ID
   when another scenario illustrates the same requirement.
2. Give the requirement a short title and one sentence that states the behavior.
   Give the scenario a concrete **GIVEN** setup, a **WHEN** action or event, and
   a **THEN** result someone can observe. Be specific about relevant settings,
   units, and outcomes, such as a saturation reading, a signal, or a visible change.
3. Add a diagram that illustrates the scenario. Use the
   [floor drying scenario](surfaces/scenarios/floor-drying/a-fully-saturated-floor-tile-dries.html)
   as an example of how the steps, diagram, and mapping fit together.
4. Fill in the collapsible TOML mapping with repository-relative paths to the
   implementation and any existing related tests. A test can cover part of a
   scenario. Use `tests = []` when there is no related test.
5. When adding or moving a scenario, update its family guide's iframe, anchor,
   and counts as needed. Check that the guide and standalone scenario link back
   to each other and that the TOML paths resolve.
