import Foundation
import Testing
import Yams

@testable import ComicInfoLocal

struct RecordTests {
  private let store = Store(root: Fixtures.url("root"))

  private func record() throws -> Record {
    Record(
      linkedIssues: LinkedIssues(savedIssues: [
        try SavedIssue(provider: .metron, id: "31660", store: store),
        try SavedIssue(provider: .grandComicsDatabase, id: "911609", store: store),
      ]))
  }

  /// The record's tree as JSON reads it, to look into.
  private func read() throws -> [String: Any] {
    try #require(try JSONSerialization.jsonObject(with: Data(record().tree.json.utf8)) as? [String: Any])
  }

  // MARK: Tree

  @Test func testTheRecordIsThePreferredProvidersIDAndEveryLinkedIssues() throws {
    let read = try read()
    #expect(read["id"] as? String == "metron-31660")
    #expect(read["linked_ids"] as? [String] == ["metron-31660", "grand_comics_database-911609"])
  }

  @Test func testTheRecordCreditsEachProviderWithItsPage() throws {
    let sources = try #require(try read()["sources"] as? [[String: String]])
    #expect(
      sources == [
        ["id": "metron-31660", "name": "Metron", "url": "https://metron.cloud/issue/saga-2012-1/"],
        [
          "id": "grand_comics_database-911609", "name": "Grand Comics Database",
          "url": "https://www.comics.org/issue/911609/",
        ],
      ])
  }

  @Test func testTheRecordHasEachFieldsMergedValueAndWhatEachProviderSaid() throws {
    let fields = try #require(try read()["fields"] as? [String: [String: Any]])

    #expect(fields["series"]?["value"] as? String == "Saga")
    #expect(fields["series"]?["sources"] as? [String: String] == ["metron": "Saga", "grand_comics_database": "Saga"])
    #expect(fields["colorist"]?["value"] as? String == "Fiona Staples")
    #expect(fields["colorist"]?["sources"] as? [String: String] == ["grand_comics_database": "Fiona Staples"])
  }

  @Test func testTheRecordLeavesOutFieldsNoProviderFilledAndRawAndRepeatedOnes() throws {
    let fields = try #require(try read()["fields"] as? [String: [String: Any]])

    for leftOut in ["translator", "page_count", "pages", "genres_raw_data", "genre", "web", "story_arc"] {
      #expect(fields[leftOut] == nil, "\(leftOut)")
    }
    #expect(fields["web_urls"]?["value"] as? [String] == ["https://metron.cloud/issue/saga-2012-1/"])
  }

  @Test func testTheRecordsFieldsAreInTheOrderRubysIssueHasThem() throws {
    guard case .map(let top) = try record().tree, case .map(let fields)? = top.last?.1 else {
      Issue.record("The record isn't a map ending with its fields")
      return
    }
    #expect(top.map(\.0) == ["id", "linked_ids", "sources", "fields"])
    #expect(Array(fields.map(\.0).prefix(3)) == ["title", "series", "number"])
  }

  // MARK: Files

  @Test func testTheYAMLIsTheRecord() throws {
    let yaml = try #require(try Yams.load(yaml: record().yaml()) as? [String: Any])
    let fields = yaml["fields"] as? [String: [String: Any]]

    #expect(yaml["id"] as? String == "metron-31660")
    #expect(fields?["colorist"]?["value"] as? String == "Fiona Staples")
    #expect(fields?["colorist"]?["sources"] as? [String: String] == ["grand_comics_database": "Fiona Staples"])
  }

  @Test func testTheJSONIsTheRecordPretty() throws {
    let json = try record().json
    #expect(json.hasPrefix("{\n  \"id\": \"metron-31660\""))
    #expect(json.hasSuffix("}\n"))
  }

  @Test func testTheMarkdownHasTheRecordAsYAMLFrontMatter() throws {
    let markdown = try record().markdown()
    let frontMatter = try #require(markdown.firstMatch(of: /\A---\n(?<yaml>[\s\S]*?)\n---\n/)?.yaml)

    #expect((try Yams.load(yaml: String(frontMatter)) as? [String: Any])?["id"] as? String == "metron-31660")
  }

  @Test func testTheMarkdownHasTheHeadingTitleAndSummaryAndCreditsEachProvider() throws {
    let markdown = try record().markdown()
    let body = try #require(markdown.split(separator: "\n---\n", maxSplits: 1).last)

    #expect(body.hasPrefix("\n# Saga (2012) #1: Chapter One\n\nTwo soldiers"))
    #expect(
      body.hasSuffix(
        "Details from [Metron](https://metron.cloud/issue/saga-2012-1/) and "
          + "[Grand Comics Database](https://www.comics.org/issue/911609/).\n"))
  }

  // MARK: Path

  @Test func testThePathIsTheSeriesNamedWithTheYearItBeganThenTheNumberZeroPadded() throws {
    #expect(try record().path == "series/saga-2012/001")
  }

  @Test func testThePathLeavesOutTheYearWhenNoProviderSaysIt() throws {
    let saved = try SavedIssue(
      provider: .grandComicsDatabase, id: "1", store: Store(root: Fixtures.url("root_without_years")))

    #expect(Record(linkedIssues: LinkedIssues(savedIssues: [saved])).path == "series/saga/001")
  }
}
