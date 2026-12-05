import React from 'react';
import {AbsoluteFill, Easing, interpolate, spring, useCurrentFrame} from 'remotion';
import {BEAT, C, FONT, FPS, MONO} from '../theme';
import {GameClip, box} from '../ui';
import {Typed} from './kit';
import {Kinetic, StampSlam} from './fx';

// The music stops. Day 10, the evaluation: three face-down cards rise and flip one by one into
// the game's own evaluation sheet for each ending, and each gets its stamp.
export const ENDINGS = [
  {clip: 'end_kept', label: 'KEPT THE POST', color: C.ok},
  {clip: 'end_probation', label: 'ON PROBATION', color: C.goldDark},
  {clip: 'end_fired', label: 'NOT RENEWED', color: C.red},
];
// Inside the act (it fades in over its first two beats).
export const CARDS_AT = BEAT * 4;
export const FLIP_AT = (i: number) => BEAT * (5 + i * 3);
export const STAMP_AT = (i: number) => FLIP_AT(i) + BEAT;
export const ASK_AT = BEAT * 15;
const FLIP = 16;
const W = 540;
const H = (W * 9) / 16;

export const Verdict: React.FC = () => {
  const f = useCurrentFrame();
  const dim = interpolate(f, [ASK_AT - 6, ASK_AT + 6], [1, 0.3], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
  return (
    <AbsoluteFill style={{background: '#08110c'}}>
      {f < CARDS_AT + 10 && (
        <AbsoluteFill style={{justifyContent: 'center', alignItems: 'center', gap: 20, opacity: interpolate(f, [CARDS_AT, CARDS_AT + 10], [1, 0], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'})}}>
          <Typed text="DAY 10." at={BEAT * 2} cps={20} size={70} color={C.gold} cursor={false} />
          <Typed text="MA'AM LORNA'S EVALUATION." at={BEAT * 2 + 26} cps={40} size={56} color={C.cream} />
        </AbsoluteFill>
      )}
      {f >= CARDS_AT && (
        <AbsoluteFill style={{flexDirection: 'row', justifyContent: 'center', alignItems: 'center', gap: 44, opacity: dim}}>
          {ENDINGS.map((e, i) => (
            <Card key={e.clip} {...e} i={i} f={f} />
          ))}
        </AbsoluteFill>
      )}
      {f >= ASK_AT && (
        <AbsoluteFill style={{justifyContent: 'center', alignItems: 'center', scale: 1 + Math.sin((f - ASK_AT) / 7) * 0.012}}>
          <Kinetic text="WHICH ONE IS YOURS?" size={150} color={C.cream} at={ASK_AT} stagger={1.4} />
        </AbsoluteFill>
      )}
    </AbsoluteFill>
  );
};

const Card: React.FC<{clip: string; label: string; color: string; i: number; f: number}> = ({clip, label, color, i, f}) => {
  const rise = spring({frame: f - (CARDS_AT + i * 5), fps: FPS, config: {damping: 14, stiffness: 120, mass: 0.8}});
  const turn = interpolate(f, [FLIP_AT(i), FLIP_AT(i) + FLIP], [180, 0], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.inOut(Easing.cubic)});
  const face: React.CSSProperties = {position: 'absolute', inset: 0, backfaceVisibility: 'hidden', WebkitBackfaceVisibility: 'hidden'};
  return (
    <div style={{width: W + 20, height: H + 20, perspective: 1600, translate: `0px ${(1 - rise) * 700}px`, rotate: `${[-2, 0.5, 2][i]}deg`}}>
      <div style={{position: 'relative', width: '100%', height: '100%', transformStyle: 'preserve-3d', rotate: `y ${turn}deg`}}>
        <div style={face}>
          <GameClip id={clip} w={W} cam={[{x: 0.22, y: 0.24, z: 2.0}, {x: 0.22, y: 0.3, z: 1.85}]} />
          <div style={{position: 'absolute', left: 0, right: 0, top: 0, bottom: 0}}>
            <StampSlam at={STAMP_AT(i)} text={label} color={color} size={58} x={(W + 20) / 2} y={H - 30} rotate={[-8, 5, -4][i]} />
          </div>
        </div>
        <div style={{...face, rotate: 'y 180deg', ...box(C.green, 10, C.gold, 12), display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center'}}>
          <div style={{fontFamily: MONO, fontSize: 24, color: C.goldPale, letterSpacing: 4}}>OFFICE OF THE REGISTRAR</div>
          <div style={{fontFamily: FONT, fontSize: 140, color: C.gold, lineHeight: 1, textShadow: `6px 6px 0 ${C.ink}`}}>?</div>
          <div style={{fontFamily: MONO, fontSize: 22, color: C.goldPale, letterSpacing: 3}}>STUDENT ASSISTANT EVALUATION</div>
        </div>
      </div>
    </div>
  );
};
