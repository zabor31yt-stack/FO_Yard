"""Adds the pictures of the fight to Gallery/art. Usage: python3 fight.py fo_art_critters_h.zip fo_art_critters_m.zip fo_art.zip
The packs are the ones the rest of Gallery/art came from: github.com/cvet/fonline-tla, Resources/DataPacks."""
import struct, sys, zipfile
from pathlib import Path

ART = Path(__file__).resolve().parent / 'Gallery/art'


def pack(path):
    z = zipfile.ZipFile(path)
    return z, {n.split('/')[-1].lower(): n for n in z.namelist()}


def read(source, name):
    z, names = source
    return z.read(names[name])


def frames(b, side):
    """Frames of one side: (width, height, x, y, pixels)."""
    count, at = struct.unpack_from('>H', b, 8)[0], 62 + struct.unpack_from('>6I', b, 34)[side]
    out = []
    for _ in range(count):
        w, h, size, x, y = struct.unpack_from('>HHIhh', b, at)
        out.append((w, h, x, y, b[at + 12:at + 12 + size]))
        at += 12 + size
    return out


def write(name, fps, action, sides, dx=(0,) * 6, dy=(0,) * 6):
    data, offsets = b'', []
    for side in sides:
        offsets.append(len(data))
        data += b''.join(struct.pack('>HHIhh', w, h, w * h, x, y) + px for w, h, x, y, px in side)
    offsets += [0] * (6 - len(offsets))
    head = struct.pack('>IHHH6h6h6II', 4, fps, action, len(sides[0]), *dx, *dy, *offsets, len(data))
    (ART / name).write_bytes(head + data)


def fall(source, who):
    """The fall is kept as one file for each side; the body is its last frame, moved by all the shifts before it."""
    files = [read(source, f'{who}ba.fr{i}') for i in range(6)]
    sides = [frames(b, i) for i, b in enumerate(files)]
    dx = [struct.unpack_from('>6h', b, 10)[i] for i, b in enumerate(files)]
    dy = [struct.unpack_from('>6h', b, 22)[i] for i, b in enumerate(files)]
    fps, action = struct.unpack_from('>HH', files[0], 4)
    write(f'critters/{who}ba.frm', fps, action, sides, dx, dy)
    write(f'critters/{who}zz.frm', 1, 0, [[(s[-1][0], s[-1][1], sum(f[2] for f in s), sum(f[3] for f in s), s[-1][4])] for s in sides], dx, dy)


def main():
    human, beast, world = map(pack, sys.argv[1:4])
    for who, source, parts in (('hmjmps', human, ('ao',)), ('hmmetl', human, ('ab', 'at', 'hh', 'hj', 'hi')), ('mascrp', beast, ('aa', 'ab', 'ao', 'aq'))):
        for part in parts:
            (ART / f'critters/{who}{part}.frm').write_bytes(read(source, f'{who}{part}.frm'))
        fall(source, who)
    # the digits of the panel: ten white ones and ten red ones, 9 by 17 each
    w, h, _, _, px = frames(read(world, 'numbers.frm'), 0)[0]
    for colour, start in (('w', 0), ('r', 240)):
        for n in range(10):
            x = start + n * 9
            write(f'intrface/num{colour}{n}.frm', 1, 0, [[(9, h, 0, 0, b''.join(px[r * w + x:r * w + x + 9] for r in range(h)))]])
    # the lamp of one action point
    (ART / 'intrface/hlgrn.frm').write_bytes(read(world, 'hlgrn.frm'))
    # the plate without its painted minus: a clean piece of the same panel
    w, _, _, _, px = frames((ART / 'intrface/iface.frm').read_bytes(), 0)[0]
    write('intrface/numblank.frm', 1, 0, [[(7, 17, 0, 0, b''.join(px[r * w + 471:r * w + 478] for r in range(40, 57)))]])


if __name__ == '__main__':
    main()
