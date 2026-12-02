import Foundation
import Testing
import Yams

@testable import ComicInfoLocal

struct TreeTests {
  private let tree = Tree.map([
    ("id", .string("metron-31660")),
    ("linked_ids", .list([.string("metron-31660"), .string("grand_comics_database-911609")])),
    ("empty", .list([])),
    ("nothing", .map([])),
    ("url", .null),
    ("year", .int(2012)),
    ("rating", .double(4.5)),
    (
      "tricky",
      .list([
        .string("001"), .string("2012"), .string("true"), .string("null"), .string("a: b"), .string("- dash"),
        .string("Two lines\nof summary"), .string(#"Quote " and \ backslash"#), .string("Café / 漫画"),
        .string(""),
      ])
    ),
  ])

  @Test func testJSONIsPrettyAsRubysPrettyGenerateWritesIt() {
    let json = tree.json
    #expect(json.hasPrefix("{\n  \"id\": \"metron-31660\",\n  \"linked_ids\": [\n    \"metron-31660\",\n"))
    #expect(json.contains("\n  \"empty\": [],\n  \"nothing\": {},\n  \"url\": null,\n  \"year\": 2012,\n"))
    #expect(json.contains(#""Two lines\nof summary""#))
    #expect(json.contains(#""Quote \" and \\ backslash""#))
    #expect(json.contains(#""Café / 漫画""#))
    #expect(json.hasSuffix("\n}\n"))
  }

  @Test func testJSONReadsBackAsTheSameValues() throws {
    let read = try JSONSerialization.jsonObject(with: Data(tree.json.utf8)) as? NSDictionary
    #expect(read?["rating"] as? Double == 4.5)
    #expect(read?["url"] is NSNull)
    #expect((read?["tricky"] as? [String])?.first == "001")
  }

  @Test func testYAMLStartsAsPsychsDoesAndKeepsTheOrder() throws {
    let yaml = try tree.yaml()
    #expect(yaml.hasPrefix("---\nid: metron-31660\nlinked_ids:\n"))
    #expect(yaml.hasSuffix("\n"))
  }

  @Test func testYAMLReadsBackAsTheSameValuesWithTextStayingText() throws {
    let read = try #require(try Yams.load(yaml: tree.yaml()) as? [String: Any])

    #expect(read["id"] as? String == "metron-31660")
    #expect(read["year"] as? Int == 2012)
    #expect(read["rating"] as? Double == 4.5)
    #expect(read["url"] == nil || read["url"] is NSNull)
    #expect(
      read["tricky"] as? [String] == [
        "001", "2012", "true", "null", "a: b", "- dash", "Two lines\nof summary", #"Quote " and \ backslash"#,
        "Café / 漫画", "",
      ])
  }
}
