import unittest

from yaml_lines import comment_lines


class YamlLinesTests(unittest.TestCase):
    def test_a_hash_inside_a_yaml_block_scalar_line_is_reported(self):
        self.assertEqual(comment_lines("a.yml", "run: |\n  echo hi # c\n  echo 2\n"), {2})

    def test_a_hash_inside_a_quoted_yaml_value_is_not_a_comment(self):
        self.assertEqual(comment_lines("a.yml", 'a: "x # y"\nb: 1 # c\n'), {2})

    def test_a_hash_inside_single_quotes_is_not_a_comment(self):
        self.assertEqual(comment_lines("a.yml", "a: 'x # y'\n"), set())

    def test_an_escaped_quote_inside_double_quotes_keeps_the_string_open(self):
        self.assertEqual(comment_lines("a.yml", 'a: "x \\" # y"\n'), set())

    def test_a_hash_without_a_space_before_it_is_not_a_comment(self):
        self.assertEqual(comment_lines("a.yml", "a: b#c\n"), set())

    def test_a_line_starting_with_a_hash_is_a_comment(self):
        self.assertEqual(comment_lines("a.yml", "# c\na: 1\n"), {1})

    def test_an_apostrophe_after_a_letter_does_not_open_a_quote(self):
        self.assertEqual(comment_lines("a.yml", "a: don't # c\n"), {1})
