#!/usr/bin/env python3
"""Packs the Mozc open-source dictionary into dict.bin for the keyboard.

usage: build_dict.py <mozc/src/data/dictionary_oss> <out/dict.bin> [max_cost]

Binary layout (big-endian):
  int magic 'MKD1', int N (matrix size), int R (readings), int E (entries),
  int readingBytesLen, int surfaceCharsLen
  int[R+1]  readingOff     -> offsets into readingBytes
  byte[]    readingBytes   (hiragana encoded 1 byte/char, padded to 4)
  int[R+1]  entryStart     -> index into entries
  E * 12 bytes entries: int surfOff (-1 = same as reading, -2 = katakana of reading),
                        short surfLen, short lid, short rid, short cost
  char[]    surfaceChars   (UTF-16, padded to 4 bytes)
  short[N*N] connection matrix, cost(prevRid, nextLid) = m[prevRid*N + nextLid]
"""
import glob
import os
import struct
import sys

src, out = sys.argv[1], sys.argv[2]
max_cost = int(sys.argv[3]) if len(sys.argv) > 3 else 10000
MAX_READING = 20


def enc_char(ch):
    o = ord(ch)
    if 0x3041 <= o <= 0x309F:
        return o - 0x3040
    if ch == 'ー':
        return 0x60
    return None


def to_kata(s):
    return ''.join(chr(ord(c) + 0x60) if 0x3041 <= ord(c) <= 0x3096 else c for c in s)


entries = {}
for f in sorted(glob.glob(os.path.join(src, 'dictionary0*.txt'))):
    for line in open(f, encoding='utf-8'):
        reading, lid, rid, cost, surface = line.rstrip('\n').split('\t')[:5]
        cost = int(cost)
        if cost > max_cost or len(reading) > MAX_READING or len(surface) > 40:
            continue
        enc = [enc_char(c) for c in reading]
        if None in enc:
            continue
        key = bytes(enc)
        entries.setdefault(key, {})
        k = (surface, int(lid), int(rid))
        old = entries[key].get(k)
        if old is None or cost < old:
            entries[key][k] = cost

readings = sorted(entries.keys())
surf_pool = []
surf_index = {}
surf_len = 0
reading_off = [0]
reading_bytes = bytearray()
entry_start = [0]
entry_bytes = bytearray()
E = 0
for key in readings:
    reading = ''.join('ー' if b == 0x60 else chr(b + 0x3040) for b in key)
    kata = to_kata(reading)
    reading_bytes += key
    reading_off.append(len(reading_bytes))
    for (surface, lid, rid), cost in sorted(entries[key].items(), key=lambda kv: kv[1]):
        if surface == reading:
            off, ln = -1, 0
        elif surface == kata:
            off, ln = -2, 0
        else:
            if surface not in surf_index:
                surf_index[surface] = surf_len
                surf_pool.append(surface)
                surf_len += len(surface.encode('utf-16-be')) // 2
            off, ln = surf_index[surface], len(surface.encode('utf-16-be')) // 2
        entry_bytes += struct.pack('>ihhhh', off, ln, lid, rid, min(cost, 32767))
        E += 1
    entry_start.append(E)

while len(reading_bytes) % 4:
    reading_bytes.append(0)
surf_bytes = ''.join(surf_pool).encode('utf-16-be')
while len(surf_bytes) % 4:
    surf_bytes += b'\0'

vals = open(os.path.join(src, 'connection_single_column.txt')).read().split()
N = int(vals[0])
matrix = struct.pack('>%dh' % (N * N), *[min(int(v), 32767) for v in vals[1:]])

R = len(readings)
with open(out, 'wb') as o:
    o.write(struct.pack('>iiiiii', 0x4D4B4431, N, R, E, len(reading_bytes), surf_len))
    o.write(struct.pack('>%di' % (R + 1), *reading_off))
    o.write(reading_bytes)
    o.write(struct.pack('>%di' % (R + 1), *entry_start))
    o.write(entry_bytes)
    o.write(surf_bytes)
    o.write(matrix)
print('readings', R, 'entries', E, 'size MB', round(os.path.getsize(out) / 1e6, 1))
