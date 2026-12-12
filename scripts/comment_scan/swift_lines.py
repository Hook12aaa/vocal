import os
import re
from dataclasses import dataclass

STRING_OPENING = re.compile(r'(#*)("""|")')
TOOLS_VERSION = "// swift-tools-version"


@dataclass
class CodeFrame:
    open_parentheses: int | None


@dataclass
class StringFrame:
    hash_count: int
    is_multiline: bool

    @property
    def escape(self) -> str:
        return "\\" + "#" * self.hash_count

    @property
    def closing(self) -> str:
        return ('"""' if self.is_multiline else '"') + "#" * self.hash_count


class SwiftScan:
    def __init__(self, path: str, text: str):
        self.text = text
        self.allows_tools_version = os.path.basename(path) == "Package.swift"
        self.frames: list[CodeFrame | StringFrame] = [CodeFrame(None)]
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
        else:
            opening = self.string_opening_here()
            if opening:
                self.open_string(opening)
            else:
                self.track_parentheses(frame)

    def string_opening_here(self) -> re.Match | None:
        if self.text[self.position] not in '#"':
            return None
        return STRING_OPENING.match(self.text, self.position)

    def read_line_comment(self) -> None:
        end = self.text.find("\n", self.position)
        is_tools_version = (
            self.allows_tools_version and self.line == 1 and self.text.startswith(TOOLS_VERSION, self.position)
        )
        if not is_tools_version:
            self.comment_lines.add(self.line)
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

    def open_string(self, opening: re.Match) -> None:
        self.frames.append(StringFrame(len(opening.group(1)), opening.group(2) == '"""'))
        self.position = opening.end()

    def track_parentheses(self, frame: CodeFrame) -> None:
        character = self.text[self.position]
        if frame.open_parentheses is not None and character == "(":
            frame.open_parentheses += 1
            self.position += 1
        elif frame.open_parentheses is not None and character == ")":
            self.close_parenthesis(frame, frame.open_parentheses)
            self.position += 1
        else:
            self.advance_one_character()

    def close_parenthesis(self, frame: CodeFrame, open_count: int) -> None:
        if open_count == 0:
            self.frames.pop()
        else:
            frame.open_parentheses = open_count - 1

    def scan_string(self, frame: StringFrame) -> None:
        if self.text.startswith(frame.escape, self.position):
            self.read_escape(frame)
        elif self.text.startswith(frame.closing, self.position):
            self.frames.pop()
            self.position += len(frame.closing)
        else:
            self.advance_one_character()

    def read_escape(self, frame: StringFrame) -> None:
        self.position += len(frame.escape)
        escaped = self.text[self.position] if self.position < len(self.text) else ""
        if escaped == "(":
            self.frames.append(CodeFrame(0))
        elif escaped == "\n":
            self.line += 1
        self.position += 1

    def advance_one_character(self) -> None:
        if self.text[self.position] == "\n":
            self.line += 1
        self.position += 1


def comment_lines(path: str, text: str) -> set[int]:
    return SwiftScan(path, text).run()
