#!/usr/bin/env swift
import Foundation
import Darwin

// Owns only one local replacement; Sparkle keeps its supported updater path.
// Ethan's temporary staging rule is linked in AGENTS.md, not copied here.
// The journal plus inode identities distinguish an interrupted swap from a
// foreign replacement before cleanup or restoration. — GPT-6.1 Sol
struct LocalAppReplacement {
    let destination: URL
    let stateDirectory: URL
    var applicationsDirectories = [URL(fileURLWithPath: "/Applications"), FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications")]
    var nativeDirectory: (URL) throws -> URL = {
        try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: $0, create: true)
    }
    var fallbackParents = [FileManager.default.temporaryDirectory]
    let validate: (URL) throws -> Void
    let copy: (URL, URL) throws -> Void
    var beforeReplacement: () throws -> Void = {}
    var afterReplacement: () throws -> Void = {}
    private let files = FileManager.default

    func install(from source: URL) throws {
        try withLock {
            try reconcile()
            let resolvedSource = source.resolvingSymlinksInPath().standardizedFileURL
            let resolvedDestination = destination.resolvingSymlinksInPath().standardizedFileURL
            guard resolvedSource != resolvedDestination,
                  !resolvedSource.path.hasPrefix(resolvedDestination.path + "/") else {
                throw Failure("The candidate must be separate from the installed app.")
            }
            try validate(source)
            let root = try allocateDirectory()
            guard let rootIdentity = try identity(root) else { throw Failure("Replacement directory disappeared.") }
            let transaction = Transaction(destination: destination.path, root: root.path,
                                          rootIdentity: rootIdentity, original: try identity(destination))
            do {
                try Data(transaction.nonce.utf8).write(to: root.appendingPathComponent("owner"), options: .atomic)
                try save(transaction)
                try files.createDirectory(at: payload(root), withIntermediateDirectories: false)
                try copy(source, candidate(root))
                try validate(candidate(root))
                var prepared = transaction
                prepared.incoming = try identity(candidate(root))
                guard prepared.incoming != nil else { throw Failure("The staged candidate is missing.") }
                try save(prepared)
                try beforeReplacement()
                guard try identity(destination) == prepared.original else { throw Failure("Installed app changed during preparation; preserving both copies.") }
                try moveCandidate(root, replacing: prepared.original != nil)
                try afterReplacement()
                try reconcile()
                print("Installed and verified: \(destination.path)")
            } catch {
                // Re-entry uses the same checks after a failure and after an
                // interrupted process; never remove an unexplained copy. — GPT-6.1 Sol
                try reconcile()
                throw error
            }
        }
    }

    func recover() throws { try withLock { try reconcile() } }

    private func reconcile() throws {
        guard files.fileExists(atPath: journal.path) else { return }
        let transaction = try JSONDecoder().decode(Transaction.self, from: Data(contentsOf: journal))
        guard transaction.destination == destination.path, transaction.schema == 1 else { throw Failure("Foreign install journal; preserving it.") }
        let root = URL(fileURLWithPath: transaction.root)
        try requireSafeDirectory(root, mustExist: false)
        let installed = try identity(destination)
        guard let actualRoot = try identity(root) else {
            guard installed == transaction.original || (transaction.incoming != nil && installed == transaction.incoming) else { throw Failure("Missing staging with unknown installed state; recovery is required.") }
            if installed != nil { try validate(destination) }
            try files.removeItem(at: journal)
            return
        }
        guard actualRoot == transaction.rootIdentity,
              try String(contentsOf: root.appendingPathComponent("owner"), encoding: .utf8) == transaction.nonce else {
            throw Failure("Foreign staging ownership; preserving it.")
        }
        try requireOwnedContents(root)
        let staged = try identity(candidate(root))
        if transaction.incoming != nil && installed == transaction.incoming {
            guard staged == transaction.original else { throw Failure("Outgoing app changed; preserving recovery state.") }
            do { try validate(destination) }
            catch {
                if transaction.original != nil {
                    try moveCandidate(root, replacing: true)
                    try validate(destination)
                } else {
                    try exclusiveRename(destination, candidate(root))
                }
                try cleanup(transaction, installed: transaction.original, staged: transaction.incoming)
                throw Failure("Installed validation failed; restored the prior state: \(error)")
            }
        } else if installed == transaction.original {
            guard transaction.incoming == nil || staged == transaction.incoming else { throw Failure("Staged candidate changed; preserving recovery state.") }
        } else {
            throw Failure("Installed app has foreign changes; preserving recovery state.")
        }
        try cleanup(transaction, installed: installed, staged: staged)
    }

