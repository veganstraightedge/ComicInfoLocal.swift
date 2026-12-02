//
// SavedIssue.swift
// ComicInfoLocal
//

import ComicInfo
import ComicInfoComicVine
import ComicInfoGrandComicsDatabase
import ComicInfoMetron
import Foundation

/// One issue a provider answered with, as kept: read into a `ComicInfo.Issue` as the provider's
/// adapter reads it, and listed as a `ComicInfo.Match`.
struct SavedIssue: Sendable {
  /// Whose answer it is.
  let provider: Provider
  /// The provider's own ID for the issue.
  let id: String
  /// Everything the provider said about the issue.
  let issue: ComicInfo.Issue
  /// The year the issue's series began, or `nil` when the provider doesn't say.
  let seriesStartYear: Int?
  /// The cover date as the provider writes it, usually "2012-03-01".
  let coverDate: String?
  /// The local IDs of other providers' issues the provider says are this one.
  ///
  /// Only Metron says: its issues have Comic Vine's and the GCD's IDs.
  let linkedIDs: [String]

  /// The issue `id` kept from `provider` in `store`.
  ///
  /// It throws `LocalError.notSaved` when nothing is kept for it.
  init(provider: Provider, id: String, store: Store) throws {
    let localID = Self.localID(provider: provider, id: id)
    guard let response = try store.read(.item(provider: provider, resource: "issue", id: id)) else {
      throw LocalError.notSaved(localID)
    }
    let body = try JSON(response.body)

    self.provider = provider
    self.id = id
    switch provider {
    case .metron:
      issue = try Metron.issue(fromResponse: response.body)
      seriesStartYear = body["series", "year_began"].int
      coverDate = Local.present(body["cover_date"].string)
      linkedIDs = [
        body["cv_id"].int.map { "\(Provider.comicVine.rawValue)-\($0)" },
        body["gcd_id"].int.map { "\(Provider.grandComicsDatabase.rawValue)-\($0)" },
      ].compactMap(\.self)

    case .comicVine:
      let volume = try body["results", "volume", "id"].int.flatMap { volumeID in
        try store.read(.item(provider: .comicVine, resource: "volume", id: String(volumeID)))
      }
      issue = try ComicVine.issue(fromResponse: response.body, volumeResponse: volume?.body)
      seriesStartYear = try volume.flatMap { try JSON($0.body)["results", "start_year"].string }.flatMap { Int($0) }
      coverDate = Local.present(body["results", "cover_date"].string)
      linkedIDs = []

    case .grandComicsDatabase:
      issue = try GrandComicsDatabase.issue(fromResponse: response.body, id: Int(id) ?? 0)
      seriesStartYear = Self.yearInSeriesName(body["series_name"].string)
      coverDate = Self.knownParts(of: body["key_date"].string)
      linkedIDs = []
    }
  }

  /// The issue's ID in `Local`'s matches, such as "metron-31660".
  var localID: String { Self.localID(provider: provider, id: id) }

  /// The issue as a match, for a person to pick; `LinkedIssues` gives its details.
  ///
  /// It's headed with the year the series began, as the providers head theirs, such as
  /// "Saga (2012) #1".
  var match: ComicInfo.Match {
    let year = seriesStartYear.map { " (\($0))" } ?? ""
    return ComicInfo.Match(
      id: localID,
      heading: "\(issue.series ?? "")\(year) #\(issue.number ?? "")",
      series: issue.series ?? "",
      number: issue.number,
      coverDate: coverDate,
      title: Local.present(issue.title)?.trimmingCharacters(in: .whitespacesAndNewlines),
      siteURL: issue.webLinks.first.flatMap(URL.init(string:))
    )
  }

  static func localID(provider: Provider, id: String) -> String {
    "\(provider.rawValue)-\(id)"
  }

  /// The year in a GCD series name, such as 2012 in "Saga (2012 series)".
  private static func yearInSeriesName(_ name: String?) -> Int? {
    guard let name, let found = name.firstMatch(of: /\((\d{4}) series\)/) else { return nil }
    return Int(found.1)
  }

  /// The GCD's key date without its unknown parts, so 2012-03-00 is 2012-03.
  private static func knownParts(of keyDate: String?) -> String? {
    guard var date = Local.present(keyDate)?.trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }
    while date.hasSuffix("-00") { date.removeLast(3) }
    return date
  }
}
