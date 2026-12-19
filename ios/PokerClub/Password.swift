import Foundation
import Security

enum ClubPassword {
    static let length = 6

    static func generate() -> String {
        let combinations: UInt32 = 1_000_000
        let limit = (UInt32.max / combinations) * combinations
        var value: UInt32 = 0
        repeat {
            var bytes = [UInt8](repeating: 0, count: 4)
            let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
            precondition(status == errSecSuccess)
            value = bytes.withUnsafeBytes { $0.load(as: UInt32.self) }
        } while value >= limit
        return String(format: "%06d", value % combinations)
    }
}
