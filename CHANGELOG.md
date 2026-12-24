# Changelog

All notable changes to LastSeenDiscord are documented here. Versions are listed newest first.

## [1.2.2]

### Changed

- Add automated Paper 26.4 alpha and 26.4.1 beta API compatibility checks while retaining the Paper 26.3 release baseline and a single release JAR.
- Modernize administrative command replies using Adventure Components while preserving text, colors, permissions, and command behavior.
- Verify beta release packaging without publishing, including versioned JAR metadata, Java 25 bytecode and SHA-256 checksum.
- Clarify Minecraft version compatibility and upgrade instructions without raising the minimum server version.

### Dependencies

- Update the default Paper API to `26.3.build.278-stable` and pin experimental compatibility checks to `26.4.build.71-alpha` and `26.4.1.build.90-beta`.
- Update `actions/setup-java` from `6.1.0` through `6.2.0` to `6.3.0`.
- Update `gradle/actions/setup-gradle` from `6.4.1` to `6.5.0`.
- Update Gradle wrapper from `9.8.2` through `9.9.1` to `9.9.4`.

## [1.2.1]

### Security

- Disable Discord mentions in webhook message payloads.

### Added

- Add sync status, safe webhook test, and confirmed message-state reset commands with permissions and tab completion.
- Add optional page numbers, repeated headings, and filtered activity summaries for multi-message Discord output.
- Add configurable activity timezone, date format, and Discord-native timestamp output.

### Dependencies

- Update Paper API to `26.3.build.244-stable`.
- Update Gson to `2.15.0` and Gradle to `9.8.2`.
- Update GitHub Actions dependencies.

## [1.2.0]

### Added

- Add composable player filters for whitelist-only output, case-insensitive name exclusions, UUID exclusions that survive name changes, and ALL/ACTIVE/INACTIVE activity filtering. Filtering is applied before Discord pagination.

### Changed

- Target the Paper 26.3 stable API and declare `api-version: '26.3'` for the plugin.
- Refresh the pinned Paper 26.3 API from beta build 136 through beta build 159, then to stable build 178.
- Replace deprecated `JavaPlugin#getDescription()` metadata access with `JavaPlugin#getPluginMeta()` when constructing the Discord HTTP user agent.
- Bumped `actions/setup-java` from `6.0.0` to `6.0.1`, and `gradle/actions/setup-gradle` from `6.3.0` to `6.4.0` in the github-actions group.

### Fixed

- Allow release tags with prerelease suffixes such as `1.2.0-beta.1` when their base version matches the project version, and build prerelease JAR/plugin metadata using the full prerelease version.

### Dependencies

- Update `io.papermc.paper:paper-api` to `26.3.build.178-stable`.
- Update `gradle-wrapper` to `9.8.0`.

## [1.1.2]

### Fixed

- Build threaded Discord webhook message URLs from parsed URI components so edit and delete endpoints place `/messages/{id}` before existing query parameters, while preserving query values and handling trailing slashes correctly.
- Shut synchronization down cleanly by invalidating in-flight state mutations, dropping queued and retry work, cancelling delayed retries, and force-stopping the webhook HTTP client so late completions cannot write stale runtime state.
- Move player-list sorting, activity classification, Discord formatting, escaping, and pagination off the Minecraft server thread. Synchronization now captures only Bukkit-owned player/configuration data synchronously into immutable records before rendering and sending asynchronously.
- Keep normal edit-only synchronizations write-free when managed Discord message IDs are unchanged. Generated message state remains outside `config.yml` in atomic `message-state.json`, preventing synchronization from overwriting unrelated administrator configuration edits.
- Centralize startup and reload validation for webhook, activity, scheduling, debounce, toggle, header, and legacy message-ID settings. Invalid scalar values now produce field-specific safe warnings, scheduling values are bounded before tick conversion, invalid timestamp sources fall back to `LAST_SEEN`, and malformed or duplicate stored IDs cannot enter active state.
- Preserve version 1/2 `message-state.json` IDs and deferred legacy IDs from older configuration while binding them to the first valid configured webhook identity instead of discarding tracked messages.
- Retain existing tracked message state when the webhook is temporarily blank, placeholder, or otherwise unconfigured so restoring the same destination does not create duplicate messages.
- Include `thread_id` in the non-secret webhook state identity, including percent-encoded query-name forms, so changing Discord threads starts a separate managed message lifecycle while webhook token rotation preserves the existing one.

### Changed

- Configure Dependabot to keep Gradle and GitHub Actions dependencies current on `dev`, while leaving the Paper API pinned for manual updates.
- Debounce join and quit synchronization requests with a configurable trailing-edge window so bursts of player activity produce one final update. `updates.event-debounce-seconds` defaults to 5 seconds, is clamped to 0-60 seconds, and can be set to 0 to disable debouncing; `/lsd sync` remains immediate.

