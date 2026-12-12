def comment_lines(path: str, text: str) -> set[int]:
    return {number for number, content in enumerate(text.splitlines(), start=1) if "//" in content}
