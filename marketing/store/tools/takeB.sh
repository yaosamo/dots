#!/bin/sh
S=${S:-/tmp/blob-store}; cd "$(dirname "$0")"
APP="$S/dd2/Build/Products/Debug/Blob Camera.app/Contents/MacOS/Blob Camera"
pkill -f "dd2/Build/Products/Debug/Blob Camera.app"; sleep 1
./mouse move 1290 650
BLOB_CAMERA_VIDEO=$(cd ../captures/clips && pwd)/neon-loop.mp4 "$APP" -blob.hasLaunched YES -camera.effect none >/dev/null 2>&1 &
sleep 4; P=$(pgrep -f "dd2/Build/Products/Debug/Blob Camera.app")
./mouse glide 1290 650 1292 652 0.2
rm -rf $S/takeB; ./rec $P $S/takeB 14 & RECPID=$!; sleep 0.8
./mouse glide 1292 652 1280 788 0.4; sleep 0.3
./mouse click 1280 788; sleep 1.8
./mouse click 1280 788; sleep 1.8
./mouse click 1280 788; sleep 1.8
./mouse click 1280 788; sleep 1.0
./mouse glide 1280 788 1290 600 0.4; sleep 0.2
./mouse drag 1290 600 1960 470 1.4; sleep 0.4
./mouse glide 1960 470 2180 820 0.7
wait $RECPID; pkill -f "dd2/Build/Products/Debug/Blob Camera.app"
