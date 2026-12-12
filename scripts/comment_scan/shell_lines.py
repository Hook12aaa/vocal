import re

WORD_BOUNDARY = " \t;&|()"
HEREDOC = re.compile(r"<<-?\s*(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\1")


class ShellScan:
    def __init__(self, text: str):
        self.lines = text.splitlines()
        self.quote: str | None = None
        self.heredoc_end: str | None = None

    def run(self) -> set[int]:
        return {number for number, content in enumerate(self.lines, start=1) if self.scan_line(number, content)}

    def scan_line(self, number: int, content: str) -> bool:
        if self.heredoc_end is not None:
            self.close_heredoc_at(content)
            return False
        if number == 1 and content.startswith("#!"):
            return False
        has_comment = self.scan_for_comment(content)
        self.open_heredoc_in(content)
        return has_comment

    def close_heredoc_at(self, content: str) -> None:
        if content.strip() == self.heredoc_end:
            self.heredoc_end = None

    def open_heredoc_in(self, content: str) -> None:
        if self.quote is None:
            heredoc = HEREDOC.search(content)
            if heredoc:
                self.heredoc_end = heredoc.group(2)

    def scan_for_comment(self, content: str) -> bool:
        escaped = False
        for index, character in enumerate(content):
            if escaped:
                escaped = False
            elif self.quote == "'":
                self.close_quote_on(character)
            elif character == "\\":
                escaped = True
            elif self.scan_character(content, index, character):
                return True
        return False

    def scan_character(self, content: str, index: int, character: str) -> bool:
        if self.quote == '"':
            self.close_quote_on(character)
        elif character in "'\"":
            self.quote = character
        else:
            return character == "#" and (index == 0 or content[index - 1] in WORD_BOUNDARY)
        return False

    def close_quote_on(self, character: str) -> None:
        if character == self.quote:
            self.quote = None


def comment_lines(path: str, text: str) -> set[int]:
    return ShellScan(text).run()
