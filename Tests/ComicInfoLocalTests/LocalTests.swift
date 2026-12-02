import ComicInfo
import Foundation
import Testing
import Yams

@testable import ComicInfoLocal

struct LocalTests {
  private let local = Local(root: Fixtures.url("root"))

  private func issue(_ fixture: String) throws -> ComicInfo.Issue {
    try ComicInfo.load(fromXML: String(contentsOf: Fixtures.url(fixture), encoding: .utf8))
  }

  @Test func testItIsCreditedAsComicInfoLocal() {
    #expect(local.name == "ComicInfoLocal")
    #expect(local.homeURL.absoluteString == "https://github.com/veganstraightedge/ComicInfoLocal.swift")
  }

  // MARK: Root

  @Test func testTheRootIsTheOneItWasGiven() {
    let local = Local(root: URL(filePath: "/tmp/comics"), environment: ["COMICINFO_LOCAL_ROOT": "/tmp/elsewhere"])
    #expect(local.root.path == "/tmp/comics")
  }

  @Test func testTheRootIsCOMICINFO_LOCAL_ROOTWithoutOne() {
    let local = Local(environment: ["COMICINFO_LOCAL_ROOT": "/tmp/elsewhere", "XDG_DATA_HOME": "/tmp/data"])
    #expect(local.root.path == "/tmp/elsewhere")
  }

  @Test func testTheRootIsComicinfoLocalInXDG_DATA_HOMEWithoutEither() {
    let local = Local(environment: ["XDG_DATA_HOME": "/tmp/data"])
    #expect(local.root.path == "/tmp/data/comicinfo-local")
  }

  @Test func testTheRootIsComicinfoLocalInLocalShareWithoutAny() {
    let local = Local(environment: [:])
    #expect(local.root.path == URL.homeDirectory.appending(path: ".local/share/comicinfo-local").path)
  }

  @Test func testBlankEnvironmentVariablesAreSkipped() {
    let local = Local(environment: ["COMICINFO_LOCAL_ROOT": "", "XDG_DATA_HOME": " "])
    #expect(local.root.path == URL.homeDirectory.appending(path: ".local/share/comicinfo-local").path)
  }

  // MARK: Recorder

