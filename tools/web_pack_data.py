#!/usr/bin/env python3
"""tools/web_pack_data.py: used by make-web.sh. Puts game.data inside
game-data.js, game-data-2.js and game-data-3.js (as base64 text, a third in each) and
patches game.js to read it from there. Three files because Claude's artifact pages refuse
any file over 32 MiB, and any one update over 64 MiB. web/index.html loads all three."""
import base64
import os
import sys

web = sys.argv[1]
data = open(os.path.join(web, "game.data"), "rb").read()
text = base64.b64encode(data).decode("ascii")
FILES = ("game-data.js", "game-data-2.js", "game-data-3.js")
LIMIT = 32 * 1024 * 1024  # the biggest single file an artifact page can hold
UPDATE = 64 * 1024 * 1024  # the most one update can send
part = -(-len(text) // len(FILES))
assert part + 100 < LIMIT, "the game data is too big to publish: split it into more files"
for i, name in enumerate(FILES):
    with open(os.path.join(web, name), "w") as f:
        f.write("window.THEA_GAME_DATA %s \"%s\";\n" % ("+=" if i else "=", text[i * part:(i + 1) * part]))

path = os.path.join(web, "game.js")
js = open(path).read()
hook = "fetchRemotePackage(packageName, packageSize, callback, errback) {"
assert hook in js, "love.js changed: can't find fetchRemotePackage in game.js"
js = js.replace(hook, hook + """
      if (window.THEA_GAME_DATA) {  // added by tools/web_pack_data.py
        var s = atob(window.THEA_GAME_DATA), a = new Uint8Array(s.length);
        for (var i = 0; i < s.length; i++) a[i] = s.charCodeAt(i);
        setTimeout(function () { callback(a.buffer); }, 0);
        return;
      }""", 1)
open(path, "w").write(js)
print("Packed %d bytes of game data into %d files" % (len(data), len(FILES)))
total = sum(os.path.getsize(os.path.join(web, n)) for n in os.listdir(web) if n != "game.data")
print("The page is %.1f MB in all" % (total / 1e6))
if total > UPDATE:
    print("That's more than one update can send (64 MiB): send the files in two goes.")
