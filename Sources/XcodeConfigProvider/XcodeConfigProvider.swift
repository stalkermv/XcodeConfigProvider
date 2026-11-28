//
//  XcodeConfigProvider.swift
//  XcodeConfigProvider
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
import Configuration
import PropertyListConfiguration

/// A configuration provider that surfaces Xcode build settings exposed through
/// `Bundle.object(forInfoDictionaryKey:)`.
///
/// Use this provider to bridge `.xcconfig` values into your SwiftUI views without manually
/// synchronizing them with environment variables or JSON files.
///
/// - Important: Keys are flat: `["api", "timeout"]` is read as the literal Info.plist key
///   `"api.timeout"`, the way `object(forInfoDictionaryKey:)` reads it, not by walking nested
///   dictionaries.
///
/// - Important: Values are frozen when the provider is created.
public struct XcodeConfigProvider: ConfigProvider {
    /// Errors thrown by ``XcodeConfigProvider``.
    public enum Error: Swift.Error, Sendable {
        /// The value stored in the Info dictionary cannot be converted to the expected type.
        ///
        /// `actual` is the type of the stored value, never the value itself.
        case typeMismatch(key: String, expected: ConfigType, actual: Any.Type)
    }

    public let providerName: String = "XcodeConfigProvider"

    private let lookup: FrozenPropertyListLookup

    /// Creates a provider that reads from the specified bundle's build settings.
    ///
    /// - Parameters:
    ///   - bundle: The bundle to interrogate. Defaults to `.main`.
    ///   - secretsSpecifier: Decides which keys are secret. It receives the dot-joined key and the
    ///     decoded content.
    public init(
        bundle: Bundle = .main,
        secretsSpecifier: SecretsSpecifier<String, ConfigContent> = .none
    ) {
        self.lookup = FrozenPropertyListLookup(
            Self.freezeBuildSettings(bundle),
            secretsSpecifier: secretsSpecifier,
            resolvesFlatKeys: true
        )
    }

    /// Creates a provider backed by a custom dictionary of build settings.
    ///
    /// - Parameters:
    ///   - values: Dictionary representing Info.plist entries, read by literal dot-joined key.
    ///   - secretsSpecifier: Decides which keys are secret.
    public init(
        values: [String: Any],
        secretsSpecifier: SecretsSpecifier<String, ConfigContent> = .none
    ) {
        self.lookup = FrozenPropertyListLookup(
            FrozenPropertyList(values: values),
            secretsSpecifier: secretsSpecifier,
            resolvesFlatKeys: true
        )
    }

    /// Creates a provider treating `secretKeys` as secret.
    ///
    /// - Parameters:
    ///   - bundle: The bundle to interrogate. Defaults to `.main`.
    ///   - secretKeys: Keys to mark secret.
    public init(bundle: Bundle = .main, secretKeys: Set<String>) {
        self.init(bundle: bundle, secretsSpecifier: .specific(secretKeys))
    }

    /// Creates a provider treating `secretKeys` as secret, over a dictionary.
    public init(values: [String: Any], secretKeys: Set<String>) {
        self.init(values: values, secretsSpecifier: .specific(secretKeys))
    }

    /// Freezes the bundle's build settings as flat keys.
    ///
    /// Every key of the raw and the localized Info dictionary is read through
    /// `object(forInfoDictionaryKey:)`, which prefers the localized value and falls back to the
    /// raw one.
    private static func freezeBuildSettings(_ bundle: Bundle) -> FrozenPropertyList {
        let raw = bundle.infoDictionary ?? [:]
        let localized = bundle.localizedInfoDictionary ?? [:]
        var keys: Set<String> = []
        for (key, _) in raw { keys.insert(key) }
        for (key, _) in localized { keys.insert(key) }

        var flat: [String: Any] = [:]
        for key in keys {
            guard let value = bundle.object(forInfoDictionaryKey: key) else { continue }
            flat[key] = value
        }

        return FrozenPropertyList(values: flat)
    }

    public func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
        try Self.resolveThrough(lookup, key: key, type: type)
    }

    public func fetchValue(
        forKey key: AbsoluteConfigKey,
        type: ConfigType
    ) async throws -> LookupResult {
        try Self.resolveThrough(lookup, key: key, type: type)
    }

    /// Resolves `key` through `lookup`. A malformed branch and a wrong-typed value both become
    /// ``Error/typeMismatch(key:expected:actual:)``.
    static func resolveThrough(
        _ lookup: FrozenPropertyListLookup,
        key: AbsoluteConfigKey,
        type: ConfigType
    ) throws -> LookupResult {
        do {
            return try lookup.value(forKey: key, type: type)
        } catch let failure as FrozenLookupError {
            let sourceType: Any.Type
            switch failure {
            case .typeMismatch(let type): sourceType = type
            case .malformedBranch(let type): sourceType = type
            }
            throw Error.typeMismatch(
                key: FrozenPropertyListLookup.encode(key),
                expected: type,
                actual: sourceType
            )
        }
    }

    public func watchValue<Return>(
        forKey key: AbsoluteConfigKey,
        type: ConfigType,
        updatesHandler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<Result<LookupResult, any Swift.Error>, Never>
        ) async throws -> Return
    ) async throws -> Return where Return: ~Copyable {
        try await watchValueFromValue(forKey: key, type: type, updatesHandler: updatesHandler)
    }

    public func snapshot() -> any ConfigSnapshot {
        Snapshot(lookup: lookup)
    }

    public func watchSnapshot<Return>(
        updatesHandler: nonisolated(nonsending) (
            _ updates: ConfigUpdatesAsyncSequence<any ConfigSnapshot, Never>
        ) async throws -> Return
    ) async throws -> Return where Return: ~Copyable {
        try await watchSnapshotFromSnapshot(updatesHandler: updatesHandler)
    }
}

extension XcodeConfigProvider {
    /// A snapshot over the same frozen values and lookup as the provider. A bundle with no build
    /// settings simply has no values.
    struct Snapshot: ConfigSnapshot {
        let providerName: String = "XcodeConfigProvider"

        private let lookup: FrozenPropertyListLookup

        init(lookup: FrozenPropertyListLookup) {
            self.lookup = lookup
        }

        func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
            try XcodeConfigProvider.resolveThrough(lookup, key: key, type: type)
        }
    }
}
