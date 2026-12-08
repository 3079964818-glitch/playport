# SPDX-License-Identifier: GPL-3.0-or-later
"""Simplified Chinese (zh-Hans) UI strings ship with the app and cover its chrome."""
import importlib.util
import os
import plistlib
import re
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
STRINGS = REPO / "app/Sources/S1Probe/zh-Hans.lproj/Localizable.strings"
INFO_STRINGS = REPO / "app/Sources/S1Probe/zh-Hans.lproj/InfoPlist.strings"
PLIST = REPO / "app/Info.plist"

spec = importlib.util.spec_from_file_location("stage_artifacts", REPO / "build/stages/stage-artifacts.py")
stage = importlib.util.module_from_spec(spec)
spec.loader.exec_module(stage)


def unescape(part):
    out = []
    i = 0
    while i < len(part):
        if part[i] == "\\" and i + 1 < len(part):
            n = part[i + 1]
            out.append({"n": "\n", "r": "\r", "t": "\t", "\\": "\\", '"': '"'}.get(n, n))
            i += 2
        else:
            out.append(part[i])
            i += 1
    return "".join(out)


def parse_strings(path):
    """A .strings file: comments, then `"key" = "value";` rows. UTF-8, not UTF-16."""
    text = path.read_text(encoding="utf-8")
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    rows = {}
    for m in re.finditer(r'"((?:\\.|[^"\\])*)"\s*=\s*"((?:\\.|[^"\\])*)"\s*;', text):
        key, value = unescape(m.group(1)), unescape(m.group(2))
        if key in rows:
            raise AssertionError(f"duplicate key {key!r} in {path.name}")
        rows[key] = value
    return rows


def ui_literals():
    """Complete English strings passed to UI controls, joining `"a" + "b"`."""
    lit = r'"(?:[^"\\]|\\.)*"'
    start = re.compile(
        r"(?:\bText\(|\bButton\(|\.navigationTitle\(|\.accessibilityLabel\(|\.alert\(|"
        r"PadSectionHeader\(\s*text:|"
        r"\b(?:title|subtitle|hint|label|note|placeholder|message|heading|value|detail|action|text)\s*:)\s*"
    )
    chain = re.compile(rf"({lit}(?:\s*\+\s*{lit})*)", re.S)
    found = set()
    root = REPO / "app/Sources/S1Probe"
    for dirpath, _, names in os.walk(root):
        for name in names:
            if not name.endswith(".swift") or "UIDriver" in name:
                continue
            lines = []
            for line in (Path(dirpath) / name).read_text(encoding="utf-8").splitlines():
                lines.append("" if line.strip().startswith("//") else line)
            text = "\n".join(lines)
            for match in start.finditer(text):
                got = chain.match(text[match.end():])
                if not got:
                    continue
                parts = re.findall(lit, got.group(1))
                if any("\\(" in part for part in parts):
                    continue
                value = "".join(part[1:-1].replace(r"\"", '"').replace(r"\n", "\n").replace(r"\\", "\\")
                                for part in parts)
                if not value or len(value) > 1200 or not re.search(r"[A-Za-z]", value):
                    continue
                if any(tok in value for tok in ("let ", "func ", "#if", "s.timer", "appendLog",
                                                 "Semaphore", "FootprintJump")):
                    continue
                if re.fullmatch(r"[a-z0-9_.:/@+\-]+", value):
                    continue
                found.add(value)
    return found


class ZhHans(unittest.TestCase):
    def test_catalog_parses_and_covers_ui_literals(self):
        rows = parse_strings(STRINGS)
        self.assertGreater(len(rows), 400)
        missing = sorted(ui_literals() - set(rows))
        self.assertEqual(missing, [], "UI strings with no zh-Hans row:\n" + "\n".join(missing[:40]))
        for key in ("Settings", "Sign in to Steam", "Sort: %@", "Gives up in %lld s",
                    "%lld of %lld done", "Playport is starting"):
            self.assertIn(key, rows)
            self.assertTrue(rows[key].strip())

    def test_permission_strings_and_project_localization(self):
        info = parse_strings(INFO_STRINGS)
        self.assertIn("照片", info["NSPhotoLibraryAddUsageDescription"])
        self.assertIn("配对", info["NSLocalNetworkUsageDescription"])
        self.assertEqual(info["CFBundleDisplayName"], "Playport")
        plist = plistlib.loads(PLIST.read_bytes())
        self.assertEqual(plist["CFBundleDevelopmentRegion"], "en")
        self.assertEqual(plist["CFBundleLocalizations"], ["en", "zh-Hans"])
        yml = (REPO / "app/xtool.yml").read_text()
        self.assertIn("- Sources/S1Probe/zh-Hans.lproj\n", yml)
        release = stage.release_xtool_yml(yml)
        self.assertIn("- Sources/S1Probe/zh-Hans.lproj\n", release)
        package = (REPO / "app/Package.swift").read_text()
        self.assertIn('"zh-Hans.lproj"', package)


if __name__ == "__main__":
    unittest.main()
