import React from 'react';
import {Audio, Sequence, interpolate, staticFile} from 'remotion';
import {BEAT} from '../theme';
import {ACTS, COLD, CUT_TOTAL, MONTAGE, MONTAGE_CUTS, RULES} from './timeline';
import {BOOT, FLIP_AT} from './ColdOpen';
import {DAY_STARTS, DAYS} from './NewRules';
import {CAUGHT_AT, LINE_PARTS, VOICES, VOICE_AT, WRONG_HIT} from './TheLine';
import {MARKET_PARTS, STAMP_IN_CUT, ZONE_AT_CUT} from './OpenMarket';
import {ASK_AT, CARDS_AT, ENDINGS, FLIP_AT as CARD_FLIP_AT, STAMP_AT} from './Verdict';
import {APPROVED_AT, TEAM_AT} from './TitleCard';

// The music and the designed sound effects. Footage brings its own game sounds (GameClip `sound`).
// The shift music's stems join the way they do in the game: one per zone tier, and they all drop
// when a run breaks. The mix has a shape: a quiet dark open, building through the days, loudest in
// open market, near silence for the verdict. scripts/master.mjs raises the whole mix by one fixed
// gain (so the shape survives) and limits the peaks.
const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

const Sfx: React.FC<{at: number; name: string; vol?: number; rate?: number}> = ({at, name, vol = 1, rate = 1}) => (
  <Sequence from={Math.round(at)} durationInFrames={90} layout="none">
    <Audio src={staticFile(`audio/${name}.wav`)} volume={vol} playbackRate={rate} />
  </Sequence>
);

const {cold, rules, line, market, verdict, title} = ACTS;
const CLOCK = cold.from + COLD.starts[1];
// The music starts as the iris opens on the window and fades out with the fade into the verdict.
const SHIFT_FROM = cold.from + COLD.starts[2];
const SHIFT_TO = verdict.from + verdict.in * BEAT;
const WRONG = line.from + LINE_PARTS.wrong + WRONG_HIT;
const MONTAGE_AT = market.from + MARKET_PARTS.montage;
const stampAt = (i: number) => MONTAGE_AT + MONTAGE.starts[i] + STAMP_IN_CUT;
const tierAt = (tier: number) => stampAt(ZONE_AT_CUT.indexOf(tier));
const MARKET_DAY = rules.from + DAY_STARTS[DAYS.findIndex((d) => d.day === 6)];

// When each stem is on, in trailer frames: [on, off] pairs.
const STEMS: [number, number][][] = [
  [[rules.from, WRONG], [tierAt(1), SHIFT_TO]],
  [[MARKET_DAY, WRONG], [tierAt(2), SHIFT_TO]],
  [[tierAt(3), SHIFT_TO]],
];
// The music climbs act by act and is fullest in open market, the climax.
const level = (frame: number) => (frame < rules.from ? 0.7 : frame < market.from ? 0.8 : 1);
const fadeOut = (frame: number) => interpolate(frame, [verdict.from, SHIFT_TO], [1, 0], clamp);
const stemVolume = (frame: number, spans: [number, number][]) =>
  level(frame) * fadeOut(frame) * Math.max(...spans.map(([on, off]) => interpolate(frame, [on, on + 6, off - 4, off], [0, 1, 1, 0], clamp)));

// A crowd building up in the dark: murmurs at uneven gaps, louder towards 8:00.
const MURMURS = Array.from({length: 26}, (_, i) => ({at: i * 12 + ((i * 7) % 5) * 3, rate: 0.8 + ((i * 37) % 9) / 20}));
// Typing: a soft click every few frames while each boot line types out (45 characters a second).
const TYPING = BOOT.flatMap((l) => Array.from({length: Math.ceil((l.text.length / 45) * 20)}, (_, k) => cold.from + l.at + k * 3));
const WHOOSH = 'paper_slide';

