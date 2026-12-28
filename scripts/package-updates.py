#!/usr/bin/env python3
"""Tells when a Swift package the app is built from has a newer release than the one the project pins. Dependabot's
`swift` ecosystem needs a Package.swift the project does not have, so nothing else watches the thirty packages that
Amplify brings in (the code that holds the tokens and speaks TLS to the pool). Run by the monthly workflow
`.github/workflows/package-updates.yml` as `python3 -I scripts/package-updates.py`; exits 1 with one line per
package that is behind or could not be judged.

It reads `Package.resolved` and asks each package's repository for its tags (`git ls-remote`, no token, no API). A
release is a tag that is a plain semantic version, `1.2.3` or `v1.2.3`: a pre-release (`2.0.0-beta.1`), build
metadata (`1.2.3+4`) and every other name are not releases, as the package resolver does not take them either.

A package is BEHIND, and the run fails, when a newer release of the major version it is pinned at exists: that is
what Xcode's "Update to Latest Package Versions" can take. Two things are reported without failing, because no
update of this project can change them: a newer MAJOR version (a migration, a decision), and a package another
package pins to one exact version (`HELD`), which moves only when its holder does; the holders are watched.

The judgements are functions over data (the resolved file's text, a listing's text, versions) so the tests hand them
fixtures; only `listing` touches the network. Nothing is written."""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RESOLVED = ROOT / "lily.xcodeproj" / "project.xcworkspace" / "xcshareddata" / "swiftpm" / "Package.resolved"
# A release tag: three numbers, an optional `v`, nothing after them.
RELEASE = re.compile(r"v?([0-9]+)\.([0-9]+)\.([0-9]+)")
TAG_REF = "refs/tags/"
# Only this scheme is handed to git: a location is data from a file, and git reads other forms as commands to run.
SCHEME = "https://"
# How long one repository may take to list its tags.
LISTING_SECONDS = 60
# How much of git's own complaint is shown.
COMPLAINT_LENGTH = 200
# What keeps the caller's git configuration out of a listing: no prompt, no system or user file (a stored
# credential, a header a checkout left behind, a rewritten address).
GIT_ENVIRONMENT = {"GIT_TERMINAL_PROMPT": "0", "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_GLOBAL": os.devnull}
# Packages another package pins to one exact version, by identity, with that holder: a newer release of one cannot
# be taken until the holder names it. amplify-swift's manifest pins aws-sdk-swift and SQLite.swift (`exact:`),
# aws-sdk-swift's pins smithy-swift, and SQLite.swift's pins swift-toolchain-sqlite. A package that stays behind
# after an update belongs here, with its holder.
HELD = {
    "aws-sdk-swift": "amplify-swift",
    "sqlite.swift": "amplify-swift",
    "smithy-swift": "aws-sdk-swift",
    "swift-toolchain-sqlite": "sqlite.swift",
}


class ListingError(Exception):
    """A repository whose tags could not be listed, with why."""


def pins(resolved_text):
    """The resolved file's packages as (identity, location, version); the version is None for a pin on a branch or
    a bare revision, which has no release to compare."""
    resolved = json.loads(resolved_text)
    return [(pin["identity"], pin["location"], pin.get("state", {}).get("version")) for pin in resolved["pins"]]


def release(name):
    """A tag's name as (major, minor, patch), or None when it is not a release."""
    match = RELEASE.fullmatch(name)
    return tuple(int(part) for part in match.groups()) if match else None


def releases(listing_text):
    """The releases among the lines of `git ls-remote --tags --refs`, each `<sha>\\trefs/tags/<name>`."""
    found = set()
    for line in listing_text.splitlines():
        _, _, ref = line.partition("\t")
        if ref.startswith(TAG_REF):
            version = release(ref[len(TAG_REF):])
            if version:
                found.add(version)
    return found


def dotted(version):
    return ".".join(str(part) for part in version)


def plain(text):
    """Text from outside (git's complaint, which can quote the server) as one harmless line: printable ASCII only,
    cut short, and no two colons together, which a workflow's log reads as a command."""
    line = "".join(character if " " <= character <= "~" else " " for character in text)
    return " ".join(re.sub(r":(?=:)", ": ", line).split())[:COMPLAINT_LENGTH]


def judgement(identity, pinned, found, held):
    """What to say of one package: (fails, line), or None when it is at the newest release. `pinned` is the
    resolved file's version text, `found` the repository's releases."""
    current = release(pinned or "")
    if current is None:
        return True, f"{identity}: pinned at {pinned or 'no version'}, which is not a release and cannot be compared"
    if not found:
        return True, f"{identity}: its repository lists no release tag"
    same_major = max((version for version in found if version[0] == current[0]), default=current)
    newest = max(found)
    notes = []
    if newest[0] > current[0]:
        notes.append(f"a new major version {dotted(newest)} exists (a migration, not an update)")
    if same_major <= current:
        return (False, f"{identity} {dotted(current)}: {notes[0]}") if notes else None
    if identity in held:
        notes.insert(0, f"{dotted(same_major)} exists, held at this version by {held[identity]}")
        return False, f"{identity} {dotted(current)}: " + "; ".join(notes)
    notes.insert(0, f"BEHIND, {dotted(same_major)} is out")
    return True, f"{identity} {dotted(current)}: " + "; ".join(notes)


def held_problems(held, identities):
    """A held package, or its holder, that the project no longer resolves: the entry excuses nothing any more."""
    problems = []
    for package, holder in held.items():
        for name in (package, holder):
            if name not in identities:
                problems.append(f"HELD names {name}, which Package.resolved does not hold; remove the entry")
    return sorted(set(problems))


def listing(location):
    """The repository's tags as git prints them, or raises ListingError with what went wrong. The repositories are
    public: git is asked from outside any repository with no configuration but its own defaults, so a private one
    fails rather than waits for a password or is sent a token."""
    if not location.startswith(SCHEME):
        raise ListingError(f"its location is not an {SCHEME} address")
    command = ["git", "-c", "credential.helper=", "ls-remote", "--tags", "--refs", "--", location]
    try:
        result = subprocess.run(command, capture_output=True, text=True, timeout=LISTING_SECONDS, check=False,
                                cwd=os.path.abspath(os.sep), env={**os.environ, **GIT_ENVIRONMENT})
    except (OSError, subprocess.TimeoutExpired) as error:
        raise ListingError(f"its tags could not be listed ({type(error).__name__})") from error
    if result.returncode != 0:
        raise ListingError(f"its tags could not be listed (git exit {result.returncode}: {plain(result.stderr)})")
    return result.stdout


def report(resolved_text, held, list_tags):
    """(failures, notes) for the whole file; `list_tags` is `listing`, or a test's stand-in."""
    packages = pins(resolved_text)
    failures = held_problems(held, {identity for identity, _, _ in packages})
    notes = []
    for identity, location, pinned in packages:
        try:
            found = releases(list_tags(location))
        except ListingError as error:
            failures.append(f"{identity}: {error}")
            continue
        verdict = judgement(identity, pinned, found, held)
        if verdict:
            (failures if verdict[0] else notes).append(verdict[1])
    return failures, notes


def main():
    failures, notes = report(RESOLVED.read_text(), HELD, listing)
    for line in notes:
        print(f"note: {line}")
    for line in failures:
        print(line)
    if failures:
        print(f"{len(failures)} to look at. Update the packages in Xcode (File > Packages > Update to Latest Package "
              "Versions), build, run the tests and commit Package.resolved; docs/notes/build-test-and-simulator.md "
              "says the rest.")
        return 1
    print("Every package is at the newest release it can take.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
