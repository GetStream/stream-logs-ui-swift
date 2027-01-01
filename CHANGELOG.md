# StreamLogsUI iOS SDK CHANGELOG

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

# Upcoming

### 🔄 Changed
- Relicense `StreamLogsUI` under the Apache License 2.0 [#28](https://github.com/GetStream/stream-logs-ui-swift/pull/28)

# [0.3.0](https://github.com/GetStream/stream-logs-ui-swift/releases/tag/0.3.0)
_December 02, 2026_

### ✅ Added
- Add a helper to log WebSocket messages from their payload `Data` [#11](https://github.com/GetStream/stream-logs-ui-swift/pull/11)
- Add `LogViewer.floatingButtonStartsMinimized` to choose whether the floating button starts minimised [#19](https://github.com/GetStream/stream-logs-ui-swift/pull/19)

### 🔄 Changed
- The floating button now starts on the leading edge of the screen, minimised by default [#19](https://github.com/GetStream/stream-logs-ui-swift/pull/19)

# [0.2.0](https://github.com/GetStream/stream-logs-ui-swift/releases/tag/0.2.0)
_October 07, 2026_

### ✅ Added
- Save the log settings and the viewer's level and subsystem filters across app launches [#7](https://github.com/GetStream/stream-logs-ui-swift/pull/7)

### 🐞 Fixed
- Fix building with Xcode 16 [#7](https://github.com/GetStream/stream-logs-ui-swift/pull/7)

# [0.1.0](https://github.com/GetStream/stream-logs-ui-swift/releases/tag/0.1.0)
_October 05, 2026_

### ✅ Added

First beta version of the iOS Logs UI SDK, with the following features:
- In-app log viewer, opened from a floating button you can drag or tuck away, or by shaking the device
- Keep using your app under the viewer's sheet
- HTTP requests with their method, status and bodies, and a copy as cURL action
- WebSocket events with their type and payload
- Search messages, bodies and payloads, and filter by level and subsystem
- JSON viewer with collapsible nodes and search
- Settings screen to change the level and subsystems of each log destination at runtime
- Custom log levels and appearance
- Export and import log sessions, to share them with your team, Stream support or your AI agent
- Works with any logging library, with no dependencies
- Integrates with the Stream Chat, Video and Feeds SDKs with a single line of code

For more details on the supported features, please check the [README](https://github.com/GetStream/stream-logs-ui-swift#readme).
