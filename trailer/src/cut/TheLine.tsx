import React from 'react';
import {AbsoluteFill, Easing, interpolate, spring, useCurrentFrame} from 'remotion';
import {TransitionSeries, linearTiming} from '@remotion/transitions';
import {fade} from '@remotion/transitions/fade';
import {slide} from '@remotion/transitions/slide';
import {BEAT, C, FONT, FPS, MONO} from '../theme';
import {GameClip, Portrait, Wall, box} from '../ui';
import {Caption, Vignette, shake} from './kit';
import {Burst, Kinetic, StampSlam} from './fx';
import {LINE} from './timeline';

// The people in line: real barks from data/dialogue.json (line_barks) while the line's patience
// drains, then what a wrong call and a favor cost.
export const VOICES = [
  {face: 'student_2', ceb: 'Dugay ra kaayo oy.', en: 'This is taking forever.', patience: 0.62},
  {face: 'student_3', ceb: 'Hala, kadaghan sa nisulod!', en: 'Whoa, so many just came in!', patience: 0.44},
  {face: 'student_8', ceb: 'Sayop man tong imong giingon!', en: 'What you told me was wrong!', patience: 0.24},
  {face: 'student_5', ceb: 'Kusog man diay ning Window 3!', en: 'Window 3 is fast after all!', patience: 0.58},
];
const VOICE = BEAT * 3;
// Inside the act: where each part starts, and the hits inside them.
export const LINE_PARTS = {voices: LINE.starts[0], wrong: LINE.starts[1], favor: LINE.starts[2]};
export const VOICE_AT = (i: number) => BEAT * 0.5 + i * VOICE;
export const WRONG_HIT = BEAT * 3;
export const CAUGHT_AT = BEAT * 8;

export const TheLine: React.FC = () => (
  <TransitionSeries>
    <TransitionSeries.Sequence durationInFrames={BEAT * 12}>
      <Voices />
    </TransitionSeries.Sequence>
    <TransitionSeries.Transition presentation={slide({direction: 'from-right'})} timing={linearTiming({durationInFrames: BEAT, easing: Easing.inOut(Easing.cubic)})} />
    <TransitionSeries.Sequence durationInFrames={BEAT * 10}>
      <WrongCall />
    </TransitionSeries.Sequence>
    <TransitionSeries.Transition presentation={fade()} timing={linearTiming({durationInFrames: BEAT})} />
    <TransitionSeries.Sequence durationInFrames={BEAT * 12}>
      <Favor />
    </TransitionSeries.Sequence>
  </TransitionSeries>
);

const Voices: React.FC = () => {
  const f = useCurrentFrame();
  const levels = [0.8, ...VOICES.map((v) => v.patience)];
  const patience = interpolate(f, [0, ...VOICES.map((_, i) => VOICE_AT(i) + 14)], levels, {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.inOut(Easing.cubic)});
  const barColor = patience < 0.35 ? C.red : patience < 0.55 ? C.gold : C.okBright;
  return (
    <AbsoluteFill>
      <Wall />
      <div style={{position: 'absolute', top: 60, left: 0, right: 0, display: 'flex', justifyContent: 'center'}}>
        <Kinetic text="THE LINE IS WATCHING." size={110} color={C.green} shadow={C.cream} at={4} />
      </div>
      {/* The line's patience, as on the game's top bar */}
      <div style={{position: 'absolute', top: 205, left: 560, right: 560}}>
        <div style={{fontFamily: MONO, fontSize: 26, color: C.muted, letterSpacing: 3, textAlign: 'center'}}>LINE PATIENCE</div>
        <div style={{...box(C.cream, 5), height: 34, marginTop: 8}}>
          <div style={{width: `${patience * 100}%`, height: '100%', background: barColor}} />
        </div>
      </div>
      <div style={{position: 'absolute', left: 70, right: 70, bottom: 0, height: 170, background: '#a9744a', borderTop: `10px solid ${C.ink}`}} />
      <div style={{position: 'absolute', left: 60, right: 60, bottom: 150, display: 'flex', justifyContent: 'space-between', alignItems: 'flex-end'}}>
        {VOICES.map((v, i) => {
          const at = VOICE_AT(i);
          const s = spring({frame: f - at, fps: FPS, config: {damping: 10, stiffness: 170, mass: 0.7}});
          const talking = f >= at;
          const angry = i === 2 && f >= at && f < at + 24;
          const typed = Math.max(0, Math.min(v.ceb.length, Math.floor((f - at - 4) * 1.4)));
          return (
            <div key={v.face} style={{width: 430, display: 'flex', flexDirection: 'column', alignItems: 'center'}}>
              <div
                style={{
                  ...box(C.cream, 5, C.ink, 8),
                  padding: '16px 20px',
                  marginBottom: 18,
                  minHeight: 132,
                  width: 400,
                  scale: talking ? s : 0,
                  rotate: `${[-2, 1.5, -1, 2][i]}deg`,
                  transformOrigin: 'bottom center',
                }}
              >
                <div style={{fontFamily: FONT, fontSize: 44, lineHeight: 1, color: C.ink}}>
                  “{v.ceb.slice(0, typed)}
                  {typed < v.ceb.length ? '' : '”'}
                </div>
                <div style={{fontFamily: FONT, fontSize: 28, color: C.muted, marginTop: 8, opacity: typed >= v.ceb.length ? 1 : 0}}>{v.en}</div>
              </div>
              <div
                style={{
                  translate: `${angry ? Math.sin(f * 2.3) * 8 : 0}px ${talking ? Math.sin((f - at) / 4) * 5 - s * 10 : 0}px`,
                  filter: talking ? 'none' : 'brightness(0.72) saturate(0.7)',
                }}
              >
                <Portrait name={v.face} size={300} />
              </div>
            </div>
          );
        })}
      </div>
    </AbsoluteFill>
  );
};

