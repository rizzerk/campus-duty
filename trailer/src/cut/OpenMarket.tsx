import React from 'react';
import {AbsoluteFill, Easing, Img, interpolate, spring, staticFile, useCurrentFrame} from 'remotion';
import {TransitionSeries, linearTiming} from '@remotion/transitions';
import {slide} from '@remotion/transitions/slide';
import {wipe} from '@remotion/transitions/wipe';
import {BEAT, C, FPS, MONO} from '../theme';
import {Badge, GameClip, Text, box} from '../ui';
import {Caption, Flash, Vignette, shake} from './kit';
import {Burst, Confetti, Draw, Kinetic, Rays, Ring, Siren, loop} from './fx';
import {CUT_BEATS, MARKET, MONTAGE, MONTAGE_CUTS} from './timeline';

// Day 6: every year level at once. The rush, then a run of right calls: each stamp lands on the
// beat, the zone climbs to x3 and achievements pop. Then the day report and the Freedom Wall.
const CUT = CUT_BEATS * BEAT;
// Where each cut's stamp lands, inside its cut: two beats in, after its slide.
export const STAMP_IN_CUT = BEAT * 2;
// The zone tier each montage cut shows (the music adds a stem at each new tier, see Score).
export const ZONE_AT_CUT = [1, 1, 2, 2, 3, 3];
export const MARKET_PARTS = {slam: MARKET.starts[0], rush: MARKET.starts[1], montage: MARKET.starts[2], wall: MARKET.starts[3]};
// Where a stamp lands on screen with the montage camera.
const STAMP_XY = {x: 564, y: 616};
const TOASTS = [
  ['streak_10', 'On a Roll'],
  ['section_wizard', 'Section Wizard'],
  ['forgery_detector', 'Forgery Detector'],
  ['sharp_eye', 'Sharp Eye'],
  ['flawless', 'By the Book'],
  ['market_survivor', 'Market Survivor'],
];
const ease = {durationInFrames: BEAT, easing: Easing.inOut(Easing.cubic)};

export const OpenMarket: React.FC = () => (
  <TransitionSeries>
    <TransitionSeries.Sequence durationInFrames={BEAT * 4}>
      <Slam />
    </TransitionSeries.Sequence>
    <TransitionSeries.Transition presentation={slide({direction: 'from-bottom'})} timing={linearTiming(ease)} />
    <TransitionSeries.Sequence durationInFrames={BEAT * 6}>
      <Rush />
    </TransitionSeries.Sequence>
    <TransitionSeries.Transition presentation={slide({direction: 'from-right'})} timing={linearTiming(ease)} />
    <TransitionSeries.Sequence durationInFrames={MONTAGE.total}>
      <Montage />
    </TransitionSeries.Sequence>
    <TransitionSeries.Transition presentation={wipe({direction: 'from-top-left'})} timing={linearTiming(ease)} />
    <TransitionSeries.Sequence durationInFrames={BEAT * 14}>
      <WallShot />
    </TransitionSeries.Sequence>
  </TransitionSeries>
);

