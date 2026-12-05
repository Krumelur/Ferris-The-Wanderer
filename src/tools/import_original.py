#!/usr/bin/env python3
"""Convert the Ferris v2.0 game data into lossless Godot runtime assets."""

import argparse
import math
from pathlib import Path
import struct
import wave
import zlib


PROJECT = Path(__file__).resolve().parents[1]
ATLAS_COLUMNS = 16
PALETTE_PLANES = 4
SCANLINE_BYTES = 84
FRAME_SECTIONS = (
    ('game', 363, 16, 16), ('cursor', 1, 16, 16),
    ('panel', 5, 320, 32), ('bee', 7, 64, 64),
    ('foot', 13, 96, 128), ('carpet', 5, 112, 32),
    ('ending', 46, 16, 16),
)


def png_chunk(tag, payload):
    """Package one PNG chunk with its length and checksum."""
    data = tag + payload
    return struct.pack('>I', len(payload)) + data + struct.pack('>I', zlib.crc32(data))


def write_png(path, width, height, rgba):
    """Write a lossless RGBA texture using the standard library."""
    assert len(rgba) == width * height * 4
    stride = width * 4
    scanlines = b''.join(b'\0' + rgba[i:i + stride] for i in range(0, len(rgba), stride))
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + b''.join((
        png_chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0)),
        png_chunk(b'IDAT', zlib.compress(scanlines, 9)),
        png_chunk(b'IEND', b''),
    )))


def read_palette(path):
    """Expand the original six-bit VGA DAC values to RGB."""
    data = path.read_bytes()
    assert len(data) == 768 and max(data) <= 63
    return [bytes(round(channel * 255 / 63) for channel in data[i:i + 3])
            for i in range(0, len(data), 3)]


def read_sprite_sections(data, specs):
    """Follow MEGAHACK headers and frame-length tables in archive order."""
    offset = 0
    for name, count, width, height in specs:
        tag, actual_count = struct.unpack_from('<8sH', data, offset)
        assert tag == b'MEGAHACK' and count == actual_count
        sizes = struct.unpack_from(f'<{count}H', data, offset + 10)
        offset += 10 + count * 2
        frames = []
        for size in sizes:
            frames.append(decode_sprite(data[offset:offset + size], width, height))
            offset += size
        yield name, width, height, frames
    assert offset == len(data)


def decode_sprite(frame, width, height):
    """Translate the sprites' fixed VGA blitter operations into palette indices."""
    assert frame.startswith(bytes.fromhex('1e 50 fc b8 00 a0 8e c0 8b df 8c c8 8e d8 be'))
    start, = struct.unpack_from('<H', frame, 15)
    assert frame[17:24] == bytes.fromhex('58 ba c4 03 b0 02 ef')
    # Negative one represents a pixel the original blitter skipped.
    pixels = [-1] * (width * height)
    plane_reset = bytes.fromhex('d0 e4 f6 c4 10 74 03 b4 01 43 ef 8b fb')
    plane = destination = 0
    op_offset = 24
    pixel_offset = start
    while op_offset < start:
        operation = frame[op_offset:op_offset + 2]
        if frame.startswith(plane_reset, op_offset):
            plane += 1
            destination = 0
            op_offset += len(plane_reset)
            continue
        if operation[0] == 0x47:
            destination += 1
            op_offset += 1
            continue
        if operation in (b'\x81\xc7', b'\x83\xc7'):
            count_format = '<H' if operation[0] == 0x81 else '<b'
            destination += struct.unpack_from(count_format, frame, op_offset + 2)[0]
            op_offset += 2 + struct.calcsize(count_format)
            continue
        if operation == b'\x1f\xcb':
            assert op_offset + 2 == start and pixel_offset == len(frame) and plane == 3
            return pixels
        repeats = 1
        if operation[0] == 0xB9:
            repeats, = struct.unpack_from('<H', frame, op_offset + 1)
            assert frame[op_offset + 3] == 0xF3
            op_offset += 4
        opcode = frame[op_offset]
        copy_width = {0xA4: 1, 0xA5: 2, 0x66: 4}[opcode]
        if copy_width == 4:
            assert frame[op_offset + 1] == 0xA5
        op_offset += 2 if copy_width == 4 else 1
        for _ in range(copy_width * repeats):
            y, plane_x = divmod(destination, SCANLINE_BYTES)
            x = plane_x * PALETTE_PLANES + plane
            assert 0 <= x < width and 0 <= y < height
            pixels[y * width + x] = frame[pixel_offset]
            pixel_offset += 1
            destination += 1
    raise ValueError('Missing sprite terminator')


