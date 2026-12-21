# Atlas interface recordings

The KDE Ocean recordings are unmodified files by Guilherme Marçal Silva. The `ocean/` directory includes each upstream recording’s attribution and the CC BY-SA 4.0 license. The original Atlas additions in `ocean/atlas-*.ogg` pair soft bells with short, rounded taps. [KDE Ocean source](https://github.com/KDE/ocean-sound-theme/tree/66ee3d17a8ff1ba0fd5c76303a7b860a19542c79)

KDE Oxygen and Ubuntu Yaru retain unmodified upstream recordings. Original Atlas additions in `oxygen/atlas-*.ogg` use mechanical impacts and bright chimes. Original additions in `yaru/atlas-*.ogg` use warm mallets and separate the window and undo gestures from the power sounds. The Oxygen directory includes LGPL terms and per-file credits. The Yaru recordings are by Mads Rosendahl and use CC BY-SA 4.0. [KDE Oxygen source](https://github.com/KDE/oxygen-sounds/tree/114e2b856deebc2153444d5707c0ed17001b252c) · [Yaru source](https://github.com/ubuntu/yaru/tree/6c447c74e711cc23f6068df765135c2813b82ca6/sounds)

The Kenney recordings use CC0. Original Atlas additions in `kenney/felt-*.ogg` use muted knocks and friction. The additions in `kenney/prism-*.ogg` use resonant glass tones. [Kenney Interface Sounds 1.0](https://opengameart.org/content/interface-sounds)

Files with the `level-` prefix are quieter encodes of the adjacent recording with that prefix removed. The source credit and license apply to the quieter encode.

Pixel Quest, Windows, macOS, Home Computer, and Paper are original Atlas packs. Each uses short ticks for navigation and a dedicated chime for notifications.

| Pack | Sound palette |
| --- | --- |
| Pixel Quest | Handheld chiptune pulses, pitch bends, and a soft two-note triangle-wave notification |
| Windows | Layered synth bells, chord accents, and smooth rising or falling transitions |
| macOS | Original stereo synthesis with damped mallet tones, detuned glass overtones and a two-note notification |
| Home Computer | PC speaker-style tones, electric sweeps, and key clacks |
| Paper | Page brushes, pencil ticks, soft thuds, and felt mallets |

The stowed Pixel Quest, Windows, and macOS system themes link to their shell cue bundles. Run `python verify/sound-packs-test.py` to check the mappings and compare the recordings.
