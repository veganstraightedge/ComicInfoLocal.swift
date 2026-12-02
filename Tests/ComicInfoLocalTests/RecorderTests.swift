import Foundation
import Testing

@testable import ComicInfoLocal

struct RecorderTests {
  /// JSON as Foundation reads it, to compare without regard to key order or spacing.
  private func json(_ data: Data?) throws -> NSDictionary {
    let data = try #require(data)
    return try #require(try JSONSerialization.jsonObject(with: data) as? NSDictionary)
  }

  private func record(_ provider: Provider, _ url: String, _ body: String, in root: URL) throws {
    let url = try #require(URL(string: url))
    try Recorder(provider: provider, store: Store(root: root)).record(url: url, body: Data(body.utf8))
  }

  @Test func testAResponseIsSavedWithItsURLAndWhenItWasFetched() throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }

    try record(.metron, "https://metron.cloud/api/issue/31660/", #"{"id":31660}"#, in: root)

    let saved = try #require(try Store(root: root).read(.item(provider: .metron, resource: "issue", id: "31660")))
    #expect(try json(saved.body) == ["id": 31660])
    #expect(saved.url == "https://metron.cloud/api/issue/31660/")
    #expect(abs(saved.fetchedAt.timeIntervalSinceNow) < 60)
  }

  @Test func testASearchIsSaved() throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }

    try record(.metron, "https://metron.cloud/api/issue/?number=1&series_name=Saga", #"{"results":[]}"#, in: root)

    let key = Key.search(provider: .metron, resource: "issue", parameters: ["number": "1", "series_name": "Saga"])
    #expect(try json(Store(root: root).read(key)?.body) == ["results": []])
  }

  @Test func testNothingIsSavedForAURLThatIsNotKept() throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }

    try record(.metron, "https://metron.cloud/api/series/2290/", #"{"id":2290}"#, in: root)

    #expect(try FileManager.default.subpathsOfDirectory(atPath: root.path).isEmpty)
  }

  @Test func testWhatComicVineAnswersIsSaved() throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }

    try record(
      .comicVine, "https://comicvine.gamespot.com/api/issue/4000-140529/?format=json", #"{"status_code":1}"#, in: root)

    let key = Key.item(provider: .comicVine, resource: "issue", id: "140529")
    #expect(try json(Store(root: root).read(key)?.body) == ["status_code": 1])
  }

  @Test func testWhatTheGCDAnswersIsSaved() throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }

    try record(.grandComicsDatabase, "https://www.comics.org/api/issue/911609/?format=json", #"{"number":"1"}"#, in: root)

    let key = Key.item(provider: .grandComicsDatabase, resource: "issue", id: "911609")
    #expect(try json(Store(root: root).read(key)?.body) == ["number": "1"])
  }
}
