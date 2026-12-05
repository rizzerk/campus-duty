import React from 'react';
import {AbsoluteFill, Easing, Sequence, interpolate, useCurrentFrame} from 'remotion';
import {C, BEAT, MONO} from '../theme';
import {Badge, GameClip, Portrait, Text, Wall, box, fade, pop} from '../ui';

export const PANEL = BEAT * 16;

const Frame: React.FC<{n: number; title: string; callout: string; line: string; clip: string; children: React.ReactNode}> = ({
  n,
  title,
  callout,
  line,
  clip,
  children,
}) => {
  const f = useCurrentFrame();
  const enter = pop(f, 0, 60, 14);
  const out = fade(f, PANEL - 14, PANEL);
  return (
    <AbsoluteFill style={{opacity: 1 - out}}>
      <Wall color={n === 2 ? C.paper : C.mint} />
      <div style={{position: 'absolute', left: 70, top: 60, transform: `translateX(${(1 - enter) * -300}px)`}}>
        <Text size={34} color={C.goldDark}>MECHANIC {n} / 3</Text>
        <Text size={96} color={C.green} style={{marginTop: 6}}>{title}</Text>
      </div>
      <div style={{position: 'absolute', left: 70, top: 250, width: 1060, height: 760}}>{children}</div>
      <div style={{position: 'absolute', right: 70, top: 250, width: 660, display: 'flex', flexDirection: 'column', gap: 30}}>
        <div style={{transform: `scale(${pop(f, BEAT * 2)}) rotate(-3deg)`, alignSelf: 'flex-start'}}>
          <Badge label={callout} size={46} />
        </div>
        <div style={{transform: `translateY(${(1 - pop(f, BEAT)) * 400}px)`}}>
          <GameClip id={clip} w={620} label="IN GAME" />
        </div>
        <Text size={40} color={C.ink} style={{opacity: fade(f, BEAT * 3, BEAT * 4), lineHeight: 1.1}}>{line}</Text>
      </div>
    </AbsoluteFill>
  );
};

const Row: React.FC<{k: string; v: string; mono?: boolean; hot?: boolean; color?: string}> = ({k, v, mono, hot, color}) => (
  <div
    style={{
      display: 'flex',
      justifyContent: 'space-between',
      padding: '10px 14px',
      background: hot ? 'rgba(184,56,42,0.18)' : 'transparent',
      outline: hot ? `4px solid ${C.red}` : 'none',
      fontFamily: mono ? MONO : undefined,
    }}
  >
    <span style={{fontSize: mono ? 26 : 34, color: color ?? (mono ? C.okBright : C.muted)}}>{k}</span>
    <span style={{fontSize: mono ? 26 : 34, color: color ?? (mono ? '#e8f5e9' : C.ink), fontWeight: mono ? 700 : 400}}>{v}</span>
  </div>
);

