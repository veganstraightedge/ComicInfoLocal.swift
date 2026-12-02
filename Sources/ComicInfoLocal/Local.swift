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
public struct Local: ComicInfo.MetadataSource {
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

  /// Each kept issue with the issue's number in a series whose name contains its series, best first.
  ///
  /// Case is ignored in series names, and leading zeros in numbers, so "saga" #001 finds Saga #1.
  /// Issues Metron links to other providers' kept issues are one match, with Metron's ID.
  public func matches(for issue: ComicInfo.Issue) async throws -> [ComicInfo.Match] {
    let series = (issue.series ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    let number = Self.normalized(issue.number)

    let found = try linkedIssues().filter { linked in
      linked.savedIssues.contains { saved in
        (saved.issue.series ?? "").lowercased().contains(series) && Self.normalized(saved.issue.number) == number
      }
    }
    return found.map(\.match).ranked(for: issue)
  }

  /// Everything kept about the match's issue: what its preferred provider said, with blanks filled
  /// from the issues it's linked to, each read as its provider's adapter reads it.
  ///
  /// Metron is preferred, then Comic Vine, then the GCD.
  public func issue(for match: ComicInfo.Match) async throws -> ComicInfo.Issue {
    guard Self.isLocalID(match.id) else { throw LocalError.invalidIssueID(match.id) }
    guard let linked = try linkedIssues().first(where: { $0.contains(match.id) }) else {
      throw LocalError.notSaved(match.id)
    }
    return linked.issue
  }

  /// The kept issue whose page on its provider's site is `url`, merged as `issue(for:)` merges it,
  /// or `nil` when no kept issue has that page.
  ///
  /// A trailing slash is ignored.
  public func issue(at url: URL) async throws -> ComicInfo.Issue? {
    let page = Self.withoutTrailingSlash(url.absoluteString.trimmingCharacters(in: .whitespacesAndNewlines))
    let linked = try linkedIssues().first { candidate in
      candidate.webLinks.contains { Self.withoutTrailingSlash($0) == page }
    }
    return linked?.issue
  }

  /// Writes each kept issue's merged record under `series/`, as YAML, JSON and Markdown, such as
  /// `series/saga-2012/001.yml`, and returns their paths under the root.
  ///
  /// `series/` is made again from `raw/` each time: what was in it before is removed first.
  @discardableResult
  public func writeRecords() throws -> [String] {
    let series = root.appending(path: "series")
    if FileManager.default.fileExists(atPath: series.path) {
      try FileManager.default.removeItem(at: series)
    }

    return try linkedIssues().flatMap { linked in
      let record = Record(linkedIssues: linked)
      return [
        try write(record.yaml(), to: "\(record.path).yml"),
        try write(record.json, to: "\(record.path).json"),
        try write(record.markdown(), to: "\(record.path).md"),
      ]
    }
  }

  /// Writes `text` to `path` under the root, making its folder, and returns `path`.
  private func write(_ text: String, to path: String) throws -> String {
    let file = root.appending(path: path)
    try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try text.write(to: file, atomically: true, encoding: .utf8)
    return path
  }

  /// Every kept issue, linked to the other providers' kept issues Metron says are the same one.
  func linkedIssues() throws -> [LinkedIssues] {
    let all = try savedIssues()
    var unclaimed = Dictionary(uniqueKeysWithValues: all.map { ($0.localID, $0) })

    return all.compactMap { saved in
      guard unclaimed[saved.localID] != nil else { return nil }
      let claimed = ([saved.localID] + saved.linkedIDs).compactMap { unclaimed.removeValue(forKey: $0) }
      return LinkedIssues(savedIssues: claimed)
    }
  }

  /// Every issue kept from every provider.
  private func savedIssues() throws -> [SavedIssue] {
    try Provider.allCases.flatMap { provider in
      try store.ids(provider: provider, resource: "issue").map { id in
        try SavedIssue(provider: provider, id: id, store: store)
      }
    }
  }

  /// Whether `id` is a provider and its ID, such as "metron-31660".
  private static func isLocalID(_ id: String) -> Bool {
    let parts = id.split(separator: "-", maxSplits: 1)
    guard parts.count == 2, Provider(rawValue: String(parts[0])) != nil else { return false }
    return parts[1].allSatisfy { $0.isASCII && $0.isNumber }
  }

  /// The number without leading zeros, so 001 and 1 are the same issue.
  private static func normalized(_ number: String?) -> String {
    let trimmed = (number ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.replacing(/^0+(?=\d)/, with: "")
  }

  private static func withoutTrailingSlash(_ text: String) -> String {
    text.hasSuffix("/") ? String(text.dropLast()) : text
  }

  /// `text`, or `nil` when it's blank.
  static func present(_ text: String?) -> String? {
    guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
    return text
  }
}