const Slam: React.FC = () => {
  const f = useCurrentFrame();
  const jolt = shake(f, 20, 20, 16);
  return (
    <AbsoluteFill style={{background: C.red, justifyContent: 'center', alignItems: 'center', translate: `${jolt.x}px ${jolt.y}px`}}>
      <AbsoluteFill style={{backgroundImage: 'repeating-linear-gradient(-45deg, rgba(0,0,0,0.1) 0 40px, transparent 40px 80px)', translate: `${-((f * 4) % 113)}px 0px`}} />
      <Siren />
      <div style={{fontFamily: MONO, fontSize: 44, color: C.goldPale, letterSpacing: 10, marginBottom: 6}}>DAY 6</div>
      <Kinetic text="OPEN MARKET" size={250} color={C.gold} at={4} stagger={1.6} />
      <div style={{fontFamily: 'Jersey', fontSize: 60, color: C.cream, marginTop: 24, opacity: interpolate(f, [28, 38], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'})}}>
        Every year level. All at once.
      </div>
    </AbsoluteFill>
  );
};

const Rush: React.FC = () => {
  const f = useCurrentFrame();
  const jolt = shake(f, 44, 14, 16);
  return (
    <AbsoluteFill style={{background: '#000', translate: `${jolt.x}px ${jolt.y}px`}}>
      <GameClip
        id="market_rush"
        w={1920}
        bare
        sound={1}
        soundFrom={BEAT}
        cam={[{x: 0.5, y: 0.2, z: 1.55}, {x: 0.46, y: 0.28, z: 1.3}]}
        overlay={
          <>
            <Draw d={loop(560, 14, 200, 34, 9)} at={46} len={14} color={C.gold} width={7} />
            <Ring x={660} y={30} at={44} color={C.gold} r={120} />
          </>
        }
      />
      <Vignette strength={0.5} />
      <Caption text="THEN THE RUSH HITS." at={30} until={BEAT * 5} size={120} />
    </AbsoluteFill>
  );
};

const Montage: React.FC = () => {
  const f = useCurrentFrame();
  const cutAt = (i: number) => MONTAGE.starts[i];
  const cut = Math.max(0, MONTAGE.starts.filter((s) => f >= s).length - 1);
  const tier = ZONE_AT_CUT[cut];
  const tierAt = cutAt(ZONE_AT_CUT.indexOf(tier)) + STAMP_IN_CUT;
  const zs = spring({frame: f - tierAt, fps: FPS, config: {damping: 8, stiffness: 160, mass: 0.7}});
  const x3 = cutAt(ZONE_AT_CUT.indexOf(3)) + STAMP_IN_CUT;
  const run = [3, 6, 10][tier - 1];
  return (
    <AbsoluteFill>
      <TransitionSeries>
        {Array.from({length: MONTAGE_CUTS}, (_, i) => [
          i > 0 && (
            <TransitionSeries.Transition
              key={`t${i}`}
              presentation={slide({direction: i % 2 ? 'from-right' : 'from-left'})}
              timing={linearTiming({durationInFrames: BEAT, easing: Easing.inOut(Easing.cubic)})}
            />
          ),
          <TransitionSeries.Sequence key={`c${i}`} durationInFrames={CUT}>
            <MontageCut i={i} />
          </TransitionSeries.Sequence>,
        ]).flat()}
      </TransitionSeries>
      <Vignette strength={0.55} />
      {f >= x3 && <Rays at={x3} x={300} y={170} size={1400} color="rgba(224,178,58,0.4)" />}
      {/* The zone badge, as in the game's top bar but big, with the run filling up under it */}
      <div style={{position: 'absolute', left: 80, top: 70, rotate: `${-4 + tier * 2}deg`, scale: 0.75 + Math.min(1.1, zs) * 0.25}}>
        <Badge label={`ZONE ×${tier}`} size={96 + tier * 14} />
        <div style={{display: 'flex', gap: 5, marginTop: 16}}>
          {Array.from({length: 10}, (_, k) => (
            <div key={k} style={{width: 26, height: 18, border: `3px solid ${C.ink}`, background: k < run ? C.gold : 'rgba(29,42,34,0.5)'}} />
          ))}
        </div>
        <div style={{fontFamily: MONO, fontSize: 26, color: C.cream, marginTop: 10, textShadow: `3px 3px 0 ${C.ink}`}}>{run} RIGHT CALLS IN A ROW</div>
      </div>
      <div style={{position: 'absolute', right: 60, top: 70, width: 470, display: 'flex', flexDirection: 'column', gap: 14}}>
        <Text size={36} color={C.gold} style={{textShadow: `3px 3px 0 ${C.ink}`}}>ACHIEVEMENT UNLOCKED</Text>
        {TOASTS.slice(0, cut + 1).map(([id, name], i) => {
          const s = spring({frame: f - (cutAt(i) + STAMP_IN_CUT + 8), fps: FPS, config: {damping: 12, stiffness: 160, mass: 0.7}});
          return (
            <div key={id} style={{...box(C.goldPale, 5, C.ink, 7), display: 'flex', gap: 16, alignItems: 'center', padding: 10, translate: `${(1 - s) * 600}px 0px`}}>
              <Img src={staticFile(`art/badges/${id}.svg`)} style={{width: 64, height: 64, rotate: `${(1 - s) * 180}deg`}} />
              <Text size={38}>{name}</Text>
            </div>
          );
        })}
      </div>
      {Array.from({length: MONTAGE_CUTS}, (_, i) => (
        <Burst key={i} at={cutAt(i) + STAMP_IN_CUT} x={STAMP_XY.x} y={STAMP_XY.y} count={22} seed={`m${i}`} power={22} len={40} />
      ))}
      <Flash at={x3} color={C.gold} len={12} peak={0.5} />
      <Confetti at={x3} len={150} />
    </AbsoluteFill>
  );
};

// Each cut slides in, then its stamp slams on the next beat.
const MontageCut: React.FC<{i: number}> = ({i}) => {
  const f = useCurrentFrame();
  const punch = interpolate(f, [STAMP_IN_CUT, STAMP_IN_CUT + 10], [1.05, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.out(Easing.cubic)});
  return (
    <AbsoluteFill style={{background: '#000', scale: punch}}>
      <GameClip id={`market_m${i + 1}`} w={1920} bare sound={1} soundFrom={BEAT} cam={[{x: 0.3, y: 0.52, z: 1.35}, {x: 0.28, y: 0.53, z: 1.45}]} />
    </AbsoluteFill>
  );
};

// The end of the day: the Freedom Wall's posts pin themselves up.
const WallShot: React.FC = () => (
  <AbsoluteFill style={{background: '#000'}}>
    <GameClip id="wall" w={1920} bare sound={0.8} soundFrom={BEAT} cam={[{x: 0.5, y: 0.42, z: 1.2}, {x: 0.5, y: 0.5, z: 1.04}]} />
    <Vignette strength={0.5} />
    <Caption text={'AND THE FREEDOM WALL\nTALKS ABOUT YOUR DAY.'} kicker="END OF THE DAY" at={BEAT * 4} until={BEAT * 13} size={100} />
  </AbsoluteFill>
);
