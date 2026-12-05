import React from 'react';
import {AbsoluteFill, Easing, Sequence, interpolate, useCurrentFrame} from 'remotion';
import {TransitionSeries, linearTiming} from '@remotion/transitions';
import {slide} from '@remotion/transitions/slide';
import {BEAT, C, FONT, MONO} from '../theme';
import {Cam, GameClip, Wall, box} from '../ui';
import {Caption, Vignette} from './kit';
import {Burst} from './fx';
import {DAY_BEATS, DAYS_SHOWN, RULES} from './timeline';

// Every morning Ma'am Lorna's memo adds a rule. Days 2 to 10 then go by as one scene: each morning
// the calendar page tears off and flips away, the day's tool slides in from the game, and the
// marker moves along the season. The rule lines are short forms of the memos in data/days.json.
export const DAYS: {day: number; phase: string; rule: string; cam: [Cam, Cam]}[] = [
  {day: 2, phase: '4th-year enrollment', rule: 'Missing a requirement?\nReturn it with the list.', cam: [{x: 0.5, y: 0.45, z: 1.35}, {x: 0.42, y: 0.48, z: 1.25}]},
  {day: 3, phase: '3rd-year enrollment', rule: 'Section full?\nFind one with no clash.', cam: [{x: 0.5, y: 0.5, z: 1.05}, {x: 0.58, y: 0.46, z: 1.2}]},
  {day: 4, phase: '2nd-year enrollment', rule: 'Unpaid balance?\nCashier first.', cam: [{x: 0.5, y: 0.45, z: 1.4}, {x: 0.42, y: 0.48, z: 1.3}]},
  {day: 5, phase: '1st-year enrollment', rule: "Can't log in?\nReset it at the window.", cam: [{x: 0.5, y: 0.42, z: 1.45}, {x: 0.5, y: 0.45, z: 1.55}]},
  {day: 6, phase: 'Open market', rule: 'Every year level at once.\nSlots drain live.', cam: [{x: 0.6, y: 0.4, z: 1.4}, {x: 0.5, y: 0.45, z: 1.35}]},
  {day: 7, phase: 'Adjustment, day 1', rule: 'Fake signature?\nReject it.', cam: [{x: 0.55, y: 0.4, z: 1.45}, {x: 0.45, y: 0.48, z: 1.45}]},
  {day: 8, phase: 'Adjustment, day 2', rule: 'Over 24 units?\nThe Dean decides.', cam: [{x: 0.5, y: 0.45, z: 1.4}, {x: 0.42, y: 0.48, z: 1.3}]},
  {day: 9, phase: 'Extension', rule: 'Only two departments\nmay adjust today.', cam: [{x: 0.5, y: 0.45, z: 1.45}, {x: 0.5, y: 0.5, z: 1.5}]},
  {day: 10, phase: 'Classes begin', rule: 'Count every peso.', cam: [{x: 0.5, y: 0.45, z: 1.45}, {x: 0.5, y: 0.45, z: 1.55}]},
];
if (DAYS.length !== DAYS_SHOWN) throw new Error('DAYS and DAYS_SHOWN disagree');
const DAY = DAY_BEATS * BEAT;
// Frame where each day starts, inside the act.
export const DAY_STARTS = DAYS.map((_, i) => RULES.starts[1] + i * DAY);
const TEAR = 16;
const CROSS = 12;
const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

export const NewRules: React.FC = () => (
  <TransitionSeries>
    <TransitionSeries.Sequence durationInFrames={BEAT * 6}>
      <Memo />
    </TransitionSeries.Sequence>
    <TransitionSeries.Transition presentation={slide({direction: 'from-bottom'})} timing={linearTiming({durationInFrames: BEAT, easing: Easing.inOut(Easing.cubic)})} />
    <TransitionSeries.Sequence durationInFrames={DAY * DAYS.length}>
      <Days />
    </TransitionSeries.Sequence>
  </TransitionSeries>
);

