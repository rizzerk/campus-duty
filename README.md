# Campus Duty

A registrar window sim set during enrollment season at the University of San Carlos. You play a Student Assistant (SA) at Window 3 of the Registrar's Office. Students line up with problems; you check their papers against their ISMIS record, then fix the problem yourself, send them to the right office, or turn them away. Make the wrong call and they come back angrier.


| | |
| --- | --- |
| Genre | Inspection and routing sim with light story |
| Art | 2D pixel-art UI with layered, randomized student portraits |
| Engine | Godot 4, GDScript |
| Platform | PC, mouse and keyboard |
| Players | Single-player |
| Length | 10 in-game days, about 6 minutes each (roughly 1 hour) |
| Team | 3 people, 4 weeks (Game Development course final project) |
| Inspirations | Papers, Please; every Carolinian who has stood in the enrollment line |

## The core loop

Each day:

1. **Season calendar.** Pick up where you left off and see what's new today.
2. **Morning memo.** Ma'am Lorna, the University Registrar, posts today's rules. Day 1 includes full onboarding guidance; Day 2+ never repeats the tutorial, showing the daily office bulletin (enrollment schedule, announcements, policy changes, and expected events) before jumping straight into the shift.
3. **The shift.** Students come to the window one at a time while daily events and random spot inspections unfold:
   - **Triage** the line. Call priority students (graduating, PWD) out of turn.
   - **Inspect.** Compare the student's papers with their ISMIS record and flag any mismatch.
   - **Decide.** Fix it at the window, route them (Cashier, Consultation, Dean's office), put them on the Hold bench, or reject them.
4. **Day report.** Stars, mistakes, a "Because of you" list of consequences, and the supervisor's spot check.
5. **Freedom Wall.** Three to six anonymous student posts about Window 3, picked by what actually happened today. Regulars post about their own visit.
6. **Rewards.** A **Rewards** button on the calendar, the memo and the Freedom Wall opens the desk upgrades: spend the season's stars on small helpers that stay on the desk for the rest of the season. A barcode scanner (3★, the ISMIS reset tool scans the number off their ID), a folding chair (4★, a fourth seat on the Hold bench) and a desk fan (5★, the line's patience drains 10% slower). A red dot on the button means something can be bought. The list and costs are in `data/upgrades.json`.

If the line's patience hits zero, Ma'am Lorna takes over and the shift ends early.

Students arrive through the day, so a fast player can clear the line and find the window empty. **Call next** (the button on the empty desk, or N) skips ahead to the next student, a routed student coming back, or an office reopening for someone on the Hold bench. Skipping costs the same patience as waiting would have, so it only saves real time: a quick player simply finishes the day sooner.

## Key mechanics

**Papers vs record.** Students hand over forms (add/drop form, consultation slip, receipt, assessment slip, cash in the tray, ID). You click a field on the paper and the matching field on screen to flag a mismatch: a fake signature, a failed prerequisite, a wrong amount, a mismatched ID number.

**Section picker puzzle.** When a section is full, a weekly timetable opens. Pick an open section that doesn't clash with the student's other classes. On open market day, slots drain in real time while you choose.

**Live offices and the Hold bench.** Each office has a live status (advisers on break, long cashier line, Dean only handles overloads). Sending someone to a closed office is a wasted trip. Hold parks a student on a bench (3 seats) until the office reopens.

**Rule bending and spot checks.** Some students push you to break the rules: the Dean's "nephew," sob stories, the occasional merienda. Bending is fast and makes that student happy, but the line sees it (patience drops). Instead of repeating tutorials on Day 2+, Ma'am Lorna conducts random live mid-shift spot checks—praising accurate streaks, warning against favors or false alarms, and citing specific rules you missed—followed by her formal end-of-day audit from Day 4 onward.

**In the zone.** Right calls in a row put you in the zone: at 3, 6 and 10 in a row a ZONE badge appears and grows, a new music layer joins the shift loop, the stamp lands heavier and the line's patience drains 5% slower per tier. A wrong call or a favor that bends the rules ends the run with a record scratch. Separately, every 5 right calls in a row adds 1% to the day's weighted accuracy (up to 3%).

**Student traits and personalities.** Traits change how a student behaves, never the correct answer, and each has a visual tell on the portrait. Alongside concise routine lines, students also roll distinct personalities (`nervous`, `confident`, `rude`, `funny`, `lost`, `friendly`, `panicked`, `overprepared`):

| Trait | Effect | Visual tell |
| --- | --- | --- |
| Impatient | Patience drains twice as fast | Sweat drop, scowl |
| Confused freshman | Asks for the wrong thing; the real problem is elsewhere | Freshman lanyard, wide eyes |
| Palusot | Insists everything is fine, hands over doubtful papers | Shifty eyes, smirk |
| Kapit | Pressures you to skip the rules | Sunglasses |
| With parent | Twice the patience, but argues every routing | Parent portrait behind |

