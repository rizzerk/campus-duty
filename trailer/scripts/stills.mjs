import {bundle} from '@remotion/bundler';
import {renderStill, selectComposition} from '@remotion/renderer';
import path from 'node:path';

const frames = process.argv.slice(2).map(Number);
const serveUrl = await bundle({entryPoint: path.resolve('src/index.ts')});
const composition = await selectComposition({serveUrl, id: 'PanelTrailer'});
for (const frame of frames) {
  await renderStill({serveUrl, composition, frame, scale: 0.5, output: path.resolve(`out/stills/f${String(frame).padStart(4, '0')}.png`)});
  console.log('still', frame);
}
