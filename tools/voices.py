"""The recordings of what people say: voice/lines.json lists them.

    python tools/voices.py check       every line is still in the scripts, and has all its recordings
    python tools/voices.py manifest    write Audioware's list of the recordings
    python tools/voices.py ship --who brick    put somebody's takes in the mod, for everybody: ask them first
    <VoiceGen python> tools/voices.py make --models <folder> [--who brick,kenji] [--redo "words in the line"]
    <VoiceGen python> tools/voices.py own  --models <folder> --who brick [--redo "words in the line"]

`make` needs Qwen3-TTS (qwen-tts, PyTorch, the 1.7B Base model in <folder>/Base) and ffmpeg. It makes
only what is missing. A voice stays the same because every line is made from its clip in voice/refs;
those clips were invented by the VoiceDesign model from the descriptions in lines.json. Nobody's real
voice was used.

`own` does the same from a clip of your own voice (voice/own/brick.wav, and its exact words in
voice/own/brick.txt). Everything stays in voice/own, which is not in git: voice/own/mod is a mod by
itself. Only use your own voice, or that of somebody who agreed to it.
"""
import argparse, json, pathlib, re, shutil, subprocess, sys, tempfile, zlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = json.loads((ROOT / 'voice/lines.json').read_text(encoding='utf-8'))
OUT = ROOT / 'mod/r6/audioware/CrimeEmpire'
# The languages the game is spoken in. The mod is in English whichever is chosen.
LANGUAGES = ['en-us', 'de-de', 'es-es', 'fr-fr', 'it-it', 'jp-jp', 'kr-kr', 'pl-pl', 'pt-br', 'ru-ru', 'zh-cn']
# Someone on the phone: narrow, pressed together, equally loud.
TRIM = 'silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse,'
PHONE = (TRIM + 'highpass=f=320,lowpass=f=3600,acompressor=threshold=-20dB:ratio=4,loudnorm=I=-18:TP=-2:LRA=7')

# After that, for a voice that comes out too low in the bass or in pitch.
TUNE = {('dakota', 'a'): ',rubberband=pitch=0.953:formant=preserved,bass=g=-6:f=420:w=0.7,treble=g=2:f=2500:w=0.7,loudnorm=I=-18:TP=-2:LRA=7'}

# A take from a microphone: the room's hum and hiss go first, or they count as sound when it is trimmed.
MICROPHONE = 'highpass=f=80,afftdn=nr=12:nf=-45,loudnorm=I=-18:TP=-2:LRA=11,'
# A person's take keeps what trails off under the threshold: 0.1 s before the first sound, 0.35 s after the last.
TAKE = (MICROPHONE + 'silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.1,areverse,'
        'silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.35,areverse,' + PHONE[len(TRIM):])
MINE = 'o'  # the voice generated from somebody's own (voice/own), never part of this mod
MINE_OUT = ROOT / 'voice/own/mod/r6/audioware/CrimeEmpireOwnVoice'
SHIPPED = 'h'   # a person's voice that comes with the mod: 'recorded' in lines.json, copied from the takes by `ship`
OWN = 'r'   # the voice of the lines somebody recorded (tools/record.py); any of them may be missing
OWN_OUT = ROOT / 'mod/r6/audioware/CrimeEmpireTakes'   # private: not in git, and package.ps1 leaves it out


def number(who, text):
    """CEDialogue.IdOf() in Dialogue.reds: the game's own hash and the length."""
    raw = f'CrimeEmpire.{who}.{text}'.encode()
    return zlib.crc32(raw) | (len(raw) & 255) << 32


def sound(line, voice):
    return f"ce_vo_{line['who']}_{voice}_{number(line['who'], line['text'])}"


def recordings():
    for line in DATA['lines']:
        for voice in DATA['characters'][line['who']]['voices']:
            name = sound(line, voice)
            yield line, voice, name, OUT / line['who'] / voice / f'{name}.ogg'


def shipped():
    """Lines a person says in the mod. One may be missing after a rewording: the game plays voice a then."""
    for line in DATA['lines']:
        if DATA['characters'][line['who']].get('recorded'):
            name = sound(line, SHIPPED)
            yield line, SHIPPED, name, OUT / line['who'] / SHIPPED / f'{name}.ogg'


def ship(who):
    """Only the finished takes go in, never the raw ones. Returns how many there were."""
    copied = 0
    for line, _, _, path in shipped():
        take = own(line)[1]
        if line['who'] in who and take.exists():
            path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(take, path)
            copied += 1
    return copied


def own(line):
    name = sound(line, OWN)
    return name, OWN_OUT / line['who'] / f'{name}.ogg'


def mine():
    for line in DATA['lines']:
        name = sound(line, MINE)
        yield line, MINE, name, MINE_OUT / line['who'] / f'{name}.ogg'


def convert(source, target, filters):
    """Into a file beside it first: whatever has the final name counts as made, so half of one must not have it."""
    target.parent.mkdir(parents=True, exist_ok=True)
    part = target.with_suffix('.part.ogg')
    try:
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', str(source), '-af', filters, '-ar', '48000', '-ac', '1', '-c:a', 'libvorbis', '-q:a', '4', str(part)], check=True)
        part.replace(target)
    finally:
        part.unlink(missing_ok=True)


def write_manifest():
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / 'manifest.yml').write_text(manifest(), encoding='utf-8', newline='\n')


def write_takes():
    OWN_OUT.mkdir(parents=True, exist_ok=True)
    (OWN_OUT / 'manifest.yml').write_text(listing([own(line) for line in DATA['lines']], OWN_OUT), encoding='utf-8', newline='\n')


