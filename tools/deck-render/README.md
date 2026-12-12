# Deck render

The pill's deck is a stack of transparent layers rendered in Blender. TapeUI composites them live and animates the
reels, lamp and head from the voice. They ship in `Packages/VocalKit/Sources/TapeUI/Resources/Deck/`.

To regenerate the layers (Blender 4.1, Cycles on Metal, about 30 s):

```sh
blender -b --python tools/deck-render/build.py -- /tmp/deck-layers 128
python3 tools/deck-render/clean_alpha.py /tmp/deck-layers
cp /tmp/deck-layers/*.png Packages/VocalKit/Sources/TapeUI/Resources/Deck/
```

Append layer names after the sample count to render only those, for example `-- /tmp/deck-layers 128 label_tape`.
`build.py` also saves the scene as `deck.blend` in the output folder.
Its palette, materials, geometry, meshes and scene setup come from the Blender kit in `tools/render_kit/`, which the icon
render shares.

Every deck layer is framed by one top-down orthographic camera onto a 176 × 96 pt canvas at 4 px/pt, with the deck
centre at (88, 30) pt. The label tapes come out from under the deck's top edge, so they are framed by the same camera
moved 36 pt up. `DeckGeometry` (`Packages/VocalKit/Sources/TapeUI/Deck/DeckGeometry.swift`) holds the same numbers;
change both together. After regenerating, re-record the TapeUI snapshots and look at them.
