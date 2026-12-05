import React from 'react';
import {AbsoluteFill, Easing, interpolate, spring, useCurrentFrame} from 'remotion';
import {BEAT, C, FPS} from '../theme';
import {GameClip, Portrait, Text, box, fade} from '../ui';
import {Kinetic, StampSlam} from './fx';

// The game's own title screen: the camera settles on it, a light sweeps across the sign, an
// APPROVED stamp lands, then a panel slides up under the sign for the team. Roles as on the
// credits screen (data/credits.json).
const TEAM = [
  ['razel', 'Razel', 'Gameplay programming'],
  ['zsof', 'Zsof', 'Pixel art and UX'],
  ['torcy', 'Torcy', 'Writing and level design'],
];
export const SETTLED_AT = BEAT * 3;
export const SHINE_AT = BEAT * 3;
export const APPROVED_AT = BEAT * 4;
export const TAGLINE_AT = BEAT * 5;
export const TEAM_AT = BEAT * 10;

export const TitleCard: React.FC<{dur: number}> = ({dur}) => {
  const f = useCurrentFrame();
  const panel = spring({frame: f - TEAM_AT, fps: FPS, config: {damping: 16, stiffness: 120, mass: 0.9}});
  const shine = interpolate(f, [SHINE_AT, SHINE_AT + 28], [-30, 130], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.inOut(Easing.sin)});
  return (
    <AbsoluteFill style={{background: C.ink}}>
      <GameClip id="title_bg" w={1920} bare cam={[{x: 0.5, y: 0.3, z: 1.18}, {x: 0.5, y: 0.5, z: 1}]} camDur={SETTLED_AT} />
      {/* A light sweeping across the sign (where the title screen draws it) */}
      {f >= SHINE_AT && f <= SHINE_AT + 28 && (
        <div
          style={{
            position: 'absolute',
            left: 360,
            top: 50,
            width: 1220,
            height: 255,
            background: `linear-gradient(105deg, transparent ${shine - 14}%, rgba(255,246,217,0.7) ${shine}%, transparent ${shine + 14}%)`,
            mixBlendMode: 'screen',
          }}
        />
      )}
      <StampSlam at={APPROVED_AT} text="APPROVED" size={78} x={1510} y={95} rotate={-12} />
      <AbsoluteFill style={{justifyContent: 'flex-end', alignItems: 'center', paddingBottom: 66, opacity: fade(f, TAGLINE_AT, TAGLINE_AT + 6) * (1 - fade(f, TEAM_AT - 6, TEAM_AT + 6))}}>
        <div style={{...box('rgba(29,42,34,0.9)', 5, C.gold, 0), padding: '14px 34px'}}>
          <Kinetic text="Check the papers. Route the students. Keep the line moving." size={56} color={C.cream} at={TAGLINE_AT} stagger={0.55} />
        </div>
      </AbsoluteFill>
      {f >= TEAM_AT && (
        <div
          style={{
            position: 'absolute',
            left: 0,
            right: 0,
            top: 330,
            bottom: 0,
            translate: `0px ${(1 - panel) * 760}px`,
            background: 'rgba(20,36,27,0.95)',
            borderTop: `10px solid ${C.gold}`,
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
            gap: 60,
          }}
        >
          <div style={{display: 'flex', gap: 90}}>
            {TEAM.map(([id, name, role], i) => {
              const s = spring({frame: f - (TEAM_AT + BEAT + i * 8), fps: FPS, config: {damping: 10, stiffness: 170, mass: 0.7}});
              return (
                <div key={id} style={{display: 'flex', alignItems: 'center', gap: 20, translate: `0px ${(1 - s) * 160}px`, opacity: Math.min(1, s * 1.5)}}>
                  <div style={{...box(C.green, 5, C.gold, 6), width: 190, height: 190, overflow: 'hidden', rotate: `${(1 - s) * (i - 1) * 20}deg`}}>
                    <Portrait name={`team_${id}`} size={190} style={{marginTop: -6}} />
                  </div>
                  <div>
                    <Text size={60} color={C.cream}>{name}</Text>
                    <Text size={32} color={C.gold}>{role}</Text>
                  </div>
                </div>
              );
            })}
          </div>
          <Text size={40} color={C.cream} style={{opacity: fade(f, TEAM_AT + BEAT * 3, TEAM_AT + BEAT * 4)}}>
            A Game Development final project · University of San Carlos
          </Text>
        </div>
      )}
      <AbsoluteFill style={{background: '#000', opacity: fade(f, dur - 40, dur)}} />
    </AbsoluteFill>
  );
};
