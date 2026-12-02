//
// LinkedIssues.swift
// ComicInfoLocal
//

import ComicInfo
import Foundation

/// One issue as several providers kept it, linked by the IDs Metron gives for Comic Vine and the
/// GCD.
///
/// The saved issues are in the order providers are preferred: Metron, then Comic Vine, then the
/// GCD. An issue no other links to is linked to nothing, alone.
struct LinkedIssues: Sendable {
  let savedIssues: [SavedIssue]

  /// Whether one of the saved issues has the local ID, such as "metron-31660".
  func contains(_ localID: String) -> Bool {
    savedIssues.contains { $0.localID == localID }
  }

  /// Everything the providers said, merged: the preferred provider's issue, with its blanks filled
  /// from the next, and so on.
  var issue: ComicInfo.Issue {
    savedIssues.dropFirst().reduce(preferred.issue) { merged, next in merged.fillingBlanks(from: next.issue) }
  }

  /// The preferred provider's match, crediting every provider.
  var match: ComicInfo.Match {
    let providers = savedIssues.map(\.provider.name).joined(separator: ", ")
    let match = preferred.match
    return ComicInfo.Match(
      id: match.id, heading: match.heading, series: match.series, number: match.number,
      coverDate: match.coverDate, title: match.title,
      details: "\(providers) · Cover date \(preferred.coverDate ?? "unknown")",
      siteURL: match.siteURL)
  }

  /// Every saved issue's pages on its provider's site.
  var webLinks: [String] { savedIssues.flatMap(\.issue.webLinks) }

  private var preferred: SavedIssue { savedIssues[0] }
}
