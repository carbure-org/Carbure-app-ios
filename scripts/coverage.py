#!/usr/bin/env python3
"""Test coverage of the logic of the app, from the result bundle of `xcodebuild test`.

Same scope as the Android app: view models, data, network, services and models. Left out:
the SwiftUI views (run by the app, not by the unit tests), the entry point of the app and
the wrappers of the platform (Face ID, UIKit navigation, logger).

    scripts/coverage.py TestResults.xcresult [--minimum 90] [--badge badges/coverage.json]

Prints a Markdown report; with --minimum, fails under that percentage of the lines.
"""

import argparse
import json
import subprocess
import sys

APP_TARGET = "carbure.app"
# Top folders of the sources of the app, found whatever the folder of the clone
TOP_FOLDERS = ("App", "Core", "Features", "Shared", "Resources")

# SwiftUI screens and components, entry point of the app
EXCLUDED_FOLDERS = ("App/",)
EXCLUDED_PARTS = ("/Views/",)
# Components of Shared/Components that are logic, not views
LOGIC_COMPONENTS = ("AmountFormatter.swift", "CategoryIcon.swift")
COMPONENTS = "Shared/Components/"
# Wrappers of the platform: LocalAuthentication, UIKit, OSLog
PLATFORM_FILES = (
    "Core/Services/BiometricAuthService.swift",
    "Shared/Extensions/UINavigationController+SwipeBack.swift",
    "Shared/Extensions/Logger.swift",
)

BADGE_COLORS = ((90, "brightgreen"), (80, "green"), (70, "yellowgreen"), (60, "yellow"), (0, "orange"))


def relative_path(path):
    """Path of a source file from the folder of the app, e.g. `Core/Data/ServerCurrency.swift`."""
    parts = path.split("/")
    for index in range(len(parts) - 1):
        if parts[index] == "carbure" and parts[index + 1] in TOP_FOLDERS:
            return "/".join(parts[index + 1:])
    return path


def is_logic(path):
    if path.startswith(EXCLUDED_FOLDERS) or any(part in path for part in EXCLUDED_PARTS):
        return False
    if path.startswith(COMPONENTS):
        return path.endswith(LOGIC_COMPONENTS)
    return path not in PLATFORM_FILES


def logic_files(result_bundle):
    report = json.loads(subprocess.check_output(
        ["xcrun", "xccov", "view", "--report", "--json", result_bundle]))
    app = next(target for target in report["targets"] if target["name"] == APP_TARGET)
    files = []
    for source in app["files"]:
        path = relative_path(source["path"])
        if source["executableLines"] and is_logic(path):
            files.append((path, source["coveredLines"], source["executableLines"]))
    return files


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("result_bundle")
    parser.add_argument("--minimum", type=float, help="fail under this percentage of the lines")
    parser.add_argument("--badge", help="write the shields.io endpoint JSON of the badge there")
    args = parser.parse_args()

    files = logic_files(args.result_bundle)
    covered = sum(covered for _, covered, _ in files)
    lines = sum(lines for _, _, lines in files)
    percent = 100 * covered / lines if lines else 0

    print(f"### Coverage of the logic: {percent:.1f} %\n")
    print(f"{covered} of {lines} lines, views and platform wrappers left out "
          "([scripts/coverage.py](scripts/coverage.py)).\n")
    print("| File | Coverage | Lines not covered |\n|---|---|---|")
    for path, file_covered, file_lines in sorted(files, key=lambda f: f[1] - f[2])[:15]:
        if file_covered < file_lines:
            print(f"| `{path}` | {100 * file_covered / file_lines:.0f} % | {file_lines - file_covered} |")

    if args.badge:
        color = next(color for floor, color in BADGE_COLORS if percent >= floor)
        with open(args.badge, "w") as badge:
            json.dump({"schemaVersion": 1, "label": "coverage", "message": f"{percent:.0f}%", "color": color}, badge)

    if args.minimum is not None and percent < args.minimum:
        print(f"\n❌ Under the minimum of {args.minimum:.0f} %")
        print(f"::error title=Coverage::{percent:.1f} % of the logic is covered, under {args.minimum:.0f} %",
              file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