    private func allocateDirectory() throws -> URL {
        let appropriate = files.fileExists(atPath: destination.path) ? destination : destination.deletingLastPathComponent()
        let root: URL
        do { root = try nativeDirectory(appropriate) }
        catch {
            var fallback: URL?
            for parent in fallbackParents {
                guard (try? requireSafeDirectory(parent)) != nil else { continue }
                let proposed = parent.appendingPathComponent("stats-widget-install-" + UUID().uuidString)
                do {
                    try files.createDirectory(at: proposed, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
                    fallback = proposed
                    break
                } catch { continue }
            }
            guard let available = fallback else { throw Failure("No safe same-filesystem temporary replacement directory is available.") }
            root = available
        }
        try requireSafeDirectory(root)
        guard try files.contentsOfDirectory(atPath: root.path).isEmpty else { throw Failure("Replacement directory is not empty; preserving it.") }
        try files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path)
        return root
    }

    private func requireSafeDirectory(_ directory: URL, mustExist: Bool = true) throws {
        let resolved = directory.resolvingSymlinksInPath().standardizedFileURL
        for applicationDirectory in applicationsDirectories {
            let forbidden = applicationDirectory.resolvingSymlinksInPath().standardizedFileURL.path
            guard resolved.path != forbidden && !resolved.path.hasPrefix(forbidden + "/") else { throw Failure("Temporary staging must be outside Applications.") }
        }
        let checked = files.fileExists(atPath: resolved.path) ? resolved : resolved.deletingLastPathComponent()
        if mustExist && !files.fileExists(atPath: resolved.path) { throw Failure("Temporary directory is unavailable.") }
        guard try identity(checked)?.device == identity(destination.deletingLastPathComponent())?.device else { throw Failure("Temporary staging is on a different filesystem.") }
    }

    private func requireOwnedContents(_ root: URL) throws {
        guard Set(try files.contentsOfDirectory(atPath: root.path)).isSubset(of: ["owner", "payload.noindex"]) else { throw Failure("Foreign staging files; preserving the transaction.") }
        if files.fileExists(atPath: payload(root).path) {
            _ = try identity(payload(root))
            guard Set(try files.contentsOfDirectory(atPath: payload(root).path)).isSubset(of: ["candidate.app"]) else { throw Failure("Foreign payload files; preserving the transaction.") }
        }
    }

    private func cleanup(_ transaction: Transaction, installed: Identity?, staged: Identity?) throws {
        let root = URL(fileURLWithPath: transaction.root)
        guard try identity(root) == transaction.rootIdentity,
              try identity(destination) == installed,
              try identity(candidate(root)) == staged,
              try String(contentsOf: root.appendingPathComponent("owner"), encoding: .utf8) == transaction.nonce else {
            throw Failure("Transaction changed before cleanup; preserving it.")
        }
        try requireOwnedContents(root)
        try files.removeItem(at: root)
        try files.removeItem(at: journal)
    }

