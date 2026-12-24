#!/bin/zsh
# Installs Skyfall's Vox reply voice (VoxCPM2 on the Neural Engine) for this user:
# a Python environment, the server and the reference voice, under
# ~/Library/Application Support/Skyfall/vox. The model itself (about 3 GB) is
# downloaded the first time the voice speaks. Needs macOS 27 and `uv`.
set -euo pipefail
here="${0:A:h}"
target="$HOME/Library/Application Support/Skyfall/vox"
mkdir -p "$target"
command -v uv >/dev/null || { echo "uv is needed: https://docs.astral.sh/uv/" >&2; exit 1; }
[[ -x "$target/venv/bin/python" ]] || uv venv -q --python 3.12 "$target/venv"
uv pip install -q --python "$target/venv/bin/python" "tinkerbox-ane[speech]==2.3.1" soundfile
cp "$here/vox_server.py" "$target/vox_server.py"
[[ -e "$target/voice.wav" ]] || cp "$here/voice.wav" "$target/voice.wav"
echo "Vox installed in $target"
