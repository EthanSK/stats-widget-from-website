# Learnings

Per-repo institutional memory for fixes. Every entry below is a real bug we hit + how we solved it. Check this file BEFORE attempting a same-looking fix.

Maintained by the `learnings` skill — see `~/.claude/skills/learnings/skill.md`.

## Format

Each entry looks like:

```
---
**Date:** YYYY-MM-DDTHH:MM:SSZ
**Trigger:** <voice N / message snippet / null>
**Symptom:** <what was visible>
**Root cause:** <what we actually found>
**Fix:** <file:line + short prose + commit SHA>
**Guard:** <test / lint / watchdog / comment that prevents regression — or 'none'>
---
```

## Entries

---
**Date:** 2026-12-28T17:30:37Z
**Trigger:** A signed upgrade missed a reading while switching accounts.
**Symptom:** Round robin returned EBUSY after a clean browser disconnect. This also happened before the profile lookup optimization.
**Root cause:** The process can outlive the debugging connection by more than the former 1.5-second cleanup allowance. A 2.6-second disposable parent reproduced three failures in three attempts on 0.21.102.
**Fix:** ChromeBrowserProfile.backgroundBrowserExited in 0.21.104 waits for the parent exit event under the existing lease and checks a fresh process listing. A stuck parent or an unavailable listing still blocks the next turn.
**Guard:** BackgroundScrapeQueueTests covers slow shutdown, stuck and replaced parents, and missing process data. Check real browser handover separately with two disposable accounts and a visible login open.
---

---
**Date:** 2026-12-28
**Trigger:** Round-robin browser lookup performance
**Symptom:** Checking inactive profiles repeatedly parsed every unrelated process.
**Root cause:** Browser lookup split the entire process listing and parsed each PID before checking the profile argument.
**Fix:** In `ChromeBrowserProfile.dedicatedBrowserPID`, find the next matching argument and parse only that line. Keep a fresh process listing for each probe, including the post-exit check. A separate full-string check followed by scanning every line again was slower for late matches in the comparison.
**Guard:** `BackgroundScrapeQueueTests` covers missing profiles, helper processes, the first valid parent and changing listings. Compare both early and late matches when measuring this path.

(newest first)

---
**Date:** 2026-12-24
**Trigger:** Restore Fable remaining.
**Symptom:** The Claude weekly total refreshed, but Fable stopped updating.
**Root cause:** Two promotional dialog buttons also used `aria-expanded=false` inside the weekly section. Three candidates tripped the single-button guard even though the Fable meter was still available.
**Fix:** In `SelectorExtraction.swift`, exclude popup triggers before requiring exactly one inline disclosure. Keep the saved Fable meter and reset selectors. A missing meter must never silently become a zero or the weekly total.
**Guard:** Test the disclosure with both promotions, a popup by itself and ambiguous inline buttons. On a fresh usage page verify the expanded meter and its own reset text.
---

---
**Date:** 2026-11-21
**Trigger:** The 0% Gemini widget returned to a long clipped sentence; the weekly card showed the same short reset.
**Root cause:** At exhaustion Google adds a second sentence about credits, and the weekly card explicitly substitutes the blocked 5-hour window. The original formatter rejected the extra sentence, while the weekly caption lost the window's identity. A line limit alone also does not reserve vertical room in a small widget.
**Fix:** Parse the reset's first sentence, label the substituted 5-hour reset, and give secondary text up to three lines with its full vertical height and layout priority.
**Guard:** The two observed exhausted-state sentences are covered by ValueDisplayOptionsTests. Verify the installed 0% caption, weekly window label and a real three-line caption in the small desktop widget.
---


---
**Date:** 2026-11-21
**Trigger:** Gemini's reset description was selected correctly, but the small desktop widget showed only “You have used so…”.
**Fix:** Format reset-labelled secondary values at display time, extracting the full English duration into “Resets in 3h 44m”. Keep readings.json verbatim and pass existing date captions and unrecognised wording through unchanged. Binding a valid selector alone does not prove the useful part fits in a widget.
**Guard:** ValueDisplayOptionsTests covers both observed Gemini sentences, singular units, minutes/seconds, Claude's date caption, missing values and non-reset captions. Check the actual placed widget after installation.
---

---
**Date:** 2026-11-15T22:12:00Z
**Trigger:** Live qualification of all configured trackers after the 0.21.93 install.
**Symptom:** A provider's usage page had multiple limits, changed period names, and a loading shell that matched Identify's short positional CSS. A successful scrape could therefore contain a different period's percentage or a loading message.
**Fix:** Re-identify each account's actual limit, preserve tracker/widget UUIDs, and constrain positional percentage selectors to the rendered progress-bar container. Use the matching reset span from the same container. Match each label to the period the account actually exposes; different accounts can show weekly or monthly limits.
**Guard:** Require fresh timestamps, a numeric value, correct account/period/remaining transform, healthy reset lines, and actual widget consumption. status=ok and nonempty text alone are insufficient. The live progress-anchored selector excluded the loading shell and returned the intended percentage and reset text. Normal disk execution passed the public browser smoke check after the removable-disk attempt timed out; retain that distinction when diagnosing a slow probe.
---


---
**Date:** 2026-11-15T21:33:00Z
**Trigger:** Installing and force-refreshing the public 0.21.92 build.
**Symptom:** Signed/notarized app and CLI started, but the bundled Chromium 160 renderer crashed on Page.enable. Local 0.21.91 had used a cached Chromium 153.
**Root cause:** fetch-chromium.sh accepted any launchable cache and otherwise followed Google's moving LAST_CHANGE marker, so local and CI builds could ship different unqualified browsers.
**Fix:** CHROMIUM_REVISION pins the verified Apple Silicon snapshot 1677346; both fetch and cache validation use it. Release CI requires the signed browser to enable Page/Runtime and execute JavaScript in an isolated disposable profile before notarization.
**Guard:** Check the actual downloaded browser revision and renderer, not just GUI/CLI startup and signature. Chromium upgrades require live account scrape checks. Intel builds remain outside the current arm64-only project support.
---

---
**Date:** 2026-11-15T21:33:00Z
**Trigger:** Ethan selected Fable remaining to replace the obsolete Claude Ultra session limit.
**Symptom:** Claude's new usage page removed the session cap and changed its selectors. Fable is mounted only after opening This week. Generic percentage fallback returned the weekly total or Claude Code product share instead.
**Fix:** Use the observed pace-week selector for weekly and pace-week-scoped for Fable. Selector validation opens only claude.ai's observed pace-week-toggle once per page for the scoped selector, reusing normal polling. The scoped Fable selector cannot fall back to another percentage. Keep the existing tracker UUID so widget bindings survive.
**Guard:** JavaScriptCore regression cases cover the correct Fable value, no repeated toggle while mounting, and no toggle for weekly or another site; verify real fresh pages against the usage UI.
---

---
**Date:** 2026-11-15T18:20:00Z
**Trigger:** Verifying the actual 0.21.91 public download after local installation and successful release CI.
**Symptom:** The ZIP contained the GUI executable but no standalone macos-widgets-stats-from-website helper. Local builds included it, so local token-access checks passed while the public package was incomplete.
**Root cause:** The GUI archive scheme does not build/embed the separate CLI scheme. sign-release.sh's optional CLI branch and deep signature verification cannot detect a missing executable.
**Fix:** Release CI builds the CLI without signing, embeds it in the archive before the existing inside-out Developer ID signing pass, and requires it to exist and report the app's version after distribution copy. The existing archive, notarization, Sparkle signing and appcast flow remain intact.
**Guard:** Inspect the actual public ZIP for helper presence, group entitlements, version and native startup; a successful CI run or valid GUI signature alone does not prove package completeness. Use lightweight canonical tags with the current SHA-based duplicate-run guard; annotated tag objects do not compare directly with the commit SHA.
---

---
**Date:** 2026-11-15T17:55:00Z
**Trigger:** Ethan reported repeated password prompts after the signing-key approval was saved.
**Symptom:** securityd recorded four prompts for the installed command-line helper reading the mcp-secret item. The codesign key was a different item. A process snapshot missed the prompts because SecurityAgent had already exited after Ethan answered.
**Root cause:** startSocketServer rotates the token on every host launch. KeychainHelper saved it by SecItemDelete followed by SecItemAdd, discarding saved helper access approvals. The current item’s Access Control list already showed both the host and helper after a user approval; the next launch would discard that list again.
**Fix:** Update the existing value with SecItemUpdate; create an item only when none exists. Keep the account, service, access-group fallback, new-item accessibility and per-launch token rotation unchanged. Never expose or copy the token as a workaround.
**Guard:** An isolated native-keychain test verifies the persistent item reference survives rotation while the value changes. Verify repeated reads by the signed installed CLI and a host restart before claiming the saved approval persists. A clean signing batch alone does not test app-token access.
---

---
**Date:** 2026-11-15T17:43:00Z
**Trigger:** Real account-switch verification of the round-robin mode.
**Symptom:** The next account failed with Resource busy even though Chromium's CDP port was already closed. Activity logs showed the old parent process exiting one second later.
**Root cause:** Browser.close and the existing terminateHeadlessInstance completion guarantee CDP shutdown, not completion of browser process/profile cleanup.
**Fix:** Capture the previous dedicated browser PID and reuse waitForProcessExit before the final no-parent check. Keep the cross-process lease held through this real shutdown work; never launch a sibling while the old parent survives. Retain visible-browser exemptions and the existing emergency-memory permit checks.
**Guard:** A subprocess regression test distinguishes a ready/connection signal from process exit. The installed final build must complete a real cross-account scrape without overlap or Resource busy.
---

---
**Date:** 2026-11-15T17:36:00Z
**Trigger:** Frozen stats readings and a requested default round-robin browser mode.
**Symptom:** The widget could read old data while the Release host reported all seven readings absent and could not persist checks.
**Root cause:** The profile-free Release host lacked membership of its own macOS app group. macOS 15+ app-data protection applies even without App Sandbox. The v0.21.31 experiment removed app groups and Keychain Access Groups together, so its claim that both always need a profile was not isolated.
**Fix:** Restore only the existing TEAM-ID-prefixed group entitlement on host and release CLI. Keep Keychain Access Groups absent and retain its established default-group fallback. Apple's documentation explicitly permits this macOS group format without a profile: https://developer.apple.com/documentation/xcode/accessing-app-group-containers. A Developer-ID-signed profile-free probe read all seven saved readings; installed 0.21.89 then saved new successes and the existing widget configurations consumed them. Resetting TCC and changing only the container creator did not fix access; original metadata was restored. Ordinary builds no longer reset app-data authorization.
**Guard:** Verify signed host/CLI group membership, absence of profile-gated Keychain Access Groups, real host persistence, and widget consumption. Do not infer that a hand-built path bypasses app-data protection. The historical v0.21.31 no-group guard below is superseded for TEAM-ID-prefixed macOS groups.

---

---
**Date:** 2026-11-15T17:06:25Z
**Trigger:** Preserving the installed app while adding round-robin account checks.
**Symptom:** Main at cbe624a lacks the memory-exhaustion safeguard shipped locally as 0.21.86 from the uncommitted stats-memory-relief working copy. A main-based replacement omitted it.
**Fix:** Restored EmergencyMemoryRelief and its scheduler, browser-launch, CLI and MCP guards from the installed baseline; integrated permit invalidation with queued checks. Keep its command-free root relay and user-visible browser protections unchanged.
**Guard:** Match the actual installed feature set to the selected source before replacement, including uncommitted installation worktrees. The get_status memoryRelief field is one observable baseline check. A round-robin job cancelled during exhaustion must release its queue turn without recording a failed reading or launching another profile.
---

