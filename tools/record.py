"""A page for recording the lines yourself, one after another.

    python tools/record.py [--who brick,kenji] [--port 8777]
    python tools/record.py --ship brick,tyger    their takes go in the mod for everybody, all of them anew

It opens in the browser and runs on this computer only. Every take is kept as it was recorded in
voice/takes of the main checkout, also when this runs in a worktree, and goes into the mod trimmed,
levelled and with the phone effect. Neither is in git. In the game, turn on "Your own recordings".
Wordings changed on the page wait in voice/takes/edits.json until they are put in the scripts.
Needs ffmpeg.
"""
import argparse, concurrent.futures, http.server, json, pathlib, shutil, subprocess, sys, threading, urllib.parse, webbrowser

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import voices


def main_checkout():
    """A worktree is thrown away one day; what somebody recorded must not be."""
    try:
        git = subprocess.run(['git', '-C', str(voices.ROOT), 'rev-parse', '--path-format=absolute', '--git-common-dir'], check=True, capture_output=True, text=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return voices.ROOT
    return pathlib.Path(git).parent if git.endswith('.git') else voices.ROOT


TAKES = main_checkout() / 'voice/takes'
EDITS = TAKES / 'edits.json'
PAGE = pathlib.Path(__file__).with_name('record.html')
SOURCE = voices.ROOT / 'voice/lines.json'
ROMAJI = voices.ROOT / 'voice/romaji.json'   # how each word sounds with a Japanese accent, for whoever has 'romaji' in lines.json
LINES = {}
read = None
LIMIT = 50_000_000
busy = threading.Lock()


def refresh():
    """The lines as they are now: they may be reworded while the page is open."""
    global read
    with busy:
        stamp = SOURCE.stat().st_mtime_ns
        if stamp != read:
            voices.DATA = json.loads(SOURCE.read_text(encoding='utf-8'))
            LINES.clear()
            LINES.update({voices.own(line)[0]: line for line in voices.DATA['lines']})
            read = stamp


def files(name):
    """What the page may ask for by this line's name."""
    line = LINES[name]
    first = voices.sound(line, 'a')
    return {
        'raw': TAKES / line['who'] / f'{name}.wav',
        'take': voices.own(line)[1],
        'example': voices.OUT / line['who'] / 'a' / f'{first}.ogg',
    }


def edits():
    """Wordings asked for on the page, by the line's name."""
    return json.loads(EDITS.read_text(encoding='utf-8')) if EDITS.exists() else {}


def edit(name, want):
    """Only noted down: the line and its takes keep their name until the scripts say it too."""
    with busy:
        line, noted = LINES[name], edits()
        noted.pop(name, None)
        if want and want != line.get('say', line['text']):
            noted[name] = {'who': line['who'], 'text': line['text'], 'say': line.get('say', ''), 'want': want}
        EDITS.parent.mkdir(parents=True, exist_ok=True)
        fresh = EDITS.with_suffix('.new.json')
        fresh.write_text(json.dumps(noted, indent=2, ensure_ascii=False) + '\n', encoding='utf-8', newline='\n')
        fresh.replace(EDITS)
        return noted.get(name, {}).get('want', '')


def listing(who):
    wanted = edits()
    people = {k: {'name': c['name'], 'voice': c['voices']['a'], 'romaji': c.get('romaji', False)} for k, c in voices.DATA['characters'].items() if not who or k in who}
    order = list(people)
    return {'people': people, 'romaji': json.loads(ROMAJI.read_text(encoding='utf-8')), 'lines': [
        {'id': name, 'who': line['who'], 'text': line['text'], 'say': line.get('say', ''), 'done': files(name)['raw'].exists(), 'want': wanted.get(name, {}).get('want', '')}
        for name, line in sorted(LINES.items(), key=lambda x: order.index(x[1]['who']) if x[1]['who'] in people else -1) if line['who'] in people]}


def into_mod():
    """Takes made before, perhaps from another checkout: the mod gets those it lacks."""
    refresh()
    todo = [p for p in map(files, LINES) if p['raw'].exists() and not (p['take'].exists() and p['take'].stat().st_mtime >= p['raw'].stat().st_mtime)]
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda p: voices.convert(p['raw'], p['take'], voices.TAKE), todo))
    voices.write_takes()
    return sum(files(name)['raw'].exists() for name in LINES)


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def answer(self, code, body=b'', kind='application/json'):
        self.send_response(code)
        self.send_header('Content-Type', kind)
        self.send_header('Content-Length', str(len(body)))
        self.send_header('Cache-Control', 'no-store')
        self.end_headers()
        self.wfile.write(body)

    def ours(self):
        """Only this page, on this computer: not another site open in the browser."""
        here = f'127.0.0.1:{self.server.server_port}'
        return self.headers.get('Host') == here and self.headers.get('Origin', f'http://{here}') == f'http://{here}'

    def line(self):
        parts = urllib.parse.urlparse(self.path).path.strip('/').split('/')
        refresh()
        return parts if len(parts) == 2 and parts[1] in LINES else (None, None)

    def do_GET(self):
        if not self.ours():
            return self.answer(403)
        if self.path == '/':
            return self.answer(200, PAGE.read_bytes(), 'text/html; charset=utf-8')
        if self.path == '/lines':
            refresh()
            return self.answer(200, json.dumps(listing(self.server.who)).encode())
        what, name = self.line()
        if not name:
            return self.answer(410 if '/ce_vo_' in self.path else 404)   # 410: a line that has been reworded
        path = files(name).get(what)
        if not path or not path.exists():
            return self.answer(404)
        self.answer(200, path.read_bytes(), 'audio/ogg' if path.suffix == '.ogg' else 'audio/wav')

    def do_POST(self):
        what, name = self.line()
        size = int(self.headers.get('Content-Length', 0))
        if not self.ours() or not 0 < size < LIMIT:
            return self.answer(403)
        body = self.rfile.read(size)
        if what == 'edit':
            try:
                want = ' '.join(json.loads(body)['want'].split())
            except (ValueError, KeyError, TypeError, AttributeError):
                return self.answer(400)
            return self.answer(200, json.dumps({'want': edit(name, want)}).encode())
        if what == 'clear':
            # The recording is set aside, not thrown away: it is the one a new take would have replaced too.
            paths = files(name)
            with busy:
                if paths['raw'].exists():
                    paths['raw'].replace(paths['raw'].with_suffix('.before.wav'))
                paths['take'].unlink(missing_ok=True)
                voices.write_takes()
            return self.answer(200, b'{}')
        if what != 'take':
            return self.answer(410)
        if body[:4] != b'RIFF':
            return self.answer(400)
        paths = files(name)
        fresh = paths['raw'].with_suffix('.new.wav')
        with busy:
            fresh.parent.mkdir(parents=True, exist_ok=True)
            fresh.write_bytes(body)
            made = paths['take'].with_suffix('.new.ogg')
            try:
                voices.convert(fresh, made, voices.TAKE)
                seconds = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', str(made)],
                                               check=True, capture_output=True, text=True).stdout.strip() or 0)
            except (subprocess.CalledProcessError, ValueError):
                seconds = 0
            if seconds < 0.4:   # nothing said: the take before it stays
                fresh.unlink(missing_ok=True)
                made.unlink(missing_ok=True)
                return self.answer(422)
            if paths['raw'].exists():
                paths['raw'].replace(paths['raw'].with_suffix('.before.wav'))
            fresh.replace(paths['raw'])
            made.replace(paths['take'])
            voices.write_takes()
        self.answer(200, json.dumps({'seconds': seconds}).encode())


