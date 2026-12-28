#!/usr/bin/env python3
"""Keeps the code and the two string catalogs in step. Localizable.xcstrings: every `localized("...")` literal in
lily/ must be a key of the catalog, every key must be used by the code (or marked manual), every key must be
translated into every language the app ships, and every value (the English plural forms included) must say
something and carry the key's placeholders; a shipped language's value must be marked translated.
InfoPlist.xcstrings: every usage description a shipping configuration sets (Release or Staging; an
`INFOPLIST_KEY_NS...UsageDescription` build setting, since Info.plist is generated) must be in the catalog in every
language and read there, in English, what the build setting reads; the brand keys stay English alone, a usage
description that only the Debug configuration sets must not be in it, because a development-only permission string
must not ship, and Staging, Release's build for the phone, must set exactly Release's usage descriptions. Run by
./scripts/ci.sh lint; exits 1 with one line per problem. The checks
are functions over data (a catalog's `strings`, the literals, the pbxproj text) so a test can hand them fixtures; the
pbxproj is read, never written."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "lily" / "Localizable.xcstrings"
INFOPLIST_CATALOG = ROOT / "lily" / "InfoPlist.xcstrings"
PBXPROJ = ROOT / "lily.xcodeproj" / "project.pbxproj"
SOURCES = ROOT / "lily"
# The languages the app ships (AppLanguage.allCases) besides the source language.
LANGUAGES = ["ru", "es", "fr", "uk", "pl", "pt"]
# The brand, English alone by design: the name is the name in every language.
BRAND_KEYS = frozenset({"CFBundleDisplayName", "CFBundleName"})
LITERAL = re.compile(r'localized\("(?!"")((?:[^"\\]|\\.)*)"')
MULTILINE = re.compile(r'localized\("""\n(.*?)\n[ \t]*"""', re.DOTALL)
INTERPOLATION = re.compile(r"\\\((?:[^()]|\([^()]*\))*\)")
PLACEHOLDER = re.compile(r"%(?:\d+\$)?(?:lld|ld|d|@|lf|f|s)")
USAGE_KEY = re.compile(r"INFOPLIST_KEY_(NS\w+UsageDescription)")
# A usage description with the text the build setting gives it.
USAGE_TEXT = re.compile(r'INFOPLIST_KEY_(NS\w+UsageDescription) = "((?:[^"\\]|\\.)*)";')
# The catalog's source language, and the state Xcode gives a value somebody translated.
SOURCE_LANGUAGE = "en"
TRANSLATED = "translated"
# One XCBuildConfiguration's settings with the configuration they belong to; a block closes at its own name, whatever
# the name (Xcode quotes one with a space or a hyphen), so a third configuration is never swallowed into the next block.
BUILD_CONFIGURATION = re.compile(r"buildSettings = \{(.*?)\};\s*name = \"?([^\";]+)\"?;", re.DOTALL)
# What ships: Release, and Staging (Release's optimised build run on the phone). Debug alone is development.
SHIPPING_CONFIGURATIONS = frozenset({"Release", "Staging"})
DEVELOPMENT_CONFIGURATION = "Debug"


def literals():
    found = {}
    for path in SOURCES.rglob("*.swift"):
        text = path.read_text()
        for match in LITERAL.finditer(text):
            found.setdefault(match.group(1), set()).add(path.relative_to(ROOT))
        for match in MULTILINE.finditer(text):
            found.setdefault(joined(match.group(1)), set()).add(path.relative_to(ROOT))
    return found


def joined(block):
    """A multi-line literal as Swift reads it: the common indentation gone, a trailing backslash joining lines."""
    lines = block.split("\n")
    indent = min(len(line) - len(line.lstrip()) for line in lines if line.strip())
    text = ""
    for line in lines:
        line = line[indent:]
        text += line[:-1] if line.endswith("\\") else line + "\n"
    return text.removesuffix("\n")


def pattern(literal):
    """A code literal as a regex over catalog keys: an interpolation stands for one placeholder of any type."""
    parts = INTERPOLATION.split(literal)
    escaped = [re.escape(part.replace('\\"', '"').replace("\\\\", "\\")) for part in parts]
    return re.compile("^" + PLACEHOLDER.pattern.join(escaped) + "$")


def placeholders(text):
    """The placeholders of a key or a value, positions dropped, so a reordered `%2$@ %1$@` still matches `%@ %@`."""
    return sorted(re.sub(r"\d+\$", "", p) for p in PLACEHOLDER.findall(text))


def units(localization):
    """The string units the app can show for one language: the plain one and the plural forms. Variations of
    another kind (by device) are not read, so a localization made of them alone yields nothing."""
    if "stringUnit" in localization:
        yield localization["stringUnit"]
    for variant in localization.get("variations", {}).get("plural", {}).values():
        yield variant["stringUnit"]


def values(localization):
    for unit in units(localization):
        yield unit["value"]


def literal_problems(strings, literals):
    """Every literal matches exactly one key, and every key is matched by a literal unless marked manual."""
    problems = []
    used = set()
    for literal, files in literals.items():
        matches = [key for key in strings if pattern(literal).match(key)]
        if len(matches) != 1:
            where = ", ".join(sorted(str(f) for f in files))
            problems.append(f"{where}: localized(\"{literal}\") matches {len(matches)} catalog keys")
        used.update(matches)
    for key, entry in strings.items():
        if key not in used and entry.get("extractionState") != "manual":
            problems.append(f"catalog key not used by the code: {key!r}")
    return problems


def translation_problems(strings, languages, source_only=frozenset(), catalog="Localizable.xcstrings"):
    """Every key outside `source_only` has every language; every language present has a value the check can read,
    and every value says something and carries the key's placeholders; a shipped language's value is marked
    translated (the source language's keeps whatever state the extraction gave it)."""
    problems = []
    for key, entry in strings.items():
        localizations = entry.get("localizations", {})
        if key not in source_only:
            for language in languages:
                if language not in localizations:
                    problems.append(f"{catalog}: {key!r}: no {language} translation")
        for language, localization in localizations.items():
            found = list(units(localization))
            if not found:
                problems.append(f"{catalog}: {key!r}: {language} has no string unit and no plural form to read")
            for unit in found:
                value = unit["value"]
                if not value.strip():
                    problems.append(f"{catalog}: {key!r}: {language} value is empty")
                elif placeholders(value) != placeholders(key):
                    problems.append(
                        f"{catalog}: {key!r}: {language} value {value!r} has other placeholders than the key"
                    )
                state = unit.get("state", TRANSLATED)
                if language in languages and state != TRANSLATED:
                    problems.append(f"{catalog}: {key!r}: {language} value {value!r} is marked {state!r}, not translated")
    return problems


def usage_keys(pbxproj_text):
    """The usage descriptions each configuration sets, by name; the project's and the targets' blocks of one name are
    merged."""
    by_configuration = {}
    for match in BUILD_CONFIGURATION.finditer(pbxproj_text):
        settings, configuration = match.groups()
        by_configuration.setdefault(configuration, set()).update(USAGE_KEY.findall(settings))
    return by_configuration


def usage_texts(pbxproj_text):
    """The text each configuration gives each usage description, by configuration name; blocks of one name are
    merged, and a key two of them word differently keeps both wordings."""
    by_configuration = {}
    for match in BUILD_CONFIGURATION.finditer(pbxproj_text):
        settings, configuration = match.groups()
        texts = by_configuration.setdefault(configuration, {})
        for key, text in USAGE_TEXT.findall(settings):
            texts.setdefault(key, set()).add(text.replace('\\"', '"').replace("\\\\", "\\"))
    return by_configuration


def usage_text_problems(strings, texts_by_configuration):
    """A usage description reads in the catalog's English what a shipping configuration's build setting reads: iOS
    shows the catalog's text, a reader of the project the setting's, and the two drift apart unseen otherwise."""
    problems = []
    for name in sorted(SHIPPING_CONFIGURATIONS & texts_by_configuration.keys()):
        for key, texts in sorted(texts_by_configuration[name].items()):
            english = strings.get(key, {}).get("localizations", {}).get(SOURCE_LANGUAGE, {})
            catalog_text = english.get("stringUnit", {}).get("value")
            for text in sorted(texts):
                if catalog_text is not None and text != catalog_text:
                    problems.append(
                        f"{key!r}: {name} sets {text!r}, InfoPlist.xcstrings reads {catalog_text!r} in English; "
                        "the build setting and the catalog must say the same"
                    )
    return problems


def infoplist_problems(strings, keys_by_configuration):
    """A usage description a shipping configuration sets is in the catalog; one that only development sets is not;
    Staging sets exactly Release's."""
    shipping = set().union(*(keys_by_configuration.get(name, set()) for name in SHIPPING_CONFIGURATIONS))
    debug_only = keys_by_configuration.get(DEVELOPMENT_CONFIGURATION, set()) - shipping
    names = ", ".join(sorted(SHIPPING_CONFIGURATIONS))
    problems = []
    for name in sorted(keys_by_configuration.keys() - SHIPPING_CONFIGURATIONS - {DEVELOPMENT_CONFIGURATION}):
        problems.append(
            f"configuration {name!r} is neither shipping ({names}) nor {DEVELOPMENT_CONFIGURATION}; a renamed or new "
            "configuration must be named in l10n-check.py so its usage descriptions are checked"
        )
    for key in sorted(shipping - strings.keys()):
        problems.append(
            f"InfoPlist.xcstrings lacks {key!r}, a usage description a shipping configuration ({names}) sets"
        )
    for key in sorted(debug_only & strings.keys()):
        problems.append(
            f"InfoPlist.xcstrings carries {key!r}, which only the {DEVELOPMENT_CONFIGURATION} configuration sets; "
            "a development-only permission string must not ship"
        )
    return problems + parity_problems(keys_by_configuration)


def parity_problems(keys_by_configuration):
    """The shipping configurations set the same usage descriptions, once the project has every one of them (a
    project without a Staging block is not asked)."""
    if not SHIPPING_CONFIGURATIONS <= keys_by_configuration.keys():
        return []
    names = ", ".join(sorted(SHIPPING_CONFIGURATIONS))
    problems = []
    for alone in sorted(SHIPPING_CONFIGURATIONS):
        others = sorted(SHIPPING_CONFIGURATIONS - {alone})
        set_by_every_other = set.intersection(*(keys_by_configuration[name] for name in others))
        for key in sorted(keys_by_configuration[alone] - set_by_every_other):
            lacking = ", ".join(name for name in others if key not in keys_by_configuration[name])
            problems.append(
                f"{key!r} is set by {alone} alone; the shipping configurations ({names}) set the same usage "
                f"descriptions, Staging being Release's build for the phone (add it to {lacking} or remove it)"
            )
    return problems


def main():
    strings = json.loads(CATALOG.read_text())["strings"]
    info = json.loads(INFOPLIST_CATALOG.read_text())["strings"]
    problems = (
        literal_problems(strings, literals())
        + translation_problems(strings, LANGUAGES)
        + translation_problems(info, LANGUAGES, source_only=BRAND_KEYS, catalog="InfoPlist.xcstrings")
        + infoplist_problems(info, usage_keys(PBXPROJ.read_text()))
        + usage_text_problems(info, usage_texts(PBXPROJ.read_text()))
    )
    for problem in problems:
        print(problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
