# LastSeenDiscord

LastSeenDiscord is a Paper plugin that maintains a Discord webhook message showing every known player's activity status. Players are listed alphabetically as active or inactive using a configurable threshold, and large lists are automatically divided across multiple Discord messages.

## Requirements

- Paper 26.3 (minimum supported server version)
- Java 25
- A Discord channel in which you can create a webhook

### Minecraft version compatibility

LastSeenDiscord 1.2.2 retains the Paper 26.3 API baseline and uses a single plugin JAR. CI compiles and runs the automated test suite against Paper 26.3 stable, 26.4 alpha, and 26.4.1 beta. The 26.4 and 26.4.1 checks are experimental API checks, not confirmation of live-server or stable runtime support. The same JAR is intended for all three versions; no separate 26.4 JAR is distributed.

## Installation

1. Download the release JAR from the repository's Releases page.
2. Stop the Minecraft server.
3. Place the JAR in the server's `plugins` directory.
4. Start the server once to create `plugins/LastSeenDiscord/config.yml`.
5. Create a webhook in the Discord channel that should contain the activity list.
6. Copy the webhook URL into `discord.webhook-url` in `config.yml`.
7. Run `/lsd reload` in game or restart the server.

Treat the Discord webhook URL like a password. Anyone who has it can post through that webhook, so do not publish `config.yml` or paste an unredacted URL into logs or support messages.

## Commands and permissions

| Command | Permission | Purpose |
|---|---|---|
| `/lsd status` | `lastseendiscord.status` | Show sync state, last attempt/success, queue/retry state, and tracked page count without exposing webhook secrets. |
| `/lsd test` | `lastseendiscord.test` | Perform a non-mutating GET check of the configured webhook. It does not create, edit, or delete messages. |
| `/lsd sync` | `lastseendiscord.sync` | Queue an immediate Discord update, bypassing the join/quit debounce window. |
| `/lsd reload` | `lastseendiscord.reload` | Reload and validate `config.yml`, restart the automatic schedule, and queue an update. |
| `/lsd recover-create confirm` | `lastseendiscord.recover` | Resume message creation after an ambiguous Discord response. Check the channel and remove any untracked duplicate page before confirming. |
| `/lsd reset messages confirm` | `lastseendiscord.reset` | Forget all tracked Discord page IDs after reconciling the old pages. This does not delete Discord messages or automatically sync. |

`lastseendiscord.admin` grants all LastSeenDiscord commands and defaults to server operators. Individual command permissions default to false and can be granted separately. `/lastseendiscord` is the full command name. The command includes permission-aware help and tab completion.

The reset command is intentionally guarded. Before running it, reconcile or delete the old managed Discord pages; otherwise a later sync can create duplicate pages because the plugin no longer knows their IDs.

## Configuration

| Setting | Default | Purpose |
|---|---:|---|
| `discord.webhook-url` | placeholder | Discord webhook used for the activity messages. Official HTTPS Discord webhook URLs are required. Invalid values disable synchronization until corrected. |
| `discord.header` | `**Server Activity Status**` | Optional text placed above the list. |
| `discord.include-last-seen-date` | `false` | Adds a `YYYY-MM-DD` activity date to each player. |
| `discord.presentation.show-page-numbers` | `false` | Shows `Page X of Y` on every managed Discord page. |
| `discord.presentation.repeat-header` | `false` | Repeats the configured header on continuation pages using a compact safe heading. |
| `discord.presentation.show-summary` | `false` | Shows total, active, and inactive counts on every page after all player filters are applied. |
| `activity.inactive-after-days` | `30` | Number of days without activity before a player is marked inactive. Values below `1` are normalized to `1`. |
| `activity.timestamp-source` | `LAST_SEEN` | Uses `LAST_SEEN` or `LAST_LOGIN`, with the other timestamp as a compatibility fallback. Invalid values use `LAST_SEEN`. |
| `activity.timezone` | `UTC` | IANA timezone used for activity dates in `DATE` mode, such as `America/New_York`. Invalid values fall back to UTC. |
| `activity.date-format` | `uuuu-MM-dd` | Java `DateTimeFormatter` pattern used in `DATE` mode. Invalid, multiline, or oversized patterns fall back to the default. |
| `activity.date-display` | `DATE` | `DATE` uses the configured timezone/format. `DISCORD` outputs a Discord-native `<t:epoch:F>` timestamp localized by each Discord client. |
| `filters.whitelist-only` | `false` | When enabled, only players currently present in the Minecraft whitelist are included. |
| `filters.excluded-uuids` | `[]` | UUIDs to exclude. UUID exclusions remain effective across Minecraft name changes. |
| `filters.excluded-names` | `[]` | Player names to exclude, matched case-insensitively. UUID exclusions are preferred for long-term exclusions. |
| `filters.activity` | `ALL` | Controls activity-state filtering: `ALL`, `ACTIVE`, or `INACTIVE`. |
| `updates.interval-minutes` | `1440` | Automatic synchronization interval. Valid range is `1`-`525600` minutes; out-of-range values are clamped. |
| `updates.update-on-join` | `true` | Requests an update when a player joins. Join/quit requests are debounced together. |
| `updates.update-on-quit` | `true` | Requests an update when a player leaves. Join/quit requests are debounced together. |
| `updates.update-on-enable` | `true` | Queues an update when the plugin starts. |
| `updates.event-debounce-seconds` | `5` | Trailing-edge debounce window for join/quit updates. Valid range is `0`-`60` seconds; values are clamped to that range and `0` disables debouncing. |

