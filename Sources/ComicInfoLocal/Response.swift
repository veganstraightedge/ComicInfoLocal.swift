//
// Response.swift
// ComicInfoLocal
//

import Foundation

/// One kept response: where it came from, when, and what it said.
struct Response: Sendable {
  /// The response's JSON, as the database sent it.
  let body: Data
  let fetchedAt: Date
  let url: String
}
