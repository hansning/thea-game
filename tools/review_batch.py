#!/usr/bin/env python3
"""Contact sheets for Codex to judge, and its verdicts back again.

tools/draw_batch.py --backend comfy calls this by itself after each batch. It
lays the paintings on numbered sheets (16 to a sheet) and pushes them to the
"art-review" branch on GitHub, never to main:

    review/<batch-id>/sheet_01.jpg   numbered pictures
    review/<batch-id>/index.csv      id, name, kind, original file

Codex reads AGENTS.md, looks at the sheets and sends back
review/<batch-id>/verdicts.csv in a pull request. Then:

    python3 tools/pack_painted.py --verdicts <batch-id>

By hand, only if something went wrong:
    python3 tools/review_batch.py push <batch-id>       try the upload again
    python3 tools/review_batch.py verdicts <batch-id>   fetch and count verdicts

The upload builds its commit without switching branches or touching any file
in the working folder, so Hans's own edits are safe. Local copies stay in
build/review/<batch-id>/ (not committed).
"""
import argparse
import csv
import io
import json
import os
import re
import subprocess
import sys
import tempfile
from datetime import datetime

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOCAL = os.path.join(ROOT, "build", "review")
BRANCH = "art-review"
# Sent along with every batch, so Codex has its rules on this branch too.
GUIDES = ("AGENTS.md", "docs/style_reference_from_hans.png")
COLUMNS, ROWS = 4, 4
PICTURE, LABEL, GAP = 480, 58, 8
INDEX_FIELDS = ["id", "name", "kind", "sheet", "file", "row"]


def check_id(batch_id):
    if not re.fullmatch(r"[a-z0-9][a-z0-9_-]*", batch_id):
        raise ValueError(f"'{batch_id}' isn't a batch id")
    return batch_id


def git(*args, env=None, data=None, text=True):
    result = subprocess.run(["git", *args], cwd=ROOT, input=data, capture_output=True,
                            env={**os.environ, **(env or {})})
    if result.returncode:
        raise RuntimeError(f"git {args[0]} failed: {result.stderr.decode(errors='replace').strip()[-400:]}")
    return result.stdout.decode("utf-8-sig").strip() if text else result.stdout


