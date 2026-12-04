#!/usr/bin/env python3
"""tools/web_pack_data.py: used by make-web.sh. Puts game.data inside
game-data.js (as base64 text) and patches game.js to read it from there."""
import base64
import os
import sys

web = sys.argv[1]
data = open(os.path.join(web, "game.data"), "rb").read()
with open(os.path.join(web, "game-data.js"), "w") as f:
    f.write("window.THEA_GAME_DATA = \"%s\";\n" % base64.b64encode(data).decode("ascii"))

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
print("Packed %d bytes of game data into game-data.js" % len(data))
