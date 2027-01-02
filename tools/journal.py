"""The mod's entries in the game's journal, from the tables in the scripts.

    python tools/journal.py list                                what there is, and what it says
    python tools/journal.py pack --wolvenkit <WolvenKit.CLI>    mod/archive/pc/mod/CrimeEmpireJournal.archive

The game only shows journal entries that ship in a journal file; ArchiveXL adds ours to the
game's own (CrimeEmpireJournal.archive.xl). So every entry there can ever be is made here: one
for the defence of each racket and one for taking it back, one for each kind of job V can do
in person, one for each kind of trouble, and one for an errand. Journal.reds switches them
between active, succeeded and failed, and finds them by the names made here. After a new
racket, run pack again. The archive is made by the WolvenKit console
(https://github.com/WolvenKit/WolvenKit; `cp77tools` when installed as a dotnet tool).
"""
import argparse, json, pathlib, re, shutil, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
FOLDER = 'quests/minor_quest'
JOBS = ['a stash hit', 'a shipment', 'a witness', 'a car']
TROUBLE = {1: 'Drive-by', 2: 'Sabotage', 3: 'Kidnapped lieutenant', 4: 'Raid on the stash'}


def rackets():
    text = (ROOT / 'mod/r6/scripts/CrimeEmpire/Empire.reds').read_text(encoding='utf-8')
    gangs = dict(re.findall(r'CEGang\.Make\("(\w+)", "([^"]+)"', text))
    found = re.findall(r'CEBusiness\.Make\("(\w+)", "([^"]+)", "([^"]+)", "(\w+)"', text)
    if not found:
        sys.exit('No rackets found in Empire.reds')
    return [(i, name, district, gangs[gang]) for i, name, district, gang in found]


def entries():
    """(quest id, title, objective, description) for every entry."""
    out = []
    for i, name, district, gang in rackets():
        out.append((f'ce_defend_{i}', f'Defend the {name}', f'Fight off the attack on the {name}',
                    f'They are coming for the {name} in {district}. Be there when they do and leave none of them standing. If nobody stands in their way, it is theirs.'))
        out.append((f'ce_retake_{i}', f'Take back the {name}', f'Drive them out of the {name}',
                    f'The {name} in {district} is in other hands. Go there and drive them out before they have dug in.'))
    for kind, what in enumerate(JOBS):
        out.append((f'ce_job_{kind}', f'Your own job: {what}', 'Do the job yourself',
                    'A job off the board that you took for yourself. It pays more than sending somebody, and it has to be done in two days.'))
    for kind, what in TROUBLE.items():
        out.append((f'ce_trouble_{kind}', what, 'Deal with it in person',
                    'Trouble for the empire. Go there yourself, or answer the text about it and let others deal with it.'))
    out.append(('ce_errand', 'Somebody is waiting for you', 'Go and see them',
                'One of your people asked for a word, in person.'))
    return out


def text(value):
    return {'unk1': '0', 'value': value}


def blank(kind, storage='uint64'):
    return {'$type': kind, '$storage': storage, '$value': '0'}


def journal():
    count = [0]

    def entry(kind, ident, children=None, **more):
        count[0] += 1
        data = {'$type': kind, 'id': ident, 'journalEntryOverrideDataList': [], **more}
        if children is not None:
            data['entries'] = children
        return {'HandleId': str(count[0]), 'Data': data}

    quests = []
    for ident, title, objective, description in entries():
        quests.append(entry('gameJournalQuest', ident, [
            entry('gameJournalQuestDescription', 'description', description=text(f'CrimeEmpire-{ident}-text')),
            entry('gameJournalQuestPhase', 'main', [
                entry('gameJournalQuestObjective', 'go', [], counter=0, description=text(f'CrimeEmpire-{ident}-step'), districtID='',
                      itemID=blank('TweakDBID'), locationPrefabRef=blank('NodeRef'), optional=0)])],
            districtID='', title=text(f'CrimeEmpire-{ident}-title'), type='MinorQuest',
            recommendedLevelID={'$type': 'TweakDBID', '$storage': 'string', '$value': 'DeviceContentAssignment.Autoscaling'}))
    root = {'HandleId': '0', 'Data': {
        '$type': 'gameJournalRootFolderEntry', 'id': '', 'journalEntryOverrideDataList': [],
        'descriptor': {'DepotPath': blank('ResourcePath'), 'Flags': 'Soft'},
        'entries': [entry('gameJournalFolderEntry', FOLDER, quests)]}}
    return wrap({'$type': 'gameJournalResource', 'cookingPlatform': 'PLATFORM_PC', 'entry': root})


def onscreens():
    rows = []
    for ident, title, objective, description in entries():
        for part, said in (('title', title), ('step', objective), ('text', description)):
            rows.append({'$type': 'localizationPersistenceOnScreenEntry', 'femaleVariant': said, 'maleVariant': '',
                         'primaryKey': '0', 'secondaryKey': f'CrimeEmpire-{ident}-{part}'})
    return wrap({'$type': 'JsonResource', 'cookingPlatform': 'PLATFORM_PC',
                 'root': {'HandleId': '0', 'Data': {'$type': 'localizationPersistenceOnScreenEntries', 'entries': rows}}})


def wrap(chunk):
    return {'Header': {'WolvenKitVersion': '8.16.1', 'WKitJsonVersion': '0.0.9', 'GameVersion': 2310, 'DataType': 'CR2W'},
            'Data': {'Version': 195, 'BuildVersion': 0, 'RootChunk': chunk, 'EmbeddedFiles': []}}


XL = '''journal:
  - crimeempire\\journal\\crimeempire.journal

localization:
  onscreens:
    en-us:
      - crimeempire\\localization\\en-us.json
'''


def pack(args):
    run = lambda *a: subprocess.run([args.wolvenkit, *map(str, a), '-v', 'Minimal'], check=True)
    with tempfile.TemporaryDirectory() as tmp:
        raw, made = pathlib.Path(tmp) / 'raw', pathlib.Path(tmp) / 'CrimeEmpireJournal'
        for name, what in (('journal/crimeempire.journal', journal()), ('localization/en-us.json', onscreens())):
            source = raw / 'crimeempire' / (name + '.json')
            source.parent.mkdir(parents=True, exist_ok=True)
            source.write_text(json.dumps(what), encoding='utf-8')
            target = made / 'crimeempire' / name
            target.parent.mkdir(parents=True, exist_ok=True)
            run('convert', 'deserialize', source, '-o', target.parent)
            if not target.is_file():
                sys.exit(f'WolvenKit did not make {name}')
        run('pack', made, '-o', tmp)
        folder = ROOT / 'mod/archive/pc/mod'
        shutil.copyfile(pathlib.Path(tmp) / 'CrimeEmpireJournal.archive', folder / 'CrimeEmpireJournal.archive')
        (folder / 'CrimeEmpireJournal.archive.xl').write_text(XL, encoding='utf-8', newline='\n')
        print(f'{len(entries())} entries in {folder / "CrimeEmpireJournal.archive"}')


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    todo = parser.add_subparsers(dest='todo', required=True)
    todo.add_parser('list')
    todo.add_parser('pack').add_argument('--wolvenkit', required=True)
    args = parser.parse_args()
    if args.todo == 'list':
        for ident, title, objective, description in entries():
            print(f'{FOLDER}/{ident}: {title} / {objective}')
    else:
        pack(args)


if __name__ == '__main__':
    main()
