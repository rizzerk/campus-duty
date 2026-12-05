import React from 'react';
import {Audio, Sequence, interpolate, staticFile} from 'remotion';
import {BEAT, SCENES, TOTAL} from './theme';
import {PANEL} from './scenes/Mechanics';
import {DAYS_AT, MONTAGE, WALL_AT, ZONE} from './scenes/Escalation';
import {INTRO, STEP} from './scenes/CoreLoop';

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;
const env = (f: number, inA: number, inB: number, outA: number, outB: number, v: number) =>
  interpolate(f, [inA, inB, outA, outB], [0, v, v, 0], clamp);

const Sfx: React.FC<{at: number; name: string; vol?: number}> = ({at, name, vol = 1}) => (
  <Sequence from={Math.round(at)} durationInFrames={60} layout="none">
    <Audio src={staticFile(`audio/${name}.wav`)} volume={vol} />
  </Sequence>
);

const {hook, loop, mech, esc, outro} = SCENES;
const TITLE_AT = BEAT * 11;
const music = esc.from + esc.dur - loop.from;
const zoneAt = (i: number) => esc.from + ZONE[i] - loop.from;

const HITS: [number, string, number?][] = [
  ...[0, 40, 95, 150, 205, 265].map((t): [number, string, number] => [t, 'murmur', 0.35]),
  [BEAT, 'pop'],
  ...[4, 6, 8].map((b): [number, string] => [BEAT * b, 'stamp']),
  [TITLE_AT, 'bell'],
  [TITLE_AT + 6, 'paper_slide'],
  [TITLE_AT + BEAT * 3, 'stamp', 1],
  ...[0, 1, 2, 3, 4].map((i): [number, string, number] => [loop.from + 8 + i * 18, 'pop', 0.5]),
  [loop.from + INTRO, 'scan'],
  [loop.from + INTRO + STEP, 'flag'],
  [loop.from + INTRO + STEP * 2, 'stamp', 1],
  [loop.from + INTRO + STEP * 3, 'bell'],
  [mech.from + 6, 'paper_slide'],
  [mech.from + BEAT * 2, 'scan'],
  [mech.from + BEAT * 6, 'flag', 1],
  [mech.from + BEAT * 2 + 4, 'pop', 0.5],
  ...[0, 8, 16].map((d): [number, string, number] => [mech.from + PANEL + d, 'pop', 0.5]),
  [mech.from + PANEL + BEAT * 5, 'wrong'],
  [mech.from + PANEL + BEAT * 10, 'correct'],
  [mech.from + PANEL * 2 + BEAT * 5, 'click'],
  [mech.from + PANEL * 2 + BEAT * 5 + 4, 'wrong', 0.6],
  [mech.from + PANEL * 2 + BEAT * 9, 'record_scratch', 0.9],
  ...ZONE.map((z): [number, string, number] => [esc.from + z, 'correct', 1]),
  ...[0, 1, 2, 3, 4, 5].map((i): [number, string, number] => [esc.from + MONTAGE + i * BEAT * 2, 'stamp', 0.7]),
  ...[0, 1, 2, 3, 4, 5].map((i): [number, string, number] => [esc.from + MONTAGE + i * BEAT * 2 + 8, 'pop', 0.6]),
  ...[0, 1, 2].map((i): [number, string, number] => [esc.from + WALL_AT + 6 + i * 16, 'pop', 0.6]),
  [esc.from + WALL_AT + BEAT * 3, 'correct'],
  [esc.from + DAYS_AT, 'paper_slide'],
  ...[0, 1, 2].map((i): [number, string, number] => [esc.from + DAYS_AT + BEAT * 2 + i * 12, 'stamp', 1]),
  [outro.from, 'bell'],
];

export const Soundtrack: React.FC = () => (
  <>
    <Sequence durationInFrames={hook.dur} layout="none">
      <Audio loop src={staticFile('audio/menu.wav')} volume={(f) => env(f, 0, 20, hook.dur - 30, hook.dur, 0.9)} />
    </Sequence>
    <Sequence from={loop.from} durationInFrames={music} layout="none">
      <Audio loop src={staticFile('audio/shift.wav')} volume={(f) => env(f, 0, 20, music - 40, music, 1)} />
      {[1, 2, 3].map((n) => (
        <Audio
          key={n}
          loop
          src={staticFile(`audio/shift_zone${n}.wav`)}
          volume={(f) => env(f, zoneAt(n - 1), zoneAt(n - 1) + 6, music - 40, music, 0.9)}
        />
      ))}
    </Sequence>
    <Sequence from={outro.from} durationInFrames={TOTAL - outro.from} layout="none">
      <Audio src={staticFile('audio/menu.wav')} volume={(f) => env(f, 0, 10, outro.dur - 40, outro.dur, 1)} />
    </Sequence>
    {HITS.map(([at, name, vol], i) => (
      <Sfx key={i} at={at} name={name} vol={vol} />
    ))}
  </>
);
