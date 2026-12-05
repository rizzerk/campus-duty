import React from 'react';
import {AbsoluteFill, Img, Sequence, interpolate, staticFile, useCurrentFrame} from 'remotion';
import {C, BEAT} from '../theme';
import {Badge, GameClip, Text, Wall, box, fade, pop} from '../ui';

export const ZONE = [0, BEAT * 2, BEAT * 4];
export const MONTAGE = BEAT * 8;
export const WALL_AT = MONTAGE + BEAT * 12;
export const DAYS_AT = WALL_AT + BEAT * 10;
export const ENDINGS_AT = DAYS_AT + BEAT * 2;

const CUTS = ['zsof_108_5', 'zsof_148', 'zsof_112', 'zsof_132', 'zsof_52', 'zsof_64'];
const TOASTS = [
  ['streak_10', 'On a Roll'],
  ['section_wizard', 'Section Wizard'],
  ['forgery_detector', 'Forgery Detector'],
  ['sharp_eye', 'Sharp Eye'],
  ['flawless', 'By the Book'],
  ['market_survivor', 'Market Survivor'],
];
const POSTS = [
  {name: 'Anonymous Carolinian', text: 'Window 3 today, so fast! I hadn\'t even finished my coffee and I was done.', color: '#fff3b0', sticker: 'sticker_heart'},
  {name: 'Anonymous Carolinian', text: 'I thought I\'d be stuck in line till noon, but Window 3 was on turbo today. Somebody buy that SA a coffee!', color: '#ffd6e0', sticker: 'sticker_star'},
  {name: 'Anonymous Carolinian', text: 'That stamp sound at Window 3 is like music to my ears as long as it says APPROVED :D', color: '#d6f0ff', sticker: 'sticker_smiley'},
];

const Zone: React.FC = () => {
  const f = useCurrentFrame();
  const tier = ZONE.filter((z) => f >= z).length;
  const at = ZONE[tier - 1];
  const s = pop(f, at, 60, 8);
  const streak = [3, 6, 10][tier - 1];
  return (
    <AbsoluteFill style={{justifyContent: 'center', alignItems: 'center', background: [C.green, C.greenDark, C.ink][tier - 1]}}>
      <Text size={60} color={C.cream} style={{opacity: 0.8}}>{streak} RIGHT CALLS IN A ROW</Text>
      <div style={{transform: `scale(${(0.8 + tier * 0.2) * s}) rotate(${-4 + tier * 2}deg)`, margin: '110px 0'}}>
        <Badge label={`ZONE ×${tier}`} size={140} />
      </div>
      <Text size={46} color={C.gold} style={{opacity: fade(f, at + 10, at + 20)}}>
        {['The music builds.', 'The stamp hits harder.', 'The line waits longer.'][tier - 1]}
      </Text>
    </AbsoluteFill>
  );
};

const Montage: React.FC = () => {
  const f = useCurrentFrame();
  const cut = Math.min(CUTS.length - 1, Math.floor(f / (BEAT * 2)));
  return (
    <AbsoluteFill>
      <Wall color={C.ink} dots="rgba(224,178,58,0.08)" />
      <AbsoluteFill style={{justifyContent: 'center', paddingLeft: 90}}>
        {CUTS.map((c, i) => (
          <Sequence key={c} from={i * BEAT * 2} durationInFrames={BEAT * 2} layout="none">
            <div style={{transform: `rotate(${i % 2 ? 1.5 : -1.5}deg) scale(${1 + (f - i * BEAT * 2) / 3000})`}}>
              <GameClip id={c} w={1160} zoom={1.15} />
            </div>
          </Sequence>
        ))}
      </AbsoluteFill>
      <div style={{position: 'absolute', right: 70, top: 120, width: 520, display: 'flex', flexDirection: 'column', gap: 18}}>
        <Text size={42} color={C.gold}>ACHIEVEMENT UNLOCKED</Text>
        {TOASTS.slice(0, cut + 1).map(([id, name], i) => {
          const s = pop(f, i * BEAT * 2 + 8);
          return (
            <div key={id} style={{...box(C.goldPale, 5, C.ink, 7), display: 'flex', gap: 16, alignItems: 'center', padding: 10, transform: `translateX(${(1 - s) * 600}px)`}}>
              <Img src={staticFile(`art/badges/${id}.svg`)} style={{width: 76, height: 76}} />
              <Text size={40}>{name}</Text>
            </div>
          );
        })}
      </div>
      <Text size={38} color={C.cream} style={{position: 'absolute', left: 90, bottom: 60, opacity: 0.8}}>
        24 achievements · desk upgrades · regulars who come back
      </Text>
    </AbsoluteFill>
  );
};

