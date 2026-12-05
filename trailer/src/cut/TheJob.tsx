import React from 'react';
import {AbsoluteFill} from 'remotion';
import {BEAT, C} from '../theme';
import {CamKey, GameClip} from '../ui';
import {Caption, Vignette} from './kit';
import {Draw, Ring, Tag, arrow, loop} from './fx';
import {JOB} from './timeline';

// One student, start to finish, as one unbroken shot: the camera glides from the ID card to the
// reader, the flagged fields, the menus, the stamp and back out, while the captions change on
// the beat and hand-drawn marks point at what the player does. Overlay coordinates are the
// game's 1280x720 layout; frames are inside the act (the clip starts at 19.8 s of the papers take,
// see footage/papers.json).
const CAM: CamKey[] = [
  {at: 0, x: 0.2, y: 0.6, z: 1.5},
  {at: 150, x: 0.5, y: 0.45, z: 1.35},
  {at: 210, x: 0.42, y: 0.52, z: 1.3},
  {at: 270, x: 0.25, y: 0.6, z: 1.55},
  {at: 335, x: 0.45, y: 0.63, z: 1.45},
  {at: 420, x: 0.5, y: 0.5, z: 1.35},
  {at: 520, x: 0.45, y: 0.5, z: 1.35},
  {at: 565, x: 0.3, y: 0.58, z: 1.45},
  {at: 650, x: 0.4, y: 0.5, z: 1.2},
  {at: 770, x: 0.5, y: 0.5, z: 1.05},
  {at: JOB.total, x: 0.5, y: 0.5, z: 1},
];
const CAPTIONS = ['SCAN THE ID.', 'SPOT THE MISMATCH.', 'MAKE THE CALL.', 'NEXT!'];

export const TheJob: React.FC = () => (
  <AbsoluteFill style={{background: '#000'}}>
    <GameClip
      id="job"
      w={1920}
      bare
      sound={0.9}
      soundFrom={BEAT}
      cam={CAM}
      overlay={
        <>
          {/* Scan: the ID card goes to the reader. */}
          <Draw d={loop(32, 362, 132, 160, 1)} at={66} len={16} color={C.gold} until={230} />
          <Draw d={arrow(180, 420, 600, 330, 0.18)} at={96} len={22} color={C.gold} width={7} until={230} />
          <Tag x={780} y={280} at={200} text="RECORD FOUND" color={C.green} until={300} />
          {/* The mismatch: not attached on the paper, required in ISMIS. */}
          <Draw d={loop(186, 416, 172, 22, 2)} at={260} len={14} until={440} />
          <Tag x={272} y={470} at={268} text="NOT ATTACHED" until={440} />
          <Draw d={loop(557, 496, 440, 22, 3)} at={318} len={16} until={440} />
          <Draw d={arrow(360, 440, 552, 500, -0.15)} at={326} len={14} width={5} until={440} />
          <Tag x={780} y={548} at={332} text="REQUIRED" until={440} />
          {/* The call: turn away with the missing item, stamped. */}
          <Draw d={loop(398, 338, 484, 34, 4)} at={436} len={12} color={C.gold} until={462} />
          <Draw d={loop(398, 362, 486, 32, 5)} at={505} len={12} color={C.gold} until={556} />
          <Ring x={270} y={410} at={557} />
          {/* Right call. */}
          <Draw d="M 470 300 l 16 18 l 34 -40" at={676} len={12} color={C.ok} width={9} />
          <Ring x={490} y={300} at={676} color={C.okBright} />
        </>
      }
    />
    <Vignette strength={0.55} />
    {CAPTIONS.map((text, i) => (
      <Caption
        key={text}
        text={text}
        kicker={`THE JOB · ${i + 1} / ${CAPTIONS.length}`}
        at={JOB.starts[i] + 10}
        until={i < CAPTIONS.length - 1 ? JOB.starts[i + 1] + 6 : undefined}
        size={i === CAPTIONS.length - 1 ? 170 : 120}
      />
    ))}
  </AbsoluteFill>
);
