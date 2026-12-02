//
// LocalError.swift
// ComicInfoLocal
//

import Foundation

/// Why a lookup on disk failed.
public enum LocalError: Error, Equatable, LocalizedError {
  /// A match's ID isn't a provider and its ID, such as `metron-31660`, so it can't have come from
  /// `Local`.
  case invalidIssueID(String)
  /// No response is kept for the issue.
  case notSaved(String)

  public var errorDescription: String? {
    switch self {
    case .invalidIssueID(let id): "“\(id)” isn’t a ComicInfoLocal ID, such as metron-31660."
    case .notSaved(let id): "Nothing is saved for \(id)."
    }
  }
}
