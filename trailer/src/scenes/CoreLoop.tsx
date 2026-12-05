import React from 'react';
import {AbsoluteFill, Sequence, interpolate, useCurrentFrame} from 'remotion';
import {C, BEAT} from '../theme';
import {Badge, GameClip, Text, Wall, box, fade, pop} from '../ui';

const DAY = ['CALENDAR', 'MORNING MEMO', 'THE SHIFT', 'DAY REPORT', 'FREEDOM WALL'];
export const INTRO = BEAT * 8;
export const STEP = BEAT * 6;
const STEPS = [
  {title: 'SCAN THE ID', sub: 'ISMIS pulls up their record', clip: 'zsof_20_5', origin: '30% 70%'},
  {title: 'CHECK THE PAPERS', sub: 'Every field against ISMIS', clip: 'zsof_25_5', origin: '55% 50%'},
  {title: 'DECIDE', sub: 'Fix · Route · Hold · Turn away', clip: 'zsof_30', origin: '20% 65%'},
  {title: 'NEXT!', sub: 'The line keeps moving', clip: 'zsof_50', origin: '50% 40%'},
];

const DayLoop: React.FC = () => {
  const f = useCurrentFrame();
  const token = interpolate(f, [BEAT * 5, INTRO - 10], [0, 4], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
  return (
    <AbsoluteFill style={{justifyContent: 'center', alignItems: 'center'}}>
      <Text size={84} color={C.green} style={{position: 'absolute', top: 170, opacity: fade(f, 0, 12)}}>
        EVERY DAY AT WINDOW 3
      </Text>
      <div style={{display: 'flex', gap: 40, alignItems: 'center', position: 'relative'}}>
        {DAY.map((d, i) => {
          const s = pop(f, 8 + i * 18);
          const lit = Math.round(token) === i;
          return (
            <React.Fragment key={d}>
              <div
                style={{
                  ...box(lit ? C.gold : i === 2 ? C.green : C.cream, 6, C.ink, 8),
                  width: 270,
                  height: 170,
                  display: 'flex',
                  flexDirection: 'column',
                  justifyContent: 'center',
                  alignItems: 'center',
                  transform: `scale(${s * (lit ? 1.1 : 1)})`,
                }}
              >
                <Text size={34} color={i === 2 && !lit ? C.gold : C.muted}>{i + 1}</Text>
                <Text size={46} color={i === 2 && !lit ? C.cream : C.ink} style={{textAlign: 'center'}}>{d}</Text>
              </div>
              {i < DAY.length - 1 && <Text size={60} color={C.green} style={{opacity: s}}>›</Text>}
            </React.Fragment>
          );
        })}
      </div>
      <Text size={52} color={C.muted} style={{position: 'absolute', bottom: 210, opacity: fade(f, BEAT * 5, BEAT * 6)}}>
        10 days · one enrollment season · then Ma'am Lorna's evaluation
      </Text>
    </AbsoluteFill>
  );
};

const Steps: React.FC = () => {
  const f = useCurrentFrame();
  const active = Math.min(STEPS.length - 1, Math.floor(f / STEP));
  return (
    <AbsoluteFill style={{padding: '90px 80px', flexDirection: 'row', gap: 60, alignItems: 'center'}}>
      <div style={{position: 'relative'}}>
        {STEPS.map((s, i) => (
          <Sequence key={s.title} from={i * STEP} durationInFrames={STEP} layout="none">
            <ClipZoom clip={s.clip} origin={s.origin} />
          </Sequence>
        ))}
      </div>
      <div style={{display: 'flex', flexDirection: 'column', gap: 26, flex: 1}}>
        <Text size={44} color={C.goldDark}>THE SHIFT</Text>
        {STEPS.map((s, i) => {
          const on = i === active;
          const done = i < active;
          const s1 = pop(f, i * STEP);
          return (
            <div
              key={s.title}
              style={{
                ...box(on ? C.green : done ? C.paper : C.cream, 5, on ? C.gold : C.ink, on ? 8 : 0),
                padding: '16px 22px',
                transform: `translateX(${on ? (1 - s1) * 40 : 0}px) scale(${on ? 1 + 0.04 * s1 : 1})`,
                opacity: done ? 0.55 : 1,
              }}
            >
              <Text size={50} color={on ? C.gold : C.ink}>
                {done ? '✓ ' : `${i + 1}  `}
                {s.title}
              </Text>
              <Text size={28} color={on ? C.cream : C.muted} style={{marginTop: 6}}>{s.sub}</Text>
            </div>
          );
        })}
      </div>
    </AbsoluteFill>
  );
};

const ClipZoom: React.FC<{clip: string; origin: string}> = ({clip, origin}) => {
  const f = useCurrentFrame();
  const z = interpolate(f, [0, STEP], [1.02, 1.32]);
  return <GameClip id={clip} w={1180} zoom={z} origin={origin} label="IN GAME" />;
};

export const CoreLoop: React.FC = () => (
  <AbsoluteFill>
    <Wall />
    <Sequence durationInFrames={INTRO}>
      <DayLoop />
    </Sequence>
    <Sequence from={INTRO}>
      <Steps />
    </Sequence>
    <Badge label="CORE LOOP" size={30} color={C.green} fg={C.gold} style={{position: 'absolute', left: 80, top: 30}} />
  </AbsoluteFill>
);
