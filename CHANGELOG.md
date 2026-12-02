# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-02

### Added

- **`Local`**, a `ComicInfo.MetadataSource` that keeps what Metron, Comic Vine and the Grand Comics Database answer, and reads it back with no network. It's the Swift counterpart of [comicinfo-local](https://github.com/veganstraightedge/comicinfo-local) 0.1.0, and keeps the same files, so the two can share one root folder. Needs ComicInfo.swift 1.12.0 and the three adapters' 0.3.0.
- **`Local(root:)`**: the folder responses are kept in. Without one, it's `COMICINFO_LOCAL_ROOT`, or else `comicinfo-local` in `XDG_DATA_HOME`, or else in `~/.local/share`.
- **`Local.recorder(for:)`**: a `ComicInfo.ResponseRecorder` keeping what a `Provider` answers under the root, as `raw/<provider>/<resource>/<id>.json` with its `url`, `fetched_at` and `body`. A search is named by its sorted, escaped parameters, or by their SHA-256 digest when that's longer than 200 bytes. A Comic Vine search's name leaves out its API key, format and field list.
- **`Local.matches(for:)`**: each kept issue with the issue's number in a series whose name contains its series, ignoring case and leading zeros, ranked by `ranked(for:)`. Issues Metron links to kept Comic Vine and GCD issues, by its `cv_id` and `gcd_id`, are one match, with Metron's ID, such as `metron-31660`, and its details credit every provider. A match is headed with the year its series began, such as "Saga (2012) #1".
- **`Local.issue(for:)`**: a kept issue, read as its provider's adapter reads it, merged with the issues it's linked to: Metron's, with blanks filled from Comic Vine's, then the GCD's. A Comic Vine issue is read with its kept volume.
- **`Local.issue(at:)`**: the kept issue whose page on any linked provider's site is the URL, merged, or `nil`.
- **`Local.writeRecords()`**: writes each kept issue's merged record under `series/` as YAML, JSON and Markdown, such as `series/saga-2012/001.yml`, made again from `raw/` each time, and returns their paths. A record has the preferred provider's ID, every linked ID, each provider's name and page, and each filled field's merged value with what each provider said. Folders are named as the stringex gem's `to_url` names them.
- **`Local.missingDetails(for:)`**, **`name`** and **`homeURL`**.
- **`Provider`**: Metron, Comic Vine and the Grand Comics Database, in the order they're preferred, with each one's folder name and name for the credit.
- **`LocalError`**: a match ID that isn't a provider and its ID, or an issue that was never kept.
