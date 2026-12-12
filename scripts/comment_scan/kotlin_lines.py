from dataclasses import dataclass

RAW_QUOTES = '"""'


@dataclass
class CodeFrame:
    open_braces: int


@dataclass
class StringFrame:
    is_raw: bool


class KotlinScan:
    def __init__(self, text: str):
        self.text = text
        self.frames: list[CodeFrame | StringFrame] = [CodeFrame(0)]
        self.position = 0
        self.line = 1
        self.comment_lines: set[int] = set()

    def run(self) -> set[int]:
        while self.position < len(self.text):
            frame = self.frames[-1]
            if isinstance(frame, CodeFrame):
                self.scan_code(frame)
            else:
                self.scan_string(frame)
        return self.comment_lines

    def scan_code(self, frame: CodeFrame) -> None:
        if self.text.startswith("//", self.position):
            self.read_line_comment()
        elif self.text.startswith("/*", self.position):
            self.read_block_comment()
        elif self.text.startswith(RAW_QUOTES, self.position):
            self.open_string(StringFrame(is_raw=True), len(RAW_QUOTES))
        elif self.text[self.position] == '"':
            self.open_string(StringFrame(is_raw=False), 1)
        elif self.text[self.position] == "'":
            self.skip_character_literal()
        else:
            self.track_braces(frame)

    def read_line_comment(self) -> None:
        self.comment_lines.add(self.line)
        end = self.text.find("\n", self.position)
        self.position = len(self.text) if end == -1 else end

    def read_block_comment(self) -> None:
        self.comment_lines.add(self.line)
        nesting = 0
        while self.position < len(self.text):
            if self.text.startswith("/*", self.position):
                nesting += 1
                self.position += 2
            elif self.text.startswith("*/", self.position):
                nesting -= 1
                self.position += 2
                if nesting == 0:
                    return
            else:
                self.advance_one_character()

    def open_string(self, frame: StringFrame, opening_length: int) -> None:
        self.frames.append(frame)
        self.position += opening_length

    def skip_character_literal(self) -> None:
        self.position += 1
        while self.position < len(self.text) and self.text[self.position] != "'":
            self.position += 2 if self.text[self.position] == "\\" else 1
        self.position += 1

    def track_braces(self, frame: CodeFrame) -> None:
        character = self.text[self.position]
        if character == "{":
            frame.open_braces += 1
            self.position += 1
        elif character == "}":
            self.close_brace(frame)
            self.position += 1
        else:
            self.advance_one_character()

    def close_brace(self, frame: CodeFrame) -> None:
        if frame.open_braces == 0 and len(self.frames) > 1:
            self.frames.pop()
        else:
            frame.open_braces -= 1

    def scan_string(self, frame: StringFrame) -> None:
        if self.text.startswith("${", self.position):
            self.frames.append(CodeFrame(0))
            self.position += 2
        elif frame.is_raw:
            self.scan_raw_string()
        else:
            self.scan_quoted_string()

    def scan_raw_string(self) -> None:
        if self.text.startswith(RAW_QUOTES, self.position):
            self.close_raw_string()
        else:
            self.advance_one_character()

    def close_raw_string(self) -> None:
        while self.text.startswith('"', self.position + len(RAW_QUOTES)):
            self.position += 1
        self.frames.pop()
        self.position += len(RAW_QUOTES)

    def scan_quoted_string(self) -> None:
        character = self.text[self.position]
        if character == "\\":
            self.position += 2
        elif character == '"':
            self.frames.pop()
            self.position += 1
        else:
            self.advance_one_character()

    def advance_one_character(self) -> None:
        if self.text[self.position] == "\n":
            self.line += 1
        self.position += 1


def comment_lines(path: str, text: str) -> set[int]:
    return KotlinScan(text).run()
