# Ukelele Oefenkamer 1.4

[Download Android APK 1.4](android/downloads/Ukelele-Oefenkamer-1.4.apk?raw=true) · [Android source and build script](android/) · [SHA-256](android/downloads/SHA256SUMS)

Practise ukulele chords, strumming patterns and melodies. Works offline (Windows, Android and in any browser); the chords and the plucked nylon sound are synthesized with the Web Audio API.

![Ukelele Oefenkamer](logo.png)

## Phone or tablet?

One app for phones and tablets: the same APK installs on both and adapts to the screen by itself.

- **Phone:** the ukulele and strum buttons are at the top; scroll down for the fretboard, chord diagrams and practice sequences.
- **Tablet:** in landscape everything fits on one screen.


## What it does

- **Chords:** a chord diagram with finger numbers and a tip per chord, grouped in four steps from one-finger chords to barre chords.
- **Strumming:** swipe across the strings, tap one string, or use ↓ / ↑. An automatic rhythm (down only, down-up, campfire, island, reggae) plays your chord sequence at 50–140 bpm.
- **Practice sequences** such as C – Am – F – G7, plus simplified reggae progressions.
- **Melodies from [Song Library](https://github.com/rpg86x/song-library):** pick a song in the *Play a melody* card and press ▶ Listen or 🎯 Practice. A fretboard (strings as rows, frets 0–12 as columns) shows the fret to pluck in **red** and the next one with a red outline; mistakes are counted. All 143 songs fit the ukulele.
- Dutch and English.

## Install

**Windows:** download this repository and double-click `launch.vbs`. Keep `songs.js` next to `index.html`.

**Android:** install [Ukelele-Oefenkamer-1.4.apk](android/downloads/Ukelele-Oefenkamer-1.4.apk?raw=true), also available in the [latest release](https://github.com/rpg86x/ukulele-oefenkamer/releases/latest). Song Library opens songs in it directly (`index.html?song=<id>&mode=practice|listen`, or the intent extras `song` and `mode` on Android).

To build the Android app yourself: run `android/build.ps1` (Android SDK and Android Studio's JDK; no Gradle). It copies the newest `songs.js` from a `song-library` folder next to this one.

## What's new in 1.3

- Melody practice with Song Library songs on a fretboard, Windows launcher, app icon and Android app.

## What's new in 1.4

- **Clean sound on Android:** some Android phones crackled because the WebView ran out of audio buffer. On Android the app now uses a larger audio buffer and schedules notes 20 ms ahead. Desktop is unchanged.

## Support

This app is free. Enjoying it? [Buy me a coffee ☕](https://urbantechmonk.gumroad.com/coffee).

## License

MIT, see [LICENSE](LICENSE).
