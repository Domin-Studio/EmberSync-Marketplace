# EmberSync Marketplace

Every **plugin** and **theme** for
[EmberSync](https://github.com/Domin-Studio/EmberSync), the free, lightweight RGB and peripheral
control app.

Each plugin and theme is a folder in this repository. **Open a pull request with your folder; once
it's merged, it appears in EmberSync's Marketplace.** No server, no account, no listing files to
edit: everything is on GitHub.

```
EmberSync-Marketplace/
├── plugins/
│   ├── aurora/            ← one folder per plugin (Rust source + ember-plugin.json)
│   ├── plasma/
│   ├── …
│   └── README.md          ← how to make and submit a plugin
└── themes/
    ├── sakura/            ← one folder per theme (ember-theme.json + optional font/images)
    ├── …
    └── README.md          ← how to make and submit a theme
```

How it works: every pull request is checked, tested, built and validated by CI. When it's merged,
CI builds every package and publishes it, with an index generated from the folders, to the
[`packages` release](../../releases/tag/packages). EmberSync reads that release and verifies each
download's SHA-256 before installing.

---

## Make a plugin in 5 minutes

Plugins are small WebAssembly modules written in Rust with the EmberSync SDK. They run in a
sandbox: no file, network or process access, and only the permissions the user grants.

```powershell
# One-time setup
rustup target add wasm32-unknown-unknown
cargo install --git https://github.com/Domin-Studio/EmberSync embersync-devtool   # provides `ember-dev`

# Create, build and package
ember-dev new my-effect --id io.github.yourname.my-effect --name "My Effect"
cd my-effect
ember-dev build          # compiles to WebAssembly and checks the plugin ABI
ember-dev pack           # writes io.github.yourname.my-effect-0.1.0.emberplugin + prints its sha256
```

Edit `src/lib.rs` to change what the effect draws. An effect is a single function that receives
the position of every LED on the user's layout and returns a colour for each:

```rust
use embersync_plugin_sdk::*;

struct MyEffect { color: Rgb, speed: f32 }

impl Effect for MyEffect {
    fn new(p: &Params) -> Self {
        Self { color: p.color(0), speed: p.float(1) }   // order = "params" in ember-plugin.json
    }
    fn render(&mut self, f: &Frame, out: &mut [Rgb]) {
        for (led, pos) in out.iter_mut().zip(f.positions) {
            let wave = ((pos[0] * 6.0 - f.t * self.speed).sin() * 0.5 + 0.5).powi(2);
            *led = self.color.scale(wave);
        }
    }
}

ember_plugin!(MyEffect);
```

**Try it locally before publishing:** in EmberSync open *Marketplace → Developer*, turn on
Developer mode and use *Add plugin folder…* (or run `ember-dev install-dev`). Then enable it under
*Installed*. To test the finished package, use *Import plugin…*.

Full guide: [plugins/README.md](plugins/README.md).

## Make a theme in 5 minutes

Themes are a single JSON file (`ember-theme.json`) — colours, text size, corner roundness and
a few style switches. Themes can't contain code.

1. Copy any theme folder, e.g. [themes/graphite](themes/graphite), and rename it.
2. Change `id`, `name`, `author` and the colours.
3. In EmberSync open *Marketplace → Import theme…* and pick the file. EmberSync previews it and
   reverts after 15 seconds unless you press *Keep theme*.

Or skip the JSON: *Marketplace → Developer → Theme editor* lets you pick colours with a live
preview, then *Export .embertheme…*.

EmberSync rejects themes whose text would be hard to read (minimum WCAG contrast 4.5:1 for body
text, 3:1 for muted text and buttons).

Full guide: [themes/README.md](themes/README.md).

---

## Submit

1. Fork this repository and add your folder under `plugins/` or `themes/` (see each folder's README).
2. Open a pull request. CI checks and builds it; fix anything it reports.
3. A maintainer reviews and merges. Your plugin or theme is live in the app a few minutes later.

To update, change your folder, raise `version` and open another pull request.

### Listing statuses

| Status | Meaning |
|---|---|
| `verified` | Made and maintained by Domin Studio. |
| `community` | Third-party, reviewed by a maintainer before merging. **This is not a security audit.** |

### What gets a submission rejected

- The package doesn't validate (`ember-dev validate file.emberplugin` must print `OK`).
- Dependencies other than the EmberSync SDK, or a build script.
- Permissions the plugin doesn't need (for example `screen.read` in an effect that never uses it).
- Misleading names, impersonating another project, or copied work without permission.
- Anything that tries to get around the sandbox or EmberSync's safety checks.

## Report a problem

Found a broken or harmful listing? EmberSync has a *Report this listing* link on every listing,
or [open an issue](https://github.com/Domin-Studio/EmberSync-Marketplace/issues/new?labels=report).

## Licence

The repository tooling is MIT-licensed. Each plugin or theme keeps the licence stated in its own
manifest (official Domin Studio items: MIT OR Apache-2.0).
