// SPDX-License-Identifier: GPL-3.0-or-later
// Simplified Chinese (zh-Hans) for the app's own chrome. The English source
// is the lookup key in zh-Hans.lproj/Localizable.strings, which xtool copies
// to the app root. A device whose language is zh-Hans shows the translation;
// any other language, or a key with no row, keeps the English source.
// Game names, store catalogues and typed text are not translated: a miss
// returns the string unchanged.

import Foundation

enum L10n {
    private static let missing = "\u{0}"
    private static let zh = Locale(identifier: "zh_Hans_CN")

    /// The English UI string, or its zh-Hans translation.
    static func s(_ english: String) -> String {
        guard !english.isEmpty else { return english }
        if let hit = lookup(english) { return hit }
        if let built = compose(english) { return built }
        return english
    }

    /// `english` is a format key (`%lld`, `%@`). Without a translation the
    /// English format is filled in, so the text matches the source.
    static func format(_ english: String, _ args: CVarArg...) -> String {
        let template = lookup(english) ?? english
        if template == english {
            return String(format: english, arguments: args)
        }
        return String(format: template, locale: zh, arguments: args)
    }

    /// Fill a zh-Hans format. `String(format:locale:arguments:)` is the
    /// overlay that takes the argument array; the variadic form is not used.
    private static func fill(_ template: String, _ args: CVarArg...) -> String {
        String(format: template, locale: zh, arguments: args)
    }

    private static func lookup(_ key: String) -> String? {
        let value = Bundle.main.localizedString(forKey: key, value: missing, table: "Localizable")
        return value == missing ? nil : value
    }

    /// Whole-string shapes whose numbers or names vary, then a " · " split
    /// so "Default · 720p" and "Playing · 42 min" translate each part.
    private static func compose(_ english: String) -> String? {
        if let g = groups(#"^(\d+) min$"#, english), let t = lookup("%lld min") {
            return fill(t, Int64(g[0]) ?? 0)
        }
        if let g = groups(#"^(\d+) h$"#, english), let t = lookup("%lld h") {
            return fill(t, Int64(g[0]) ?? 0)
        }
        if let g = groups(#"^(\d+) h (\d+) min$"#, english), let t = lookup("%lld h %lld min") {
            return fill(t, Int64(g[0]) ?? 0, Int64(g[1]) ?? 0)
        }
        if let g = groups(#"^(\d+) of (\d+) done$"#, english), let t = lookup("%lld of %lld done") {
            return fill(t, Int64(g[0]) ?? 0, Int64(g[1]) ?? 0)
        }
        if let g = groups(#"^(\d+) fps$"#, english), let t = lookup("%lld fps") {
            return fill(t, Int64(g[0]) ?? 0)
        }
        if let g = groups(#"^Gives up in (\d+) s$"#, english), let t = lookup("Gives up in %lld s") {
            return fill(t, Int64(g[0]) ?? 0)
        }
        if let g = groups(#"^Starting the game… (\d+) s$"#, english), let t = lookup("Starting the game… %lld s") {
            return fill(t, Int64(g[0]) ?? 0)
        }
        if let g = groups(#"^Installing dependencies \((\d+) of (\d+)\)…$"#, english),
           let t = lookup("Installing dependencies (%lld of %lld)…") {
            return fill(t, Int64(g[0]) ?? 0, Int64(g[1]) ?? 0)
        }
        if let g = groups(#"^Installing dependencies \((\d+) of (\d+)\)… (\d+) s$"#, english),
           let t = lookup("Installing dependencies (%lld of %lld)… %lld s") {
            return fill(t, Int64(g[0]) ?? 0, Int64(g[1]) ?? 0, Int64(g[2]) ?? 0)
        }
        if let g = groups(#"^(\d+) more in the queue$"#, english), let t = lookup("%lld more in the queue") {
            return fill(t, Int64(g[0]) ?? 0)
        }
        if let g = groups(#"^It exited with code (0x[0-9A-Fa-f]+)\.$"#, english), let t = lookup("It exited with code %@.") {
            return fill(t, g[0])
        }
        if let g = groups(#"^No games match “(.+)”$"#, english), let t = lookup("No games match “%@”") {
            return fill(t, g[0])
        }
        if let g = groups(#"^(.+) stopped unexpectedly$"#, english), let t = lookup("%@ stopped unexpectedly") {
            return fill(t, g[0])
        }
        if let g = groups(#"^(.+) could not start$"#, english), let t = lookup("%@ could not start") {
            return fill(t, g[0])
        }
        if let g = groups(#"^(.+) could not be found$"#, english), let t = lookup("%@ could not be found") {
            return fill(t, g[0])
        }
        if let g = groups(#"^(.+) ran out of JIT memory$"#, english), let t = lookup("%@ ran out of JIT memory") {
            return fill(t, g[0])
        }
        if let g = groups(#"^(.+) ran out of emulator memory$"#, english), let t = lookup("%@ ran out of emulator memory") {
            return fill(t, g[0])
        }
        if let g = groups(#"^Can't start (.+)$"#, english), let t = lookup("Can't start %@") {
            return fill(t, g[0])
        }
        if let g = groups(#"^Dependencies installed\. Starting (.+)…$"#, english),
           let t = lookup("Dependencies installed. Starting %@…") {
            return fill(t, g[0])
        }
        if let g = groups(#"^Played (.+)$"#, english), let t = lookup("Played %@") {
            return fill(t, g[0])
        }
        if let g = groups(#"^(.+?) free of (.+)$"#, english),
           g[0].contains(where: { $0.isNumber }), g[1].contains(where: { $0.isNumber }),
           let t = lookup("%@ free of %@") {
            return fill(t, g[0], g[1])
        }
        if let g = groups(#"^Not enough free space: (.+) needed, (.+) free\.$"#, english),
           let t = lookup("Not enough free space: %@ needed, %@ free.") {
            return fill(t, g[0], g[1])
        }
        if let g = groups(#"^Sign in to (.+) to continue\.$"#, english), let t = lookup("Sign in to %@ to continue.") {
            return fill(t, g[0])
        }
        if let g = groups(#"^(.+) can't be reached\. Check the connection, then resume\.$"#, english),
           let t = lookup("%@ can't be reached. Check the connection, then resume.") {
            return fill(t, g[0])
        }
        if let g = groups(#"^deletes (.+)$"#, english), let t = lookup("deletes %@") {
            return fill(t, g[0])
        }
        if let g = groups(#"^(Downloading|Repairing|Updating|Copying) (\d+)%$"#, english) {
            let verb = s(g[0])
            let built = "\(verb) \(g[1])%"
            if built != english { return built }
        }
        if english.contains(" · ") {
            let parts = english.components(separatedBy: " · ")
            guard parts.allSatisfy({ !$0.isEmpty }) else { return nil }
            let shown = parts.map { s($0) }
            if shown != parts { return shown.joined(separator: " · ") }
        }
        return nil
    }

    /// The whole string matches `pattern` (anchored). Capture groups follow.
    private static func groups(_ pattern: String, _ text: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let m = re.firstMatch(in: text, range: range),
              m.range.location == range.location, m.range.length == range.length else { return nil }
        var out: [String] = []
        for i in 1..<m.numberOfRanges {
            guard let r = Range(m.range(at: i), in: text) else { return nil }
            out.append(String(text[r]))
        }
        return out
    }
}
