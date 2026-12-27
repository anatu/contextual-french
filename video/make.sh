#!/bin/zsh
# Makes docs/pitch.mp4, docs/preview.gif and docs/social-preview.png.
# Takes about 4 minutes. Add --keep-screens to reuse the app screens from the last run.
set -euo pipefail
cd "$(dirname "$0")"
[[ "${1:-}" == "--keep-screens" ]] || ./capture.sh
swift build -c release
mkdir -p ../docs
pitch=.build/release/pitch
$pitch film ../docs/pitch.mp4 &
$pitch gif ../docs/preview.gif &
$pitch card ../docs/social-preview.png &
wait
rm -f ../docs/*.sb-*  # Left behind by the video writer.
ls -lh ../docs