**Regulars and special events.** Recurring students—including `#112 Jericho Gomez` (camping out for `IT 312`), `#104 Carlo Bacalso` (who loses his ID on the 13C jeepney), and `#118 Mae Alcantara` (with her color-coded scholarship slips)—return across multiple days. Shifts are also punctuated by special customer encounters and timed office events such as coworker announcements, scholarship interview rushes, thermal printer hiccups, ISMIS network lag, and office cutoffs.

## Achievements

Achievements reward playing the window well, and a few reward playing it badly. An "Achievement unlocked" toast slides in the moment one is earned, in the middle of a shift or on the day report. The full list opens from the title screen and from the day report, where the button counts what that shift unlocked.

| Kind | Examples |
| --- | --- |
| Skill in one call or shift | **On a Roll** (10 correct calls in a row), **By the Book** (8+ calls, no wrong calls, false alarms or favors), **Sharp Eye** (10 catches, no false alarms), **Line Cleared** |
| Using the mechanics | **Seniors First** (call a priority student out of turn), **Full House** (fill the Hold bench), **Right This Way** (correct trips to the Cashier, Consultation and the Dean in one shift), **Not Today** (turn down a favor and still get the call right) |
| Season goals | **Gold Star** (3 stars in a shift), **Market Survivor** (3 stars on open market day), **Star Employee** (20 stars in one season), **See You Next Sem** |
| Lifetime, with progress bars | **Familiar Faces** (help Jericho, Carlo and Mae), **Forgery Detector**, **Section Wizard**, **Turn It Off and On**, **Eagle Eye**, **Window 3 Veteran** |
| Secret until earned | Three, shown as ??? on the list |

There are 24 in all. Unlocks and lifetime counters are kept across seasons and restarts in `user://achievements.json`. To start over, use **Project → Open User Data Folder** in the editor and delete that file.

**For the team:**
- Names, descriptions, badge text and goals live in `data/achievements.json`, so they can be reworded or rebalanced without touching code.
- An entry with `stat` and `goal` becomes a lifetime achievement on its own. Any other entry also needs a rule in `scripts/rules/achievement_rules.gd`.
- Each badge is an SVG in `art/achievements/`, named after its achievement id and drawn from the Window 3 Badge Kit. Godot imports them at 2x (264px) with mipmaps so they stay crisp at 56–60px. Unearned badges are the same art greyed out by `scripts/ui/badge_locked.gdshader`; secret ones also show a "?". A new achievement needs its SVG (the tests check), and its import settings copied from an existing badge's `.import` file.

## The season (10 days)

| Day | Phase | What's new |
| --- | --- | --- |
| 1 | Prep week | Full onboarding with Ma'am Lorna: ID scanning, flagging, asking, approvals, rejections, triage, and office schedules |
| 2 | 4th-year enrollment | Graduating students missing requirements, impatient seniors, daily office bulletins |
| 3 | 3rd-year enrollment | Closed sections, the section picker, missing IDs, and harmless abbreviations |
| 4 | 2nd-year enrollment | Unpaid balances go to the Cashier, rule-bending favors, and end-of-day spot checks |
| 5 | 1st-year enrollment | ISMIS login resets at the window, birthday verification, and multi-problem priority order |
| 6 | Open market | Hardest day: every problem at once, slots draining live, rush waves |
| 7 | Adjustment, day 1 | Adviser signatures, fake signatures, the Hold bench |
| 8 | Adjustment, day 2 | Overloads (over 24 units) go to the Dean before 11:30 AM |
| 9 | Extension | Only listed departments may adjust; turn the rest away |
| 10 | Classes begin | Payment window: match the cash to the Amount due |

After day 10, the supervisor's evaluation gives one of three endings based on weighted accuracy, integrity and how many shifts the line gave up on: **kept the post**, **on probation**, or **not renewed**.

### Quick Season (about 10 minutes)

The title's **Quick Season** button plays a short version for demos: a 4-student tutorial, then three mixed days with every action unlocked (enrollment rush, adjustment, extension and payments). The mixed days' students are written out in `data/quick_season.json`, so every player meets the same 15 students, every problem type and tool, and each regular's story, with a one-line tip the first time each problem comes up. Each day opens on Ma'am Lorna's memo (there's no calendar), and ends with the day report and the Freedom Wall, and the Rewards button works there too; after the last day comes her evaluation, as in the full season. A Quick Season is never saved and unlocks no achievements; the full season (`data/days.json`) doesn't change for it. Between players: Pause, Back to title, Quick Season.

## Problem types

| Problem | Correct handling |
| --- | --- |
| Missing requirement (applicant) | Return with the list of what to bring |
| Closed section | Section picker |
| Unpaid balance | Send to Cashier |
| Can't log in to ISMIS | Reset at the window |
| Birthday on the admission slip doesn't match ISMIS | Turn away: Details don't match the record (never reset) |
| Missing adviser signature | Send to Consultation |
| Overload (over 24 units) | Send to Dean's office |
| Fake signature | Reject |
| Failed prerequisite (5.0) | Reject (INC goes to Consultation) |
| Wrong department on extension day | Turn away: Wrong department (check the ISMIS Department against the memo) |
| Short payment (cash under the Amount due) | Turn away: Short payment |
| Overpayment (cash over the Amount due) | Fix: give the exact change |

## Screens

