import {continueRender, delayRender, staticFile} from 'remotion';

export const C = {
  ink: '#1d2a22',
  green: '#1f5a3d',
  greenDark: '#143d29',
  gold: '#e0b23a',
  goldDark: '#8a6410',
  goldPale: '#fff6d9',
  cream: '#fbfaf4',
  paper: '#f3efe2',
  mint: '#dfe7e4',
  muted: '#55604f',
  soft: '#9fb0aa',
  red: '#b8382a',
  redPale: '#fbe3df',
  ok: '#2f7d46',
  okBright: '#6fbf73',
  blue: '#3b6ea5',
  screen: '#0f2a1c',
};

export const FPS = 60;
export const BEAT = 30;
export const BAR = 120;
export const sec = (s: number) => Math.round(s * FPS);

export const SCENES = {
  hook: {from: 0, dur: sec(10)},
  loop: {from: sec(10), dur: sec(20)},
  mech: {from: sec(30), dur: sec(25)},
  esc: {from: sec(55), dur: sec(15)},
  outro: {from: sec(70), dur: sec(5)},
};

export const TOTAL = sec(75);

export const FONT = 'Jersey, sans-serif';
export const MONO = 'JBMono, monospace';

const handle = delayRender('fonts');
Promise.all([
  new FontFace('Jersey', `url(${staticFile('fonts/Jersey20-Regular.ttf')})`).load(),
  new FontFace('JBMono', `url(${staticFile('fonts/JetBrainsMono.ttf')})`).load(),
])
  .then((faces) => faces.forEach((f) => document.fonts.add(f)))
  .finally(() => continueRender(handle));