def write_mine():
    used = [r[2:] for r in mine()]
    for path in MINE_OUT.rglob('*.ogg'):
        if path not in [p for _, p in used]:
            path.unlink()   # its line was reworded
    (MINE_OUT / 'manifest.yml').write_text(listing(used, MINE_OUT), encoding='utf-8', newline='\n')


def manifest():
    return listing([r[2:] for r in (*recordings(), *shipped())], OUT)


def listing(sounds, folder):
    rows = ['# Written by tools/voices.py. Do not edit.', 'version: 1.0.0', 'voices:']
    for name, path in sounds:
        if path.exists():
            rows.append(f'  {name}:')
            rows += [f'    {code}: ./{path.relative_to(folder).as_posix()}' for code in LANGUAGES]
    return '\n'.join(rows) + '\n'


def check():
    scripts = '\n'.join(p.read_text(encoding='utf-8') for p in sorted((ROOT / 'mod/r6/scripts/CrimeEmpire').glob('*.reds')))
    scripts = scripts.replace('\\"', '"')
    scripts = re.sub(r'\*(\w[^*"\n]*)\*', r'\1', scripts)   # *stressed words*: bold in the subtitles, not in lines.json
    gangs = '|'.join(re.escape(g) for g in re.findall(r'CEGang\.Make\("\w+", "([^"]+)"', scripts))
    bad = []
    for line in DATA['lines']:
        # As written, with a gang's name filled in, or put together from parts. A placeholder
        # (CEVoices.Plain) is where the text changes: what is around it has to be there.
        text = line['text']
        named = re.sub(gangs, '{enemy}', text, count=1)
        around = line.get('parts') or [p for p in re.split(r'\{racket\}|\{gang\}|\{crew\}|# day|#', text) if p]
        if f'"{text}"' not in scripts and f'"{named}"' not in scripts and not (around != [text] and all(p in scripts for p in around)):
            bad.append(f"no longer in the scripts: {line['who']}: {text}")
    files = set()
    for line, voice, name, path in recordings():
        files.add(path)
        if not path.exists():
            bad.append(f"not recorded: {line['who']} {voice}: {line['text']}")
    for line, _, _, path in shipped():
        files.add(path)
        if not path.exists():
            print(f"no take in the mod, generated instead: {line['who']}: {line['text']}")
    bad += [f'belongs to no line: {p.relative_to(ROOT).as_posix()}' for p in sorted(OUT.rglob('*.ogg')) if p not in files]
    listed = OUT / 'manifest.yml'
    if not listed.exists() or listed.read_text(encoding='utf-8') != manifest():
        bad.append('manifest.yml is out of date: python tools/voices.py manifest')
    print('\n'.join(bad) if bad else f"{len(DATA['lines'])} lines, {sum(p.exists() for p in files)} recordings, all in place")
    return 1 if bad else 0


def make(args):
    import soundfile, torch
    from qwen_tts import Qwen3TTSModel
    todo = {}
    for line, voice, name, path in (mine() if args.what == 'own' else recordings()):
        if (args.who and line['who'] not in args.who.split(',')) or (path.exists() and not (args.redo and args.redo in line['text'])):
            continue
        todo.setdefault((line['who'], voice), []).append((line, path))
    if not todo:
        print('nothing to make')
        return 0
    model = Qwen3TTSModel.from_pretrained(str(pathlib.Path(args.models) / 'Base'), device_map='cuda:0', dtype=torch.bfloat16, attn_implementation='sdpa')
    for (who, voice), jobs in todo.items():
        clip, words = ROOT / f'voice/refs/{who}-{voice}.flac', DATA['characters'][who]['ref']
        if voice == MINE:
            clip = ROOT / f'voice/own/{who}.wav'
            words = clip.with_suffix('.txt').read_text(encoding='utf-8').strip()
        prompt = model.create_voice_clone_prompt(ref_audio=soundfile.read(clip), ref_text=words)
        for start in range(0, len(jobs), 6):
            some = jobs[start:start + 6]
            waves, rate = model.generate_voice_clone(text=[l.get('say', l['text']) for l, _ in some], language=['English'] * len(some), voice_clone_prompt=prompt, max_new_tokens=600)  # it can fail to stop; this is 48 s
            for (line, path), wave in zip(some, waves):
                with tempfile.TemporaryDirectory() as tmp:
                    raw = pathlib.Path(tmp) / 'raw.wav'
                    soundfile.write(raw, wave, rate)
                    convert(raw, path, PHONE + TUNE.get((who, voice), ''))
                seconds = soundfile.info(path).duration
                print(f"{who} {voice} {seconds:5.2f} s {len(line['text'].split()) / seconds:4.1f} words/s  {line['text'][:60]}", flush=True)
    return 0


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('what', choices=['check', 'manifest', 'make', 'own', 'ship'])
    parser.add_argument('--models')
    parser.add_argument('--who')
    parser.add_argument('--redo')
    args = parser.parse_args()
    if args.what == 'own' and not args.who:
        parser.error('own needs --who')
    if args.what in ('make', 'own') and not args.models:
        parser.error(f'{args.what} needs --models')
    if args.who and set(args.who.split(',')) - set(DATA['characters']):
        parser.error('--who: some of ' + ', '.join(DATA['characters']))
    if args.what == 'ship':
        people = [w for w, c in DATA['characters'].items() if c.get('recorded')]
        if not args.who or set(args.who.split(',')) - set(people):
            parser.error("ship needs --who, with 'recorded' in lines.json: " + ', '.join(people))
        if not ship(args.who.split(',')):
            sys.exit(f'No finished takes of {args.who} in {OWN_OUT}: tools/record.py makes them')
    if args.what == 'make':
        code = make(args)
    if args.what == 'own':
        code = make(args)
        write_mine()
    if args.what in ('make', 'manifest', 'ship'):
        write_manifest()
        code = 0
    sys.exit(check() if args.what == 'check' else code)
