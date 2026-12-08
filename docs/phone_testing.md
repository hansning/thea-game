# Phone testing

## Browser on iPhone or Android

After the pull request is merged, rebuild and republish the browser version. Open the
private Thea link on the phone, tap to start, and rotate the phone both ways. Tap a spot
to walk there, try a nearby target, and use the buttons in the bars.

## Android LÖVE app

Run `bash tools/make-love.sh` to create `build/thea.love`. Install the LÖVE 11.5 app on
Android, copy `thea.love` to the phone, and open it with LÖVE.

## Mac touch simulation

Run `love .`, press F2 to turn on touch mode, and resize the window tall and wide. Check
that the buttons fit in the bars, tap a spot to walk there, tap next to Thea to use the
target, and use the bar buttons to open and navigate menus.

## Not done

An iPhone LÖVE app needs Xcode and Apple developer setup. Phone browser, Android app, and
R36 handheld play-tests still need to be done on the actual devices.
