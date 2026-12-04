import React from 'react';
import {AbsoluteFill, Img, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import clipData from './clips.json';
import {C, FONT, FPS} from './theme';

export const box = (bg: string, border = 6, borderColor = C.ink, shadow = 0): React.CSSProperties => ({
  background: bg,
  border: `${border}px solid ${borderColor}`,
  boxShadow: shadow ? `${shadow}px ${shadow}px 0 ${C.ink}` : undefined,
  boxSizing: 'border-box',
});

export const pop = (frame: number, at: number, fps = FPS, damping = 12) =>
  spring({frame: frame - at, fps, config: {damping, stiffness: 180, mass: 0.7}});

export const fade = (frame: number, a: number, b: number) =>
  interpolate(frame, [a, b], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});

export const Text: React.FC<{size: number; color?: string; style?: React.CSSProperties; children: React.ReactNode}> = ({
  size,
  color = C.ink,
  style,
  children,
}) => <div style={{fontFamily: FONT, fontSize: size, color, lineHeight: 1, ...style}}>{children}</div>;

export const Wall: React.FC<{color?: string; dots?: string}> = ({color = C.mint, dots = 'rgba(29,42,34,0.06)'}) => (
  <AbsoluteFill
    style={{
      background: color,
      backgroundImage: `radial-gradient(${dots} 3px, transparent 3px)`,
      backgroundSize: '36px 36px',
    }}
  />
);

export const Sign: React.FC<{scale?: number; tagline?: boolean}> = ({scale = 1, tagline = true}) => (
  <div style={{...box(C.green, 8 * scale, C.gold, 12 * scale), padding: `${28 * scale}px ${70 * scale}px`, textAlign: 'center'}}>
    <Text size={170 * scale} color={C.gold} style={{textShadow: `${8 * scale}px ${8 * scale}px 0 ${C.ink}`, letterSpacing: 4 * scale}}>
      CAMPUS DUTY
    </Text>
    {tagline && (
      <Text size={40 * scale} color={C.paper} style={{marginTop: 10 * scale}}>
        Registrar's Office · Window 3 · Enrollment season
      </Text>
    )}
  </div>
);

export const Badge: React.FC<{label: string; color?: string; fg?: string; size?: number; style?: React.CSSProperties}> = ({
  label,
  color = C.gold,
  fg = C.ink,
  size = 40,
  style,
}) => (
  <div style={{...box(color, 5, C.ink, 7), padding: `${size * 0.25}px ${size * 0.5}px`, display: 'inline-block', ...style}}>
    <Text size={size} color={fg}>
      {label}
    </Text>
  </div>
);

export const Portrait: React.FC<{name: string; size: number; style?: React.CSSProperties}> = ({name, size, style}) => (
  <Img src={staticFile(`art/portraits/${name}.png`)} style={{width: size, height: size * 1.2, ...style}} />
);

const CLIP_FRAMES = Object.fromEntries(clipData.clips.map((c) => [c.from, Math.floor(c.secs * clipData.fps)]));

// A gameplay clip, shown from the JPEG frames scripts/clips.mjs cut for it (`from` is seconds into
// the recording and must be listed in src/clips.json).
export const GameClip: React.FC<{from: number; w: number; zoom?: number; origin?: string; label?: string}> = ({
  from,
  w,
  zoom = 1,
  origin = 'center',
  label,
}) => {
  const frame = useCurrentFrame();
  const h = (w * 9) / 16;
  const index = Math.min(CLIP_FRAMES[from] ?? 1, Math.floor((frame * clipData.fps) / FPS) + 1);
  const src = staticFile(`clips/clip_${String(from).replace('.', '_')}/${String(index).padStart(4, '0')}.jpg`);
  return (
    <div style={{...box(C.ink, 10, C.ink, 12), width: w + 20, height: h + 20, overflow: 'hidden', position: 'relative'}}>
      <div style={{width: w, height: h, overflow: 'hidden'}}>
        <Img src={src} style={{width: w, height: h, transform: `scale(${zoom})`, transformOrigin: origin}} />
      </div>
      {label && <Badge label={label} size={26} color={C.red} fg={C.cream} style={{position: 'absolute', left: 18, top: 18}} />}
    </div>
  );
};

export const Wipe: React.FC<{dur: number; children: React.ReactNode}> = ({dur, children}) => {
  const frame = useCurrentFrame();
  const {width} = useVideoConfig();
  const inX = interpolate(frame, [0, 16], [width, 0], {extrapolateRight: 'clamp'});
  const outX = interpolate(frame, [dur - 14, dur], [0, -width], {extrapolateLeft: 'clamp'});
  const reveal = interpolate(frame, [0, 16], [100, 0], {extrapolateRight: 'clamp'});
  return (
    <AbsoluteFill>
      <AbsoluteFill style={{clipPath: `inset(0 0 0 ${reveal}%)`}}>{children}</AbsoluteFill>
      <AbsoluteFill style={{background: C.gold, transform: `translateX(${frame < 20 ? inX : outX}px)`, width: 60, opacity: frame < 20 || frame > dur - 16 ? 1 : 0}} />
    </AbsoluteFill>
  );
};