---
**Date:** 2026-08-11T16:48:07Z
**Trigger:** Ethan task 2026-08-11: explain why `chatgpt 2 weekly` and `chatgpt 3 weekly` simultaneously changed to needs-attention dashes while the other ChatGPT widgets continued updating
**Symptom:** Both isolated-account widgets rendered a red dash and the generic truncated footer `Selector needs...`; the default ChatGPT tracker and account 4 still returned current percentages from the same analytics URL with the same primary selector.
**Root cause:** This was not selector drift. Live scrapes for browser accounts 2 and 3 were redirected from `/codex/cloud/settings/analytics` to the logged-out `https://chatgpt.com/` homepage, where `loginLikely=true`; the store classified both as `Login required`. Their current readings had no value, timestamp, secondary value, or sparkline, so the widgets correctly rendered a dash. Account 4 continued to scrape `100%` successfully with the identical selector. Retained activity logs show both isolated sessions failing from at least 07:04 UTC, but no browser-account removal, profile reset, or cookie-clear event, so the reason those two ChatGPT sessions stopped authenticating is not established by the app evidence.
**Fix:** Ethan restored the two live sessions through Website Login 2 and Website Login 3. In source, `TrackerReading.failureHeadline` now derives the same short label from `TrackerFailureKind` that the main app uses, and `SingleBigNumberTemplate.footerText` renders it for broken widgets. Login walls therefore show `Login required`; genuine selector misses show `Element not found`; timeouts and unknown errors retain their own classifications instead of being mislabeled as selector failures.
**Commit:** pending
**Guard:** When several same-URL trackers fail together, compare their exact `browserProfile`, final URL, `loginLikely`/`challengeLikely` classification, and a same-selector control profile before editing selectors. Do not infer that isolated browser sessions were cleared merely because several are logged out; require a logged reset/removal or storage evidence. `AutoRepairGateTests.testFailureHeadlineDistinguishesLoginFromSelectorFailure` pins the visible distinction, and the widget-extension build must consume the shared headline successfully.

---
**Date:** 2026-08-08T12:21:51Z
**Trigger:** Ethan task 2026-08-08: compare the missing reset line on `chatgpt 2 weekly` with the visible reset lines and the `chatgpt 3 weekly` needs-attention state using the app-owned browser sessions
**Symptom:** All three trackers use `https://chatgpt.com/codex/cloud/settings/analytics` and the same primary/secondary selectors, yet account 2 showed `100%` with no reset line, account 4 showed a reset line, and account 3 showed an old reset line despite being broken.
**Root cause:** Live inspection of the exact isolated browser profiles proved the route is the same but the rendered DOM is account-state dependent. Account 2's weekly-usage article contained only `100% remaining`; ChatGPT omitted the reset element entirely, so `div:nth-child(3) > span:nth-child(1)` correctly matched zero elements. Account 4's article contained `60% remaining` plus `Resets Aug 14, 2026 3:50 PM`, and the same selector matched it. Account 3 redirected from analytics to the logged-out ChatGPT account chooser. The apparent widget inconsistency comes from two different persistence paths: `recordFailure` preserves prior `secondaryValues`, while a successful primary scrape initializes a fresh secondary map and replaces a missing secondary value with an error-only `TrackerSecondaryValue`, discarding its last successful text.
**Fix:** No code fix was applied. The current missing reset line at 100% accurately reflects the live page. If product behavior should retain it, merge a failed secondary scrape with the last successful secondary value and mark that sub-value stale; do not treat the missing conditional DOM element as a broken primary tracker. The live account-3 session was repaired by selecting its exact saved ChatGPT account, reopening Codex Analytics, and running a manual tracker refresh. The scrape completed in 99 ms with primary `0%`, the reset date, `status: ok`, no error, and failure count zero; WidgetKit then loaded the fresh reading. The temporary visible Chromium sessions for accounts 2, 3, and 4 were closed afterward, leaving only the app's normal default headless profile.
**Commit:** not applicable — live browser-session repair and investigation only
**Guard:** When identical selectors behave differently across browser accounts, compare the exact profile, final URL, visible article text, and selector match count before changing the selector. Test all four combinations independently: primary success plus secondary success, primary success plus secondary missing, transient full-page failure, and login redirect; explicitly decide whether stale secondary text should be preserved or hidden in each case.

---
**Date:** 2026-08-07T15:18:01Z
**Trigger:** Ethan task 2026-08-07: the second ChatGPT weekly desktop item displayed "chatgpt weekly" while the third displayed "chatgpt 3 weekly"
**Symptom:** The saved desktop-widget configuration named `chatgpt weekly 2` rendered the original tracker's title and reset date instead of `chatgpt 2 weekly`, while the independently configured third-account widget rendered correctly.
**Root cause:** This was persisted configuration drift, not WidgetKit title formatting or a stale timeline. Widget configuration `CD46161B-E109-4FA3-8B06-FACD40A2EF11` had been rebound from the second-account tracker `0242D292-8BBF-42DD-8EFA-7C1EE5C34583` to the original tracker `5FA70D26-68BC-4856-A95F-7A9B7796BFD5`. Small widgets intentionally resolve `WidgetConfiguration.trackerIDs` and display the resulting canonical `tracker.name`, so the wrong binding duplicated both the title and reading. Retained 2026-08-02 task evidence confirmed the same configuration ID was previously bound correctly; the activity log could not identify the later writer because configuration-save events record counts but not field-level before/after values.
**Fix:** Used the installed app's MCP `update_widget_configuration` path to change only that configuration's `trackerIDs[0]` back to `0242D292-8BBF-42DD-8EFA-7C1EE5C34583`, preserving its name, template, secondary-element binding, display flags, all trackers, accounts, and every other widget configuration. Requested the normal timeline reload; the next `TimelineProvider.getTimeline` event selected `0242D292-8BBF-42DD-8EFA-7C1EE5C34583` with status `ok`.
**Commit:** not applicable — live configuration repair only
**Guard:** When a small widget title or secondary text unexpectedly duplicates another widget, compare the placed configuration ID, its persisted `trackerIDs`, and `TimelineProvider.getTimeline selectedTrackerIDs` before changing rendering code or restarting WidgetKit. A configuration name is only the picker identity; the small-widget body title is the bound tracker's canonical name. For future provenance, consider logging redacted per-widget binding changes rather than configuration counts alone.

---
**Date:** 2026-08-05T17:37:00Z
**Trigger:** Ethan task 2026-08-05: the full-width Identify setup banner could cover top-of-page controls
**Symptom:** The blue Identify instructions remained full-width while the user logged in or navigated during tracker/widget setup, visually obscuring website content at the top of the page even though the banner surface already passed pointer events through.
**Root cause:** The injected overlay had no compact presentation state. Adding a control is not sufficient by itself after `Start`: the picker listens for clicks on `document` in the capture phase, which runs before the control's target listener and can capture the overlay button as the selected website element unless overlay descendants are explicitly excluded.
**Fix:** v0.21.85 adds a labelled collapse/expand button that reduces the banner to a 32-by-28-CSS-pixel top-centre blue tab without changing `inspectionActive`. Visual QA rejected the initial top-right placement because it still covered a conventional Settings/profile action; centring the tab keeps common left navigation and right account controls clear. Both expanded and collapsed states retain the existing banner DOM marker so polling does not mistake the compact overlay for a disappeared overlay and re-inject it. Active mousemove/click handlers ignore banner descendants, allowing the toggle to work without becoming the selected element.
**Commit:** pending
**Guard:** `IdentifyElementRegressionTests.testInspectOverlayBannerCollapsesAndExpandsWithoutCapturingItsToggle` executes the injected JavaScript against a minimal DOM, verifies passive collapse/restore and active collapse, and asserts the toggle is never written to `__statsWidgetPicked`. Keep the structural marker/accessibility assertions alongside it.

---
**Date:** 2026-08-02T00:59:22Z
**Trigger:** Ethan task 2026-08-02: desktop widgets showed stale/broken values while Tracked Values showed fresh successful readings
**Symptom:** All five desktop widgets stayed frozen on 18:49/18:50 values and two kept showing "needs attention" even after `readings.json` had fresh 01:50-01:53 local successes with every primary tracker at `status: ok`. The host logged successful `WidgetCenter.reloadTimelines` calls, but the extension did not receive a corresponding `TimelineProvider.getTimeline` call.
**Root cause:** WidgetKit refresh requests were being generated far above the budget the code itself documents. The extension's `.after(5 minutes)` timeline policy queried all five configurations (seven provider calls per normal cycle because two configurations were queried twice), while each staggered scrape completion also scheduled a reload through a coalescing window of only five seconds. Because per-profile scrape starts are intentionally staggered by at least 15 seconds and failures can run for 30-60 seconds, that window does not coalesce a tracker cycle. The observed run produced 146 provider calls from 18:20-18:56 UTC, then zero provider calls for the next six hours despite 10-17 host reload requests per hour. The extension process was alive and idle, proving that WidgetKit had stopped invoking the provider rather than the provider hanging; refresh-budget throttling after the excessive timeline traffic is the strongest explanation, although macOS emitted no explicit budget-denial log to confirm its internal decision. The old red warnings came from a real earlier scrape-failure episode in which embedded Chromium landed on `chrome-error://chromewebdata/`, but all primary selectors had recovered by the time of diagnosis. A separate unbound secondary selector on `chatgpt 2 weekly` still returned `Selector did not match`; it did not affect the primary 100% reading or the placed widget.
**Fix:** Not applied in this read-only investigation. A future fix should make the fallback timeline cadence match the approximately 30-minute data cadence and coalesce automatic widget reloads across a complete staggered scrape cycle (or enforce a budget-aware minimum interval), while keeping explicit interactive refresh responsive. Do not treat a five-second debounce as cycle-level coalescing.
**Commit:** not applicable — investigation only
**Guard:** Add scheduler/timeline tests that simulate five staggered trackers and cap automatic widget invalidations to a budget-safe rate. Keep diagnostics that compare host `widget-reload` requests with extension `TimelineProvider.getTimeline` callbacks so a host/WidgetKit divergence is directly visible. Recovery verification on 2026-08-02 restarted `chronod`, Dock, and Notification Center; all respawned, the widget extension relaunched, and the host accepted an explicit `reloadAllTimelines`, but no provider callback followed even with the placed widgets visibly rendering on the active desktop. Treat process restart as an attempted cache reset, not proof of fresh widgets; require a new provider log and updated rendered timestamp.

---
**Date:** 2026-07-21T01:10:00Z
**Trigger:** Ethan task 2026-07-21: make Trackers, Widgets, and the many settings tabs safe and obvious for a brand-new user
**Symptom:** A fresh install could silently skip onboarding, and the first visible window exposed product-internal nouns, several equal-weight tabs, manual tracker/widget setup, and truncated sidebar labels without showing the end-to-end path from webpage to desktop.
**Root cause:** App initialization checked for an existing configuration only after the default-hook backfill had already persisted an empty configuration. The preferences window also treated every feature as primary navigation, remembered arbitrary prior UserDefaults state, and had no shared journey model or calm landing page.
**Fix:** v0.21.84 captures first-launch state before hook backfill, adds a Home journey/checklist and a three-step guided flow, creates the first tracked value and desktop-widget configuration together, surfaces the website-login picker immediately before browser selection, replaces beginner-facing Tracker/Widget Configuration/Browser Account language with Tracked Value/Desktop Widget/Website Login, hides diagnostics and automation under Advanced, adds contextual empty states and explicit macOS widget-placement instructions, widens the sidebar, and always returns from guided setup to Home.
**Commit:** pending
**Guard:** SetupJourneyTests pin every blank/partial/prepared setup state. Final verification requires the full unit suite, Debug app build, release-metadata validation, and an isolated `MACOS_WIDGETS_STATS_TEST_CONTAINER` Computer Use pass proving first launch opens the wizard and “Not now” lands on Home with untruncated setup labels.
---

---
**Date:** 2026-07-20T21:48:10Z
**Trigger:** Ethan task 2026-07-20: use the same website URL and element with three independently signed-in accounts
**Symptom:** Tracker.browserProfile already existed and background scraping used it, but every user-facing creation/Identify path hardcoded the legacy default profile, there was no account catalog or picker, and the forced-navigation cache used URL alone. Users could not deliberately create, distinguish, or manage several isolated logins, and same-URL accounts could share a false freshness watermark.
**Root cause:** browserProfile was treated as an internal storage string instead of a first-class, stable identity. UI, MCP Identify, and capture controllers never carried it end to end; display names and storage identity were not separated; per-profile lifecycle safeguards were still global in a few places.
**Fix:** v0.21.83 adds schema-v6 BrowserAccount catalog entries with immutable IDs, renameable names, deterministic badges, separate user-data directories and collision-checked CDP ports. Tracker editor/list/duplicate, preview, Identify, MCP add/update/identify, and background routing all preserve the account ID. Identify lock/drain and forced-navigation watermarks are per account. The legacy singular `MACOS_WIDGETS_STATS_CDP_PORT` development override applies only to Default so it cannot collapse additional accounts onto one endpoint. Default and unknown legacy IDs migrate without moving data. Removal is guarded by tracker references and reset/removal uses Trash.
**Commit:** pending
**Guard:** BrowserAccountTests cover v5 migration, unknown-profile preservation, v6 round-trip, account-only persistence, same-URL port/directory isolation, legacy port-override scoping, unique IDs/ports, name/colour validation, in-use/default deletion guards, deletion after tracker reassignment, and rename-stable tracker references. Main app, CLI, widget, MCP smoke, and temporary-container UI/session-isolation checks are required before completion.
---

