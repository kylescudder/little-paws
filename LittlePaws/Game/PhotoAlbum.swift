import UIKit

/// Pictures for one save slot, stored as PNG files named by memory id. The neighbourhood save
/// keeps the captions and order; a missing picture shows a placeholder rather than failing.
struct PhotoAlbum: Sendable {
    let directory: URL
    func url(_ id: String) -> URL { directory.appending(path: "\(id).png") }

    func write(_ data: Data, id: String) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: url(id), options: .withoutOverwriting)
    }
    func image(_ id: String) -> UIImage? { UIImage(contentsOfFile: url(id).path) }
    func delete(_ id: String) { try? FileManager.default.removeItem(at: url(id)) }
    func removeAll() { try? FileManager.default.removeItem(at: directory) }
}