Every supported setting is validated at startup and again by `/lsd reload`. Invalid scalar values produce field-specific warnings and use a safe default or boundary value where possible. Webhook validation messages never include the configured webhook URL or token.

Player filters are composable. For example, `filters.whitelist-only: true` can be combined with UUID/name exclusions and `filters.activity: INACTIVE` to show only inactive whitelisted members after exclusions. Filtering is applied before Discord message pagination, so page creation/removal reflects only the final filtered player set. Existing installations keep the previous behavior because all filter defaults include every known player.

Multi-page presentation options are also opt-in. Page numbers, repeated headings, and summary counts default to disabled so existing installations keep the previous message format. When summaries are enabled, their total/active/inactive counts are calculated after filtering and remain the same across all pages in that synchronization.

Activity date rendering is deterministic when enabled. `activity.timezone` defaults to `UTC` instead of the server operating system timezone, and `activity.date-format` defaults to `uuuu-MM-dd`. Set an IANA zone such as `America/New_York` when you want fixed community-local rendering. `activity.date-display: DISCORD` ignores those two presentation settings and sends Discord's `<t:epoch:F>` syntax so each viewer sees the timestamp in their own Discord locale/timezone.

The deprecated `discord.message-ids` and `discord.message-id` values are retained only to migrate installations upgrading from version 1.1.0 or earlier. Malformed or duplicate legacy IDs are ignored and reported during validation. Version 1.1.1 and later store generated message IDs in `message-state.json`; malformed or duplicate IDs in that runtime-state file cause synchronization to fail closed instead of entering active state. Do not edit `message-state.json` while the server is running.

## How synchronization behaves

- Bukkit player data is collected on the Minecraft server thread; sorting, formatting, pagination, and Discord requests run asynchronously.
- Join and quit requests use a trailing-edge debounce. Each new player activity event resets the configured window, so a burst produces one synchronization using the newest captured player data.
- If the debounced activity request fires while a synchronization is already running, it is coalesced into the guaranteed follow-up pass rather than being lost.
- `/lsd sync` is always immediate and bypasses the event debounce. It does not cancel a still-pending event debounce, so a later activity pass can still run if player activity was already waiting to be synchronized.
- Discord requests run asynchronously and have finite connection and request timeouts.
- Webhook create/edit payloads explicitly disable all Discord mentions, so configured headings or other rendered text cannot ping users, roles, `@everyone`, or `@here`.
- Requests made during an active synchronization are coalesced into a guaranteed follow-up pass.
- Discord rate limits, temporary network errors, and server errors retry with bounded exponential backoff.
- A create request whose delivery cannot be determined is never retried automatically. The durable safety block prevents later scheduled updates and restarts from creating another page until an administrator resolves it.
- If a tracked Discord message is deleted, only that page is recreated.
- Each created or replacement message ID is saved atomically before the next page is processed.
- Synchronization shutdown invalidates in-flight state updates, clears queued work, cancels delayed retries, and stops the webhook HTTP client so late completions cannot write stale runtime state.

## Updating from an older version

1. Stop the server.
2. Ensure the server meets the minimum Paper 26.3 and Java 25 requirements. Existing Paper 26.3 servers do not need to upgrade to 26.4 or 26.4.1.
3. Back up `plugins/LastSeenDiscord`, including its configuration and `message-state.json` if present.
4. Replace the old JAR with the new release JAR; keep only one LastSeenDiscord JAR in the plugins directory.
5. Start the server and confirm that the plugin enables successfully and retains its existing message state.
6. Run `/lsd sync` and verify that the existing Discord messages update instead of being duplicated.

