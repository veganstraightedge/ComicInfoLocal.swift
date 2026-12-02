//
// Key.swift
// ComicInfoLocal
//

import CryptoKit
import Foundation

/// Where one kept response is saved under `raw/`: one thing, such as Metron's issue 31660, or one
/// search, such as Metron's issues numbered 1 in Saga.
enum Key: Hashable, Sendable {
  case item(provider: Provider, resource: String, id: String)
  case search(provider: Provider, resource: String, parameters: [String: String])

  /// The longest name a search's file gets before it's named by a digest instead.
  ///
  /// Most file systems allow 255 bytes, and ".json" needs 5 of them.
  static let longestSearchName = 200

  /// The characters Ruby's `URI.encode_www_form` leaves as they are; the rest are percent-escaped,
  /// and a space is a "+".
  private static let unescaped = CharacterSet(
    charactersIn: "*-._0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz")

  /// The saved file's path under `raw/`, without its extension, such as "metron/issue/31660" or
  /// "metron/issue/search/number=1&series_name=Saga".
  var path: String {
    switch self {
    case .item(let provider, let resource, let id):
      "\(provider.rawValue)/\(resource)/\(id)"
    case .search(let provider, let resource, let parameters):
      "\(provider.rawValue)/\(resource)/search/\(Self.name(parameters))"
    }
  }

  /// A search's parameters sorted and escaped, or their SHA-256 digest when that's too long for a
  /// file name.
  private static func name(_ parameters: [String: String]) -> String {
    let readable = parameters.sorted { $0.key < $1.key }
      .map { "\(escaped($0.key))=\(escaped($0.value))" }
      .joined(separator: "&")
    guard readable.utf8.count > longestSearchName else { return readable }
    return SHA256.hash(data: Data(readable.utf8)).map { String(format: "%02x", $0) }.joined()
  }

  /// `text` escaped as one part of a form: a space is "+", and what isn't a letter, digit or one
  /// of `*-._` is percent-escaped.
  private static func escaped(_ text: String) -> String {
    text.split(separator: " ", omittingEmptySubsequences: false)
      .map { $0.addingPercentEncoding(withAllowedCharacters: unescaped)! }
      .joined(separator: "+")
  }
}
