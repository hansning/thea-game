"""tools/tables.py: the spreadsheet side of tools/tables.lua.

Run from the repo folder, after `lua tools/tables.lua`:

  python3 tools/tables.py xlsx
      Makes build/tables/thea_data.xlsx: one tab per table, ready to bring into
      the "Thea data" spreadsheet.

  python3 tools/tables.py diff build/tables/sheet.json
      Compares the spreadsheet (saved as JSON: {"Tab name": [[header...], [row...]]})
      with the files, and lists every cell Hans changed, by tab, ID and column.
      Claude then makes those changes in data/ or research/ by hand.
"""
import json
import sys

TABLES = "build/tables/tables.json"

# Friendlier column titles. Anything not listed shows its field name split up:
# "daysToHarvest" -> "Days to harvest".
LABELS = {"id": "ID", "sell": "Stand price $", "unit": "Sold by the", "per": "How many in one",
          "worth": "Worth each (formula) $", "packet": "Seed packet $",
          "seeds": "Seeds per packet", "realDays": "Real days to harvest",
          "growHours": "Game hours to grow", "priceCAD": "Price (CAD)", "latin": "Latin name"}


def label(field):
    if field in LABELS:
        return LABELS[field]
    out = ""
    for ch in field:
        out += (" " + ch.lower()) if ch.isupper() else ch
    return out[0].upper() + out[1:]


def load():
    with open(TABLES) as f:
        return json.load(f)


def cell_text(v):
    """Make a cell comparable: numbers as short text, blanks as ''."""
    if v is None:
        return ""
    if isinstance(v, bool):
        return "yes" if v else "no"
    if isinstance(v, float) and v == int(v):
        v = int(v)
    if isinstance(v, (int, float)):
        return ("%.4g" % v) if isinstance(v, float) else str(v)
    return str(v).strip()


def make_xlsx(path="build/tables/thea_data.xlsx"):
    from openpyxl import Workbook
    from openpyxl.styles import Alignment, Font
    from openpyxl.utils import get_column_letter
    from openpyxl.worksheet.table import Table, TableStyleInfo

    wb = Workbook()
    wb.remove(wb.active)
    for t in load():
        ws = wb.create_sheet(t["title"])
        fields = t["fields"]
        ws.append([label(f) for f in fields])
        for row in t["rows"]:
            ws.append([row.get(f) for f in fields])
        # every text cell stays text (so "3 to 5" never turns into a date)
        for r in ws.iter_rows(min_row=2):
            for c in r:
                if isinstance(c.value, str):
                    c.data_type = "s"
        last = get_column_letter(len(fields))
        tab = Table(displayName="t_" + t["id"], ref="A1:%s%d" % (last, len(t["rows"]) + 1))
        tab.tableStyleInfo = TableStyleInfo(name="TableStyleLight1", showRowStripes=False)
        ws.add_table(tab)
        ws.freeze_panes = "B2"
        for i, f in enumerate(fields, start=1):
            col = get_column_letter(i)
            longest = max([len(label(f))] + [len(cell_text(r.get(f))) for r in t["rows"]])
            wide = longest > 40
            ws.column_dimensions[col].width = 44 if wide else max(8, min(longest + 2, 24))
            if wide:
                for r in range(2, len(t["rows"]) + 2):
                    ws["%s%d" % (col, r)].alignment = Alignment(wrap_text=True, vertical="top")
        ws["A1"].font = Font(bold=True)
    wb.save(path)
    print("Wrote", path)


def diff(sheet_path):
    with open(sheet_path) as f:
        sheet = json.load(f)
    changes = 0
    for t in load():
        grid = sheet.get(t["title"])
        if grid is None:
            print("Tab missing from the sheet:", t["title"])
            continue
        header = [cell_text(h) for h in grid[0]]
        if "ID" not in header:
            print("No ID column in", t["title"], "- can't match rows")
            continue
        idcol = header.index("ID")
        mine = {r["id"]: r for r in t["rows"]}
        titles = {label(f): f for f in t["fields"]}
        seen = set()
        for line in grid[1:]:
            line = list(line) + [None] * (len(header) - len(line))
            rid = cell_text(line[idcol])
            if not rid:
                if any(cell_text(v) for v in line):
                    print("[%s] a row with no ID (new entry?): %s" % (t["title"], line))
                    changes += 1
                continue
            seen.add(rid)
            old = mine.get(rid)
            if old is None:
                print("[%s] new row %s" % (t["title"], rid))
                changes += 1
                continue
            for i, h in enumerate(header):
                f = titles.get(h)
                if f is None or f == "id":
                    continue
                a, b = cell_text(old.get(f)), cell_text(line[i])
                if a != b:
                    print("[%s] %s  %s:  %r  ->  %r" % (t["title"], rid, f, a, b))
                    changes += 1
            for h in header:
                if h and h not in titles:
                    pass  # a column Hans added: reported once below
        for rid in mine:
            if rid not in seen:
                print("[%s] row %s was deleted in the sheet" % (t["title"], rid))
                changes += 1
        extra = [h for h in header if h and h not in titles]
        if extra:
            print("[%s] new columns: %s" % (t["title"], ", ".join(extra)))
            changes += 1
    print("%d change(s)" % changes)


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "xlsx":
        make_xlsx()
    elif len(sys.argv) >= 3 and sys.argv[1] == "diff":
        diff(sys.argv[2])
    else:
        print(__doc__)
