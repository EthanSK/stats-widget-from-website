import Foundation
import Darwin

// Exercise the production transaction on tiny disposable directories, never
// the production CLI, signing tools, or installed app. — GPT-6.1 Sol
func fixture(_ root: URL, phase: String = "") throws -> LocalAppReplacement {
    let files = FileManager.default
    let applications = root.appendingPathComponent("Applications")
    let personal = root.appendingPathComponent("PersonalApplications")
    try files.createDirectory(at: applications, withIntermediateDirectories: true)
    try files.createDirectory(at: personal, withIntermediateDirectories: true)
    let replacement = LocalAppReplacement(
        destination: applications.appendingPathComponent("fixture.app"),
        stateDirectory: root.appendingPathComponent("state"),
        applicationsDirectories: [applications, personal, URL(fileURLWithPath: "/Applications"), files.homeDirectoryForCurrentUser.appendingPathComponent("Applications")],
        validate: { app in
            guard ["old", "new"].contains(try String(contentsOf: app.appendingPathComponent("value"), encoding: .utf8)) else {
                throw LocalAppReplacement.Failure("Fixture validation failure")
            }
        },
        copy: { try files.copyItem(at: $0, to: $1) },
        beforeReplacement: { if phase == "before" { _exit(77) } },
        afterReplacement: { if phase == "after" { _exit(77) } }
    )
    return replacement
}

func writeBundle(_ app: URL, _ value: String) throws {
    try FileManager.default.createDirectory(at: app, withIntermediateDirectories: true)
    try Data(value.utf8).write(to: app.appendingPathComponent("value"))
}

func contents(_ app: URL) throws -> String { try String(contentsOf: app.appendingPathComponent("value"), encoding: .utf8) }

func expect(_ condition: @autoclosure () throws -> Bool) throws {
    guard try condition() else { throw LocalAppReplacement.Failure("Fixture assertion failed") }
}

func expectFailure(_ operation: () throws -> Void) throws {
    do { try operation() }
    catch { return }
    throw LocalAppReplacement.Failure("Expected a refusal")
}

func stagingRoot(_ fixtureRoot: URL) throws -> URL {
    let data = try Data(contentsOf: fixtureRoot.appendingPathComponent("state/transaction.json"))
    guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any], let path = object["root"] as? String else {
        throw LocalAppReplacement.Failure("Invalid fixture journal")
    }
    return URL(fileURLWithPath: path)
}

func interrupt(_ root: URL, phase: String) throws {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
    process.arguments = ["interrupt", phase, root.path]
    try process.run()
    process.waitUntilExit()
    guard process.terminationStatus == 77 else { throw LocalAppReplacement.Failure("Interruption fixture did not reach its boundary") }
}

func runFixture(_ name: String, _ operation: (URL, URL, LocalAppReplacement) throws -> Void) throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("stats-widget-fixture-" + UUID().uuidString)
    guard !root.path.hasPrefix("/Applications/"), !root.path.hasPrefix(FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path + "/") else { fatalError("Unsafe fixture root") }
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: root) }
    let replacement = try fixture(root)
    let source = root.appendingPathComponent("source.app")
    try writeBundle(source, "new")
    try writeBundle(replacement.destination, "old")
    try operation(root, source, replacement)
    print("PASS \(name)")
}

if CommandLine.arguments.count == 4 && CommandLine.arguments[1] == "interrupt" {
    let root = URL(fileURLWithPath: CommandLine.arguments[3])
    guard root.lastPathComponent.hasPrefix("stats-widget-fixture-"), root.path.hasPrefix(FileManager.default.temporaryDirectory.path) else { fatalError("Unsafe child fixture root") }
    try fixture(root, phase: CommandLine.arguments[2]).install(from: root.appendingPathComponent("source.app"))
    fatalError("Interruption hook was not reached")
}

