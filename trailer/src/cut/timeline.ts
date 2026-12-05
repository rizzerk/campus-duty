import {BEAT, onBeat} from '../theme';

// Timing for the new cut, in beats of the game's 120 BPM music (one beat is 30 frames at 60 fps).
// Scenes overlap by their transitions: a part's `in` beats play over the end of the part before it.
// Transitions are whole beats, so every part still starts on a beat.
export type Part = {beats: number; in?: number};

// Where each part starts (in frames) once the overlaps are taken out, and the total length.
export const lay = (parts: Part[]) => {
  const starts: number[] = [];
  let at = 0;
  parts.forEach((p, i) => {
    if (i) at -= (p.in ?? 0) * BEAT;
    starts.push(at);
    at += p.beats * BEAT;
  });
  onBeat(Object.fromEntries(starts.map((s, i) => [`part ${i}`, s])));
  return {starts, total: at};
};

// The parts inside each act (their transitions are in the act's file).
export const COLD = lay([{beats: 8}, {beats: 5, in: 1}, {beats: 10, in: 1}]); // boot, clock, window opens
export const JOB = lay([{beats: 8}, {beats: 8, in: 1}, {beats: 8, in: 1}, {beats: 8, in: 1}]); // scan, flag, decide, next
export const DAY_BEATS = 5;
export const DAYS_SHOWN = 9; // days 2 to 10
export const RULES = lay([{beats: 6}, {beats: DAY_BEATS * DAYS_SHOWN, in: 1}]); // memo, the days
export const LINE = lay([{beats: 12}, {beats: 10, in: 1}, {beats: 12, in: 1}]); // voices, wrong call, favor
export const MONTAGE_CUTS = 6;
export const CUT_BEATS = 4;
export const MONTAGE = lay(Array.from({length: MONTAGE_CUTS}, (_, i) => ({beats: CUT_BEATS, in: i ? 1 : 0})));
export const MARKET = lay([{beats: 4}, {beats: 6, in: 1}, {beats: MONTAGE.total / BEAT, in: 1}, {beats: 14, in: 1}]); // slam, rush, montage, wall
export const VERDICT_BEATS = 22;
export const TITLE_BEATS = 20;

// The acts, and the transition into each (see Trailer.tsx).
const ACT_PARTS = {
  cold: {beats: COLD.total / BEAT},
  job: {beats: JOB.total / BEAT, in: 1},
  rules: {beats: RULES.total / BEAT, in: 1},
  line: {beats: LINE.total / BEAT, in: 1},
  market: {beats: MARKET.total / BEAT, in: 1},
  verdict: {beats: VERDICT_BEATS, in: 2},
  title: {beats: TITLE_BEATS, in: 1},
};
type Act = keyof typeof ACT_PARTS;
const NAMES = Object.keys(ACT_PARTS) as Act[];
const ALL = lay(NAMES.map((n) => ACT_PARTS[n]));
export const ACTS = Object.fromEntries(
  NAMES.map((n, i) => [n, {from: ALL.starts[i], dur: ACT_PARTS[n].beats * BEAT, in: (ACT_PARTS[n] as Part).in ?? 0}]),
) as Record<Act, {from: number; dur: number; in: number}>;
export const CUT_TOTAL = ALL.total;
