import unittest

from xcconfig_lines import comment_lines


class XcconfigLinesTests(unittest.TestCase):
    def test_any_double_slash_in_xcconfig_is_reported(self):
        self.assertEqual(comment_lines("a.xcconfig", "URL = http://x\nA = 1\n"), {1})

    def test_a_trailing_double_slash_in_xcconfig_is_reported(self):
        self.assertEqual(comment_lines("a.xcconfig", "A = 1 // c\n"), {1})
