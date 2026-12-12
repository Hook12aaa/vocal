import unittest

from python_lines import comment_lines


class PythonLinesTests(unittest.TestCase):
    def test_a_hash_comment_is_reported(self):
        self.assertEqual(comment_lines("a.py", "x = 1  # c\n"), {1})

    def test_a_python_shebang_is_allowed(self):
        self.assertEqual(comment_lines("a.py", "#!/usr/bin/env python3\nx = 1\n"), set())

    def test_a_python_docstring_is_a_comment(self):
        self.assertEqual(comment_lines("a.py", 'def f():\n    "doc"\n    return 1\n'), {2})
