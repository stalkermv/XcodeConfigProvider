# XcodeConfigProvider

A [swift-configuration](https://github.com/apple/swift-configuration) `ConfigProvider` that reads
Xcode build settings (for example `.xcconfig` values) exposed through the app's Info dictionary.
Use it with any `ConfigReader`, or with SwiftUIConfiguration to read the values in SwiftUI views.

## Requirements

- Swift 6.2+
- iOS 18 / macOS 15 / tvOS 18 / watchOS 11 / visionOS 2
- [swift-configuration](https://github.com/apple/swift-configuration) 1.2.1+

## Installation

The package is not published yet. Add it from a local checkout next to `PropertyListConfiguration`:

```swift
dependencies: [
    .package(path: "../XcodeConfigProvider")
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "XcodeConfigProvider", package: "XcodeConfigProvider")
        ]
    )
]
```

## Usage

```swift
import Configuration
import XcodeConfigProvider

let reader = ConfigReader(provider: XcodeConfigProvider())
let baseURL = reader.string(forKey: "API_BASE_URL", default: "https://example.com")
```

- Keys are flat: `api.timeout` is the literal Info.plist key `"api.timeout"`, the way
  `Bundle.object(forInfoDictionaryKey:)` reads it.
- Localized values (from `InfoPlist.strings`) override raw ones; keys without a localization
  use the raw value.
- Values are copied when the provider is created; later changes are not observed.
- A bundle without build settings simply has no values.

For nested Info.plist dictionaries, see `InfoPlistProvider`.

## License

MIT. See [LICENSE](LICENSE).
