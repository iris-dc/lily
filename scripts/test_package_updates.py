#!/usr/bin/env python3
"""The package watcher's own tests over fixtures, run by ./scripts/ci.sh lint as
`python3 -I scripts/test_package_updates.py`: what counts as a release, when a package is behind, and what is said
without failing. Every fixture is a literal; nothing is read from disk and nothing is asked of the network (the
listing is a stand-in). The watcher's file name has a hyphen and isolated mode adds no script directory to sys.path,
so it is loaded from its path rather than imported."""
import importlib.util
import json
import sys
import unittest
from pathlib import Path

# Loading by path would compile the watcher into scripts/__pycache__ whatever flags the caller passes.
sys.dont_write_bytecode = True
SPEC = importlib.util.spec_from_file_location("package_updates",
                                              Path(__file__).resolve().with_name("package-updates.py"))
package_updates = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(package_updates)

SHA = "0123456789abcdef0123456789abcdef01234567"


def listing(*tags):
    """`git ls-remote --tags --refs` as it prints: one `<sha>\\trefs/tags/<name>` line a tag."""
    return "".join(f"{SHA}\trefs/tags/{tag}\n" for tag in tags)


def resolved(*packages):
    """A Package.resolved of (identity, version) pairs; a version of None is a pin on a branch."""
    pins = [{"identity": identity, "kind": "remoteSourceControl", "location": f"https://example.com/{identity}",
             "state": {"revision": SHA, "version": version} if version else {"revision": SHA, "branch": "main"}}
            for identity, version in packages]
    return json.dumps({"originHash": "x", "pins": pins, "version": 3})


class ReleaseTests(unittest.TestCase):
    def test_a_plain_version_is_a_release_with_or_without_the_v(self):
        self.assertEqual(package_updates.release("1.2.3"), (1, 2, 3))
        self.assertEqual(package_updates.release("v10.0.12"), (10, 0, 12))

    def test_a_pre_release_build_metadata_and_other_names_are_not_releases(self):
        for name in ["2.0.0-beta.1", "2.0.0-rc1", "v3.0.0-alpha", "1.2.3+build.4", "1.2", "1", "release-1.2.3",
                     "1.2.3.4", "nightly", "swift-6.0-RELEASE", "", "1.2.3\n", " 1.2.3"]:
            self.assertIsNone(package_updates.release(name), name)

    def test_versions_compare_by_number_not_by_text(self):
        found = package_updates.releases(listing("1.9.0", "1.10.0", "1.2.30"))
        self.assertEqual(max(found), (1, 10, 0))

    def test_a_listing_keeps_the_releases_and_drops_everything_else(self):
        text = listing("1.0.0", "v1.1.0", "2.0.0-beta.1", "weekly") + f"{SHA}\trefs/heads/1.5.0\n" + "garbage\n"
        self.assertEqual(package_updates.releases(text), {(1, 0, 0), (1, 1, 0)})
        self.assertEqual(package_updates.releases(""), set())


class JudgementTests(unittest.TestCase):
    def judge(self, pinned, *tags, held=None):
        return package_updates.judgement("pkg", pinned, package_updates.releases(listing(*tags)), held or {})

    def test_the_newest_release_is_said_nothing_of(self):
        self.assertIsNone(self.judge("1.4.0", "1.3.0", "1.4.0"))
        self.assertIsNone(self.judge("1.4.0", "1.3.0"), "a pin ahead of the tags is not behind")

    def test_a_newer_release_of_the_same_major_fails(self):
        fails, line = self.judge("1.4.0", "1.4.0", "1.4.1", "1.5.0")
        self.assertTrue(fails)
        self.assertEqual(line, "pkg 1.4.0: BEHIND, 1.5.0 is out")

    def test_a_pre_release_newer_than_the_pin_fails_nothing(self):
        self.assertIsNone(self.judge("1.4.0", "1.4.0", "1.5.0-beta.1", "2.0.0-rc.1"))

    def test_a_new_major_alone_is_a_note(self):
        fails, line = self.judge("1.4.0", "1.4.0", "2.0.0", "2.1.0")
        self.assertFalse(fails)
        self.assertEqual(line, "pkg 1.4.0: a new major version 2.1.0 exists (a migration, not an update)")

    def test_behind_and_a_new_major_fails_and_says_both(self):
        fails, line = self.judge("1.4.0", "1.4.2", "2.0.0")
        self.assertTrue(fails)
        self.assertIn("BEHIND, 1.4.2 is out", line)
        self.assertIn("a new major version 2.0.0 exists", line)

    def test_a_held_package_is_a_note_that_names_its_holder(self):
        fails, line = self.judge("1.4.0", "1.4.0", "1.4.9", held={"pkg": "holder"})
        self.assertFalse(fails)
        self.assertEqual(line, "pkg 1.4.0: 1.4.9 exists, held at this version by holder")

    def test_a_major_of_zero_is_one_major_like_any_other(self):
        fails, line = self.judge("0.64.1", "0.64.1", "0.70.0")
        self.assertTrue(fails)
        self.assertIn("0.70.0 is out", line)

    def test_a_pin_that_is_no_release_cannot_be_judged_and_fails(self):
        for pinned in [None, "1.0.0-beta.2", "main"]:
            fails, line = self.judge(pinned, "1.0.0")
            self.assertTrue(fails, pinned)
            self.assertIn("cannot be compared", line)

    def test_a_repository_without_a_release_tag_fails(self):
        fails, line = self.judge("1.0.0", "nightly")
        self.assertTrue(fails)
        self.assertIn("lists no release tag", line)


