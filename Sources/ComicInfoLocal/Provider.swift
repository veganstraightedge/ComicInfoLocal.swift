//
// Provider.swift
// ComicInfoLocal
//

import Foundation

/// A database whose responses are kept, in the order they're preferred when one issue was kept
/// from several.
///
/// Its raw value is its folder under `raw/`, as comicinfo-local names it, so the gem and this
/// package can share one root folder.
public enum Provider: String, CaseIterable, Sendable {
  case metron
  case comicVine = "comic_vine"
  case grandComicsDatabase = "grand_comics_database"

  /// The database's name, for the credit.
  public var name: String {
    switch self {
    case .metron: "Metron"
    case .comicVine: "Comic Vine"
    case .grandComicsDatabase: "Grand Comics Database"
    }
  }
}