const WrongCall: React.FC = () => {
  const f = useCurrentFrame();
  const jolt = shake(f, WRONG_HIT + 6, 24, 16);
  return (
    <AbsoluteFill style={{background: '#000'}}>
      <AbsoluteFill style={{translate: `${jolt.x}px ${jolt.y}px`}}>
        <GameClip id="wrong_call" w={1920} bare sound={1} soundFrom={BEAT} cam={[{x: 0.35, y: 0.48, z: 1.3}, {x: 0.5, y: 0.6, z: 1.45}]} />
      </AbsoluteFill>
      <AbsoluteFill style={{background: C.red, mixBlendMode: 'multiply', opacity: interpolate(f, [WRONG_HIT, WRONG_HIT + 6, WRONG_HIT + 50], [0, 0.45, 0.18], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'})}} />
      <Vignette strength={0.6} />
      <StampSlam at={WRONG_HIT} text="WRONG CALL" size={170} x={1250} y={330} rotate={-9} />
      <Caption text={'THEY COME BACK\nANGRIER.'} kicker="EVERY CALL COUNTS" at={WRONG_HIT + 24} until={BEAT * 9} size={110} top />
    </AbsoluteFill>
  );
};

const Favor: React.FC = () => {
  const f = useCurrentFrame();
  const card = spring({frame: f - CAUGHT_AT, fps: FPS, config: {damping: 13, stiffness: 140, mass: 0.8}});
  const star = f - (CAUGHT_AT + 26);
  return (
    <AbsoluteFill style={{background: '#000'}}>
      <GameClip id="favor" w={1920} bare sound={1} soundFrom={BEAT} cam={[{x: 0.3, y: 0.55, z: 1.3}, {x: 0.55, y: 0.72, z: 1.42}]} />
      <AbsoluteFill style={{background: 'rgba(8,17,12,0.6)', opacity: interpolate(f, [CAUGHT_AT - 6, CAUGHT_AT + 8], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'})}} />
      <Vignette strength={0.6} />
      <Caption text="BEND THE RULES?" kicker="THE DEAN'S NEPHEW · A FAVOR" at={10} until={CAUGHT_AT} size={120} />
      {f >= CAUGHT_AT && (
        <AbsoluteFill style={{justifyContent: 'center', alignItems: 'center'}}>
          <div style={{...box(C.goldPale, 8, C.ink, 16), width: 1240, padding: '34px 44px', translate: `0px ${(1 - card) * 700}px`, rotate: `${-1.5 + (1 - card) * 6}deg`}}>
            <div style={{fontFamily: MONO, fontSize: 30, color: C.goldDark, letterSpacing: 3}}>SPOT CHECK · MA'AM LORNA</div>
            <div style={{fontFamily: FONT, fontSize: 72, lineHeight: 1.02, color: C.ink, marginTop: 12}}>“I saw that favor. Don't bend the rules at my window.”</div>
            <div style={{display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginTop: 18}}>
              <div style={{fontFamily: FONT, fontSize: 64, color: C.red, display: 'flex', alignItems: 'center', gap: 14}}>
                −1
                <span
                  style={{
                    display: 'inline-block',
                    color: C.gold,
                    WebkitTextStroke: `3px ${C.ink}`,
                    paintOrder: 'stroke fill',
                    fontSize: 80,
                    translate: `0px ${star > 0 ? star * star * 0.8 : 0}px`,
                    rotate: `${star > 0 ? star * 9 : 0}deg`,
                    opacity: star > 40 ? 0 : 1,
                  }}
                >
                  ★
                </span>
              </div>
              <div style={{fontFamily: FONT, fontSize: 44, color: C.muted}}>She spot-checks three stamps every day.</div>
            </div>
          </div>
          <Burst at={CAUGHT_AT + 26} x={540} y={720} count={16} colors={[C.gold, C.goldDark]} power={14} seed="star" len={36} />
        </AbsoluteFill>
      )}
    </AbsoluteFill>
  );
};
