// Brings the rendered mix up to a presentation loudness without flattening it: measures the raw
// render's integrated loudness, raises everything by one fixed gain to TARGET, and limits the
// peaks (stamps, bells) under CEILING. Plain loudness normalisation rides the gain up and down
// over time, which made the quiet cold open as loud as the open market climax.
// Needs a full ffmpeg on the PATH (the meter and limiter aren't in Remotion's own ffmpeg); without
// one it falls back to Remotion's ffmpeg and plain normalisation, and says so.
//   node scripts/master.mjs [in] [out]    defaults: out/panel-trailer-raw.mp4 out/panel-trailer.mp4
import {spawnSync} from 'node:child_process';
import {createRequire} from 'node:module';
import path from 'node:path';

const TARGET = -15; // LUFS: loud enough for a projector's speakers, close to what video sites play at
const CEILING = -1.5; // dBFS

const [input = 'out/panel-trailer-raw.mp4', output = 'out/panel-trailer.mp4'] = process.argv.slice(2);
const encode = ['-ar', '48000', '-c:a', 'aac', '-b:a', '256k', output];

const run = (ffmpeg, args, env = process.env) => {
  const result = spawnSync(ffmpeg, args, {env, encoding: 'utf8'});
  if (result.error || result.status !== 0) throw new Error(`${ffmpeg} failed: ${result.error ?? result.stderr}`);
  return result.stderr + result.stdout;
};

const system = spawnSync('ffmpeg', ['-hide_banner', '-filters'], {encoding: 'utf8'});
if (!system.error && /\balimiter\b/.test(system.stdout) && /\bebur128\b/.test(system.stdout)) {
  // ebur128 prints its summary, ending with the integrated loudness, on stderr.
  const found = [...run('ffmpeg', ['-nostats', '-i', input, '-vn', '-af', 'ebur128', '-f', 'null', '-']).matchAll(/I:\s+(-?[\d.]+) LUFS/g)];
  if (!found.length) throw new Error(`could not measure the loudness of ${input}`);
  const before = Number(found[found.length - 1][1]);
  const gain = TARGET - before;
  const limit = Math.pow(10, CEILING / 20).toFixed(3);
  run('ffmpeg', ['-v', 'error', '-y', '-i', input, '-c:v', 'copy', '-af', `volume=${gain.toFixed(2)}dB,alimiter=limit=${limit}:attack=2:release=80:level=0`, ...encode]);
  console.log(`master: ${before.toFixed(1)} LUFS raw, ${gain >= 0 ? '+' : ''}${gain.toFixed(1)} dB, peaks limited to ${CEILING} dBFS -> ${output}`);
} else {
  const {platform, arch} = process;
  const target = platform === 'win32' ? 'win32-x64-msvc' : platform === 'darwin' ? `darwin-${arch}` : `linux-${arch}-gnu`;
  const dir = path.dirname(createRequire(import.meta.url).resolve(`@remotion/compositor-${target}/package.json`));
  // Remotion's ffmpeg finds its libraries next to it only through the library path.
  const env = {...process.env, DYLD_LIBRARY_PATH: dir, LD_LIBRARY_PATH: dir};
  run(path.join(dir, platform === 'win32' ? 'ffmpeg.exe' : 'ffmpeg'), ['-v', 'error', '-y', '-i', input, '-c:v', 'copy', '-af', `loudnorm=I=${TARGET}:TP=${CEILING}:LRA=11`, ...encode], env);
  console.log(`master: no full ffmpeg on the PATH, so plain normalisation (flatter dynamics) -> ${output}. Install ffmpeg for the proper master.`);
}
