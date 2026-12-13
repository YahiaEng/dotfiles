"""Merge generated workbench keys into a JSON-with-comments settings file."""
import json
import os
from pathlib import Path
import re
import tempfile

# Replace comments and trailing commas with whitespace of the same width so
# JSONDecoder positions still index the original file, including Unicode.
LEXEME = re.compile(r'"(?:\\.|[^"\\])*"|//[^\r\n]*|/\*[\s\S]*?\*/')
TRAILING = re.compile(r'"(?:\\.|[^"\\])*"|,(?=\s*[}\]])')
DECODER = json.JSONDecoder()
REMOVE = object()


def mask(match):
    s = match[0]
    return s if s.startswith('"') else re.sub(r'[^\r\n]', ' ', s)


def clean(source):
    return TRAILING.sub(mask, LEXEME.sub(mask, source))


def settings(path):
    return json.loads(clean(path.read_text())) if path.is_file() else {}


def skip(text, i):
    while i < len(text) and text[i].isspace():
        i += 1
    return i


def edits(source, parsed, at, patch):
    """Yield nonoverlapping edits for just the requested object members."""
    i = skip(parsed, at + 1)
    members = {}
    previous_comma = None
    while parsed[i] != '}':
        key_start = i
        key, i = DECODER.raw_decode(parsed, i)
        start = skip(parsed, skip(parsed, i) + 1)
        value, end = DECODER.raw_decode(parsed, start)
        i = skip(parsed, end)
        members[key] = start, end, value, key_start, previous_comma, i
        previous_comma = i
        if parsed[i] == ',':
            i = skip(parsed, i + 1)

    missing = {}
    for key, value in patch.items():
        if key not in members:
            if value is not REMOVE:
                missing[key] = value
            continue
        start, end, old, key_start, previous, after = members[key]
        if value is REMOVE:
            yield key_start, end, ""
            if parsed[after] == ",":
                yield after, after + 1, ""
            else:
                # A trailing comma may have been masked for JSONDecoder.
                raw = LEXEME.sub(mask, source[end:after])
                comma = raw.find(",")
                if comma >= 0:
                    yield end + comma, end + comma + 1, ""
                elif previous is not None:
                    yield previous, previous + 1, ""
        elif isinstance(old, dict) and isinstance(value, dict):
            yield from edits(source, parsed, start, value)
        elif old != value:
            yield start, end, json.dumps(value, ensure_ascii=False)
    if missing:
        # Insert before existing keys. Their comments, spelling, indentation
        # and any trailing comma remain intact.
        indent = re.match(r'[ \t]*', source[source.rfind('\n', 0, at) + 1:])[0]
        chunk = json.dumps(missing, indent=4, ensure_ascii=False)[2:-2]
        lines = '\n'.join(indent + line for line in chunk.splitlines())
        yield at + 1, at + 1, '\n' + lines + (',' if any(patch.get(k) is not REMOVE for k in members) else '\n' + indent)


def merge(path, generated, appearance):
    source = path.read_text() if path.exists() else '{}\n'
    parsed = clean(source)
    current = json.loads(parsed)
    if not isinstance(current, dict):
        raise ValueError("VSCodium settings must be an object")
    # Preserve a user selection made between the last Pixel render and restoration.
    if appearance.get("restoreWidgets") and current.get("workbench.productIconTheme") == "atlas-pixel":
        generated["workbench.productIconTheme"] = appearance.get("iconsBefore") or REMOVE
    changes = sorted(edits(source, parsed, skip(parsed, 0), generated), reverse=True)
    if not changes:
        return
    for a, b, replacement in changes:
        source = source[:a] + replacement + source[b:]
    json.loads(clean(source))
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode='w', dir=path.parent, delete=False) as output:
        output.write(source)
    os.replace(output.name, path)


if __name__ == "__main__":
    state = Path.home() / '.local/state/theme'
    merge(Path.home() / '.config/VSCodium/User/settings.json', settings(state / 'vscodium.json'),
          settings(state / 'appearance.json'))
