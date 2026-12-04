# Campus Duty trailer

A 75-second panel trailer (1920×1080, 60 fps) made with Remotion. It uses the game's own fonts,
music, sound effects, achievement badges and portraits, and clips from a screen recording.

Scenes (all cut on the 120 BPM beat of the game's music): hook and title, the daily loop and
the shift, three mechanics (papers vs record, live offices and the Hold bench, favors and spot
checks), escalation (zone streaks, achievements, Freedom Wall, endings), and the outro.

```sh
npm install
GODOT=/path/to/godot sh scripts/assets.sh   # copies assets into public/, renders portraits
npm run studio                               # preview and scrub
npm run render                               # out/panel-trailer.mp4
```

The gameplay clips are listed in `src/clips.json` as seconds into `gameplay-campus-duty.mp4`.
`scripts/clips.mjs` cuts each into JPEG frames in `public/clips/`, so rendering never decodes
video (OffthreadVideo kept failing on machines short of free memory). A new clip needs its line
in `clips.json` and the same `from` on its `GameClip`.

## For Razel: tweaking it and adding narration

- **What you need first:** the gameplay recording isn't in git (28 MB). Get
  `gameplay-campus-duty.mp4` from Zsof, put it in the repo root, then run `npm install` and
  `GODOT=... sh scripts/assets.sh` as above.
- **Timing:** every scene's start and length is in `SCENES` in `src/theme.ts` (60 fps, so
  `sec(10)` is 600 frames). One beat of the music is 30 frames; cuts sit on the beat.
- **Text and layout:** each scene is one file in `src/scenes/`. `npm run studio` shows changes
  live, and its timeline shows the frame number to aim for.
- **Narration:** export the voice-over as one file the length of the trailer (75 s), e.g.
  `public/narration.wav`, then add this inside `Soundtrack` in `src/Soundtrack.tsx`:

  ```tsx
  <Audio src={staticFile('narration.wav')} volume={1} />
  ```

  The music sits under it at full volume, so turn the music down while the voice talks: lower
  the `0.9`/`1` values in the music `env(...)` calls (around 0.4 works for speech), or shape
  them per scene. Separate lines can also go in as one `<Sfx at={frame} name="..." />` each,
  with the files in `public/audio/`.
