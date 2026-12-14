import XCTest
@testable import GutSW

final class GutSWTests: XCTestCase {
    func testGutResultMapFlatMapAndGetOrElse() {
        let base: GutResult<Int> = .ok(10)
        let chained = base
            .map { $0 + 5 }
            .flatMap { value -> GutResult<String> in
                value > 10 ? .ok("v=\(value)") : .err(GutError(code: "TOO_SMALL", message: "small"))
            }
        XCTAssertEqual(chained.getOrNull(), "v=15")

        let failed: GutResult<Int> = .err(GutError(code: "BAD", message: "bad"))
        XCTAssertEqual(failed.getOrElse { _ in 42 }, 42)
    }

    func testUrlValidatorAcceptsHttpsAndRejectsHttp() {
        let ok = UrlValidator.validateHttps("https://api.example.com/v1/health")
        XCTAssertTrue(ok.isOk)
        XCTAssertEqual(ok.getOrNull(), "https://api.example.com/v1/health")

        let insecure = UrlValidator.validateHttps("http://api.example.com/v1/health")
        XCTAssertTrue(insecure.isErr)
        XCTAssertEqual(insecure.errorOrNull()?.code, "INSECURE_SCHEME")
    }

    func testSemverParsesAndComparesPrecedence() {
        let v1 = Semver.parse("v1.2.3-alpha.1").getOrNull()!
        let v2 = Semver.parse("1.2.3").getOrNull()!
        let v3 = Semver.parse("1.3.0").getOrNull()!
        XCTAssertTrue(v1 < v2)
        XCTAssertTrue(v2 < v3)
        XCTAssertEqual(v1.description, "1.2.3-alpha.1")
    }

    func testBackoffPolicyCalculatesBoundedDelays() {
        let policy = BackoffPolicy(baseDelayMs: 100, maxDelayMs: 1000, factor: 2.0, jitterRatio: 0.0)
        XCTAssertEqual(policy.delayForAttempt(0), 100)
        XCTAssertEqual(policy.delayForAttempt(1), 200)
        XCTAssertEqual(policy.delayForAttempt(5), 1000)
    }

    func testGutStringsTruncatesAndSlugifies() {
        XCTAssertEqual(GutStrings.slugify("  Hello, World! "), "hello-world")
        XCTAssertEqual(GutStrings.truncate("abcdefg", maxLength: 6), "abc...")
    }
}
