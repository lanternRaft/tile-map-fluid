# Writing Intents

Describe the behavior someone can observe and the conditions that make it happen. Use plain English and define shared terms in the [glossary](glossary.md).

## Files

- `intents/<family>/visual-guide.html` introduces the capabilities and embeds their scenarios.
- `intents/<family>/scenarios/<capability>/<scenario>.html` contains one requirement, one scenario, its diagram, and its TOML mapping.
- `intents/<family>/<capability>.gaps.md` can record intents awaiting implementation.

## Scenario structure

Give the requirement a stable ID, a short title, and one sentence describing the behavior. Give the scenario a title that names the situation or result.

- **GIVEN** describes the starting conditions.
- **WHEN** names the action or event.
- **THEN** states an observable result.

Put the diagram after the steps. End with a collapsible **Implementation and tests (TOML)** section. Its `[[scenarios]]` entry contains the requirement ID, scenario title, implementation paths, and related test paths, all relative to the repository root where applicable.
