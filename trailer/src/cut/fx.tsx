import React from 'react';
import {AbsoluteFill, Easing, interpolate, random, spring, useCurrentFrame} from 'remotion';
import {C, FONT, FPS, MONO} from '../theme';

// Motion pieces for the new cut. Everything is driven by the frame, so renders are repeatable.
const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

// Text whose letters drop in one after another on a spring, with a slight spin.
export const Kinetic: React.FC<{
  text: string;
  at?: number;
  size: number;
  color?: string;
  shadow?: string;
  stagger?: number;
  font?: string;
  style?: React.CSSProperties;
}> = ({text, at = 0, size, color = C.cream, shadow = C.ink, stagger = 1.6, font = FONT, style}) => {
  const f = useCurrentFrame() - at;
  let i = 0;
  return (
    <div style={{fontFamily: font, fontSize: size, lineHeight: 0.95, color, whiteSpace: 'pre-line', ...style}}>
      {text.split('\n').map((line, l) => (
        <div key={l} style={{display: 'block', whiteSpace: 'pre'}}>
          {[...line].map((ch, k) => {
            const n = i++;
            const s = spring({frame: f - n * stagger, fps: FPS, config: {damping: 11, stiffness: 190, mass: 0.6}});
            return (
              <span
                key={k}
                style={{
                  display: 'inline-block',
                  translate: `0px ${(1 - s) * -size * 0.7}px`,
                  rotate: `${(1 - s) * (n % 2 ? 14 : -14)}deg`,
                  opacity: Math.min(1, s * 1.6),
                  textShadow: `${size * 0.06}px ${size * 0.06}px 0 ${shadow}`,
                }}
              >
                {ch === ' ' ? ' ' : ch}
              </span>
            );
          })}
        </div>
      ))}
    </div>
  );
};

// An SVG stroke that draws itself on from `at` over `len` frames (circles, arrows, ticks), in the
// coordinate space of the parent <svg>.
export const Draw: React.FC<{d: string; at: number; len?: number; color?: string; width?: number; until?: number}> = ({
  d,
  at,
  len = 14,
  color = C.red,
  width = 6,
  until,
}) => {
  const f = useCurrentFrame();
  if (f < at || (until !== undefined && f >= until)) return null;
  const t = interpolate(f, [at, at + len], [0, 1], {...clamp, easing: Easing.out(Easing.cubic)});
  return (
    <path
      d={d}
      fill="none"
      stroke={color}
      strokeWidth={width}
      strokeLinecap="round"
      strokeLinejoin="round"
      pathLength={1}
      strokeDasharray="1 1"
      strokeDashoffset={1 - t}
      style={{filter: `drop-shadow(2px 3px 0 rgba(29,42,34,0.55))`}}
    />
  );
};

// A hand-drawn loop around a box (a little wobbly, overshooting where it closes).
export const loop = (x: number, y: number, w: number, h: number, seed = 1) => {
  const cx = x + w / 2;
  const cy = y + h / 2;
  const rx = w / 2 + 14;
  const ry = h / 2 + 12;
  const points: string[] = [];
  for (let k = 0; k <= 40; k++) {
    const a = -Math.PI * 0.9 + (k / 40) * Math.PI * 2.15;
    const wob = 1 + (random(`${seed}-${k}`) - 0.5) * 0.06;
    points.push(`${(cx + Math.cos(a) * rx * wob).toFixed(1)},${(cy + Math.sin(a) * ry * wob).toFixed(1)}`);
  }
  return `M ${points.join(' L ')}`;
};

// A curved arrow from one point to another, with its head.
export const arrow = (x1: number, y1: number, x2: number, y2: number, bend = 0.25) => {
  const mx = (x1 + x2) / 2 - (y2 - y1) * bend;
  const my = (y1 + y2) / 2 + (x2 - x1) * bend;
  const ang = Math.atan2(y2 - my, x2 - mx);
  const h = 22;
  const l = `${x2 - Math.cos(ang - 0.5) * h},${y2 - Math.sin(ang - 0.5) * h}`;
  const r = `${x2 - Math.cos(ang + 0.5) * h},${y2 - Math.sin(ang + 0.5) * h}`;
  return `M ${x1},${y1} Q ${mx},${my} ${x2},${y2} M ${l} L ${x2},${y2} L ${r}`;
};

