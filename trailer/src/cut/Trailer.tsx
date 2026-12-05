import React from 'react';
import {AbsoluteFill, Easing} from 'remotion';
import {TransitionSeries, linearTiming} from '@remotion/transitions';
import type {TransitionPresentation, TransitionPresentationComponentProps} from '@remotion/transitions';
import {clockWipe} from '@remotion/transitions/clock-wipe';
import {cube} from '@remotion/transitions/cube';
import {fade} from '@remotion/transitions/fade';
import {iris} from '@remotion/transitions/iris';
import {BEAT} from '../theme';
import {ACTS} from './timeline';
import {ColdOpen} from './ColdOpen';
import {TheJob} from './TheJob';
import {NewRules} from './NewRules';
import {TheLine} from './TheLine';
import {OpenMarket} from './OpenMarket';
import {Verdict} from './Verdict';
import {TitleCard} from './TitleCard';
import {Score} from './Score';

// A punchy cut: the old scene rushes towards the camera and fades as the new one lands from big.
type PunchProps = Record<string, never>;
const Punch: React.FC<TransitionPresentationComponentProps<PunchProps>> = ({children, presentationDirection, presentationProgress: p}) =>
  presentationDirection === 'exiting' ? (
    <AbsoluteFill style={{scale: 1 + p * 0.6, opacity: 1 - p}}>{children}</AbsoluteFill>
  ) : (
    <AbsoluteFill style={{scale: 1.5 - 0.5 * p, opacity: Math.min(1, p * 1.6)}}>{children}</AbsoluteFill>
  );
const punch = (): TransitionPresentation<PunchProps> => ({component: Punch, props: {}});

const timing = (beats: number) => linearTiming({durationInFrames: beats * BEAT, easing: Easing.inOut(Easing.cubic)});

// The new cut: a season at Window 3 told on real footage. Acts overlap by their transitions (in
// beats, see timeline.ts), so the music's beat grid holds.
export const CutTrailer: React.FC = () => {
  const {job, rules, line, market, verdict, title} = ACTS;
  return (
    <AbsoluteFill style={{background: '#000'}}>
      <TransitionSeries>
        <TransitionSeries.Sequence durationInFrames={ACTS.cold.dur}>
          <ColdOpen />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={timing(job.in)} />
        <TransitionSeries.Sequence durationInFrames={job.dur}>
          <TheJob />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={cube({direction: 'from-right', perspective: 2400})} timing={timing(rules.in)} />
        <TransitionSeries.Sequence durationInFrames={rules.dur}>
          <NewRules />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={clockWipe({width: 1920, height: 1080})} timing={timing(line.in)} />
        <TransitionSeries.Sequence durationInFrames={line.dur}>
          <TheLine />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={punch()} timing={timing(market.in)} />
        <TransitionSeries.Sequence durationInFrames={market.dur}>
          <OpenMarket />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={fade()} timing={timing(verdict.in)} />
        <TransitionSeries.Sequence durationInFrames={verdict.dur}>
          <Verdict />
        </TransitionSeries.Sequence>
        <TransitionSeries.Transition presentation={iris({width: 1920, height: 1080})} timing={timing(title.in)} />
        <TransitionSeries.Sequence durationInFrames={title.dur}>
          <TitleCard dur={title.dur} />
        </TransitionSeries.Sequence>
      </TransitionSeries>
      <Score />
    </AbsoluteFill>
  );
};