// The memo on the desk, a highlighter going line by line over the rules marked NEW (the game's
// layout coordinates, measured on the day 7 memo).
const MEMO_MARKS = [
  {x: 163, y: 288, w: 418, h: 22},
  {x: 163, y: 312, w: 350, h: 22},
  {x: 163, y: 336, w: 108, h: 22},
  {x: 163, y: 382, w: 404, h: 22},
];
const Memo: React.FC = () => {
  const f = useCurrentFrame();
  return (
    <AbsoluteFill style={{background: '#000'}}>
      <GameClip
        id="memo"
        w={1920}
        bare
        cam={[{x: 0.2, y: 0.36, z: 1.55}, {x: 0.22, y: 0.42, z: 1.7}]}
        overlay={MEMO_MARKS.map((m, i) => {
          const t = interpolate(f, [18 + i * 12, 30 + i * 12], [0, 1], {...clamp, easing: Easing.out(Easing.cubic)});
          return <rect key={i} x={m.x} y={m.y} width={m.w * t} height={m.h} fill="rgba(255,226,92,0.45)" rx={4} />;
        })}
      />
      <Vignette strength={0.6} />
      <Caption text={'EVERY MORNING,\nA NEW RULE.'} kicker="MA'AM LORNA'S MEMO" size={120} at={8} until={BEAT * 5} />
    </AbsoluteFill>
  );
};

const Days: React.FC = () => {
  const f = useCurrentFrame();
  const i = Math.min(DAYS.length - 1, Math.floor(f / DAY));
  const local = f - i * DAY;
  const d = DAYS[i];
  const prev = i > 0 ? DAYS[i - 1] : null;
  const market = (n: number) => DAYS[n].day === 6;
  const marketAt = DAYS.findIndex((x) => x.day === 6) * DAY;
  // The wall warms to gold on open market day and back.
  const gold = interpolate(f, [marketAt - 10, marketAt + 6, marketAt + DAY - 6, marketAt + DAY + 10], [0, 1, 1, 0], clamp);
  return (
    <AbsoluteFill>
      <Wall />
      <AbsoluteFill style={{opacity: gold}}>
        <Wall color={C.goldPale} />
      </AbsoluteFill>
      {/* The day's clip, crossfading in over yesterday's */}
      <div style={{position: 'absolute', left: 740, top: 140, width: 1100, height: 640, perspective: 1600}}>
        {/* Each clip in a Sequence of its own, so it plays from its first frame on its day. */}
        {prev && local < CROSS && (
          <Sequence from={(i - 1) * DAY} layout="none">
            <ClipCard day={prev.day} cam={prev.cam} t={DAY + local} opacity={1} index={i - 1} />
          </Sequence>
        )}
        <Sequence from={i * DAY} layout="none">
          <ClipCard day={d.day} cam={d.cam} t={local} opacity={i === 0 ? 1 : interpolate(local, [0, CROSS], [0, 1], clamp)} index={i} />
        </Sequence>
      </div>
      {/* Today's page, under yesterday's tearing off */}
      <Page {...d} market={market(i)} />
      {prev && local < TEAR && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            transformOrigin: '380px 110px',
            rotate: `x ${interpolate(local, [0, TEAR], [0, 105], {easing: Easing.in(Easing.cubic)})}deg`,
            opacity: interpolate(local, [TEAR * 0.6, TEAR], [1, 0], clamp),
          }}
        >
          <Page {...prev} market={market(i - 1)} />
        </div>
      )}
      {market(i) && <Burst at={marketAt + 4} x={380} y={260} count={30} colors={[C.red, C.gold, C.cream]} power={24} seed="d6" />}
      <Progress f={f} />
    </AbsoluteFill>
  );
};

