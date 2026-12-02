//
// Local.swift
// ComicInfoLocal
//

import ComicInfo
import Foundation

/// Looks up comic details kept on disk from Metron, Comic Vine and the Grand Comics Database.
///
/// Hand each adapter a recorder, and everything it fetches is kept:
///
/// ```swift
/// let local = Local()
/// let metron = Metron(token: token, userAgent: "MyApp/1.0", recorder: local.recorder(for: .metron))
/// ```
///
/// Later, with no network, `local` is a source like the others. The kept files are comicinfo-local's,
/// so the Ruby gem and this package can share one root folder.
public struct Local: Sendable {
  /// The folder in the data directory that's the root when none is given.
  public static let folder = "comicinfo-local"

  public let name = "ComicInfoLocal"
  public let homeURL = URL(string: "https://github.com/veganstraightedge/ComicInfoLocal.swift")!

  /// The folder responses are kept in.
  public let root: URL

  let store: Store

  /// - Parameters:
  ///   - root: The folder responses are kept in. Without one, it's `COMICINFO_LOCAL_ROOT`, or else
  ///     `comicinfo-local` in `XDG_DATA_HOME`, or else in `~/.local/share`.
  ///   - environment: Where those variables are read from.
  public init(root: URL? = nil, environment: [String: String] = ProcessInfo.processInfo.environment) {
    let dataHome =
      Self.present(environment["XDG_DATA_HOME"]).map { URL(filePath: $0) }
      ?? URL.homeDirectory.appending(path: ".local/share")
    self.root =
      root ?? Self.present(environment["COMICINFO_LOCAL_ROOT"]).map { URL(filePath: $0) }
      ?? dataHome.appending(path: Self.folder)
    store = Store(root: self.root)
  }

  /// Keeps what `provider` answers under the root, for its adapter's `recorder:` argument.
  public func recorder(for provider: Provider) -> Recorder {
    Recorder(provider: provider, store: store)
  }

  /// What `issue` still needs before it can be searched for, or `nil`.
  public func missingDetails(for issue: ComicInfo.Issue) -> String? {
    guard Self.present(issue.series) == nil || Self.present(issue.number) == nil else { return nil }
    return "ComicInfoLocal needs a Series and a Number to search for."
  }

  /// `text`, or `nil` when it's blank.
  static func present(_ text: String?) -> String? {
    guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
    return text
  }
}
