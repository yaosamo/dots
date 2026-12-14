# Marketing assets: store screenshots, site clip, icon and link card

How to make Blob Camera's Mac App Store screenshots, the site's clip, the app icon and the link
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

| # | File | Headline |
|---|------|----------|
| 01 | `marketing/store/out/01-blob-camera.png` | Your camera, in a blob. |
| 02 | `marketing/store/out/02-effects.png` | Float on a cloud. (camera effects) |

Both are the 1.x camera shots with the Dots bar painted out by `marketing/store/paint-out.swift`
(`swift paint-out.swift in.png out.png x,y,radius,top …`), and 01's header re-lettered in the
template's type.

**The look** (set by `marketing/store/template.html`; never restyle one): the light sky with the
site's clouds behind the card's top edge; a green dot and a label; a headline (Figtree 600, a short
sentence with a full stop); one line under it; the capture in a card with 22 px corners and a soft
shadow, its top 260 px down; two or three white pills, each half on the card and half off it.

**Make a new one:** capture the screen (`screencapture -x capture.png`), crop it to 16:10 or 16:9
around the bubble at full resolution (`ffmpeg -i capture.png -vf crop=W:H:X:Y
marketing/store/captures/<name>.png`), add it to `marketing/store/shots.js` (label, tint `camera`,
title, sub, card size in CSS px, pills), then `marketing/store/render.sh <name>`.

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
