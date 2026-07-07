# TribeCore

Shared Swift package consumed by the native iOS clients (`tribe`, `tribe-twitter`,
`tribe-insta`) of the TribeEco decentralized social protocol. Sister monorepo:
<https://github.com/chaalpritam/TribeEco>.

By the time all three apps shipped, they were each maintaining copies of
`Sources/Crypto/`, `HubClient`, `MessageSigner`, and models. `tribe-core-swift`
is the home for everything wire-format-shaped that should be identical across
clients.

## What's in here

| Layer | Status | Notes |
|---|---|---|
| `Crypto/` | **shipped** | Blake3, NaCl box, ed25519 signing, BIP39, SolanaHD, Keychain, MessageSigner, BackupFile |
| `API/` | **shipped** | `HubClient`, `ERClient`, `Endpoints`, `Publish`, interaction reads |
| `Models/` | **shipped** | `Tweet`, `HubUser`, `Notification`, `Channel`, hub decoders |

`tribe-insta` and `tribe-twitter` import TribeCore for crypto; `tribe` uses TribeCore via local SPM. App-level cutover from duplicated sources is tracked in `MIGRATION.md`.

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
monorepo, alongside the hyperlocal [`tribe`](../tribe) app. A sub-target inside
any one app would force the others to depend on that checkout location. A
standalone package is cleaner — and lines up with how `tribe-sdk` (TypeScript)
already lives as its own repo.

## Local development

```bash
swift build      # builds the package against macOS — fast feedback loop
swift test       # package tests; app targets have their own XCTest bundles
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
| [TribeEco](https://github.com/chaalpritam/TribeEco) | Monorepo — protocol stack, clients, deploy tooling |
| [tribe-protocol](../tribe-protocol) | Solana programs (Anchor) — identity, social graph, registries |
| [tribe-sdk](../tribe-sdk) | TypeScript SDK — DirectSolana and EphemeralRollup providers |
| [tribe-hub](../tribe-hub) | Decentralized hub — message storage, Solana indexer, gossip sync |
| [tribe-er-server](../tribe-er-server) | Ephemeral Rollup sequencer — instant follows, L1 settlement |
| [tribe](../tribe) | Native SwiftUI hyperlocal iOS app (`app.tribe.app`) — city/channel feeds, explore, map, tribes |
| [tribe-twitter](../tribe-twitter) | Native SwiftUI Twitter-shaped iOS app (`app.tribe.twitter`) |
| [tribe-insta](../tribe-insta) | Native SwiftUI Instagram-shaped iOS app — photos, stories, reels |
| [tribe-twitter-app](../tribe-twitter-app) | Next.js reference web client |
| [tribeapp.wtf](../tribeapp.wtf) | Consumer hyperlocal web app + landing page |
| [tribe-core-swift](../tribe-core-swift) | Shared Swift package — crypto, hub API, models (see `MIGRATION.md`) |
| [homebrew-tap](../homebrew-tap) | Homebrew formulas — `brew install tribe`, `brew install tribe-twitter-app` |

## License

MIT — same as the rest of the TribeEco repos.
