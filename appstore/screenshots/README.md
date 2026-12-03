# App Store screenshots

Two stages. `raw/` (iPhone) and `raw-ipad/` hold the plain simulator captures; `6.9-inch/`,
`6.3-inch/` and `13-inch-ipad/` hold the composed posters, and those are what gets uploaded.

Composition uses the hub's `tools/appstore_screenshots.py`, which puts the screen on the brand
ground with a caption and reads the accent from the design system. An uncaptioned UI shot asks
the shopper to work out what they are looking at, which is the standard in `DESIGN.md`.

## The whole set comes from one manifest

[`manifest.json`](manifest.json) holds every slot, caption, subline and sticker, so the three
sizes cannot drift apart. Render the lot with one command:

```
/path/to/iamjarl-strategy/.venv/bin/python \
  /path/to/iamjarl-strategy/tools/appstore_screenshots.py batch manifest.json
```

The manifest carries the identity at the top level (ground, text, accent, chip, centred Heavy
headlines, the accent glow) and each shot adds only its raw, slot, caption, subline and
stickers. `*phrase*` renders in the accent colour and `[phrase]` in a lime chip.

**A chip never wraps, so keep its phrase short.** "[no duplicate album]" ran off the 6.3"
poster, which is why screenshot 1 says "[no duplicates]", the same phrase as the live subtitle.
Headlines do wrap: "Nothing changes until [you confirm]" needs `cap_scale` 0.85 to hold two
lines on the 6.3" poster instead of four, and four lines pushed the device off the bottom edge.

## The light identity, in use from 1.5.2

The owner's decision of 2026-10-22, for both TrimrPix apps, and the poster style the owner
chose on 2026-11-26 (issue #95). The 1.5.1 set used the tool's default light ground, a left
aligned caption and no stickers.

- Ground `#F1F0F6`, caption text `#1C1B22`.
- Olive `#4A5900` for the accent text (`*phrase*`) and the accent glow.
- Lime `#D0FF00` only as a chip behind black text (`[phrase]`), never as text on the light
  ground.
- Centred, Heavy headline, one short subline that finishes the thought, and the whole app
  screen at `shot_scale` 0.7, never cropped.
- The glow is olive at `0.16`, so the ground reads as a soft sage rather than flat `#F1F0F6`.
  That is the accent haze the owner picked, not a mistake. Lowering it to `0.08` gets closer
  to the flat ground if that is ever wanted.

## Stickers carry facts, not decoration

Up to three tilted pills per poster, each one something this build really does, placed in the
empty parts of the screen. **A sticker never covers the content that carries the shot.** A first
pass put "HEIC" over the first photo row and "Custom size" over the metadata toggles, which hid
the exact thing the frame was there to prove.

The configure screen has almost no empty space, so it gets one sticker, in the gap beside the
photo count. "On this iPhone" becomes "On this iPad" in the iPad set.

**On the iPad the stickers sit on the ground, beside the device, not over the screen.** The
13 inch poster puts the whole screen in the middle of a wide panel, so the same panel
coordinates that land in empty screen space on the iPhone land on real content here. "Per photo"
at the iPhone's position clipped the subline, and one notch lower it clipped the Target size
button, which is the one control that frame exists to show.

## Order, and why

`DESIGN.md`: order by proof, not by feature tour, and the first frame carries most of the
decision.

1. **Result**, "Smaller photos, [no duplicates]". The claim that is uniquely true here, and
   since #99 the screen shows each photo with its size before and after, so the frame proves it.
2. **Configure**, "Hit an exact [file size]". The differentiator against every other compressor.
3. **Confirm**, "Nothing changes until [you confirm]". Removes the biggest objection, that this
   is irreversible.
4. **Select**, "Pay once. [No subscription.]" Position four is for the minority still looking.

**Keep the set telling one story.** All four frames are one run: three photos, 6.4 MB in the
picker, a 1 MB target, an estimate of ~53% / ~3.4 MB, and 4.1 MB saved. A first pass for 1.5 had
500 KB in one frame and 1 MB in the next, which a shopper comparing them would notice. The iPad
is a second run on its own simulator, and it lands on the same figures down to the row
percentages, because the stock sample photos and the target are the same.

**The two "before" sizes are not a bug.** The configure screen says 6.4 MB because it counts the
picker's bytes, and the result rows add up to 7.0 MB because they count the library's own copies,
measured just before each edit. `specs/spec.md` has the rule. Do not "fix" one to match the other.

The site's copies in `docs/` are resized from the same raw captures, not from the posters.

| | |
|---|---|
| Device | iPhone 17 Pro Max, 1320 × 2868; iPad Pro 13-inch (M5), 2064 × 2752 |
| Slot | iPhone 6.9" and 6.3", both from the same raw captures (App Store Connect requires the 6.3" set, iPhone with Dynamic Island medium display, since 1.5.1: #80), and iPad 13 inch |
| Captured | Frames 1, 2 and 4: iPhone 2026-11-30, iPad 2026-12-01, from `main` after #99. Frame 3 recaptured on both 2026-12-02, from `main` after #102. iOS 26.5 simulator |
| Appearance | Light, English, status bar overridden to 9:41 with full battery and signal |

## Recapturing

The screens are the four steps: select, configure (Target size, **1 MB**, the same target as
the social card and the site's hero line), confirm, result.

Use a fresh simulator, so the library holds only the stock sample photos and the lifetime
counter starts at zero. The run compresses the library's photos in place, so a device that has
run TrimrPix once cannot give the same numbers again without being erased.

Pick three JPEGs: the waterfall over the lagoon, the flower in the grass and the leaves. Leave
out the pink flowers: that one is HEIC, and in the simulator it takes the delete-and-recreate
path, which adds a Replaced row and a confirmation sheet to the run. The sample photos differ
between runtimes, so check the picker's total against the table above after selecting.

Set the simulator's own language and region to English before the captures, or the status bar
formats the time (and the iPad's date) in the Mac's locale: `xcrun simctl spawn $SIM defaults
write -g AppleLanguages -array en`, the same for `AppleLocale en_US`, then reboot the simulator.

```
SIM=<udid>
xcrun simctl ui $SIM appearance light
xcrun simctl ui $SIM content_size large
xcrun simctl status_bar $SIM override --time "9:41" --batteryState charged \
  --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl launch $SIM com.iamjarl.TrimrPix-for-iOS -AppleLanguages "(en-US)" -AppleLocale en_US
xcrun simctl io $SIM screenshot <name>.png
```

Scroll the configure screen down a little before capturing it, so the estimate card sits above
the pinned Next button instead of being cut off by it.

**Recapture whenever the UI changes.** These are version metadata in App Store Connect, so a stale
set can only be replaced with a version submission. The 1.1 set survived three releases showing a
format picker the app no longer had, and the 1.5.1 result frame showed no photo at all.

**A string the app stops saying is a UI change.** #102 took "This cannot be undone" out of the
confirm screen, and frame 3 kept saying it in all three sizes and in the site's copy, because the
captures predate the fix. Nobody had changed a screen, so nobody thought to look at the pictures of
one. When a copy change lands, check which frames show that copy before the set goes up.
