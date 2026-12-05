#!/usr/bin/env python3
"""Render Ferris's locally supplied tracker modules for Godot's user://music folder."""

import argparse
import ctypes
from ctypes.util import find_library
from pathlib import Path
import struct
import sys
import wave

RATE_HZ = 44100
BUFFER_FRAMES = 4096


def open_library(explicit_path):
    """Load libopenmpt and declare the exact C signatures used below."""
    candidates = (explicit_path,) if explicit_path else (
        find_library('openmpt'), 'libopenmpt.dylib', '/opt/homebrew/lib/libopenmpt.dylib',
        '/usr/local/lib/libopenmpt.dylib', 'libopenmpt.so.0', 'libopenmpt.dll',
    )
    for candidate in filter(None, candidates):
        try:
            library = ctypes.CDLL(str(candidate))
            break
        except OSError:
            continue
    else:
        raise RuntimeError('Install libopenmpt or pass its library path with --library.')
    signatures = {
        'openmpt_module_create_from_memory2': (
            ctypes.c_void_p, [ctypes.c_void_p, ctypes.c_size_t] + [ctypes.c_void_p] * 7),
        'openmpt_module_destroy': (None, [ctypes.c_void_p]),
        'openmpt_module_read_interleaved_stereo': (
            ctypes.c_size_t, [ctypes.c_void_p, ctypes.c_int32, ctypes.c_size_t,
                              ctypes.POINTER(ctypes.c_int16)]),
    }
    for name, (result_type, argument_types) in signatures.items():
        function = getattr(library, name)
        function.restype = result_type
        function.argtypes = argument_types
    return library


def repair_sll7(data):
    """Remove sll7's stale sample-14 length when the archive omits that unused sample."""
    if len(data) != 91416 or not data.startswith(b'sll7\0'):
        return data
    sample_start = 600 + (max(data[472:472 + data[470]]) + 1) * 1024
    sample_lengths = [2 * struct.unpack_from('>H', data, 42 + i * 30)[0] for i in range(15)]
    used_samples = {(data[i] & 0xF0) | (data[i + 2] >> 4) for i in range(600, sample_start, 4)}
    if sample_start + sum(sample_lengths) - len(data) != sample_lengths[13] or 14 in used_samples:
        return data
    repaired = bytearray(data)
    struct.pack_into('>H', repaired, 42 + 13 * 30, 0)
    return bytes(repaired)


def render(library, module_file, output_file):
    """Render one complete pass of module_file to stereo 16-bit PCM."""
    payload = ctypes.create_string_buffer(repair_sll7(module_file.read_bytes()))
    module = library.openmpt_module_create_from_memory2(
        payload, len(payload) - 1, None, None, None, None, None, None, None)
    if not module:
        raise ValueError(f'libopenmpt could not read {module_file.name}')
    buffer = (ctypes.c_int16 * (2 * BUFFER_FRAMES))()
    # Write atomically so a failed decode never replaces a previously usable track.
    temporary = output_file.with_suffix('.wav.tmp')
    frames = 0
    try:
        with wave.open(str(temporary), 'wb') as sound:
            sound.setparams((2, 2, RATE_HZ, 0, 'NONE', 'not compressed'))
            while count := library.openmpt_module_read_interleaved_stereo(
                    module, RATE_HZ, BUFFER_FRAMES, buffer):
                sound.writeframes(ctypes.string_at(buffer, count * 4))
                frames += count
        if frames == 0:
            raise ValueError(f'{module_file.name} produced no audio')
        temporary.replace(output_file)
    finally:
        library.openmpt_module_destroy(module)
        temporary.unlink(missing_ok=True)
    return frames / RATE_HZ


def main():
    """Render all eight original tracker files to an explicit local directory."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path, help='Godot user data music directory')
    parser.add_argument('--game', type=Path, required=True, help='Path to the DOS GAME directory')
    parser.add_argument('--library', type=Path, help='Path to a particular libopenmpt library')
    args = parser.parse_args()
    library = open_library(args.library)
    args.output.mkdir(parents=True, exist_ok=True)
    for index in range(8):
        source = args.game / f'FERRIS_{index}.MUS'
        output = args.output / f'ferris_{index}.wav'
        if output.exists():
            print(f'Kept {output}')
            continue
        seconds = render(library, source, output)
        print(f'{source.name} → {output.name} ({seconds:.1f} seconds)')


if __name__ == '__main__':
    try:
        main()
    except (OSError, RuntimeError, ValueError) as error:
        sys.exit(str(error))
