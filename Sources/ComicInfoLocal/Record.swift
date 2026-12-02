//
// Record.swift
// ComicInfoLocal
//

import ComicInfo
import Foundation

/// One issue's merged details, to be written beside the raw responses in YAML, JSON and Markdown.
///
/// It's made from the issue's linked saved issues, so it can always be made again from `raw/`. Its
/// fields are named and ordered as comicinfo-local names them, after the comicinfo gem's
/// `Issue#to_h`.
struct Record {
  let linkedIssues: LinkedIssues

  /// The record's values, in order.
  ///
  /// - `id`: the preferred provider's local ID, such as "metron-31660".
  /// - `linked_ids`: every linked issue's.
  /// - `sources`: each provider's ID, name and page, for the credit.
  /// - `fields`: each filled field's merged value, and what each provider said.
  ///
  /// Its keys are in that order, so the written files read top down.
  var tree: Tree {
    .map([
      ("id", .string(linkedIssues.savedIssues[0].localID)),
      ("linked_ids", .list(linkedIssues.savedIssues.map { .string($0.localID) })),
      ("sources", .list(sources.map(\.tree))),
      ("fields", .map(fields)),
    ])
  }

  /// The record as YAML.
  func yaml() throws -> String { try tree.yaml() }

  /// The record as pretty JSON.
  var json: String { tree.json }

  /// The record as YAML front matter, then the issue's heading, title and summary, and the credit.
  func markdown() throws -> String {
    var yaml = try yaml()
    if yaml.hasSuffix("\n") { yaml.removeLast() }
    return "\(yaml)\n---\n\n\(markdownBody)\n"
  }

  /// Where the record is written under the root, without an extension, such as
  /// "series/saga-2012/001": the series named with the year it began, when a provider says, then
  /// the number.
  var path: String { "series/\(seriesFolder)/\(numberFile)" }

  // MARK: Parts

  private var issue: ComicInfo.Issue { linkedIssues.issue }

  private var markdownBody: String {
    let heading = linkedIssues.match.heading
    let title = (issue.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let summary = (issue.summary ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let headline = title.isEmpty ? heading : "\(heading): \(title)"

    return ["# \(headline)", summary.isEmpty ? nil : summary, "Details from \(creditLinks)."]
      .compactMap(\.self)
      .joined(separator: "\n\n")
  }

  /// Each provider's name, linked to the issue's page on its site, joined as a sentence.
  private var creditLinks: String {
    let links = sources.map { source in source.url.map { "[\(source.name)](\($0))" } ?? source.name }
    guard links.count > 1 else { return links.first ?? "" }
    return links.dropLast().joined(separator: ", ") + " and " + links.last!
  }

  /// One provider's ID, name and the issue's page on its site.
  private struct Source {
    let id: String
    let name: String
    let url: String?

    var tree: Tree {
      .map([("id", .string(id)), ("name", .string(name)), ("url", url.map(Tree.string) ?? .null)])
    }
  }

  private var sources: [Source] {
    linkedIssues.savedIssues.map { saved in
      Source(id: saved.localID, name: saved.provider.name, url: saved.issue.webLinks.first)
    }
  }

  /// Each field the merged issue has filled: its value, and the value from each provider that filled
  /// it.
  private var fields: [(String, Tree)] {
    let said = linkedIssues.savedIssues.map { ($0.provider, Self.filledFields(of: $0.issue)) }

    return Self.filledFields(of: issue).map { field, value in
      let sources = said.compactMap { provider, fields in
        fields.first { $0.0 == field }.map { (provider.rawValue, $0.1) }
      }
      return (field, .map([("value", value), ("sources", .map(sources))]))
    }
  }

  /// The series made safe for a folder, with the year it began, such as "saga-2012".
  private var seriesFolder: String {
    let year = linkedIssues.savedIssues.lazy.compactMap(\.seriesStartYear).first
    return [Slug.make(issue.series ?? ""), year.map(String.init)].compactMap(\.self).joined(separator: "-")
  }

  /// The number zero-padded to three digits, such as "001", or else made safe for a file name.
  private var numberFile: String {
    let number = (issue.number ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    guard !number.isEmpty, number.allSatisfy({ $0.isASCII && $0.isNumber }) else { return Slug.make(number) }
    return String(repeating: "0", count: max(0, 3 - number.count)) + number
  }

  // MARK: Fields

  /// An issue's fields that are filled, named and ordered as the comicinfo gem's `Issue#to_h` has
  /// them, leaving out the raw text of fields also given as lists, the comma-separated fields also
  /// given as lists, and the pages, which no provider knows.
  private static func filledFields(of issue: ComicInfo.Issue) -> [(String, Tree)] {
    let all: [(String, Tree?)] = [
      ("title", text(issue.title)),
      ("series", text(issue.series)),
      ("number", text(issue.number)),
      ("count", number(issue.count)),
      ("volume", number(issue.volume)),
      ("alternate_series", text(issue.alternateSeries)),
      ("alternate_number", text(issue.alternateNumber)),
      ("alternate_count", number(issue.alternateCount)),
      ("summary", text(issue.summary)),
      ("notes", text(issue.notes)),
      ("year", number(issue.year)),
      ("month", number(issue.month)),
      ("day", number(issue.day)),
      ("writer", text(issue.writer)),
      ("penciller", text(issue.penciller)),
      ("inker", text(issue.inker)),
      ("colorist", text(issue.colorist)),
      ("letterer", text(issue.letterer)),
      ("cover_artist", text(issue.coverArtist)),
      ("editor", text(issue.editor)),
      ("translator", text(issue.translator)),
      ("publisher", text(issue.publisher)),
      ("imprint", text(issue.imprint)),
      ("genres", list(issue.genres)),
      ("web_urls", list(issue.webUrls.map(\.absoluteString))),
      ("page_count", number(issue.pageCount)),
      ("language_iso", text(issue.languageISO)),
      ("format", text(issue.format)),
      ("black_and_white", text(issue.blackAndWhite?.rawValue)),
      ("manga", text(issue.manga?.rawValue)),
      ("characters", list(issue.characters)),
      ("teams", list(issue.teams)),
      ("locations", list(issue.locations)),
      ("scan_information", text(issue.scanInformation)),
      ("story_arcs", list(issue.storyArcs)),
      ("story_arc_numbers", list(issue.storyArcNumbers)),
      ("series_group", text(issue.seriesGroup)),
      ("age_rating", text(issue.ageRating?.rawValue)),
      ("main_character_or_team", text(issue.mainCharacterOrTeam)),
      ("community_rating", issue.communityRating.flatMap { $0 == 0 ? nil : Tree.double($0) }),
      ("review", text(issue.review)),
    ]
    return all.compactMap { field, value in value.map { (field, $0) } }
  }

  /// The text, or `nil` when it's blank or "Unknown", as comicinfo-local takes an unfilled field.
  private static func text(_ value: String?) -> Tree? {
    guard let value else { return nil }
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty || trimmed == "Unknown" ? nil : .string(value)
  }

  /// The number, or `nil` when it's 0 or -1, as comicinfo-local takes an unfilled field.
  private static func number(_ value: Int?) -> Tree? {
    guard let value, value != 0, value != -1 else { return nil }
    return .int(value)
  }

  private static func list(_ values: [String]) -> Tree? {
    values.isEmpty ? nil : .list(values.map(Tree.string))
  }
}