const WallPosts: React.FC = () => {
  const f = useCurrentFrame();
  return (
    <AbsoluteFill>
      <Wall color="#c99b62" dots="rgba(80,50,20,0.18)" />
      <div style={{position: 'absolute', left: 80, top: 60, display: 'flex', alignItems: 'center', gap: 30}}>
        <Text size={84} color={C.cream} style={{textShadow: `5px 5px 0 ${C.ink}`}}>FREEDOM WALL</Text>
        <div style={{transform: `scale(${pop(f, BEAT * 3)})`}}>
          <Badge label="★ ★ ★" size={60} />
        </div>
      </div>
      {POSTS.map((p, i) => {
        const s = pop(f, 6 + i * 16);
        return (
          <div
            key={i}
            style={{
              ...box(p.color, 5, C.ink, 9),
              position: 'absolute',
              left: 90 + i * 600,
              top: 300 + (i % 2) * 150,
              width: 540,
              padding: 26,
              transform: `scale(${s}) rotate(${[-3, 2, -1.5][i]}deg)`,
            }}
          >
            <Img src={staticFile(`art/wall/${p.sticker}.png`)} style={{position: 'absolute', right: -24, top: -30, width: 90, imageRendering: 'pixelated'}} />
            <Text size={30} color={C.muted}>{p.name}</Text>
            <Text size={42} style={{marginTop: 10, lineHeight: 1.1}}>{p.text}</Text>
          </div>
        );
      })}
      <Text size={50} color={C.cream} style={{position: 'absolute', left: 90, bottom: 80, textShadow: `4px 4px 0 ${C.ink}`, opacity: fade(f, BEAT * 2, BEAT * 3)}}>
        The Freedom Wall talks about how you ran the window today.
      </Text>
    </AbsoluteFill>
  );
};

const Days: React.FC = () => {
  const f = useCurrentFrame();
  const day = Math.min(10, 1 + Math.floor(interpolate(f, [0, BEAT * 2], [0, 9.99], {extrapolateRight: 'clamp'})));
  const endings = f - BEAT * 2;
  return (
    <AbsoluteFill style={{justifyContent: 'center', alignItems: 'center', background: C.mint}}>
      {endings < 0 ? (
        <div style={{...box(C.cream, 8, C.ink, 14), padding: '30px 90px', textAlign: 'center'}}>
          <Text size={50} color={C.red}>ENROLLMENT SEASON</Text>
          <Text size={260} color={C.green}>DAY {day}</Text>
        </div>
      ) : (
        <>
          <Text size={56} color={C.muted} style={{marginBottom: 40}}>ONE EVALUATION. THREE ENDINGS.</Text>
          <div style={{display: 'flex', gap: 40}}>
            {[
              ['KEPT THE POST', C.ok],
              ['ON PROBATION', C.gold],
              ['NOT RENEWED', C.red],
            ].map(([t, col], i) => (
              <div key={t} style={{transform: `scale(${pop(f, BEAT * 2 + i * 12)}) rotate(${[-3, 1, 4][i]}deg)`}}>
                <Badge label={t} color={col} fg={i === 1 ? C.ink : C.cream} size={70} />
              </div>
            ))}
          </div>
        </>
      )}
    </AbsoluteFill>
  );
};

export const Escalation: React.FC = () => (
  <AbsoluteFill>
    <Sequence durationInFrames={MONTAGE}>
      <Zone />
    </Sequence>
    <Sequence from={MONTAGE} durationInFrames={WALL_AT - MONTAGE}>
      <Montage />
    </Sequence>
    <Sequence from={WALL_AT} durationInFrames={DAYS_AT - WALL_AT}>
      <WallPosts />
    </Sequence>
    <Sequence from={DAYS_AT}>
      <Days />
    </Sequence>
  </AbsoluteFill>
);
