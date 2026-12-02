import ComicInfo
import Foundation
import Testing

@testable import ComicInfoLocal

struct LinkedIssuesTests {
  private let store = Store(root: Fixtures.url("root"))

  private func linked() throws -> LinkedIssues {
    LinkedIssues(savedIssues: [
      try SavedIssue(provider: .metron, id: "31660", store: store),
      try SavedIssue(provider: .grandComicsDatabase, id: "911609", store: store),
    ])
  }

  @Test func testEveryLinkedIssuesIDIsIncluded() throws {
    let linked = try linked()

    #expect(linked.contains("metron-31660"))
    #expect(linked.contains("grand_comics_database-911609"))
    #expect(!linked.contains("comic_vine-140529"))
  }

  @Test func testTheIssueIsThePreferredProvidersWithItsBlanksFilledFromTheNext() throws {
    let issue = try linked().issue

    #expect(issue.title == "Chapter One")
    #expect(issue.publisher == "Image")
    #expect(issue.colorist == "Fiona Staples")
  }

  @Test func testTheMatchIsThePreferredProvidersCreditingEveryProvider() throws {
    let match = try linked().match

    #expect(match.id == "metron-31660")
    #expect(match.details == "Metron, Grand Comics Database · Cover date 2012-03-01")
  }

  @Test func testTheWebLinksAreEveryLinkedIssuesPage() throws {
    #expect(
      try linked().webLinks == ["https://metron.cloud/issue/saga-2012-1/", "https://www.comics.org/issue/911609/"])
  }
}
