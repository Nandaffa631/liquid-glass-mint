#!/usr/bin/python3 -I
# Minimal read-only Electron .asar reader: list files, or print one file. Never executes anything.
#   asar-read.py ARCHIVE list
#   asar-read.py ARCHIVE cat path/inside
import json, struct, sys

def header(f):
    f.seek(0)
    _, hsize, _, jlen = struct.unpack('<IIII', f.read(16))
    h = json.loads(f.read(jlen))
    return h, 8 + hsize

def walk(node, prefix=''):
    for name, n in node.get('files', {}).items():
        p = prefix + name
        if 'files' in n:
            yield from walk(n, p + '/')
        else:
            yield p, n

arc, cmd = sys.argv[1], sys.argv[2]
with open(arc, 'rb') as f:
    h, base = header(f)
    if cmd == 'list':
        for p, n in walk(h):
            print(n.get('size', 0), 'unpacked' if n.get('unpacked') else '', p)
    elif cmd == 'cat':
        want = sys.argv[3]
        for p, n in walk(h):
            if p == want:
                if n.get('unpacked'):
                    print('(file is in app.asar.unpacked)'); break
                f.seek(base + int(n['offset']))
                sys.stdout.write(f.read(n['size']).decode('utf-8', 'replace'))
                break