do {
    try runFixture("native success and repeat; exact replacement without merge") { root, source, replacement in
        try Data("old-only".utf8).write(to: replacement.destination.appendingPathComponent("old-only"))
        try replacement.install(from: source)
        try expect(try contents(replacement.destination) == "new")
        try expect(!FileManager.default.fileExists(atPath: replacement.destination.appendingPathComponent("old-only").path))
        try replacement.install(from: source)
        try expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("state/transaction.json").path))
    }
    try runFixture("first install") { _, source, replacement in
        try FileManager.default.removeItem(at: replacement.destination)
        try replacement.install(from: source)
        try expect(try contents(replacement.destination) == "new")
    }
    try runFixture("failure before swap preserves installed app") { _, source, original in
        var replacement = original
        replacement.beforeReplacement = { throw LocalAppReplacement.Failure("Injected failure") }
        try expectFailure { try replacement.install(from: source) }
        try expect(try contents(replacement.destination) == "old")
    }
    try runFixture("partial copy failure preserves installed app and cleans owned staging") { root, source, original in
        let replacement = LocalAppReplacement(destination: original.destination, stateDirectory: original.stateDirectory,
            applicationsDirectories: original.applicationsDirectories, validate: original.validate,
            copy: { _, target in
                try writeBundle(target, "new")
                throw LocalAppReplacement.Failure("Interrupted copy")
            })
        try expectFailure { try replacement.install(from: source) }
        try expect(try contents(replacement.destination) == "old")
        try expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("state/transaction.json").path))
    }
    try runFixture("invalid candidate refuses before staging or termination") { _, source, original in
        try Data("invalid".utf8).write(to: source.appendingPathComponent("value"))
        var replacement = original
        var terminationReached = false
        replacement.beforeReplacement = { terminationReached = true }
        try expectFailure { try replacement.install(from: source) }
        try expect(!terminationReached)
        try expect(try contents(replacement.destination) == "old")
        try expect(!FileManager.default.fileExists(atPath: replacement.stateDirectory.appendingPathComponent("transaction.json").path))
    }
    try runFixture("post-swap validation failure restores outgoing app") { _, source, original in
        var replacement = original
        var installedCheck = false
        replacement.afterReplacement = { installedCheck = true }
        replacement = LocalAppReplacement(destination: replacement.destination, stateDirectory: replacement.stateDirectory,
            applicationsDirectories: replacement.applicationsDirectories,
            validate: { app in
                let value = try contents(app)
                if installedCheck && value == "new" { throw LocalAppReplacement.Failure("Installed validation failed") }
            },
            copy: replacement.copy, afterReplacement: replacement.afterReplacement)
        try expectFailure { try replacement.install(from: source) }
        try expect(try contents(replacement.destination) == "old")
    }
    try runFixture("failed first install restores absence") { _, source, original in
        try FileManager.default.removeItem(at: original.destination)
        var checkInstalled = false
        var replacement = LocalAppReplacement(destination: original.destination, stateDirectory: original.stateDirectory,
            applicationsDirectories: original.applicationsDirectories,
            validate: { app in
                if checkInstalled && app == original.destination { throw LocalAppReplacement.Failure("First installed validation failed") }
            }, copy: original.copy)
        replacement.afterReplacement = { checkInstalled = true }
        try expectFailure { try replacement.install(from: source) }
        try expect(!FileManager.default.fileExists(atPath: original.destination.path))
    }
    for phase in ["before", "after"] {
        try runFixture("interruption \(phase) swap reconciles on re-entry") { root, _, replacement in
            try interrupt(root, phase: phase)
            let staging = try stagingRoot(root)
            try expect(!staging.path.hasPrefix(replacement.applicationsDirectories[0].path + "/"))
            try replacement.recover()
            try expect(try contents(replacement.destination) == (phase == "after" ? "new" : "old"))
            try expect(!FileManager.default.fileExists(atPath: staging.path))
            try replacement.install(from: root.appendingPathComponent("source.app"))
        }
    }
    try runFixture("interrupted invalid new app restores previous state") { root, _, original in
        try interrupt(root, phase: "after")
        let replacement = LocalAppReplacement(destination: original.destination, stateDirectory: original.stateDirectory,
            applicationsDirectories: original.applicationsDirectories,
            validate: { app in if try contents(app) != "old" { throw LocalAppReplacement.Failure("Reject new payload") } }, copy: original.copy)
        try expectFailure { try replacement.recover() }
        try expect(try contents(replacement.destination) == "old")
    }
    for location in ["foreign.txt", "payload.noindex/foreign.txt"] {
        try runFixture("preserve foreign staging file \(location)") { root, _, replacement in
            try interrupt(root, phase: "before")
            let staging = try stagingRoot(root)
            let foreign = staging.appendingPathComponent(location)
            try Data("foreign".utf8).write(to: foreign)
            try expectFailure { try replacement.recover() }
            try expect(FileManager.default.fileExists(atPath: foreign.path))
            try expect(try contents(replacement.destination) == "old")
            try FileManager.default.removeItem(at: foreign)
            try replacement.recover()
        }
    }
    try runFixture("preserve foreign installed replacement") { root, _, replacement in
        try interrupt(root, phase: "after")
        let owned = root.appendingPathComponent("owned.app")
        try FileManager.default.moveItem(at: replacement.destination, to: owned)
        try writeBundle(replacement.destination, "foreign")
        try expectFailure { try replacement.recover() }
        try expect(try contents(replacement.destination) == "foreign")
        try FileManager.default.removeItem(at: replacement.destination)
        try FileManager.default.moveItem(at: owned, to: replacement.destination)
        try replacement.recover()
    }
    try runFixture("preserve foreign owner marker") { root, _, replacement in
        try interrupt(root, phase: "before")
        let staging = try stagingRoot(root)
        let owner = staging.appendingPathComponent("owner")
        let original = try Data(contentsOf: owner)
        try Data("foreign".utf8).write(to: owner)
        try expectFailure { try replacement.recover() }
        try expect(try String(contentsOf: owner, encoding: .utf8) == "foreign")
        try original.write(to: owner)
        try replacement.recover()
    }
    try runFixture("preserve symlinked payload") { root, _, replacement in
        try interrupt(root, phase: "before")
        let staging = try stagingRoot(root)
        let payload = staging.appendingPathComponent("payload.noindex")
        let retained = root.appendingPathComponent("retained-payload")
        try FileManager.default.moveItem(at: payload, to: retained)
        try FileManager.default.createSymbolicLink(at: payload, withDestinationURL: retained)
        try expectFailure { try replacement.recover() }
        try expect(FileManager.default.fileExists(atPath: retained.appendingPathComponent("candidate.app/value").path))
        try FileManager.default.removeItem(at: payload)
        try FileManager.default.moveItem(at: retained, to: payload)
        try replacement.recover()
    }
    try runFixture("live transaction lock refuses a second owner") { root, _, replacement in
        try FileManager.default.createDirectory(at: replacement.stateDirectory, withIntermediateDirectories: true)
        let descriptor = Darwin.open(root.appendingPathComponent("state/lock").path, O_CREAT | O_RDWR, 0o600)
        defer { Darwin.close(descriptor) }
        try expect(flock(descriptor, LOCK_EX | LOCK_NB) == 0)
        try expectFailure { try replacement.recover() }
    }
    for index in [0, 1] {
        try runFixture("refuse native staging inside Applications \(index)") { _, source, original in
            var replacement = original
            let unsafe = replacement.applicationsDirectories[index].appendingPathComponent("unsafe")
            try FileManager.default.createDirectory(at: unsafe, withIntermediateDirectories: false)
            replacement.nativeDirectory = { _ in unsafe }
            try expectFailure { try replacement.install(from: source) }
            try expect(try contents(replacement.destination) == "old")
        }
    }
    try runFixture("refuse different filesystem before replacement") { _, source, original in
        var replacement = original
        replacement.nativeDirectory = { _ in URL(fileURLWithPath: "/dev") }
        try expectFailure { try replacement.install(from: source) }
        try expect(try contents(replacement.destination) == "old")
    }
    try runFixture("native failure uses unique safe same-volume fallback") { root, source, original in
        var replacement = original
        replacement.nativeDirectory = { _ in throw LocalAppReplacement.Failure("Native allocation unavailable") }
        replacement.fallbackParents = [root]
        try replacement.install(from: source)
        try expect(try contents(replacement.destination) == "new")
        try expect(!(try FileManager.default.contentsOfDirectory(atPath: root.path)).contains(where: { $0.hasPrefix("stats-widget-install-") }))
    }
    try runFixture("no safe fallback refuses before touching installed app") { _, source, original in
        var replacement = original
        replacement.nativeDirectory = { _ in throw LocalAppReplacement.Failure("Native allocation unavailable") }
        replacement.fallbackParents = [replacement.applicationsDirectories[0], URL(fileURLWithPath: "/dev")]
        try expectFailure { try replacement.install(from: source) }
        try expect(try contents(replacement.destination) == "old")
    }
    print("All 21 disposable installer fixtures passed; signing and app/runtime actions were not invoked.")
} catch {
    fputs("Fixture failure: \(error)\n", stderr)
    exit(1)
}