// Bits of paper (or ink) bursting out from a point at `at`, falling under gravity.
export const Burst: React.FC<{at: number; x: number; y: number; count?: number; colors?: string[]; power?: number; seed?: string; len?: number}> = ({
  at,
  x,
  y,
  count = 26,
  colors = [C.cream, C.gold, C.paper, C.okBright],
  power = 26,
  seed = 'burst',
  len = 50,
}) => {
  const f = useCurrentFrame() - at;
  if (f < 0 || f > len) return null;
  return (
    <AbsoluteFill style={{pointerEvents: 'none'}}>
      {Array.from({length: count}, (_, k) => {
        const a = random(`${seed}a${k}`) * Math.PI * 2;
        const v = power * (0.45 + random(`${seed}v${k}`) * 0.75);
        const px = x + Math.cos(a) * v * f * 0.9;
        const py = y + Math.sin(a) * v * f * 0.9 + 0.55 * f * f;
        const size = 10 + random(`${seed}s${k}`) * 16;
        return (
          <div
            key={k}
            style={{
              position: 'absolute',
              left: px,
              top: py,
              width: size,
              height: size * 0.6,
              background: colors[k % colors.length],
              border: `2px solid ${C.ink}`,
              rotate: `${random(`${seed}r${k}`) * 360 + f * (k % 2 ? 14 : -14)}deg`,
              opacity: interpolate(f, [len * 0.6, len], [1, 0], clamp),
            }}
          />
        );
      })}
    </AbsoluteFill>
  );
};

// Confetti raining down over the whole frame from `at`.
export const Confetti: React.FC<{at: number; len?: number; count?: number}> = ({at, len = 120, count = 70}) => {
  const f = useCurrentFrame() - at;
  if (f < 0 || f > len) return null;
  const colors = [C.gold, C.cream, C.okBright, C.red, '#d6f0ff'];
  return (
    <AbsoluteFill style={{pointerEvents: 'none', overflow: 'hidden'}}>
      {Array.from({length: count}, (_, k) => {
        const x = random(`cx${k}`) * 1920;
        const speed = 9 + random(`cs${k}`) * 9;
        const y = -40 - random(`cy${k}`) * 500 + f * speed;
        const sway = Math.sin((f + k * 9) / 10) * 30;
        return (
          <div
            key={k}
            style={{
              position: 'absolute',
              left: x + sway,
              top: y,
              width: 18,
              height: 11,
              background: colors[k % colors.length],
              rotate: `${f * (6 + (k % 5) * 3)}deg`,
              opacity: interpolate(f, [len - 25, len], [1, 0], clamp),
            }}
          />
        );
      })}
    </AbsoluteFill>
  );
};

// Light rays turning slowly behind something, fading in at `at`.
export const Rays: React.FC<{at: number; color?: string; size?: number; x?: number; y?: number; strength?: number}> = ({
  at,
  color = 'rgba(224,178,58,0.35)',
  size = 2400,
  x = 960,
  y = 540,
  strength = 1,
}) => {
  const f = useCurrentFrame() - at;
  if (f < 0) return null;
  return (
    <div
      style={{
        position: 'absolute',
        left: x - size / 2,
        top: y - size / 2,
        width: size,
        height: size,
        borderRadius: '50%',
        background: `repeating-conic-gradient(from ${f * 0.8}deg, ${color} 0deg 9deg, transparent 9deg 22deg)`,
        maskImage: 'radial-gradient(circle, black 15%, transparent 62%)',
        WebkitMaskImage: 'radial-gradient(circle, black 15%, transparent 62%)',
        opacity: interpolate(f, [0, 12], [0, strength], clamp),
      }}
    />
  );
};

