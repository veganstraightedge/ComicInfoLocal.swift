//
// JSON.swift
// ComicInfoLocal
//

import Foundation

/// A kept response's JSON, for reading the few fields the adapters don't map, such as Metron's
/// `cv_id`.
struct JSON {
  private let value: Any?

  init(_ data: Data) throws {
    value = try JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)
  }

  private init(value: Any?) {
    self.value = value
  }

  /// The value at `keys`, one object inside another, or a JSON holding nothing when any is missing.
  subscript(_ keys: String...) -> JSON {
    keys.reduce(self) { json, key in JSON(value: (json.value as? [String: Any])?[key]) }
  }

  /// The value as a whole number, or `nil` when it isn't one.
  var int: Int? {
    guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() else { return nil }
    return number.intValue
  }

  /// The value as text, or `nil` when it isn't text.
  var string: String? { value as? String }
}
