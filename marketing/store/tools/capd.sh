#!/bin/sh
# capd.sh scene out.png shape effect mouseX mouseY  -> real window capture with the pointer at (x,y)
S=${S:-/tmp/blob-store}; cd "$(dirname "$0")"
SC=$(cd ../captures/scenes && pwd)
APP="$S/dd2/Build/Products/Debug/Blob Camera.app/Contents/MacOS/Blob Camera"
pkill -f "dd2/Build/Products/Debug/Blob Camera.app"; sleep 1
./mouse move 2300 1200
BLOB_CAMERA_STILL=$SC/girl-$1.jpg BLOB_CAMERA_SHAPE=$3 BLOB_CAMERA_SIZE=large "$APP" -blob.hasLaunched YES -camera.effect $4 >/dev/null 2>&1 &
sleep ${WAIT:-5}
./mouse glide 2300 1200 $5 $6 0.4; sleep 1.2
ID=$(./winid | sort -k3 -n | tail -1 | cut -d' ' -f1)
screencapture -x -o -l "$ID" "$2"
pkill -f "dd2/Build/Products/Debug/Blob Camera.app"