---
**Date:** 2026-07-20T21:48:10Z
**Trigger:** full-suite verification during Browser Accounts implementation
**Symptom:** SecondaryElementsCodableTests.testApplySecondaryElementsEmptyArrayClearsAll failed: sending the documented MCP replacement value `secondaryElements: []` returned the existing elements instead of clearing them.
**Root cause:** SecondaryElementMCPParser initialized its result from the existing array and relied entirely on a per-entry mutation loop. An empty input ran zero iterations, so the result stayed unchanged despite comments, MCP schema copy, changelog, and tests promising clear-all semantics.
**Fix:** v0.21.83 adds an explicit empty-array fast path returning `[]` before merge processing.
**Commit:** pending
**Guard:** SecondaryElementsCodableTests.testApplySecondaryElementsEmptyArrayClearsAll now passes in the full unit suite; keep the explicit fast path aligned with the MCP replace contract.
---

---
**Date:** 2026-07-11T13:14:46Z
**Trigger:** Ethan task 2026-07-11: battery-drain bug from live logs + ps
**Symptom:** Battery drain: a Chromium renderer pegged at 55-78% CPU continuously (24/7) even though trackers scrape only every ~30 min. ps + activity.log showed ~10 open tabs of claude.ai / chatgpt.com and log lines 'persistent-mode: keeping Chrome alive between scrapes' + 'left reused scrape target open' + tabCount=10.
**Root cause:** Cloudflare-sensitive trackers (Tracker.preservesScrapeTabBetweenRuns = claude.ai/chatgpt.com) keep their scrape tab open between runs. The finish() teardown's 'left reused scrape target open' path left the FULL heavy React SPA loaded; those SPAs never idle in the background (polling/animation/timers) so each pegged a renderer. The reuse-by-URL match + leave-open path also let stale scrape tabs accumulate (~10), each a heavy page, compounding the drain. Scraping cadence was fine; the heavy pages left RUNNING between scrapes were the problem.
**Fix:** v0.21.81. ChromeCDPScraper.finish(): added parkTabAtBlank() — for preserved tabs, Page.navigate to about:blank BEFORE teardown so the SPA JS context is destroyed (~0 CPU idle); tab stays alive for reuse. selectTarget(): preserved trackers now reuse a parked about:blank tab via ChromeBrowserProfile.firstReusableBlankPageTarget() and navigate it to the URL (needsInitialNavigation flag) instead of opening a fresh heavy tab each run -> tab count bounded ~1-2. maybeForceReloadThenPollSelector() new Case 0 forces the blank->URL nav before polling; nav logic extracted to shared navigateThenPoll(). New predicate isReusableBlankTabURL (about:blank/newtab/empty only, narrower than isOrphanCandidate).
**Commit:** 5a0daa8 (PR #5), release 1832bd6 / tag v0.21.81
**Guard:** Thorough WHY comments (battery doc block at top of ChromeCDPScraper + inline). Activity.log lines make it diagnosable: 'reusing parked blank scrape tab', 'parked reused scrape tab at about:blank (idle CPU ~0)', existing 'tab count at scrape start/end' (tabCount should stay <=2). Tradeoff (re-navigate every run vs warm-DOM re-read) documented; also incidentally fixes the v0.21.79 SPA staleness bug since every run re-fetches.
---

---
**Date:** 2026-07-05T23:45:09Z
**Trigger:** Ethan task 2026-07-06: reload button 'last updated' time updates instantly before refresh succeeded; must only advance on successful completion
**Symptom:** Clicking a tracker row's reload button made the 'last updated' time appear to update INSTANTLY, before the refresh had actually finished/succeeded — sometimes yes, sometimes no — so the timestamp wasn't a trustworthy signal that the scrape really worked
**Root cause:** No optimistic write existed: the row (TrackersListView displayedTimestamp) and widget (StatsWidget updatedText) already bind to reading.lastUpdatedAt, which the scrape layer only stamps on a genuine .success and AppGroupStore.recordFailure preserves on failure. The perceived 'instant jump' was a GENUINE fast success — Cloudflare-sensitive trackers keep a warm scrape tab (see the 2026-06-21 SPA-stale learning) so a re-scrape can complete sub-second. The only in-flight cue was the tiny button spinner, so the freshly-advanced time looked premature and there was nothing marking the shown time as 'last COMPLETED success' vs 'current attempt'.
**Fix:** TrackersListView.swift TrackerRowView (~L402): while isRefreshing (backgroundScheduler.inFlightTrackerIDs.contains(tracker.id)) show an explicit 'Refreshing…' caption in the timestamp slot instead of the relative time; the lastUpdatedAt-based time only (re)appears once the scrape completes — new time on success, unchanged previous-success time on failure. Pure UI/affordance change; the success-only data binding was already correct.
**Commit:** pending
**Guard:** Large WHY comment block at the timestamp slot in TrackerRowView.body naming both guarantees (value=lastUpdatedAt success-only + recordFailure preserves; in-flight='Refreshing…' so the time is never shown mid-attempt)
---

---
**Date:** 2026-06-21T15:53:57Z
**Trigger:** Ethan task 2026-06-21: chatgpt codex widget stale 43/44 vs real 98/100; 'just make it reload... every hour or two'
**Symptom:** ChatGPT codex widget showed stale 43%/44% for hours while real usage had reset to 98%/100% (chatgpt.com/codex/cloud/settings/analytics)
**Root cause:** SPA caches usage numbers in in-memory JS state; for Cloudflare-sensitive domains (ChatGPT/Claude) the scraper KEEPS a reusable warm tab between runs (Tracker.preservesScrapeTabBetweenRuns) and only re-reads the DOM, so the cached values never refreshed and the widget read a stale pre-reset value
**Fix:** Added periodic FORCED fresh navigation: in ChromeCDPScraper, when reusing a warm tab AND it has been >=forcedReloadInterval (90 min) since that page was last freshly navigated, issue a real Page.navigate (new ChromeCDPClient.navigate) BEFORE selector-polling so the SPA re-fetches on hydration; otherwise read the warm DOM as before. Per-PAGE last-nav watermark (static lastForcedNavigationByURL keyed by URL) independent of refreshIntervalSec. Best-effort: nav failure logs + falls back to reading current DOM, never errors the scrape.
**Commit:** 5f7b838
**Guard:** Single named constant ChromeCDPScraper.forcedReloadInterval = 90*60 with a big doc-comment block naming the SPA-cache bug, the keep-warm-tab tradeoff, and the per-page watermark rationale. Activity log lines 'periodic forced reload (SPA stale-data guard)' / 'forced reload navigated' / 'forced reload failed; reading current DOM' make the cadence visible.
---

---
**Date:** 2026-06-07T23:42:52Z
**Trigger:** voice 4501
**Symptom:** MCP could READ secondary elements (tracker.secondaryElements) + widget slot bindings (secondaryElementIDsBySlot) but could not WRITE them — update_tracker/update_widget_configuration parsed neither, so the fields looked settable but were output-only. Configuring 'Resets …' secondary text on a widget via MCP was impossible.
**Root cause:** MCPServer.swift updateTracker (~L1006) parsed name/url/label/icon/.../hideElements but had NO secondaryElements parse; updateWidgetConfiguration (~L1206) parsed templateID/size/.../showLabels but NO secondaryElementIDsBySlot. Both emitted in READ payloads (secondaryElementPayload L1862, widgetConfigurationPayload L1890), misleading callers. The 2026-06-08 gap LEARNINGS entry documented this as 'NOT FIXABLE via config/MCP, requires Swift'.
**Fix:** v0.21.78: added secondaryElements parse to updateTracker (add when id omitted / edit-field-merge when id present / remove via id+_delete:true / [] clears; valueParser.type accepts raw|currencyOrNumber|percent) and secondaryElementIDsBySlot parse to updateWidgetConfiguration (slot-index-string -> [UUID]; replace semantics, {} clears). Pure parser lives in Shared/Models/SecondaryElementMCPParsing.swift (NOT Shared/MCP/, which the unit-test target excludes) so it's unit-testable. Tool input schemas + descriptions updated. Persists via existing notifyConfigurationChanged() so widgets reload.
**Commit:** 331e634
**Guard:** 8 new tests in SecondaryElementsCodableTests (edit-parser-in-place, add, remove, clear, unknown-id error, bad-parser-type error, all 3 parser types, slot-binding decode/normalise/validate). The previous report-only gap entry (2026-06-08) is now CLOSED — the two parsers it said were missing exist. CHANGELOG v0.21.78 documents the MCP contract.
---

---
**Date:** 2026-06-02T18:14:51Z
**Trigger:** bridge msg-cbbd11bc from MBP-CC (Ethan voice — 'you might need to log in first')
**Symptom:** Identify-Element overlay ate the user's first click as the element pick, breaking flows that needed login / navigation / scrolling first
**Root cause:** Inject-JS installed the document-level click handler immediately on overlay load with no user-gated activation step
**Fix:** Added a Start button to the overlay banner that gates inspection. Pre-Start the overlay is passive (clicks pass through to the page; banner is pointer-events:none, only Start button is pointer-events:auto). Post-Start hover-highlight + click-to-pick activate and Start button is hidden. Esc dismisses in BOTH states. Single inject-JS covers primary + secondary identify.
**Commit:** 1eb5f00
**Guard:** testInspectOverlayJSContainsStartButtonGating pins data-stats-widget-inspect-start + inspectionActive markers in inject-JS source. testPrepareBannerTextIncludesTrackerLabel + testPrepareBannerTextFallsBackWhenLabelMissing pin pre-Start copy. Banner pointer-events:none / Start button pointer-events:auto split documented in long comment block.
---

---
**Date:** 2026-06-01T15:58:44Z
**Trigger:** Voice request via MBP-CC bridge msg-495915d5 (2026-06-01)
**Symptom:** Secondary-element editor UX hidden in tracker editor (Capture section missing the '+ Add secondary element' button)
**Root cause:** ChromeBrowserProfile.enableSecondaryElements feature flag set to false in v0.21.48 (voice 4277, 2026-05-27) — the on-disk model + widget render path + Identify routing all stayed intact behind the gate, but TrackerEditorView short-circuits when flag=false so the user has no way to add secondary elements via UI.
**Fix:** v0.21.76: flipped ChromeBrowserProfile.enableSecondaryElements back to true. ONE-LINE change re-enables the entire feature because every consumer (TrackerEditorView, WidgetConfigsView SecondaryElementPicker, SingleBigNumber rendering, Identify-in-Chrome .secondary routing) already respects this gate. Updated WHY comment on the flag declaration and the TrackerEditorView gate to record both the v0.21.48 disable AND the v0.21.76 re-enable so future agents see the history. Screenshot-verified: editor sheet now shows the 'Secondary elements' section + '+ Add secondary element' button. Layout/clip risk in SingleBigNumber is zero — the secondary-text rendering code is unchanged since v0.21.9 and shipped working through v0.21.47.
**Commit:** pending-this-commit
**Guard:** Comment block on ChromeBrowserProfile.enableSecondaryElements documents both directions of the flag flip + every consumer that respects the gate, so the next agent asked to hide/unhide knows it's a one-flag change and where to look.
---

---
**Date:** 2026-05-30T18:00:49Z
**Trigger:** verified audit
**Symptom:** Persistent scrape write faults (disk full / container perms / read-only volume) silently no-op'd every scrape with NO log and frozen-stale widgets
**Root cause:** BackgroundScheduler.record()'s catch block was empty (comment-only) — AppGroupStore.record/recordFailure throws were swallowed with zero diagnostics.
**Fix:** v0.21.74: log every caught write error via ActivityLogger; track consecutiveRecordWriteFailures; after >=3 consecutive failures fire ONE latched user notification via new TrackerAttentionNotifier.notifyStorageWriteFailure (native + webhook, honouring channel prefs). Counter + latch reset on first successful write (with a 'recovered' log line).
**Commit:** 0578400
**Guard:** Comment block at the new counter properties + both record() branches; latch prevents per-scrape notification spam.
---

---
**Date:** 2026-05-30T18:00:49Z
**Trigger:** verified audit
**Symptom:** MCP stdio client could hang forever against a host that accepts the connection but never replies
**Root cause:** MCPClient.readLine looped readData(ofLength:1) with NO deadline; the connect socket had no read timeout. MCPServerProxy's header comment falsely claimed the round-trip was bounded by a read-loop + caller-side semaphore (there is no semaphore on that path).
**Fix:** v0.21.74: setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, 30s) before IO; rewrote readLine to read(2) directly off the fd so it sees EAGAIN/EWOULDBLOCK on timeout and returns nil -> ClientError.invalidResponse (EINTR retried). Corrected the misleading MCPServerProxy comment to document the real client-side socket-timeout bound. NOTE: server-side timeout (MCPServer.swift) NOT touched - in-flight file - flagged for Ethan.
**Commit:** 0578400
**Guard:** Comment at MCPClient.socketReadTimeoutSeconds + the readLine(fromFD:) EAGAIN handling; corrected MCPServerProxy header timeout section explicitly debunks the old false claim.
---

