//
// Tree.swift
// ComicInfoLocal
//

import Foundation
import Yams

/// Values to write as JSON or YAML, with each object's keys kept in order, as comicinfo-local's
/// records have them, so a written file reads top down.
indirect enum Tree: Equatable {
  case string(String)
  case int(Int)
  case double(Double)
  case null
  case list([Tree])
  case map([(String, Tree)])

  static func == (left: Tree, right: Tree) -> Bool {
    switch (left, right) {
    case (.string(let left), .string(let right)): left == right
    case (.int(let left), .int(let right)): left == right
    case (.double(let left), .double(let right)): left == right
    case (.null, .null): true
    case (.list(let left), .list(let right)): left == right
    case (.map(let left), .map(let right)): left.map(\.0) == right.map(\.0) && left.map(\.1) == right.map(\.1)
    default: false
    }
  }

  // MARK: JSON

  /// The values as pretty JSON, laid out as Ruby's `JSON.pretty_generate` lays it out, and a newline.
  var json: String { json(indent: "") + "\n" }

  private func json(indent: String) -> String {
    let inner = indent + "  "
    switch self {
    case .string(let text): return Self.quoted(text)
    case .int(let number): return String(number)
    case .double(let number): return String(number)
    case .null: return "null"
    case .list(let items):
      guard !items.isEmpty else { return "[]" }
      let lines = items.map { inner + $0.json(indent: inner) }
      return "[\n" + lines.joined(separator: ",\n") + "\n\(indent)]"
    case .map(let pairs):
      guard !pairs.isEmpty else { return "{}" }
      let lines = pairs.map { key, value in "\(inner)\(Self.quoted(key)): \(value.json(indent: inner))" }
      return "{\n" + lines.joined(separator: ",\n") + "\n\(indent)}"
    }
  }

  /// `text` as a JSON string: quotes, backslashes and control characters escaped, and the rest as
  /// it is.
  private static func quoted(_ text: String) -> String {
    var escaped = "\""
    for scalar in text.unicodeScalars {
      switch scalar {
      case "\"": escaped += "\\\""
      case "\\": escaped += "\\\\"
      case "\n": escaped += "\\n"
      case "\r": escaped += "\\r"
      case "\t": escaped += "\\t"
      case "\u{08}": escaped += "\\b"
      case "\u{0C}": escaped += "\\f"
      case let control where control.value < 0x20: escaped += String(format: "\\u%04x", control.value)
      default: escaped.unicodeScalars.append(scalar)
      }
    }
    return escaped + "\""
  }

  // MARK: YAML

  /// The values as a YAML document, which starts with a `---` line as Ruby's Psych starts one.
  func yaml() throws -> String {
    try Yams.serialize(node: node, allowUnicode: true, explicitStart: true)
  }

  /// The values as a YAML node; text that would read as another type, such as "001", is quoted.
  private var node: Node {
    switch self {
    case .string(let text): (try? text.represented()) ?? Node(text, Tag(.str), .doubleQuoted)
    case .int(let number): Node(String(number), Tag(.int))
    case .double(let number): Node(String(number), Tag(.float))
    case .null: Node("null", Tag(.null))
    case .list(let items): Node.sequence(Node.Sequence(items.map(\.node)))
    case .map(let pairs): Node.mapping(Node.Mapping(pairs.map { (Node($0.0), $0.1.node) }))
    }
  }
}
