import ComicInfo
import Foundation
import Testing

@testable import ComicInfoLocal

struct SavedIssueTests {
  private let store = Store(root: Fixtures.url("root"))

  @Test func testAKeptMetronIssueIsReadAsItsAdapterReadsIt() throws {
    let saved = try SavedIssue(provider: .metron, id: "31660", store: store)

    #expect(saved.localID == "metron-31660")
    #expect(saved.issue.series == "Saga")
    #expect(saved.issue.title == "Chapter One")
    #expect(saved.issue.year == 2012)
  }

  @Test func testAKeptComicVineIssueIsReadWithItsKeptVolume() throws {
    let saved = try SavedIssue(provider: .comicVine, id: "140529", store: store)

    #expect(saved.issue.series == "Cory Doctorow's Futuristic Tales of the Here and Now")
    #expect(saved.issue.publisher == "IDW Publishing")
    #expect(saved.issue.count == 1)
  }

  @Test func testAnIssueNeverKeptIsNotSaved() {
    #expect(throws: LocalError.notSaved("metron-1")) {
      try SavedIssue(provider: .metron, id: "1", store: store)
    }
  }

  // MARK: Match

  @Test func testAMatchIsHeadedWithTheYearTheSeriesBegan() throws {
    let match = try SavedIssue(provider: .metron, id: "31660", store: store).match

    #expect(match.id == "metron-31660")
    #expect(match.heading == "Saga (2012) #1")
    #expect(match.series == "Saga")
    #expect(match.number == "1")
    #expect(match.title == "Chapter One")
    #expect(match.coverDate == "2012-03-01")
    #expect(match.siteURL?.absoluteString == "https://metron.cloud/issue/saga-2012-1/")
  }

  @Test func testAMatchIsHeadedWithNoYearWhenTheProviderDoesNotSayWhenTheSeriesBegan() throws {
    let saved = try SavedIssue(
      provider: .grandComicsDatabase, id: "1", store: Store(root: Fixtures.url("root_without_years")))

    #expect(saved.issue.year == 2012)
    #expect(saved.match.heading == "Saga #1")
  }

  // MARK: Series start year

  @Test func testTheSeriesStartYearIsTheYearMetronSaysTheSeriesBegan() throws {
    #expect(try SavedIssue(provider: .metron, id: "31660", store: store).seriesStartYear == 2012)
  }

  @Test func testTheSeriesStartYearIsTheStartYearOfTheKeptComicVineVolume() throws {
    #expect(try SavedIssue(provider: .comicVine, id: "140529", store: store).seriesStartYear == 2007)
  }

  @Test func testTheSeriesStartYearIsTheYearInTheGCDsSeriesName() throws {
    #expect(try SavedIssue(provider: .grandComicsDatabase, id: "911609", store: store).seriesStartYear == 2012)
  }

  // MARK: Cover date

  @Test func testTheCoverDateIsAsTheProviderWritesIt() throws {
    #expect(try SavedIssue(provider: .metron, id: "31660", store: store).coverDate == "2012-03-01")
    #expect(try SavedIssue(provider: .comicVine, id: "140529", store: store).coverDate == "2007-10-01")
  }

  @Test func testTheGCDsCoverDateLeavesOutItsUnknownParts() throws {
    #expect(try SavedIssue(provider: .grandComicsDatabase, id: "911609", store: store).coverDate == "2012-03")
  }

  // MARK: Links

  @Test func testMetronLinksItsIssueToComicVinesAndTheGCDs() throws {
    let saved = try SavedIssue(provider: .metron, id: "31660", store: store)
    #expect(saved.linkedIDs == ["comic_vine-321297", "grand_comics_database-911609"])
  }

  @Test func testOnlyMetronLinks() throws {
    #expect(try SavedIssue(provider: .grandComicsDatabase, id: "911609", store: store).linkedIDs.isEmpty)
    #expect(try SavedIssue(provider: .comicVine, id: "140529", store: store).linkedIDs.isEmpty)
  }
}