---
**Date:** 2026-05-30T18:00:49Z
**Trigger:** verified audit
**Symptom:** Verbose hooks (esp. the auto-repair Claude agent) silently SIGKILLed at the 60s timeout despite being healthy
**Root cause:** HookExecutor.runSynchronously attached Pipe() to stdout+stderr but only called readDataToEndOfFile AFTER the child exited (polling isRunning meanwhile). A child writing > ~16-64KB filled the OS pipe buffer, blocked on write(2), could never exit -> 60s timeout -> SIGKILL. Classic producer/consumer deadlock.
**Fix:** v0.21.74: install fileHandleForReading.readabilityHandler on BOTH pipes BEFORE process.run(), accumulating into Data buffers guarded by an NSLock (handlers run concurrently). Empty availableData clears the handler (EOF). After exit, tear handlers down + readToEnd() the trailing burst under the lock. Timeout now only fires for genuinely-stuck hooks.
**Commit:** 0578400
**Guard:** New test HookProcessIntegrationTests.testRealLauncherDoesNotDeadlockOnLargeOutput emits ~512KB to stdout under a 5s timeout and asserts .ok + END_MARKER survives. Pre-fix this deadlocked to .timeout.
---

---
**Date:** 2026-05-30T18:00:32Z
**Trigger:** verified audit; Ethan #1 symptom 'Chromium takes forever / won't open'
**Symptom:** Chromium 'takes forever / won't open' on scrape; UI freezes ~11s per wedged scrape
**Root cause:** ChromeBrowserProfile.ensureLaunched ran the synchronous CDP reachability probe (isCDPReachable -> synchronousProbe semaphore.wait(timeoutForResource+1) ~11s) on the MAIN thread, because ChromeCDPScraper.scrape posts kickoff via DispatchQueue.main.async -> start -> ensureLaunched. A wedged-but-alive CDP socket blocked main for the full timeout.
**Fix:** v0.21.74: added a dedicated concurrent probeQueue; ensureLaunched now hops its entire decision body onto probeQueue (extracted to ensureLaunchedOnProbeQueue) so the probe never runs on main. CANNOT use self.queue (serial) because isExistingInstanceHeadless does queue.sync -> deadlock. Also tightened the loopback probe budget 5s/10s -> 3s/5s. Completion is re-marshaled to main by ChromeCDPScraper.handleBrowserLaunch so behaviour is identical.
**Commit:** 0578400
**Guard:** Thorough comment block at probeQueue declaration + ensureLaunched + ensureLaunchedOnProbeQueue explaining the main-thread-block root cause and why probeQueue (not self.queue) is mandatory to avoid serial-queue re-entrancy deadlock.
---

---
**Date:** 2026-05-30T17:37:01Z
**Trigger:** voice 4417 (2026-05-30)
**Symptom:** Auto-repair-via-Claude onFailure hook (re-identifies the scraped element via a Claude Code session) fired 'all the time' for the wrong reasons — on lag, Cloudflare/Turnstile challenges, blank/not-loaded pages, login walls, timeouts — even though the element never changed. The biggest false-positive: a challenge/blank page whose raw scrape error was the literal string 'Selector did not match any element.' got classified as .selectorNotFound and triggered a pointless re-identify.
**Root cause:** Two gaps. (1) ChromeCDPScraper.finishSelectorFailure only checked challengeLikely/loginLikely before falling back to .selectorDidNotMatch — a page that simply had not rendered real content yet (readyState!=complete or near-empty body) still emitted the raw selector-miss error, which TrackerFailureKind.classify maps to .selectorNotFound (countsTowardBroken=true). (2) BackgroundScheduler.fireScrapeLifecycleHooks gated failure hooks ONLY on consecutiveFailureCount>=3, with NO failure-KIND check — so loginRequired/pageTimeout/selectorNotFound/other ALL triggered the built-in auto-repair agent after 3 fails.
**Fix:** Two-layer gate. Scraper layer: finishSelectorFailure now downgrades a non-rendered page (readyState!=complete OR trimmed bodyTextLength<24) to the transient .browserChallengeInProgress kind (countsTowardBroken=false → resets the consecutive counter, never triggers repair) instead of .selectorDidNotMatch. Added bodyTextLength to the validation-script JS diagnostics. Hook-gate layer: new AutoRepairGate.shouldFireAutoRepair(reading:) pure helper requires ALL of: genuine .selectorNotFound kind + consecutiveFailureCount>=3. fireScrapeLifecycleHooks now STRIPS only the built-in auto-repair hook (builtInIdentifier==BuiltInHookIdentifier.autoRepair) when the gate says no, leaving user-authored onFailure hooks untouched. auto-repair-tracker.sh got a defensive ERROR_MESSAGE kind gate mirroring TrackerFailureKind fingerprints. Manual 'Tap to re-identify' path is fully intact.
**Commit:** 2afb595 (v0.21.73, branch fix/auto-repair-gate-selector-only — NOT pushed; push-to-main triggers a Sparkle user release, awaiting Ethan)
**Guard:** AutoRepairGateTests.swift pins: fires only on genuine sustained selectorNotFound; suppresses on 1x/2x misses, browserChallenge, loginRequired, pageTimeout, generic error, OK readings, and a challenge-classified message. CI builds+tests (no xcodebuild on MBP). Activity log lines 'auto-repair suppressed (failure kind is not a genuine selectorNotFound)' and 'selector miss downgraded to transient' make the reason explicit.
---

---
**Date:** 2026-05-27T12:15:00Z
**Trigger:** voice 4277 (2026-05-27): "I don't see the overlay being added either. So this is actually just a regression... the one I'm trying to identify is not the last one is not the one the tab that's activated... Can we even activate the tab ourselves in order to pick the right thing? And also there's literally no no UI."
**Symptom:** Click Identify in Chrome for tracker X → headed Chromium opens with FOUR tabs (one per tracker), the WRONG tab is foregrounded (not the one being identified), no picker overlay/banner is visible, and a yellow Chromium warning banner reads "use-fake-ui-for-media-stream — Stability and security will suffer." v0.21.47 added /json/activate/<id> + Page.bringToFront to fix this and it DIDN'T — the symptoms persisted.
**Root cause:** Three compounding bugs invisible from any single Swift file: (1) Background scrapers' NSBackgroundActivityScheduler windows fire DURING the foreground spawn — they call ensureLaunched(foreground: false) which sees the pending foreground spawn and hits the `joined in-flight Chrome launch` coalescing path (ChromeBrowserProfile.swift line ~265). Each scraper completion calls openTab(...) the moment the headed Chromium boots, opening 3-4 tracker tabs in the visible window. (2) The headed-launch arg list always trailed with `["about:blank"]`, creating a placeholder tab that Chromium foregrounded; the Identify-target tab was created LATER via openTab and landed in the BACKGROUND because Chromium never auto-activates CDP-created tabs. (3) The InspectOverlayJS overlay was just a 2px hover-outline — never visible UNTIL the user moved their mouse. Banner about "--use-fake-ui-for-media-stream" was a separate cosmetic flag-warning from v0.21.45 (defense-in-depth that was always redundant with the MediaCapture feature kill).
**Fix:** v0.21.53. (A) ChromeBrowserProfile.swift adds `identifyInProgressPorts: Set<Int>` lock + `beginIdentifyInProgress` / `endIdentifyInProgress` / `whenIdentifyClear`. ChromeCDPScraper.scrape kicks off through `whenIdentifyClear(port:)` — scrapes queue locally until the lock clears, no race with the Identify spawn. (B) `ensureLaunched(foreground:initialURL:)` ALWAYS tears down the existing Chromium (headless OR stale headed) + spawns fresh with the target URL as the trailing launch arg → one window, one tab, on the right page. `findLaunchedIdentifyTarget` polls /json/list (4s deadline) for the launched tab; `openTab` is only the timeout-backstop. (C) InspectOverlayJS adds a top-of-viewport sticky banner with pointer-events:none + z-index 2147483647 so the user sees "Identify Element — hover, click, Esc" the moment the JS is injected. (D) `--use-fake-ui-for-media-stream` removed; consolidated `--disable-features=MediaCapture,...` already kills the AV-capture init path. (E) `terminateHeadedIdentifyInstance` is called from the coordinator's terminal paths so the visible Chromium vanishes on close; next scraper kickoff spawns a fresh headless Chromium. (F) `ChromeBrowserProfile.enableSecondaryElements = false` hides the secondary-element UX without breaking the on-disk model.
**Commit:** pending — tag as v0.21.53
**Guard:** (a) `ensureLaunched(foreground:)` block carries a 30-line comment explaining the "ALWAYS tear down + spawn fresh" decision and naming the voice-4277 regression. Reverting to the v0.21.47 "reuse if already headed" branch reintroduces the 4-tabs bug. (b) `ChromeCDPScraper.scrape` kickoff dispatch is wrapped in `whenIdentifyClear` with a comment block naming the race + the voice-4277 incident. Removing the wrapper or short-circuiting the lock reintroduces the race. (c) `launch(...)` startupURL selection has a comment naming why headless ALWAYS gets about:blank but foreground+identify gets the actual URL — anyone wanting to reintroduce a placeholder tab must justify it against the comment. (d) Banner DOM node has `data-stats-widget-inspect-banner` attribute + pointer-events:none + z-index max-int32 so future overlay-related UI changes can grep for that attribute to find this element. (e) `releaseIdentifyLock` is idempotent + called from every terminal path (finishWithPreview, finishWithError, finishCancelled, cancel) so the lock can never leak; a leaked lock would block ALL scrapers indefinitely until app restart. (f) `terminateHeadedIdentifyInstance` clears both foreground tracker maps + userVisiblePorts before delegating to the headless-teardown path so the next spawn sees no stale tracking state.
---