const Papers: React.FC = () => {
  const f = useCurrentFrame();
  const hot = f > BEAT * 6;
  const flag = pop(f, BEAT * 6);
  const scan = interpolate(f, [BEAT * 2, BEAT * 6], [0, 100], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
  return (
    <div style={{display: 'flex', gap: 40, fontFamily: 'Jersey'}}>
      <div style={{...box(C.cream, 6, C.ink, 10), width: 470, padding: 24, transform: `rotate(-2deg) translateY(${(1 - pop(f, 6)) * 500}px)`}}>
        <Text size={40}>CLEARANCE CHECKLIST</Text>
        <Text size={26} color={C.muted} style={{margin: '6px 0 14px'}}>Student #255 · Rafael Flores</Text>
        <Row k="Library clearance" v="Missing" hot={hot} />
        <Row k="Exit survey" v="Attached" />
        <Row k="Graduation fee" v="Attached" />
        <Row k="Graduation photo" v="Attached" />
      </div>
      <div style={{...box(C.screen, 10, '#3a463e', 10), width: 540, padding: 22, transform: `translateY(${(1 - pop(f, 14)) * 500}px)`, position: 'relative', overflow: 'hidden'}}>
        <div style={{fontFamily: MONO, fontSize: 28, color: C.gold, marginBottom: 12}}>ISMIS · Student record</div>
        <Row mono k="ID number" v="20238365" />
        <Row mono k="Program" v="BSCE · 4th yr" />
        <Row mono k="Library clearance" v="Required" hot={hot} color={hot ? '#ffb4a8' : undefined} />
        <Row mono k="Exit survey" v="Required" />
        <Row mono k="Graduation fee" v="Required" />
        <div style={{position: 'absolute', left: 0, right: 0, top: `${scan}%`, height: 6, background: C.okBright, opacity: scan > 0 && scan < 100 ? 0.8 : 0}} />
      </div>
      <div
        style={{
          position: 'absolute',
          left: 330,
          top: 430,
          transform: `scale(${flag * 1.1}) rotate(-8deg)`,
        }}
      >
        <Badge label="⚑ MISMATCH FLAGGED" color={C.red} fg={C.cream} size={54} />
      </div>
      <Text size={40} color={C.ok} style={{position: 'absolute', left: 0, top: 620, opacity: fade(f, BEAT * 9, BEAT * 10)}}>
        Real flags calm the line. False alarms cost patience.
      </Text>
    </div>
  );
};

const OFFICES = [
  {name: 'CASHIER', status: () => 'OPEN · long line', color: C.ok},
  {name: 'CONSULTATION', status: (f: number) => (f < BEAT * 5 ? 'OPEN' : 'ON BREAK · 10:30'), color: C.ok},
  {name: "DEAN'S OFFICE", status: () => 'OVERLOADS ONLY', color: C.gold},
];

// Where the student sits: over the first bench seat, the portrait's lower part behind the bench.
const SEAT = {x: 211, y: 440};

const Offices: React.FC = () => {
  const f = useCurrentFrame();
  // The student walks up to Consultation, finds it on break, then takes the first bench seat
  // (the bench is drawn over their legs, so they read as sitting on it).
  const walk = [BEAT * 2, BEAT * 5, BEAT * 7, BEAT * 10];
  const ease = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.inOut(Easing.cubic)} as const;
  const x = interpolate(f, walk, [40, 400, 400, SEAT.x], ease);
  const y = interpolate(f, walk, [330, 140, 140, SEAT.y], ease);
  const wasted = f > BEAT * 5 && f < BEAT * 7.5;
  const seated = f >= BEAT * 10;
  return (
    <div style={{position: 'relative', width: 1060, height: 760}}>
      {OFFICES.map((o, i) => {
        const st = o.status(f);
        const closed = st.startsWith('ON BREAK');
        return (
          <div
            key={o.name}
            style={{
              ...box(closed ? C.redPale : C.cream, 6, C.ink, 8),
              position: 'absolute',
              left: i * 355,
              top: 0,
              width: 330,
              padding: 18,
              transform: `scale(${pop(f, i * 8)})`,
            }}
          >
            <Text size={40}>{o.name}</Text>
            <div style={{...box(closed ? C.red : o.color, 0), padding: '6px 10px', marginTop: 10, display: 'inline-block'}}>
              <Text size={30} color={C.cream}>{st}</Text>
            </div>
          </div>
        );
      })}
      <div style={{position: 'absolute', left: x, top: y, transition: 'none'}}>
        <Portrait name="student_4" size={150} />
      </div>
      {wasted && (
        <div style={{position: 'absolute', left: 420, top: 220, transform: `scale(${pop(f, BEAT * 5)}) rotate(6deg)`}}>
          <Badge label="✗ WASTED TRIP" color={C.red} fg={C.cream} size={50} />
        </div>
      )}
      <div style={{...box(C.green, 6, C.ink, 8), position: 'absolute', left: 0, top: 560, width: 700, padding: 16, display: 'flex', alignItems: 'center', gap: 20}}>
        <Text size={42} color={C.gold}>HOLD BENCH</Text>
        {[0, 1, 2].map((s) => (
          <div key={s} style={{...box(s === 0 && seated ? C.gold : C.greenDark, 4, C.ink), width: 120, height: 70, display: 'flex', justifyContent: 'center', alignItems: 'center'}}>
            <Text size={28} color={s === 0 && seated ? C.ink : C.soft}>{s === 0 && seated ? 'WAITING' : 'free'}</Text>
          </div>
        ))}
      </div>
      <Text size={36} color={C.muted} style={{position: 'absolute', left: 740, top: 585, width: 320, opacity: fade(f, BEAT * 10, BEAT * 11)}}>
        Parked until the office reopens.
      </Text>
    </div>
  );
};

