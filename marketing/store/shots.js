// Each Mac App Store screenshot made with template.html: its words, its cards and where the pills
// sit. Positions are CSS px on the 1440×900 page. Render with ./render.sh <name> (or no name for
// all). See docs/marketing-assets.md.
//
// A card is a backdrop (captures/backdrop.jpg, the desktop) with the app's real bubble windows on
// it: window captures (screencapture -l) of a Debug build showing a still picture as its camera
// (BLOB_CAMERA_STILL, from captures/scenes/). x and y are the window's center in the card.
const BACK = "captures/backdrop.jpg";
const SHOTS = {
  "01-blob-camera": {
    label: "Blob Camera", tint: "camera",
    title: "Your camera, in a blob.",
    sub: "A floating camera for calls, demos and recordings.",
    cards: [{ width: 1040, height: 610, backdrop: BACK,
              bubbles: [{ src: "captures/wave-blob.png", x: 520, y: 310, scale: 0.7 }] }],
    pills: [
      { text: "Circle, portrait or blob", at: { left: "190px", top: "450px" } },
      { text: "Drag it anywhere", at: { left: "1010px", top: "620px" } },
      { text: "Always on top", at: { left: "230px", top: "730px" } },
    ],
  },
  "02-effects": {
    label: "Camera effects", tint: "camera",
    title: "Float on a cloud.",
    sub: "Or set yourself on fire. Your call.",
    cards: [
      { at: { left: "42px", top: "503px" }, width: 320, height: 212, backdrop: BACK, backdropPosition: "10% 50%",
        bubbles: [{ src: "captures/neon-fire.png", x: 160, y: 104, scale: 0.29 }], caption: "Fire" },
      { at: { left: "390px", top: "280px" }, width: 660, height: 434, backdrop: BACK,
        bubbles: [{ src: "captures/cafe-cloud.png", x: 330, y: 205, scale: 0.5 }], caption: "Cloud" },
      { at: { left: "1078px", top: "503px" }, width: 320, height: 212, backdrop: BACK, backdropPosition: "90% 50%",
        bubbles: [{ src: "captures/night-rainbow.png", x: 160, y: 106, scale: 0.29 }], caption: "Rainbow" },
    ],
  },
  "03-shapes": {
    label: "Shapes and sizes", tint: "camera",
    title: "Circle, portrait or blob.",
    sub: "In three sizes. It remembers how you like it.",
    cards: [
      { at: { left: "60px", top: "290px" }, width: 420, height: 400, backdrop: BACK, backdropPosition: "15% 50%",
        bubbles: [{ src: "captures/cafe-circle.png", x: 210, y: 200, scale: 0.4 }], caption: "Circle" },
      { at: { left: "510px", top: "290px" }, width: 420, height: 400, backdrop: BACK, backdropPosition: "50% 50%",
        bubbles: [{ src: "captures/wave-portrait.png", x: 210, y: 200, scale: 0.4 }], caption: "Portrait" },
      { at: { left: "960px", top: "290px" }, width: 420, height: 400, backdrop: BACK, backdropPosition: "85% 50%",
        bubbles: [{ src: "captures/night-blob.png", x: 210, y: 200, scale: 0.4 }], caption: "Blob" },
    ],
  },
};
