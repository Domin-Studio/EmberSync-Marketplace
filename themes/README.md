# Making an EmberSync theme

A theme changes how EmberSync's window looks: colours, text size, corner roundness, spacing and a
few style switches. It's one JSON file, optionally packaged with a font, a background image and a
preview picture. **Themes can't run code.**

## 1. The quickest way: the built-in editor

*Marketplace → Developer → Theme editor → Start from the current theme.* Pick colours, see the whole
app update live, then *Save & apply* or *Export .embertheme…*. The editor tells you immediately if a
colour combination would be hard to read.

## 2. Writing `ember-theme.json` by hand

Start from [starter/ember-theme.json](starter/ember-theme.json):

```json
{
  "schema": 1,
  "id": "io.github.yourname.my-theme",
  "name": "My Theme",
  "author": "Your Name",
  "version": "1.0.0",
  "description": "Describe your theme in one sentence.",
  "min_embersync": "0.1.0",
  "mode": "dark",
  "palette": {
    "background": "#0b0a12", "surface": "#14121f", "surface_alt": "#1c1a2b", "sidebar": "#0f0d18",
    "text": "#eceaf6", "text_muted": "#9c98b3",
    "accent": "#00e5ff", "accent_2": "#8b5cff", "accent_3": "#ff2da6",
    "border": "#2a2740", "button": "#24213a", "button_text": "#eceaf6",
    "success": "#3ddc97", "warning": "#ffb547", "danger": "#ff4d6d"
  },
  "typography": { "scale": 1.0, "monospace_values": false },
  "components": { "corner_radius": 8, "border_width": 1.0, "spacing": 1.0, "accent_gradient": true, "shadows": true },
  "background": { "gradient": ["#0b0a12", "#120e1f"], "image_opacity": 0.0 },
  "repository": "https://github.com/yourname/my-theme"
}
```

### Fields

| Field | What it does |
|---|---|
| `mode` | `dark` or `light` — sets the base style and the window title bar |
| `palette.background` | the main page background |
| `palette.surface` / `surface_alt` | cards and panels / inputs and inner panels |
| `palette.sidebar` | the navigation sidebar and the title bar |
| `palette.text` / `text_muted` | normal text / secondary text |
| `palette.accent`, `accent_2`, `accent_3` | highlights, selected items, gradients (left → right) |
| `palette.border` | card and input outlines |
| `palette.button` / `button_text` | buttons |
| `palette.success` / `warning` / `danger` | status colours |
| `typography.scale` | text size, 0.8–1.4 |
| `typography.font` | optional `.ttf`/`.otf` file inside your package |
| `components.corner_radius` | 0 (square) to 16 (very round) |
| `components.border_width` | 0–3 |
| `components.spacing` | 0.75 (compact) to 1.5 (airy) |
| `components.accent_gradient` | gradient on the primary button and selected item |
| `components.shadows` | soft shadows on popups |
| `background.gradient` | optional two colours, top → bottom, behind the pages |
| `background.image` / `image_opacity` | optional `.png`/`.jpg` inside your package |
| `preview` | optional `.png`/`.jpg` shown in the Marketplace |

### Readability rules (enforced)

| Pair | Minimum contrast |
|---|---|
| text on background, surface and sidebar | 4.5 : 1 |
| muted text on surface | 3 : 1 |
| button text on button | 3 : 1 |

## 3. Packaging fonts and images

If your theme uses a font, background image or preview, package it as `.embertheme` so the files
travel together. The easiest way is *Export .embertheme…* in EmberSync, or:

```powershell
ember-dev validate my-theme.embertheme
```

Allowed files: `.json`, `.png`, `.jpg`, `.ttf`, `.otf`, `.md`, `.txt`, up to 6 MB each and 12 MB in
total. Every file is listed with its SHA-256 in the theme's `files` field (export fills this in).

## 4. Trying it

*Marketplace → Import theme…* → pick your `.json` or `.embertheme`. EmberSync applies it and shows
*Keep this theme?* for 15 seconds — if you don't confirm, it reverts. If a theme ever makes the
window unusable, start EmberSync with `--reset-theme`.

## 5. Publish and submit

1. Create a GitHub Release in your own repository and attach the `.embertheme` file.
2. Open a pull request here adding an entry to [`catalogue.json`](catalogue.json):

```json
{
  "id": "io.github.yourname.my-theme",
  "name": "My Theme",
  "author": "Your Name",
  "description": "Describe your theme in one sentence.",
  "category": "Dark",
  "repository": "yourname/my-theme",
  "status": "community",
  "featured": false,
  "tags": ["dark", "purple"],
  "screenshots": ["https://raw.githubusercontent.com/yourname/my-theme/main/preview.png"],
  "min_embersync": "0.1.0",
  "release": {
    "version": "1.0.0",
    "tag": "v1.0.0",
    "asset": "my-theme.embertheme",
    "sha256": "<64 hex characters>",
    "size": 4096,
    "published": "2026-12-06",
    "changelog": "First release."
  }
}
```

Categories in use: `Dark`, `Light`, `Colourful`, `Minimal`, `High contrast`.
To update, publish a new release and change `release` in your entry.
