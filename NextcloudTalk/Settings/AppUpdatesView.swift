//
// SPDX-FileCopyrightText: 2026 DecoderSecure contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import SwiftUI

struct DecoderSecureVersion: Comparable {
    let major: Int
    let minor: Int
    let patch: Int
    let build: Int

    init?(version: String, build: String) {
        let components = version.split(separator: ".", omittingEmptySubsequences: false)
        guard components.count == 3, let major = Int(components[0]), let minor = Int(components[1]),
              let patch = Int(components[2]), let build = Int(build),
              min(major, minor, patch, build) >= 0 else { return nil }
        self.major = major
        self.minor = minor
        self.patch = patch
        self.build = build
    }

    init?(releaseTag: String) {
        let parts = releaseTag.components(separatedBy: "-decodersecure.")
        guard parts.count == 2, parts[0].hasPrefix("v") else { return nil }
        self.init(version: String(parts[0].dropFirst()), build: parts[1])
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.major, lhs.minor, lhs.patch, lhs.build) < (rhs.major, rhs.minor, rhs.patch, rhs.build)
    }

    var displayName: String {
        "\(major).\(minor).\(patch) (\(build))"
    }
}

struct AppUpdatesView: View {
    private struct Release: Decodable {
        struct Asset: Decodable {
            let name: String
            let state: String
        }

        let tagName: String
        let assets: [Asset]
    }

    private enum Status {
        case checking
        case current(DecoderSecureVersion)
        case available(DecoderSecureVersion, URL, URL)
        case failed
    }

    private static let repository = URL(string: "https://github.com/decoder-dev/ios/releases")!
    private static let endpoint = URL(string: "https://api.github.com/repos/decoder-dev/ios/releases/latest")!
    private static let assetName = "DecoderSecure-unsigned.ipa"
    static let installed = DecoderSecureVersion(
        version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
        build: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
    )

    @State private var status = Status.checking
    @State private var check = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Label(NSLocalizedString("Installed version", comment: ""), systemImage: "iphone")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(Self.installed?.displayName ?? NCAppBranding.getAppVersionString())
                        .font(.title2.weight(.semibold))
                        .monospacedDigit()
                        .accessibilityIdentifier("InstalledAppVersion")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(Color(uiColor: NCAppBranding.surfaceColor()), in: RoundedRectangle(cornerRadius: 18))

                VStack(alignment: .leading, spacing: 12) {
                    switch status {
                    case .checking:
                        ProgressView(NSLocalizedString("Checking for updates…", comment: ""))
                    case .current(let latest):
                        Label(NSLocalizedString("You’re up to date", comment: ""), systemImage: "checkmark.circle")
                            .font(.headline)
                        Text(latest.displayName)
                            .foregroundStyle(.secondary)
                    case .available(let latest, let releaseURL, let downloadURL):
                        Label(NSLocalizedString("Update available", comment: ""), systemImage: "arrow.down.circle")
                            .font(.headline)
                        Text(latest.displayName)
                            .font(.title3.weight(.semibold))
                        Link(destination: downloadURL) {
                            Label(NSLocalizedString("Download IPA", comment: ""), systemImage: "arrow.down")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(uiColor: NCAppBranding.brandColor()))
                        Text(NSLocalizedString("Sign the downloaded IPA with your iOS signing tool before installing it.", comment: "Unsigned DecoderSecure builds"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Link(NSLocalizedString("Release notes", comment: ""), destination: releaseURL)
                    case .failed:
                        Label(NSLocalizedString("Could not check for updates", comment: ""), systemImage: "exclamationmark.circle")
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(Color(uiColor: NCAppBranding.surfaceColor()), in: RoundedRectangle(cornerRadius: 18))

                Button {
                    status = .checking
                    check += 1
                } label: {
                    Label(NSLocalizedString("Check for updates", comment: ""), systemImage: "arrow.clockwise")
                        .frame(minHeight: 36)
                }
                .disabled(isChecking)
                Link(NSLocalizedString("All releases", comment: ""), destination: Self.repository)
            }
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            .padding(20)
        }
        .background(Color(uiColor: NCAppBranding.backgroundColor()).ignoresSafeArea())
        .tint(Color(uiColor: NCAppBranding.elementColor()))
        .task(id: check) { await checkForUpdate() }
    }

    private var isChecking: Bool {
        if case .checking = status { return true }
        return false
    }

    @MainActor
    private func checkForUpdate() async {
        guard let installed = Self.installed else {
            status = .failed
            return
        }
        var request = URLRequest(url: Self.endpoint, cachePolicy: .reloadRevalidatingCacheData, timeoutInterval: 12)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            try Task.checkCancellation()
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                status = .failed
                return
            }
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let release = try decoder.decode(Release.self, from: data)
            guard let latest = DecoderSecureVersion(releaseTag: release.tagName) else {
                status = .failed
                return
            }
            guard latest > installed else {
                status = .current(latest)
                return
            }
            guard release.assets.contains(where: { $0.name == Self.assetName && $0.state == "uploaded" }) else {
                status = .failed
                return
            }
            let tag = "v\(latest.major).\(latest.minor).\(latest.patch)-decodersecure.\(latest.build)"
            let releaseURL = Self.repository.appendingPathComponent("tag").appendingPathComponent(tag)
            let downloadURL = Self.repository.appendingPathComponent("download").appendingPathComponent(tag).appendingPathComponent(Self.assetName)
            status = .available(latest, releaseURL, downloadURL)
        } catch {
            if !Task.isCancelled {
                status = .failed
            }
        }
    }
}
