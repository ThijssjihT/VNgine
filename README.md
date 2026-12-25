# VNgine
A visual novel game engine for SailfishOS

## Status

⚠️ **Under active development.** VNgine is pre-alpha (version 0.5). The engine is not yet ready for production use. Documented functionality may be missing or functionally discrepant.

⚠️ **Parts of the code are written with help of AI.** AI is used to give small code snippet examples, to help with bugs, and to generate repetitive work from a human made original. This used to say "co-written by AI" but these parts of the code have by now been re**written by a human**, apart from a few tiny snippets. They are clearly marked in the source.

## Overview
VNgine is used to build visual novel games. VN developers using VNgine bundle their game with the engine in a complete package, installed directly from the store or any other distribution channel. There is no separate engine installation, and no game library browsing. Your game is a single self-contained app.

You provide the story scripts, assets and metadata. The engine handles rendering, input, saves, settings and localisation.

You may sell your game and keep its content closed. See [License](#license). Open source is greatly recommended.

### Design philosophy
- **Bundled engine.** Your game is a self contained application, with ease of use of your game's user in mind. Players download the game directly from Harbour or other distribution channels. There is no need for installing a separate engine or browsing game libraries.
- **SailfishOS feel.** VNgine follows the Sailfish UI conventions as much as possible. Pull-down menus, page stack navigation, everything is there. Your game will feel right at home on SailfishOS.
- **Harbour-first.** VNgine and base games target Harbour compliance.

## Known issues

VNgine is pre-alpha. The following are known and not yet fixed.

### Not yet implemented
These commands are accepted in scripts but currently do nothing. The engine logs "Unknown command, skipping" and carries on.

- `wait`
- `hud`, and the HUD itself
- `audio_voice` (voiced lines)
- `transition` on `bg` and `sprite_remove` (backgrounds and sprites change instantly)
- `text_key` localisation: lines using a `text_key` show the key in brackets instead of translated text

### Stopgaps
- `end` fades out the audio and returns to the title page. There is no end card yet, and nothing records which ending was reached.
- Running off the end of a scene (no `jump` or `end` as its last command) logs a warning and also returns to the title page.

### Settings
- **Auto-advance:** the switch and the delay slider are shown in Settings, but nothing uses them yet.

### Saves
- Saving into a slot that is already in use overwrites it without asking for confirmation.
- Save thumbnails are stored at full screen size, so every save takes more space than needed.

### Audio
- Music and looping effects keep playing when the app is minimised or the screen is locked.

### Styling and layout
- **HUD style:** can be defined, but there is nothing to apply it to yet.
- **Long dialogue:** text is not clipped or scaled to fit. A line that is too long for the textbox spills out of it, so keep lines short.
- **Many choice options:** the choice menu does not scroll. Options beyond what fits on the screen run off it.

### Scripting pitfalls
The engine checks the whole game when it starts. If it finds a mistake, such as an unknown label, variable or action, the game does not start and shows a list of all mistakes. A key that the engine doesn't know, such as a typo, only gives a warning in the console.
- A loop without a `say` or `choice` crashes the game if its `jump_if` never gets it out of the loop.
- A `choice` whose options all have conditions that evaluate to false is skipped entirely, so the player never sees the menu.

### Limits
- Toggles, dropdowns, text fields and sliders are designed for at most four each. The engine does not enforce this, but only four are supported in the design.
- A variable's `type` in `game.json` is documentation only. The engine reads only `default`.

### Other
- Documentation is incomplete and may not match the engine in places.

## Features

### Implemented
- Title screen page
- Settings screen with customizable settings
- Game screen page
- Dialogue with typewriter effect and tap-to-advance
- Basic script playback and command execution
- Sprites with positioning
- Save/Load system
- Choice system with conditional visibility
- Variable system for storing game variables
- Textbox styling and theming
- Sprite objects to easily put in animations or composite sprites
- Audio: music, looping effects and triggered effects

### In development
- Adjustable speaker colors
- Title card screens
- Audio: text sounds, character voice

### Planned
- HUD for displaying game variables
- Sprite fade transitions
- Background transitions
- Multi-language support
- Text effects
- Build in sprite animations (sprite transforms)

## Quick Start

### For Game Authors
Optionally, AI written tools are available to help with app development on https://thijssjiht.github.io/vngine-web/

Create a new qml app in the Sailfish OS IDE.
Set `Permissions=Audio` in the `[X-Sailjail]` section of the .desktop file.
Your template's root QML file should become the two line:
```
import "engine/components" as Components
Components.VNgineApplicationWindow { }
```
Copy over the engine folder from this project.
Create a game folder inside your app bundle:

```
qml/game/
├── game.json              # Manifest: metadata, settings, variables
├── banner.png             # Title screen banner
├── script/
│   ├── scene_0000.json    # Start scene (entry_scene)
│   └── scene_0001.json
├── assets/
│   ├── bg/                # Background images (JPEG/PNG)
│   ├── sprites/           # Character sprites (PNG, transparent)
│   ├── audio/
│   │   ├── music/
│   │   ├── sfx/
│   │   └── voice/
│   └── ui/
│       ├── textbox/
│       ├── choice/
│       ├── card/
│       └── hud/
└── i18n/
    ├── en.json
    └── nl.json
```

### Example: game.json

```json
{
    "format": 1,
    "title": "My Story",
    "entry_scene": "scene_0000",
    "audio_channels": {
        "music":      { "label": "Music", "default": 60 },
        "ambience":   { "hidden": true }
    },
    "languages": {},
    "toggles": {},
    "dropdowns": {
        "difficulty": {
            "label": "Difficulty",
            "options": ["easy", "normal", "hard"],
            "default": "normal"
        }
    },

    "variables": {
        "wealth": { "type": "int", "default": 50 },
        "affection_alice": { "type": "int", "default": 5 }
    }
}
```

### Example: scene_0000.json

```json
{
    "id": "scene_0000",
    "commands": [
        { "cmd": "bg", "file": "forest_day.jpg" },
        { "cmd": "sprite", "id": "alice", "file": "alice_happy.png", "position": "center" },
        { "cmd": "say", "speaker": "Alice", "text_key": "s0000_01" },
        { "cmd": "say", "speaker": null, "text": "The leaves whisper." },
        { "cmd": "jump", "scene": "scene_0001" }
    ]
}
```

### Comments
JSON has no comments, so VNgine reserves the key `comment` for you, at the top level of every file and in every command. It can hold a text or a list of texts. The engine will never read it.

```json
{
    "id": "scene_0000",
    "comment": "Alice stays behind in this scene",
    "commands": [
        { "cmd": "end", "comment": "Replace this with a jump when the next scene is ready" }
    ]
}
```

### Example textbox styling with parenting: textbox_thijs.json

```json
{
    "base": "textbox_base",
    "style": {
        "background": {
            "color": "#141B24"
        },
        "border": {
            "color": "#6E8FB8"
        }
    }
}
```

## License
VNgine is free software under the [GPLv3](LICENSE), with an [additional permission](LICENSE-EXCEPTION.md) for game content.

In short: your scripts, styles, images and audio in `qml/game/` stay yours, and you may release them under any terms you choose, also in a game you sell. The engine, including any changes you make to it, stays under the GPLv3. The two linked files are what counts legally.
