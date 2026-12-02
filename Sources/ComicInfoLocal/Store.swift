//
// Store.swift
// ComicInfoLocal
//

import Foundation

/// The responses kept under a root folder, one JSON file each, in `raw/<key path>.json`.
///
/// Each file is the response's `url`, `fetched_at` and `body`, as comicinfo-local writes them, so
/// the gem and this package read each other's.
struct Store: Sendable {
  let root: URL

  /// The response saved at `key`, or `nil` when there isn't one.
  func read(_ key: Key) throws -> Response? {
    let file = file(for: key)
    guard FileManager.default.fileExists(atPath: file.path) else { return nil }

    let saved = try Saved(JSONSerialization.jsonObject(with: Data(contentsOf: file)))
    return Response(body: saved.body, fetchedAt: saved.fetchedAt, url: saved.url)
  }

  /// The ID of each response saved for the provider's resource, sorted.
  ///
  /// Searches aren't included.
  func ids(provider: Provider, resource: String) throws -> [String] {
    let folder = root.appending(path: "raw/\(provider.rawValue)/\(resource)")
    guard FileManager.default.fileExists(atPath: folder.path) else { return [] }

    return try FileManager.default.contentsOfDirectory(atPath: folder.path)
      .filter { $0.hasSuffix(".json") }
      .map { String($0.dropLast(".json".count)) }
      .sorted()
  }

  /// Saves `response` at `key`, replacing what was saved before.
  func write(_ response: Response, at key: Key) throws {
    let saved: [String: Any] = [
      "body": try JSONSerialization.jsonObject(with: response.body, options: .fragmentsAllowed),
      "fetched_at": response.fetchedAt.formatted(.iso8601),
      "url": response.url,
    ]
    let json = try JSONSerialization.data(
      withJSONObject: saved, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])

    let file = file(for: key)
    try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try (json + Data("\n".utf8)).write(to: file, options: .atomic)
  }

  private func file(for key: Key) -> URL {
    root.appending(path: "raw/\(key.path).json")
  }
}

/// A kept response's file, as read.
private struct Saved {
  let body: Data
  let fetchedAt: Date
  let url: String

  init(_ json: Any) throws {
    guard let saved = json as? [String: Any], let url = saved["url"] as? String,
      let fetchedAt = (saved["fetched_at"] as? String).flatMap({ try? Date($0, strategy: .iso8601) }),
      let body = saved["body"]
    else {
      throw CocoaError(.fileReadCorruptFile)
    }
    self.body = try JSONSerialization.data(withJSONObject: body, options: [.fragmentsAllowed, .withoutEscapingSlashes])
    self.fetchedAt = fetchedAt
    self.url = url
  }
}
