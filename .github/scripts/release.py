#!/usr/bin/env python3
"""Version and changelog plumbing for the release workflows.

Two subcommands, both run from the repository root:

  bump   Raise `version:` in pubspec.yaml and roll CHANGELOG.md's
         `## [Unreleased]` section into a dated `## [X.Y.Z]` section.
  notes  Print the CHANGELOG.md section for a version (GitHub Release body).

The pubspec version is `X.Y.Z+N`. X.Y.Z is the user-facing name; N is the
Android versionCode / iOS build number, which stores require to strictly
increase, so every bump adds one to it regardless of which part of X.Y.Z moved.

Standard library only, so the workflows need no `pip install`.
"""

from __future__ import annotations

import argparse
import datetime as dt
import os
import re
import sys
from pathlib import Path

PUBSPEC = Path("pubspec.yaml")
CHANGELOG = Path("CHANGELOG.md")

PUBSPEC_VERSION = re.compile(
    r"^version:[ \t]*(\d+)\.(\d+)\.(\d+)\+(\d+)[ \t]*$", re.MULTILINE
)
SEMVER = re.compile(r"^(\d+)\.(\d+)\.(\d+)$")
UNRELEASED = re.compile(r"^## \[Unreleased\][ \t]*\n", re.MULTILINE)
ANY_SECTION = re.compile(r"^## ", re.MULTILINE)
HISTORY_HEADER = re.compile(r"^\| *Version *\| *Release Date *\| *Status *\|\n\|[-| :]+\|\n", re.MULTILINE)


class ReleaseError(Exception):
    pass


def read_pubspec_version(text: str) -> tuple[tuple[int, int, int], int]:
    match = PUBSPEC_VERSION.search(text)
    if not match:
        raise ReleaseError("pubspec.yaml has no `version: X.Y.Z+N` line.")
    major, minor, patch, build = (int(g) for g in match.groups())
    return (major, minor, patch), build


def next_version(current: tuple[int, int, int], bump: str, explicit: str) -> tuple[int, int, int]:
    if explicit:
        match = SEMVER.match(explicit.strip().removeprefix("v"))
        if not match:
            raise ReleaseError(f"version must look like 1.2.3, got {explicit!r}.")
        target = tuple(int(g) for g in match.groups())
        if target <= current:
            raise ReleaseError(
                f"version {fmt(target)} is not newer than the current {fmt(current)}."
            )
        return target  # type: ignore[return-value]
    major, minor, patch = current
    if bump == "major":
        return (major + 1, 0, 0)
    if bump == "minor":
        return (major, minor + 1, 0)
    if bump == "patch":
        return (major, minor, patch + 1)
    raise ReleaseError(f"bump must be patch, minor or major, got {bump!r}.")


def fmt(version: tuple[int, int, int]) -> str:
    return ".".join(str(part) for part in version)


def unreleased_bounds(text: str) -> tuple[int, int]:
    """Start and end offsets of the [Unreleased] section body."""
    heading = UNRELEASED.search(text)
    if not heading:
        raise ReleaseError(
            "CHANGELOG.md has no `## [Unreleased]` heading. Add one above the "
            "latest release and list the changes under it."
        )
    following = ANY_SECTION.search(text, heading.end())
    return heading.end(), following.start() if following else len(text)


def roll_changelog(text: str, version: str, date: str, allow_empty: bool) -> str:
    if re.search(rf"^## \[{re.escape(version)}\]", text, re.MULTILINE):
        raise ReleaseError(f"CHANGELOG.md already has a section for {version}.")

    start, end = unreleased_bounds(text)
    body = text[start:end].strip()
    # A trailing `---` rule separates sections; it isn't content.
    if body.strip("-").strip() == "":
        if not allow_empty:
            raise ReleaseError(
                "The [Unreleased] section of CHANGELOG.md is empty. List the "
                "changes in this release there, or re-run with "
                "allow_empty_changelog to release without notes."
            )
        body = "_No user-facing changes._\n\n---"

    rolled = (
        f"\n## [{version}] - {date}\n\n{body}\n\n"
    )
    text = text[:start] + rolled + text[end:]

    # Keep the "Version History" table, if there is one, in step.
    header = HISTORY_HEADER.search(text)
    if header:
        table_end = text.find("\n\n", header.end())
        table_end = len(text) if table_end == -1 else table_end
        rows = text[header.end():table_end].replace("✅ Current", "✅ Stable")
        new_row = f"| {version:<7} | {date:<12} | ✅ Current |\n"
        text = text[:header.end()] + new_row + rows + text[table_end:]
    return text


def changelog_section(text: str, version: str) -> str:
    heading = re.search(rf"^## \[{re.escape(version)}\][^\n]*\n", text, re.MULTILINE)
    if not heading:
        raise ReleaseError(f"CHANGELOG.md has no `## [{version}]` section.")
    following = ANY_SECTION.search(text, heading.end())
    body = text[heading.end():following.start() if following else len(text)]
    body = body.strip()
    if body.endswith("---"):
        body = body[:-3].rstrip()
    return body + "\n"


def write_output(**values: str) -> None:
    path = os.environ.get("GITHUB_OUTPUT")
    if not path:
        return
    with open(path, "a", encoding="utf-8") as out:
        for key, value in values.items():
            out.write(f"{key}={value}\n")


def cmd_bump(args: argparse.Namespace) -> None:
    pubspec = PUBSPEC.read_text(encoding="utf-8")
    changelog = CHANGELOG.read_text(encoding="utf-8")

    current, build = read_pubspec_version(pubspec)
    target = fmt(next_version(current, args.bump, args.version))
    new_build = build + 1
    date = args.date or dt.date.today().isoformat()

    new_pubspec = PUBSPEC_VERSION.sub(f"version: {target}+{new_build}", pubspec, count=1)
    new_changelog = roll_changelog(changelog, target, date, args.allow_empty)

    if not args.dry_run:
        # Always LF, whatever the platform default.
        PUBSPEC.write_text(new_pubspec, encoding="utf-8", newline="\n")
        CHANGELOG.write_text(new_changelog, encoding="utf-8", newline="\n")

    verb = "Would bump" if args.dry_run else "Bumped"
    print(f"{verb} {fmt(current)}+{build} -> {target}+{new_build} ({date})")
    write_output(version=target, build=str(new_build), previous=fmt(current))


def cmd_notes(args: argparse.Namespace) -> None:
    version = args.version.removeprefix("v")
    if not version:
        version = fmt(read_pubspec_version(PUBSPEC.read_text(encoding="utf-8"))[0])
    section = changelog_section(CHANGELOG.read_text(encoding="utf-8"), version)
    sys.stdout.buffer.write(section.encode("utf-8"))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)

    bump = sub.add_parser("bump", help="bump pubspec version and roll the changelog")
    bump.add_argument("--bump", default="patch", choices=["patch", "minor", "major"])
    bump.add_argument("--version", default="", help="exact X.Y.Z; overrides --bump")
    bump.add_argument("--date", default="", help="release date, YYYY-MM-DD (default: today)")
    bump.add_argument("--allow-empty", action="store_true", help="release with an empty [Unreleased]")
    bump.add_argument("--dry-run", action="store_true", help="validate only; write nothing")
    bump.set_defaults(func=cmd_bump)

    notes = sub.add_parser("notes", help="print the changelog section for a version")
    notes.add_argument("--version", default="", help="X.Y.Z (default: the pubspec version)")
    notes.set_defaults(func=cmd_notes)

    args = parser.parse_args()
    try:
        args.func(args)
    except ReleaseError as error:
        print(f"::error::{error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
