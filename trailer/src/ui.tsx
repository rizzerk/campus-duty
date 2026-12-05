import React from 'react';
import {AbsoluteFill, Audio, Easing, Img, Sequence, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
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

// Each clip's frame rate (the file's default unless the clip says otherwise) and frame count.
const CLIPS: Record<string, {fps: number; frames: number}> = Object.fromEntries(
  clipData.clips.map((c: {id: string; secs: number; fps?: number}) => {
    const fps = c.fps ?? clipData.fps;
    return [c.id, {fps, frames: Math.floor(c.secs * fps)}];
  }),
);

// Where the camera looks in a clip: x and y are the point kept centred (0 to 1 across the
// recording) and z the zoom (1 shows the whole window).
export type Cam = {x: number; y: number; z: number};
// A camera keyframe: the framing to reach at frame `at` of the clip.
export type CamKey = Cam & {at: number};
const WHOLE: Cam = {x: 0.5, y: 0.5, z: 1};

// The framing at `frame`: eased between two framings over `length` frames, or along keyframes.
const framing = (cam: [Cam, Cam] | CamKey[] | undefined, frame: number, length: number): Cam => {
  const ease = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.inOut(Easing.cubic)} as const;
  if (!cam) return WHOLE;
  const keys: CamKey[] = 'at' in cam[0] ? (cam as CamKey[]) : [{...cam[0], at: 0}, {...cam[1], at: length}];
  const next = keys.findIndex((k) => k.at > frame);
  if (next === -1) return keys[keys.length - 1];
  if (next === 0) return keys[0];
  const a = keys[next - 1];
  const b = keys[next];
  const t = interpolate(frame, [a.at, b.at], [0, 1], ease);
  return {x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t, z: a.z + (b.z - a.z) * t};
};

// A gameplay clip, shown from the JPEG frames scripts/clips.mjs cut for it (`id` must be listed in
// src/clips.json). Framed by default; `bare` fills its box with no frame, for full-screen shots.
// `cam` pans and zooms from the first framing to the second over `camDur` frames (the clip's
// length by default), or along keyframes ({x, y, z, at}), and `sound` plays the clip's own game sound effects at that volume (from `soundFrom` frames in, so a
// clip fading in over the same moment doesn't double it). `overlay` is drawn over the
// picture and moves with the camera: an <svg> in the game's own 1280x720 layout coordinates.
export const GameClip: React.FC<{
  id: string;
  w: number;
  zoom?: number;
  origin?: string;
  label?: string;
  bare?: boolean;
  cam?: [Cam, Cam] | CamKey[];
  camDur?: number;
  sound?: number;
  soundFrom?: number;
  overlay?: React.ReactNode;
}> = ({id, w, zoom = 1, origin = 'center', label, bare = false, cam, camDur, sound = 0, soundFrom = 0, overlay}) => {
  const frame = useCurrentFrame();
  const h = (w * 9) / 16;
  const {fps, frames: total} = CLIPS[id] ?? {fps: clipData.fps, frames: 1};
  const index = Math.min(total, Math.floor((frame / FPS) * fps) + 1);
  const src = staticFile(`clips/${id}/${String(index).padStart(4, '0')}.jpg`);
  const length = camDur ?? Math.round((total / fps) * FPS);
  const at = framing(cam, frame, length);
  const z = at.z * zoom;
  const fx = at.x;
  const fy = at.y;
  const left = Math.min(0, Math.max(w - w * z, w / 2 - fx * w * z));
  const top = Math.min(0, Math.max(h - h * z, h / 2 - fy * h * z));
  const picture = cam ? (
    <>
      <Img src={src} style={{position: 'absolute', left, top, width: w * z, height: h * z}} />
      {overlay && (
        <svg viewBox="0 0 1280 720" style={{position: 'absolute', left, top, width: w * z, height: h * z, overflow: 'visible'}}>
          {overlay}
        </svg>
      )}
    </>
  ) : (
    <Img src={src} style={{width: w, height: h, transform: `scale(${zoom})`, transformOrigin: origin}} />
  );
  const audio = sound > 0 && (
    <Sequence from={soundFrom} layout="none">
      <Audio src={staticFile(`clips/${id}.wav`)} volume={sound} trimBefore={soundFrom} />
    </Sequence>
  );
  if (bare) {
    return (
      <div style={{width: w, height: h, overflow: 'hidden', position: 'relative'}}>
        {picture}
        {audio}
      </div>
    );
  }
  return (
    <div style={{...box(C.ink, 10, C.ink, 12), width: w + 20, height: h + 20, overflow: 'hidden', position: 'relative'}}>
      <div style={{width: w, height: h, overflow: 'hidden', position: 'relative'}}>{picture}</div>
      {label && <Badge label={label} size={26} color={C.red} fg={C.cream} style={{position: 'absolute', left: 18, top: 18}} />}
      {audio}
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
