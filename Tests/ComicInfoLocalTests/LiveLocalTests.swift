import ComicInfo
import ComicInfoComicVine
import ComicInfoGrandComicsDatabase
import ComicInfoMetron
import Foundation
import Testing

@testable import ComicInfoLocal

/// The API keys the live tests use, from `METRON_TOKEN` and `COMIC_VINE_API_KEY`.
enum LiveKeys {
  static let metron = Local.present(ProcessInfo.processInfo.environment["METRON_TOKEN"])
  static let comicVine = Local.present(ProcessInfo.processInfo.environment["COMIC_VINE_API_KEY"])
  static let both = metron != nil && comicVine != nil
}

/// Keeps what the real APIs answer through each adapter's recorder, then reads it back offline.
///
/// It's skipped unless `METRON_TOKEN` and `COMIC_VINE_API_KEY` are both set. With `COMICINFO_LOCAL_LIVE_ROOT` set, it keeps them there, to read with comicinfo-local too.
@Suite(.enabled(if: LiveKeys.both, "METRON_TOKEN and COMIC_VINE_API_KEY are not both set"))
struct LiveLocalTests {
  private let userAgent = "ComicInfoLocalTests/1.0"

  @Test func testSagaNumberOneKeptFromEachProviderIsOneLinkedMatch() async throws {
    let kept = Local.present(ProcessInfo.processInfo.environment["COMICINFO_LOCAL_LIVE_ROOT"])
    let root = try kept.map { URL(filePath: $0) } ?? Fixtures.emptyFolder()
    defer { if kept == nil { try? FileManager.default.removeItem(at: root) } }
    let local = Local(root: root)

    let metron = Metron(
      token: LiveKeys.metron ?? "", userAgent: userAgent, recorder: local.recorder(for: .metron))
    let comicVine = ComicVine(
      apiKey: LiveKeys.comicVine ?? "", userAgent: userAgent, recorder: local.recorder(for: .comicVine))
    let grandComicsDatabase = GrandComicsDatabase(
      userAgent: userAgent, recorder: local.recorder(for: .grandComicsDatabase))

    let saga = ComicInfo.Issue(number: "1", series: "Saga", year: 2012)
    let metronMatch = try #require(try await metron.matches(for: saga).first)
    let fromMetron = try await metron.issue(for: metronMatch)
    _ = try await comicVine.issue(at: #require(URL(string: "https://comicvine.gamespot.com/saga-1/4000-321297/")))
    _ = try await grandComicsDatabase.issue(at: #require(URL(string: "https://www.comics.org/issue/911609/")))

    let matches = try await local.matches(for: saga)
    let match = try #require(matches.first)
    #expect(matches.count == 1)
    #expect(match.id == "metron-\(metronMatch.id)")
    #expect(match.details?.hasPrefix("Metron, Comic Vine, Grand Comics Database · Cover date ") == true)

    let found = try await local.issue(for: match)
    #expect(found.title == fromMetron.title)
    #expect(found.webLinks.first == fromMetron.webLinks.first)

    let written = try local.writeRecords()
    #expect(written.contains("series/saga-2012/001.yml"))
  }
}