---
**Date:** 2026-05-27T11:56:52Z
**Trigger:** voice 4274 (2026-05-27): 'After restarting my computer, I always get stats widget. Would like to access data TCC dialogue, and there's two of them, and I have to click allow every time. What the fuck's going on? Fix it.'
**Symptom:** After every macOS reboot, TWO 'Stats Widget would like to access data from other apps' TCC dialogs appear (kTCCServiceSystemPolicyAppData), each requiring an Allow click
**Root cause:** host app is unsandboxed AND has no 'com.apple.security.application-groups' entitlement (removed in v0.21.31 to avoid AMFI -413). macOS Sonoma+ binds the TCC grant for unsandboxed Group Container access to the current boot UUID (auth_value=5 in TCC.db) — every reboot invalidates the grant. App.init() then fires 3-4 distinct file ops against ~/Library/Group Containers/<id>/ in rapid succession (ActivityLogger.log, AppGroupStore.migrate..., backfillDefaultHookScaffold..., AppGroupStore init) before the user can dismiss the first dialog. macOS does NOT coalesce these into one prompt — each access fires its own TCC dialog, stacking two on the user.
**Fix:** v0.21.53: added MacosWidgetsStatsFromWebsite/Shared/AppGroup/TCCPrewarmer.swift. Called as the absolute first line of MacosWidgetsStatsFromWebsiteApp.init() (before ActivityLogger.log, before everything). Performs ONE synchronous write to a sentinel file (.tcc-prewarm-sentinel) inside the Group Container, blocks the main thread until the dialog resolves, then returns. From that point on in the boot session, all subsequent file ops reuse the boot-bound grant — no further dialogs. Net effect: ONE dialog per reboot instead of TWO. The architectural fix (re-add application-groups entitlement + embed Direct Distribution provisioning profile to eliminate the dialog entirely) is deferred to v0.22.
**Commit:** 3632b3a
**Guard:** TCCPrewarmer's call site in MacosWidgetsStatsFromWebsiteApp.init() has an 80-line comment block explaining the ordering invariant — DO NOT REORDER below any Group Container access or the double-dialog bug returns. TCCPrewarmer.swift itself has a multi-paragraph header comment documenting the boot_uuid TCC binding mechanism so the next agent can trace the root cause via TCC.db forensics.
---

---
**Date:** 2026-05-27T11:45:14Z
**Trigger:** voice 4275 (2026-05-27)
**Symptom:** Widget configs list in Stats Widget preferences lacked drag-and-drop reorder (trackers list had it since v0.2). User wanted both lists reorderable for organisation only.
**Root cause:** WidgetConfigsView.swift's ForEach over store.widgetConfigurations had no .onMove modifier. AppGroupStore had moveTrackers but no equivalent moveWidgetConfigurations.
**Fix:** Added moveWidgetConfigurations(fromOffsets:toOffset:) to AppGroupStore.swift (mirrors moveTrackers — same SwiftUI .onMove destination-adjustment math). Added .onMove(perform: store.moveWidgetConfigurations) to the WidgetConfigsView ForEach. Pure cosmetic — widget bindings are by configuration id, not list index, so placed widgets keep their binding across reorder.
**Commit:** fff95bc
**Guard:** Inline comment block at both .onMove sites + the new store method names the voice 4275 directive + the 'no widget rebinding' invariant. CHANGELOG entry documents user-facing behaviour + the persistence path.
---

---
**Date:** 2026-05-27T01:50:18Z
**Trigger:** voice 4269 (2026-05-27)
**Symptom:** Identify Element in Chrome opens extra about:blank tab + picker overlay never appears after v0.21.46 persistent-Chromium refactor
**Root cause:** Two compounding bugs: (1) headless-teardown spawns fresh headed Chromium with about:blank launch tab → openTab creates target URL as SECOND tab → Chromium does not auto-activate newly-created CDP tabs → user-visible window stays on about:blank while overlay injects into background target tab. (2) No re-inject escape hatch — overlay flake forced full sheet restart.
**Fix:** ChromeIdentifyElementCoordinator.handleTarget calls new activateTarget + Page.bringToFront after openTab, pre-sweeps about:blank via closeOrphanPageTargets with pinned new-target-ID. Added Re-inject Picker button via new reinjectOverlay() public method + onOverlayReady callback.
**Commit:** 1e6975d
**Guard:** Comments at handleTarget block name the bug + name the v0.21.46 interaction. Pin set in sweep includes activeScrapeTargetIDs union new target — honors v0.21.12 parallel-scrape race fix.
---

---
**Date:** 2026-05-26T23:51:55Z
**Trigger:** MBP-CC voice 4256: 'I just got Chromium crashed investigate. I think it was stats widget.'
**Symptom:** Chromium 150 SIGTRAP at 0x6816xxx region still firing ~5/hour after v0.21.45 defensive bundle; ~13 crashes in 3 hours post-install
**Root cause:** v0.21.45 disabled only the subsystems we had unified-log evidence for (CoreLocation, LocalAuthentication, MediaCapture/Capture). The Tahoe-26 Chromium 150 browser-init still probes other crashy subsystems (PiP, ScreenCapture, WebOTP, BackgroundFetch, FedCm, ScreenAI, etc) and the crash region is wider than any single feature flag covers. Plus: browser init runs once per scrape because we spawn fresh Chromium every cycle, so even a 1% per-launch crash rate amplifies to ~5/hour on a 4-tracker config
**Fix:** v0.21.46 ChromeBrowserProfile.swift: (PRONG A) consolidated --disable-features comma-list grown from 27 to 56 features, plus ~22 new individual command-line flags (--disable-3d-apis, --disable-webgl, --disable-vulkan, --no-experiments, --disable-back-forward-cache, --disable-component-extensions-with-background-pages, etc). (PRONG B) added static persistentBrowserMode (default true); endBackgroundUse short-circuits before terminate when on, keeping Chromium alive between scrapes. Init-crash exposure drops from once-per-scrape to once-per-app-session
**Commit:** ff607f7
**Guard:** Heavily commented at the launch-args site naming each flag's purpose; persistentBrowserMode is a single static toggle for emergency rollback without code surgery. CHANGELOG entry names both prongs. If a future agent thinks of adding a second --disable-features flag, the inline comment explicitly warns Chromium only honors ONE such flag (last-wins) so all new features must be appended to the SAME comma-list
---

---
**Date:** 2026-05-26T18:50:00Z
**Trigger:** Crash bursts 2026-05-26 18:15:59 + 18:48:59 BST. Ethan on v0.21.43 (already had v0.21.40 speech-API patch). Two NEW SIGTRAP at imageOffset 0x6816050 — 448 bytes BEYOND the original 0x6816010 speech-API offset. Spec note: investigate + mitigate within 45 min, ship v0.21.45 with broader Chromium feature kill-list.
**Symptom:** Chromium 150 EXC_BREAKPOINT / SIGTRAP on CrBrowserMain queue com.apple.main-thread, ~10s after launch under macOS 26.4.1 Tahoe. Frame#0 imageOffset 109142480 (0x6816050). Lower-frame trampoline pattern shifted ~1000 bytes vs the 0x6816010 speech-API crash, indicating a sibling browser-init code path. Crash reports `~/Library/Logs/DiagnosticReports/Chromium-2026-05-26-{181559,184859}.ips`.
**Root cause:** v0.21.40's defensive bundle (`--disable-speech-api`, `--disable-speech-synthesis-api`, `--mute-audio`, `--disable-audio-output`, `--disable-notifications`) covered the speech/audio-OUTPUT crash signature but did NOT cover audio/video INPUT (MediaCapture), Geolocation (CLLocationManager), or WebAuthn/Biometry (LocalAuthentication). Unified system log captured in the seconds before each new-signature crash showed: (a) CoreLocation `CLLocationManager` init + authorization check, (b) LocalAuthentication 5× `LAContext canEvaluatePolicy:4` (Touch-ID / WebAuthn platform-authenticator probe), (c) TCC requests for `kTCCServiceMicrophone` + `kTCCServiceCamera` (getUserMedia / MediaDevices.enumerateDevices probe). One of these probes is landing the IMMEDIATE_CRASH/CHECK at 0x6816050. Tahoe rewrote the underlying CL / LA / AVCaptureDevice daemons and Chromium 150's startup-phase probes return unexpected sentinels on the new daemons.
**Fix:** v0.21.45 — consolidated `--disable-features=...` comma-list in `ChromeBrowserProfile.swift::buildChromeLaunchArguments` covers MediaSession, HardwareMediaKeyHandling, NotificationTriggers, WebNotifications, Notifications, MediaCapture, WebAudio, WebRtcPipeWireCapturer, AudioServiceOutOfProcess, WebMidi, WebUSB, WebBluetooth, WebHid, WebSerial, WebNFC, Geolocation, DeviceOrientationEvents, DeviceMotionEvents, AmbientAuthenticationInPrivateModes, WebAuthentication, U2F, IdleDetection, Serial, ContactsAPI, DigitalGoods — plus the existing Translate + MediaRouter (merged into the SAME flag since Chromium only honors ONE `--disable-features` value, last-one-wins). Belt-and-suspenders: `--use-fake-ui-for-media-stream` + `--use-fake-device-for-media-stream` ensure no AVCaptureDevice enumeration even if a feature-flag name misses a code path.
**Commit:** df4da98
**Guard:** (a) Heavily-commented launch-args block at `ChromeBrowserProfile.swift:1218..1310` (approx) names BOTH crash signatures (0x6816010 + 0x6816050), the unified-log signals each flag mitigates, and the one-comma-list constraint. (b) Earlier `--disable-features=Translate,MediaRouter` site replaced with a one-line NOTE comment explaining the merge so a future agent doesn't re-introduce a second `--disable-features` flag that would silently override the new bundle. (c) ChromeBrowserProfile is the single source of truth for launch args — any new feature gate added later must be appended to the SAME comma-list, not a new flag.
---

