# Blob Camera

Your camera in a floating bubble on your Mac's screen, for calls, demos and recordings. It was the
camera dot of **Dots & Clouds**; from 2.0 it is the whole app.

**Opening it** shows the bubble in the middle of the screen as a big blob, a drop that slowly
wobbles and leans toward your head or your raised hand (Vision, on this Mac). Opening the app again
while it runs brings the bubble back. The first launch says how it works above the bubble until
you've hovered it.

**The bubble.** Drag it anywhere. Hover it for controls: **size** (small → medium → large),
**shape** (circle → portrait rectangle → blob), **effect** (electric, fire or rainbow around its
edge, a cloud it sits in, or none; remembered), **camera and microphone** (every camera — built-in,
USB, virtual ones like OBS or Camo, an iPhone's Continuity Camera and Desk View — and every
microphone, or none), close. The camera and microphone are remembered; unplug the camera and the
built-in one stands in until it's back. With a microphone picked, the bubble's edge glows green as
you speak. Nothing is recorded.

**⌃⇧1** shows and hides the bubble from any app. The menu bar icon (a blob) has **Show/Hide
Camera**, **Size**, **Shape**, **Effect**, **Camera and Microphone**, Pro, **About** and **Quit**;
picking a size, shape or effect there shows the bubble.

## Blob Camera Pro

One non-consumable in-app purchase unlocks the **effects**: electric, fire, rainbow and cloud. The
product ID is still `app.dots.Dots.pro` and the bundle ID `app.dots.Dots`, so Blob Camera updates
Dots & Clouds in place and anyone who bought Dots Pro has it.

The locked effect button opens the Pro card (`Pro/UnlockPanel.swift`); so does **Unlock Blob Camera
Pro…** in the menu. `Pro/ProStore.swift` checks StoreKit 2 entitlements at launch and on every
transaction update (refunds turn Pro off live) and caches the result so the app opens unlocked. A
chosen effect is kept without Pro and comes back with a restore.

To test purchases locally, pick `BlobCamera.storekit` in the scheme's Run › Options › StoreKit
Configuration, then use Xcode's Debug › StoreKit › Manage Transactions to refund or delete. Debug
builds also have **Pretend Pro (Debug)** in the menu. To see the first launch again, run with the
argument `-blob.hasLaunched NO`.

## Debug logs

In the Xcode console, filter by `app.dots.Dots` or the `camera` or `hotkeys` category. The camera
logs the click-to-handler latency, the morph start and finish, the camera configure time, the
`startRunning`/`stopRunning` durations and how long each waited in the session queue.

## Build

Open `BlobCamera.xcodeproj` in Xcode and run, or:

```sh
xcodebuild -project BlobCamera.xcodeproj -scheme "Blob Camera" -configuration Debug build
```

Requires macOS 14+. The shaders need Xcode's Metal Toolchain (`xcodebuild -downloadComponent
MetalToolchain`, or Xcode → Settings → Components). The app is sandboxed with the camera and
audio-input entitlements; macOS asks for the camera on first launch, and for the microphone only
when you pick one. The app icon is drawn by `marketing/icons/render-app-icon.swift`.

## Structure

```
BlobCamera/
  App/     BlobCameraApp, AppCoordinator (launch, ⌃⇧1), StatusMenu (menu bar), FloatingPanel, HotKeys, Log
  Camera/  CameraSession (AVCaptureSession), CameraController (model + panel), CameraView (the
           Core Animation bubble and SwiftUI controls), BlobOutline, HeadTracker, RimEffect
  Pro/     ProStore (StoreKit), UnlockPanel (the Pro card), Previews/camera-effects.mp4
  Shaders/ RimShaders (electric, rainbow), CameraShaders (fire, cloud), Noise, ShaderTuning
```

The project uses Xcode's synchronized folders, so any new file in `BlobCamera/` joins the target
automatically. The site is in `site/` (dots.yaosamo.com, on Vercel).
