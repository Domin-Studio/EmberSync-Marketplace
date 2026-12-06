# Making an EmberSync plugin

This guide takes you from nothing to a plugin listed in the EmberSync Marketplace.

## 1. What a plugin can do (today)

- **Effect plugins** add lighting effects. They appear in EmberSync's effect gallery next to the
  built-in effects and work across every device on the user's layout.
- Device-integration and monitoring plugins are planned; their interface is reserved but not
  enabled yet, so the Marketplace only lists effect plugins for now.

## 2. The sandbox

Plugins are WebAssembly modules run by an interpreter inside EmberSync's background service.

| A plugin **can** | A plugin **cannot** |
|---|---|
| Compute colours for the LEDs it's given | Read or write files |
| Read audio levels, CPU/memory/temperature or a tiny screen summary — **only if the user grants it** | Use the network |
| Store up to 64 KiB of its own settings (with the `storage` permission) | Start programs or talk to other apps |
| Write to its own log | Talk to USB devices directly |
| | See other plugins' data |

Limits: 32 MiB of memory per effect, a CPU budget per frame (an endless loop is stopped, not waited
on), and a plugin that crashes 5 times is switched off until the user re-enables it.

## 3. Set up

```powershell
rustup target add wasm32-unknown-unknown
cargo install --git https://github.com/Domin-Studio/EmberSync embersync-devtool
```

## 4. Create a project

```powershell
ember-dev new aurora --id io.github.yourname.aurora --name "Aurora"
```

This creates:

```
aurora/
├── .cargo/config.toml     builds for wasm32 by default
├── Cargo.toml             depends on embersync-plugin-sdk
├── ember-plugin.json      the manifest
└── src/lib.rs             your effect
```

**IDs** are lowercase reverse-DNS: `io.github.<your-github-name>.<plugin>`. They can't change after
you publish, because EmberSync uses them to match updates.

## 5. The manifest (`ember-plugin.json`)

```json
{
  "schema": 1,
  "id": "io.github.yourname.aurora",
  "name": "Aurora",
  "description": "Slow curtains of colour drifting across your layout.",
  "author": "Your Name",
  "version": "1.0.0",
  "min_embersync": "0.1.0",
  "type": "effect",
  "permissions": ["effects.register"],
  "dependencies": [],
  "entry": "plugin.wasm",
  "repository": "https://github.com/yourname/aurora",
  "changelog": "CHANGELOG.md",
  "license": "MIT",
  "effects": [
    {
      "id": "aurora",
      "name": "Aurora",
      "description": "Northern-lights curtains",
      "category": "Ambient",
      "params": [
        { "key": "palette", "label": "Colours", "kind": { "type": "palette", "max_colors": 8 },
          "default": { "type": "palette", "value": ["#00ffa3", "#00c2ff", "#8b5cff"] } },
        { "key": "speed", "label": "Speed", "kind": { "type": "float", "min": 0.0, "max": 3.0, "step": 0.05 },
          "default": { "type": "float", "value": 1.0 } }
      ]
    }
  ]
}
```

- `version` uses semantic versioning (`1.2.3`). Bump it for every release.
- `files` (SHA-256 of every file) is filled in for you by `ember-dev pack`. Don't edit it by hand.
- Parameter kinds: `float` (`min`, `max`, `step`), `bool`, `color`, `palette` (`max_colors` ≤ 8),
  `choice` (`options`: list of `["value", "Label"]`). EmberSync builds the settings UI from these.

### Permissions

| Permission | Lets the plugin | Shown to the user as |
|---|---|---|
| `effects.register` | add effects (required) | Add lighting effects |
| `audio.read` | read 16 loudness bands of system audio | React to system audio (no recording) |
| `sensors.read` | read CPU load, memory use, temperature | Read CPU load, memory use and temperature |
| `screen.read` | read a ≈64 px colour summary of the screen | Read a low-resolution colour summary of your screen |
| `storage` | keep 64 KiB of its own settings | Store its own settings |
| `devices.read` | see device names and LED layout | See your lighting devices |

