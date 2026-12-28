// Verifies account checks cannot overlap in round-robin mode, including mode
// changes while checks are in flight. Completions model real browser teardown.

import XCTest

final class BackgroundScrapeQueueTests: XCTestCase {
    func testRoundRobinWaitsForCompletionAndKeepsFIFOOrder() {
        let queue = BackgroundScrapeQueue()
        var started: [String] = []
        var finishes: [() -> Void] = []
        for account in ["first", "second", "first"] {
            queue.enqueue(profileName: account, serialized: true) { finish in
                started.append(account)
                finishes.append(finish)
            }
        }
        XCTAssertEqual(started, ["first"])
        finishes[0]()
        XCTAssertEqual(started, ["first", "second"])
        finishes[0]() // A duplicate teardown callback must not release a sibling.
        XCTAssertEqual(started, ["first", "second"])
        finishes[1]()
        XCTAssertEqual(started, ["first", "second", "first"])
        finishes[2]()
    }

    func testEnablingWaitsForAllExistingParallelChecks() {
        let queue = BackgroundScrapeQueue()
        var finishes: [() -> Void] = []
        for serialized in [false, false, true, false] {
            queue.enqueue(profileName: "account", serialized: serialized) { finishes.append($0) }
        }
        XCTAssertEqual(finishes.count, 2)
        finishes[0]()
        XCTAssertEqual(finishes.count, 2)
        finishes[1]()
        XCTAssertEqual(finishes.count, 3)
        finishes[2]()
        XCTAssertEqual(finishes.count, 4)
        finishes[3]()
    }

    func testSynchronousFailureDoesNotStallTheQueue() {
        let queue = BackgroundScrapeQueue()
        var completions = 0
        for _ in 0..<10 {
            queue.enqueue(profileName: "account", serialized: true) { finish in
                completions += 1
                finish()
            }
        }
        XCTAssertEqual(completions, 10)
    }

    func testExistingPreferencesEnableRoundRobinWithoutLosingSettings() throws {
        let old = Data(#"{"notificationChannels":{"macosNative":false},"snapshotConcurrencyCap":3}"#.utf8)
        let preferences = try JSONDecoder().decode(AppPreferences.self, from: old)
        XCTAssertTrue(preferences.singleBackgroundBrowserMode)
        XCTAssertFalse(preferences.notificationChannels.macosNative)
        XCTAssertEqual(preferences.snapshotConcurrencyCap, 3)
    }

    func testExplicitOptOutSurvivesSavingAndReloading() throws {
        let preferences = AppPreferences(singleBackgroundBrowserMode: false)
        let saved = try JSONEncoder().encode(preferences)
        XCTAssertEqual(try JSONDecoder().decode(AppPreferences.self, from: saved), preferences)
    }

    func testBrowserTurnLocksAcrossIndependentDescriptorsAndReleasesOnCompletion() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        setenv("MACOS_WIDGETS_STATS_TEST_CONTAINER", directory.path, 1)
        defer {
            unsetenv("MACOS_WIDGETS_STATS_TEST_CONTAINER")
            try? FileManager.default.removeItem(at: directory)
        }
        var lease: ChromeBrowserProfile.BackgroundBrowserLease? = try .init()
        let descriptor = open(directory.appendingPathComponent(".background-browser.lock").path, O_RDWR)
        XCTAssertGreaterThanOrEqual(descriptor, 0)
        defer { close(descriptor) }
        XCTAssertEqual(flock(descriptor, LOCK_EX | LOCK_NB), -1)
        XCTAssertEqual(errno, EWOULDBLOCK)
        lease = nil
        XCTAssertNil(lease)
        XCTAssertEqual(flock(descriptor, LOCK_EX | LOCK_NB), 0)
        flock(descriptor, LOCK_UN)
    }