// A rubber stamp slamming down at `at`: big and rotated, then hard onto the page, with ink spatter.
export const StampSlam: React.FC<{at: number; text: string; color?: string; size?: number; rotate?: number; x?: number; y?: number}> = ({
  at,
  text,
  color = C.red,
  size = 150,
  rotate = -10,
  x = 960,
  y = 540,
}) => {
  const f = useCurrentFrame() - at;
  if (f < 0) return null;
  const drop = interpolate(f, [0, 6], [2.6, 1], {...clamp, easing: Easing.in(Easing.quad)});
  const settle = f > 6 ? 1 + Math.sin((f - 6) * 1.4) * 0.04 * Math.exp(-(f - 6) / 5) : drop;
  return (
    <>
      <div
        style={{
          position: 'absolute',
          left: x,
          top: y,
          translate: '-50% -50%',
          scale: settle,
          rotate: `${rotate}deg`,
          opacity: interpolate(f, [0, 3], [0, 1], clamp),
          fontFamily: FONT,
          fontSize: size,
          color,
          border: `${size * 0.07}px solid ${color}`,
          padding: `${size * 0.05}px ${size * 0.22}px`,
          letterSpacing: size * 0.04,
          background: 'rgba(251,250,244,0.18)',
          maskImage: 'repeating-radial-gradient(circle at 30% 40%, black 0 3px, rgba(0,0,0,0.82) 3px 5px)',
          WebkitMaskImage: 'repeating-radial-gradient(circle at 30% 40%, black 0 3px, rgba(0,0,0,0.82) 3px 5px)',
          whiteSpace: 'nowrap',
        }}
      >
        {text}
      </div>
      <Burst at={at + 6} x={x} y={y} count={18} colors={[color]} power={20} seed={`ink${text}`} len={26} />
    </>
  );
};

// Old-monitor look: scanlines and a faint flicker, over everything.
export const Crt: React.FC<{strength?: number}> = ({strength = 1}) => {
  const f = useCurrentFrame();
  const flicker = 0.04 + random(`flick${Math.floor(f / 2)}`) * 0.05;
  return (
    <AbsoluteFill style={{pointerEvents: 'none', opacity: strength}}>
      <AbsoluteFill style={{backgroundImage: 'repeating-linear-gradient(0deg, rgba(0,0,0,0.28) 0 2px, transparent 2px 5px)'}} />
      <AbsoluteFill style={{background: `rgba(111,191,115,${flicker})`, mixBlendMode: 'screen'}} />
      <AbsoluteFill style={{background: 'radial-gradient(ellipse at center, transparent 55%, rgba(0,0,0,0.6) 100%)'}} />
    </AbsoluteFill>
  );
};

// One split-flap digit: the top half of the old digit folds down over `len` frames from `at`
// to reveal the new one.
export const Flap: React.FC<{from: string; to: string; at: number; len?: number; size: number; color?: string}> = ({
  from,
  to,
  at,
  len = 10,
  size,
  color = C.gold,
}) => {
  const f = useCurrentFrame() - at;
  const t = interpolate(f, [0, len], [0, 1], {...clamp, easing: Easing.in(Easing.quad)});
  const w = size * 0.62;
  const h = size * 1.05;
  const face = (ch: string, half: 'top' | 'bottom', extra?: React.CSSProperties) => (
    <div
      style={{
        position: 'absolute',
        left: 0,
        width: w,
        height: h / 2,
        top: half === 'top' ? 0 : h / 2,
        overflow: 'hidden',
        background: '#13241a',
        borderRadius: half === 'top' ? '10px 10px 0 0' : '0 0 10px 10px',
        ...extra,
      }}
    >
      <div style={{position: 'absolute', left: 0, width: w, top: half === 'top' ? 0 : -h / 2, height: h, display: 'flex', alignItems: 'center', justifyContent: 'center', fontFamily: FONT, fontSize: size, color}}>
        {ch}
      </div>
    </div>
  );
  const flipping = f >= 0 && t < 1;
  const top = f < 0 ? from : to;
  return (
    <div style={{position: 'relative', width: w, height: h, perspective: 800}}>
      {face(top, 'top')}
      {face(f < 0 || t < 0.5 ? from : to, 'bottom')}
      {flipping && t < 0.5 && face(from, 'top', {transformOrigin: 'bottom', rotate: `x ${-t * 180}deg`, filter: `brightness(${1 - t})`})}
      {flipping && t >= 0.5 && face(to, 'bottom', {transformOrigin: 'top', rotate: `x ${(1 - t) * 180}deg`, filter: `brightness(${t})`})}
      <div style={{position: 'absolute', left: 0, width: w, top: h / 2 - 2, height: 4, background: '#08110c'}} />
    </div>
  );
};

