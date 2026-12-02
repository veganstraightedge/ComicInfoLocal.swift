import CryptoKit
import Foundation
import Testing

@testable import ComicInfoLocal

struct KeyTests {
  @Test func testOneThingIsSavedByItsProviderResourceAndID() {
    let key = Key.item(provider: .metron, resource: "issue", id: "31660")
    #expect(key.path == "metron/issue/31660")
  }

  @Test func testAProviderIsSavedInAFolderNamedAsTheGemNamesIt() {
    #expect(Key.item(provider: .comicVine, resource: "volume", id: "23437").path == "comic_vine/volume/23437")
    #expect(
      Key.item(provider: .grandComicsDatabase, resource: "issue", id: "911609").path
        == "grand_comics_database/issue/911609")
  }

  @Test func testASearchIsNamedByItsParametersSorted() {
    let key = Key.search(
      provider: .metron, resource: "issue", parameters: ["series_name": "Saga", "number": "1", "cover_year": "2012"])

    #expect(key.path == "metron/issue/search/cover_year=2012&number=1&series_name=Saga")
  }

  @Test func testASearchNameEscapesWhatAFileNameCannotHold() {
    let key = Key.search(provider: .comicVine, resource: "volume", parameters: ["filter": "name:Batman/Superman"])

    #expect(key.path == "comic_vine/volume/search/filter=name%3ABatman%2FSuperman")
  }

  @Test func testASearchNameEscapesAsRubysEncodeWWWFormDoes() {
    let key = Key.search(
      provider: .comicVine, resource: "volume", parameters: ["query": "Spider-Man & Friends*_.~ é"])

    #expect(key.path == "comic_vine/volume/search/query=Spider-Man+%26+Friends*_.%7E+%C3%A9")
  }

  @Test func testASearchTooLongForAFileNameIsNamedByItsSHA256Digest() {
    let name = "series_name=" + String(repeating: "X", count: 300)
    let digest = SHA256.hash(data: Data(name.utf8)).map { String(format: "%02x", $0) }.joined()

    let key = Key.search(
      provider: .metron, resource: "issue", parameters: ["series_name": String(repeating: "X", count: 300)])

    #expect(key.path == "metron/issue/search/\(digest)")
  }
}
