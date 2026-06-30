import Foundation
import CryptoKit

/// Solana custody wallet used to sign ER follow/unfollow operations.
/// The 32-byte ed25519 seed is stored in the Keychain; a legacy
/// `browserWallet` JSON blob from backup import is also accepted.
public struct CustodyKey: Sendable {
    public let address: String
    private let seed: Data

    public init(seed: Data, address: String) throws {
        guard seed.count == 32 else { throw Error.invalidSeed }
        let pub = try SolanaHD.publicKey(privateKey: seed)
        let derived = SolanaHD.address(publicKey: pub)
        guard derived == address else { throw Error.addressMismatch }
        self.seed = seed
        self.address = address
    }

    /// Detached ed25519 signature over `message`, base64-ready.
    public func sign(_ message: Data) throws -> Data {
        let key = try Curve25519.Signing.PrivateKey(rawRepresentation: seed)
        return try key.signature(for: message)
    }

    /// Persist the custody seed for ER signing on this device.
    public static func save(seed: Data, address: String) throws {
        _ = try CustodyKey(seed: seed, address: address)
        try KeychainStore.save(seed, for: .custodyKeySeed)
        let secretKey = try fullSecretKey(fromSeed: seed)
        let wallet = BrowserWalletPayload(
            mnemonic: nil,
            secretKeyB58: Base58.encode(secretKey),
            accountIndex: 0
        )
        let json = try JSONEncoder().encode(wallet)
        try KeychainStore.save(json, for: .browserWallet)
    }

    /// Load a previously stored custody key, if any.
    public static func load() throws -> CustodyKey? {
        if let seed = try KeychainStore.load(.custodyKeySeed), seed.count == 32 {
            let pub = try SolanaHD.publicKey(privateKey: seed)
            let address = SolanaHD.address(publicKey: pub)
            return try CustodyKey(seed: seed, address: address)
        }
        if let raw = try KeychainStore.load(.browserWallet),
           let json = String(data: raw, encoding: .utf8),
           let key = try? fromBrowserWalletJSON(json) {
            return key
        }
        return nil
    }

    public static func clear() throws {
        try KeychainStore.delete(.custodyKeySeed)
    }

    /// Parse tribe-twitter-app's browser wallet JSON and persist the
    /// extracted seed for fast follow signing.
    public static func adoptBrowserWalletJSON(_ json: String) throws -> CustodyKey {
        let key = try fromBrowserWalletJSON(json)
        try save(seed: key.seed, address: key.address)
        return key
    }

    private static func fromBrowserWalletJSON(_ json: String) throws -> CustodyKey {
        guard let data = json.data(using: .utf8) else { throw Error.invalidBrowserWallet }
        let payload = try JSONDecoder().decode(BrowserWalletPayload.self, from: data)
        let secret = try Base58.decode(payload.secretKeyB58)
        let seed = try foldToSeed(secret)
        let pub = try SolanaHD.publicKey(privateKey: seed)
        let address = SolanaHD.address(publicKey: pub)
        return try CustodyKey(seed: seed, address: address)
    }

    private static func foldToSeed(_ bytes: Data) throws -> Data {
        switch bytes.count {
        case 32: return bytes
        case 64: return Data(bytes.prefix(32))
        default: throw Error.invalidBrowserWallet
        }
    }

    private static func fullSecretKey(fromSeed seed: Data) throws -> Data {
        let pub = try SolanaHD.publicKey(privateKey: seed)
        var combined = Data()
        combined.append(seed)
        combined.append(pub)
        return combined
    }

    private struct BrowserWalletPayload: Codable {
        let mnemonic: String?
        let secretKeyB58: String
        let accountIndex: Int?
    }

    public enum Error: Swift.Error {
        case invalidSeed
        case invalidBrowserWallet
        case addressMismatch
    }
}

// MARK: - Base58 (decode)

private enum Base58 {
    private static let alphabet = Array("123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz")

    static func encode(_ bytes: Data) -> String {
        if bytes.isEmpty { return "" }
        var digits: [UInt8] = [0]
        for byte in bytes {
            var carry = Int(byte)
            for i in 0..<digits.count {
                carry += Int(digits[i]) << 8
                digits[i] = UInt8(carry % 58)
                carry /= 58
            }
            while carry > 0 {
                digits.append(UInt8(carry % 58))
                carry /= 58
            }
        }
        var leadingZeros = 0
        for byte in bytes {
            if byte == 0 { leadingZeros += 1 } else { break }
        }
        var out = String(repeating: "1", count: leadingZeros)
        for digit in digits.reversed() {
            out.append(alphabet[Int(digit)])
        }
        return out
    }

    static func decode(_ string: String) throws -> Data {
        var bytes: [UInt8] = [0]
        for char in string {
            guard let idx = alphabet.firstIndex(of: char) else {
                throw CustodyKey.Error.invalidBrowserWallet
            }
            var carry = idx
            for i in 0..<bytes.count {
                carry += Int(bytes[i]) * 58
                bytes[i] = UInt8(carry & 0xff)
                carry >>= 8
            }
            while carry > 0 {
                bytes.append(UInt8(carry & 0xff))
                carry >>= 8
            }
        }
        var leadingZeros = 0
        for char in string {
            if char == "1" { leadingZeros += 1 } else { break }
        }
        var out = Data(repeating: 0, count: leadingZeros)
        out.append(contentsOf: bytes.reversed())
        return out
    }
}
