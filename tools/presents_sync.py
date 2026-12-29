"""Przepisuje scenariusze/PREZENTY.md do gry:
  game/data/presents.gd  - lista prezentów (id, nazwa, opis; specjalne z numerem rozdziału)
  game/data/gifts.gd     - gusta postaci (PREFS)
uruchom z głównego folderu gry:  python tools/presents_sync.py"""
import re, sys

SRC = 'scenariusze/PREZENTY.md'
KEYS = {'kocha': 'love', 'lubi': 'like', 'nie lubi': 'dislike', 'nienawidzi': 'hate'}


def parse():
    items, cur = [], None
    for line in open(SRC, encoding='utf-8'):
        line = line.rstrip('\n')
        m = re.match(r'###\s+\d+\s+(.+)$', line)
        if m:
            cur = {'name': m.group(1).strip(), 'prefs': {}}
            items.append(cur)
            continue
        m = re.match(r'-\s*(id|opis|rozdział|kocha|lubi|nie lubi|nienawidzi):\s*(.*)$', line)
        if m and cur is not None:
            k, v = m.group(1), m.group(2).strip()
            if k in KEYS:
                cur['prefs'][KEYS[k]] = [x.strip() for x in v.split(',') if x.strip()]
            else:
                cur[k] = v
    return items


def gd_str(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def main():
    items = parse()
    gifts = open('game/data/gifts.gd', encoding='utf-8').read()
    cast = re.search(r'const CAST := \[(.*?)\]', gifts, re.S).group(1)
    cast = re.findall(r'"(\w+)"', cast)
    cast += [w for w in ('Spectra', 'Holt') if w not in cast]   # mają gusta, choć nie ma ich w wolnym czasie
    errors, ids = [], set()
    for it in items:
        if not re.fullmatch(r'[a-z0-9_]+', it.get('id', '')):
            errors.append('złe id: %r (%s)' % (it.get('id'), it['name']))
        if it.get('id') in ids:
            errors.append('powtórzone id: ' + it['id'])
        ids.add(it.get('id'))
        for r, who in it['prefs'].items():
            for w in who:
                if w not in cast:
                    errors.append('%s: nieznana postać %r' % (it['id'], w))
    if errors:
        print('\n'.join(errors)); sys.exit(1)

    # presents.gd
    rows = []
    for it in items:
        row = [gd_str(it['id']), gd_str(it['name']), gd_str(it.get('opis', ''))]
        if it.get('rozdział'):
            row.append(str(int(it['rozdział'])))
        rows.append('\t[' + ', '.join(row) + '],')
    p = open('game/data/presents.gd', encoding='utf-8').read()
    a = p.index('static var LIST: Array = [') + len('static var LIST: Array = [')
    b = p.index('\n]\n', a)
    p = p[:a] + '\n' + '\n'.join(rows) + p[b:]
    p = re.sub(r'const SLOTS := \d+', 'const SLOTS := %d' % max(90, len(items)), p)
    open('game/data/presents.gd', 'w', encoding='utf-8', newline='\n').write(p)

    # gifts.gd
    prefs = {w: {r: [] for r in ('love', 'like', 'dislike', 'hate')} for w in cast}
    for it in items:
        for r, who in it['prefs'].items():
            for w in who:
                prefs[w][r].append(it['id'])
    lines = ['const PREFS := {']
    for w in cast:
        parts = ', '.join('"%s": [%s]' % (r, ', '.join(gd_str(i) for i in v)) for r, v in prefs[w].items())
        lines.append('\t"%s": {%s},' % (w, parts))
    lines.append('}')
    a = gifts.index('const PREFS := {')
    b = gifts.index('\n}\n', a) + 2
    gifts = gifts[:a] + '\n'.join(lines) + gifts[b:]
    open('game/data/gifts.gd', 'w', encoding='utf-8', newline='\n').write(gifts)
    print('prezentów:', len(items), '(specjalnych: %d)' % sum(1 for i in items if i.get('rozdział')))


if __name__ == '__main__':
    main()
