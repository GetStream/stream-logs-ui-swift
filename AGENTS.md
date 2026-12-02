Guidance for AI coding agents (Copilot, Cursor, Aider, Claude, etc.) working in this repository. Human readers are welcome, but this file is written for tools.

### Repository purpose

This repo hosts **StreamLogsUI**, Stream's in-app log viewer for iOS: apps record `LogEntry` values into a `LogRecorder`, and the viewer lists, searches, filters, exports and imports them on the device. It is consumed directly by apps and by the `StreamChatLogsUI`, `StreamVideoLogsUI` and `StreamFeedsLogsUI` products of the Stream SDKs, so treat the public API as stable: avoid source-breaking changes without deprecations.

### Tech & toolchain

- Swift 6.0 with strict concurrency (`swift-tools-version:6.0`), distributed only with Swift Package Manager
- Deployment target: iOS 13 in `Package.swift`, so the package links into iOS 13 apps and frameworks. The viewer itself requires iOS 16: views and UI types carry `@available(iOS 16.0, *)`, and public entry points such as `LogViewer` check `#available(iOS 16.0, *)` and do nothing on older versions. Do not raise or lower the deployment target without approval
- No dependencies, on purpose (any logging library can use it, and SDKs embedding it don't duplicate packages). Don't add any
- Xcode: pinned for CI in `fastlane/Fastfile` (`xcode_version`, overridable with `XCODE_VERSION`); the simulator CI uses is `IOS_SIMULATOR_DEVICE` in `.github/workflows/smoke-checks.yml`
- SwiftLint and SwiftFormat versions are pinned in `Githubfile`; `Scripts/bootstrap.sh` installs them and sets up the lefthook git hooks (`lefthook.yml`: SwiftLint fix + SwiftFormat on pre-commit, SwiftLint strict on pre-push)

### Project layout

```
Package.swift                  # StreamLogsUI library + StreamLogsUITests test target
Sources/StreamLogsUI/
  LogEntry*.swift              # LogEntry, Level, MetadataKey, Codable, .http / .webSocket metadata helpers
  LogRecorder.swift            # LogRecorder protocol
  InMemoryLogRecorder.swift    # Default thread-safe recorder (InMemoryLogRecorder.shared)
  LogViewer.swift              # Public entry point: present, floating button, shake
  LogListView*.swift, LogSettings*.swift, LogSession*.swift, LogFilter.swift, LogViewerAppearance.swift, ...
  Overlay/                     # Overlay window, floating button and its layout (internal)
  Views/                       # Internal SwiftUI views (rows, badges, JSON view, top bar, ...)
  Generated/                   # SystemEnvironment+Version.swift — updated by the release lanes, do not edit
Tests/StreamLogsUITests/       # Unit tests, one <TypeName>_Tests.swift file per type
DemoApp/StreamLogsUIDemo.xcodeproj  # Coffee shop demo app (iOS 16), uses the package as a local reference
StreamLogsUI.xcworkspace       # Package + demo app
fastlane/                      # Test, build, lint and release lanes
Scripts/bootstrap.sh
```

Files under `Sources/` and `Tests/` belong to their SwiftPM target automatically. The demo app uses a synchronized folder, so adding files in `DemoApp/StreamLogsUIDemo/` needs no `project.pbxproj` change either.

### Public API concepts

- `LogEntry`: only `level` and `message` are required; `subsystems`, source location, thread and `metadata` (`[LogEntry.MetadataKey: String]`) are optional. It is `Codable`, `Hashable` and `Sendable`
- `LogEntry.Level`: a struct with a severity and name, with predefined levels (`.trace` … `.critical`) and app-defined ones, e.g. `Level(severity: 45, name: "SECURITY")`
- `LogEntry.MetadataKey`: a string-backed struct. The predefined HTTP (`.httpMethod`, `.httpURL`, `.httpStatusCode`, …) and WebSocket (`.webSocketEventType`, `.webSocketReceivedPayload`, `.webSocketSentPayload`) keys make entries display as requests or WebSocket messages. Their raw values match the StreamCore logger's metadata keys; don't change them
- Metadata helpers: `.http(request:response:responseBody:error:)` and `.webSocket(eventType:receivedPayload:)` / `.webSocket(eventType:sentPayload:)` build those keys
- `LogRecorder` protocol and `InMemoryLogRecorder` (`shared`, `capacity`, batched publishing). `record(_:)` is synchronous and callable from any thread, so keep it cheap; `InMemoryLogRecorder_PerformanceTests` guards it
- `LogViewer` (`@MainActor`): `present()`, `dismiss()`, `showsFloatingButton`, `presentsOnShake`, `defaultFilter`. The sheet and floating button live in an overlay window above the app (`Overlay/`), so the app stays interactive
- `LogListView`, `LogSettingsView`, `LogSettings` (persisted in `UserDefaults`), `LogFilter`, `LogViewerAppearance`, `LogSession` (export/import format with `currentFormatVersion`; keep decoding older files working)

Model sets of values that can grow (levels, metadata keys) as structs with static constants, not public enums.

### Build & test

Prefer the fastlane lanes, which match CI:

```
bundle exec fastlane test device:"iPhone 17 Pro (26.5)"   # StreamLogsUI scheme tests
bundle exec fastlane build_demo                           # StreamLogsUIDemo for the simulator
bundle exec fastlane run_swift_format strict:true         # SwiftFormat lint + SwiftLint strict
bundle exec fastlane rubocop                              # Fastfile linting
```

With `xcodebuild` (query schemes first with `xcodebuild -list`; the shared schemes are `StreamLogsUI` and `StreamLogsUIDemo`):

```
xcodebuild -scheme StreamLogsUI \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test

xcodebuild -project DemoApp/StreamLogsUIDemo.xcodeproj -scheme StreamLogsUIDemo \
  -destination 'generic/platform=iOS Simulator' build
```

If that device is unavailable, use a booted one: `-destination "platform=iOS Simulator,OS=any,name=$(xcrun simctl list devices booted | grep '(Booted)' | head -1 | sed 's/ (.*)//')"`. `swift build` / `swift test` on macOS won't work: the package uses UIKit.

### Linting & formatting

```
swiftlint lint --config .swiftlint.yml --strict
swiftformat --config .swiftformat --lint .   # check only
swiftformat --config .swiftformat .          # fix
```

Respect `.swiftlint.yml` (an `only_rules` list) and `.swiftformat`. Every Swift file starts with the `Copyright © <year> Stream.io Inc. All rights reserved.` header that SwiftFormat's `fileHeader` rule writes. Don't broadly disable rules; scope any exception and justify it in the PR.

### Code style

- Write `///` doc comments only for `public` declarations, concise, with DocC symbol links (``` ``LogRecorder`` ```); mention version or platform limits there (e.g. "Requires iOS 16 or later").
- Internal code uses plain `//` comments, only for non-obvious constraints (e.g. `// Only accessed on queue.`). Don't narrate what the code or a change does.
- Mark UI-bound types `@MainActor`; keep public models `Sendable`. Keep views and helpers `internal` unless they need to be public.

### Testing

- Add tests in `Tests/StreamLogsUITests/<TypeName>_Tests.swift`, using `@testable import StreamLogsUI` when testing internals.
- Prefer Swift Testing (`struct ..._Tests`, `@Test func` named as a sentence describing the behavior, `#expect` / `#require`), as most files do. XCTest is still used where needed, e.g. `measure` in performance tests and some older files; follow the style of the file you are editing.
- Mark tests of `@MainActor` types `@MainActor`, and inject dependencies (e.g. `LogSettings(userDefaults:)`, `InMemoryLogRecorder(capacity:publishInterval:)`) rather than using the shared instances.
- Validate UI changes in the demo app; it needs no backend (a `URLProtocol` stubs its requests and its live updates simulate a WebSocket).

### README

Update `README.md` when the public API or features change (the PR checklist asks). Keep its style: short prose, emoji section headings, and small compilable `swift` snippets that use only public API, e.g. `InMemoryLogRecorder.shared.record(LogEntry(level: .info, message: "..."))`. Integrations with other logging libraries go in collapsible `<details>` blocks.

### CI

`.github/workflows/smoke-checks.yml` is the PR gate (skipped when only `README.md` changes). It runs on the `scaleway-macos` self-hosted runner group:
- **Test** — `fastlane test` on `IOS_SIMULATOR_DEVICE`; results are uploaded on failure
- **Build Demo App** — `fastlane build_demo`
- **Automated Code Review** — `fastlane lint_pr` (Danger), `rubocop`, `run_swift_format strict:true`

On CI the `before_all` hook selects `/Applications/Xcode_<xcode_version>.app`; bump `xcode_version` in `fastlane/Fastfile` and `IOS_SIMULATOR_DEVICE` together.

### Releases

Don't edit `Sources/StreamLogsUI/Generated/SystemEnvironment+Version.swift` or a dated changelog section by hand. The lanes do that. `README.md`'s SPM `from:` pin is not part of the lanes; after a release is published, update it on `develop` in a follow-up.

Start from a clean `develop`:

```
bundle exec fastlane release version:X.Y.Z
```

That lane refuses an existing tag, lints the package, moves `# Upcoming` into a dated `X.Y.Z` section, sets the version file to `X.Y.Z`, pushes `release/X.Y.Z`, and opens a PR to `main` titled `X.Y.Z Release`. `touch_changelog` leaves an empty `### 🔄 Changed` under `# Upcoming`. That header is expected. If an empty section instead lands inside the new version notes (it does when Upcoming already ended with an empty `### 🔄 Changed`), delete only that one, as the `0.2.0` release did, before merging.

Merge by commenting exactly `/merge release` on the open release PR, or by dispatching the "Merge release" workflow with `--ref release/X.Y.Z`. The comment workflow is the file on the default branch (`develop`), so a fix to `release-merge.yml` on the release branch does not apply to the comment until it is on `develop`. The comment body must match exactly; any other comment still starts the workflow and then skips the job. On CI the lane checks that the commenter is in the GitHub team `ios-developers`, then fast-forwards `release/X.Y.Z` onto `main` (`--ff-only`, so the release branch must contain `main`) and dispatches "Publish new release" on `main`. Don't run `merge_release` locally: it errors unless there is exactly one `origin/release/*` branch, and old release branches stay around.

Publish reads the version from the version file on `main`, creates the GitHub release and tag from the changelog section, merges `main` into `develop`, and commits `Update release version to snapshot` with the next minor (`0.3.0` becomes `0.4.0-SNAPSHOT`).

`release-start.yml`, `release-merge.yml` and `release-publish.yml` run on the `scaleway-macos` runner group and authenticate with the iOS release bot app (`vars.IOS_RELEASE_BOT_CLIENT_ID`, `secrets.IOS_RELEASE_BOT_PRIVATE_KEY`). Create that token before checkout, pass it as both `GITHUB_TOKEN` and `GH_TOKEN`, and use it for `actions/checkout`, so `gh` and the pushes are authenticated. "Start new release" checks out `develop`. `ADMIN_API_TOKEN` is not available in this repo; an empty token makes `gh` return no team members and the lane reports that the author is not on the iOS team. GitHub-hosted runners cannot create that app token: the GetStream org IP allow list rejects them. The app also needs to read `ios-developers` membership, push `release/*`, `main` and `develop` (including past the ruleset on `develop`), open the release PR, and dispatch "Publish new release". `.github/actions/ruby-cache` uses `ruby-version: '3.3'` because `ubuntu-latest` no longer provides Ruby 3.3.4. Scaleway runners can sit queued for a long time; cancelling a queued merge and pushing `main` yourself races the job if a runner then picks it up.

### Branching, changelog & commits

- Branch off and target `develop`. Name branches with a type prefix and a short kebab-case description, e.g. `add/web-socket-metadata-helper`, `fix/readme-improvements`, `ci/...`. No personal names or ticket IDs.
- Add client-facing changes to `CHANGELOG.md` under `# Upcoming`, in the existing `### ✅ Added`, `### 🐞 Fixed`, `### 🔄 Changed` subsections (Keep a Changelog). One short, user-visible line per entry, ending with the PR link, e.g. `- Add a helper to log WebSocket messages from their payload \`Data\` [#123](https://github.com/GetStream/stream-logs-ui-swift/pull/123)`. Add the entry after opening the PR, as a follow-up commit, so it has the link.
- Commit subjects start with a capital letter, have no trailing period, and stay concise (Danger runs commit lint). No ticket IDs in commits; link them from the PR.

### Pull requests

- Fill in `.github/PULL_REQUEST_TEMPLATE.md`: Issue Links, Goal, Summary, Implementation, Showcase (before/after screenshots or videos for UI changes), Manual Testing Notes, and the Contributor Checklist. Danger warns when the required CLA box is unticked, the PR is over 500 lines, or the description is empty.
- Describe the final state only; don't mention things done and reverted in the same PR. Don't write "Made with Cursor".

### Security

Never commit API keys, tokens or customer logs. Exported log sessions can contain request bodies and headers, so don't add real ones as test fixtures.