Version 1.2.2 keeps the Paper 26.3 baseline and requires no configuration or message-state migration when upgrading from 1.2.1. Version 1.2.0 raised the supported server baseline to Paper 26.3 while retaining Java 25. Existing 1.1.x configuration keys remain compatible with 1.2.0. Newer options such as `updates.event-debounce-seconds` and the player filters use their documented defaults when absent from an older configuration file. The legacy `discord.include-last-login-date` setting is still recognized when `discord.include-last-seen-date` is not explicitly set.

## Troubleshooting

- **The plugin says the webhook is not configured:** Replace the placeholder with the complete webhook URL, save the file, and run `/lsd reload`.
- **The plugin rejects the webhook URL:** Create or copy a standard HTTPS webhook URL from Discord. Proxy URLs and non-Discord hosts are not accepted. Validation errors intentionally do not print the supplied webhook URL or token.
- **A configuration value is being normalized:** Read the field-specific warning in the server log, correct the value in `config.yml`, and run `/lsd reload`. Scheduling and debounce values are clamped to their documented safe ranges.
- **The list is temporarily stale:** Check the server log for a sanitized HTTP status or retry notice. Temporary failures retry automatically, and `/lsd sync` can queue another update.
- **Join/quit updates feel delayed:** `updates.event-debounce-seconds` intentionally waits for player activity to settle before syncing. Lower the value or set it to `0` to disable event debouncing.
- **A Discord page was deleted:** Run `/lsd sync`; the missing page is recreated and its new ID is saved automatically.
- **Message creation is paused after an unknown outcome:** Inspect the Discord channel for the page that may have been created. Delete any untracked duplicate page, then run `/lsd recover-create confirm` to clear the durable safety block and synchronize again.
- **`message-state.json` cannot be read:** Synchronization stops to avoid creating duplicate messages. Reconcile the managed messages in Discord, then repair, restore, or remove the invalid state file while the server is stopped and restart the server.
- **Legacy message-ID migration fails:** Synchronization also stops if durable runtime state cannot be created. Fix the plugin data directory permissions or free disk space, then restart the server.
- **Atomic state replacement is unsupported:** Place the plugin data directory on a filesystem that supports atomic file moves. Synchronization fails closed rather than risking a corrupted or missing message-state record.
- **State-directory synchronization is unsupported:** Runtime state also requires the filesystem to support syncing directory metadata after an atomic move. The plugin fails closed if it cannot confirm that the rename is durable.
- **The build fails locally:** Use JDK 25 and run `./gradlew clean test build`.

## Building from source

```bash
./gradlew clean test build
```

The default build uses Paper API `26.3.build.278-stable` and retains `api-version: '26.3'` with Java 25. CI also compiles and runs the automated tests against the final 26.4 alpha API and the pinned 26.4.1 beta API:

```bash
./gradlew clean test build -PpaperApiVersion=26.4.build.71-alpha
./gradlew clean test build -PpaperApiVersion=26.4.1.build.90-beta
```

The override is for development checks, not distribution. Only the default 26.3 build is uploaded as a CI artifact or used by the release workflow. The alpha and beta jobs do not upload distributable JARs. Live-server validation is still needed; passing CI does not establish runtime compatibility.

The plugin JAR is written to `build/libs/lastseen-discord-<version>.jar`. Pull requests and development branches are verified by GitHub Actions. The release workflow accepts a matching stable tag (for example, `1.2.2`) or prerelease tag (for example, `1.2.2-beta.1`), with or without a leading `v`. It builds a single JAR using the 26.3 API baseline, sets the plugin version to match the release version, verifies packaged metadata and Java 25 bytecode, and attaches the JAR and its SHA-256 checksum. CI also exercises the same release-packaging script with a beta tag without publishing a release. To run the equivalent check locally using Bash, Python 3, JDK 25 and sha256sum:

```bash
bash .github/scripts/check-release-packaging.sh
```

For the 1.2.2 beta, publish `1.2.2-beta.1` as a GitHub prerelease from the intended development commit. The release workflow attaches `lastseen-discord-1.2.2-beta.1.jar` and its `.sha256` checksum. The Paper API version is not part of the release tag.

This project is licensed under the MIT License. See [LICENSE](LICENSE).

