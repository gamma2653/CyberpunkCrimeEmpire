"""The lieutenants' pictures on V's phone, and Endersité's logo in the browser.

    python tools/portraits.py draw <id> <photo.png> <x> <y> <size>   art/portraits/<id>.png, from a square of a photo
    python tools/portraits.py logo                                   art/logo/endersite.png, drawn from nothing
    python tools/portraits.py pack --wolvenkit <WolvenKit.CLI.exe>   mod/archive/pc/mod/CrimeEmpire.archive, from all of them

The photos are screenshots of them as they stand in the game (CECrewConfig.Look in Crew.reds): change a
look and its picture has to be made again. `draw` needs Pillow, numpy and rembg; `pack` needs Pillow and
the WolvenKit console (https://github.com/WolvenKit/WolvenKit, 9.1.1 was used). init.lua gives each
picture its record, and Site.reds names the logo's sheet (crimeempire\\site.inkatlas, part endersite).
"""
import argparse, json, pathlib, shutil, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
ART = ROOT / 'art/portraits'
LOGO = ROOT / 'art/logo/endersite.png'
PEOPLE = ['brick', 'kenji', 'static', 'june']
SIDE = 448
# The game's own are drawn in these two colours, on nearly black blue.
DARK, MIDDLE, LIGHT = (18, 16, 58), (92, 84, 222), (240, 226, 74)


