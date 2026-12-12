# Icon render

The app icon is one reel of the deck seen face-on, in the deck's own materials: warm stone, oxide pack, light nylon hub
and the cherry REC lamp. The voice print is printed on the outer wound turns and follows the tape's spiral, with the
deck's tick lengths and tones, from the shared sample utterance in
`Packages/VocalKit/Tests/TestFixtures/Resources/features.json`.

To regenerate the icon set in `App/Assets.xcassets/AppIcon.appiconset/` and `docs/images/header.png` (Blender 4.1,
Cycles on Metal, about a minute):

```sh
for v in full small; do blender -b --python tools/icon-render/build_icon.py -- build/icon-render 256 $v; done && python3 tools/icon-render/compose.py build/icon-render
```

- `full` is the master, used from 64 to 1024 px. `small` drops the print, the tape guide and the hub's knurl, and has a
  larger hub and lamp, so the reel and the lamp still read at 16 and 32 px.
- Both are rendered full-bleed: the stone fills the square, and macOS 26 applies its own icon shape. The README header
  masks the master with a superellipse.
- The raw renders and the `.blend` scenes stay in `build/icon-render/`, which is not tracked.
- `build_icon.py` takes its palette, materials, geometry, meshes and scene setup from the Blender kit in
  `tools/render_kit/`, which the deck render shares.
- `compose.py` needs NumPy and Pillow, and the header uses the system's SF Pro (`/System/Library/Fonts/SFNS.ttf`).

## Android bubble and launcher icon

The floating bubble is the same reel, alive: `build_bubble.py` builds the `full` scene from `build_icon.py` and renders
each part alone, at the icon's camera and 1024 px, on a transparent film. Parts that sit in front of the one being
rendered are holdouts, so the layers composite back to the icon. To regenerate (about half a minute):

```sh
blender -b --python tools/icon-render/build_bubble.py -- build/icon-render && python3 tools/icon-render/compose_android.py build/icon-render android
```

- `android/ui/src/main/res/drawable-nodpi/` gets five 192 px layers (3x a 64 dp bubble), stacked in this order:
  - `bubble_stone`: the stone and the well with the tape guide, filling the square. Compose clips the corners.
  - `bubble_pack` and `bubble_hub`: the tape pack with its print, and the hub with the spindle, both centred on the
    image so they rotate about its centre.
  - `bubble_lamp_off`: the lamp with a smoked lens, in a 2 dp ring painted shell `#2A2C2F`, so the signal colours are
    judged against the bezel and not the stone. The lamp is larger than the icon's and sits where the corner radius
    leaves it whole.
  - `bubble_lamp_glow`: the lens emission alone, white with the lamp's brightness in its alpha, tinted at runtime.
- `android/app/src/main/res/` gets the adaptive launcher icon: the reel without the stone as the foreground, filling the
  66 dp safe zone of the 108 dp (432 px) layer; flat stone `#BCB4A8` as the background; and the `small` reel's
  silhouette as the monochrome layer.
- The raw layer renders stay in `build/icon-render/`. `compose_android.py` needs NumPy and Pillow, like `compose.py`.