  @Test func testARecorderKeepsWhatAProviderAnswersUnderTheRoot() throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }

    let url = try #require(URL(string: "https://metron.cloud/api/issue/31660/"))
    try Local(root: root).recorder(for: .metron).record(url: url, body: Data(#"{"id":31660}"#.utf8))

    #expect(FileManager.default.fileExists(atPath: root.appending(path: "raw/metron/issue/31660.json").path))
  }

  // MARK: Missing details

  @Test func testNothingIsMissingWhenTheIssueHasASeriesAndANumber() throws {
    #expect(local.missingDetails(for: try issue("saga_1.xml")) == nil)
  }

  @Test func testASeriesAndANumberAreAskedForWhenEitherIsBlank() throws {
    let sentence = "ComicInfoLocal needs a Series and a Number to search for."
    #expect(local.missingDetails(for: try issue("number_only.xml")) == sentence)
    #expect(local.missingDetails(for: try issue("series_only.xml")) == sentence)
  }

  // MARK: Matches

  @Test func testTheMatchesAreEachKeptIssueWithTheNumberInASeriesNamedLikeTheIssues() async throws {
    let matches = try await local.matches(for: try issue("saga_1.xml"))

    #expect(matches.map(\.id) == ["metron-31660"])
    let match = try #require(matches.first)
    #expect(match.heading == "Saga (2012) #1")
    #expect(match.series == "Saga")
    #expect(match.number == "1")
    #expect(match.title == "Chapter One")
    #expect(match.coverDate == "2012-03-01")
    #expect(match.siteURL?.absoluteString == "https://metron.cloud/issue/saga-2012-1/")
  }

  @Test func testAnIssueMetronLinksToOtherProvidersIsOneMatchCreditingEach() async throws {
    let match = try #require(try await local.matches(for: try issue("saga_1.xml")).first)
    #expect(match.details == "Metron, Grand Comics Database · Cover date 2012-03-01")
  }

  @Test func testAKeptComicVineIssueIsAMatchWithItsVolume() async throws {
    let match = try #require(try await local.matches(for: try issue("futuristic_tales_1.xml")).first)

    #expect(match.id == "comic_vine-140529")
    #expect(match.heading == "Cory Doctorow's Futuristic Tales of the Here and Now (2007) #1")
    #expect(match.coverDate == "2007-10-01")
    #expect(match.details == "Comic Vine · Cover date 2007-10-01")
  }

  @Test func testAKeptGCDIssueNoMetronIssueLinksToIsItsOwnMatch() async throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }
    try FileManager.default.createDirectory(at: root.appending(path: "raw"), withIntermediateDirectories: true)
    try FileManager.default.copyItem(
      at: Fixtures.url("root").appending(path: "raw/grand_comics_database"),
      to: root.appending(path: "raw/grand_comics_database"))

    let match = try #require(try await Local(root: root).matches(for: try issue("saga_1.xml")).first)

    #expect(match.id == "grand_comics_database-911609")
    #expect(match.heading == "Saga (2012) #1")
    #expect(match.coverDate == "2012-03")
    #expect(match.details == "Grand Comics Database · Cover date 2012-03")
    #expect(match.siteURL?.absoluteString == "https://www.comics.org/issue/911609/")
  }

  @Test func testCaseInTheSeriesAndLeadingZerosInTheNumberAreIgnored() async throws {
    #expect(try await local.matches(for: try issue("saga_001_lowercase.xml")).map(\.id) == ["metron-31660"])
  }

  @Test func testThereAreNoMatchesWhenNoKeptIssueHasTheNumber() async throws {
    #expect(try await local.matches(for: try issue("saga_2.xml")).isEmpty)
  }

  @Test func testThereAreNoMatchesWhenNothingIsKept() async throws {
    let empty = Local(root: FileManager.default.temporaryDirectory.appending(path: "comicinfo-local-nothing-saved"))
    #expect(try await empty.matches(for: try issue("saga_1.xml")).isEmpty)
  }

  // MARK: Issue

  @Test func testAKeptMetronIssueIsReadAsItsAdapterReadsIt() async throws {
    let found = try await local.issue(for: ComicInfo.Match(id: "metron-31660", heading: "Saga (2012) #1", series: "Saga"))

    #expect(found.series == "Saga")
    #expect(found.number == "1")
    #expect(found.title == "Chapter One")
    #expect(found.year == 2012)
  }

  @Test func testAKeptComicVineIssueIsReadWithItsKeptVolume() async throws {
    let match = ComicInfo.Match(id: "comic_vine-140529", heading: "Futuristic Tales #1", series: "Futuristic Tales")
    let found = try await local.issue(for: match)

    #expect(found.series == "Cory Doctorow's Futuristic Tales of the Here and Now")
    #expect(found.title == "Anda's Game")
    #expect(found.publisher == "IDW Publishing")
    #expect(found.count == 1)
  }

  @Test func testWhatMetronLeavesBlankIsFilledFromTheIssuesItLinksTo() async throws {
    let found = try await local.issue(for: ComicInfo.Match(id: "metron-31660", heading: "Saga (2012) #1", series: "Saga"))

    #expect(found.title == "Chapter One")
    #expect(found.colorist == "Fiona Staples")
  }

  @Test func testAnyLinkedIssuesIDGivesTheSameMergedIssue() async throws {
    let metron = try await local.issue(for: ComicInfo.Match(id: "metron-31660", heading: "Saga (2012) #1", series: "Saga"))
    let linked = try await local.issue(
      for: ComicInfo.Match(id: "grand_comics_database-911609", heading: "Saga #1", series: "Saga"))

    #expect(linked.title == metron.title)
    #expect(linked.publisher == metron.publisher)
    #expect(linked.colorist == metron.colorist)
    #expect(linked.webLinks == metron.webLinks)
  }

  @Test func testAnIssueNeverKeptIsNotSaved() async {
    await #expect(throws: LocalError.notSaved("metron-1")) {
      try await local.issue(for: ComicInfo.Match(id: "metron-1", heading: "Saga (2012) #99", series: "Saga"))
    }
    #expect(LocalError.notSaved("metron-1").localizedDescription == "Nothing is saved for metron-1.")
  }

  @Test func testAMatchIDThatIsNotLocalsIsInvalid() async {
    await #expect(throws: LocalError.invalidIssueID("31660")) {
      try await local.issue(for: ComicInfo.Match(id: "31660", heading: "Saga (2012) #1", series: "Saga"))
    }
    #expect(
      LocalError.invalidIssueID("31660").localizedDescription
        == "“31660” isn’t a ComicInfoLocal ID, such as metron-31660.")
  }

  // MARK: Issue at a URL

  @Test func testTheIssueAtAURLIsTheKeptIssueWhosePageItIs() async throws {
    let comicVinePage = "https://comicvine.gamespot.com/cory-doctorows-futuristic-tales-of-the-here-and-no/4000-140529/"

    #expect(try await local.issue(at: url("https://metron.cloud/issue/saga-2012-1/"))?.title == "Chapter One")
    #expect(try await local.issue(at: url("https://www.comics.org/issue/911609/"))?.series == "Saga")
    #expect(try await local.issue(at: url(comicVinePage))?.title == "Anda's Game")
  }

  @Test func testAMissingTrailingSlashIsIgnored() async throws {
    #expect(try await local.issue(at: url("https://www.comics.org/issue/911609"))?.series == "Saga")
  }

  @Test func testAPageWhoseIssueWasNeverKeptIsNil() async throws {
    #expect(try await local.issue(at: url("https://www.comics.org/issue/1/")) == nil)
  }

  // MARK: Records

  /// A root with a copy of the fixture's `raw/`, removed by the caller.
  private func rootWithRaw() throws -> URL {
    let root = try Fixtures.emptyFolder()
    try FileManager.default.copyItem(at: Fixtures.url("root").appending(path: "raw"), to: root.appending(path: "raw"))
    return root
  }

  @Test func testEachIssuesMergedRecordIsWrittenAsYAMLJSONAndMarkdownUnderSeries() throws {
    let root = try rootWithRaw()
    defer { try? FileManager.default.removeItem(at: root) }

    let written = try Local(root: root).writeRecords()

    #expect(
      written == [
        "series/saga-2012/001.yml",
        "series/saga-2012/001.json",
        "series/saga-2012/001.md",
        "series/cory-doctorows-futuristic-tales-of-the-here-and-now-2007/001.yml",
        "series/cory-doctorows-futuristic-tales-of-the-here-and-now-2007/001.json",
        "series/cory-doctorows-futuristic-tales-of-the-here-and-now-2007/001.md",
      ])
    #expect(written.allSatisfy { FileManager.default.fileExists(atPath: root.appending(path: $0).path) })
    let yaml = try String(contentsOf: root.appending(path: "series/saga-2012/001.yml"), encoding: .utf8)
    #expect((try Yams.load(yaml: yaml) as? [String: Any])?["id"] as? String == "metron-31660")
  }

  @Test func testRecordsWrittenBeforeAreRemovedSoSeriesIsOnlyWhatRawMakesNow() throws {
    let root = try rootWithRaw()
    defer { try? FileManager.default.removeItem(at: root) }
    let stale = root.appending(path: "series/gone-1999/001.yml")
    try FileManager.default.createDirectory(at: stale.deletingLastPathComponent(), withIntermediateDirectories: true)
    try "id: metron-1\n".write(to: stale, atomically: true, encoding: .utf8)

    _ = try Local(root: root).writeRecords()

    #expect(!FileManager.default.fileExists(atPath: stale.path))
  }

  @Test func testRawIsLeftAlone() throws {
    let root = try rootWithRaw()
    defer { try? FileManager.default.removeItem(at: root) }

    _ = try Local(root: root).writeRecords()

    #expect(FileManager.default.fileExists(atPath: root.appending(path: "raw/metron/issue/31660.json").path))
  }

  private func url(_ text: String) throws -> URL {
    try #require(URL(string: text))
  }
}
