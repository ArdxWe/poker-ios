import Foundation

enum Links {
    static let siteOrigin = "https://ardxwe-table.netlify.app"
    static let apiURL = URL(string: "\(siteOrigin)/api/club")!

    static func sharePageURL(kind: String, shareId: String, origin: String = siteOrigin) -> String {
        let hash = kind == "club" ? "cs" : "s"
        return "\(origin)/#\(hash)=\(shareId)"
    }
}
