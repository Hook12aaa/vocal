import unittest

from swift_lines import comment_lines


class SwiftLinesTests(unittest.TestCase):
    def test_slashes_inside_a_swift_string_are_not_a_comment(self):
        self.assertEqual(comment_lines("a.swift", 'let u = "http://x"\n'), set())

    def test_a_trailing_double_slash_is_a_comment(self):
        self.assertEqual(comment_lines("a.swift", "let x = 1 // note\n"), {1})

    def test_a_nested_swift_block_comment_is_one_comment(self):
        self.assertEqual(comment_lines("a.swift", "/* a /* b */ c */\nlet x = 1\n"), {1})

    def test_the_swift_tools_version_line_is_allowed_in_package_swift(self):
        self.assertEqual(comment_lines("Package.swift", "// swift-tools-version: 6.1\nlet x = 1\n"), set())

    def test_the_swift_tools_version_line_is_reported_in_other_files(self):
        self.assertEqual(comment_lines("a.swift", "// swift-tools-version: 6.1\n"), {1})

    def test_a_comment_after_a_string_interpolation_is_reported(self):
        self.assertEqual(comment_lines("a.swift", 'let s = "a \\(f("//")) b" // c\n'), {1})

    def test_a_comment_after_a_multiline_string_is_reported_on_its_own_line(self):
        self.assertEqual(comment_lines("a.swift", 'let s = """\n//x\n"""\n// c\n'), {4})

    def test_a_raw_string_with_hashes_ignores_a_bare_quote_and_slashes(self):
        self.assertEqual(comment_lines("a.swift", 'let s = #"a " // b"#\nlet t = 1 // c\n'), {2})

    def test_a_raw_string_interpolation_reads_code_inside(self):
        self.assertEqual(comment_lines("a.swift", 'let s = #"\\#(f() /* c */)"#\n'), {1})

    def test_a_block_comment_spanning_lines_counts_its_first_line_only(self):
        self.assertEqual(comment_lines("a.swift", "let x = 1\n/* a\nb */\n// c\n"), {2, 4})

    def test_an_unterminated_block_comment_runs_to_the_end(self):
        self.assertEqual(comment_lines("a.swift", "/* a\nb\n"), {1})

    def test_a_line_comment_without_a_final_newline_is_reported(self):
        self.assertEqual(comment_lines("a.swift", "let x = 1\n// c"), {2})

    def test_a_stray_close_parenthesis_in_code_is_ignored(self):
        self.assertEqual(comment_lines("a.swift", "let x = 1)\n// c\n"), {2})

    def test_a_line_continuation_inside_a_string_counts_the_newline(self):
        self.assertEqual(comment_lines("a.swift", 'let s = "a\\\nb"\n// c\n'), {3})
