//
//  DueScrapePlanner.swift
//  MacosWidgetsStatsFromWebsiteShared
//
//  Pure due-candidate selection shared by the app scheduler and CLI.
//

import Foundation

enum DueScrapePlanner {
    struct Plan {
        var candidates: [Tracker]
        var configuredCount: Int
        var skippedIncompleteCount: Int
    }

    /// An explicit Refresh Now or Scrape Trackers Now is one attempt.
    /// Background refreshes never enter this path. An incomplete tracker
    /// must not stop a different, ready tracker from refreshing.
    static func requestedRefresh(
        trackers: [Tracker], selected: UUID?, permitted: Bool, running: Set<UUID>,
        start: (UUID) -> Void
    ) -> String? {
        guard permitted else {
            return "Refresh paused to free up memory. Try again when memory use drops."
        }
        let targets = trackers.filter { selected == nil || $0.id == selected }
        guard !targets.isEmpty else {
            return selected == nil ? "Add a tracked value before refreshing." : "That tracked value is gone. Select another one."
        }
        let ready = targets.filter(\.isScrapeReady)
        guard !ready.isEmpty else {
            return "Choose a value on the website before refreshing."
        }
        let available = ready.filter { !running.contains($0.id) }
        guard !available.isEmpty else {
            return "Refresh already in progress. Wait for it to finish."
        }
        available.forEach { start($0.id) }
        return nil
    }

    static func plan(
        configuration: AppConfiguration,
        readings: [String: TrackerReading],
        now: Date = Date(),
        force: Bool
    ) -> Plan {
        let scrapeReadyTrackers = configuration.trackers.filter(\.isScrapeReady)
        let candidates: [Tracker]
        if force {
            candidates = scrapeReadyTrackers
        } else {
            candidates = scrapeReadyTrackers.filter { tracker in
                let reading = readings[tracker.id.uuidString]
                return ScrapeDuePolicy.isDue(tracker: tracker, reading: reading, now: now)
            }
        }

        return Plan(
            candidates: candidates,
            configuredCount: configuration.trackers.count,
            skippedIncompleteCount: configuration.trackers.count - scrapeReadyTrackers.count
        )
    }
}