def draw(args):
    import numpy as np
    from PIL import Image, ImageDraw, ImageFilter
    from rembg import remove, new_session
    box = (args.x, args.y, args.x + args.size, args.y + args.size)
    photo = Image.open(args.photo).convert('RGB').crop(box).resize((SIDE, SIDE), Image.LANCZOS)
    mask = remove(photo, session=new_session('isnet-general-use'), only_mask=True).convert('L').filter(ImageFilter.GaussianBlur(1))
    m = np.asarray(mask, float) / 255
    grey = np.asarray(photo.convert('L').filter(ImageFilter.UnsharpMask(3, 120, 2)), float)
    low, high = np.percentile(grey[m > .5], [2, 99])
    tone = np.clip((grey - low) / (high - low), 0, 1) ** 1.05
    # Behind them: rings around the head, and it gets darker outwards.
    yy, xx = np.mgrid[0:SIDE, 0:SIDE]
    far = np.hypot(xx - SIDE / 2, yy - SIDE * .42)
    back = .16 + .10 * ((far // 14) % 2) * np.clip(1 - far / 330, 0, 1)
    tone = tone * m + back * (1 - m)
    tone *= np.where(yy % 4 < 1, .82, 1)
    stops = np.array([DARK, MIDDLE, LIGHT], float)
    out = np.stack([np.interp(tone, [0, .52, 1], stops[:, c]) for c in range(3)], -1)
    picture = Image.fromarray(out.astype('uint8'))
    pen = ImageDraw.Draw(picture)
    for cx, cy, dx, dy in ((14, 14, 1, 1), (SIDE - 15, 14, -1, 1), (14, SIDE - 15, 1, -1), (SIDE - 15, SIDE - 15, -1, -1)):
        pen.line([(cx + 34 * dx, cy), (cx, cy), (cx, cy + 34 * dy)], fill=LIGHT, width=4)
    ART.mkdir(parents=True, exist_ok=True)
    picture.save(ART / f'{args.id}.png')


def logo(args):
    """An accented E standing on the street, and under the line the city goes on downwards: the undercity."""
    from PIL import Image, ImageDraw
    side, k = 256, 4                    # drawn four times the size and scaled down, for smooth edges
    cyan, magenta, ink, white = (2, 215, 242, 255), (224, 38, 120, 255), (7, 7, 11, 255), (240, 240, 245, 255)
    picture = Image.new('RGBA', (side * k, side * k), (0, 0, 0, 0))
    pen = ImageDraw.Draw(picture)
    at = lambda *v: [x * k for x in v]
    pen.rounded_rectangle([0, 0, side * k - 1, side * k - 1], radius=28 * k, fill=ink)
    street = 150
    pen.rectangle(at(70, 50, 92, street - 4), fill=cyan)                            # the E: its stem
    for y, right in ((50, 186), (86, 166), (street - 26, 186)):                     # and its three floors
        pen.rectangle(at(70, y, right, y + 22), fill=cyan)
    pen.polygon(at(116, 38, 140, 38, 168, 10, 144, 10), fill=magenta)               # the accent
    pen.rectangle(at(36, street, 220, street + 6), fill=white)
    for x, w, depth in ((70, 22, 78), (100, 16, 34), (124, 16, 52), (148, 16, 28), (170, 16, 44)):   # the towers below
        top = street + 10
        pen.polygon(at(x, top, x + w, top, x + w, top + depth - w * .6, x + w / 2, top + depth, x, top + depth - w * .6), fill=magenta)
    LOGO.parent.mkdir(parents=True, exist_ok=True)
    picture.resize((side, side), Image.LANCZOS).save(LOGO)
    print(LOGO)


def rect(kind, left, top, right, bottom):
    if kind == 'Rect':
        return {'$type': 'Rect', 'bottom': bottom, 'left': left, 'right': right, 'top': top}
    return {'$type': 'RectF', 'Bottom': bottom, 'Left': left, 'Right': right, 'Top': top}


def path(value):
    return {'DepotPath': {'$type': 'ResourcePath', '$storage': 'string' if value else 'uint64', '$value': value or '0'}, 'Flags': 'Soft'}


def atlas(name, names, across):
    """A sheet of square pictures, `across` to a row."""
    parts, step = [], 1 / across
    for i, who in enumerate(names):
        x, y = i % across * step, i // across * step
        parts.append({'$type': 'inkTextureAtlasMapper', 'clippingRectInPixels': rect('Rect', 0, 0, 0, 0),
                      'clippingRectInUVCoords': rect('RectF', x + .001, y + .001, x + step - .001, y + step - .001),
                      'partName': {'$type': 'CName', '$storage': 'string', '$value': who}})
    sheet = {'$type': 'inkTextureSlot', 'parts': parts, 'slices': [], 'texture': path(f'crimeempire\\{name}.xbm')}
    empty = {'$type': 'inkTextureSlot', 'parts': [], 'slices': [], 'texture': path(None)}
    return {'Header': {'WolvenKitVersion': '9.1.1', 'WKitJsonVersion': '0.0.9', 'GameVersion': 2310, 'DataType': 'CR2W'},
            'Data': {'Version': 195, 'BuildVersion': 0, 'RootChunk': {
                '$type': 'inkTextureAtlas', 'activeTexture': 'StaticTexture', 'cookingPlatform': 'PLATFORM_PC',
                'dynamicTexture': path(None), 'dynamicTextureSlot': {'$type': 'inkDynamicTextureSlot', 'parts': [], 'texture': path(None)},
                'isSingleTextureMode': 1, 'parts': [], 'slices': [], 'slots': {'Elements': [sheet, sheet, empty]},
                'texture': path(None), 'textureResolution': 'UltraHD_3840_2160'}, 'EmbeddedFiles': []}}


def pack(args):
    from PIL import Image
    run = lambda *a: subprocess.run([args.wolvenkit, *map(str, a), '-v', 'Minimal'], check=True)
    with tempfile.TemporaryDirectory() as tmp:
        raw, made = pathlib.Path(tmp) / 'raw/crimeempire', pathlib.Path(tmp) / 'CrimeEmpire'
        raw.mkdir(parents=True)
        (made / 'crimeempire').mkdir(parents=True)

        def sheet(name, picture, names, across):
            picture.save(raw / f'{name}.png')
            (raw / f'{name}.inkatlas.json').write_text(json.dumps(atlas(name, names, across)), encoding='utf-8')
            run('import', raw / f'{name}.png', '-o', made / 'crimeempire')
            # The settings of the game's own sheet; without isGamma the pictures come out pale. A second
            # import keeps them, and stores the picture to suit.
            run('convert', 'serialize', made / f'crimeempire/{name}.xbm', '-o', raw)
            info = json.loads((raw / f'{name}.xbm.json').read_text(encoding='utf-8'))
            info['Data']['RootChunk']['setup'].update(group='TEXG_Generic_UI', compression='TCM_QualityColor', hasMipchain=0, isGamma=1, isStreamable=0)
            (raw / f'{name}.xbm.json').write_text(json.dumps(info), encoding='utf-8')
            run('convert', 'deserialize', raw / f'{name}.xbm.json', '-o', made / 'crimeempire')
            run('import', raw / f'{name}.png', '-o', made / 'crimeempire', '--keep')
            run('convert', 'deserialize', raw / f'{name}.inkatlas.json', '-o', made / 'crimeempire')

        four = Image.new('RGBA', (SIDE * 2, SIDE * 2))
        for i, who in enumerate(PEOPLE):
            four.paste(Image.open(ART / f'{who}.png'), (i % 2 * SIDE, i // 2 * SIDE))
        sheet('portraits', four, PEOPLE, 2)
        sheet('site', Image.open(LOGO).convert('RGBA'), ['endersite'], 1)
        for f in made.rglob('*'):
            print(f.relative_to(made), f.stat().st_size if f.is_file() else '')
        if {f.name for f in (made / 'crimeempire').iterdir()} != {'portraits.xbm', 'portraits.inkatlas', 'site.xbm', 'site.inkatlas'}:
            sys.exit('WolvenKit made something else')
        run('pack', made, '-o', tmp)
        target = ROOT / 'mod/archive/pc/mod/CrimeEmpire.archive'
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(pathlib.Path(tmp) / 'CrimeEmpire.archive', target)
        print(target, target.stat().st_size)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    todo = parser.add_subparsers(dest='what', required=True)
    d = todo.add_parser('draw')
    d.add_argument('id', choices=PEOPLE)
    d.add_argument('photo')
    for n in ('x', 'y', 'size'):
        d.add_argument(n, type=int)
    todo.add_parser('logo')
    todo.add_parser('pack').add_argument('--wolvenkit', required=True)
    args = parser.parse_args()
    {'draw': draw, 'logo': logo, 'pack': pack}[args.what](args)
