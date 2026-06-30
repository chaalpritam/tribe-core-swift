// TribeCore — shared Swift code for tribe-twitter and tribe-insta.
//
// Public API is grouped by subsystem under this directory:
//   - Crypto/        Identity, signing, key storage, backup file format
//   - Models/        Protocol wire types (HubUser, Tweet, …)
//   - API/           HubClient, ERClient, endpoints, publish helpers
//
// See MIGRATION.md for the multi-phase rollout plan.

import Foundation

public enum TribeCore {
    public static let version = "0.1.0"
}
