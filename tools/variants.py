"""Bake the original resident models using the existing Godot foot pivots and motion layout."""
import json
import os
import subprocess
from io import BytesIO
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'game/art'
WORK = ROOT / 'build/residents'
NAMES = ['porter', 'medic', 'courier', 'cook', 'dancer', 'guard']


def bake(exe, index, layout):
    poses = layout['poses']
    headings = layout['directions']
    stream = BytesIO(subprocess.check_output([str(exe), str(index)]))
    frames = [None] * (headings * (poses + 10))
    cells = {}
    for side in range(headings):
        for frame in range(poses + 10):
            falling = frame >= poses
            size, x0, y0 = (112, 56, 78) if falling else (80, 40, 60)
            tile = Image.frombytes('RGBA', (size, size), stream.read(4 * size * size))
            a, b, c, d = tile.getbbox()
            if min(a, b, size - c, size - d) < 1:
                raise ValueError(f'Clipped resident {index}, heading {side}, frame {frame}')
            i = (headings * poses + side * 10 + frame - poses) if falling else (side * poses + frame)
            pixels = tile.crop((a, b, c, d))
            # Identical frames occur in the two halves of breaths, lunges and falls.
            key = (pixels.size, pixels.tobytes())
            if key not in cells:
                cells[key] = (pixels, [])
            cells[key][1].append(i)
            frames[i] = [0, 0, c - a, d - b, a - x0, b - y0]
    if stream.read(1):
        raise ValueError('Renderer and motion.json pose counts differ')

    # All sprites use nearest sampling and no mipmaps. Leave one blank pixel
    # between cropped frames, keeping their distinct foot offsets in the index.
    width = 2048
    atlas = Image.new('RGBA', (width, 2048))
    x = y = 1
    row = 0
    for tile, indices in sorted(cells.values(), key=lambda item: -item[0].height):
        if x + tile.width >= width:
            x, y, row = 1, y + row + 1, 0
        if y + tile.height >= atlas.height:
            raise ValueError('Resident atlas overflow')
        atlas.paste(tile, (x, y))
        for i in indices:
            frames[i][:2] = x, y
        x += tile.width + 1
        row = max(row, tile.height)
    atlas = atlas.crop((0, 0, width, (y + row + 4) // 4 * 4))
    # Store the exact fixed ink palette with one fully transparent entry.
    indexed = atlas.convert('RGB').convert('P', palette=Image.Palette.ADAPTIVE, colors=64)
    indexed.info['transparency'] = indexed.getpixel((0, 0))
    if indexed.convert('RGBA').tobytes() != atlas.tobytes():
        raise ValueError('Palette conversion changed pixels')
    indexed.save(ART / f'undead{index}.png', compress_level=9)
    mib = 4 * atlas.width * atlas.height / 1048576
    print(f'{NAMES[index]}: {len(frames)} poses, {len(cells)} cells, {atlas.size}, {mib:.2f} MiB', flush=True)
    return frames


def main():
    WORK.mkdir(parents=True, exist_ok=True)
    exe = WORK / 'residents'
    subprocess.run([os.getenv('CXX', 'c++'), '-std=c++17', '-O3',
                    str(ROOT / 'tools/variants.cpp'), '-o', str(exe)], check=True)
    layout = json.loads((ART / 'motion.json').read_text())
    cast = [bake(exe, i, layout) for i in range(len(NAMES))]
    data = dict(names=NAMES, directions=layout['directions'], poses=layout['poses'], frames=cast)
    (ART / 'undead.json').write_text(json.dumps(data, separators=(',', ':')) + '\n')


if __name__ == '__main__':
    main()
