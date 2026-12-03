# App Store product page header

One image, `header.png`, for the Header and Search Results tab in App Store Connect. Apple added
the product page header in October 2026 for iOS and iPadOS 27 and later. Without one the page
shows the screenshots as before, so this is an addition rather than a fix.

```
/path/to/iamjarl-strategy/.venv/bin/python scripts/appstore_header.py
/path/to/iamjarl-strategy/.venv/bin/python scripts/appstore_header.py --guides
```

The first writes `header.png`, the second writes `header-guides.png` with the safe area drawn on
top. The guides render is for review only and never goes to App Store Connect. Pillow is the only
dependency, and the hub's virtual environment has it.

## The idea

The photo stays, the file does not. One drawn photo above a gauge whose cells are mostly empty,
with a lime mark on the photo's own corner.

**The gauge is cells, not a filled track.** A track with a marker sitting at the boundary reads as
a scrubber or a slider, and on a photo app that points at video. The first pass was exactly that,
and the hub caught it before the upload. Cells cannot be dragged, so they read as an amount.

**One photo, because there is only ever one.** A before and after pair would put two copies of the
same picture on the page, and the thing this app does that others do not is replace the original
in place. The picture is also drawn at the same size in both halves of the idea, because the app
changes the file and never the image: no crop, no resize. A header that showed a photo shrinking
would promise the wrong thing.

Drawn rather than screenshotted, so it stays sharp at full size, and free of text, so one image
serves all five store languages. If a line is ever added it has to be localized for every one of
them, and the voice rules that govern the screenshots govern it too.

## The rules it has to meet

| | |
|---|---|
| Size | 3840 x 1646 pixels, PNG, no alpha channel |
| Safe area | 1646 x 661 at x 1097, y 493, from Apple's creative assets specifications |
| Identity | The light identity of `../screenshots/README.md`: ground `#F1F0F6`, text `#1C1B22`, olive `#4A5900`, lime `#D0FF00` only behind black |
| Content | No price, no URL, no copyright symbol, no other platform, no Apple recognition, fit for a 4+ rating |

**Everything that has to be seen sits inside the safe area, and the script checks it.** Devices
crop the full width differently, so the ground, the glow and the faint cards near the edges are
allowed to go. The card, the bar and the marker are not, and the render stops with an error if a
change to the sizes pushes one of them out. Check it by eye in the guides render as well.

**The alpha channel is the one that gets a header rejected.** `sips -g pixelWidth -g pixelHeight
-g hasAlpha header.png` has to report 3840, 1646 and no alpha before the upload.

## Where it goes

App Store Connect, Asset Library, Header and Search Results. The header is reviewed on its own,
and an approved one can be published on the version that is already live, so it does not wait for
a release. The Search Results asset is deliberately left out: it takes the place of the
screenshots in search results, which is a separate decision.
