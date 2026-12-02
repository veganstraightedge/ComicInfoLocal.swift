//
// Provider+Key.swift
// ComicInfoLocal
//

import Foundation

extension Provider {
  /// The parameters left out of a Comic Vine search's name: they don't change what's found, and an
  /// API key is a secret.
  private static let unnamedComicVineParameters: Set = ["api_key", "field_list", "format"]

  /// Where the response from `url`, one of this provider's API URLs, is saved, or `nil` when it
  /// isn't one that's kept.
  ///
  /// Only the end of its path is read, so it's the same with any base URL.
  func key(for url: URL) -> Key? {
    let path = Self.segments(url)
    switch self {
    case .metron: return Self.metronKey(path, url)
    case .comicVine: return Self.comicVineKey(path, url)
    case .grandComicsDatabase: return Self.grandComicsDatabaseKey(path)
    }
  }

  /// - `issue/31660/` is one issue.
  /// - `issue/?number=1&series_name=Saga` is a search for issues.
  private static func metronKey(_ path: [String], _ url: URL) -> Key? {
    let lastTwo = path.suffix(2)
    if lastTwo.count == 2, lastTwo.first == "issue", let id = lastTwo.last, isDigits(id) {
      return .item(provider: .metron, resource: "issue", id: id)
    }
    guard path.last == "issue" else { return nil }
    return .search(provider: .metron, resource: "issue", parameters: parameters(url))
  }

  /// - `issue/4000-140529/` is one issue.
  /// - `volume/4050-23437/` is one volume.
  /// - `search/` and `volumes/` find volumes.
  /// - `issues/` finds issues.
  private static func comicVineKey(_ path: [String], _ url: URL) -> Key? {
    let lastTwo = Array(path.suffix(2))
    if lastTwo.count == 2 {
      if lastTwo[0] == "issue", let id = id(after: "4000-", in: lastTwo[1]) {
        return .item(provider: .comicVine, resource: "issue", id: id)
      }
      if lastTwo[0] == "volume", let id = id(after: "4050-", in: lastTwo[1]) {
        return .item(provider: .comicVine, resource: "volume", id: id)
      }
    }

    let named = parameters(url).filter { !unnamedComicVineParameters.contains($0.key) }
    switch path.last {
    case "search", "volumes": return .search(provider: .comicVine, resource: "volume", parameters: named)
    case "issues": return .search(provider: .comicVine, resource: "issue", parameters: named)
    default: return nil
    }
  }

  /// - `issue/911609/` is one issue.
  /// - `series/name/Saga/issue/1/year/2012/` is a search for issues.
  private static func grandComicsDatabaseKey(_ path: [String]) -> Key? {
    let lastSeven = Array(path.suffix(7))
    if lastSeven.count == 7, lastSeven[0] == "series", lastSeven[1] == "name", lastSeven[3] == "issue",
      lastSeven[5] == "year"
    {
      let parameters = ["name": lastSeven[2], "number": lastSeven[4], "year": lastSeven[6]]
      return .search(provider: .grandComicsDatabase, resource: "issue", parameters: parameters)
    }

    let lastTwo = path.suffix(2)
    guard lastTwo.count == 2, lastTwo.first == "issue", let id = lastTwo.last, isDigits(id) else { return nil }
    return .item(provider: .grandComicsDatabase, resource: "issue", id: id)
  }

  /// The URL's path parts, each unescaped on its own.
  ///
  /// A series name's escaped slash, as in `Spider-Man%2FDeadpool`, stays in its part.
  private static func segments(_ url: URL) -> [String] {
    let path = URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedPath ?? ""
    return path.split(separator: "/").map { $0.removingPercentEncoding ?? String($0) }
  }

  /// The URL's query, read as a form: a "+" is a space, and the rest is unescaped.
  private static func parameters(_ url: URL) -> [String: String] {
    let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedQuery ?? ""
    let pairs = query.split(separator: "&").map { pair in
      let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map(unescaped)
      return (parts[0], parts.count > 1 ? parts[1] : "")
    }
    return Dictionary(pairs) { _, last in last }
  }

  private static func unescaped(_ text: Substring) -> String {
    let spaced = text.replacingOccurrences(of: "+", with: " ")
    return spaced.removingPercentEncoding ?? spaced
  }

  /// Comic Vine's ID in a path part, such as 140529 in 4000-140529, or `nil`.
  private static func id(after prefix: String, in part: String) -> String? {
    guard part.hasPrefix(prefix) else { return nil }
    let id = String(part.dropFirst(prefix.count))
    return isDigits(id) ? id : nil
  }

  private static func isDigits(_ text: String) -> Bool {
    !text.isEmpty && text.allSatisfy { $0.isASCII && $0.isNumber }
  }
}
