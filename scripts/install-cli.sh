#!/usr/bin/env bash
# Installs a pinned ElevenLabs CLI release and checks its published SHA-256.
set -euo pipefail
version=v1.18.0
sha=f90960e1142acaddf5f2324f256a28a144327e67b193d8b38bfcc681044544b5
file=elevenlabs-cli-x86_64-unknown-linux-gnu.tar.gz
curl -sSLf -o "/tmp/$file" "https://github.com/elevenlabs/cli/releases/download/$version/$file"
echo "$sha  /tmp/$file" | sha256sum -c -
mkdir -p "$HOME/.local/bin"
tar -xzf "/tmp/$file" -C "$HOME/.local/bin" --strip-components=1 --wildcards '*/elevenlabs'
echo "$HOME/.local/bin" >> "$GITHUB_PATH"
"$HOME/.local/bin/elevenlabs" --version