def ship(who):
    """Somebody's lines are finished, or some were done again: all of theirs go into the mod anew,
    made from the recordings as they are now, as the voice that comes with it for everybody."""
    refresh()
    people = voices.DATA['characters']
    if any('recorded' not in people[w] for w in who):
        for w in who:
            people[w].setdefault('recorded', 'A person, recorded for this mod by its author.')
        SOURCE.write_text(json.dumps(voices.DATA, indent=2, ensure_ascii=False) + '\n', encoding='utf-8', newline='\n')
    mine = [(line, files(name)) for name, line in LINES.items() if line['who'] in who]
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda p: voices.convert(p['raw'], p['take'], voices.TAKE), [p for _, p in mine if p['raw'].exists()]))
    voices.write_takes()
    wanted = {path for _, _, _, path in voices.shipped()}
    for w in who:
        for old in (voices.OUT / w / voices.SHIPPED).glob('*.ogg'):
            if old not in wanted:
                old.unlink()   # its line was reworded
    voices.ship(who)
    voices.write_manifest()
    for w in who:
        lines = [(line, p) for line, p in mine if line['who'] == w]
        print(f"{people[w]['name']}: {sum(p['raw'].exists() for _, p in lines)} of {len(lines)} lines are in the mod")
    return voices.check()


def serve(port, who=None):
    server = http.server.ThreadingHTTPServer(('127.0.0.1', port), Handler)
    server.who = who
    return server


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--who', help='some of: ' + ', '.join(voices.DATA['characters']))
    parser.add_argument('--port', type=int, default=8777)
    parser.add_argument('--no-browser', action='store_true')
    parser.add_argument('--ship', metavar='WHO', help='put their takes in the mod for everybody, all of them anew, and stop: ask whoever recorded them first')
    args = parser.parse_args()
    missing = [tool for tool in ('ffmpeg', 'ffprobe') if not shutil.which(tool)]
    if missing:
        sys.exit(f"Not found: {' and '.join(missing)}. No take can be saved without ffmpeg: install it and put it on the PATH.")
    if args.ship:
        if set(args.ship.split(',')) - set(voices.DATA['characters']):
            parser.error('--ship: some of ' + ', '.join(voices.DATA['characters']))
        sys.exit(ship(args.ship.split(',')))
    who = args.who.split(',') if args.who else None
    if set(who or []) - set(voices.DATA['characters']):
        parser.error('--who: some of ' + ', '.join(voices.DATA['characters']))
    server = serve(args.port, who)
    print(f'{into_mod()} of {len(LINES)} lines have a take, in {TAKES}', flush=True)
    address = f'http://127.0.0.1:{args.port}/'
    print(f'{address}   (Ctrl+C to stop)', flush=True)
    if not args.no_browser:
        webbrowser.open(address)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
