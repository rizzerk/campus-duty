// Cuts each clip in src/clips.json out of its recording: take "zsof" is Zsof's playthrough
// (gameplay-campus-duty.mp4 in the repo root), any other take is footage/<take>.mp4 made by
// scripts/record.sh. Each clip becomes a JPEG sequence in public/clips/<id>/ plus its sound in
// public/clips/<id>.wav, so rendering never decodes video. Run from trailer/.
//   node scripts/clips.mjs            every clip
//   node scripts/clips.mjs scan flag  only these ids
import {execFileSync} from 'node:child_process';
import {existsSync, mkdirSync, readFileSync, readdirSync, rmSync} from 'node:fs';
import {createRequire} from 'node:module';
import path from 'node:path';

const {fps, clips} = JSON.parse(readFileSync('src/clips.json', 'utf8'));
// Remotion's own ffmpeg, from the compositor package for this platform.
const {platform, arch} = process;
const target = platform === 'win32' ? 'win32-x64-msvc' : platform === 'darwin' ? `darwin-${arch}` : `linux-${arch}-gnu`;
const pkg = createRequire(import.meta.url).resolve(`@remotion/compositor-${target}/package.json`);
const dir = path.dirname(pkg);
const ffmpeg = path.join(dir, platform === 'win32' ? 'ffmpeg.exe' : 'ffmpeg');
// Its libraries sit next to it; macOS and Linux only find them through the library path.
const env = {...process.env, DYLD_LIBRARY_PATH: dir, LD_LIBRARY_PATH: dir};
const only = process.argv.slice(2);
const missing = new Set();
const short = [];
for (const {id, take, from, secs, fps: clipFps, width} of clips) {
  if (only.length && !only.includes(id)) continue;
  const source = take === 'zsof' ? '../gameplay-campus-duty.mp4' : `footage/${take}.mp4`;
  if (!existsSync(source)) {
    missing.add(take);
    continue;
  }
  const out = `public/clips/${id}`;
  rmSync(out, {recursive: true, force: true});
  mkdirSync(out, {recursive: true});
  const cut = ['-v', 'error', '-ss', String(from), '-i', source, '-t', String(secs)];
  // A clip shown small can be stored smaller (`width`); full-screen ones keep the take's size so
  // the camera can zoom in without blurring.
  const scale = width ? ['-vf', `scale=${width}:-2:flags=lanczos`] : [];
  execFileSync(ffmpeg, [...cut, '-r', String(clipFps ?? fps), ...scale, '-q:v', '3', `${out}/%04d.jpg`], {env});
  execFileSync(ffmpeg, ['-y', ...cut, '-vn', '-ac', '2', '-ar', '48000', `public/clips/${id}.wav`], {env});
  // GameClip asks for secs x fps frames: a clip that runs past the end of its take would be missing some.
  const want = Math.floor(secs * (clipFps ?? fps));
  const got = readdirSync(out).length;
  console.log(got < want ? `clip ${id}: only ${got} of ${want} frames, the take ends first; shorten its secs` : `clip ${id}`);
  if (got < want) short.push(id);
}
if (missing.size) console.log(`missing takes (run scripts/record.sh): ${[...missing].join(', ')}`);
if (short.length) process.exitCode = 1;
