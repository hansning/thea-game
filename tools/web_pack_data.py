#!/usr/bin/env python3
"""tools/web_pack_data.py: used by make-web.sh. Puts game.data inside
game-data.js and game-data-2.js (as base64 text, half in each) and patches game.js
to read it from there. Two files because Claude's artifact pages refuse any file
over 32 MiB; together they leave room for the game to grow to about twice that."""
import base64
import os
import sys

web = sys.argv[1]
data = open(os.path.join(web, "game.data"), "rb").read()
text = base64.b64encode(data).decode("ascii")
half = len(text) // 2
LIMIT = 32 * 1024 * 1024  # the biggest single file an artifact page can hold
for name, part, sign in (("game-data.js", text[:half], "="), ("game-data-2.js", text[half:], "+=")):
    assert len(part) + 100 < LIMIT, name + " is too big to publish: split the data into more files"
    with open(os.path.join(web, name), "w") as f:
        f.write("window.THEA_GAME_DATA %s \"%s\";\n" % (sign, part))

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
print("Packed %d bytes of game data into game-data.js and game-data-2.js" % len(data))