    func testCancelledWorkCannotPrepareAnotherAccountBrowser() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        setenv("MACOS_WIDGETS_STATS_TEST_CONTAINER", directory.path, 1)
        defer {
            unsetenv("MACOS_WIDGETS_STATS_TEST_CONTAINER")
            try? FileManager.default.removeItem(at: directory)
        }
        let completed = expectation(description: "cancelled before touching browser accounts")
        ChromeBrowserProfile.shared.prepareSingleBackgroundBrowser(profileName: "cancelled-test", canStart: { false }) { result in
            switch result {
            case .success: XCTFail("cancelled work must not get a browser turn")
            case .failure(let error): XCTAssertTrue(error is CancellationError)
            }
            completed.fulfill()
        }
        wait(for: [completed], timeout: 3)
    }

    func testBrowserLookupIgnoresOtherProfilesAndHelpersAndKeepsFirstParent() {
        let directory = URL(fileURLWithPath: "/Test Data/Account A/user-data")
        let flag = "--user-data-dir=\(directory.path)"
        let listing = """
            43 /Applications/Chromium --user-data-dir=/Test Data/Account B/user-data
            44 Chromium Helper --type=renderer \(flag)
        malformed Chromium \(flag)
            45 Chromium \(flag) --type=gpu-process
        """
        XCTAssertNil(ChromeBrowserProfile.dedicatedBrowserPID(in: listing, userDataDirectory: directory))
        let withParents = listing + "\n   46\tChromium \(flag)\n47 Chromium --headless \(flag)\n"
        XCTAssertEqual(ChromeBrowserProfile.dedicatedBrowserPID(in: withParents, userDataDirectory: directory), 46)
    }

    func testBrowserLookupReflectsEachFreshListingDuringHandover() {
        let directory = URL(fileURLWithPath: "/Test Data/Café/user-data")
        let unrelated = String(repeating: "  101 unrelated\n", count: 1_000)
        let parent = "  202 Chromium --headless --user-data-dir=\(directory.path)"
        let probes: [(String, pid_t?)] = [(unrelated, nil), (unrelated + parent, 202), ("", nil), (unrelated, nil)]
        for (listing, expected) in probes {
            XCTAssertEqual(ChromeBrowserProfile.dedicatedBrowserPID(in: listing, userDataDirectory: directory), expected)
        }
    }

    func testHandoffWaitsForTheProcessAfterItsReadySignal() throws {
        // Model CDP closing before cleanup finishes, including a real process
        // outliving the old 1.5-second cutoff. — GPT-6.3 Astra
        for delay in [0.2, 2.2] {
            try withClosingBrowser(delay) { pid in
                let started = DispatchTime.now()
                XCTAssertTrue(ChromeBrowserProfile.shared.backgroundBrowserExited(pid: pid, directory: testDirectory))
                XCTAssertLessThan(DispatchTime.now(), started + delay + 2)
                XCTAssertEqual(kill(pid, 0), -1)
            }
        }
    }

    func testHandoffLetsTrackedBrowserFinishSavingAfterDisconnect() {
        for tracked in [false, true] {
            for reachable in [false, true] {
                for connected in [false, true] {
                    let original = connected || tracked || !reachable
                    XCTAssertEqual(ChromeBrowserProfile.needsTerminationFallback(
                        waitsForParentExit: false, reachableAtStart: reachable,
                        stillReachable: connected, trackedStillRunning: tracked
                    ), original)
                    XCTAssertEqual(ChromeBrowserProfile.needsTerminationFallback(
                        waitsForParentExit: true, reachableAtStart: reachable,
                        stillReachable: connected, trackedStillRunning: tracked
                    ), connected || !reachable)
                }
            }
        }
    }

    func testTimeoutFallbackRejectsReplacementsAndVisibleParents() {
        let argument = "--user-data-dir=\(testDirectory.path)"
        func matches(_ listing: String) -> Bool {
            ChromeBrowserProfile.isSameHeadlessChild(pid: 123, directory: testDirectory, listing: listing)
        }
        XCTAssertTrue(matches("123 Chromium --headless \(argument)"))
        XCTAssertFalse(matches("123 Chromium \(argument)"))
        XCTAssertFalse(matches("456 Chromium --headless \(argument)"))
        XCTAssertFalse(matches("123 Chromium --headless --user-data-dir=/different"))
        XCTAssertFalse(matches("123 Chromium --headless --type=renderer \(argument)"))
        XCTAssertFalse(matches(""))
    }

    func testHandoffRejectsStuckBrowserWithoutKillingIt() throws {
        try withClosingBrowser(10) { pid in
            XCTAssertFalse(ChromeBrowserProfile.shared.backgroundBrowserExited(pid: pid, directory: testDirectory, timeout: 0.1))
            XCTAssertEqual(kill(pid, 0), 0)
        }
    }

    func testHandoffRechecksProfileAfterExitAndRejectsUnavailableListing() throws {
        try withClosingBrowser(0.1) { pid in
            let manager = ChromeBrowserProfile.shared
            let replacement = "  123 Chromium --user-data-dir=\(testDirectory.path)"
            XCTAssertFalse(manager.backgroundBrowserExited(pid: pid, directory: testDirectory) { replacement })
            XCTAssertFalse(manager.backgroundBrowserExited(pid: pid, directory: testDirectory) { nil })
            XCTAssertTrue(manager.backgroundBrowserExited(pid: pid, directory: testDirectory) { "  456 unrelated" })
        }
    }

    func testHandoffUsesTheParentsOwnHeadlessFlag() {
        let listing = """
          41 Chromium --user-data-dir=\(testDirectory.path)
          42 Chromium --user-data-dir=\(testDirectory.path) --headless --type=renderer
        """
        let parent = ChromeBrowserProfile.dedicatedBrowser(in: listing, userDataDirectory: testDirectory)
        XCTAssertEqual(parent?.pid, 41)
        XCTAssertEqual(parent?.headless, false)
    }

    private let testDirectory = URL(fileURLWithPath: "/test/Browser/Closing Account")

    func testHandoffSurvivesInvalidUTF8InUnrelatedArguments() {
        let directory = URL(fileURLWithPath: "/test/Browser/Café/user-data")
        var data = Data("  111 unrelated ".utf8)
        data.append(0xff)
        data.append(contentsOf: "\n  222 Chromium --user-data-dir=\(directory.path) --headless\n".utf8)
        let listing = ChromeBrowserProfile.decodeProcessListing(data)
        XCTAssertEqual(ChromeBrowserProfile.dedicatedBrowserPID(in: listing, userDataDirectory: directory), 222)
        XCTAssertNil(ChromeBrowserProfile.dedicatedBrowserPID(in: listing, userDataDirectory: testDirectory))
    }

    private func withClosingBrowser(_ delay: TimeInterval, check: (pid_t) -> Void) throws {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "printf ready; exec /bin/sleep \(delay)"]
        process.standardOutput = output
        try process.run()
        defer {
            if process.isRunning { process.terminate() }
            process.waitUntilExit()
        }
        XCTAssertEqual(output.fileHandleForReading.readData(ofLength: 5), Data("ready".utf8))
        check(process.processIdentifier)
    }
}