- **Menus:** splash, title, save slots, SA creator, settings, pause, credits
- **Daily loop:** season calendar, morning memo, the window (the shift), day report, Freedom Wall; desk upgrades from the Rewards button
- **Inside a shift:** section picker, route menu, ISMIS reset, change drawer, rulebook, Hold bench, shift failed
- **Story and endings:** thank-you notes, regulars logbook, the end-of-season evaluation
- **Achievements:** the unlock toast, and the achievements list on the title screen and the day report

## Art and audio

- **Style:** chunky pixel-art UI at a 1280×720 base resolution, in USC green `#1F5A3D` and gold `#E0B23A`, with a mint office wall and warm wood desks.
- **Portraits:** students are built from layered parts (hair, eyes, brows, mouth, clothes, accessories) picked at random and tinted for skin tone, hair color and shirt color, so no two students look quite alike.
- **Type:** Jersey 20 for game text, JetBrains Mono for the ISMIS screen.
- **Dialogue:** short Bisaya lines with English subtitles.
- **Audio:** placeholder sounds generated by `tools/audio/make_sfx.py`: stamps, paper shuffles, queue murmur, a bell for "next," a record scratch, one music loop per screen type, and three stems that join the shift loop as the player gets in the zone.
- **Credits:** the title's **Credits** button lists the team, every asset's source and license, and the special thanks, all from `data/credits.json`. Adding a font, sound or piece of art from outside the team? Add its line there too (the tests check that every font in `fonts/` is credited with its license file).

## Status

**Playable now:** the whole season, days 1–10, from the season calendar and morning memo through the shift to the day report and the Freedom Wall. This covers full Day 1 onboarding with Ma'am Lorna, Day 2+ office bulletins (no repeated tutorial), inspection, all five actions, the section picker, ISMIS resets, live offices and the Hold bench, the extension-day department check, the day 10 payment window with its change drawer, student traits and personalities, recurring regulars (`#112`, `#104`, `#118`), mid-shift special events, a living line (waiting students check phones, fan themselves, sigh, cheer a fast run, and bark short Bisaya lines in speech bubbles), in-the-zone streaks with layered music, rule bending, both live mid-shift and end-of-day spot checks, achievements, the Freedom Wall's posts after each day, desk upgrades bought with stars from the Rewards button, and Ma'am Lorna's end-of-season evaluation with its three endings (kept the post, on probation, not renewed) and what happened to each regular. The Quick Season plays a 10-minute version of all of it for demos. The title screen has three save slots: the season saves when it starts, after every shift and at the start of each day, and Continue picks up the season played last. A shift in progress isn't saved (that day starts over), a finished day picks up at the next day's calendar, and a finished season reopens the evaluation.

**Still to come:** the SA creator and settings screen; audio and final art.

## Running it

Open `project.godot` in Godot 4 and press F5. The rules, generator, save and achievement tests run headless with `tests/run_tests.sh`. It looks for Godot at the default macOS path. Elsewhere, set `GODOT` to your Godot executable first, for example in Git Bash on Windows:

```sh
GODOT="/path/to/Godot_v4.7.1-stable_win64.exe" sh tests/run_tests.sh
```

Debug builds can jump straight to a Quick Season day with `godot --path . -- --quick --day=3`, and the balance sim plays it with `--quick` (its table's `secs` column is each shift's length in real seconds).

### On an Android phone

The game exports to Android (held sideways, Android 16 target). One-time setup per computer:

1. In Godot, **Editor → Manage Export Templates**, install the templates for your Godot version (they include Android).
2. Install the Android SDK (Android Studio's SDK Manager is easiest) and JDK 17.
3. In **Editor Settings → Export → Android**, set the Android SDK path and the Java SDK path. Godot makes its own debug keystore.
4. On the phone, open **Settings → About phone** and tap **Build number** 7 times to unlock Developer options. Then turn on **Developer options → USB debugging**, plug it in and accept the prompt.

Then build and install with `sh tools/android.sh install`, or just build with `sh tools/android.sh` and copy `build/android/campus-duty-debug.apk` to the phone (the phone asks you to allow installing unknown apps from your file manager). From the editor, the Android button at the top right runs the game straight on a plugged-in phone. On Windows, set `GODOT` and `ADB` first, as for the tests above.

The APK is for arm64 phones (nearly every phone from the last several years). Each computer signs with its own debug key, so a phone that has a copy from Razel's laptop must uninstall it before installing one from Zsof's, and uninstalling deletes the saves on that phone. Share the debug APK directly, never as a public download.

## Team

| Person | Role |
| --- | --- |
| Razel | Gameplay programming: shift logic, rules check, scoring, saves |
| Zsof | Pixel art and UX: portraits, screens, UI |
| Torcy | Writing and level design: cases, Bisaya dialogue, regulars' stories, playtesting |

## Scope

**Must have:** papers vs record, route/fix/hold/reject, line patience, the section picker, days 2–8, day report.

**Should have:** rule bending and spot checks, student traits, regulars, desk upgrades, days 1, 9 and 10, three endings.

**Could have:** more regulars, extra events, a harder "next semester" mode.