def write_atlas(path, width, height, frames, palette, key_background=False):
    """Pack identical frame sizes for deterministic Godot atlas coordinates."""
    columns = min(ATLAS_COLUMNS, len(frames))
    rows = math.ceil(len(frames) / columns)
    atlas_width = width * columns
    rgba = bytearray(atlas_width * height * rows * 4)
    for i, frame in enumerate(frames):
        row, col = divmod(i, columns)
        for offset, index in enumerate(frame):
            if index < 0 or (key_background and index == 1):
                continue
            y, x = divmod(offset, width)
            at = ((row * height + y) * atlas_width + col * width + x) * 4
            rgba[at:at + 4] = palette[index] + b'\xff'
    write_png(path, atlas_width, height * rows, rgba)


def read_pcx(path):
    """Decode the first 320×200 page displayed by the original PCX loader."""
    data = path.read_bytes()
    assert data[0] == 10 and data[3] == 8 and data[65] == 1
    x0, y0, x1, y1 = struct.unpack_from('<4H', data, 4)
    stride, = struct.unpack_from('<H', data, 66)
    assert x1 - x0 + 1 == stride == 320 and y1 - y0 + 1 >= 200
    output = bytearray()
    position = 128
    while len(output) < stride * 200:
        code = data[position]
        position += 1
        if code >= 192:
            output.extend(bytes([data[position]]) * (code & 63))
            position += 1
        else:
            output.append(code)
    return output[:stride * 200]


def write_effect(path, bank, patch, low, high, duration, looping=False):
    """Render a two-operator FM approximation using the original AdLib patch."""
    modulator, carrier = (bank[patch * 28:patch * 28 + 14],
                          bank[patch * 28 + 14:patch * 28 + 28])
    rate = 22050
    frequency = (low + (high & 3) * 256) * 49716 * (2 ** ((high >> 2) & 7)) / (2 ** 20)
    multipliers = (0.5, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 12, 12, 15, 15)
    frames = bytearray()
    count = round(rate * duration)
    if looping:
        count = round(round(frequency * duration) * rate / frequency)
    for i in range(count):
        elapsed = i / rate
        phase = math.tau * frequency * elapsed
        mod_gain = 4.0 * 10 ** (-0.75 * modulator[6] / 20)
        modulation = math.sin(phase * multipliers[modulator[4]]) * mod_gain
        envelope = 1.0 if looping else min(1.0, elapsed * 280) * (1 - i / count) ** 1.8
        carrier_gain = 10 ** (-0.75 * carrier[6] / 20)
        sample = math.sin(phase * multipliers[carrier[4]] + modulation) * envelope * carrier_gain
        frames.extend(struct.pack('<h', int(sample * 11000)))
    with wave.open(str(path), 'wb') as sound:
        sound.setparams((1, 2, rate, count, 'NONE', 'not compressed'))
        sound.writeframes(frames)


def main():
    """Import the DOS release into the project with no runtime DOS dependency."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('game', type=Path, help='Path to a DOS GAME directory')
    game = parser.parse_args().game
    output = PROJECT / 'assets' / 'original'
    output.mkdir(parents=True, exist_ok=True)
    palette = read_palette(game / 'FERRIS_0.PAL')
    intro_palette = read_palette(game / 'FERRIS_1.PAL')
    sprites = read_sprite_sections((game / 'FERRIS.SPR').read_bytes(), FRAME_SECTIONS)
    font = read_sprite_sections((game / 'FERRIS.FNT').read_bytes(), (('font', 42, 8, 8),))
    for name, width, height, frames in (*sprites, *font):
        write_atlas(output / f'{name}.png', width, height, frames, palette, name == 'game')
    for index, name in enumerate(('title', 'records', 'password', 'bedroom', 'intro_team', 'intro_logo')):
        colors = intro_palette if index >= 4 else palette
        rgba = b''.join(colors[i] + b'\xff' for i in read_pcx(game / f'FERRIS_{index}.PIC'))
        write_png(output / f'{name}.png', 320, 200, rgba)
    bank = (game / 'FERRIS.SND').read_bytes()
    assert len(bank) == 840
    for name, patch, low, high, seconds, loop in (
        ('collect', 0, 174, 10, 0.21, False), ('shoot', 1, 174, 7, 0.14, False),
        ('land', 2, 174, 7, 0.12, False), ('jump', 3, 80, 8, 0.22, False),
        ('helicopter', 4, 100, 8, 0.75, True), ('hit', 5, 35, 12, 0.29, False),
        ('step', 6, 167, 5, 0.08, False), ('boss_bee', 7, 24, 12, 0.75, True),
        ('boss_foot', 8, 147, 8, 0.29, False), ('boss_carpet', 9, 147, 10, 0.34, False),
    ):
        write_effect(output / f'{name}.wav', bank, patch, low, high, seconds, loop)


if __name__ == '__main__':
    main()