---
**Date:** 2026-05-26T17:41:58Z
**Trigger:** Voice 4222 (2026-05-26): 'Just fix whatever you need to fix me.' Incident: v0.21.43 host installed but widget extension stayed pinned to v0.21.36 / pid=84969 for 30+ min, rendering 80%/97% stale numbers + 2 blank widgets. Manual killall -9 chronod recovered (new pid=4353, version=0.21.43 across all 4 configIDs).
**Symptom:** After a Sparkle install replaces the .app and restarts the host, the widget extension keeps serving stale values from the OLD binary for 30+ min (or until manual killall -9 chronod). Activity log shows the widget extension's pid staying constant and 'version=<old>' across all widget queries even after the host is on the new version. Some widgets even render blank because chronod hasn't called their TimelineProvider since the install.
**Root cause:** macOS chronod (the WidgetKit extension host daemon) keeps the previously-loaded .appex binary mapped into the extension host process — Sparkle's quitAndInstall replaces the host on disk but does NOT cause chronod to drop its cached extension binding. Apple exposes no public API to invalidate that binding; WidgetCenter.reloadTimelines/reloadAllTimelines only invalidates the timeline cache layer, NOT the loaded extension binary mapping. The only reliable way to force chronod to re-load the new .appex is killing chronod (launchd respawns it within ~1s and the next widget query then has to load the binary fresh from disk).
**Fix:** v0.21.44 — AppDelegate.applicationDidFinishLaunching now calls refreshWidgetExtensionsIfHostJustUpdated(), which compares Bundle.main CFBundleVersion to the lastSeenHostBuildAfterStartup UserDefaults key. On mismatch (= first launch after install) it walks an escalation chain: (1) WidgetCenter.shared.reloadAllTimelines() immediately. (2) After 5s, scan activity.log for any [widget] line with build=<currentBuild>. If none, retry reloadAllTimelines. (3) After another 5s, if still none, killall -9 chronod (then nudge reloadAllTimelines once more after 2s for chronod's respawn). The full helper is heavily commented at the call site + escalation chain so the rationale is easy to revisit when Apple finally ships a clean primitive.
**Commit:** 0ea28aa
**Guard:** (a) Inline comment block at the AppDelegate.applicationDidFinishLaunching call site naming the incident date, the chronod cache-drop problem, and the v0.21.36 stale-widget recovery. (b) refreshWidgetExtensionsIfHostJustUpdated() doc comment names each escalation tier + the audit conclusion that no public API exists for chronod cache invalidation. (c) killChronodToForceWidgetExtensionReload() doc comment names the one-second launchd respawn behavior + cross-widget user-impact bounds + why we don't dialog for it. (d) The UserDefaults key is written IMMEDIATELY (not after success) so a crash during the refresh ritual cannot loop into re-running the chronod kill on the next launch. (e) chronod respawn is implicitly guarded by launchd KeepAlive — never disable that. If a future macOS removes chronod KeepAlive, this fix breaks and we'll need a new approach.
---

---
**Date:** 2026-05-26T16:51:13Z
**Trigger:** Ethan voice 4212 (2026-05-26)
**Symptom:** Terminal Claude Code session can't call the host's Sparkle update MCP tools (check_for_updates / install_pending_update / upgrade_to_latest) — they all throw 'requires the running app's MCP socket — Sparkle is not linked into the CLI stdio MCP transport'. Ethan's ~/.claude/.mcp.json spawns the host binary with --mcp-stdio, but that path runs MCPServer.shared.runStdioServer() and exits without booting UpdateController, so MCPUpdateBridge.handler is nil in the stdio process even though the SEPARATE menu-bar host process IS running and DOES have the bridge handler installed.
**Root cause:** Two separate processes share the same MCPServer.shared singleton type but each has its own instance. The stdio CLI process (one-shot, spawned by CC) never starts UpdateController + never installs the MCPUpdateBridge.handler. The menu-bar host process (long-running) does. The Sparkle MCP tools only see the handler in the host process — stdio callers fail.
**Fix:** v0.21.43 adds MCPServerProxy.swift in Shared/MCP/ — a thin synchronous shim that, when the stdio path hits a Sparkle tool with nil bridge handler, opens the running menu-bar host's Unix socket (path from AppGroupPaths.mcpSocketURL), authenticates via the shared keychain MCP token (KeychainHelper.currentMCPToken), forwards the JSON-RPC tool/call request via the existing MCPClient, and unwraps result.content[0].text into the [String: Any] payload. The check_for_updates / install_pending_update / upgrade_to_latest dispatch functions in MCPServer.swift now try the proxy as a stdio fallback before throwing the validation error. Transparent to MCP callers.
**Commit:** 2804b04 (v0.21.43)
**Guard:** (a) MCPServerProxy.swift has an inline header block naming this 'two-process MCP child' design + why Shared/ is the right home (compiled into both stdio CLI and MainApp targets). (b) The dispatch sites in MCPServer.swift each have a comment block explaining the fallback chain. (c) The MCPUpdateBridge.swift header block explains why Sparkle types can't leak across the bridge — that's also why the proxy must serialize to JSON before crossing the process boundary.
---

---
**Date:** 2026-05-26T16:50:56Z
**Trigger:** Ethan voice 4212 (2026-05-26)
**Symptom:** Sparkle won't offer canonical-tag releases as updates to users on build-suffix releases — sparkle:version of installed v0.21.41-build.90 was 129700090 (= base_build * 100000 + run_number), while next clean tag release v0.21.42 would have sparkle:version=1298 (= base_build alone). Sparkle compares numerically, 1298 < 129700090, refuses to offer.
**Root cause:** prepare_release_metadata.py used build_number = base_build * 100000 + run_number for build-suffix tag releases, producing mega-numbers that interleaved badly with the small monotonic base_build values from canonical tag releases. Build-suffix releases also published to appcast.xml unconditionally, polluting the end-user feed with non-canonical versions.
**Fix:** Three-layer fix in v0.21.43: (1) prepare_release_metadata.py drops the *100000+run_number encoding — CFBundleVersion now always equals CURRENT_PROJECT_VERSION; (2) release.yml gates 'Update gh-pages appcast' + 'Commit appcast' steps on RELEASE_CHANNEL == 'tag' (canonical tags only — build-suffix tags now have channel='tag-build' which skips the gate); (3) one-time jump-leap of CURRENT_PROJECT_VERSION to 129700091 (one past the highest historical mega-number) so v0.21.43 outranks every prior install, canonical or build-suffix. Going forward, base_build increments by 1.
**Commit:** 2804b04 (v0.21.43)
**Guard:** (a) The 'Update gh-pages appcast' step in release.yml has an inline comment block naming this incident + the gating logic. Removing the 'if: env.RELEASE_CHANNEL == "tag"' clause reintroduces the bug. (b) prepare_release_metadata.py's build-suffix branch has a comment block naming the same incident — removing the comment doesn't change behaviour, but anyone re-introducing the *100000+run_number multiplication would have to ignore the warning. (c) project.yml's CURRENT_PROJECT_VERSION block carries a header comment naming why the value jumped from 1297 → 129700091 — future bump-and-tag runs continue incrementing from there.
---

---
**Date:** 2026-05-26T17:00:00Z
**Trigger:** voice 4206 — "just have the small size widget. ... just get rid of templates entirely. ... What's the s f symbol? ... visual stuff as well at the bottom, that configuration can go ... color stuff is useful, so keep that. ... I just clicked refresh on one of the widget buttons and after a minute, it's now showing nothing"
**Symptom:** Widget configuration UI surfaced 12 template options + 4 family sizes + SF Symbol + gradient + render-mode pickers — most of which Ethan never used. Medium / large / extra-large widget sizes silently broken; user wanted them gone. Tapping the refresh button on a placed widget caused the widget to briefly flash "nothing" / placeholder content while WidgetKit rebuilt the timeline, because the placeholder path returned a gallery-style demo entry with fake `$42.18` / `$157` numbers instead of the live readings.json data.
**Root cause:** `StatsWidgetEntryFactory.placeholder(family:)` in `Apps/WidgetExtension/StatsWidget.swift` called `galleryPreview(family:)` unconditionally — which returns fake values from `previewReadings(for:)`. WidgetKit's placeholder render path fires during the post-`WidgetCenter.reloadTimelines` rebuild window (briefly, but visibly), so the user saw the fake-data render between the old real value and the new real value. The "no medium/large widgets work" issue was simply that they weren't exercised — Ethan placed all small widgets, so the gradient/dashboard/grid templates never shipped on his desktop and accumulated rot.
**Fix:** v0.21.41 — collapsed `WidgetTemplate` to a single case (`.singleBigNumber`) with a custom `init(from:)` that coerces legacy raw values to that case so existing trackers.json files keep decoding. `StatsWidget.supportedFamilies` restricted to `[.systemSmall]`. Deleted 11 template files in `Apps/WidgetExtension/Templates/`. Removed template picker UI from WidgetConfigsView + FirstLaunchWizard. Removed SF Symbol + gradient picker UI (color picker kept per voice 4206). Fixed `placeholder(family:)` to build the same live-data entry that `makeEntry` returns — falling back to gallery preview only when there are no configured trackers (cold-start case). Bumped to 0.21.41 / 1297. Widget kind ID (`MacosWidgetsStatsFromWebsite`) UNCHANGED so placed widgets re-pair without orphaning (per voice 4192 hard rule).
**Commit:** 3632b3a — tag as v0.21.41
**Guard:** (a) Custom `WidgetTemplate.init(from:)` decodes any unknown raw value to `.singleBigNumber` (data backcompat — pre-v0.21.41 trackers.json with `templateID: "gauge-ring"` etc. still loads). Comment names the rule. (b) `supportedFamilies` array commented in-line with voice 4206 quote + the empirical check that all Ethan's placed widgets are systemSmall. (c) `placeholder` doc-comment explicitly references the refresh-button-flash bug + voice 4206 so the next agent doesn't "fix" the live-data fallback by reverting to gallery preview. (d) WidgetKit `kind` ID still pinned in StatsWidget.swift (`static let kind = "MacosWidgetsStatsFromWebsite"`) with existing v0.21.22 comment block warning never to change it. Same rule explicitly restated in this version's CHANGELOG.
---

---
**Date:** 2026-05-26T15:49:52Z
**Trigger:** voice — investigation of recurring Chromium CrBrowserMain crashes (26 .ips files today on MBP, parent-thread report 2026-05-26T~16:40Z)
**Symptom:** Chromium browser-main process (CrBrowserMain thread, com.apple.main-thread) crashes 6-9 seconds after launch with EXC_BREAKPOINT/SIGTRAP under macOS 26.4.1 (Tahoe). Identical stack offset 0x6816010 across 3+ post-v0.21.37 crashes. Scrape engine auto-recovers but macOS surfaces 'Chromium quit unexpectedly' notifications (26+ .ips files in /Library/Logs/DiagnosticReports per day). Distinct from the v0.21.37 renderer-JIT crash — this crash is in the BROWSER process, has different stack offset, and survived the helper-entitlements fix.
**Root cause:** Chromium 150's Web Speech API initialization probes macOS speech-synthesis voice catalog (Siri/AVSpeech) during page-load on the browser-main thread. macOS 26 Tahoe's tightened AssistantServices returns null/empty for the voice descriptor (logged as 'No descriptor found for language code <private>, voice name <private>' x10 in unified log), Chromium's browser-side speech code hits an IMMEDIATE_CRASH/CHECK macro -> SIGTRAP. Strong adjacent evidence: SiriTTSService #FactoryInstall asset query errors, CoreAudio HALC_ShellObject::SetPropertyData proxy failures, SafariServices SFUniversalLink not-entitled errors, and 45+ TCC permission requests in a 7-second window all immediately preceding the SIGTRAP. Web Speech is initialized whether the page uses it or not because window.speechSynthesis is a global. Headless mode does NOT prevent it (we're headless and still crashing).
**Fix:** v0.21.40, MacosWidgetsStatsFromWebsite/Shared/Scraping/ChromeBrowserProfile.swift buildChromeLaunchArguments: added five defensive Chromium flags inline with thorough block comments — --disable-speech-api (disables Web Speech recognition + synthesis), --disable-speech-synthesis-api (belt-and-suspenders in case Chromium splits the kill switches in a future version), --mute-audio (blocks HALC audio output proxy calls), --disable-audio-output (secondary HAL gate), --disable-notifications (kills the macOS notification permission probe that drives the TCC flood). Scraper does pure DOM reads so none of these subsystems are needed. Bumped MARKETING_VERSION 0.21.39 -> 0.21.40 + CURRENT_PROJECT_VERSION 1295 -> 1296 in project.yml. Changelog entry added.
**Commit:** 3632b3a — bump-and-tag.sh will tag as v0.21.40
**Guard:** (a) Inline 35-line comment block at the new flag list in ChromeBrowserProfile.swift names the bug, the macOS Tahoe + Chromium 150 interaction, the speech-synthesis null-descriptor pattern, the specific log messages observed, and the rationale for each of the 5 flags. Future agents touching launch args see the warning. (b) Post-install verification recipe: with v0.21.40 installed, run a scrape on claude.ai/settings/usage, then check ~/Library/Logs/DiagnosticReports/Chromium-*.ips for the time window — if a new .ips file appears with CrBrowserMain triggered + EXC_BREAKPOINT + frame#0 imageOffset == 109142032 (0x6816010), the flags did not prevent the crash and we need to add MORE disables (try --disable-features=WebSpeech,WebSpeechSynthesis,WebSpeechRecognition,AudioServiceOutOfProcess) or fall back to suppressing the user-facing dialog via crashpad-handler config. (c) If a future Chromium version (151+) renames or removes any of the 5 flags, the launch silently still works (unknown flags are no-op'd by Chromium) but the crash will return — track upstream Chromium release notes for any change to the speech/audio flag set when bumping the vendored Chromium version. (d) The 24 OLDER crashes (frame#0 imageOffset 93020604) are the v0.21.30-v0.21.36 renderer-JIT crashes already fixed by v0.21.37's helper-entitlements work; they will NOT recur because the cause was helper signing, not browser flags.
---

---
**Date:** 2026-05-26T15:41:50Z
**Trigger:** Voice 4196 (2026-05-26): 'can you MCP communicate with the currently installed stats widget application that I've got running now? We should have update button everywhere'
**Symptom:** MCP Unix-domain socket bind fails silently with socket_path_too_long error in mcp.log; external MCP-over-socket access has been broken since v0.21.0; hooks env var MCP_SOCKET_PATH points to a path no Unix-domain socket can be bound to
**Root cause:** Socket path was ~/Library/Group Containers/<id>/mcp.sock = 122 bytes, exceeding macOS's sockaddr_un.sun_path 104-byte cap (sys/un.h). Every host launch's runSocketServer() bind call failed; runStdioServer (--mcp-stdio mode) was unaffected because it bypasses bind entirely.
**Fix:** v0.21.39 — moved mcpSocketURL() in Shared/AppGroup/AppGroupPaths.swift to NSTemporaryDirectory()/mcp.sock (~57 bytes total). Group Container itself unchanged — only the ephemeral socket relocates. HookExecutor passes MCP_SOCKET_PATH env var so hook scripts auto-pick up the new location.
**Commit:** 99b2da6
**Guard:** Inline comment block at mcpSocketURL() names the 104-byte sun_path cap + cites the failure mode + points future agents to this LEARNINGS entry. The dead-path also lives in the historical comment so anyone restoring the Group Container path knows why not. Verification: after install, /tmp inspection via 'lsof -U | grep mcp.sock' should show the host's listener and a NEW grep of mcp.log should show no further socket_path_too_long lines.
---