Ask only for what you use. Users can untick any permission; your plugin must still work (the
host functions just return `None`).

## 6. Write the effect

```rust
use embersync_plugin_sdk::*;
use embersync_plugin_sdk::host::{self, Sensor};

struct CpuMeter { cool: Rgb, hot: Rgb, load: f32 }

impl Effect for CpuMeter {
    fn new(p: &Params) -> Self {
        Self { cool: p.color(0), hot: p.color(1), load: 0.0 }
    }

    fn render(&mut self, f: &Frame, out: &mut [Rgb]) {
        if let Some(v) = host::sensor(Sensor::CpuLoad) {        // needs "sensors.read"
            self.load += (v / 100.0 - self.load) * (f.dt * 3.0).min(1.0);
        }
        let c = self.cool.lerp(self.hot, self.load);
        for (led, pos) in out.iter_mut().zip(f.positions) {
            *led = if pos[0] <= self.load { c } else { c.scale(0.08) };
        }
    }

    // Return false if your effect never changes on its own: EmberSync then draws it once and uses
    // no CPU afterwards.
    fn animated(&self) -> bool { true }
}

ember_plugin!(CpuMeter);   // several effects: ember_plugin!(A, B, C) — same order as the manifest
```

`Frame` gives you `t` (seconds since start), `dt` (seconds since last frame) and `positions`
(each LED's `[x, y]` on the user's layout, both 0–1, y grows downward). Using `positions` is what
makes your effect flow from keyboard to mouse to LED strip.

Host functions: `host::log`, `host::audio_level`, `host::audio_bands`, `host::sensor`,
`host::screen_sample`, `host::storage_get`, `host::storage_set`.

Complete examples: [Aurora](https://github.com/Domin-Studio/EmberSync/tree/main/plugins/examples/aurora),
[CPU Heat](https://github.com/Domin-Studio/EmberSync/tree/main/plugins/examples/cpu-heat),
[Audio Bars](https://github.com/Domin-Studio/EmberSync/tree/main/plugins/examples/audio-bars).

## 7. Test

```powershell
ember-dev build           # compile + ABI check
ember-dev install-dev     # copy into EmberSync's developer folder
```

In EmberSync: *Marketplace → Developer* → turn on **Developer mode** → *Installed* → enable your
plugin and grant its permissions. It now appears in the Effects gallery. *Installed → Log* shows
anything you wrote with `host::log`, plus crash or CPU-budget messages.

Keep renders fast: aim for under 1 ms per frame for 300 LEDs. The built-in benchmark is
`cargo run --release -p embersync-plugin --example bench_plugins -- your.emberplugin`.

## 8. Submit it

1. Fork this repository and copy your project into **`plugins/<your-plugin>/`** (folder name: lowercase
   letters, digits and dashes). It needs `Cargo.toml`, `ember-plugin.json`, `src/lib.rs` and
   ideally a `CHANGELOG.md`. In `Cargo.toml`, use the workspace SDK:
   ```toml
   [package]
   name = "ember-your-plugin"
   version = "1.0.0"
   edition.workspace = true
   license.workspace = true
   publish = false

   [lib]
   crate-type = ["cdylib", "rlib"]

   [dependencies]
   embersync-plugin-sdk.workspace = true
   ```
2. Open a pull request. CI checks the folder, runs your tests, builds it to WebAssembly, packs and
   validates it. You don't upload any files or write any listing.
3. A maintainer reviews the code and merges. CI then publishes the package automatically and
   **it appears in EmberSync's Marketplace** within a few minutes.

Rules (checked automatically):
- Only `embersync-plugin-sdk` as a dependency, and no `build.rs` (CI builds your code).
- Only `.rs`, `.toml`, `.json` and `.md` files.
- Your `id` must be unique.

## 9. Updating

Change your folder, raise `version` in `ember-plugin.json` and add a `CHANGELOG.md` entry, then
open a pull request. After the merge, users see the update under *Marketplace → Updates*. Their
settings and stored data are kept, and any **new** permission must be approved by the user again.
