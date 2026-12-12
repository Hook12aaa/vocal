import os
import subprocess
import tempfile
import unittest

import kotlin_lines
import python_lines
import shell_lines
import swift_lines
import xcconfig_lines
import yaml_lines
from scanners import UnknownScript, repository_root, scanner_for, tracked_files, tracked_scripts


class ScannersTests(unittest.TestCase):
    def test_the_swift_extension_goes_to_the_swift_scanner(self):
        self.assertIs(scanner_for("Sources/a.swift", ""), swift_lines.comment_lines)

    def test_both_kotlin_extensions_go_to_the_kotlin_scanner(self):
        self.assertIs(scanner_for("android/core/src/a.kt", ""), kotlin_lines.comment_lines)
        self.assertIs(scanner_for("android/app/build.gradle.kts", ""), kotlin_lines.comment_lines)

    def test_the_python_extension_goes_to_the_python_scanner(self):
        self.assertIs(scanner_for("tools/a.py", ""), python_lines.comment_lines)

    def test_both_yaml_extensions_go_to_the_yaml_scanner(self):
        self.assertIs(scanner_for("a.yml", ""), yaml_lines.comment_lines)
        self.assertIs(scanner_for("a.yaml", ""), yaml_lines.comment_lines)

    def test_the_shell_extension_goes_to_the_shell_scanner(self):
        self.assertIs(scanner_for("scripts/a.sh", ""), shell_lines.comment_lines)

    def test_the_xcconfig_extension_goes_to_the_xcconfig_scanner(self):
        self.assertIs(scanner_for("a.xcconfig", ""), xcconfig_lines.comment_lines)

    def test_a_makefile_goes_to_the_shell_scanner_by_name(self):
        self.assertIs(scanner_for("Makefile", ""), shell_lines.comment_lines)
        self.assertIs(scanner_for("deep/folder/Makefile", ""), shell_lines.comment_lines)

    def test_an_unknown_extension_is_an_unknown_script(self):
        with self.assertRaises(UnknownScript) as raised:
            scanner_for("notes.md", "")
        self.assertEqual(raised.exception.path, "notes.md")

    def test_a_bash_shebang_is_scanned_as_shell(self):
        self.assertIs(scanner_for("scripts/x", "#!/usr/bin/env bash"), shell_lines.comment_lines)

    def test_a_direct_sh_shebang_is_scanned_as_shell(self):
        self.assertIs(scanner_for("scripts/x", "#!/bin/sh"), shell_lines.comment_lines)

    def test_a_python3_shebang_is_scanned_as_python(self):
        self.assertIs(scanner_for("tools/x", "#!/usr/bin/env python3"), python_lines.comment_lines)

    def test_an_unknown_interpreter_fails_loudly(self):
        with self.assertRaises(UnknownScript) as raised:
            scanner_for("scripts/x", "#!/usr/bin/env ruby")
        self.assertEqual(raised.exception.path, "scripts/x")

    def test_an_extensionless_file_without_a_shebang_is_an_unknown_script(self):
        with self.assertRaises(UnknownScript) as raised:
            scanner_for("scripts/x", "echo hi")
        self.assertEqual(raised.exception.path, "scripts/x")

    def test_a_bare_shebang_fails_loudly(self):
        with self.assertRaises(UnknownScript):
            scanner_for("scripts/x", "#!")

    def test_a_shebang_naming_only_env_fails_loudly(self):
        with self.assertRaises(UnknownScript):
            scanner_for("scripts/x", "#!/usr/bin/env")

    def test_the_extension_wins_over_the_shebang(self):
        self.assertIs(scanner_for("scripts/x.py", "#!/usr/bin/env bash"), python_lines.comment_lines)


class TrackedScriptsTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        previous = os.getcwd()
        self.addCleanup(os.chdir, previous)
        os.chdir(folder.name)
        subprocess.run(["git", "init", "--quiet"], check=True)

    def track(self, path: str, text: str):
        os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)
        subprocess.run(["git", "add", path], check=True)

    def test_lists_extensionless_files_with_a_shebang_under_scripts_and_tools(self):
        self.track("scripts/a", "#!/usr/bin/env bash\n")
        self.track("tools/b", "#!/usr/bin/env python3\n")
        self.track("scripts/plain", "echo hi\n")
        self.track("scripts/c.sh", "#!/usr/bin/env bash\n")
        self.track("other/d", "#!/usr/bin/env bash\n")
        self.assertEqual(sorted(tracked_scripts(repository_root())), ["scripts/a", "tools/b"])

    def test_tracked_files_are_the_source_files_plus_the_scripts(self):
        self.track("App/a.swift", "let x = 1\n")
        self.track("android/core/b.kt", "val x = 1\n")
        self.track("android/settings.gradle.kts", "val y = 1\n")
        self.track("scripts/a", "#!/usr/bin/env bash\n")
        self.track("notes.md", "text\n")
        self.track("Packages/Vendor/v.swift", "let y = 1\n")
        self.track("Vendor/v.swift", "let z = 1\n")
        self.assertEqual(
            sorted(tracked_files()), ["App/a.swift", "android/core/b.kt", "android/settings.gradle.kts", "scripts/a"]
        )

    def test_scripts_are_found_from_a_subfolder_of_the_repository(self):
        self.track("scripts/a", "#!/usr/bin/env bash\n")
        os.chdir("scripts")
        self.assertEqual(tracked_scripts(repository_root()), ["scripts/a"])

    def test_a_binary_script_candidate_fails_loudly(self):
        os.makedirs("tools")
        with open("tools/blob", "wb") as handle:
            handle.write(b"\xff\xfe\x00")
        subprocess.run(["git", "add", "tools/blob"], check=True)
        with self.assertRaises(UnknownScript):
            tracked_scripts(repository_root())
