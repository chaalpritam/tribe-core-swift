# TribeCore — migration plan

This file tracks how the duplicated Swift code in `tribe-twitter` and
`tribe-insta` gets extracted into this package, what's already moved,
what's deferred, and the open naming questions.

## Phase status

| Phase | Scope | Status |
|---|---|---|
| 4.1 | `Crypto/` layer | **shipped in this repo** (commit `3f94ad6`) |
| 4.2 | Wire `tribe-twitter` to consume `TribeCore` (API/models in package; app cutover pending) | **API/models shipped** |
| 4.3 | Wire `tribe-insta` to consume `TribeCore` for crypto | **done** (crypto + API + models) |
| 4.4 | Extract `API/` layer (`HubClient`, `ERClient`, `Endpoints`, `Publish`) | **shipped** (tribe-insta cutover) |
| 4.5 | Extract `Models/` layer (`Tweet`, `HubUser`, `Notification`, …) | **shipped** (tribe-insta cutover) |

The hard part for 4.2 / 4.3 is the Xcode build configuration (xcodegen
`Project.yml` updates, importing the package, deleting the duplicated
sources). It needs an Xcode build loop to verify — defer until the
developer has Xcode in front of them.

## What moved in Phase 4.2 (tribe-twitter API/models — package only)

Twitter-shaped models and endpoints now live in TribeCore alongside the
insta-shaped superset. The `tribe-twitter` app itself still carries local
copies until the Xcode cutover (Phase 4.2 app wiring).

| Area | Files |
|---|---|
| Models | `Poll.swift`, `Event.swift`, `TaskItem.swift`, `Crowdfund.swift`, `Tip.swift`, `Karma.swift`, `Activity.swift`; DM group types appended to `DM.swift` |
| Shared reads | `fetchChannelFeed` added to `Endpoints.swift` |
| Twitter reads | `TwitterEndpoints.swift` — channels, polls, events, tasks, crowdfunds, tips (incl. on-chain), karma, activity, search, DM groups |
| Interaction reads | `fetchMyPollVote`, `fetchMyEventRSVP` added to `InteractionReads.swift` |
| Shared writes | `retweet`/`unretweet`, internal `react`/`postRaw`, `numericIfFits()` in `Publish.swift` |
| Twitter writes | `TwitterPublish.swift` — poll vote, RSVP, tasks, crowdfunds, tips, DM groups, channels |

## What moved in Phase 4.1 (Crypto)

All nine files copied from the canonical superset and marked `public`:

| File | Canonical source | Note |
|---|---|---|
| `AppKey.swift` | tribe-twitter | identical between apps |
| `DMKey.swift` | tribe-twitter | identical between apps |
| `Blake3.swift` | tribe-twitter | identical between apps |
| `NaClBox.swift` | tribe-twitter | identical between apps |
| `Keychain.swift` | tribe-twitter | identical between apps |
| `BIP39.swift` | tribe-twitter | **new for tribe-insta** (free upgrade) |
| `SolanaHD.swift` | tribe-twitter | **new for tribe-insta** (free upgrade) |
| `BackupFile.swift` | tribe-twitter (superset) | tribe-insta gains `build` / `encoded` / `encrypted` (export half) |
| `MessageSigner.swift` | tribe-insta | includes `storyAdd = 33` / `storyView = 34` cases (Phase 3 envelopes) |

`BackupError` also gained a `decryptionFailed` case (from tribe-insta)
alongside `encryptionFailed` (from tribe-twitter), since the two apps
distinguished decrypt-side from encrypt-side PBKDF2 failures with
different case names.

## Naming decisions

### `User` vs `HubUser`

`tribe-twitter` calls the wire-format user type `User`. `tribe-insta`
renamed it to `HubUser` to avoid clashing with a view-model `User`
struct in its own `Models/Models.swift`.

**Resolution for Phase 4.5**: TribeCore will publish `HubUser`. The
disambiguation between the network/wire type and the app's view-model
type is the more-correct naming. `tribe-twitter` will need a small rename
pass when it cuts over to consume `Models/` from TribeCore.

### `MessageType` enum

tribe-insta's version (with `storyAdd = 33`, `storyView = 34`) is
canonical. tribe-twitter picks up the two extra cases as a free upgrade
when it consumes the package — they're harmless if unused.

When Phase 3 reels land for tribe-twitter, the `REEL_ADD` or `post_kind`
discriminator decision (see `tribe-insta/PLAN.md` open questions) will
need to be reflected here too.

## Wiring plan (Phase 4.2 / 4.3)

For each iOS app:

1. Add `tribe-core-swift` as a Swift package dependency in `Project.yml`:

   ```yaml
   packages:
     TribeCore:
       url: https://github.com/chaalpritam/tribe-core-swift.git
       from: 0.1.0

   targets:
     <AppName>:
       dependencies:
         - package: TribeCore
           product: TribeCore
   ```

2. Re-run `xcodegen` to regenerate the xcodeproj.

3. Delete the local `Sources/Crypto/*.swift` copies.

4. Add `import TribeCore` to every file that previously referenced
   `AppKey`, `DMKey`, `Blake3`, etc. Mostly mechanical — search for
   each type name and add the import once per file.

5. Run a clean build. Expected friction:
   - **Memberwise inits**: types like `BackupFile` may want a `public
     init`. The `build(...)` / `decode(...)` factories cover most call
     sites; if a call site constructs the type directly, either route
     it through a factory or expose a public init in TribeCore.
   - **Codable synthesis**: `BackupFile` and `Payload` are public +
     Codable, so the synthesized `init(from:)` is public. No action.
   - **Nested `Error` types**: marked `public` with `public var
     errorDescription` to satisfy `LocalizedError`.

6. Commit + push to each app's `after-hack` branch (tribe-twitter is
   currently on `master`; create the branch first to keep parallel
   with tribe-insta's workflow).

## What's NOT in TribeCore (and why)

- **Views, view-models, app state**: each app's UX is its own thing.
  `AppState`, `InteractionCache`, etc. stay in the apps.
- **App configuration**: `Config.swift` (hub URLs, defaults) lives in
  the app — TribeCore is wire-format-only.
- **Onboarding flows**: tribe-twitter supports seed-phrase + QR pair +
  backup-file; tribe-insta is backup-file-only for now. UI for these
  belongs in the app.

## Future work

- **Tests**: Phase 4.1 ships without tests. The original Crypto code
  has self-test methods (`Blake3.selfTest()`, `NaClBox.selfTest()`)
  the apps run at startup. Once Phase 4.5 lands and TribeCore is the
  one place crypto lives, wire those self-tests into `swift test` and
  delete the per-app calls.
- **Tagged releases**: cut `0.1.0` once Phase 4.2 / 4.3 land and a
  consumer has actually built against the package.
- **CI**: GitHub Actions running `swift build` + `swift test` on every
  push so Crypto regressions are caught before they reach the apps.
