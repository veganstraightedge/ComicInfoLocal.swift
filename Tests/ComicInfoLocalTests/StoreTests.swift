import Foundation
import Testing

@testable import ComicInfoLocal

struct StoreTests {
  private let store = Store(root: Fixtures.url("root"))

  /// 2026-12-01 at `hour`:00 UTC.
  private func december1st(hour: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: hour))!
  }

  /// JSON as Foundation reads it, to compare without regard to key order or spacing.
  private func json(_ data: Data) throws -> NSDictionary {
    try #require(try JSONSerialization.jsonObject(with: data) as? NSDictionary)
  }

  @Test func testASavedResponseIsRead() throws {
    let response = try #require(try store.read(.item(provider: .metron, resource: "issue", id: "31660")))

    #expect(response.url == "https://metron.cloud/api/issue/31660/")
    #expect(response.fetchedAt == december1st(hour: 17))
    let series = try json(response.body)["series"] as? NSDictionary
    #expect(series?["name"] as? String == "Saga")
  }

  @Test func testNothingSavedIsReadAsNil() throws {
    #expect(try store.read(.item(provider: .metron, resource: "issue", id: "1")) == nil)
  }

  @Test func testTheIDsAreEachResponseSavedForAProvidersResourceSearchesLeftOut() throws {
    #expect(try store.ids(provider: .metron, resource: "issue") == ["31660"])
  }

  @Test func testTheIDsAreNothingWhenNoneIsSaved() throws {
    #expect(try store.ids(provider: .metron, resource: "series").isEmpty)
  }

  @Test func testAWrittenResponseIsReadLater() throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }
    let store = Store(root: root)
    let key = Key.item(provider: .comicVine, resource: "volume", id: "4050")
    let written = Response(
      body: Data(#"{"id":4050,"name":"X-23"}"#.utf8), fetchedAt: december1st(hour: 18),
      url: "https://comicvine.gamespot.com/api/volume/4050-4050/")

    try store.write(written, at: key)

    let read = try #require(try store.read(key))
    #expect(read.url == written.url)
    #expect(read.fetchedAt == written.fetchedAt)
    #expect(try json(read.body) == json(written.body))
  }

  @Test func testAResponseIsWrittenAsJSONInRawProviderResourceID() throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }
    let written = Response(
      body: Data(#"{"id":4050}"#.utf8), fetchedAt: december1st(hour: 18),
      url: "https://comicvine.gamespot.com/api/volume/4050-4050/")

    try Store(root: root).write(written, at: .item(provider: .comicVine, resource: "volume", id: "4050"))

    let saved = try Data(contentsOf: root.appending(path: "raw/comic_vine/volume/4050.json"))
    let expected: NSDictionary = [
      "body": ["id": 4050],
      "fetched_at": "2026-12-01T18:00:00Z",
      "url": "https://comicvine.gamespot.com/api/volume/4050-4050/",
    ]
    #expect(try json(saved) == expected)
  }

  @Test func testAWrittenResponseReplacesWhatWasSavedBefore() throws {
    let root = try Fixtures.emptyFolder()
    defer { try? FileManager.default.removeItem(at: root) }
    let store = Store(root: root)
    let key = Key.item(provider: .metron, resource: "issue", id: "1")
    let url = "https://metron.cloud/api/issue/1/"

    try store.write(Response(body: Data(#"{"id":1}"#.utf8), fetchedAt: december1st(hour: 1), url: url), at: key)
    try store.write(Response(body: Data(#"{"id":2}"#.utf8), fetchedAt: december1st(hour: 2), url: url), at: key)

    let read = try #require(try store.read(key))
    #expect(read.fetchedAt == december1st(hour: 2))
    #expect(try json(read.body) == ["id": 2])
  }
}
