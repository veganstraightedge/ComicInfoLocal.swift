import ComicInfo
import Foundation
import Testing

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
}
