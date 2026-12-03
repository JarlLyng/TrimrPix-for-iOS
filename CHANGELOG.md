# Changelog

All notable changes to TrimrPix for iOS are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/).

## [1.5.2] - 2026-12

### Added
- **The result screen now shows each photo with its size before and after.** It gave you the totals and never showed you a photo, so the proof that anything had happened to your own pictures was a number. Every compressed photo now has a row with its thumbnail, the size it was, the size it is and the percentage saved. Nothing new is stored, and the compression itself is untouched.

### Changed
- **The app no longer says that compressing cannot be undone, because it can.** Photos keeps the original of an in-place edit, so Revert to Original brings the photo back, and a photo that has to be replaced rather than edited goes to Recently Deleted, where it stays for 30 days. The confirm screen and the VoiceOver hint on the slider now say that, in all five languages. The App Store listing dropped the same claim in 1.5.1 and the site followed, so the app was the last place still making it.
- **Diagnostics are anonymous, and that took more than leaving personal data out.** Crash reporting SDKs normally attach a random identifier that stays the same for as long as the app is installed, which lets separate reports be recognised as coming from the same phone. TrimrPix now sends every report as one shared user, with no installation ID, no device ID and no hash of the device identifier. Session tracking is switched off, because a session cannot be sent without such an identifier. A crash report also lists file paths, and on iOS the app's own path contains a code that changes on every install and update, so that code is replaced before the report leaves the phone.
- **A failure no longer says which photo it was.** When something goes wrong, the report says what the error was and how many photos it affected, and nothing that identifies a photo or your library.
- **Our own test builds are no longer counted as yours.** A TestFlight build used to report as production, so test runs arrived looking like real crashes from real users.

### Fixed
- **Declining the replacement is a choice, not a failure.** iOS asks you to confirm before some photos are replaced. Choosing not to go ahead marked every photo in the batch as an error and reported each one. Those photos are now listed as Skipped, with the reason, and nothing is reported.

## [1.5.1] - 2026-10

### Fixed
- **WebP photos are now skipped instead of failing.** iOS can open WebP but has no way to save it, so every WebP photo used to fail with a compression error. They are now left as they are, listed as Skipped on the result screen with the reason, and the savings estimate no longer counts them. WebP was also listed as a supported format; it no longer is.
- **Target size now really leaves smaller photos alone.** The configure screen said photos already under the target are left unchanged, but they were re-encoded and written back anyway. They are now skipped: no re-encode, no edit in Photos, and no delete-and-recreate confirmation for HEIC photos that Photos won't edit in place.
- **Savings are counted from the photo in your library.** Space saved, Avg. savings and the running total on the result screen were worked out from the copy the photo picker hands over, which can be smaller or larger than the photo in your library. They now count from the photo in your library, measured just before it is compressed. The estimate before you compress still uses the picker's copy, because reading the library needs Photos access, which the app only asks for when you compress.
- **A photo is never replaced with a bigger one.** TrimrPix checked that its output was smaller than the copy the photo picker handed over, but that copy can be larger than the file in your library. A HEIC could then come back bigger than before, through the delete-and-recreate path and its confirmation. The output is now compared with the photo in your library, and a photo that wouldn't get any smaller is left as it is and listed as Skipped.

## [1.5] — 2026-10

### Added
- **Send feedback.** The result screen now has a Send feedback link that opens a mail to support@iamjarl.com with your app and iOS version already written in the body, so you can see everything before it leaves your phone. The app asked for a public review and offered no private way to say something was wrong.

### Fixed
- **Large text sizes no longer cut off what the app is telling you.** At the biggest accessibility text sizes the confirm screen could not scroll, so it truncated instead, and the line saying compression cannot be undone was among the first things to disappear. The savings figure also lost its percent sign, and summary rows cut off both the label and the value. Text now reflows rather than truncating, and the confirm screen scrolls.
- The "Slide to compress" label no longer disappears behind the slider knob at large text sizes.
- **The compression mode and target size controls now scale with your text size.** They used the system segmented control, which ignores Dynamic Type, so at large text sizes they were the smallest thing on the screen: you could read every word explaining a setting and not the setting itself. They now grow with everything else, and stack vertically when the text gets large.

## [1.4] — 2026-09

### Changed
- **Now runs on iOS 17 and later**, down from iOS 26.2. The old requirement was an Xcode default that nothing in the code needed, and it excluded most iPhones from installing the app at all. Verified end-to-end on iOS 18.2.

### Fixed
- The "will be removed" note under each metadata toggle showed in English on Danish, German, French and Japanese devices. The translations existed but were never looked up.

## [1.3] — 2026-08

### Added
- **Custom target size** — in Target size mode you can now enter any size instead of only the 500 KB / 1 MB / 2 MB / 5 MB presets, so you can hit an exact upload limit.

### Changed
- The App Store review prompt now waits until you've had a few successful compressions (rather than asking on your very first run), so it lands after the app has proven useful.

## [1.2] — 2026-07

### Added
- **Localization** — Danish, German, French, and Japanese (in addition to English).
- **Savings in megabytes** — the estimate now shows the absolute size alongside the percentage (e.g. ~45% · ~180 MB).
- **Lifetime savings counter** — the result screen shows the total space you've saved across all runs. Stored locally on the device, never transmitted.

### Internal
- Unit tests for the core compression, quantization, and metadata services.

## [1.1] — 2026-06

### Added
- **Target-size mode** — pick a per-photo byte budget (500 KB / 1 MB / 2 MB / 5 MB); the app binary-searches quality (JPEG/HEIC/WebP) or palette size (PNG) to fit.

### Changed
- More reliable in-place replacement, including a fallback path for pristine HEIC (HDR gain map / spatial data) that iOS refuses to edit in place.
- Lower memory use on large batches (photos are loaded one at a time).
- Quality levels now differentiate PNG output (Same / Good / Smaller).
- New app icon.

### Fixed
- Privacy & security hardening: crash reports no longer capture screenshots; the Sentry auth token is no longer compiled into the app binary.

## [1.0] — 2026-04

- Initial release: in-place photo compression for the iOS Photos library, quality presets, granular metadata control, JPEG/PNG/WebP/HEIC, fully offline.
