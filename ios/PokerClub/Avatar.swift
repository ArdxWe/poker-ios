import Foundation
import UIKit

enum Avatar {
    static let maxLength = 48_000
    static let limit = 200
    static let side: CGFloat = 96

    static func key(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).localizedLowercase
    }

    static func isImage(_ value: String) -> Bool {
        let prefix = "data:image/jpeg;base64,"
        guard value.hasPrefix(prefix), value.count > prefix.count, value.count <= maxLength else { return false }
        let payload = String(value.dropFirst(prefix.count))
        return payload.range(of: #"^[A-Za-z0-9+/]+={0,2}$"#, options: .regularExpression) != nil
    }

    static func readMap(_ value: [String: String]?) -> [String: String] {
        guard let value else { return [:] }
        var avatars: [String: String] = [:]
        for (rawKey, image) in value {
            let name = key(rawKey)
            guard !name.isEmpty, name.count <= 80, isImage(image) else { continue }
            avatars[name] = image
            if avatars.count >= limit { break }
        }
        return avatars
    }

    static func initials(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "?" }
        let parts = trimmed.split { $0.isWhitespace || $0 == "_" || $0 == "-" }.map(String.init).filter { !$0.isEmpty }
        let letters: String
        if parts.count >= 2 {
            letters = String(parts[0].prefix(1)) + String(parts[1].prefix(1))
        } else {
            letters = String(trimmed.prefix(1))
        }
        return letters.uppercased()
    }

    static func jpegDataURL(from image: UIImage) -> String? {
        let width = max(image.size.width, 1)
        let height = max(image.size.height, 1)
        let scale = max(side / width, side / height)
        let scaled = CGSize(width: max(side, (width * scale).rounded()), height: max(side, (height * scale).rounded()))
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        let cropped = renderer.image { _ in
            let origin = CGPoint(x: (side - scaled.width) / 2, y: (side - scaled.height) / 2)
            image.draw(in: CGRect(origin: origin, size: scaled))
        }
        guard let data = cropped.jpegData(compressionQuality: 0.72) else { return nil }
        let dataURL = "data:image/jpeg;base64,\(data.base64EncodedString())"
        return isImage(dataURL) ? dataURL : nil
    }

    static func uiImage(from dataURL: String?) -> UIImage? {
        guard let dataURL, let comma = dataURL.firstIndex(of: ",") else { return nil }
        let payload = String(dataURL[dataURL.index(after: comma)...])
        guard let data = Data(base64Encoded: payload) else { return nil }
        return UIImage(data: data)
    }
}
