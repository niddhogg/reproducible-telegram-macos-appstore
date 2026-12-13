# The reconstructed core changes

telegram-macos `7dde3d61f186f17a62daf8cefd0a431f800992e8` (the 13.3.0 release commit) pins its `submodules/telegram-ios`
core to commit `f58daae7060b739ec19bce6e7e8aedf20c370e9e`. That commit is not in github.com/TelegramMessenger/Telegram-iOS
(GitHub API: "No commit found", 2026-12-10); the submodule's URL in `.gitmodules`,
`git@gitlab.com:peter-iakovlev/telegram-ios.git`, asks for credentials over HTTPS, so that repository is not publicly
readable (checked 2026-12-10). The closest public core is `30eae38cf988f4c560f4b9e5c9401ef0b0bc530d`. Built on it, most
of `SharedCore` and the main executable already matched the App Store binary; the rest differed in six files. We rewrote
those files until their compiled functions were byte-identical to Telegram's binary. The result is
[../patches/telegram-ios-30eae38cf9-unpublished-core.patch](../patches/telegram-ios-30eae38cf9-unpublished-core.patch)
(6 files, 545 lines added, 109 removed).

| File | What the six files add to 30eae38cf9 |
|---|---|
| Postbox/Sources/PreferencesTable.swift | a cache of aged entries (`agedEntries`) with get/set/count/age/clear and a guarded commit loop |
| Postbox/Sources/MediaBoxFileCipher.swift | a migration key and 56-byte HMAC'd markers (`TGMBMIG1` migrated, `TGMBUNR1` unreadable), `private static let formatVersion` |
| Postbox/Sources/MediaBoxEncryptionMigration.swift | the encryption migration rewritten: a replaceable environment (clock, readdir, volume checks, a rename probe), a scan in batches with hard-link groups, a watermark marker so unchanged files are skipped next time |
| Postbox/Sources/MediaBoxContent.swift | `removeUnreadableFiles(inDirectory:)` with its own watermark marker |
| Postbox/Sources/MediaBox.swift | a sweep of stale encryption scratch files, a longer migration log line |
| TelegramCore/.../Peers/RecentPeers.swift | recently used inline bots deduplicated after sorting |

What this is and is not:

- It is code that compiles to exactly the shipped instructions, both architectures, and it does what the binary does.
- It is not Telegram's source. Private names (functions, types, locals) are ours: the stripped binary does not contain
  them. Public symbol names, strings and type names that the binary carries are Telegram's.
- For these files a MATCH is as strong about behavior as for the rest: the shipped code does exactly what this source
  says. What differs is who published it: we did, not Telegram, and nobody can compare it with Telegram's own code.
- Because private names are not recoverable, `SharedCore`'s LC_UUID cannot match: the linker hashes the unstripped output,
  symbol names included (verified: renaming one private function to another name of the same length changed the UUID
  and nothing else).

How it was found (in the lab, not included here): compile one file with the archive's exact command (seconds per try),
compare each function with the store binary by normalized instructions, change the source, repeat. Some details only
showed up in code layout: declaration order (it drives the order of generated helpers), `private` vs internal, `defer`
placement, `if` vs `guard` early exits (they move exit blocks, and arm64 and x86_64 wanted different placements until one
form satisfied both).

The four TelegramVoip files under `submodules/TelegramVoip/Sources/macOS/` that 13.3.0 needs are public: they reached the
public core in commit 81d99b7344; `scripts/prep-src.sh` checks them out from there.
