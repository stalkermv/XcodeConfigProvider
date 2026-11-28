# Changelog

All notable changes to this project are documented in this file.

## Unreleased

First release, split out of SwiftUIConfiguration.

### Added

- `XcodeConfigProvider`, a swift-configuration `ConfigProvider`.
- Reads Xcode build settings exposed through the Info dictionary, with flat keys and localized
  overrides, frozen at creation.
- `secretsSpecifier:` and `secretKeys:` to mark secret values.
