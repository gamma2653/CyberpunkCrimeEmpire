#!/usr/bin/env python3
"""Finds redscript that compiles and then gives wrong values in the game.

    python tools/lint-redscript.py              every .reds under mod/ and addons/
    python tools/lint-redscript.py a.reds dir   these files and folders
    python tools/lint-redscript.py --self-test  does it still find what it should?

Found in game, more than once: an array that is counted, searched, changed or indexed
straight off the call that made it.

    ArraySize(this.GetJobs())            let jobs = this.GetJobs();
    ArrayContains(Config.Rivals(), x)    let rivals = Config.Rivals();
    this.GetList()[0]                    let list = this.GetList();

The left column is wrong at runtime, the right one is the cure: a local first. So is a
field of a struct read off a call (w.GetScale().Y). That one needs the types to tell from
a field of an object, which is fine (sys.FindGang(id).name), so only X, Y, Z and W are
looked for: the vectors and quaternions it was found with.

A line that is right as it stands can end with  // lint: ok  and is left alone.
Python 3, standard library only. Exit code 1 when something is found, or when there is no
file to look at.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT = ["mod", "addons"]
ARRAY_CALL = re.compile(r"\bArray[A-Z]\w*\s*\(")
INDEXED_CALL = re.compile(r"\)\s*\[")
STRUCT_FIELD = re.compile(r"\)\s*\.\s*[XYZW]\b(?!\s*\()")
ALLOW = re.compile(r"//\s*lint:\s*ok\b")


def blank(text):
    """The text with strings and comments spaced out: every other character stays where it was."""
    out = []
    i, n = 0, len(text)
    while i < n:
        two = text[i:i + 2]
        if two == "//":
            end = text.find("\n", i)
            end = n if end == -1 else end
            out.append(" " * (end - i))
            i = end
        elif two == "/*":
            end = text.find("*/", i + 2)
            end = n if end == -1 else end + 2
            out.append(re.sub(r"[^\n]", " ", text[i:end]))
            i = end
        elif text[i] == '"':
            j = i + 1
            while j < n and text[j] != '"' and text[j] != "\n":
                j += 2 if text[j] == "\\" else 1
            j = min(j + 1, n)
            out.append('"' + " " * (j - i - 2) + '"' if j - i >= 2 else text[i:j])
            i = j
        else:
            out.append(text[i])
            i += 1
    return "".join(out)


def first_argument(code, start):
    """What stands between the ( at start - 1 and the first , or ) on its own level."""
    depth = 0
    for i in range(start, len(code)):
        c = code[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            if depth == 0:
                return code[start:i]
            depth -= 1
        elif c == "," and depth == 0:
            return code[start:i]
    return code[start:]


def problems(text):
    """(line number, what is wrong) for each place found."""
    code = blank(text)
    lines = text.split("\n")
    found = []

    def add(position, why):
        line = code.count("\n", 0, position)
        if not ALLOW.search(lines[line]):
            found.append((line + 1, why))

    for match in ARRAY_CALL.finditer(code):
        argument = first_argument(code, match.end())
        if "(" in argument:
            name = match.group(0).rstrip("( \t")
            add(match.start(), f"{name} straight off a call ({' '.join(argument.split())}): put the array in a local first")
    for match in INDEXED_CALL.finditer(code):
        add(match.start(), "a call's result is indexed: put it in a local first")
    for match in STRUCT_FIELD.finditer(code):
        add(match.start(), "a struct's field is read off a call: put the struct in a local first")
    return sorted(set(found))


def files(arguments):
    for argument in arguments:
        path = Path(argument)
        path = path if path.is_absolute() else ROOT / path
        if path.is_dir():
            yield from sorted(path.rglob("*.reds"))
        elif path.exists():
            yield path
        else:
            sys.exit(f"Not found: {argument}")


WRONG = [
    "return ArraySize(this.GetWars()) > 0;",
    "if ArrayContains(CETerritory.Rivals(), a + \":\" + b) { }",
    "let i = ArrayFindFirst(CETerritory.Borders(), pair);",
    "ArrayPush(this.GetList(), x);",
    "let room = n < 2 && ArraySize( this.WarsOf(a) ) < 2;",
    "let first = this.GetList()[0];",
    "let y = w.GetScale().Y;",
    "ArraySize(sys.Find(\"a(b\").items)",
]
RIGHT = [
    "let wars = this.GetWars(); return ArraySize(wars) > 0;",
    "if ArrayContains(first.rivalFactions, b) { }",
    "ArrayPush(keys, this.WarKey(name, slot));",
    "let n = ArraySize(this.m_list) + this.Count();",
    "let name = this.FindGang(first).name;",
    "let y = scale.Y; let z = w.GetScale().Yaw();",
    "// ArraySize(this.GetWars()) is wrong at runtime",
    "this.Say(\"ArraySize(this.GetWars())\");",
    "let labels: array<String> = [this.Price(\"a\", b), \"c\"];",
    "return ArraySize(this.GetWars()) > 0;   // lint: ok",
    "/* this.GetList()[0] */ let a = list[this.Index()];",
]


def self_test():
    failed = [f"not found: {line}" for line in WRONG if not problems(line)]
    failed += [f"found where nothing is wrong: {line}" for line in RIGHT if problems(line)]
    many = problems("let a = 1;\n\nreturn ArraySize(this.GetWars());\n")
    if [line for line, _ in many] != [3]:
        failed.append(f"the line number is wrong: {many}")
    for line in failed:
        print(line)
    print(f"self-test: {len(WRONG) + len(RIGHT) + 1 - len(failed)} of {len(WRONG) + len(RIGHT) + 1} passed")
    return 1 if failed else 0


def main(arguments):
    if arguments == ["--self-test"]:
        return self_test()
    count = 0
    checked = 0
    for path in files(arguments or DEFAULT):
        checked += 1
        for line, why in problems(path.read_text(encoding="utf-8")):
            shown = path.relative_to(ROOT).as_posix() if path.is_relative_to(ROOT) else str(path)
            print(f"{shown}:{line}: {why}")
            count += 1
    if not checked:
        print("No .reds file to check")
        return 1
    print(f"{checked} files, {count} to fix" if count else f"{checked} files, nothing found")
    return 1 if count else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
