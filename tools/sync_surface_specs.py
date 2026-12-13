#!/usr/bin/env python3
"""Export editable surface scenarios to OpenSpec Markdown with Python 3.11+."""

import argparse
from collections import defaultdict
from html.parser import HTMLParser
from pathlib import Path
import re
import tomllib


ROOT = Path(__file__).resolve().parents[1]
GUIDE = ROOT / "intents/surfaces/visual-guide.html"
SPECS = ROOT / "openspec/specs"
STEP = re.compile(r"^(GIVEN|WHEN|THEN|AND)\s+(.+)$")


class IntentPage(HTMLParser):
    """Read the guide's frames or the documented fields of one standalone scenario."""

    def __init__(self, path):
        super().__init__()
        self.frames = []
        self.fields = defaultdict(list)
        self.section = ""
        self.capture = None
        self.parts = []
        self.feed(path.read_text(encoding="utf-8"))
        self.close()

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        classes = attrs.get("class", "").split()
        if tag == "section" and "capability" in classes:
            self.section = attrs["id"]
        if tag == "iframe":
            self.frames.append((self.section, attrs["src"], attrs["title"], attrs["data-requirement"]))

        if self.capture is not None:
            if tag == "code" and self.capture != "pre":
                self.parts.append("`")
        elif tag in {"h1", "li", "pre"} or (tag == "p" and "requirement" in classes):
            self.capture = tag
            self.parts = []

    def handle_data(self, data):
        if self.capture is not None:
            self.parts.append(data)

    def handle_endtag(self, tag):
        if tag == "code" and self.capture is not None and self.capture != "pre":
            self.parts.append("`")
        if tag == self.capture:
            value = "".join(self.parts)
            self.fields[tag].append(value.strip() if tag == "pre" else " ".join(value.split()))
            self.capture = None


def read_scenario(path, expected_title, requirement_id):
    page = IntentPage(path)
    title, = page.fields["h1"]
    requirement, = page.fields["p"]
    mapping, = page.fields["pre"]
    entry, = tomllib.loads(mapping)["scenarios"]
    if (title, entry["title"], entry["requirement"]) != (expected_title, title, requirement_id):
        raise ValueError(f"{path}: guide, scenario, and TOML disagree")

    name, separator, statement = requirement.partition(". ")
    if not separator or len(name) >= 50 or " SHALL " not in statement:
        raise ValueError(f"{path}: expected a short requirement name followed by a SHALL statement")

    for source in entry["implementation"] + entry["tests"]:
        if not (ROOT / source).is_file():
            raise ValueError(f"{path}: missing mapped file {source}")

    steps = []
    for item in page.fields["li"]:
        match = STEP.fullmatch(item)
        if match:
            steps.append(match.groups())
    if not {"GIVEN", "WHEN", "THEN"}.issubset(keyword for keyword, _ in steps):
        raise ValueError(f"{path}: expected GIVEN, WHEN, and THEN steps")
    return name, statement, steps


def export_specs():
    capabilities = defaultdict(dict)
    seen = set()
    for section, source, title, requirement_id in IntentPage(GUIDE).frames:
        path = GUIDE.parent / source
        if path in seen or path.parent.name != section:
            raise ValueError(f"{path}: each scenario must be embedded once in its capability")
        seen.add(path)
        name, statement, steps = read_scenario(path, title, requirement_id)
        prior_id, prior_statement, scenarios = capabilities[section].setdefault(
            name, (requirement_id, statement, {})
        )
        if (prior_id, prior_statement) != (requirement_id, statement) or title in scenarios:
            raise ValueError(f"{path}: conflicting requirement or duplicate scenario")
        scenarios[title] = steps

    if seen != set(GUIDE.parent.glob("scenarios/*/*.html")):
        raise ValueError("The guide must embed every surface scenario")

    for section, requirements in capabilities.items():
        capability = section.replace("-", " ").capitalize()
        guide = f"../../../intents/surfaces/visual-guide.html#{section}"
        lines = [
            f"# {capability} specification",
            "",
            "## Purpose",
            "",
            f"Specify {capability.lower()} behavior for TileMapFluid surfaces. "
            f"The [illustrated guide]({guide}) includes diagrams and verification references.",
            "",
            "## Requirements",
        ]
        for name, (_, statement, scenarios) in requirements.items():
            lines.extend(["", f"### Requirement: {name}", "", statement])
            for title, steps in scenarios.items():
                lines.extend(["", f"#### Scenario: {title}", ""])
                lines.extend(f"- **{keyword}** {step}" for keyword, step in steps)
        yield SPECS / section / "spec.md", "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="check the committed copies for drift")
    args = parser.parse_args()
    try:
        specs = list(export_specs())
    except (OSError, KeyError, ValueError) as error:
        parser.exit(1, f"{error}\n")
    stale = []
    for path, contents in specs:
        if args.check:
            if not path.exists() or path.read_text(encoding="utf-8") != contents:
                stale.append(str(path.relative_to(ROOT)))
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(contents, encoding="utf-8")
    if stale:
        parser.exit(1, "Run python3 tools/sync_surface_specs.py to update:\n" + "\n".join(stale) + "\n")
    print(f"{'Checked' if args.check else 'Wrote'} {len(specs)} OpenSpec specs.")


if __name__ == "__main__":
    main()
