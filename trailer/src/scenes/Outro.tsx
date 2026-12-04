import React from 'react';
import {AbsoluteFill, interpolate, useCurrentFrame} from 'remotion';
import {C, BEAT} from '../theme';
import {Portrait, Sign, Text, Wall, box, fade, pop} from '../ui';

const TEAM = [
  ['razel', 'Razel', 'Gameplay programming'],
  ['zsof', 'Zsof', 'Pixel art and UX'],
  ['torcy', 'Torcy', 'Writing and level design'],
];

export const Outro: React.FC<{dur: number}> = ({dur}) => {
  const f = useCurrentFrame();
  const sign = pop(f, 0, 60, 10);
  const end = fade(f, dur - 24, dur);
  return (
    <AbsoluteFill>
      <Wall />
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center'}}>
        <div style={{transform: `scale(${0.6 + sign * 0.4})`, opacity: sign}}>
          <Sign scale={1} />
        </div>
        <div style={{display: 'flex', gap: 80, marginTop: 60}}>
          {TEAM.map(([id, name, role], i) => {
            const s = pop(f, BEAT + i * 8);
            return (
              <div key={id} style={{display: 'flex', alignItems: 'center', gap: 18, transform: `translateY(${(1 - s) * 200}px)`, opacity: s}}>
                <div style={{...box(C.green, 5, C.gold, 6), width: 170, height: 170, overflow: 'hidden'}}>
                  <Portrait name={`team_${id}`} size={170} style={{marginTop: -6}} />
                </div>
                <div>
                  <Text size={50}>{name}</Text>
                  <Text size={28} color={C.green}>{role}</Text>
                </div>
              </div>
            );
          })}
        </div>
        <div style={{marginTop: 54, transform: `scale(${pop(f, BEAT * 3, 60, 9)})`}}>
          <div style={{...box(C.gold, 6, C.ink, 10), padding: '16px 50px'}}>
            <Text size={76}>PRESENTED TO THE PANEL</Text>
          </div>
        </div>
        <Text size={36} color={C.muted} style={{marginTop: 34, opacity: fade(f, BEAT * 4, BEAT * 5)}}>
          A Game Development final project · University of San Carlos
        </Text>
      </AbsoluteFill>
      <AbsoluteFill style={{background: C.ink, opacity: interpolate(end, [0, 1], [0, 1])}} />
    </AbsoluteFill>
  );
};
