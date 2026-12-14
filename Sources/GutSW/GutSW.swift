import Foundation

public struct GutError: Error, Equatable, Sendable {
    public let code: String
    public let message: String
    public let causeMessage: String?

    public init(code: String, message: String, causeMessage: String? = nil) {
        self.code = code
        self.message = message
        self.causeMessage = causeMessage
    }
}

public enum GutResult<T: Sendable>: Sendable {
    case ok(T)
    case err(GutError)

    public var isOk: Bool {
        if case .ok = self { return true }
        return false
    }

    public var isErr: Bool { !isOk }

    public func getOrNull() -> T? {
        if case .ok(let value) = self { return value }
        return nil
    }

    public func errorOrNull() -> GutError? {
        if case .err(let error) = self { return error }
        return nil
    }

    public func map<R: Sendable>(_ transform: (T) -> R) -> GutResult<R> {
        switch self {
        case .ok(let value): return .ok(transform(value))
        case .err(let error): return .err(error)
        }
    }

    public func flatMap<R: Sendable>(_ transform: (T) -> GutResult<R>) -> GutResult<R> {
        switch self {
        case .ok(let value): return transform(value)
        case .err(let error): return .err(error)
        }
    }

    public func getOrElse(_ onError: (GutError) -> T) -> T {
        switch self {
        case .ok(let value): return value
        case .err(let error): return onError(error)
        }
    }
}

public enum UrlValidator {
    public static func validateHttps(_ rawUrl: String) -> GutResult<String> {
        let trimmed = rawUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .err(GutError(code: "EMPTY_URL", message: "URL must not be empty"))
        }
        guard trimmed.lowercased().hasPrefix("https://") else {
            return .err(GutError(code: "INSECURE_SCHEME", message: "URL must use https:// scheme"))
        }
        let remainder = String(trimmed.dropFirst(8))
        let authority = remainder
            .split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
        let cleanAuthority = authority
            .split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
        if cleanAuthority.isEmpty || cleanAuthority.contains("@") || cleanAuthority.contains(where: { $0.isWhitespace }) {
            return .err(GutError(code: "INVALID_HOST", message: "URL must contain a valid HTTPS host"))
        }
        let host = cleanAuthority.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
        if host.isEmpty || host.hasPrefix(".") || host.hasSuffix(".") {
            return .err(GutError(code: "INVALID_HOST", message: "URL host is malformed"))
        }
        return .ok("https://" + remainder)
    }
}

public struct Semver: Comparable, Equatable, Sendable, CustomStringConvertible {
    public let major: Int
    public let minor: Int
    public let patch: Int
    public let preRelease: String?

    public init(major: Int, minor: Int, patch: Int, preRelease: String? = nil) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.preRelease = preRelease
    }

    public var description: String {
        if let pre = preRelease, !pre.isEmpty {
            return "\(major).\(minor).\(patch)-\(pre)"
        }
        return "\(major).\(minor).\(patch)"
    }

    public static func < (lhs: Semver, rhs: Semver) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        if lhs.patch != rhs.patch { return lhs.patch < rhs.patch }
        switch (lhs.preRelease, rhs.preRelease) {
        case (nil, nil): return false
        case (nil, _): return false
        case (_, nil): return true
        case (let l?, let r?): return l < r
        }
    }

    public static func parse(_ raw: String) -> GutResult<Semver> {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let stripped = trimmed.hasPrefix("v") ? String(trimmed.dropFirst()) : trimmed
        let hyphenParts = stripped.split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
        let coreParts = hyphenParts[0].split(separator: ".", omittingEmptySubsequences: false)
        guard coreParts.count == 3,
              let maj = Int(coreParts[0]),
              let min = Int(coreParts[1]),
              let pat = Int(coreParts[2]),
              maj >= 0, min >= 0, pat >= 0 else {
            return .err(GutError(code: "INVALID_SEMVER", message: "Invalid semver string: \(raw)"))
        }
        let pre = hyphenParts.count > 1 && !hyphenParts[1].isEmpty ? String(hyphenParts[1]) : nil
        return .ok(Semver(major: maj, minor: min, patch: pat, preRelease: pre))
    }
}

public struct BackoffPolicy: Equatable, Sendable {
    public let baseDelayMs: Int64
    public let maxDelayMs: Int64
    public let factor: Double
    public let jitterRatio: Double

    public init(
        baseDelayMs: Int64 = 500,
        maxDelayMs: Int64 = 30_000,
        factor: Double = 2.0,
        jitterRatio: Double = 0.2
    ) {
        self.baseDelayMs = max(0, baseDelayMs)
        self.maxDelayMs = max(self.baseDelayMs, maxDelayMs)
        self.factor = max(1.0, factor)
        self.jitterRatio = min(1.0, max(0.0, jitterRatio))
    }

    public func delayForAttempt(_ attempt: Int, randomUnit: Double = 0.5) -> Int64 {
        let safeAttempt = max(0, attempt)
        let boundedUnit = min(1.0, max(0.0, randomUnit))
        let raw = Double(baseDelayMs) * pow(factor, Double(safeAttempt))
        let capped = min(raw, Double(maxDelayMs))
        let jitterOffset = capped * jitterRatio * ((boundedUnit * 2.0) - 1.0)
        let result = Int64(capped + jitterOffset)
        return min(maxDelayMs, max(0, result))
    }
}

public enum GutStrings {
    public static func isBlankOrEmpty(_ value: String?) -> Bool {
        guard let value else { return true }
        return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public static func truncate(_ value: String, maxLength: Int, ellipsis: String = "...") -> String {
        let limit = max(0, maxLength)
        if value.count <= limit { return value }
        if limit <= ellipsis.count { return String(ellipsis.prefix(limit)) }
        return String(value.prefix(limit - ellipsis.count)) + ellipsis
    }

    public static func slugify(_ value: String) -> String {
        let lowered = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let mapped = lowered.map { ch -> Character in
            (ch.isASCII && (ch.isLetter || ch.isNumber)) ? ch : "-"
        }
        let collapsed = String(mapped)
            .split(separator: "-", omittingEmptySubsequences: true)
            .joined(separator: "-")
        return collapsed
    }
}
