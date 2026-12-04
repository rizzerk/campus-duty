// Cuts each clip in src/clips.json out of the gameplay recording as a JPEG sequence in
// public/clips/<name>/, so rendering never decodes video. Run from trailer/.
import {execFileSync} from 'node:child_process';
import {mkdirSync, readFileSync, rmSync} from 'node:fs';
import {createRequire} from 'node:module';
import path from 'node:path';

const {fps, clips} = JSON.parse(readFileSync('src/clips.json', 'utf8'));
// Remotion's own ffmpeg, from the compositor package for this platform.
const {platform, arch} = process;
const target = platform === 'win32' ? 'win32-x64-msvc' : platform === 'darwin' ? `darwin-${arch}` : `linux-${arch}-gnu`;
const pkg = createRequire(import.meta.url).resolve(`@remotion/compositor-${target}/package.json`);
const ffmpeg = path.join(path.dirname(pkg), platform === 'win32' ? 'ffmpeg.exe' : 'ffmpeg');
const source = process.argv[2] ?? '../gameplay-campus-duty.mp4';
for (const {from, secs} of clips) {
  const dir = `public/clips/clip_${String(from).replace('.', '_')}`;
  rmSync(dir, {recursive: true, force: true});
  mkdirSync(dir, {recursive: true});
  execFileSync(ffmpeg, ['-v', 'error', '-ss', String(from), '-i', source, '-t', String(secs), '-r', String(fps), '-vf', 'scale=1600:-2', '-q:v', '3', `${dir}/%04d.jpg`]);
  console.log('clip', from);
}
