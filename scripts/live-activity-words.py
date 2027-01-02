#!/usr/bin/env python3
"""Writes the words of the Live Activity's card as Swift, in the app's languages.

The card is drawn by a widget extension, which cannot call SGL: that is the tweak's, and its tables are too large for
an extension that needs some three dozen words of them. So this takes the text inside each `word(…)` of
extension/LiveActivity/LiveActivityWidget.swift and writes its line of every table in tweak/Sources/Core/Languages as
`cardWords`, by language code. It fails when a table has no line for one. scripts/build-extension.sh runs it for each
build, and scripts/check.sh without an output, to check only.

Usage: live-activity-words.py [out.swift]
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
WIDGET = ROOT / 'extension' / 'LiveActivity' / 'LiveActivityWidget.swift'
TABLES = ROOT / 'tweak' / 'Sources' / 'Core' / 'Languages'
PAIR = re.compile(r'\s*("(?:[^"\\]|\\.)*"), ("(?:[^"\\]|\\.)*"),\s*')
# Where the tables' word is too long for a button of the card, which is about 60 points wide.
SHORT = {
    'de': {'Next': 'Weiter', 'Shuffle': 'Zufall'},
    'fr': {'Shuffle': 'Aléatoire'},
    'it': {'Shuffle': 'Casuale'},
    'pl': {'Shuffle': 'Losowo'},
    'ru': {'Play': 'Играть', 'Shuffle': 'Вперемешку'},
    'vi': {'Shuffle': 'Ngẫu nhiên'},
}
TEXT = re.compile(r'"(?:[^"\\]|\\.)*"')


def words(source):
    """Every string inside a word(…) call, both of `a ? "On" : "Off"` included."""
    found = set()
    for call in re.finditer(r'\bstate\.word\(', source):
        at, depth = call.end(), 1
        while depth:
            text = TEXT.match(source, at)
            if text:
                found.add(json.loads(text.group()))
                at = text.end()
                continue
            depth += {'(': 1, ')': -1}.get(source[at], 0)
            at += 1
    return sorted(found)


def main():
    english, errors = words(WIDGET.read_text(encoding='utf-8')), []
    if not english:
        sys.exit(f'live-activity-words: no word(…) in {WIDGET}')
    lines = ['// Written by scripts/live-activity-words.py. Do not edit.', 'let cardWords: [String: [String: String]] = [']
    tables = sorted(TABLES.glob('*.m'))
    for path in tables:
        pairs = (PAIR.fullmatch(line) for line in path.read_text(encoding='utf-8').splitlines())
        table = {json.loads(pair[1]): json.loads(pair[2]) for pair in pairs if pair}
        table.update(SHORT.get(path.stem, {}))
        errors += [f'{path.name}: no line for "{word}", which the Live Activity shows' for word in english if word not in table]
        lines.append(f'    {json.dumps(path.stem.replace("_", "-"))}: [')
        lines += [f'        {json.dumps(word)}: {json.dumps(table.get(word, word), ensure_ascii=False)},' for word in english]
        lines.append('    ],')
    if errors:
        sys.exit('\n'.join(f'live-activity-words: {error}' for error in errors))
    if len(sys.argv) > 1:
        pathlib.Path(sys.argv[1]).write_text('\n'.join(lines + [']', '']), encoding='utf-8')
    print(f'live-activity-words: {len(english)} words in {len(tables)} languages')


if __name__ == '__main__':
    main()