---
**Date:** 2026-05-26T16:30:00Z
**Trigger:** Investigation sub from main session — all 4 trackers timed out on v0.21.36 with `lastError="Timed out loading https://claude.ai/settings/usage."` and similar; readings.json consecutiveFailureCount=8-10 across the board; activity.log showed `[cdp] enableDomain ended … error=Target crashed method=Page.enable` on every scrape; ~30 `Chromium-*-2026-05-26-*.ips` crash reports + 1 `Chromium Helper (Renderer)-*.ips` were appearing in `~/Library/Logs/DiagnosticReports/` throughout the day.
**Symptom:** v0.21.30–v0.21.36 install fine + launch fine, but every scrape attempt produces `Target crashed method=Page.enable` in the CDP log and times out at the 30s outer deadline (60s for ChatGPT). All 4 trackers became broken. The Chromium browser process AND the renderer helper crash with `EXC_BREAKPOINT` (SIGTRAP) — renderer crash report's faulting thread is `CrRendererMain` on `com.apple.main-thread`, exception code 1 (breakpoint trap), termination "Trace/BPT trap: 5". Stack trace shows the crash deep inside Chromium Framework with no resolvable symbols — a Chromium `IMMEDIATE_CRASH` / V8 `CHECK` macro firing.
**Root cause:** `scripts/sign-release.sh` (added in v0.21.22, commit `cf6481b`, and extended in v0.21.30, commit `aaaa5cc`) re-signs every Chromium helper `.app` bundle with bare `codesign --force --sign … "$helper"` — no `--entitlements` argument. This OVERWRITES the JIT / unsigned-executable-memory / disable-library-validation grants that `scripts/embed-chromium.sh` correctly applies during the Xcode archive phase (the `cft-entitlements/helper-{renderer,gpu,plugin}.plist` files have been there since the start). Result: the SHIPPED Chromium helpers run with EMPTY entitlements under Hardened Runtime. The renderer's first `Page.enable` call triggers V8 main-thread initialization → V8 calls `pthread_jit_write_protect_np` to allocate JIT pages → Hardened Runtime denies because `com.apple.security.cs.allow-jit` is absent → `IMMEDIATE_CRASH` macro fires → SIGTRAP. CDP socket disconnects, scrape times out. v0.21.22–v0.21.29 were not in the field long enough to surface this (release pipeline was broken on AMFI / notarization at the time); v0.21.30+ shipped successfully but the scrapes never worked.
**Fix:** v0.21.37, `scripts/sign-release.sh`: added a `chromium_helper_entitlements_for()` case-block that resolves each helper `.app` basename to the matching `scripts/cft-entitlements/helper-{renderer,gpu,plugin}.plist` (same plists `embed-chromium.sh` uses). Replaced the bare `sign "$helper"` call in the Chromium-tree loop with `sign "$helper" "$helper_entitlements"`. Also added `sign "$CHROMIUM_APP" "$CHROMIUM_APP_ENTITLEMENTS"` (was bare too) so the outer Chromium.app gets the canonical `chrome/app/app-entitlements.plist` equivalent. Validated locally: re-signing the installed `/Applications/Stats Widget from Website.app/Contents/Resources/Browsers/Chromium.app/Contents/Frameworks/Chromium Framework.framework/Versions/150.0.7860.0/Helpers/*.app` bundles with the correct entitlements + launching Chromium with the same args the app uses + running `Page.enable` + `Runtime.enable` + a heavy `Runtime.evaluate` (100k-iteration JIT loop) — every call succeeded, V8 stayed alive, no SIGTRAP. v0.21.30–v0.21.36 reproduced the SIGTRAP every time. The CI build will re-do the resign with entitlements + ship as v0.21.37 via Sparkle.
**Commit:** <pending — bump-and-tag.sh will tag this as v0.21.37>
**Guard:** (a) Inline comment block at the top of `chromium_helper_entitlements_for()` AND at the helper-signing loop in `sign-release.sh` names the bug + the SIGTRAP-on-V8-JIT failure mode + the entitlements set + a pointer to this LEARNINGS entry. Future agents re-touching `sign-release.sh` cannot remove the `--entitlements` argument without seeing the warning. (b) Post-install verification recipe: `codesign -d --entitlements - "/Applications/Stats Widget from Website.app/Contents/Resources/Browsers/Chromium.app/Contents/Frameworks/Chromium Framework.framework/Versions/<rev>/Helpers/Chromium Helper (Renderer).app"` MUST print `com.apple.security.cs.allow-jit` + `com.apple.security.cs.allow-unsigned-executable-memory` + `com.apple.security.cs.disable-library-validation` (all true). If empty, the entitlements were stripped again and scrapes WILL fail with `Target crashed method=Page.enable`. (c) If a future Chromium upstream version adds a new helper kind (e.g. `Helper (Network)`), the case-block in BOTH `embed-chromium.sh` (step 2) and `sign-release.sh` (`chromium_helper_entitlements_for()`) needs updating — the catch-all path applies the base `helper.plist` which doesn't grant JIT, so any new helper that needs JIT would surface this same crash.
---

---
**Date:** 2026-05-26T15:06:32Z
**Trigger:** voice 4189 + 4188 (2026-05-26)
**Symptom:** Widget picker (Finder → Edit Widgets → search) showed legacy 'macOS Widget Stats from Website' / 'MacosWidgetsStatsFromWebsite' as the section header even after the v0.21.22 user-facing rename. CFBundleDisplayName was already 'Stats Widget from Website' but the picker ignored it.
**Root cause:** Both main app + widget extension Info.plists set 'CFBundleName: $(PRODUCT_NAME)'. $(PRODUCT_NAME) expands to the internal Swift product name ('MacosWidgetsStatsFromWebsite' / 'MacosWidgetsStatsFromWebsiteWidget'). macOS widget picker reads CFBundleName for app grouping and only falls back to CFBundleDisplayName when CFBundleName is absent — so the legacy identifier surfaced despite the display name override.
**Fix:** Set CFBundleName explicitly to 'Stats Widget from Website' / 'Stats Widget from Website Widget' in both project.yml info.properties blocks AND both raw Info.plists (project.yml is the merged source of truth, raw files kept in sync for direct-Xcode builds). PRODUCT_NAME / target name / scheme name / kind ID deliberately unchanged — they're internal Sparkle / app-group / placed-widget contracts and renaming would invalidate Sparkle updates + existing user-placed widgets. v0.21.36, commit b2b0cff.
**Commit:** b2b0cff
**Guard:** /usr/libexec/PlistBuddy -c 'Print :CFBundleName' on the installed bundle's Info.plist must return the user-facing string, not '$(PRODUCT_NAME)' or 'MacosWidgetsStatsFromWebsite'. Inline comment block in both Info.plists names the bug + the picker behaviour + the reason PRODUCT_NAME wasn't flipped.
---

---
**Date:** 2026-05-26T15:06:20Z
**Trigger:** voice 4189 + 4188 (2026-05-26) + readings.json diag showing exit 127 across all 4 trackers
**Symptom:** Every tracker's onFailure hook logs '/bin/bash: /Applications/Stats: No such file or directory' (exit 127) in trackers.json lastRun.detail after the v0.21.22 .app wrapper rename. Auto-repair never runs.
**Root cause:** HookExecutor's .runShellCommand path passes the substituted AUTO_REPAIR_SCRIPT path UNQUOTED into 'bash -lc "<path>"'. After v0.21.22 the bundled script path is '/Applications/Stats Widget from Website.app/Contents/Resources/Scripts/auto-repair-tracker.sh' (two spaces). Bash tokenises on whitespace and tries to exec '/Applications/Stats' as a command.
**Fix:** HookExecutor.swift .runShellCommand split into two codepaths: exact-token payloads (the built-in scaffold) exec the script directly with no shell at all (process.launchPath = scriptPath, no '-lc'). User-authored payloads still go through bash but with the substituted path single-quoted via new shellQuote() helper. v0.21.36, commit b2b0cff.
**Commit:** b2b0cff
**Guard:** New unit test HookProcessIntegrationTests.testShellQuoteSurvivesSpacesInPath pins the shell-quote contract. After v0.21.36 installs, trackers.json hooks.onFailure[0].lastRun.detail should never contain 'No such file or directory' for the script path. Inline comment block in HookExecutor.swift names the bug + symptom + fix path.
---

---
**Date:** 2026-05-26T15:30:00Z
**Trigger:** MBP-CC ship task — root-cause of "Finder double-click does nothing after auto-start" diagnosed; switch from LaunchAgent to SMAppService.
**Symptom:** v0.21.0–v0.21.34: after the per-user LaunchAgent (`~/Library/LaunchAgents/com.ethansk.macos-widgets-stats-from-website.plist`) auto-started the host at login, double-clicking `Stats Widget from Website.app` in Finder returned `-600 / "Application isn't running"`. No Dock icon bounce, no window. `bootout` the LaunchAgent → Finder double-click immediately works, Trackers window opens, Dock icon visible. Verified empirically.
**Root cause:** LaunchAgent plist's `ProgramArguments` directly exec'd the host binary. macOS registers a binary started this way as an `osservice` under launchd, NOT as a foreground app via LaunchServices. When the user then double-clicks the .app in Finder, LaunchServices sees the bundle ID is already running (as the osservice), refuses to spawn a second foreground instance (single-instance policy), and the existing osservice can't receive the open event because it has NO LaunchServices identity. Net result: `-600` to the user. The osservice / LaunchServices duality is the load-bearing fact — `LSUIElement` flipping, Dock-icon-visibility, and activation-policy work were ALL irrelevant to this bug.
**Fix:** v0.21.35 — switch to `SMAppService.mainApp` for login-item registration. (1) `AppDelegate.applicationDidFinishLaunching`: removed `LaunchAgentManager.ensureInstalledAndBootstrapped()` call; added one-shot `LaunchAgentManager.removeLegacyHostLaunchAgent()` (bootouts the legacy plist + deletes it from disk); added `try LoginItemManager.setEnabled(true)` to register the .app as a login item via the modern macOS 13+ ServiceManagement API. (2) `LaunchAgentManager.swift`: gutted to just the one-shot migrator — `removeLegacyHostLaunchAgent()` + supporting helpers. All install/bootstrap/write-plist code removed (not just commented out). (3) `LoginItemManager.swift`: unchanged — was already in place since v0.21.0, just hadn't been wired in.
**Commit:** <pending — see git log for v0.21.35>
**Guard:** (a) `LaunchAgentManager.swift` top-of-file doc-comment block explains WHY this file is now migration-only and links to this LEARNINGS entry. (b) `AppDelegate` SMAppService block has an explicit comment naming the `-600` symptom + the osservice/LaunchServices duality. (c) Verification after install: `ls ~/Library/LaunchAgents/com.ethansk.macos-widgets-stats-from-website.plist` should return "No such file or directory" after one launch of v0.21.35+; `sfltool dumpbtm | grep -A 3 macos-widgets-stats-from-website` should show it as an SMAppService login item. If a future agent considers re-introducing a direct-binary-spawn LaunchAgent for ANY reason, re-read this entry first — that pattern is what caused the bug. The host-watchdog at `~/.claude/scripts/stats-widget-host-watchdog.sh` (line 262) already gracefully no-ops when the plist is absent, so the migration is safe; the watchdog itself should be deprecated in a follow-up since it's chasing a failure mode that can no longer occur.
---

---
**Date:** 2026-05-26T14:07:50Z
**Trigger:** voice 4178 (2026-05-26): 'I didn't told you in the first place to do it like producer player. So why didn't you?'
**Symptom:** Release pipeline diverged from Producer Player (tag-only instead of push+tag)
**Root cause:** Agent (MBP-CC) unilaterally switched release.yml to tag-only on 2026-05-24 (commit ebc9198), attributed change to 'voice 3991' which was actually about Xcode, not release triggers. Self-rubber-stamped via agent-bridge msg-3db7c68a with no Ethan instruction.
**Fix:** Restored push: branches [main, master] alongside tags: ['v*'] in release.yml. prepare_release_metadata.py already supports both flows (see 'Producer Player-style branch releases' comment ~line 100). check-tag-race guard handles bump-and-tag.sh's branch-then-tag double-fire.
**Commit:** 4e3604a
**Guard:** RETRO-release-trigger-2026-05-26.md committed as institutional memory; comment block in release.yml now references the retro instead of the fabricated voice 3991 attribution
---