const Favors: React.FC = () => {
  const f = useCurrentFrame();
  const click = BEAT * 5;
  const patience = interpolate(f, [click, click + 40], [0.85, 0.45], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});
  const caught = BEAT * 9;
  return (
    <div style={{position: 'relative', width: 1060, height: 760}}>
      <div style={{position: 'absolute', left: 0, top: 40, transform: `translateX(${(1 - pop(f, 0)) * -400}px)`}}>
        <Portrait name="student_8" size={300} />
      </div>
      <div style={{...box(C.cream, 5, C.ink, 8), position: 'absolute', left: 330, top: 40, width: 700, padding: 22, transform: `scale(${pop(f, BEAT)})`, transformOrigin: 'left center'}}>
        <Text size={44}>"Pamangkin ko sa Dean, ha. Pasagdi na lang ni, dali ra."</Text>
        <Text size={30} color={C.muted} style={{marginTop: 8}}>I'm the Dean's nephew, you know. Just let this through, it's quick.</Text>
      </div>
      <div style={{position: 'absolute', left: 330, top: 240, display: 'flex', gap: 24}}>
        <div style={{transform: `scale(${f > click && f < click + 10 ? 0.92 : pop(f, BEAT * 3)})`}}>
          <Badge label="6  Do the favor" size={44} />
        </div>
        <div style={{transform: `scale(${pop(f, BEAT * 3 + 6)})`, opacity: f > click ? 0.4 : 1}}>
          <Badge label="5  Turn away" color={C.red} fg={C.cream} size={44} />
        </div>
      </div>
      <div style={{position: 'absolute', left: 330, top: 380, width: 700}}>
        <Text size={32} color={C.muted}>THE LINE'S PATIENCE</Text>
        <div style={{...box(C.mint, 5), height: 44, marginTop: 8}}>
          <div style={{width: `${patience * 100}%`, height: '100%', background: patience < 0.5 ? C.red : C.ok}} />
        </div>
        <Text size={30} color={C.red} style={{marginTop: 8, opacity: fade(f, click + 10, click + 20)}}>The line saw that.</Text>
      </div>
      {f >= caught && (
        <div
          style={{
            ...box(C.goldPale, 6, C.ink, 10),
            position: 'absolute',
            left: 60,
            top: 520,
            width: 960,
            padding: 22,
            transform: `translateY(${(1 - pop(f, caught)) * 300}px) rotate(-1deg)`,
          }}
        >
          <Text size={32} color={C.goldDark}>SPOT CHECK · MA'AM LORNA</Text>
          <Text size={44} style={{marginTop: 8}}>"I saw that favor. Don't bend the rules at my window."</Text>
          <Text size={40} color={C.red} style={{marginTop: 10}}>−1 ★</Text>
        </div>
      )}
    </div>
  );
};

export const Mechanics: React.FC = () => (
  <AbsoluteFill>
    <Sequence durationInFrames={PANEL}>
      <Frame n={1} title="PAPERS VS RECORD" callout="SPOT THE MISMATCH" clip="zsof_26" line="Fake signatures, failed prerequisites, short payments, the wrong birthday. It's all in the papers.">
        <Papers />
      </Frame>
    </Sequence>
    <Sequence from={PANEL} durationInFrames={PANEL}>
      <Frame n={2} title="LIVE OFFICES & THE HOLD BENCH" callout="ROUTE IT RIGHT" clip="zsof_135_5" line="Offices open, close and go on break in real time. Send someone to an empty room and they come back angrier.">
        <Offices />
      </Frame>
    </Sequence>
    <Sequence from={PANEL * 2} durationInFrames={PANEL}>
      <Frame n={3} title="FAVORS & SPOT CHECKS" callout="SHE'S WATCHING" clip="zsof_188" line="Bending the rules is fast. Ma'am Lorna spot-checks your stamps every day.">
        <Favors />
      </Frame>
    </Sequence>
  </AbsoluteFill>
);
