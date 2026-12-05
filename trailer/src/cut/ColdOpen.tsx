import React from 'react';
import {AbsoluteFill, Easing, interpolate, useCurrentFrame} from 'remotion';
import {TransitionSeries, linearTiming} from '@remotion/transitions';
import {fade} from '@remotion/transitions/fade';
import {iris} from '@remotion/transitions/iris';
import {BEAT, C, FONT} from '../theme';
import {GameClip} from '../ui';
import {Caption, Typed, Vignette} from './kit';
import {Crt, Flap, Rays} from './fx';

// ISMIS boots on an old monitor, a split-flap clock turns 7:59 into 8:00, and an iris opens on the
// window as the first student steps up.
export const BOOT = [
  {at: 12, text: '> ISMIS · University of San Carlos'},
  {at: BEAT * 1.5, text: "> Office of the Registrar · Window 3"},
  {at: BEAT * 3, text: '> Enrollment season · 10 days'},
  {at: BEAT * 4.5, text: '> Students in line: '},
];
// Inside the clock part: when the digits flip.
export const FLIP_AT = BEAT * 2;

export const ColdOpen: React.FC = () => (
  <TransitionSeries>
    <TransitionSeries.Sequence durationInFrames={BEAT * 8}>
      <Boot />
    </TransitionSeries.Sequence>
    <TransitionSeries.Transition presentation={fade()} timing={linearTiming({durationInFrames: BEAT})} />
    <TransitionSeries.Sequence durationInFrames={BEAT * 5}>
      <Clock />
    </TransitionSeries.Sequence>
    <TransitionSeries.Transition presentation={iris({width: 1920, height: 1080})} timing={linearTiming({durationInFrames: BEAT, easing: Easing.inOut(Easing.cubic)})} />
    <TransitionSeries.Sequence durationInFrames={BEAT * 10}>
      <Opening />
    </TransitionSeries.Sequence>
  </TransitionSeries>
);

const Boot: React.FC = () => {
  const f = useCurrentFrame();
  const counted = BOOT[3].at + 34;
  const count = Math.round(interpolate(f, [counted, BEAT * 7], [0, 347], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.out(Easing.quad)}));
  // The monitor warms up: a bright line opens into the picture.
  const warm = interpolate(f, [0, 10], [0.004, 1], {extrapolateRight: 'clamp', easing: Easing.out(Easing.cubic)});
  return (
    <AbsoluteFill style={{background: '#050b07'}}>
      <AbsoluteFill style={{scale: `1 ${warm}`, background: '#08130d'}}>
        <AbsoluteFill style={{padding: '300px 0 0 260px', gap: 18, display: 'flex', flexDirection: 'column', textShadow: '0 0 18px rgba(111,191,115,0.55)'}}>
          {BOOT.map((line, i) => (
            <div key={line.text} style={{display: 'flex'}}>
              <Typed text={line.text} at={line.at} cursor={i === BOOT.length - 1 && f < counted} />
              {i === BOOT.length - 1 && f >= counted && <Typed text={String(count)} at={counted} cps={999} color={C.gold} />}
            </div>
          ))}
        </AbsoluteFill>
        <Crt />
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

const Clock: React.FC = () => {
  const f = useCurrentFrame();
  const size = 300;
  return (
    <AbsoluteFill style={{background: '#08110c', justifyContent: 'center', alignItems: 'center'}}>
      <Rays at={FLIP_AT} />
      <div style={{display: 'flex', alignItems: 'center', gap: 18, scale: interpolate(f, [0, BEAT * 5], [1, 1.08])}}>
        <Flap from="7" to="8" at={FLIP_AT} size={size} />
        <div style={{fontFamily: FONT, fontSize: size, color: C.gold, margin: '0 6px'}}>:</div>
        <Flap from="5" to="0" at={FLIP_AT + 3} size={size} />
        <Flap from="9" to="0" at={FLIP_AT + 6} size={size} />
        <div style={{fontFamily: FONT, fontSize: 110, color: C.gold, marginLeft: 24, alignSelf: 'flex-end', marginBottom: 40}}>AM</div>
      </div>
    </AbsoluteFill>
  );
};

// The first footage: the window, empty, then the first student of the day steps up.
const Opening: React.FC = () => (
  <AbsoluteFill style={{background: '#000'}}>
    <GameClip id="open_window" w={1920} bare sound={0.8} cam={[{x: 0.4, y: 0.46, z: 1.2}, {x: 0.44, y: 0.5, z: 1.06}]} />
    <Vignette strength={0.5} />
    <Caption text="WINDOW 3 IS OPEN." kicker="ENROLLMENT SEASON · 8:00 AM" at={BEAT * 2} until={BEAT * 9} size={130} />
  </AbsoluteFill>
);
