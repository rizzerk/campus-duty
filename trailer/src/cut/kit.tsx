import React from 'react';
import {AbsoluteFill, Easing, interpolate, useCurrentFrame} from 'remotion';
import {C, MONO} from '../theme';
import {Kinetic, MonoLabel} from './fx';

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;
const out = {...clamp, easing: Easing.out(Easing.cubic)} as const;

// A big caption that lands on its first frame: the letters drop in on a spring, a gold bar sweeps
// under them, and an optional kicker types itself above. Bottom left on a dark band so it reads
// over bright footage; `top` puts it top left, `center` in the middle with no band. With `until`,
// it slips away over the frames before it, so it's gone before a transition starts.
export const Caption: React.FC<{
  text: string;
  kicker?: string;
  size?: number;
  color?: string;
  center?: boolean;
  top?: boolean;
  at?: number;
  until?: number;
}> = ({text, kicker, size = 120, color = C.cream, center = false, top = false, at = 0, until}) => {
  const f = useCurrentFrame() - at;
  if (f < 0 || (until !== undefined && f >= until - at)) return null;
  const bar = interpolate(f, [6, 22], [0, 1], out);
  const leave = until === undefined ? 0 : interpolate(f, [until - at - 10, until - at], [0, 1], {...clamp, easing: Easing.in(Easing.cubic)});
  const band = interpolate(f, [0, 8], [0, 1], clamp) * (1 - leave);
  return (
    <AbsoluteFill style={{justifyContent: center ? 'center' : top ? 'flex-start' : 'flex-end', alignItems: center ? 'center' : 'flex-start', padding: center ? 0 : top ? '80px 0 0 90px' : '0 0 90px 90px'}}>
      {!center && (
        <AbsoluteFill
          style={{
            opacity: band,
            background: `linear-gradient(${top ? '180deg' : '0deg'}, rgba(8,17,12,0.82) 0%, rgba(8,17,12,0.55) 32%, rgba(8,17,12,0) 58%)`,
          }}
        />
      )}
      <div style={{textAlign: center ? 'center' : 'left', opacity: 1 - leave, translate: `0px ${leave * 40}px`}}>
        {kicker && (
          <div style={{marginBottom: 8}}>
            <MonoLabel text={kicker} />
          </div>
        )}
        <Kinetic text={text} size={size} color={color} stagger={1.2} />
        <div style={{height: 14, marginTop: 14, background: C.gold, boxShadow: `5px 5px 0 ${C.ink}`, width: `${bar * 100}%`, marginLeft: center ? 'auto' : 0, marginRight: center ? 'auto' : 0}} />
      </div>
    </AbsoluteFill>
  );
};

// A flash of colour that fades out over `len` frames, for a hit.
export const Flash: React.FC<{at: number; color?: string; len?: number; peak?: number}> = ({at, color = C.cream, len = 10, peak = 0.7}) => {
  const f = useCurrentFrame() - at;
  if (f < 0 || f > len) return null;
  return <AbsoluteFill style={{background: color, opacity: interpolate(f, [0, len], [peak, 0], clamp)}} />;
};

// Darkened edges, so captions read over busy footage.
export const Vignette: React.FC<{strength?: number}> = ({strength = 0.55}) => (
  <AbsoluteFill style={{background: `radial-gradient(ellipse at center, rgba(0,0,0,0) 45%, rgba(10,18,13,${strength}) 100%)`}} />
);

// A short shake after a hit: returns a pixel offset.
export const shake = (frame: number, at: number, power = 14, len = 12) => {
  const f = frame - at;
  if (f < 0 || f > len) return {x: 0, y: 0};
  const k = power * (1 - f / len);
  return {x: Math.sin(f * 2.7) * k, y: Math.cos(f * 3.3) * k * 0.6};
};

// Text typed out character by character from `at`, `cps` characters a second, with a block cursor.
export const Typed: React.FC<{text: string; at: number; cps?: number; size?: number; color?: string; cursor?: boolean}> = ({
  text,
  at,
  cps = 45,
  size = 46,
  color = C.okBright,
  cursor = true,
}) => {
  const f = useCurrentFrame() - at;
  if (f < 0) return null;
  const shown = Math.min(text.length, Math.floor((f / 60) * cps));
  const blink = Math.floor(f / 15) % 2 === 0;
  return (
    <div style={{fontFamily: MONO, fontSize: size, color, whiteSpace: 'pre'}}>
      {text.slice(0, shown)}
      {cursor && (shown < text.length || blink) && <span style={{background: color, color: 'transparent'}}>_</span>}
    </div>
  );
};