def draw_sheets(entries, folder):
    """entries: index rows. Writes sheet_01.jpg and so on."""
    big, small = ImageFont.load_default(26), ImageFont.load_default(15)
    per_sheet = COLUMNS * ROWS
    for first in range(0, len(entries), per_sheet):
        group = entries[first:first + per_sheet]
        rows = (len(group) + COLUMNS - 1) // COLUMNS
        sheet = Image.new("RGB", (COLUMNS * (PICTURE + GAP) + GAP, rows * (PICTURE + LABEL + GAP) + GAP), "white")
        pen = ImageDraw.Draw(sheet)
        for i, entry in enumerate(group):
            x = GAP + (i % COLUMNS) * (PICTURE + GAP)
            y = GAP + (i // COLUMNS) * (PICTURE + LABEL + GAP)
            with Image.open(os.path.join(ROOT, entry["file"])) as source:
                picture = source.convert("RGBA")
            picture.thumbnail((PICTURE, PICTURE), Image.Resampling.LANCZOS)
            cell = Image.new("RGBA", (PICTURE, PICTURE), (255, 255, 255, 255))
            cell.alpha_composite(picture, ((PICTURE - picture.width) // 2, (PICTURE - picture.height) // 2))
            sheet.paste(cell.convert("RGB"), (x, y + LABEL))
            pen.rectangle((x, y, x + PICTURE - 1, y + LABEL + PICTURE - 1), outline=(150, 150, 150))
            pen.text((x + 6, y + 3), f"{entry['id']}  {entry['name']}", "black", big)
            pen.text((x + 6, y + 36), entry["file"], (90, 90, 90), small)
        sheet.save(os.path.join(folder, entries[first]["sheet"]), quality=88)


def make(painted, label, settings):
    """painted: (path, row name, kind) for each picture. Returns the batch id.
    settings (matrix, lora) are kept so the redo command matches."""
    slug = re.sub(r"[^a-z0-9]+", "-", label.lower()).strip("-")[:40] or "batch"
    batch_id = f"{datetime.now():%Y-%m-%d-%H%M}-{slug}"
    folder = os.path.join(LOCAL, batch_id)
    os.makedirs(folder, exist_ok=True)
    entries = []
    for number, (path, row, kind) in enumerate(painted, 1):
        entries.append({
            "id": f"{number:02}", "name": os.path.splitext(os.path.basename(path))[0], "kind": kind,
            "sheet": f"sheet_{(number - 1) // (COLUMNS * ROWS) + 1:02}.jpg",
            "file": os.path.relpath(path, ROOT), "row": row})
    draw_sheets(entries, folder)
    with open(os.path.join(folder, "index.csv"), "w", newline="", encoding="utf-8") as out:
        writer = csv.DictWriter(out, INDEX_FIELDS)
        writer.writeheader()
        writer.writerows(entries)
    with open(os.path.join(folder, "batch.json"), "w", encoding="utf-8") as out:
        json.dump(settings, out, indent=2)
    return batch_id


def remote_tip(branch):
    """The branch's latest commit on GitHub, or None if it doesn't exist."""
    if not git("ls-remote", "--heads", "origin", f"refs/heads/{branch}"):
        return None
    git("fetch", "-q", "origin", f"+refs/heads/{branch}:refs/remotes/origin/{branch}")
    return git("rev-parse", f"refs/remotes/origin/{branch}")


def push(batch_id):
    """Commit the batch's sheets on the review branch and send it to GitHub."""
    folder = os.path.join(LOCAL, check_id(batch_id))
    files = {f"review/{batch_id}/{name}": os.path.join(folder, name)
             for name in sorted(os.listdir(folder))
             if name in ("index.csv", "batch.json") or re.fullmatch(r"sheet_\d+\.jpg", name)}
    files.update({name: os.path.join(ROOT, name) for name in GUIDES
                  if os.path.isfile(os.path.join(ROOT, name))})
    for attempt in range(3):
        base = remote_tip(BRANCH) or remote_tip("main")
        with tempfile.TemporaryDirectory() as temp:
            # a separate index: the real one, and the files, are left alone
            env = {"GIT_INDEX_FILE": os.path.join(temp, "index")}
            git("read-tree", base, env=env)
            for name, path in files.items():
                blob = git("hash-object", "-w", path)
                git("update-index", "--add", "--cacheinfo", f"100644,{blob},{name}", env=env)
            tree = git("write-tree", env=env)
        if tree == git("rev-parse", f"{base}^{{tree}}"):
            return   # already there
        commit = git("commit-tree", tree, "-p", base, "-m",
                     f"Art review sheets: {batch_id}\n\nCo-Authored-By: Claude Code <noreply@anthropic.com>")
        try:
            git("push", "-q", "origin", f"{commit}:refs/heads/{BRANCH}")   # never forced
            return
        except RuntimeError:
            if attempt == 2:   # someone else pushed in between: start from their commit
                raise


def after_batch(painted, label, settings):
    """Called by draw_batch.py. A failed upload never spoils a finished batch."""
    try:
        batch_id = make(painted, label, settings)
    except (OSError, ValueError) as error:
        print(f"Couldn't make the review sheets: {error}", file=sys.stderr)
        return
    try:
        push(batch_id)
        print(f"Review sheets pushed: branch {BRANCH}, review/{batch_id}/")
    except (OSError, RuntimeError) as error:
        print(f"Review sheets are in build/review/{batch_id}/ but the upload failed ({error}).\n"
              f"Try again: python3 tools/review_batch.py push {batch_id}", file=sys.stderr)


def fetch_verdicts(batch_id):
    """The newest verdicts.csv for this batch on any GitHub branch, so it works
    whether or not Codex's pull request has been merged."""
    name = f"review/{check_id(batch_id)}/verdicts.csv"
    git("fetch", "-q", "--prune", "origin", "+refs/heads/*:refs/remotes/origin/*")
    found = []
    for ref in git("for-each-ref", "--format=%(refname)", "refs/remotes/origin").splitlines():
        if git("ls-tree", ref, "--", name):
            found.append((int(git("log", "-1", "--format=%ct", ref, "--", name)), ref))
    if not found:
        raise ValueError(f"no verdicts for {batch_id} on GitHub yet")
    ref = max(found)[1]
    print(f"Verdicts from {ref.replace('refs/remotes/origin/', 'branch ')}")
    return git("show", f"{ref}:{name}")


def load_index(batch_id):
    path = os.path.join(LOCAL, check_id(batch_id), "index.csv")
    if os.path.isfile(path):
        with open(path, encoding="utf-8") as source:
            text = source.read()
    else:
        text = git("show", f"refs/remotes/origin/{BRANCH}:review/{batch_id}/index.csv")
    entries = list(csv.DictReader(io.StringIO(text)))
    raw = os.path.join(ROOT, "art_raw") + os.sep
    for entry in entries:
        if not os.path.abspath(os.path.join(ROOT, entry["file"])).startswith(raw):
            raise ValueError(f"id {entry['id']}: {entry['file']} isn't in art_raw/")
    return entries


def judge(entries, text):
    """Match verdicts to the index. Returns (keepers, redos, not judged); each
    redo has its short reason added. Anything that doesn't line up is an error,
    so a mixed-up number can't pack the wrong picture."""
    by_id = {int(e["id"]): e for e in entries}
    keep, redo, seen, problems = [], [], set(), []
    for line, row in enumerate(csv.DictReader(io.StringIO(text), skipinitialspace=True), 2):
        row = {(k or "").strip().lower(): (v or "").strip() for k, v in row.items() if isinstance(v, (str, type(None)))}
        number = int(row["id"]) if row.get("id", "").isdecimal() else None
        entry = by_id.get(number)
        verdict = row.get("verdict", "").lower()
        if not entry:
            problems.append(f"line {line}: no picture with id '{row.get('id', '')}'")
        elif row.get("name") != entry["name"]:
            problems.append(f"line {line}: id {entry['id']} is {entry['name']}, not '{row.get('name', '')}'")
        elif number in seen:
            problems.append(f"line {line}: id {entry['id']} is judged twice")
        elif verdict not in ("keep", "redo"):
            problems.append(f"line {line}: verdict must be keep or redo, not '{verdict}'")
        else:
            seen.add(number)
            reason = "".join(c for c in row.get("reason", "") if c.isprintable())[:80]
            (keep if verdict == "keep" else redo).append({**entry, "reason": reason})
    if problems:
        raise ValueError("verdicts.csv has problems:\n  " + "\n  ".join(problems))
    return keep, redo, [e for n, e in by_id.items() if n not in seen]


def load_verdicts(source):
    """source: a batch id (fetched from GitHub) or a path to a verdicts.csv in
    a review/<batch-id>/ folder. Returns (batch id, keepers, redos, not judged)."""
    if source.endswith(".csv"):
        batch_id = os.path.basename(os.path.dirname(os.path.abspath(source)))
        with open(source, encoding="utf-8-sig") as handle:
            text = handle.read()
    else:
        batch_id, text = source, fetch_verdicts(source)
    return (batch_id, *judge(load_index(batch_id), text))


def report(batch_id, keep, redo, missing):
    print(f"{batch_id}: {len(keep)} keep, {len(redo)} redo"
          + (f", {len(missing)} not judged ({', '.join(e['id'] for e in missing)})" if missing else ""))
    for entry in redo:
        print(f"  redo {entry['id']} {entry['name']}: {entry['reason']}")
    # A sprite with one good version (name_v2) doesn't need painting again.
    kept = {e["row"] for e in keep}
    names = list(dict.fromkeys(e["row"] for e in redo if e["row"] not in kept))
    if names:
        path = os.path.join(LOCAL, batch_id, "batch.json")
        settings = {}
        if os.path.isfile(path):
            with open(path, encoding="utf-8") as source:
                settings = json.load(source)
        extra = "".join(f" --{key} {settings[key]}" for key in ("matrix", "lora") if settings.get(key))
        print("Next batch:\n  python3 tools/draw_batch.py --backend comfy --redo --new-seeds"
              f"{extra} --only {','.join(names)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("action", choices=("push", "verdicts"))
    parser.add_argument("batch_id")
    args = parser.parse_args()
    try:
        if args.action == "push":
            push(args.batch_id)
            print(f"Pushed to {BRANCH}: review/{args.batch_id}/")
        else:
            report(*load_verdicts(args.batch_id))
    except (OSError, ValueError, RuntimeError) as error:
        raise SystemExit(str(error))


if __name__ == "__main__":
    main()