### Added

- Add deterministic loopback HTTP integration tests for the real webhook client, covering request construction, top-level message-ID parsing, Discord unknown-message recovery, rate-limit delays, and controllable delayed responses without contacting Discord.
- Add configuration boundary and migration regression tests covering legacy settings, scheduling limits, invalid timestamp values, webhook-secret redaction, and malformed or duplicate message IDs.

### Dependencies

- Update `io.papermc.paper:paper-api` to `26.2.build.121-stable`
- Update `com.google.code.gson:gson` to `2.14.0`
- Update `org.junit:junit-bom` to `6.1.3`
- Update `gradle-wrapper` to `9.7.1`
- Update `actions/checkout` to `7.0.1`
- Update `actions/setup-java` to `6.0.0`
- Update `gradle/actions/setup-gradle` to `6.3.0`
- Update `actions/upload-artifact` to `7.0.1`

## [1.1.1]

### Security

- Validate official HTTPS Discord webhook URLs and prevent webhook IDs, tokens, full URLs, response bodies, and unsanitized exception details from appearing in plugin error logs.

### Fixed

- Replace the pending/running flag race with a synchronized request queue so accepted synchronization requests cannot become permanently stranded.
- Add finite HTTP connection and request timeouts.
- Cap Discord rate-limit delays and schedule retries without sleeping the synchronization worker.
- Parse Discord responses with Gson and accept only a valid top-level message ID.
- Persist every newly created message ID atomically before continuing to the next page.
- Recreate a tracked Discord message when Discord confirms that it was deleted, then immediately persist the replacement ID.
- Retry HTTP 429 responses, temporary network failures, timeouts, and Discord server errors with bounded exponential backoff and jitter.
- Prevent ambiguous create requests from being retried when Discord may have accepted the message but its response was lost. A durable safety block now requires explicit administrator recovery before another create is attempted.
- Preserve a successfully returned message ID even if plugin shutdown begins while its create request is in flight.
- Treat a successful create response without a valid message ID as ambiguous and pause further creation.
- Retain known message IDs in memory and pause creation if runtime-state persistence fails.
- Disable synchronization when an existing `message-state.json` cannot be read instead of falling back to stale legacy state.
- Preserve the valid single-message legacy ID when the configured legacy ID list contains only blank or invalid entries.
- Treat HTTP 5xx responses to message creation as ambiguous outcomes so the create request is never retried automatically.
- Disable synchronization when legacy message IDs cannot be migrated into durable runtime state.
- Persist a write-ahead creation intent before every Discord POST, preventing message creation when runtime state is unwritable.
- Clear the write-ahead intent before retrying a create request that Discord definitively rejected, including HTTP 429 responses.
- Reject manual create recovery while a Discord create request is still in flight.
- Keep non-create persistence safety blocks recoverable by distinguishing them from active create intents.
- Treat only Discord's explicit unknown-message response as a successful deletion; propagate other HTTP 404 errors.
- Require atomic runtime-state replacement instead of risking a missing or truncated safety record on unsupported filesystems.
- Force state-directory metadata to stable storage after atomic replacement before allowing Discord synchronization to continue.

### Changed

- Move managed Discord message IDs from user configuration into atomic `message-state.json` runtime state. Existing `message-ids` and legacy `message-id` values migrate automatically.
- Remove the obsolete `com.example.lastseendiscord` implementation so the plugin ships one authoritative code path.
- Pin the Paper API dependency to `26.2.build.120-stable` and set the project version to `1.1.1`.

### Added

- Add deterministic regression tests for synchronization queuing, JSON parsing, webhook validation and URL construction, retry bounds, atomic message-state persistence, interrupted page creation, and deleted-message recovery.
- Add GitHub Actions validation for pushes and pull requests.
- Add a release workflow that verifies the release tag, runs the tests, and attaches one versioned plugin JAR plus its SHA-256 checksum.
- Add a server-owner README covering installation, configuration, commands, upgrades, behavior, troubleshooting, and source builds.
- Add `/lsd recover-create confirm` for safely resuming creation after an ambiguous Discord response.

## [1.1.0]

### Fixed

- Split large activity lists across multiple Discord messages instead of truncating output.
- Collect Bukkit-owned player data on the server thread before making asynchronous Discord requests.
- Add compatibility fallback behavior between last-seen and last-login timestamps.
- Derive request metadata from the plugin's actual name and version.

## [1.0.0]

### Added

- Initial release with scheduled, join-triggered, quit-triggered, and manual synchronization.
- Alphabetical active/inactive player listing through a Discord webhook.
- `/lastseendiscord reload` and `/lastseendiscord sync` commands with the `/lsd` alias.

