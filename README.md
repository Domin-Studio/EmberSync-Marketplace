# EmberSync Marketplace

The official catalogue of community **plugins** and **themes** for
[EmberSync](https://github.com/Domin-Studio/EmberSync), the free, lightweight RGB and peripheral
control app.

EmberSync's Marketplace page reads the two catalogue files in this repository. There is no
server and no account: everything is hosted on GitHub.

```
EmberSync-Marketplace/
├── plugins/
│   ├── catalogue.json      ← the plugin listings EmberSync shows
│   ├── official/           ← source of the 14 official Domin Studio plugins
│   ├── examples/           ← small example plugins (Aurora, CPU Heat, Audio Bars)
│   └── README.md           ← how to build, publish and submit a plugin
└── themes/
    ├── catalogue.json      ← the theme listings EmberSync shows
    ├── official/           ← source of the 8 official Domin Studio themes
    ├── starter/            ← a ready-to-edit ember-theme.json
    └── README.md           ← how to make, publish and submit a theme
```

**All plugins and marketplace themes live here, not in the app.** EmberSync itself only contains
the code that downloads, verifies and runs them (plus a few built-in themes so the window always
has a look). Official packages are published as Releases of this repository; every push builds,
tests, packs and validates them (`.github/workflows/build.yml`).

Community plugins and themes live in **their author's own** GitHub repository. This repository
holds a short listing that points to a GitHub Release, plus the SHA-256 of the file. EmberSync
downloads the file from that release and refuses to install it if the checksum doesn't match.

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

1. Copy [themes/starter/ember-theme.json](themes/starter/ember-theme.json).
2. Change `id`, `name`, `author` and the colours.
3. In EmberSync open *Marketplace → Import theme…* and pick the file. EmberSync previews it and
   reverts after 15 seconds unless you press *Keep theme*.

Or skip the JSON: *Marketplace → Developer → Theme editor* lets you pick colours with a live
preview, then *Export .embertheme…*.

EmberSync rejects themes whose text would be hard to read (minimum WCAG contrast 4.5:1 for body
text, 3:1 for muted text and buttons).

Full guide: [themes/README.md](themes/README.md).

---

## Publish and submit

1. **Publish** your `.emberplugin` or `.embertheme` file as an asset of a GitHub Release in your
   own public repository (for example tag `v1.0.0`).
2. **Get the checksum** — `ember-dev pack` prints it, or run
   `Get-FileHash file.emberplugin -Algorithm SHA256` (Windows) / `sha256sum file.emberplugin`.
3. **Open a pull request** here that adds one entry to `plugins/catalogue.json` or
   `themes/catalogue.json` (see the entry format in each folder's README). New community entries
   use `"status": "community"`.
4. A maintainer checks the entry and downloads your release. The automated check verifies the
   JSON, the checksum and the file size.

To update, publish a new release and open a pull request that changes `release` in your entry.

### Listing statuses

| Status | Meaning |
|---|---|
| `verified` | Made and maintained by Domin Studio. |
| `community` | Third-party. The listed release was reviewed when it was added. **This is not a security audit.** |
| `unverified` | Listed but not reviewed. EmberSync shows a warning. |

### What gets a submission rejected

- The package doesn't validate (`ember-dev validate file.emberplugin` must print `OK`).
- The checksum or size in the entry doesn't match the release asset.
- Permissions the plugin doesn't need (for example `screen.read` in an effect that never uses it).
- Misleading names, impersonating another project, or copied work without permission.
- Anything that tries to get around the sandbox or EmberSync's safety checks.

## Report a problem

Found a broken or harmful listing? EmberSync has a *Report this listing* link on every listing,
or [open an issue](https://github.com/Domin-Studio/EmberSync-Marketplace/issues/new?labels=report).

## Licence

The catalogue files in this repository are MIT-licensed. Each listed plugin or theme keeps its own
licence, which is stated in its own repository.
