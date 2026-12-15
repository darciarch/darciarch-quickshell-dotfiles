#!/usr/bin/env python3
"""Prints the spectrum of the current audio output, one line of levels (0..1) per frame."""
import ctypes
import signal
import subprocess
import sys

import numpy as np

BARS = int(sys.argv[1]) if len(sys.argv) > 1 else 40
RATE = 44100
FPS = 25
WINDOW = 4096
FLOOR_DB, CEILING_DB = -72, -18


def die_with_parent():
    ctypes.CDLL(None).prctl(1, signal.SIGTERM)


recorder = subprocess.Popen(
    ["pw-record", "--raw", "--target", "@DEFAULT_AUDIO_SINK@", "-P", "{ stream.capture.sink = true, node.name = qs-spectrum }",
     "--rate", str(RATE), "--channels", "1", "--format", "s16", "--latency", "20ms", "-"],
    stdout=subprocess.PIPE, preexec_fn=die_with_parent)

edges = np.geomspace(31, 16000, BARS + 1)
frequencies = np.fft.rfftfreq(WINDOW, 1 / RATE)
# Low bands are narrower than one bin, so every band has at least its nearest one
starts = np.searchsorted(frequencies, edges[:-1])
ends = np.maximum(starts + 1, np.searchsorted(frequencies, edges[1:]))

hann = np.hanning(WINDOW)
samples = np.zeros(WINDOW)
levels = np.zeros(BARS)
step = RATE // FPS

while chunk := recorder.stdout.read(step * 2):
    new = np.frombuffer(chunk[:len(chunk) // 2 * 2], "<i2") / 32768
    samples = np.concatenate([samples, new])[-WINDOW:]
    magnitude = np.abs(np.fft.rfft(samples * hann)) / (WINDOW / 4)
    peaks = np.array([magnitude[a:b].max() for a, b in zip(starts, ends)])
    # Music falls off towards the treble; 3 dB per octave evens that out
    decibel = 20 * np.log10(peaks + 1e-9) + 3 * np.log2(edges[:-1] / 1000)
    target = np.clip((decibel - FLOOR_DB) / (CEILING_DB - FLOOR_DB), 0, 1)
    levels = np.maximum(target, levels * 0.82)
    print(" ".join(f"{v:.3f}" for v in levels), flush=True)