---
**Date:** 2026-05-26T14:00:00Z
**Trigger:** Ethan opened v0.21.31 from Finder, nothing happened (no Dock icon, no window). Asked for the app to behave like a normal Mac app — Dock icon + auto-open prefs on launch — while keeping menu-bar agent benefits for widget refresh.
**Symptom:** v0.21.0–v0.21.31 ran as `LSUIElement=true` + `NSApp.setActivationPolicy(.accessory)`. Double-clicking the .app in Finder produced NO visible feedback: no Dock icon bounce, no window, no menu-bar flash visible to a user who wasn't already looking at their menu bar. The host process was running fine and the menu-bar status item was present, but the launch UX read as "the app is broken / didn't open" to a normal user.
**Root cause:** The v0.21.0 commit comment block treated `LSUIElement=true` as load-bearing for the widget-refresh budget / chronod cadence. That was wrong. The chronod widget budget (~40-70 timeline reloads/day for non-foreground apps) is governed by TWO things: (a) host-process longevity — kept alive via the host-watchdog LaunchAgent + KeepAlive — and (b) reload cadence — `BackgroundScheduler` defaults to 30 min per tracker, well under budget. `LSUIElement` does not factor into either. Background-window apps (Dock-visible, no foregrounded window) and pure LSUIElement agents fall into the same chronod bucket. So flipping LSUIElement off costs us nothing on widget refresh — but gives us a Dock icon, auto-open-on-launch, Cmd-Tab discoverability, and reopen-on-Dock-click.
**Fix:** v0.21.32 — hybrid UX. (1) `Info.plist`: `LSUIElement` true → false. (2) `AppDelegate.applicationDidFinishLaunching`: removed `setActivationPolicy(.accessory)`, replaced with `setActivationPolicy(.regular)`; added an unconditional `MainPreferencesWindowController.shared.showWindow()` 1s after launch (was previously gated on `shouldShowFirstLaunchFlow`). (3) `AppDelegate`: added `applicationShouldTerminateAfterLastWindowClosed` → false so the host stays alive when prefs window closes (BackgroundScheduler continues running for widget refresh). The existing `applicationShouldHandleReopen` already handled Dock-click-to-reopen. (4) `MainPreferencesWindowController.windowWillClose`: removed the `setActivationPolicy(.accessory)` revert — Dock icon now stays visible after window close. (5) `MenuBarController` kept as redundant access point (same hybrid pattern as Bartender / Time Out / iStat Menus). Commit: `<pending — see git log>`.
**Guard:** Inline comment block on the `LSUIElement` key in `MacosWidgetsStatsFromWebsite/Apps/MainApp/Info.plist` AND `project.yml` (targets.MacosWidgetsStatsFromWebsite.info.properties.LSUIElement — this is the merged source of truth that xcodegen produces and ships) explicitly documents WHY this is false. **GOTCHA — v0.21.32 first attempt:** flipped only the source Info.plist's LSUIElement to false but missed `project.yml`'s `info.properties.LSUIElement: true` directive, which xcodegen merges INTO the built Info.plist and overrides the raw source. Result: shipped v0.21.32 had LSUIElement=true in the built bundle. Fixed in v0.21.33 by also flipping the project.yml directive. ALWAYS check `/usr/libexec/PlistBuddy -c "Print :LSUIElement" "Contents/Info.plist"` on the built app to verify, not the raw source. After install, `Stats Widget from Website.app` should show in the Dock with a clickable icon, and double-clicking it from Finder should bring its prefs window to the foreground. If the Dock icon doesn't appear, LSUIElement is still true somewhere — check `project.yml` first.
---

---
**Date:** 2026-05-26T00:00:00Z
**Trigger:** Voice 4166 (2026-05-26): "Feel free to try and get the mini to use Codec's computer use. Invoke it from the command line or something to get it working if needed and see it through." + MBP fresh install of v0.21.30 SIGKILL'd by kernel.
**Symptom:** Stats Widget from Website v0.21.30 (and any earlier version) refuses to launch on a clean install via `launchctl bootstrap` or direct exec — process exits with code 137 (SIGKILL) before main() runs. `/usr/bin/log show --predicate 'process == "amfid"'` shows: `amfid: Restricted entitlements not validated, bailing out. Error: Code=-413 "No matching profile found"` followed by `taskgated-helper: Disallowing com.ethansk.macos-widgets-stats-from-website because no eligible provisioning profiles found`. Existing installs that were running before this never tripped because AMFI cached the original grant; only fresh installs surface it.
**Root cause:** The host .app's entitlements include `com.apple.security.application-groups` and `keychain-access-groups`, both AMFI-restricted on macOS Sonoma+. Restricted entitlements require an embedded Developer ID provisioning profile (`Contents/embedded.provisionprofile`) for AMFI to validate them at exec time. The Sparkle / `method=developer-id` distribution flow in `.github/workflows/release.yml` ships PROFILE-FREE by design (see `scripts/ExportOptions.plist` comment). Result: signed bundle with restricted entitlements + no embedded profile → AMFI -413 → kernel SIGKILL. The widget appex has the same entitlement but launches under chronod / Plugin Kit which evaluates extensions under the parent's already-validated identity, so the widget itself didn't trip the same path.
**Fix:** v0.21.31 — removed `com.apple.security.application-groups` and `keychain-access-groups` from `MacosWidgetsStatsFromWebsite/Apps/MainApp/MacosWidgetsStatsFromWebsite.entitlements` (host only — widget keeps the entitlement because the appex IS sandboxed and MUST go through the security API). Updated `MacosWidgetsStatsFromWebsite/Shared/AppGroup/AppGroupPaths.swift` `sharedContainerURL()` to fall back to manually building `~/Library/Group Containers/<identifier>/` when `containerURL(forSecurityApplicationGroupIdentifier:)` returns nil — the unsandboxed host can read+write this path directly without the entitlement, and the widget reaches the same physical directory through the security API, so shared data still flows. Updated `scripts/build.sh` to only require app-groups entitlements + profile on the widget appex, not the host. Keychain sharing still works because `KeychainHelper.swift` already falls back from access-group to default-group on each candidate. Commit: `<pending>`.
**Guard:** v0.21.31 ships and `find "/Applications/Stats Widget from Website.app" -name "embedded.provisionprofile"` MUST still show no host-level profile, AND `codesign -d --entitlements - .../Contents/MacOS/MacosWidgetsStatsFromWebsite | grep application-groups` MUST return nothing on the host (presence on the widget appex is correct + required). Adding either entitlement back to host without embedding a Developer ID Direct Distribution profile WILL reproduce the AMFI -413 SIGKILL — the entitlements file has an inline comment block warning future agents off doing so.
---

---
**Date:** 2026-05-24T22:50:00Z
**Trigger:** Voices 4019 + 4020 (2026-05-24): "Can you increase the timeout then? So let it have longer time to load. Also, maybe set the chat GPT ones to happen every ten minutes anyway, twenty minutes. What would Cloudflare not start rate limiting me on?" + "Also, can we only show the error message if, after three consecutive failed attempts, the error notification?"
**Symptom:** ChatGPT-domain trackers were timing out at the 30s outer scrape deadline (selectorPoll deadline at ~24-25s elapsed) AND occasionally getting Cloudflare-challenged on every scrape because the 30 min default cadence sat at the edge of Cloudflare's per-IP rate-limit window. Auto-repair agent + macOS notification then fired on EVERY single transient failure, even when the next scrape recovered cleanly.
**Root cause:** (1) Cloudflare JS-challenge on chatgpt.com / *.openai.com pages can hold the metric element offscreen for 10-20s, clipping the 25s inner selector-poll deadline. Claude pages don't have this issue. (2) Hammering ChatGPT URLs every 30 min trips Cloudflare's rate heuristic; 15 min cadence stays under the threshold. (3) HookExecutor's .onFailure trigger fired immediately on first failure with no consecutive-failure gate, even though TrackerAttentionNotifier already had a `>= 3` gate for the system notification — so the two layers were inconsistent.
**Fix:** v0.21.29: added `Tracker.isChatGPTDomain(url:)`, `Tracker.scrapeTimeoutSec` (60s for ChatGPT, 30s otherwise), `Tracker.effectiveRefreshIntervalSec` (floors ChatGPT at 900s). ChromeCDPScraper armTimeout + inner selectorPoll deadline both derive from `tracker.scrapeTimeoutSec`. BackgroundScheduler.fireScrapeLifecycleHooks now suppresses .onFailure hooks when `consecutiveFailureCount < 3` AND logs the suppression. auto-repair-tracker.sh duplicates the gate defensively (in case a user-authored hook bypasses the Swift gate). Scheduler "rescheduled" log gains `configuredIntervalSec` + `domainCadenceFloor` so post-hoc you can tell whether the override fired.
**Commit:** <pending — see git log>
**Guard:** Activity-log gate: "rescheduled" log lines for ChatGPT trackers should show `intervalSec=900 domainCadenceFloor=chatgpt-15min`; "started scrape" log lines for ChatGPT trackers should show `timeoutSec=60`. Auto-repair / TrackerAttentionNotifier should both fire at the same moment (failure #3), never on failure #1.
---

---
**Date:** 2026-05-24T02:58:22Z
**Trigger:** Voice 3988 (2026-05-24): 'Again, I see selector needs something. What the fuck? Investigate the logs. ... Should we slow slow it down a bit, combine them, stagger them better? Maybe it needs to be staggered better.'
**Symptom:** Stats Widget showing random warning icons (⚠) instead of tracker values + frequent 'CDP websocket disconnected' / 'Timed out loading' scrape failures across all 4 trackers (Claude session, Claude weekly, ChatGPT session, ChatGPT codex). Pre-v0.21.14 log was a continuous storm of disconnects.
**Root cause:** Parallel scrapes against the same Chromium browser profile shared a single CDP websocket. When two trackers' scrapes fired within ~1s of each other (which BackgroundScheduler did every cycle), the first to finish would call Page.close, which dropped the shared websocket — and the second scrape's selector-poll loop then hit 'The CDP websocket disconnected' for ~30s of retries before timing out. Surfaces to the user as warning icon + stale data.
**Fix:** v0.21.14: introduced 15s per-profile scrape-start stagger via new lastScrapeStartedAt watermark in ChromeBrowserProfile + reserveScrapeStart() called from ChromeCDPScraper.scrape() BEFORE any DispatchQueue.main.async. Watermark stores PROJECTED start time inside queue.sync so 4 simultaneous reserves stagger to 0s/15s/30s/45s instead of all racing. Also v0.21.12: pin in-flight scrape tabs against orphan sweep so a sweep can't close a tab a sibling scrape is using.
**Commit:** fbd1fe1
**Guard:** Activity-log gate: zero 'CDP websocket disconnected' lines over 10 consecutive scrape cycles post-install. The [scheduler] staggering scrape log line ALSO fires whenever stagger applies, so it can be greped for to confirm the watermark code is actually executing.
---

---
**Date:** 2026-12-02
**Trigger:** Audit optional local app replacement against the canonical temporary-staging rule.
**Root cause:** `build.sh --install` removed the installed bundle before copying, so a partial copy had no immediate restoration path. Standard Sparkle installs were separate and unaffected.
**Fix:** `scripts/install-local-app.swift` owns native destination-volume staging and atomic replacement; `build.sh --install` delegates after its existing signing and CLI smoke gates. Follow the [canonical staging rule](/Users/ethansarif-kattan/.codex/skills/development-workflow/references/macos-app-artifacts.md#temporary-staging-for-installed-apps); keep app-specific commands in AGENTS.md.
**Guard:** `bash scripts/test-local-app-replacement.sh` runs disposable filesystem fixtures for success, repeat, first install, restoration, interruption/re-entry, ownership, foreign files, same-volume/outside-Applications refusal and fallback. Production CLI/signing/runtime actions are excluded from fixture execution. No app install or runtime qualification is implied by these checks.