    private func withLock(_ operation: () throws -> Void) throws {
        for forbidden in applicationsDirectories {
            let path = stateDirectory.resolvingSymlinksInPath().path
            let protected = forbidden.resolvingSymlinksInPath().path
            guard path != protected && !path.hasPrefix(protected + "/") else { throw Failure("Install state must be outside Applications.") }
        }
        try files.createDirectory(at: stateDirectory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let descriptor = Darwin.open(stateDirectory.appendingPathComponent("lock").path, O_CREAT | O_RDWR | O_NOFOLLOW, 0o600)
        guard descriptor >= 0 else { throw Failure("Cannot open the install lock.") }
        defer { Darwin.close(descriptor) }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else { throw Failure("Another local install transaction is active.") }
        defer { flock(descriptor, LOCK_UN) }
        try operation()
    }

    private func moveCandidate(_ root: URL, replacing: Bool) throws {
        if replacing {
            guard renameatx_np(AT_FDCWD, candidate(root).path, AT_FDCWD, destination.path, UInt32(RENAME_SWAP)) == 0 else { throw Failure("Atomic app swap failed: \(String(cString: strerror(errno)))") }
        } else { try exclusiveRename(candidate(root), destination) }
    }

    private func exclusiveRename(_ source: URL, _ target: URL) throws {
        guard renameatx_np(AT_FDCWD, source.path, AT_FDCWD, target.path, UInt32(RENAME_EXCL)) == 0 else { throw Failure("Exclusive app rename failed: \(String(cString: strerror(errno)))") }
    }

    private func identity(_ url: URL) throws -> Identity? {
        var info = stat()
        guard lstat(url.path, &info) == 0 else {
            if errno == ENOENT { return nil }
            throw Failure("Cannot inspect \(url.path).")
        }
        guard info.st_mode & S_IFMT == S_IFDIR else { throw Failure("Expected a real directory at \(url.path); preserving it.") }
        return Identity(device: UInt64(info.st_dev), inode: info.st_ino)
    }

    private func save(_ transaction: Transaction) throws { try JSONEncoder().encode(transaction).write(to: journal, options: .atomic) }
    private var journal: URL { stateDirectory.appendingPathComponent("transaction.json") }
    private func payload(_ root: URL) -> URL { root.appendingPathComponent("payload.noindex") }
    private func candidate(_ root: URL) -> URL { payload(root).appendingPathComponent("candidate.app") }

    private struct Transaction: Codable {
        var schema = 1
        var nonce = UUID().uuidString
        let destination: String
        let root: String
        let rootIdentity: Identity
        let original: Identity?
        var incoming: Identity?
    }
    private struct Identity: Codable, Equatable { let device: UInt64; let inode: UInt64 }
    struct Failure: Error, CustomStringConvertible { let description: String; init(_ description: String) { self.description = description } }
}

// Keep production trust checks and the existing termination behavior out of
// disposable fixture execution; fixtures inject filesystem-only checks.
// Candidate and staged signatures pass before any app is stopped. — GPT-6.1 Sol
func runInstallCommand(_ executable: String, _ arguments: [String]) throws -> String {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments
    let output = Pipe()
    process.standardOutput = output
    process.standardError = output
    try process.run()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    let text = String(decoding: data, as: UTF8.self)
    guard process.terminationStatus == 0 else { throw LocalAppReplacement.Failure("\(executable) failed: \(text)") }
    return text
}

#if !INSTALLER_FIXTURES
do {
    guard CommandLine.arguments.count == 2 else { throw LocalAppReplacement.Failure("Usage: swift scripts/install-local-app.swift <assembled-app>") }
    let destination = URL(fileURLWithPath: "/Applications/Stats Widget from Website.app")
    let replacement = LocalAppReplacement(
        destination: destination,
        stateDirectory: FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("com.ethansk.macos-widgets-stats-from-website/LocalInstall"),
        validate: { app in
            guard Bundle(url: app)?.bundleIdentifier == "com.ethansk.macos-widgets-stats-from-website" else { throw LocalAppReplacement.Failure("Candidate has the wrong bundle identifier.") }
            var arguments = ["--verify", "--deep", "--strict"]
            // Reconcile interrupted state before consulting the current app's
            // requirement; an invalid new app must not prevent restoration.
            // Candidate checks then bind to the restored/current identity.
            // — GPT-6.1 Sol
            if app.standardizedFileURL != destination.standardizedFileURL && FileManager.default.fileExists(atPath: destination.path) {
                let output = try runInstallCommand("/usr/bin/codesign", ["-d", "-r-", destination.path])
                guard let line = output.components(separatedBy: .newlines).first(where: { $0.hasPrefix("designated => ") }) else {
                    throw LocalAppReplacement.Failure("Cannot establish the installed signing requirement.")
                }
                arguments.append("-R=" + String(line.dropFirst("designated => ".count)))
            }
            arguments.append(app.path)
            _ = try runInstallCommand("/usr/bin/codesign", arguments)
            if app.standardizedFileURL == destination.standardizedFileURL {
                guard let version = Bundle(url: app)?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
                    throw LocalAppReplacement.Failure("Installed version metadata is missing.")
                }
                let output = try runInstallCommand(app.appendingPathComponent("Contents/MacOS/macos-widgets-stats-from-website").path, [])
                guard output.hasPrefix("macos-widgets-stats-from-website CLI v" + version + "\n") else {
                    throw LocalAppReplacement.Failure("Installed CLI startup/version check failed.")
                }
            }
        },
        copy: { source, target in _ = try runInstallCommand("/usr/bin/ditto", [source.path, target.path]) },
        beforeReplacement: {
            for path in [destination.path, "/Applications/MacosWidgetsStatsFromWebsite.app"] {
                _ = try? runInstallCommand("/usr/bin/pkill", ["-f", path + "/Contents/MacOS/MacosWidgetsStatsFromWebsite"])
            }
            Thread.sleep(forTimeInterval: 1) // Existing build.sh termination wait; no additional delay. — GPT-6.1 Sol
        }
    )
    try replacement.install(from: URL(fileURLWithPath: CommandLine.arguments[1]).standardizedFileURL)
} catch {
    fputs("install-local-app: \(error)\n", stderr)
    exit(1)
}
#endif
