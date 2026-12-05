# Campus Duty trailer

Panel trailers (1920×1080, 60 fps) made with Remotion, using the game's own fonts, music, sound
effects, badges and portraits. Everything sits on the 120 BPM beat of the game's music: one beat
is 30 frames, transitions are whole beats, and the build fails if a scene drifts off the beat.

Two compositions:

- **PanelTrailer** (`src/cut/`, about 1:44): a season at Window 3 told on recorded gameplay.
  ISMIS boots on an old monitor, a split-flap clock turns 8:00 and an iris opens on the window;
  one student start to finish as one continuous take, with hand-drawn marks on what the player
  does; Ma'am Lorna's memo, then days 2 to 10 as tear-off calendar pages with each day's tool in
  the game; the line's patience draining, a stamped WRONG CALL and a favor caught by the spot
  check; open market with its siren, the rush and a montage of stamps while the zone climbs to ×3;
  the day report and the Freedom Wall; then the music stops and three cards flip over into the
  three endings; the title screen and the team. The shift music's stems join and drop the way
  they do in the game.
- **OriginalCut** (`src/scenes/`, 75 s): the first cut (hook, core loop, three mechanics,
  escalation, outro), cut from Zsof's playthrough.

```sh
npm install
GODOT=/path/to/godot sh scripts/assets.sh   # fonts, audio, badges and portraits into public/
GODOT=/path/to/godot npm run record          # plays the game by itself into footage/ (~15 min)
npm run clips                                # cuts the clips in src/clips.json into public/clips/
npm run studio                               # preview and scrub
npm run render                               # out/panel-trailer.mp4, mastered (see below)
npm run render:original                      # out/original-cut.mp4
```

## Footage

- **Recorded takes.** `scripts/record.sh` runs every line of `scripts/takes.txt`: the game opens
  on a day (`--day`, `--seed`, as the debug jump does) and `scripts/record.gd` plays it with a
  visible cursor, scanning, flagging the real mismatches and making the right call
  (`RulesCheck`), while Godot's Movie Maker records 2880×1620 at 60 fps with the sound effects
  (music muted). That is 1.5 times 1080p, so the trailer's camera can zoom in without blurring.
  Options in `record.gd`'s header: favors, a deliberate wrong call, a later clock, ending the day
  after a few students to record its day report and Freedom Wall. A take's line in takes.txt can
  add `--fps=30` (for clips only shown small, or still screens). `JOBS` sets how many takes record at once (default 3). Each take also writes
  `footage/<take>.json`, the time of every scan, flag, stamp and verdict, which is how the clip
  times in `src/clips.json` were picked. Days are seeded and Movie Maker runs at a fixed frame
  rate, so a re-recorded take has the same students, calls and timing.
- **The player's own game data is never touched.** While recording, `user://` points at a folder
  of its own ("Campus Duty trailer takes"), and achievements start empty and aren't saved.
- **Zsof's playthrough.** `gameplay-campus-duty.mp4` in the repo root is take `zsof`; the
  original cut uses it throughout.
- **Clips.** Each clip in `src/clips.json` (an id, its take, start and length in seconds, and
  optionally its frame rate and a smaller width for clips only shown small) becomes JPEG frames
  and a WAV in `public/clips/`, so rendering never decodes video (OffthreadVideo kept failing on
  machines short of free memory). `<GameClip id=... />` shows one: `cam` pans and zooms, `sound`
  plays its game audio, and `overlay` draws on it in the game's 1280×720 layout coordinates,
  moving with the camera.

`footage/`, `out/` and the generated folders in `public/` (clips, audio, art, fonts) are
gitignored; the commands above rebuild them. Anything else put in `public/`, such as a narration
file, is committed.

## Tweaking it

- **Timing:** the new cut's parts and acts are laid out in beats in `src/cut/timeline.ts`, and the
  transitions between acts are in `src/cut/Trailer.tsx`. The original cut's scenes are in
  `SCENES` in `src/theme.ts`.
- **Text and layout:** each act is one file in `src/cut/`; the motion pieces (letter drops,
  drawn marks, stamp slams, bursts, confetti, the split-flap clock) are in `src/cut/fx.tsx`.
  `npm run studio` shows changes live.
- **Sound:** `src/cut/Score.tsx`. `npm run render` then runs `scripts/master.mjs`, which raises
  the whole mix by one fixed gain to −15 LUFS and limits the peaks, so the quiet and loud parts
  keep their shape. It needs a full ffmpeg on the PATH; without one it falls back to plain
  normalisation (louder but flatter) and says so.
- **Narration:** export the voice-over as one file the length of the trailer, e.g.
  `public/narration.wav`, and add it inside `Score` in `src/cut/Score.tsx` (or `Soundtrack` in
  `src/Soundtrack.tsx` for the original cut):

  ```tsx
  <Audio src={staticFile('narration.wav')} volume={1} />
  ```

  Then lower `level` in `Score.tsx` (around 0.4 works under speech). The captions already say the
  key words, so the voice works best saying the same words, not new ones.
