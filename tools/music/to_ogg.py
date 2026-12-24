"""Turns finished loops into the game's OGG files, with Blender's own encoder:

    blender --background --factory-startup --python tools/music/to_ogg.py -- <loop.wav> <out.ogg> [<loop.wav> <out.ogg> ...]
"""
import sys

import aud

args = sys.argv[sys.argv.index("--") + 1:]
for src, out in zip(args[::2], args[1::2]):
    aud.Sound.file(src).write(out, 44100, aud.CHANNELS_STEREO, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 192000)
    back = aud.Sound.file(out)
    print("[ogg]", out.replace("\\", "/").split("/")[-1], back.specs, back.length, "samples; the loop had", aud.Sound.file(src).length)