class ReportTests(unittest.TestCase):
    TAGS = {"https://example.com/current": listing("1.0.0"),
            "https://example.com/behind": listing("1.0.0", "1.0.1"),
            "https://example.com/held": listing("3.0.0", "3.1.0"),
            "https://example.com/holder": listing("2.0.0")}

    def report(self, text, held=None):
        return package_updates.report(text, held or {}, self.TAGS.__getitem__)

    def test_only_what_is_behind_fails_and_the_rest_is_noted(self):
        text = resolved(("current", "1.0.0"), ("behind", "1.0.0"), ("held", "3.0.0"), ("holder", "2.0.0"))
        failures, notes = self.report(text, held={"held": "holder"})
        self.assertEqual(failures, ["behind 1.0.0: BEHIND, 1.0.1 is out"])
        self.assertEqual(notes, ["held 3.0.0: 3.1.0 exists, held at this version by holder"])

    def test_a_listing_that_fails_is_a_failure_of_its_package_alone(self):
        def refuse(location):
            if location.endswith("/behind"):
                raise package_updates.ListingError("its tags could not be listed (git exit 128: x)")
            return self.TAGS[location]

        failures, notes = package_updates.report(resolved(("current", "1.0.0"), ("behind", "1.0.0")), {}, refuse)
        self.assertEqual(failures, ["behind: its tags could not be listed (git exit 128: x)"])
        self.assertEqual(notes, [])

    def test_a_pin_on_a_branch_fails(self):
        failures, _ = self.report(resolved(("current", None)))
        self.assertEqual(len(failures), 1)
        self.assertIn("current: pinned at no version", failures[0])

    def test_a_held_entry_for_a_package_that_is_gone_fails(self):
        failures, _ = self.report(resolved(("current", "1.0.0")), held={"gone": "current"})
        self.assertEqual(failures, ["HELD names gone, which Package.resolved does not hold; remove the entry"])

    def test_every_held_package_and_holder_of_the_real_list_is_spelled_as_an_identity(self):
        for package, holder in package_updates.HELD.items():
            self.assertEqual(package, package.lower())
            self.assertEqual(holder, holder.lower())

    def test_the_real_list_holds_what_sqlite_swift_pins_exactly(self):
        # SQLite.swift's manifest names swift-toolchain-sqlite with `exact:`, and amplify-swift holds SQLite.swift,
        # so no update of this project moves it: a newer release is a note, never a failure.
        self.assertEqual(package_updates.HELD["swift-toolchain-sqlite"], "sqlite.swift")
        found = package_updates.releases(listing("1.0.4", "1.0.5", "1.0.9"))
        fails, line = package_updates.judgement("swift-toolchain-sqlite", "1.0.4", found, package_updates.HELD)
        self.assertFalse(fails)
        self.assertEqual(line, "swift-toolchain-sqlite 1.0.4: 1.0.9 exists, held at this version by sqlite.swift")

    def test_the_real_list_names_only_packages_the_project_resolves(self):
        identities = {"amplify-swift", "aws-sdk-swift", "sqlite.swift", "smithy-swift", "swift-toolchain-sqlite"}
        self.assertEqual(package_updates.held_problems(package_updates.HELD, identities), [])


class ListingTests(unittest.TestCase):
    def test_a_location_that_is_not_https_is_refused_before_git_is_asked(self):
        for location in ["--upload-pack=touch /tmp/x", "ext::sh -c id", "file:///etc", "git@github.com:a/b.git",
                         "http://example.com/a"]:
            with self.assertRaises(package_updates.ListingError, msg=location):
                package_updates.listing(location)

    def test_text_from_outside_is_one_line_without_a_workflow_command(self):
        text = package_updates.plain("fatal: x\n::error::forged:::\x1b[31m\r\n" + "y" * 500)
        self.assertNotIn("\n", text)
        self.assertNotIn("::", text)
        self.assertNotIn("\x1b", text)
        self.assertLessEqual(len(text), package_updates.COMPLAINT_LENGTH)
        self.assertTrue(text.startswith("fatal: x : :error: :forged: : : [31m"), text)


if __name__ == "__main__":
    unittest.main()
