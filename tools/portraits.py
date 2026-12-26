"""The lieutenants' pictures on V's phone.

    python tools/portraits.py draw <id> <photo.png> <x> <y> <size>   art/portraits/<id>.png, from a square of a photo
    python tools/portraits.py pack --wolvenkit <WolvenKit.CLI.exe>   mod/archive/pc/mod/CrimeEmpire.archive, from all four

The photos are screenshots of them as they stand in the game (CECrewConfig.Look in Crew.reds): change a
look and its picture has to be made again. `draw` needs Pillow, numpy and rembg; `pack` needs Pillow and
the WolvenKit console (https://github.com/WolvenKit/WolvenKit, 9.1.1 was used). init.lua gives each
picture its record.
"""
import argparse, json, pathlib, shutil, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
ART = ROOT / 'art/portraits'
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


def rect(kind, left, top, right, bottom):
    if kind == 'Rect':
        return {'$type': 'Rect', 'bottom': bottom, 'left': left, 'right': right, 'top': top}
    return {'$type': 'RectF', 'Bottom': bottom, 'Left': left, 'Right': right, 'Top': top}


def path(value):
    return {'DepotPath': {'$type': 'ResourcePath', '$storage': 'string' if value else 'uint64', '$value': value or '0'}, 'Flags': 'Soft'}


def atlas():
    parts = []
    for i, who in enumerate(PEOPLE):
        x, y = i % 2 * .5, i // 2 * .5
        parts.append({'$type': 'inkTextureAtlasMapper', 'clippingRectInPixels': rect('Rect', 0, 0, 0, 0),
                      'clippingRectInUVCoords': rect('RectF', x + .001, y + .001, x + .499, y + .499),
                      'partName': {'$type': 'CName', '$storage': 'string', '$value': who}})
    sheet = {'$type': 'inkTextureSlot', 'parts': parts, 'slices': [], 'texture': path('crimeempire\\portraits.xbm')}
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
        sheet = Image.new('RGBA', (SIDE * 2, SIDE * 2))
        for i, who in enumerate(PEOPLE):
            sheet.paste(Image.open(ART / f'{who}.png'), (i % 2 * SIDE, i // 2 * SIDE))
        sheet.save(raw / 'portraits.png')
        (raw / 'portraits.inkatlas.json').write_text(json.dumps(atlas()), encoding='utf-8')
        run('import', raw / 'portraits.png', '-o', made / 'crimeempire')
        # The settings of the game's own sheet; without isGamma the pictures come out pale. A second
        # import keeps them, and stores the picture to suit.
        run('convert', 'serialize', made / 'crimeempire/portraits.xbm', '-o', raw)
        info = json.loads((raw / 'portraits.xbm.json').read_text(encoding='utf-8'))
        info['Data']['RootChunk']['setup'].update(group='TEXG_Generic_UI', compression='TCM_QualityColor', hasMipchain=0, isGamma=1, isStreamable=0)
        (raw / 'portraits.xbm.json').write_text(json.dumps(info), encoding='utf-8')
        run('convert', 'deserialize', raw / 'portraits.xbm.json', '-o', made / 'crimeempire')
        run('import', raw / 'portraits.png', '-o', made / 'crimeempire', '--keep')
        run('convert', 'deserialize', raw / 'portraits.inkatlas.json', '-o', made / 'crimeempire')
        for f in made.rglob('*'):
            print(f.relative_to(made), f.stat().st_size if f.is_file() else '')
        if {f.name for f in (made / 'crimeempire').iterdir()} != {'portraits.xbm', 'portraits.inkatlas'}:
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
    todo.add_parser('pack').add_argument('--wolvenkit', required=True)
    args = parser.parse_args()
    draw(args) if args.what == 'draw' else pack(args)
