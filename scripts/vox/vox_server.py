#!/usr/bin/env python3
"""Skyfall's Vox reply voice: VoxCPM2 on the Neural Engine, kept loaded behind a socket.

Skyfall starts this when the Vox voice first speaks:

    python vox_server.py --socket <path> [--voice <reference.wav>] [--idle 900]

One request per connection. The client sends one line of JSON, {"text": "..."}; the answer is
the sample rate (uint32, little endian), then pieces of sound as they are made, each a count
(uint32) followed by that many float32 samples, and a count of zero at the end. A client that
hangs up stops the sound being made. With no request for `--idle` seconds the server exits
and gives its memory back.

The voice is cloned from the reference recording once and kept beside it as `<name>.pt`.
"""
import argparse
import json
import os
import select
import socket
import struct
import sys
import time
from pathlib import Path

import numpy as np
from tinkerbox_ane import voxcpm2
from tinkerbox_ane.bundle import download_bundle
from tinkerbox_ane.voxcpm2.runtime import VoiceClonePrompt

BUNDLE = ("voxcpm2-lut8", "wegotomars/VoxCPM2-LUT8-CoreAI-ANE", "v2.2.0")
MAX_REQUEST_BYTES = 64_000


def log(message: str) -> None:
    print(f"{time.strftime('%H:%M:%S')} {message}", file=sys.stderr, flush=True)


def load_voice(model, reference: Path | None):
    """The cloned voice, made once from the reference recording."""
    if reference is None or not reference.exists():
        return None
    saved = reference.with_suffix(".pt")
    if saved.exists() and saved.stat().st_mtime >= reference.stat().st_mtime:
        return VoiceClonePrompt.load(str(saved))
    voice = model.create_voice_clone_prompt(str(reference), mode="clone")
    voice.save(str(saved))
    return voice


def read_request(connection: socket.socket) -> dict:
    data = b""
    while not data.endswith(b"\n") and len(data) < MAX_REQUEST_BYTES:
        piece = connection.recv(4096)
        if not piece:
            break
        data += piece
    # Skyfall connects once without a request, to have the voice loaded early.
    return json.loads(data.decode("utf-8")) if data.strip() else {}


def speak(model, voice, connection: socket.socket, text: str) -> None:
    connection.sendall(struct.pack("<I", int(model.sampling_rate)))
    options = {"seed": 42}
    if voice is not None:
        options.update(mode="clone", voice_clone_prompt=voice)
    started = time.time()
    seconds = 0.0
    for piece in model.stream(text, **options):
        samples = np.asarray(piece, dtype="<f4").reshape(-1)
        if samples.size == 0:
            continue
        seconds += samples.size / model.sampling_rate
        connection.sendall(struct.pack("<I", samples.size) + samples.tobytes())
    connection.sendall(struct.pack("<I", 0))
    log(f"{len(text)} chars -> {seconds:.2f} s of sound in {time.time() - started:.2f} s")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--socket", required=True)
    parser.add_argument("--voice")
    parser.add_argument("--idle", type=float, default=900)
    args = parser.parse_args()

    path = Path(args.socket)
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists():
        path.unlink()
    listener = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    listener.bind(str(path))
    os.chmod(path, 0o600)
    listener.listen(4)

    started = time.time()
    bundle = download_bundle(*BUNDLE)
    with voxcpm2.load(bundle) as model:
        voice = load_voice(model, Path(args.voice) if args.voice else None)
        # The first sentence after loading takes two seconds longer: spend them now.
        options = {"mode": "clone", "voice_clone_prompt": voice} if voice is not None else {}
        for _ in model.stream("Tamam.", seed=42, **options):
            pass
        log(f"ready in {time.time() - started:.1f} s, voice {'cloned' if voice is not None else 'default'}")
        try:
            while True:
                readable, _, _ = select.select([listener], [], [], args.idle)
                if not readable:
                    log("idle, leaving")
                    return
                connection, _ = listener.accept()
                with connection:
                    try:
                        request = read_request(connection)
                        text = str(request.get("text", "")).strip()
                        if text:
                            speak(model, voice, connection, text)
                    except (BrokenPipeError, ConnectionResetError):
                        log("the listener hung up")
                    except Exception as error:  # one bad request must not end the voice
                        log(f"request failed: {error!r}")
        finally:
            listener.close()
            path.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
