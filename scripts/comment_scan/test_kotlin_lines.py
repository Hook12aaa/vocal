import unittest

from kotlin_lines import comment_lines


class KotlinLinesTests(unittest.TestCase):
    def test_a_trailing_double_slash_is_a_comment(self):
        self.assertEqual(comment_lines("a.kt", "val x = 1 // note\n"), {1})

    def test_slashes_inside_a_kotlin_string_are_not_a_comment(self):
        self.assertEqual(comment_lines("a.kt", 'val u = "http://x"\n'), set())

    def test_a_nested_kotlin_block_comment_is_one_comment(self):
        self.assertEqual(comment_lines("a.kt", "/* a /* b */ c */\nval x = 1\n"), {1})

    def test_a_block_comment_spanning_lines_counts_its_first_line_only(self):
        self.assertEqual(comment_lines("a.kt", "val x = 1\n/* a\nb */\n// c\n"), {2, 4})

    def test_a_kdoc_block_is_a_comment(self):
        self.assertEqual(comment_lines("a.kt", "/**\n * Docs.\n */\nfun f() {}\n"), {1})

    def test_an_unterminated_block_comment_runs_to_the_end(self):
        self.assertEqual(comment_lines("a.kt", "/* a\nb\n"), {1})

    def test_a_line_comment_without_a_final_newline_is_reported(self):
        self.assertEqual(comment_lines("a.kts", "val x = 1\n// c"), {2})

    def test_a_template_holding_a_string_with_slashes_is_code_not_a_comment(self):
        self.assertEqual(comment_lines("a.kt", 'val s = "a ${f("//")} b" // c\n'), {1})
        self.assertEqual(comment_lines("a.kt", 'val s = "a ${f("//")} b"\n'), set())

    def test_braces_inside_a_template_close_before_the_template_does(self):
        self.assertEqual(comment_lines("a.kt", 'val s = "${xs.map { "//" }}"\nval t = 1 // c\n'), {2})

    def test_a_block_comment_inside_a_template_is_reported(self):
        self.assertEqual(comment_lines("a.kt", 'val s = "${f(/* c */)}"\n'), {1})

    def test_an_escaped_quote_does_not_close_a_string(self):
        self.assertEqual(comment_lines("a.kt", 'val s = "a \\" // b"\nval t = 1 // c\n'), {2})

    def test_an_escaped_dollar_does_not_open_a_template(self):
        self.assertEqual(comment_lines("a.kt", 'val s = "\\${ // }"\n'), set())

    def test_a_raw_string_spanning_lines_hides_slashes_and_counts_its_lines(self):
        self.assertEqual(comment_lines("a.kt", 'val s = """\n// x\n"""\n// c\n'), {4})

    def test_a_raw_string_ignores_a_backslash_before_its_closing_quotes(self):
        self.assertEqual(comment_lines("a.kt", 'val s = """a\\"""\nval t = 1 // c\n'), {2})

    def test_a_raw_string_closing_with_extra_quotes_keeps_them_in_the_string(self):
        self.assertEqual(comment_lines("a.kt", 'val s = """a""""\nval t = 1 // c\n'), {2})

    def test_a_raw_string_template_reads_code_inside(self):
        self.assertEqual(comment_lines("a.kt", 'val s = """\n${f() /* c */}\n"""\n'), {2})

    def test_a_quote_character_literal_does_not_open_a_string(self):
        self.assertEqual(comment_lines("a.kt", "val q = '\"'\nval t = 1 // c\n"), {2})

    def test_an_escaped_quote_character_literal_is_skipped_whole(self):
        self.assertEqual(comment_lines("a.kt", "val q = '\\''\nval t = 1 // c\n"), {2})

    def test_a_stray_close_brace_in_code_is_ignored(self):
        self.assertEqual(comment_lines("a.kt", "}\n// c\n"), {2})
