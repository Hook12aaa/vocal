import unittest

from shell_lines import comment_lines


class ShellLinesTests(unittest.TestCase):
    def test_a_hash_inside_a_shell_heredoc_is_not_a_comment(self):
        self.assertEqual(comment_lines("a.sh", "cat <<EOF\n# not\nEOF\n# yes\n"), {4})

    def test_a_shell_shebang_is_allowed(self):
        self.assertEqual(comment_lines("a.sh", "#!/usr/bin/env bash\necho 1\n"), set())

    def test_a_shebang_after_the_first_line_is_reported(self):
        self.assertEqual(comment_lines("a.sh", "\n#!/usr/bin/env bash\n"), {2})

    def test_a_hash_inside_double_quotes_is_not_a_comment(self):
        self.assertEqual(comment_lines("a.sh", 'echo hi # c\necho "a # b"\n'), {1})

    def test_an_escaped_hash_is_not_a_comment(self):
        self.assertEqual(comment_lines("a.sh", "echo a\\#b\n"), set())

    def test_a_quoted_heredoc_delimiter_still_hides_the_body(self):
        self.assertEqual(comment_lines("a.sh", "cat <<'EOF'\n# no\nEOF\n# yes\n"), {4})

    def test_an_indented_heredoc_terminator_ends_the_body(self):
        self.assertEqual(comment_lines("a.sh", "cat <<-EOF\n# no\n\tEOF\n# yes\n"), {4})

    def test_a_quote_left_open_hides_a_hash_on_the_next_line(self):
        self.assertEqual(comment_lines("a.sh", "echo 'a\n# b'\n# c\n"), {3})

    def test_a_hash_inside_a_word_is_not_a_comment(self):
        self.assertEqual(comment_lines("a.sh", "echo a#b\n"), set())
