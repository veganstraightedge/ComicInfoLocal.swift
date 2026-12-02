import Foundation

/// The files and folders in `Fixtures/`, copied from comicinfo-local's `spec/fixtures/`, so both
/// read the same saved responses.
enum Fixtures {
  /// The fixture `name`, such as "root" or "saga_1.xml".
  static func url(_ name: String) -> URL {
    Bundle.module.url(forResource: name, withExtension: nil, subdirectory: "Fixtures")!
  }

  /// A new, empty folder for a test to write in, removed by `remove`.
  static func emptyFolder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: "ComicInfoLocalTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
  }
}
