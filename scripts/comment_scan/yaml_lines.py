def comment_lines(path: str, text: str) -> set[int]:
    return {number for number, content in enumerate(text.splitlines(), start=1) if has_comment(content)}


def has_comment(content: str) -> bool:
    quote = None
    for index, character in enumerate(content):
        if quote:
            quote = quote_after(quote, content, index)
        elif opens_quote(content, index):
            quote = character
        elif character == "#" and (index == 0 or content[index - 1] in " \t"):
            return True
    return False


def opens_quote(content: str, index: int) -> bool:
    return content[index] in "'\"" and (index == 0 or not content[index - 1].isalnum())


def quote_after(quote: str, content: str, index: int) -> str | None:
    character = content[index]
    if quote == '"':
        if character == "\\":
            return quote
        if character == '"' and (index == 0 or content[index - 1] != "\\"):
            return None
    elif character == "'":
        return None
    return quote
