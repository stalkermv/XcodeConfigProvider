//
//  XcodeConfigProviderTests.swift
//  XcodeConfigProviderTests
//
//  Created by Valeriy Malishevskyi on 03.10.2026.
//

import Configuration
import ConfigurationTesting
import Foundation
import Testing
@testable import XcodeConfigProvider

@Suite("XcodeConfigProvider")
struct XcodeConfigProviderTests {
    private let provider = XcodeConfigProvider(
        values: [
            "BASE_URL": "https://example.com",
            "MAX_RETRIES": NSNumber(value: 5),
            "REQUEST_TIMEOUT": NSNumber(value: 1.5),
            "FEATURE_FLAG": NSNumber(value: true),
            "AVAILABLE_REGIONS": ["us-east-1", "eu-central-1"],
            "api.timeout": 60,
            "api": ["timeout": 30],
        ],
        secretKeys: ["BASE_URL"]
    )

    @Test("Reads scalars and arrays through a ConfigReader")
    func readsValues() {
        let reader = ConfigReader(provider: provider)
        #expect(reader.string(forKey: "BASE_URL", default: "") == "https://example.com")
        #expect(reader.int(forKey: "MAX_RETRIES", default: 0) == 5)
        #expect(reader.double(forKey: "REQUEST_TIMEOUT", default: 0) == 1.5)
        #expect(reader.bool(forKey: "FEATURE_FLAG", default: false))
        #expect(reader.stringArray(forKey: "AVAILABLE_REGIONS", default: []) == ["us-east-1", "eu-central-1"])
        #expect(reader.string(forKey: "MISSING", default: "fallback") == "fallback")
    }

    @Test("Keys are flat: api.timeout is the literal key, not a nested path")
    func flatKeys() {
        #expect(ConfigReader(provider: provider).int(forKey: "api.timeout", default: 0) == 60)
    }

    @Test("A type mismatch names the key and type but not the value")
    func typeMismatch() {
        #expect {
            try provider.value(forKey: AbsoluteConfigKey(["MAX_RETRIES"]), type: .string)
        } throws: { error in
            guard case .typeMismatch(let key, let expected, _) = error as? XcodeConfigProvider.Error else {
                return false
            }
            return key == "MAX_RETRIES" && expected == .string
        }
    }

    @Test("Secret keys are marked secret")
    func secretKeys() throws {
        let result = try provider.value(forKey: AbsoluteConfigKey(["BASE_URL"]), type: .string)
        #expect(result.value?.isSecret == true)
    }

    @Test("Passes the upstream provider compatibility suite")
    func compatibility() async throws {
        let provider = XcodeConfigProvider(values: CompatibilityValues.flat)
        try await ProviderCompatTest(provider: provider).runTest()
    }

    @Test("A bundle keeps localized overrides and falls back to raw values")
    func localizedBundle() throws {
        let provider = XcodeConfigProvider(bundle: try Bundle.fixture())
        func read(_ key: String) throws -> ConfigContent? {
            try provider.value(forKey: AbsoluteConfigKey([key]), type: .string).value?.content
        }
        #expect(try read("overridden.value") != nil)
        #expect(try read("overridden.value") != .string("RAW-OVERRIDDEN-VALUE"))
        #expect(try read("raw.only.value") == .string("RAW-ONLY-CONTROL"))
        #expect(try read("localized.only.value") == .string("RAW-FALLBACK-FOR-LOCALIZED-ONLY"))
    }

    @Test("A bundle without build settings has no values")
    func emptyBundle() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("XcodeConfigProvider-\(UUID().uuidString).bundle")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let provider = XcodeConfigProvider(bundle: try #require(Bundle(url: directory)))
        let key = AbsoluteConfigKey(["anything"])
        #expect(try provider.value(forKey: key, type: .string).value == nil)
        #expect(try await provider.fetchValue(forKey: key, type: .string).value == nil)
        #expect(try provider.snapshot().value(forKey: key, type: .string).value == nil)
    }
}
