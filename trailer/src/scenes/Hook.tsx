import React from 'react';
import {AbsoluteFill, interpolate, useCurrentFrame} from 'remotion';
import {C, BEAT} from '../theme';
import {Badge, Portrait, Sign, Text, Wall, box, fade, pop} from '../ui';

const LINE = ['student_0', 'student_1', 'student_2', 'student_3', 'student_4', 'student_5', 'student_6', 'student_7'];
const WORDS = [
  {at: BEAT * 1, text: 'ENROLLMENT SEASON.', color: C.green},
  {at: BEAT * 4, text: 'ONE WINDOW.', color: C.ink},
  {at: BEAT * 6, text: 'ONE STUDENT ASSISTANT.', color: C.ink},
  {at: BEAT * 8, text: 'A LINE THAT NEVER ENDS.', color: C.red},
];
const TITLE_AT = BEAT * 11;

export const Hook: React.FC = () => {
  const f = useCurrentFrame();
  // The line is already there on the first frame (16 faces, 3840 px), and keeps shuffling left.
  const lineX = interpolate(f, [0, TITLE_AT], [0, -1900], {extrapolateRight: 'clamp'});
  const serving = Math.min(347, Math.floor(interpolate(f, [0, TITLE_AT], [1, 347], {extrapolateRight: 'clamp'}) ** 1));
  const titleIn = pop(f, TITLE_AT, 60, 9);
  const stamp = pop(f, TITLE_AT + BEAT * 3, 60, 14);
  const wordsOut = fade(f, TITLE_AT - 10, TITLE_AT);
  return (
    <AbsoluteFill>
      <Wall />
      <div style={{position: 'absolute', top: 40, right: 50, ...box(C.screen, 6, C.ink, 8), padding: '14px 26px'}}>
        <Text size={30} color={C.okBright}>NOW SERVING</Text>
        <Text size={78} color={C.gold}>#{String(serving).padStart(3, '0')}</Text>
      </div>
      <div style={{position: 'absolute', bottom: 150, left: lineX, display: 'flex', gap: 10, opacity: 1 - wordsOut * 0.6}}>
        {[...LINE, ...LINE].map((n, i) => (
          <Portrait key={i} name={n} size={230} style={{transform: `translateY(${Math.sin((f + i * 17) / 9) * 6}px)`}} />
        ))}
      </div>
      <div style={{position: 'absolute', bottom: 0, left: 0, right: 0, height: 170, background: '#a9744a', borderTop: `10px solid ${C.ink}`}} />
      <AbsoluteFill style={{justifyContent: 'center', alignItems: 'center', opacity: 1 - wordsOut}}>
        {WORDS.map((w, i) => {
          const s = pop(f, w.at);
          const next = WORDS[i + 1];
          const gone = next && i > 0 ? fade(f, next.at - 4, next.at) : 0;
          if (f < w.at) return null;
          return (
            <div
              key={w.text}
              style={{
                position: 'absolute',
                top: i === 0 ? 250 : 430,
                transform: `scale(${0.4 + s * 0.6}) rotate(${(1 - s) * -6}deg)`,
                opacity: 1 - gone,
              }}
            >
              <Text size={i === 0 ? 120 : 150} color={w.color} style={{textShadow: `6px 6px 0 ${i === 3 ? C.ink : C.cream}`}}>
                {w.text}
              </Text>
            </div>
          );
        })}
      </AbsoluteFill>
      {f >= TITLE_AT && (
        <AbsoluteFill style={{justifyContent: 'center', alignItems: 'center', background: `rgba(29,42,34,${0.55 * titleIn})`}}>
          <div style={{transform: `translateY(${(1 - titleIn) * -700}px)`}}>
            <Sign />
          </div>
          <div style={{marginTop: 50, opacity: fade(f, TITLE_AT + BEAT * 4, TITLE_AT + BEAT * 5)}}>
            <Text size={56} color={C.cream} style={{textShadow: `4px 4px 0 ${C.ink}`}}>
              Check the papers. Route the students. Keep the line moving.
            </Text>
          </div>
          <div
            style={{
              position: 'absolute',
              right: 300,
              top: 200,
              opacity: stamp > 0.01 ? 1 : 0,
              transform: `scale(${3 - stamp * 2}) rotate(-12deg)`,
            }}
          >
            <Badge label="APPROVED" color="transparent" fg={C.red} size={70} style={{border: `8px solid ${C.red}`, boxShadow: 'none'}} />
          </div>
        </AbsoluteFill>
      )}
    </AbsoluteFill>
  );
};