// The clip for a day: it slides in a little and turns slowly, as if on the desk.
const ClipCard: React.FC<{day: number; cam: [Cam, Cam]; t: number; opacity: number; index: number}> = ({day, cam, t, opacity, index}) => {
  const enter = interpolate(t, [0, CROSS + 8], [70, 0], {...clamp, easing: Easing.out(Easing.cubic)});
  const tilt = (index % 2 ? -1 : 1) * interpolate(t, [0, DAY], [7, 2], clamp);
  return (
    <div style={{position: 'absolute', left: 0, top: 0, opacity, translate: `${enter}px 0px`, rotate: `y ${tilt}deg`}}>
      <GameClip id={`rule_d${day}`} w={1080} sound={0.9} cam={cam} />
    </div>
  );
};

const Page: React.FC<{day: number; phase: string; rule: string; market: boolean}> = ({day, phase, rule, market}) => (
  <div style={{position: 'absolute', left: 80, top: 110, width: 600}}>
    <div style={{...box(C.cream, 7, C.ink, 14), overflow: 'hidden'}}>
      <div style={{background: market ? C.red : C.green, padding: '14px 26px', borderBottom: `7px solid ${C.ink}`, display: 'flex', justifyContent: 'space-between', alignItems: 'center'}}>
        <div style={{fontFamily: MONO, fontSize: 26, color: C.cream, letterSpacing: 3}}>ENROLLMENT SEASON</div>
        <div style={{display: 'flex', gap: 22}}>
          {[0, 1].map((k) => (
            <div key={k} style={{width: 18, height: 18, borderRadius: 9, background: C.ink, border: `3px solid ${C.cream}`}} />
          ))}
        </div>
      </div>
      <div style={{padding: '18px 30px 26px'}}>
        <div style={{fontFamily: FONT, fontSize: 190, lineHeight: 0.9, color: market ? C.red : C.green}}>DAY {day}</div>
        <div style={{fontFamily: FONT, fontSize: 44, color: C.muted, marginTop: 6}}>{phase}</div>
      </div>
    </div>
    <div style={{...box(C.goldPale, 6, C.ink, 10), marginTop: 26, padding: '18px 24px', rotate: market ? '2deg' : '-1.5deg'}}>
      <div style={{fontFamily: MONO, fontSize: 22, color: C.goldDark, letterSpacing: 2}}>NEW RULE</div>
      <div style={{fontFamily: FONT, fontSize: 52, lineHeight: 1.02, color: C.ink, marginTop: 6, whiteSpace: 'pre-line'}}>{rule}</div>
    </div>
  </div>
);

// Ten boxes along the bottom: the season so far, with a gold marker gliding on to today.
const Progress: React.FC<{f: number}> = ({f}) => {
  const slot = (1920 - 80 - 70 + 12) / 10;
  const pos = interpolate(f, DAYS.flatMap((_, i) => [i * DAY, i * DAY + 14]), DAYS.flatMap((x, i) => [i === 0 ? x.day : DAYS[i - 1].day, x.day]), {
    ...clamp,
    easing: Easing.inOut(Easing.cubic),
  });
  const today = Math.round(pos);
  return (
    <div style={{position: 'absolute', left: 80, right: 70, bottom: 56, height: 56}}>
      <div style={{display: 'flex', gap: 12, height: '100%'}}>
        {Array.from({length: 10}, (_, k) => k + 1).map((n) => (
          <div
            key={n}
            style={{
              ...box(n < today ? C.green : C.cream, 4, C.ink, 0),
              flex: 1,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              fontFamily: FONT,
              fontSize: 32,
              color: n < today ? C.gold : C.ink,
            }}
          >
            {n < today ? '✓' : n}
          </div>
        ))}
      </div>
      <div
        style={{
          ...box(C.gold, 5, C.ink, 7),
          position: 'absolute',
          top: -14,
          height: 84,
          width: slot + 4,
          left: (pos - 1) * slot - 8,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          fontFamily: FONT,
          fontSize: 44,
          color: C.ink,
        }}
      >
        {today}
      </div>
    </div>
  );
};
