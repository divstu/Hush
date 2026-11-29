# Hush

**Hush** is a free, open-source macOS menu-bar app that plays AI-generated
instrumental music. Click the icon in the menu bar, press play, and calm
music starts — no account, no subscription, no streaming, no tracking.

Inspired by the ambient music feature in Opera Air, built as a small side
project.

## Features

- Lives in the menu bar — no Dock icon, no window to manage
- Play / pause, previous / next, shuffle, volume
- Track list with the current track highlighted
- Remembers your last track and volume
- Works with the keyboard media keys (via Now Playing)
- Plays fully offline — every track is bundled in the app

## Music

Every track is generated with Meta's [MusicGen](https://github.com/facebookresearch/audiocraft)
(`facebook/musicgen-stereo-melody`, CC-BY-NC 4.0) and curated by hand.
The mix covers calm piano, lo-fi beats and ambient drone.

Tracks live in `Resources/Tracks/` and are listed in `Resources/tracks.json`
(`file`, `title`, `vibe`). Add a track by dropping an `.m4a` in there and
adding one line to the manifest.

## Build

```sh
swift build -c release
bash scripts/package.sh   # produces Hush.app + Hush-1.0.0.zip
```

Or push to `main` — GitHub Actions builds the app on a macOS runner and
uploads the zip as an artifact.

Requires macOS 13 or later.

## License

MIT. See [LICENSE](LICENSE).
