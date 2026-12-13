# Marketing assets: store screenshots, app preview, site clip, icon and link card

How to make Blob Camera's Mac App Store screenshots and app preview, the site's clip, the app icon and the link
card so new ones match. The tools live in `marketing/`; the site's files in `site/`.

## Before capturing anything

- **Build the version you're showing** and quit any other copy (the App Store one shares its
  permissions and settings, so the wrong one may be what's on screen).
- **A clean screen:** hide other windows and desktop icons
  (`defaults write com.apple.finder CreateDesktop false; killall Finder`, `true` to undo), and turn on
  Do Not Disturb.
- **A bright macOS gradient wallpaper**, the same across a release's shots (the live ones use
  Sequoia's pink and purple).
- **Real use:** a real person on camera who agreed to it, never anyone else's screen or messages.

## Mac App Store screenshots

**Spec:** 2880×1800 PNG, RGB, no alpha. Upload in order; the first ones show in search.

| # | File | Title |
|---|------|-------|
| 01 | `marketing/store/out/01-blob-camera.png` | Your camera, in a blob. |
| 02 | `marketing/store/out/02-fire.png` | Set yourself on fire. |
| 03 | `marketing/store/out/03-cloud.png` | Or float on a cloud. |
| 04 | `marketing/store/out/04-shapes.png` | Circle, portrait or blob. |

Each is a title over a desktop: the backdrop (`marketing/store/captures/backdrop.jpg`, made with
ChatGPT), a macOS menu bar with Blob Camera's icon in it, the bubble, and the pointer. The person on
camera is the anime girl from the app icon, in four scenes made with ChatGPT
(`marketing/store/captures/scenes/`). Every bubble is the real app: a window capture of a Debug build
that shows a scene as its camera. The menu bar and pointer are drawn by
`marketing/store/tools/comp.swift`, because macOS won't capture another app's menu bar item.

**1. Build Debug without the sandbox**, so it can read pictures and clips from anywhere, and the tools:

```sh
export S=/tmp/blob-store
xcodebuild -project BlobCamera.xcodeproj -scheme "Blob Camera" -configuration Debug \
  -derivedDataPath $S/dd2 ENABLE_APP_SANDBOX=NO build
cd marketing/store/tools
for t in mouse winid rec; do swiftc -O $t.swift -o $t; done
swiftc -Onone comp.swift -o comp    # its -O build crashes in video mode
```

**2. Capture a bubble** with the pointer over it: `./capd.sh <scene> <out.png> <shape> <effect> <x> <y>`
launches the app with the scene, moves the real pointer to x,y (screen points) so the controls show,
and captures only its window (transparent, no shadow). For example
`./capd.sh neon ../captures/windows/neon-fire.png blob fire 1280 788`. Fire and cloud need a few
seconds to build up (`WAIT=11`). It assumes a 2560×1440 screen; the hover buttons are at y 788
(blob, circle) or 853 (portrait), x 1228 size, 1254 shape, 1280 effects, 1306 camera, 1332 close.

`BLOB_CAMERA_STILL`, `BLOB_CAMERA_VIDEO`, `BLOB_CAMERA_SHAPE` (circle, portrait, blob) and
`BLOB_CAMERA_SIZE` (small, medium, large) exist only in Debug builds; `-camera.effect` is none,
electric, fire, rainbow or cloud.

**3. Put it on the desktop:**
`./comp still ../captures/backdrop.jpg <window.png> <x,y> <pointer x,y|none> <region x,y,w,h> 2480 <out.png>`
places the window at x,y on a 2560×1440 screen, draws the menu bar and the pointer, and crops the
region (16:10; the live shots use `1280,0,1280,800`). The tray icon is at `./comp tray`.

**4. Render:** add the desktop to `marketing/store/shots.js`, then `marketing/store/render.sh <name>`.

**The look** (set by `marketing/store/template.html`; never restyle one): a pale background; only a
title (Figtree 600, 64 px, a short sentence with a full stop); under it the desktop in a card with
20 px corners and a soft shadow, 1152×720, its top 150 px down.

## App Preview video

`marketing/store/out/app-preview.mp4`: 1920×1080, 30 fps, H.264 High, a silent stereo AAC track
(the App Store wants one), 24 s. It's the real app recorded twice and joined:

- **Take A** (`tools/takeA.sh`): the waving girl, hidden, the pointer goes to the menu bar icon and the
  bubble comes back, then shape goes blob, circle, portrait, blob.
- **Take B** (`tools/takeB.sh`): the neon-room girl through electric, fire, rainbow and cloud, then a
  drag across the screen.

The girl moves because the app plays a clip as its camera (`BLOB_CAMERA_VIDEO`): 5 s clips made with
Kling 4.0 Flash from the scenes (first frame), played forward then back so they loop (`marketing/store/captures/clips/`)
(`ffmpeg -i raw.mp4 -filter_complex "[0:v]split[a][b];[b]reverse[r];[a][r]concat=n=2:v=1,fps=30,format=yuv420p" -an loop.mp4`).
Keep the clip's corners out of the bubble: Kling marks them.

Each take script launches the app, starts `rec` (frames of the app's window at 2× plus where it was
and where the pointer was, 60 times a second), and drives the real pointer and the hotkey with
`mouse`. The pointer really moves, so leave the Mac alone while it runs. Showing the bubble from the
menu bar icon is done with the hotkey (⌃⇧1) while the pointer is over where the icon is drawn.
Then composite and join:

```sh
./comp video ../captures/backdrop.jpg $S/takeA 0.9,11.6 960,0,1600,900 1920 2.68 |
  ffmpeg -f rawvideo -pix_fmt bgra -s 1920x1080 -r 30 -i - -c:v libx264 -crf 15 -pix_fmt yuv420p a.mp4
```

(`from,to` seconds of the take, the region, the width, and the times the menu bar icon is pressed.)
Join with ffmpeg's `concat` filter and `anullsrc=channel_layout=stereo:sample_rate=48000` with
`-shortest`.

## Site clip

`site/clips/camera.mp4` and its poster `camera.jpg` (the Dots bar removed with ffmpeg's `delogo`).
A new clip: 16:10 at 1680×1050, H.264 High, 30 fps, yuv420p, no audio, faststart, CRF 20, 5–13 s,
looping cleanly; record with `screencapture -v` and crop around the bubble (keep the downscale at
1.5× or less), then `marketing/clips/make-clip.sh`.

## App icon and link card

- **App icon:** the artwork is `marketing/icons/app-icon-art.png`. `swift
  marketing/icons/frame-app-icon.swift` crops its tile onto macOS's icon grid and writes every size
  of `BlobCamera/Assets.xcassets/AppIcon.appiconset` and the site's `icon.png`,
  `apple-touch-icon.png` and `favicon.png`; `--preview out.png` renders only the 1024 px icon.
- **Link card** (`site/og.png`, 1200×630): render `marketing/og/og.html` with headless Chrome (the
  command is at the top of the file).
