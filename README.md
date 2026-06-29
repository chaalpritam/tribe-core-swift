# TribeCore

Shared Swift package consumed by both Twitter-shaped (`tribe-twitter`) and
Instagram-shaped (`tribe-insta`) clients of the TribeEco decentralized
social protocol. Sister monorepo: <https://github.com/chaalpritam/TribeEco>.

By the time both clients shipped, they were both maintaining their own
copy of `Sources/Crypto/`, `HubClient`, `MessageSigner`, etc. First
Blake3 bug fix proves that's untenable. `tribe-core-swift` is the home
for everything wire-format-shaped that *should* be identical across both
apps.

## What's in here

| Layer | Status | Files |
|---|---|---|
| `Crypto/` | shipped (Phase 4.1) | `AppKey`, `DMKey`, `Blake3`, `BIP39`, `SolanaHD`, `NaClBox`, `Keychain`, `MessageSigner`, `BackupFile` |
| `API/` | planned (Phase 4.2) | `HubClient`, `ERClient`, `Endpoints`, `Publish`, `InteractionReads` |
| `Models/` | planned (Phase 4.2) | `Tweet`, `HubUser`, `Notification`, `Channel`, `Decoding` |

See `MIGRATION.md` for the rollout plan.

## Adding to a Swift project

Via `Package.swift`:

```swift
.package(url: "https://github.com/chaalpritam/tribe-core-swift.git", from: "0.1.0"),
```

Via xcodegen (`Project.yml`):

```yaml
packages:
  TribeCore:
    url: https://github.com/chaalpritam/tribe-core-swift.git
    from: 0.1.0

targets:
  YourApp:
    dependencies:
      - package: TribeCore
        product: TribeCore
```

Then in source:

```swift
import TribeCore

let appKey = AppKey.generate()
let envelope = try MessageSigner.sign(
    type: MessageType.tweetAdd.rawValue,
    tid: "123",
    body: ["text": "hello"],
    appKey: appKey
)
```

## Why a separate repo and not a sub-target inside `tribe-twitter`?

`tribe-twitter` and `tribe-insta` are sibling submodules of the TribeEco
monorepo. A sub-target inside `tribe-twitter` would force `tribe-insta` to
depend on the `tribe-twitter` checkout location, which couples two
otherwise-independent apps. A standalone package is cleaner — and lines
up with how `tribe-sdk` (TypeScript) already lives as its own repo.

## Local development

```bash
swift build      # builds the package against macOS — fast feedback loop
swift test       # (no tests yet — to be added when consumers cut over)
```

Xcode opens it as a normal SPM project: `open Package.swift`.

## Conventions

- **Public API surface**: only types and methods called from outside the
  package are `public`. Internal helpers stay `internal` or `private`.
- **Byte-for-byte compatibility**: BLAKE3 hashes, NaCl boxes, and signed
  envelope bytes must match what `tribe-twitter-app` (TypeScript), `tribe-sdk`,
  and the Solana programs produce / verify. Don't refactor a `Blake3`
  buffer without re-running the test vectors in `Blake3.selfTest()`.
- **No external dependencies**: everything runs on CryptoKit + the
  platform SDK. Reduces supply-chain surface and keeps build times
  trivial.

## Related Repos

| Repo | Description |
|------|-------------|
| [tribe-protocol](../tribe-protocol) | Solana programs (Anchor) — 12 programs: tid-registry, app-key-registry, username-registry, social-graph w/ ER delegation, hub-registry, tip-registry, crowdfund-registry, task-registry, channel-registry, karma-registry, poll-registry, event-registry |
| [tribe-sdk](../tribe-sdk) | TypeScript SDK — DirectSolana and EphemeralRollup providers; clients for identity, tweets, DMs, profiles, channels, bookmarks, polls, events, tasks, crowdfunds, tips, search |
| [tribe-hub](../tribe-hub) | Decentralized hub — signed-message storage + Solana indexer + gossip peer sync; REST + WebSocket APIs |
| [tribe-er-server](../tribe-er-server) | Ephemeral Rollup sequencer — instant follows, batched L1 settlement every 10s |
| [tribe-twitter-app](../tribe-twitter-app) | Next.js frontend — protocol-first reference client with multi-node failover |
| [tribeapp.wtf](../tribeapp.wtf) | Consumer-facing web app + landing page at tribeapp.wtf — hyperlocal social built entirely on the protocol |
| [tribe-twitter](../tribe-twitter) | Native SwiftUI iOS client (Twitter-shaped) — full read/write against hub + ER, NaCl-box DMs, BLAKE3 + ed25519 signing via Apple CryptoKit |
| [tribe-insta](../tribe-insta) | Native SwiftUI iOS client (Instagram-shaped) — photo grid, stories, reels; same hub + envelope format as tribe-twitter. Scaffolding stage — see `tribe-insta/PLAN.md` |
| [tribe-core-swift](../tribe-core-swift) | Shared Swift package consumed by tribe-twitter + tribe-insta — crypto (BLAKE3, NaCl box, ed25519 signing, BIP39, SolanaHD), backup file format, envelope signer. See `tribe-core-swift/MIGRATION.md` |
| [homebrew-tap](../homebrew-tap) | Homebrew formulas: `brew install tribe` (hub + ER) and `brew install tribe-twitter-app` (demo UI) |

## License

MIT — same as the rest of the TribeEco repos.