// Red light beams sweeping round, like a siren.
export const Siren: React.FC<{color?: string}> = ({color = 'rgba(255,200,80,0.28)'}) => {
  const f = useCurrentFrame();
  return (
    <AbsoluteFill style={{overflow: 'hidden', mixBlendMode: 'screen'}}>
      <div
        style={{
          position: 'absolute',
          left: 960 - 1600,
          top: 540 - 1600,
          width: 3200,
          height: 3200,
          background: `conic-gradient(from ${f * 9}deg, ${color} 0deg 26deg, transparent 26deg 180deg, ${color} 180deg 206deg, transparent 206deg 360deg)`,
        }}
      />
    </AbsoluteFill>
  );
};

// A label typed out like the ISMIS terminal, used for small kickers.
export const MonoLabel: React.FC<{text: string; at?: number; size?: number; color?: string}> = ({text, at = 0, size = 30, color = C.gold}) => {
  const f = useCurrentFrame() - at;
  const shown = Math.max(0, Math.min(text.length, Math.floor(f * 1.4)));
  return <div style={{fontFamily: MONO, fontSize: size, color, letterSpacing: 4, textShadow: `3px 3px 0 ${C.ink}`}}>{text.slice(0, shown)}</div>;
};

// Rings of ink spreading out from a point at `at`, inside a GameClip overlay (layout coordinates).
export const Ring: React.FC<{x: number; y: number; at: number; color?: string; r?: number; count?: number}> = ({x, y, at, color = C.red, r = 90, count = 2}) => {
  const f = useCurrentFrame() - at;
  if (f < 0 || f > 26) return null;
  return (
    <>
      {Array.from({length: count}, (_, k) => {
        const t = interpolate(f - k * 4, [0, 20], [0, 1], {...clamp, easing: Easing.out(Easing.cubic)});
        return <circle key={k} cx={x} cy={y} r={10 + t * r} fill="none" stroke={color} strokeWidth={8 * (1 - t) + 1} opacity={1 - t} />;
      })}
    </>
  );
};

// A short label stuck onto footage (inside a GameClip overlay), popping in at `at`.
export const Tag: React.FC<{x: number; y: number; at: number; text: string; color?: string; fg?: string; rotate?: number; until?: number}> = ({
  x,
  y,
  at,
  text,
  color = C.red,
  fg = C.cream,
  rotate = -4,
  until,
}) => {
  const f = useCurrentFrame() - at;
  if (f < 0 || (until !== undefined && f >= until - at)) return null;
  const s = spring({frame: f, fps: FPS, config: {damping: 10, stiffness: 200, mass: 0.6}});
  const w = text.length * 13 + 26;
  return (
    <g transform={`translate(${x} ${y}) rotate(${rotate}) scale(${s})`}>
      <rect x={-w / 2 + 3} y={-17 + 3} width={w} height={34} fill={C.ink} rx={3} />
      <rect x={-w / 2} y={-17} width={w} height={34} fill={color} stroke={C.ink} strokeWidth={3} rx={3} />
      <text x={0} y={7} textAnchor="middle" fontFamily="Jersey" fontSize={22} fill={fg}>
        {text}
      </text>
    </g>
  );
};
