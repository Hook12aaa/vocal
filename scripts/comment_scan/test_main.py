import contextlib
import io
import os
import subprocess
import sys
import tempfile
import unittest

from main import main
from scanners import UnknownScript


class MainTests(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)

    def write(self, name: str, text: str) -> str:
        path = os.path.join(self.folder.name, name)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)
        return path

    def run_main(self, paths: list[str]) -> tuple[int, str, str]:
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = main(paths)
        return code, out.getvalue(), err.getvalue()

    def test_clean_files_exit_zero_and_report_the_file_count(self):
        clean = self.write("a.swift", "let x = 1\n")
        other = self.write("b.xcconfig", "A = 1\n")
        self.assertEqual(self.run_main([clean, other]), (0, "no comments in 2 files\n", ""))

    def test_an_offending_file_exits_one_and_lists_each_line(self):
        offender = self.write("a.swift", "let x = 1 // a\nlet y = 2\n// b\n")
        self.assertEqual(self.run_main([offender]), (1, f"{offender}:1\n{offender}:3\n", "2 comment lines found\n"))

    def test_offences_are_listed_in_argument_order_then_line_order(self):
        first = self.write("a.xcconfig", "A = 1\nB = 2 // c\n")
        second = self.write("b.sh", "# c\n")
        self.assertEqual(
            self.run_main([first, second]), (1, f"{first}:2\n{second}:1\n", "2 comment lines found\n")
        )

    def test_no_paths_reports_no_comments_in_zero_files(self):
        self.assertEqual(self.run_main([]), (0, "no comments in 0 files\n", ""))

    def test_an_unknown_extension_raises(self):
        unknown = self.write("notes.md", "text\n")
        with self.assertRaises(UnknownScript):
            self.run_main([unknown])

    def test_an_unknown_extension_exits_one_with_a_traceback(self):
        unknown = self.write("notes.md", "text\n")
        scan = os.path.join(os.path.dirname(os.path.abspath(__file__)), "main.py")
        result = subprocess.run([sys.executable, "-E", "-s", scan, unknown], capture_output=True, text=True)
        self.assertEqual((result.returncode, result.stdout), (1, ""))
        self.assertTrue(result.stderr.startswith("Traceback"))
        self.assertTrue(result.stderr.endswith(f"scanners.UnknownScript: {unknown}\n"))

    def test_an_extensionless_script_is_scanned_by_its_shebang(self):
        script = self.write("tool", "#!/usr/bin/env bash\necho hi # c\n")
        self.assertEqual(self.run_main([script]), (1, f"{script}:2\n", "1 comment lines found\n"))
