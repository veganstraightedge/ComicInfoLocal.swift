import Foundation
import Testing

@testable import ComicInfoLocal

/// Where each provider's API responses are saved, read from their URLs.
struct ProviderKeyTests {
  private func key(_ provider: Provider, _ url: String) throws -> Key? {
    provider.key(for: try #require(URL(string: url)))
  }

  // MARK: Metron

  @Test func testMetronsIssueIsAnIssueKey() throws {
    #expect(
      try key(.metron, "https://metron.cloud/api/issue/31660/")
        == .item(provider: .metron, resource: "issue", id: "31660"))
  }

  @Test func testMetronsSearchForIssuesIsASearchKey() throws {
    #expect(
      try key(.metron, "https://metron.cloud/api/issue/?cover_year=2012&number=1&series_name=Saga")
        == .search(
          provider: .metron, resource: "issue",
          parameters: ["cover_year": "2012", "number": "1", "series_name": "Saga"]))
  }

  @Test func testMetronsSearchIsReadHoweverItsSpacesAreEscaped() throws {
    let expected = Key.search(
      provider: .metron, resource: "issue", parameters: ["number": "1", "series_name": "Paper Girls"])
    #expect(try key(.metron, "https://metron.cloud/api/issue/?number=1&series_name=Paper%20Girls") == expected)
    #expect(try key(.metron, "https://metron.cloud/api/issue/?number=1&series_name=Paper+Girls") == expected)
  }

  @Test func testMetronsPathIsReadAfterAnyBaseURL() throws {
    #expect(
      try key(.metron, "http://127.0.0.1:9292/issue/31660/")
        == .item(provider: .metron, resource: "issue", id: "31660"))
  }

  @Test func testAnyOtherMetronURLIsNotKept() throws {
    #expect(try key(.metron, "https://metron.cloud/api/series/2290/") == nil)
  }

  // MARK: Comic Vine

  @Test func testComicVinesIssueIsAnIssueKey() throws {
    #expect(
      try key(.comicVine, "https://comicvine.gamespot.com/api/issue/4000-140529/?format=json")
        == .item(provider: .comicVine, resource: "issue", id: "140529"))
  }

  @Test func testComicVinesVolumeIsAVolumeKey() throws {
    #expect(
      try key(.comicVine, "https://comicvine.gamespot.com/api/volume/4050-23437/?field_list=id%2Cname&format=json")
        == .item(provider: .comicVine, resource: "volume", id: "23437"))
  }

  @Test func testComicVinesSearchForVolumesIsAVolumeSearchKey() throws {
    let url = "https://comicvine.gamespot.com/api/search/?field_list=id%2Cname&format=json&query=Saga&resources=volume"
    #expect(
      try key(.comicVine, url)
        == .search(provider: .comicVine, resource: "volume", parameters: ["query": "Saga", "resources": "volume"]))
  }

  @Test func testComicVinesListOfVolumesIsAVolumeSearchKey() throws {
    let url =
      "https://comicvine.gamespot.com/api/volumes/?field_list=id&filter=name%3ASaga&format=json&limit=100"
      + "&sort=start_year%3Adesc"
    #expect(
      try key(.comicVine, url)
        == .search(
          provider: .comicVine, resource: "volume",
          parameters: ["filter": "name:Saga", "limit": "100", "sort": "start_year:desc"]))
  }

  @Test func testComicVinesListOfIssuesIsAnIssueSearchKey() throws {
    let url =
      "https://comicvine.gamespot.com/api/issues/?field_list=id&filter=volume%3A1%7C2%2Cissue_number%3A1&format=json"
    #expect(
      try key(.comicVine, url)
        == .search(provider: .comicVine, resource: "issue", parameters: ["filter": "volume:1|2,issue_number:1"]))
  }

  @Test func testComicVinesURLsAsThisPackagesAdapterAsksAreKeptAsTheGemsAre() throws {
    let url =
      "https://comicvine.gamespot.com/api/issues/?field_list=cover_date,id&filter=volume:1%7C2,issue_number:1"
      + "&format=json"
    #expect(
      try key(.comicVine, url)
        == .search(provider: .comicVine, resource: "issue", parameters: ["filter": "volume:1|2,issue_number:1"]))
  }

  @Test func testAnAPIKeyIsLeftOutOfASearchsName() throws {
    let url = "https://comicvine.gamespot.com/api/search/?api_key=secret&format=json&query=Saga&resources=volume"
    let found = try #require(try key(.comicVine, url))

    #expect(
      found == .search(provider: .comicVine, resource: "volume", parameters: ["query": "Saga", "resources": "volume"]))
    #expect(!found.path.contains("secret"))
  }

  @Test func testComicVinesPathIsReadAfterAnyBaseURL() throws {
    #expect(
      try key(.comicVine, "http://127.0.0.1:9292/api/issue/4000-140529/?format=json")
        == .item(provider: .comicVine, resource: "issue", id: "140529"))
  }

  @Test func testAnyOtherComicVineURLIsNotKept() throws {
    #expect(try key(.comicVine, "https://comicvine.gamespot.com/api/character/4005-1/?format=json") == nil)
  }

  // MARK: Grand Comics Database

  @Test func testTheGCDsIssueIsAnIssueKey() throws {
    #expect(
      try key(.grandComicsDatabase, "https://www.comics.org/api/issue/911609/?format=json")
        == .item(provider: .grandComicsDatabase, resource: "issue", id: "911609"))
  }

  @Test func testTheGCDsSearchForIssuesIsAnIssueSearchKey() throws {
    #expect(
      try key(.grandComicsDatabase, "https://www.comics.org/api/series/name/Saga/issue/1/year/2012/?format=json")
        == .search(
          provider: .grandComicsDatabase, resource: "issue",
          parameters: ["name": "Saga", "number": "1", "year": "2012"]))
  }

  @Test func testTheGCDsEscapedSeriesNameIsRead() throws {
    let url = "https://www.comics.org/api/series/name/Spider-Man%2FDeadpool/issue/1/year/2016/?format=json"
    #expect(
      try key(.grandComicsDatabase, url)
        == .search(
          provider: .grandComicsDatabase, resource: "issue",
          parameters: ["name": "Spider-Man/Deadpool", "number": "1", "year": "2016"]))
  }

  @Test func testTheGCDsPathIsReadAfterAnyBaseURL() throws {
    #expect(
      try key(.grandComicsDatabase, "http://127.0.0.1:9292/api/issue/911609/?format=json")
        == .item(provider: .grandComicsDatabase, resource: "issue", id: "911609"))
  }

  @Test func testAnyOtherGCDURLIsNotKept() throws {
    #expect(try key(.grandComicsDatabase, "https://www.comics.org/api/series/2290/?format=json") == nil)
  }
}
