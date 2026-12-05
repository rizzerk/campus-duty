import React from 'react';
import {AbsoluteFill, Composition, Sequence} from 'remotion';
import {C, FPS, SCENES, TOTAL} from './theme';
import {Wipe} from './ui';
import {Hook} from './scenes/Hook';
import {CoreLoop} from './scenes/CoreLoop';
import {Mechanics} from './scenes/Mechanics';
import {Escalation} from './scenes/Escalation';
import {Outro} from './scenes/Outro';
import {Soundtrack} from './Soundtrack';
import {CutTrailer} from './cut/Trailer';
import {CUT_TOTAL} from './cut/timeline';

const Trailer: React.FC = () => {
  const {hook, loop, mech, esc, outro} = SCENES;
  return (
    <AbsoluteFill style={{background: C.ink}}>
      <Sequence durationInFrames={hook.dur}>
        <Hook />
      </Sequence>
      <Sequence from={loop.from} durationInFrames={loop.dur}>
        <Wipe dur={loop.dur}>
          <CoreLoop />
        </Wipe>
      </Sequence>
      <Sequence from={mech.from} durationInFrames={mech.dur}>
        <Wipe dur={mech.dur}>
          <Mechanics />
        </Wipe>
      </Sequence>
      <Sequence from={esc.from} durationInFrames={esc.dur}>
        <Wipe dur={esc.dur}>
          <Escalation />
        </Wipe>
      </Sequence>
      <Sequence from={outro.from} durationInFrames={outro.dur}>
        <Outro dur={outro.dur} />
      </Sequence>
      <Soundtrack />
    </AbsoluteFill>
  );
};

// PanelTrailer is the new cut on recorded footage (src/cut/). OriginalCut is the first cut
// (src/scenes/), kept to compare against.
export const Root: React.FC = () => (
  <>
    <Composition id="PanelTrailer" component={CutTrailer} durationInFrames={CUT_TOTAL} fps={FPS} width={1920} height={1080} />
    <Composition id="OriginalCut" component={Trailer} durationInFrames={TOTAL} fps={FPS} width={1920} height={1080} />
  </>
);
