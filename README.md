# ComicInfoLocal.swift

Looks up comic details kept on disk, for [ComicInfo.swift](https://github.com/veganstraightedge/ComicInfo.swift).

`Local` is a `ComicInfo.MetadataSource` like its siblings [ComicInfoMetron.swift](https://github.com/veganstraightedge/ComicInfoMetron.swift), [ComicInfoComicVine.swift](https://github.com/veganstraightedge/ComicInfoComicVine.swift) and [ComicInfoGrandComicsDatabase.swift](https://github.com/veganstraightedge/ComicInfoGrandComicsDatabase.swift). It keeps what they fetch, and reads it back later with no network. See [Looking Up Details in Online Databases](https://github.com/veganstraightedge/ComicInfo.swift/blob/main/doc/metadata-sources.md).

It's the Swift counterpart of [comicinfo-local](https://github.com/veganstraightedge/comicinfo-local), and keeps the same files, so the two can share one root folder.

## Installation

```swift
dependencies: [
  .package(url: "https://github.com/veganstraightedge/ComicInfoLocal.swift.git", from: "0.1.0")
]
```

## Usage

Hand each adapter a recorder, and everything it fetches is kept:

```swift
import ComicInfo
import ComicInfoComicVine
import ComicInfoGrandComicsDatabase
import ComicInfoLocal
import ComicInfoMetron

let local = Local()

let metron = Metron(token: token, userAgent: "MyApp/1.0", recorder: local.recorder(for: .metron))
let comicVine = ComicVine(apiKey: key, userAgent: "MyApp/1.0", recorder: local.recorder(for: .comicVine))
let gcd = GrandComicsDatabase(userAgent: "MyApp/1.0", recorder: local.recorder(for: .grandComicsDatabase))
```

Later, offline, `local` is a source like the others:

```swift
let matches = try await local.matches(for: issue)    // best first
let found = try await local.issue(for: matches[0])   // after a person picks one
let updated = issue.fillingBlanks(from: found)
```

- `matches(for:)` needs a Series and a Number. It finds every kept issue with that number in a series whose name contains the issue's series, ignoring case and leading zeros, from every provider.
- Metron's issues give their Comic Vine and GCD IDs. When those issues are kept too, they're linked: one match, with Metron's ID, such as `metron-31660`, and details naming every provider, such as "Metron, Grand Comics Database · Cover date 2012-03-01". An issue nothing links to is its own match, with its provider's ID, such as `comic_vine-140529`.
- `issue(for:)` reads each linked issue as its provider's adapter reads it, and merges them: Metron's details, with blanks filled from Comic Vine's, then the GCD's. Any linked issue's ID gives the same merged issue. A Comic Vine issue is read with its kept volume.
- `issue(at:)` reads the kept issue whose page on any linked provider's site is a URL, merged, or is `nil`.
- A match ID that isn't one of `Local`'s throws `LocalError.invalidIssueID`, and one never kept throws `LocalError.notSaved`.

## Where it's kept

The root folder is, in order:

1. `Local(root:)`
2. `COMICINFO_LOCAL_ROOT`
3. `comicinfo-local` in `XDG_DATA_HOME`
4. `~/.local/share/comicinfo-local`

Each response is a JSON file with its `url`, `fetched_at` and `body`, the response as the API answered:

```
raw/metron/issue/31660.json
raw/metron/issue/search/cover_year=2012&number=1&series_name=Saga.json
raw/comic_vine/issue/140529.json
raw/comic_vine/volume/23437.json
raw/grand_comics_database/issue/911609.json
```

A search is named by its parameters, or by their SHA-256 digest when that's too long for a file name. API keys are never kept.

`local.writeRecords()` writes each issue's merged record beside them, as YAML, JSON and Markdown with YAML front matter:

```
series/saga-2012/001.yml
series/saga-2012/001.json
series/saga-2012/001.md
```

The folder is the series made safe for a file name, with the year it began when a provider says. A record has the preferred provider's ID, every linked ID, each provider's page, and each field's merged value with what each provider said:

```yaml
fields:
  colorist:
    value: Fiona Staples
    sources:
      grand_comics_database: Fiona Staples
```

`series/` is made again from `raw/` each time, so what's in it is removed first. Don't edit it by hand.

### Sharing a root with comicinfo-local

The files are at the same paths, and hold the same data, so either can read what the other kept. They aren't byte for byte the same: keys may be in another order, and spacing may differ, so a file rewritten by the other can show a diff.

Folder names follow the stringex gem's `to_url`, as comicinfo-local's do. stringex spells other scripts from its own tables, and this package uses Unicode's Latin-ASCII transliteration, so a series named in, say, Greek or Cyrillic, or with a ¢, may get a different folder.

## Credit

Whatever shows the kept details must credit and link to the provider they came from, as its package says. Each match's details name it.

## Requirements

- Swift 6.4+
- macOS 27+ or iOS 27+

## Development

```sh
script/test     # swift test
script/lint     # swift format lint --strict
script/format   # swift format --in-place
```

The tests read comicinfo-local's own fixtures, copied into `Tests/ComicInfoLocalTests/Fixtures/`, so they check this package reads what the gem keeps. `stringex_slugs.jsonl` is stringex's slug for each of a list of names; `script/record-stringex-slugs` writes it again from a comicinfo-local checkout beside this one.

`LiveLocalTests` also call the real APIs, when `METRON_TOKEN` and `COMIC_VINE_API_KEY` hold an API token and key, and keep what they answer in a new folder, or in `COMICINFO_LOCAL_LIVE_ROOT`. Without both, they're skipped:

```sh
METRON_TOKEN=your-token COMIC_VINE_API_KEY=your-key script/test
```

## License

[MIT](LICENSE.md)
