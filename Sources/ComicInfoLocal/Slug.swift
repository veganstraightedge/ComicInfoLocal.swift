//
// Slug.swift
// ComicInfoLocal
//

import Foundation

/// Text made safe for a file or folder name as comicinfo-local makes it, with the stringex gem's
/// `to_url`: lowercase words joined by hyphens, with symbols spelled out, such as
/// "spider-man-slash-deadpool" for "Spider-Man/Deadpool".
///
/// It follows stringex's rules in stringex's order, so the gem and this package name a series' folder
/// alike. stringex spells out other scripts from its own tables; this uses Unicode's Latin-ASCII
/// transliteration, so a name in, say, Greek or Cyrillic may be spelled differently.
enum Slug {
  /// `text` as a slug.
  static func make(_ text: String) -> String {
    var slug = removingFormatting(text)
    slug = replacing(#"\s+"#, in: slug, with: "-")
    slug = collapsed(slug, "-")
    return slug.lowercased()
  }

  /// stringex's `remove_formatting`: each step, then the text's spaces collapsed.
  private static func removingFormatting(_ text: String) -> String {
    var text = convert(text, strippingHTMLTags)
    text = replacing(#"\s+"#, in: text, with: " ")
    text = convert(text, smartPunctuation)
    text = convert(text, accentedHTMLEntities)
    text = convert(text, vulgarFractions)
    text = convert(text) { replacing(#"[\p{Cc}]"#, in: $0, with: "") }
    text = convert(text, miscellaneousHTMLEntities)
    text = convert(text, miscellaneousCharacters)
    text = ascii(text)
    text = convert(text, miscellaneousCharacters)
    return collapsed(text, " ")
  }

  // MARK: Conversions

  /// One of stringex's conversions, after which the text is trimmed, keeping the whitespace it began
  /// and ended with.
  private static func convert(_ text: String, _ conversion: (String) -> String) -> String {
    let starting = text.prefix { $0.isWhitespace }
    let ending = String(text.reversed().prefix { $0.isWhitespace }.reversed())
    let converted = conversion(text).trimmingCharacters(in: .whitespacesAndNewlines)
    return starting.isEmpty && ending.isEmpty ? converted : "\(starting)\(converted)\(ending)"
  }

  private static func strippingHTMLTags(_ text: String) -> String {
    let name = #"[\w:-]+"#
    let value = #"([A-Za-z0-9]+|('[^']*?'|"[^"]*?"))"#
    let attribute = "(\(name)(\\s*=\\s*\(value))?)"
    let tag = "<[!/?\\[]?(\(name)|--)(\\s+(\(attribute)(\\s+\(attribute))*))?\\s*([!/?\\]]+|--)?>"
    return replacing(tag, in: text, with: "")
  }

  /// Curly quotes as straight ones, and an ellipsis character as three dots.
  ///
  /// stringex's quote patterns also match Ò, Ó and Õ, which it meant as the bytes of other quote
  /// marks, so those are quotes here too.
  private static func smartPunctuation(_ text: String) -> String {
    var text = replacing("(“|”|\u{93}|\u{94}|Ò|Ó)", in: text, with: "\"")
    text = replacing("(‘|’|\u{91}|\u{92}|Õ)", in: text, with: "'")
    return replacing("…", in: text, with: "...")
  }

  private static func accentedHTMLEntities(_ text: String) -> String {
    replacing("&([A-Za-z])(grave|acute|circ|tilde|uml|ring|cedil|slash);", in: text, with: "$1")
  }

  private static let fractions: KeyValuePairs = [
    "(&#189;|&frac12;|½)": "half",
    "(&#8531;|⅓)": "one third",
    "(&#8532;|⅔)": "two thirds",
    "(&#188;|&frac14;|¼)": "one fourth",
    "(&#190;|&frac34;|¾)": "three fourths",
    "(&#8533;|⅕)": "one fifth",
    "(&#8534;|⅖)": "two fifths",
    "(&#8535;|⅗)": "three fifths",
    "(&#8536;|⅘)": "four fifths",
    "(&#8537;|⅙)": "one sixth",
    "(&#8538;|⅚)": "five sixths",
    "(&#8539;|⅛)": "one eighth",
    "(&#8540;|⅜)": "three eighths",
    "(&#8541;|⅝)": "five eighths",
    "(&#8542;|⅞)": "seven eighths",
  ]

  private static func vulgarFractions(_ text: String) -> String {
    fractions.reduce(text) { text, fraction in replacing(fraction.key, in: text, with: fraction.value) }
  }

  private static let htmlEntities: KeyValuePairs = [
    "&(#38|amp);": "and",
    "&(#162|cent);": " cents",
    "&(#169|copy);": "(c)",
    "&(#176|deg);": " degrees ",
    "&(#247|divide);": " divided by ",
    "&(#34|#822[012]|quot|ldquo|rdquo|dbquo);": "\"",
    "&(#8230|hellip);": "...",
    "&(#8211|ndash);": "-",
    "&(#8212|mdash);": "--",
    "&(#188|frac14);": "one fourth",
    "&(#189|frac12);": "half",
    "&(#190|frac34);": "three fourths",
    "&(#62|gt);": ">",
    "&(#60|lt);": "<",
    "&(#160|nbsp);": " ",
    "&(#163|pound);": " pounds ",
    "&(#174|reg);": "(r)",
    "&(#39|#821[678]|apos|lsquo|rsquo|sbquo);": "'",
    "&(#215|times);": "x",
    "&(#8482|trade);": "(tm)",
    "&(#165|yen);": " yen ",
  ]

  private static func miscellaneousHTMLEntities(_ text: String) -> String {
    var text = htmlEntities.reduce(text) { text, entity in replacing(entity.key, in: text, with: entity.value) }
    text = squeezed(text, " ")
    return replacing("&[^;]+;", in: text, with: "")
  }

  /// Currencies, ellipses, abbreviations, symbols and apostrophes spelled out or left out, then other
  /// punctuation made spaces.
  private static func miscellaneousCharacters(_ text: String) -> String {
    var text = replacing(#"(\d+),(\d+)"#, in: text, with: "$1$2")
    text = replacing(#"\s*\.{3,}\s*"#, in: text, with: " dot dot dot ")
    text = currencies(text)
    text = abbreviations(text)
    text = characters.reduce(text) { text, character in
      let replacement = character.value == "$1 dot $2" ? character.value : " \(character.value) "
      return replacing(character.key, in: text, with: replacement)
    }
    text = replacing(#"(^|[[:alpha:]])'|`([[:alpha:]]|$)"#, in: text, with: "$1$2")
    return replacing(#"[\.,:;(){}\[\]\?!\^'ʼ"`~_\|<>]"#, in: text, with: " ")
  }

  private static let currencySymbols: KeyValuePairs = [
    "generic": "¤", "dollars": #"\$"#, "euros": "€", "pounds": "£", "yen": "¥", "reais": #"R\$"#,
  ]

  private static func currencies(_ text: String) -> String {
    let all = currencySymbols.map(\.value).joined(separator: "|")
    guard text.range(of: all, options: .regularExpression) != nil else { return text }

    // stringex has no words for reais, so they're left out.
    let complex: KeyValuePairs = [
      #"\$"#: "$1 dollars $2 cents", "€": "$1 euros $2 cents", "£": "$1 pounds $2 pence", #"R\$"#: "",
    ]
    var text = complex.reduce(text) { text, currency in
      replacing(#"(?:\s|^)"# + currency.key + #"(\d+)\.(\d+)(?:\s|$)"#, in: text, with: " \(currency.value) ")
    }
    let simple: KeyValuePairs = [
      "¤": "$1 dollars", #"\$"#: "$1 dollars", "€": "$1 euros", "£": "$1 pounds", "¥": "$1 yen", #"R\$"#: "",
    ]
    text = simple.reduce(text) { text, currency in
      replacing(#"(?:\s|^)"# + currency.key + #"(\d*)(?:\s|$)"#, in: text, with: " \(currency.value) ")
    }
    return text
  }

  /// Initials such as "A.B.C." run together, as "ABC".
  private static func abbreviations(_ text: String) -> String {
    let pattern = #"(\s|\(|^)([[:alpha:]](\.[[:alpha:]])+(\.?)[[:alpha:]]*(\s|\)|$))"#
    let expression = try! NSRegularExpression(pattern: pattern)
    var result = text
    for match in expression.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
      let range = Range(match.range, in: text)!
      result.replaceSubrange(range, with: text[range].replacingOccurrences(of: ".", with: ""))
    }
    return result
  }

  private static let characters: KeyValuePairs = [
    #"\s*&\s*"#: "and",
    #"\s*@\s*"#: "at",
    #"\s*°\s*"#: "degrees",
    #"\s*÷\s*"#: "divided by",
    #"(\S|^)\.(\S)"#: "$1 dot $2",
    #"\s*\.{3,}\s*"#: "dot dot dot",
    #"\s*=\s*"#: "equals",
    #"\s*#"#: "number",
    #"\s*%\s*"#: "percent",
    #"\s*\+\s*"#: "plus",
    #"\s*(\\|/|／)\s*"#: "slash",
    #"\s*\*\s*"#: "star",
  ]

  /// The text in ASCII: other letters spelled with Latin ones, such as "Æ" as "AE".
  private static func ascii(_ text: String) -> String {
    let latin = text.applyingTransform(StringTransform("Any-Latin; Latin-ASCII"), reverse: false) ?? text
    return String(String.UnicodeScalarView(latin.unicodeScalars.filter(\.isASCII)))
  }

  // MARK: Text

  /// `text` without `character` at its start or end, and with each run of it made one.
  private static func collapsed(_ text: String, _ character: Character) -> String {
    let trimmed = text.drop { $0 == character }.reversed().drop { $0 == character }.reversed()
    return squeezed(String(trimmed), character)
  }

  private static func squeezed(_ text: String, _ character: Character) -> String {
    var result = ""
    for next in text where !(next == character && result.last == character) {
      result.append(next)
    }
    return result
  }

  /// `text` with every match of the regular expression `pattern` replaced by `template`, in which
  /// `$1` is the first group.
  private static func replacing(_ pattern: String, in text: String, with template: String) -> String {
    let expression = try! NSRegularExpression(pattern: pattern)
    return expression.stringByReplacingMatches(
      in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
  }
}
