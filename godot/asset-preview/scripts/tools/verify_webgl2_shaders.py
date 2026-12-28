"""Conservative WebGL2/iOS source checks. Warnings require review, not automatic edits."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
COMMENTS = re.compile(r"//[^\n]*|/\*.*?\*/", re.S)
TOKENS = re.compile(
    r"\b(hint_screen_texture|hint_depth_texture|gl_GlobalInvocationID|"
    r"gl_LocalInvocationID|imageStore|imageLoad|shared)\b"
    r"|(?:\bshader_type\s+|#\s*\[\s*)compute\b|\blocal_size_[xyz]\b"
    r"|\b(?:pow|for|while)\s*\("
)


def arguments(text, start, separator):
    """Split the outer argument list, preserving nested expressions."""
    level = 0
    parts = []
    for i in range(start, len(text)):
        char = text[i]
        if char == "(":
            level += 1
        elif char == ")":
            if level == 0:
                return parts + [text[start:i].strip()]
            level -= 1
        elif char == separator and level == 0:
            parts.append(text[start:i].strip())
            start = i + 1
    return []


def nonnegative(expr):
    try:
        return float(expr.rstrip("fu")) >= 0
    except ValueError:
        pass
    call = re.match(r"(abs|length|distance|sqrt|max|clamp|exp|exp2|fract)\s*\(", expr)
    if not call:
        return False
    args = arguments(expr, call.end(), ",")
    # Do not assume a protected subexpression makes a later subtraction safe.
    if not args or re.sub(r"\s", "", expr[call.end():]) != re.sub(r"\s", "", ",".join(args) + ")"):
        return False
    if call[1] == "max":
        return any(map(nonnegative, args))
    if call[1] == "clamp":
        return len(args) == 3 and nonnegative(args[1])
    return True


def scan(text):
    text = COMMENTS.sub(lambda m: "\n" * m[0].count("\n"), text)
    constants = set(re.findall(r"\bconst\s+u?int\s+(\w+)\s*=\s*\d+u?\s*;", text))
    for match in TOKENS.finditer(text):
        token = match[0].split("(")[0].strip()
        reason = "compute feature"
        if token.startswith("hint_"):
            reason = token
        elif token == "pow":
            args = arguments(text, match.end(), ",")
            if args and nonnegative(args[0]):
                continue
            reason = "pow base may be negative"
        elif token == "for":
            parts = arguments(text, match.end(), ";")
            if len(parts) == 3:
                bound = re.fullmatch(r"\w+\s*(?:<=?|>=?)\s*(\w+)", parts[1])
                if bound and (bound[1] in constants or re.fullmatch(r"\d+u?", bound[1])):
                    continue
            reason = "unverified loop bound"
        elif token == "while":
            reason = "unverified loop bound"
        yield text.count("\n", 0, match.start()) + 1, reason


def main():
    files = sorted(ROOT.rglob("*.gdshader"))
    warnings = 0
    print(f"{'Shader':52} Line  Review")
    for path in files:
        for line, reason in scan(path.read_text(encoding="utf-8-sig")):
            warnings += 1
            print(f"{path.relative_to(ROOT).as_posix():52} {line:4}  {reason}")
    print(f"{len(files)} shaders scanned | {warnings} warnings")


if __name__ == "__main__":
    main()
