#!/bin/sh
S=${S:-/tmp/blob-store}; cd "$(dirname "$0")"
APP="$S/dd2/Build/Products/Debug/Blob Camera.app/Contents/MacOS/Blob Camera"
pkill -f "dd2/Build/Products/Debug/Blob Camera.app"; sleep 1
./mouse move 1500 760
BLOB_CAMERA_VIDEO=$(cd ../captures/clips && pwd)/wave-loop.mp4 "$APP" -blob.hasLaunched YES -camera.effect none >/dev/null 2>&1 &
sleep 4; P=$(pgrep -f "dd2/Build/Products/Debug/Blob Camera.app")
rm -rf $S/takeA; ./rec $P $S/takeA 12 & RECPID=$!; sleep 0.4
./mouse hotkey; sleep 0.8
./mouse glide 1500 760 2242 15 1.1; sleep 0.15; ./mouse hotkey; sleep 0.5
./mouse glide 2242 15 1290 640 0.9; sleep 1.2
./mouse glide 1290 640 1254 788 0.35; sleep 0.2; ./mouse click 1254 788; sleep 1.7
./mouse click 1254 788; sleep 1.7
./mouse click 1254 853; sleep 1.4
./mouse glide 1254 853 1290 650 0.4
wait $RECPID; pkill -f "dd2/Build/Products/Debug/Blob Camera.app"
