//
// Recorder.swift
// ComicInfoLocal
//

import ComicInfo
import Foundation

/// Keeps what one provider's API answers.
///
/// Its adapter hands it each response as it's fetched:
///
/// ```swift
/// let metron = Metron(token: token, userAgent: "MyApp/1.0", recorder: local.recorder(for: .metron))
/// ```
///
/// `Local.recorder(for:)` makes one keeping under its root.
public struct Recorder: ComicInfo.ResponseRecorder {
  let provider: Provider
  let store: Store

  /// Keeps `body`, the response from `url`, unless `url` isn't one that's kept.
  public func record(url: URL, body: Data) throws {
    guard let key = provider.key(for: url) else { return }
    try store.write(Response(body: body, fetchedAt: .now, url: url.absoluteString), at: key)
  }
}
