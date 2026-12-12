import os
import subprocess
from collections.abc import Callable

import kotlin_lines
import python_lines
import shell_lines
import swift_lines
import xcconfig_lines
import yaml_lines

Scanner = Callable[[str, str], set[int]]

SCANNERS: dict[str, Scanner] = {
    ".swift": swift_lines.comment_lines,
    ".kt": kotlin_lines.comment_lines,
    ".kts": kotlin_lines.comment_lines,
    ".py": python_lines.comment_lines,
    ".yml": yaml_lines.comment_lines,
    ".yaml": yaml_lines.comment_lines,
    ".sh": shell_lines.comment_lines,
    ".xcconfig": xcconfig_lines.comment_lines,
}

SCANNERS_BY_NAME: dict[str, Scanner] = {
    "Makefile": shell_lines.comment_lines,
}

SCANNERS_BY_INTERPRETER: dict[str, Scanner] = {
    "bash": shell_lines.comment_lines,
    "sh": shell_lines.comment_lines,
    "python3": python_lines.comment_lines,
}

SCRIPT_FOLDERS = ("scripts/", "tools/")

SOURCE_PATHSPECS = (
    "*.kt",
    "*.kts",
    "*.swift",
    "*.py",
    "*.yml",
    "*.yaml",
    "*.sh",
    "*.xcconfig",
    "Makefile",
    "**/Makefile",
    ":(exclude,glob)**/.build/**",
    ":(exclude,glob)**/vendor/**",
    ":(exclude,glob)**/Vendor/**",
)


class UnknownScript(Exception):
    def __init__(self, path: str):
        super().__init__(path)
        self.path = path


def scanner_for(path: str, first_line: str) -> Scanner:
    name = os.path.basename(path)
    extension = os.path.splitext(path)[1]
    if extension in SCANNERS:
        return SCANNERS[extension]
    if name in SCANNERS_BY_NAME:
        return SCANNERS_BY_NAME[name]
    if extension == "" and first_line.startswith("#!"):
        return scanner_for_shebang(path, first_line)
    raise UnknownScript(path)


def scanner_for_shebang(path: str, first_line: str) -> Scanner:
    words = first_line[2:].split()
    if words and os.path.basename(words[0]) == "env":
        words = words[1:]
    if not words or os.path.basename(words[0]) not in SCANNERS_BY_INTERPRETER:
        raise UnknownScript(path)
    return SCANNERS_BY_INTERPRETER[os.path.basename(words[0])]


def repository_root() -> str:
    return git("rev-parse", "--show-toplevel").strip()


def git(*arguments: str, folder: str | None = None) -> str:
    return subprocess.run(
        ["git", *arguments], capture_output=True, text=True, check=True, cwd=folder
    ).stdout


def tracked_files() -> list[str]:
    root = repository_root()
    listing = git("ls-files", "--", *SOURCE_PATHSPECS, folder=root)
    return listing.splitlines() + tracked_scripts(root)


def tracked_scripts(root: str) -> list[str]:
    listing = git("ls-files", "--", *SCRIPT_FOLDERS, folder=root)
    return [path for path in listing.splitlines() if is_extensionless_script(root, path)]


def is_extensionless_script(root: str, path: str) -> bool:
    if os.path.splitext(path)[1] != "":
        return False
    try:
        with open(os.path.join(root, path), encoding="utf-8") as handle:
            return handle.readline().startswith("#!")
    except UnicodeDecodeError as error:
        raise UnknownScript(path) from error