const HITS: [number, string, number?, number?][] = [
  ...MURMURS.filter((m) => m.at < CLOCK + BEAT * 2).map((m): [number, string, number, number] => [m.at, 'murmur', 0.12 + (m.at / (CLOCK + BEAT * 2)) * 0.45, m.rate]),
  ...TYPING.map((t): [number, string, number] => [t, 'click', 0.3]),
  // The split-flap clock, then the iris onto the window.
  ...[0, 3, 6].map((d): [number, string, number] => [CLOCK + FLIP_AT + d, 'click', 0.9]),
  [CLOCK + FLIP_AT + 4, 'bell', 1],
  [SHIFT_FROM, WHOOSH, 0.5],
  // The days: a whoosh into them, a page tearing off each morning, the alarm on open market.
  [rules.from, WHOOSH, 0.6],
  [rules.from + RULES.starts[1], WHOOSH, 0.5],
  ...DAY_STARTS.slice(1).map((d): [number, string, number] => [rules.from + d, WHOOSH, 0.8]),
  [MARKET_DAY, 'alert', 0.7],
  // The line: the clock wipe ticks, voices pop, the wrong call is stamped, the favor is caught.
  ...[0, 1, 2, 3].map((k): [number, string, number] => [line.from + k * 7, 'click', 0.5]),
  ...VOICES.map((_, i): [number, string, number] => [line.from + VOICE_AT(i), 'pop', 0.7]),
  [line.from + LINE_PARTS.wrong, WHOOSH, 0.5],
  [WRONG + 5, 'stamp', 1],
  [line.from + LINE_PARTS.favor + CAUGHT_AT, 'record_scratch', 0.55],
  [line.from + LINE_PARTS.favor + CAUGHT_AT + 2, WHOOSH, 0.8],
  [line.from + LINE_PARTS.favor + CAUGHT_AT + 26, 'wrong', 0.5],
  // Open market: the alarm, the slam, the rush, a stamp on every montage beat, the zone at x3.
  [market.from, WHOOSH, 0.7],
  [market.from + 2, 'alert', 1],
  [market.from + 22, 'stamp', 1],
  [market.from + MARKET_PARTS.rush, WHOOSH, 0.5],
  ...Array.from({length: MONTAGE_CUTS - 1}, (_, i): [number, string, number] => [MONTAGE_AT + MONTAGE.starts[i + 1], WHOOSH, 0.4]),
  ...Array.from({length: MONTAGE_CUTS}, (_, i): [number, string, number] => [stampAt(i), 'stamp', 0.9]),
  ...Array.from({length: MONTAGE_CUTS}, (_, i): [number, string, number] => [stampAt(i) + 8, 'pop', 0.5]),
  [tierAt(3), 'correct', 1],
  [tierAt(3) + 2, 'bell', 0.7],
  [market.from + MARKET_PARTS.wall, WHOOSH, 0.5],
  // The verdict: silence, a heartbeat, three cards flipping and stamped.
  ...Array.from({length: 10}, (_, i): [number, string, number] => [SHIFT_TO + i * BEAT * 2, 'heartbeat', 0.55]),
  ...ENDINGS.map((_, i): [number, string, number] => [verdict.from + CARDS_AT + i * 5, WHOOSH, 0.45]),
  ...ENDINGS.map((_, i): [number, string, number] => [verdict.from + CARD_FLIP_AT(i), 'click', 0.8]),
  ...ENDINGS.map((_, i): [number, string, number] => [verdict.from + STAMP_AT(i) + 5, 'stamp', 1]),
  [verdict.from + ASK_AT, 'bell', 0.7],
  // The title.
  [title.from, WHOOSH, 0.5],
  [title.from + APPROVED_AT + 5, 'stamp', 1],
  [title.from + TEAM_AT, WHOOSH, 0.6],
  ...[0, 1, 2].map((i): [number, string, number] => [title.from + TEAM_AT + BEAT + i * 8, 'pop', 0.6]),
];

export const Score: React.FC = () => (
  <>
    <Sequence from={SHIFT_FROM} durationInFrames={SHIFT_TO - SHIFT_FROM} layout="none">
      <Audio loop src={staticFile('audio/shift.wav')} volume={(f) => level(f + SHIFT_FROM) * fadeOut(f + SHIFT_FROM) * interpolate(f, [0, 8], [0, 1], clamp)} />
      {STEMS.map((spans, i) => (
        <Audio key={i} loop src={staticFile(`audio/shift_zone${i + 1}.wav`)} volume={(f) => stemVolume(f + SHIFT_FROM, spans)} />
      ))}
    </Sequence>
    <Sequence from={title.from} durationInFrames={CUT_TOTAL - title.from} layout="none">
      <Audio src={staticFile('audio/menu.wav')} volume={(f) => interpolate(f, [0, 20, title.dur - 50, title.dur], [0, 1, 1, 0], clamp)} />
    </Sequence>
    {HITS.map(([at, name, vol, rate], i) => (
      <Sfx key={i} at={at} name={name} vol={vol} rate={rate} />
    ))}
  </>
);
