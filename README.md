# GutSW

Global Utilities (`Gut`) for Swift / iOS in the **ULTRST Armada** ecosystem.

## Responsibilities
- Deterministic `GutResult` error handling
- Strict HTTPS URL validation & normalization (`UrlValidator`)
- Semantic version parsing & comparison (`Semver`)
- Exponential backoff with jitter (`BackoffPolicy`)
- String utilities (`GutStrings`)

## Layering
`GutSW` -> `KrnlSW` -> `FrnlSW` -> `KloksSW` -> `FloksSW` -> `SkipoSW`.

## Build & Test
```bash
swift test
```
