import ast
import io
import tokenize


def comment_lines(path: str, text: str) -> set[int]:
    return hash_comment_lines(text) | bare_string_lines(path, text)


def hash_comment_lines(text: str) -> set[int]:
    return {
        token.start[0]
        for token in tokenize.generate_tokens(io.StringIO(text).readline)
        if token.type == tokenize.COMMENT and not is_shebang(token)
    }


def is_shebang(token: tokenize.TokenInfo) -> bool:
    return token.start == (1, 0) and token.string.startswith("#!")


def bare_string_lines(path: str, text: str) -> set[int]:
    return {node.lineno for node in ast.walk(ast.parse(text, filename=path)) if is_bare_string(node)}


def is_bare_string(node: ast.AST) -> bool:
    return isinstance(node, ast.Expr) and isinstance(node.value, ast.Constant) and isinstance(node.value.value, str)
