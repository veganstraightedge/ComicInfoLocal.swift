import Foundation
import Testing

@testable import ComicInfoLocal

/// Each name in `Fixtures/stringex_slugs.jsonl`, with the slug the stringex gem's `to_url` makes of
/// it, which comicinfo-local names folders with. `script/record-stringex-slugs` writes it.
private let stringexSlugs: [(name: String, slug: String)] = {
  let lines = try! String(contentsOf: Fixtures.url("stringex_slugs.jsonl"), encoding: .utf8)
  return lines.split(separator: "\n").map { line in
    let pair = try! JSONSerialization.jsonObject(with: Data(line.utf8)) as! [String]
    return (pair[0], pair[1])
  }
}()

/// Names stringex spells from its own transliteration tables, which Unicode's Latin-ASCII
/// transliteration spells differently.
private let spelledDifferently: Set = ["Tom & Jerry 50¢", "Ελληνικά", "Русский"]

struct SlugTests {
  @Test(arguments: stringexSlugs.filter { !spelledDifferently.contains($0.name) }.map(\.name))
  func testASlugIsWhatStringexMakes(name: String) {
    let expected = stringexSlugs.first { $0.name == name }!.slug
    #expect(Slug.make(name) == expected)
  }

  @Test func testSomeScriptsAreSpelledDifferentlyFromStringex() {
    let differing = stringexSlugs.filter { spelledDifferently.contains($0.name) }
    #expect(differing.count == spelledDifferently.count)
    for (name, slug) in differing {
      #expect(Slug.make(name) != slug, "\(name): \(Slug.make(name))")
    }
  }
}
