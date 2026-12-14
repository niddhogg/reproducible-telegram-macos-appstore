# Telegram for Mac 13.3.0 (Mac App Store), rebuilt from public source plus six reconstructed core files

Telegram for Mac 13.3.0 (283611), as sold in the Mac App Store, rebuilt from Telegram's public source plus six core files
that are not in the public source and that we wrote until they compiled to the shipped machine code (see "What a MATCH
proves"), until every code page of every executable is identical to Apple's copy; headers differ only in the signature
size fields and SharedCore's LC_UUID.

Not affiliated with Telegram or Apple.

| | Result |
|---|---|
| Whole app, 45 Mach-O files, 62 architecture slices (16 Telegram executables, 29 Apple Swift libraries) | MATCH: [13.3.0/expected-output.txt](13.3.0/expected-output.txt) |
| Every code page of every executable | identical, all 62 slices (headers differ only in the signature size fields, SharedCore also in LC_UUID) |
| Files byte-identical | 267 of 350 (the rest differ only where the rules allow) |
| Second opinion, Apple's tools only (`crosscheck.sh`) | agrees: [13.3.0/crosscheck-output.txt](13.3.0/crosscheck-output.txt) |

Checked with [Reproducible IPA](https://github.com/niddhogg/reproducible-ipa):

```
git clone https://github.com/niddhogg/reproducible-ipa ../reproducible-ipa
../reproducible-ipa/reproducible-ipa /Applications/Telegram.app 13.3.0/manifest.json
...
MATCH: the App Store copy is the reference build 13.3.0 (283611) telegram-macos 7dde3d61f186f17a62daf8cefd0a431f800992e8 + telegram-ios 30eae38cf988f4c560f4b9e5c9401ef0b0bc530d (public) + six core files written by us to match the shipped app (the release pins f58daae7060b, not found on GitHub); recipe: reproducible-telegram-macos-appstore
       except only the differences RULES allow.
```

Full output: [13.3.0/expected-output.txt](13.3.0/expected-output.txt). A second opinion with Apple's own tools only
(`codesign`, `otool`, `shasum`; reproducible-ipa's `crosscheck.sh`): it first runs `codesign --verify --deep --strict` on
the checked copy, then finds every code page of every executable equal, headers differing only in the signature's size
fields and in SharedCore's LC_UUID ([13.3.0/crosscheck-output.txt](13.3.0/crosscheck-output.txt)); non-code differences
it leaves to reproducible-ipa's rules. The two tools count differently. reproducible-ipa counts 4 KB pages: for
Telegram's main executable on arm64, 20,875 of 20,879 pages are byte-identical; the others are the header pages, which
differ only in the signature size fields (and the last page is partial). crosscheck.sh counts Apple's 16 KB pages for Mac
arm64 (5,220 for the same executable), and it counts non-code files in its own way.

The copy we checked is the Mac App Store package of 13.3.0 (App Store id 747648890), downloaded with ipatool (which
removes the package's delivery encryption) and expanded with `pkgutil --expand-full`; Apple's Mac App Store signature on
every executable checks out. A copy installed by the Mac App Store app itself (2026-12-10, nothing removed by any tool)
gives the identical output: [13.3.0/installed-copy-check.txt](13.3.0/installed-copy-check.txt), and crosscheck.sh agrees
([13.3.0/installed-copy-crosscheck.txt](13.3.0/installed-copy-crosscheck.txt)).

## What is identical, what is not

The manifest covers 350 files, 45 Mach-O files with 62 architecture slices (x86_64 and arm64): 16 of Telegram's own
executables and 29 of Apple's Swift runtime libraries; 17 files have both slices (Telegram's 16 and
libswift_Concurrency), the other 28 Swift libraries are x86_64 only.

- All 62 slices: every code page identical; LC_UUID identical everywhere except SharedCore.
- 267 files byte-identical as they are (signatures included); Metadata.appintents among them after rerunning Apple's tool
  (its JSON order is random).

Not reproducible by construction, and accepted by the tool's fixed rules (`reproducible-ipa --rules`):

| Difference | Why | Rule |
|---|---|---|
| SharedCore LC_UUID (16 bytes per slice) | the linker hashes the unstripped output, private symbol names included; those names are not public (see 13.3.0/notes/reconstructed-core.md) | 4, noted |
| Assets.car | actool gives the 7 icon renditions it renders a random temporary name (UUID, process id, a random number) | 6: compared by content; 2,865 of 2,872 entries identical, the 7 icons with the same pixels under another name |
| `BuildMachineOSBuild` in Info.plist files | Telegram's CI ran macOS 26.2 (25C56), we built on 26.6.2 | 5, noted |
| signatures | Apple signs the App Store copy | not compared |

## Controls

A check that never fails proves nothing. [13.3.0/controls](13.3.0/controls): one line of Telegram's source changed (hidden
chats made visible; and a one-word change that lets hidden chats post notifications), rebuilt, and the App Store copy
checked against that build: `NO MATCH`, on the executable that carries the change. The same rebuild without the change:
`MATCH`. Rerun on the from-scratch build on 2026-12-10: all three outputs equal to the published ones. The `crosscheck.sh`
outputs of the three controls are published next to them.

## Environment

Facts about Telegram's CI come from the shipped binaries; each is listed with where it shows.

| | Value | Source of the fact |
|---|---|---|
| Source | telegram-macos `7dde3d61f186f17a62daf8cefd0a431f800992e8`; core `submodules/telegram-ios` public `30eae38cf988f4c560f4b9e5c9401ef0b0bc530d` + four macOS TelegramVoip files from public `81d99b7344cfda2acc850d92d74f914f037e5bea` + patches (Telegram pins `f58daae7060b739ec19bce6e7e8aedf20c370e9e`: not in github.com/TelegramMessenger/Telegram-iOS, and the GitLab repository named in `.gitmodules` is not publicly readable; both checked 2026-12-10) | release commit; scripts/prep-src.sh |
| Xcode | 26.2 (17C52), `DTXcodeBuild` | Info.plist |
| Xcode path on their CI | `/Applications/Xcode.app` (ours: `/Applications/Xcode_26.2.app`; relink2.py writes their path into the linker's `-add_ast_path` stabs, it changes only LC_UUID) | UUIDs (scripts/uuidtry.sh) |
| C libraries (OpenH264, OpenSSL, opus, libvpx, mozjpeg, libwebp, dav1d) | built by Xcode 15.2 (15C500b, clang 1500.1.0.2.5), not 26.2; consistent with libraries kept from an older build cache | instruction patterns (madd vs smaddl), libwebp and libssl 100% with 15.2 |
| mozjpeg build date | `build 20250417` (`SOURCE_DATE_EPOCH=1744891200` when rebuilding it) | string in the binary |
| Build time | `Dec 1 2026 16:43:16`, in the CI machine's local time, whose time zone is unknown (`SOURCE_DATE_EPOCH=1796143396` only reproduces this string) | `__DATE__`/`__TIME__` of mimalloc's options.c in SharedCore |
| CI user and paths | `mikerenoir`; build in `/Users/mikerenoir/build-Appstore/telegrammacos`; DerivedData `/Users/mikerenoir/Library/Caches/TelegramCI/Appstore/DerivedData` | paths in the binaries; cargo registry paths in WidgetService |
| CI macOS | 26.2 (25C56) | `BuildMachineOSBuild` |
| Rust | 1.99.1 (nova's `rust-toolchain.toml`), cargo registry under `/Users/mikerenoir/.cargo` | WidgetService (NovaEngineFFI) |
| Our host | Apple M1 Max, macOS 26.6.2 (25G83), Python 3.14.6 | |
| Build tools | nasm 3.02 and 2.16.03 (dav1d), yasm 1.3.0, pkgconf 3.0.11, m4 1.4.21, autoconf 2.73, libtool 2.6.2, automake 1.20, ninja 1.13.2, meson 1.12.1; a stand-in `php` that does nothing; cmake 4.3.4 (Homebrew's, not built by tools.sh: it links the cmake it finds on its PATH) | scripts/tools.sh (sha256 pinned) |

## Random parts of the build: why some files are compiled many times

Several parts of Telegram's build can come out differently from run to run, even from the same source with the same tools
(all are listed under "What we found about Telegram's build"). These two are the random parts that need a step of their
own: Telegram's binary has one outcome, and a rebuild gets one by chance. So for these parts the recipe does not build
once: it fixes the outcome or repeats the step until the outcome equals the one in Telegram's binary, and then checks the
result like everything else.

- **The Swift compiler (step 8).** For some files Swift 6.2.3 gives slightly different machine code from run to run: a
  bounds check kept or removed, blocks in another order, another stack slot. The variation follows address randomization:
  with ASLR off the compiler became almost deterministic (tested on one file of the site build, see
  reproducible-telegram-macos-direct's 13.3.0/notes/step.md); we did not identify the code responsible. In this build we know of
  13 such objects in 9 files (both architectures counted apart); the site build's from-scratch rerun found 3 more varying
  objects (BusinessMessageController arm64, Postbox MessageHistoryViewState arm64, ProfileMusicAnalysis x86_64), so 14
  objects are known to vary in the site build, and at least 12 distinct files across both builds. Any archive gets some of
  them right by chance (ours from scratch: 4 of 13) and the rest wrong. [13.3.0/object-hashes.txt](13.3.0/object-hashes.txt) lists all 12,050 objects of our
  matching build with their `texthash.py` hash (code and data as they reach the binary). `variants.sh` compares your
  archive with that list, compiles each differing Swift file again with exactly the command the archive used, and stops
  when the listed variant comes out: in our from-scratch run 9 objects had come out differently, each took 20 to 40
  compiles (120 in an earlier attempt), 12 minutes in all on an M1 Max.
  Because it compares every object, it also catches a variable file nobody has seen vary yet. The files and the
  functions that differ: [13.3.0/notes/compiler-variants.md](13.3.0/notes/compiler-variants.md).

  Where the list comes from, and why you need not trust it: it holds the hashes of the compiled files of our build whose
  finished app was identical to the App Store copy. The app is built from exactly these files, so each one is the variant
  Telegram's build had. Finding that out was the longest part of the work (each variant's functions compared with Telegram's
  binary); the list saves you that work, but it proves nothing by itself. The proof is the last step: your finished app
  is compared with the App Store copy. A wrong entry in the list would put a wrong variant into your app, and the check
  would say NO MATCH. So the list can fail to help, but it cannot make a wrong build pass.
- **ffmpeg's assembler preprocessor (step 7).** `gas-preprocessor.pl` writes the 20 constants of one assembly file
  (`tx_float_neon.S`) in Perl hash order, which is random per run. The order in Telegram's binary was read from it; the
  patched preprocessor takes that order instead of a random one
  ([13.3.0/notes/ffmpeg-literal-order.md](13.3.0/notes/ffmpeg-literal-order.md)).

What this means for the check: every picked compiler variant is a real output of the same compiler from the same public
source; for these we pick among outputs and write no code. (The six reconstructed core files are another matter: we wrote
them, see "What a MATCH proves".) And the pick cannot hide a wrong result: if a variant were not Telegram's, the
relinked executable would differ from the App Store copy, and step 10 and the final check would say so.

## Recipe

Worked out in the lab, then **rerun from scratch as written below on 2026-12-10**: a fresh checkout,
empty build caches (Xcode's DerivedData, SwiftPM, compilation cache), scripts copied into an empty folder. Result:
**MATCH**, the check output equal to [13.3.0/expected-output.txt](13.3.0/expected-output.txt), the manifest equal to
[13.3.0/manifest.json](13.3.0/manifest.json) in 349 of 350 files (Assets.car: actool's random icon names), and `crosscheck.sh`
equal to [13.3.0/crosscheck-output.txt](13.3.0/crosscheck-output.txt). On an M1 Max: tools 11 min, frameworks 37, old
libraries 11, Rust 3, archive 27, compiler variants 12, the rest under 5; about 1 h 50 min in all.

On 2026-12-13 the scripts got stricter about their own errors (a failed step now stops instead of reporting success). Rerun
since on the finished build: steps 7, 8 and 14 and part of step 10, with the same results; the full rebuild was not repeated.

The rerun found five faults of the recipe that the lab had hidden, all fixed here: texthash.py counted a section whose
content depends on the output path, so no variant could be found from another folder; the list of variable objects was
incomplete (8 objects known, 13 in fact: hence `object-hashes.txt`); dav1d was silently assembled with the wrong nasm (a relative
path, then Xcode's cached environment); appintents.py and mac-manifest.sh reported success without a match; assemble.sh
relied on an actool output left over in the lab.

Prerequisites: Xcode 26.2 at `/Applications/Xcode_26.2.app` and Xcode 15.2 at `/Applications/Xcode_15.2.app` (tools.sh
builds with the Xcode at `/Applications/Xcode.app`); Python 3.10 or newer as `python3.1x` in `/usr/local/bin` or
`/opt/homebrew/bin` (tools.sh needs it for meson); cmake on tools.sh's PATH (ours: Homebrew's 4.3.4 in `/usr/local/bin`);
rustup with Rust 1.99.1 (nova's `rust-toolchain.toml`); and your `~/.cargo/registry` filled by one `cargo fetch` of the
nova engine (`cargo fetch` in `/Users/mikerenoir/src/telegrammacos/submodules/nova` after step 2), because step 5 runs
offline.

0. `sudo mkdir /Users/mikerenoir && sudo chown $USER /Users/mikerenoir` (the build must live in Telegram's CI paths).
   Copy `scripts/` into an empty work folder, `mkdir cmp` there, and run everything from there: outputs go next to the scripts
   (`logs/`, `dec/`, `final/`, `cmp/`, `tools/`). Point `STORE_APP` at the Mac App Store copy (`/Applications/Telegram.app`
   installed by the Mac App Store app; the package ipatool downloads, expanded with `pkgutil --expand-full`, gives the
   same result, see above), and make `cmp/Telegram-store-arm64` with
   `lipo -thin arm64 "$STORE_APP/Contents/MacOS/Telegram" -output cmp/Telegram-store-arm64`.
   Link `/Users/mikerenoir/.cargo/registry` to your own `~/.cargo/registry` (filled as said under Prerequisites; the
   Rust build in step 5 runs offline).
1. `./tools.sh`: build tools from source into `tools/local` (and nasm 2.16.03 into `tools/nasm-2.16.03`; in the lab that
   one was built by hand from the same tarball).
2. `./prep-src.sh`: clone telegram-macos at 7dde3d61f1 into `/Users/mikerenoir/src/telegrammacos`, the public core at
   30eae38cf9, and the four macOS TelegramVoip files from public commit 81d99b7344. Then apply the reconstructed core:
   `git -C /Users/mikerenoir/src/telegrammacos/submodules/telegram-ios apply /path/to/repo/13.3.0/patches/telegram-ios-30eae38cf9-unpublished-core.patch`.
   Expected on the way: git prints `fatal: remote error: upload-pack: not our ref f58daae7060b...`: that is the core commit
   the release pins, which GitHub does not have; the script then takes the public `30eae38cf9`.
3. `./repro-build.sh frameworks`: copy the source to the build path, build the C frameworks (Xcode 26.2).
4. `SOURCE_DATE_EPOCH=1744891200 ./oldlibs.sh /Applications/Xcode_15.2.app`: rebuild the seven C frameworks with Xcode
   15.2, stamped as 26.2 so that the archive keeps them (as an older build cache would). dav1d's x86 assembly needs nasm 2.16.03
   (`tools/nasm-2.16.03/bin` from step 1, or `NASM_DIR=`), because nasm 3.02 gives other code for two of its files. The
   script checks the version, clears Xcode's build data of each library first (Xcode would otherwise reuse the
   environment of step 3 and with it nasm 3.02), and after the build checks that dav1d really used nasm 2.16.03.
5. `./renova2.sh`: rebuild NovaEngineFFI (Rust, for WidgetService) with `HOME=/Users/mikerenoir`; Xcode's script phase
   would use your real home, and the cargo paths end up in the binary.
6. `./repro-build.sh archive`: the archive, unsigned, as `buildbox/archive-release.sh ... APP_STORE` does it.
7. `./ffmpeg-order.sh /path/to/repo/13.3.0/patches/gas-preprocessor-literal-order.patch`: one ffmpeg file assembled with
   its constants in the order of Telegram's build (see "Random parts of the build" above). It prints the object's md5,
   `3b07dc16ef57a1f8a9727533f2072c25`.
8. `./variants.sh /path/to/repo/13.3.0/object-hashes.txt`: every object of your archive compared with our matching build;
   each Swift file the compiler compiled differently is compiled again until Telegram's variant comes out (see above).
   It prints, per file, what your archive had and how many compiles it took, and ends with `VARIANTS-DONE`. If it ends
   with `VARIANTS-INCOMPLETE`, run it again: what it compiled is kept.
9. `./finalsc.sh`: four of the reconstructed Postbox files (the MediaBox ones) compiled in their batch partition (`onebatch.sh`, `-j10`), Postbox
   and TGUIKit prelinked, SharedCore relinked with its export list. Needed in the lab, where the Postbox sources were
   reconstructed after the archive; from scratch the archive compiles them the same way already (in our rerun all 8
   objects were equal to the reference before this step), so here it is only a check.
   It ends with `SharedCore x86_64: 16 bytes differ` and the same for arm64: only SharedCore's LC_UUID (see the table
   above). Checkpoint: `python3 texthash.py --check /path/to/repo/13.3.0/object-hashes.txt` prints
   `12050 objects in the reference, 0 not equal`.
10. `./relink-appstore.sh`: relink every executable (`relink2.py`): Telegram's Xcode path in the stabs, their strip flags,
    and the link-flag order of their binaries where ours came out different (SwiftPM writes each target's `-l` and
    `-framework` groups in Swift Dictionary order, random per package graph generation): Document services
    `-lsqlite3` after `-framework IOSurface`, MediaDecode services the ffmpeg libraries before the media frameworks,
    WidgetService `-lz` before `-framework Cocoa`. Each line prints "identical before the signature" or the difference.
11. `python3 appintents.py 200` (rerun Apple's App Intents extractor until its random JSON order equals the store's; it
    prints `MATCH`, in our runs after 1 to 15 runs, and stops with an error if none matched) and `python3 actool.py 5`
    (rerun actool and keep the closest run; its rendered icons keep random names, see above).
12. `./assemble.sh`: `final/Telegram.app` = the archive app with the relinked binaries and the rerun outputs; compared with
    the store copy file by file (`macdiff.py`).
13. `./mac-manifest.sh /path/to/reproducible-ipa OUT`: the manifest (with the project's entitlements files) and the check.
14. Optional: `VERIFY=/path/to/reproducible-ipa CONTROLS=/path/to/repo/13.3.0/controls ./controls.sh baseline|backdoor|subtle`;
    each ends with `CONTROL PASSED` when the check says what it must.

**Cleaning up.** Outside the work folder the recipe writes only to `/Users/mikerenoir` (Telegram's CI paths). If you created
that folder for this recipe, remove it when you are done: `sudo rm -r /Users/mikerenoir`. Remove the link
`/Users/mikerenoir/.cargo/registry` first, it points at your own cargo folder.

Helpers: `logcmd.py` (a command of the archive log), `cmpbin.sh` + `thindiff.py` (per-section byte compare before the
signature), `texthash.py`, `objcmp.py` + `funcdiff.py` (functions of an object vs the store binary), `uuidtry.sh` (relink
with another Xcode path, print the UUID).

## What we found about Telegram's build

- **The released source is not the shipped source.** telegram-macos is published under GPL-2.0. Its 13.3.0 release commit
  pins the core `submodules/telegram-ios` at `f58daae7060b739ec19bce6e7e8aedf20c370e9e`. That commit is not in
  github.com/TelegramMessenger/Telegram-iOS (GitHub API: "No commit found", 2026-12-10); the submodule's URL in
  `.gitmodules`, `git@gitlab.com:peter-iakovlev/telegram-ios.git`, asks for credentials over HTTPS, so that repository
  is not publicly readable (checked 2026-12-10). The public core is close, but six files differ in the shipped binary
  (13.3.0/notes/reconstructed-core.md). The four macOS call files that 13.3.0 needs are in another public commit
  (81d99b7344, 2026-11-27), not in the core commit closest to the pin.
- **Dates.** The telegram-macos commit that matches, 7dde3d61f1, has the author date 2026-11-30 15:14:27 +0400 and the
  committer date 2026-12-02 19:44:56 +0500. Apple's App Store metadata (ipatool get-version-metadata) gives
  2026-12-01T13:36:12Z as the release date of 13.3.0 in the Mac App Store. The build times compiled into SharedCore are
  `Nov 30 2026 15:18:21` (site build) and `Dec 1 2026 16:43:16` (App Store build), in the CI machine's local time, whose
  time zone is unknown. A committer date later than the builds is consistent with a commit rewritten after the builds;
  git dates are written by the committer's machine and prove nothing either way.
- **Old compilers.** Seven C libraries in 13.3.0 were built by Xcode 15.2, the rest by Xcode 26.2; this is consistent with
  libraries kept from an older build cache. Nothing in the source says so; only the instruction patterns did.
- **Randomness in the build.** Perl hash order in ffmpeg's assembler preprocessor, Swift Dictionary order in SwiftPM's link
  flags, Swift 6.2.3 code generation (13 objects in 9 files in this build; 14 objects in the site build; at least 12
  distinct files across both), random names in Assets.car, random JSON order in Metadata.appintents, the build date
  compiled into the binary.
- **The CI's identity is in the binary.** User name, home folder, build paths, Xcode path, macOS version.

## What Telegram should change

Most of this costs Telegram little, and it turns a long reconstruction into one command for anyone:

1. Publish the exact source of every release, core pin included, before or with the release, never after it. Tag it.
2. Say which configuration built which store's binary. One repository builds both channels (`configurations/Appstore.xcconfig`
   for the Mac App Store, `configurations/Stable.xcconfig` for the download from their site); each release should state
   the commit and configuration of each channel, and the two must be kept in step.
3. Build every library from source with the release's Xcode, or publish the prebuilt binaries with their build recipe.
4. Make the build deterministic: a fixed `SOURCE_DATE_EPOCH`, sorted literal pools, a fixed link-flag order, path
   remapping for C and Rust, and a check that two clean builds give the same bytes (Swift's nondeterministic code
   generation then shows up at once and can be reported upstream).
5. Publish a manifest of each release (`reproducible-ipa manifest`), so that anyone can check their copy in a minute.

## What a MATCH proves, and what it does not

It proves that every code page of every executable of this App Store copy is what this source compiles to. The source is
Telegram's public source plus six files that we wrote until they compiled to the shipped machine code:
`submodules/Postbox/Sources/MediaBox.swift`, `MediaBoxContent.swift`, `MediaBoxEncryptionMigration.swift`,
`MediaBoxFileCipher.swift`, `PreferencesTable.swift`, and
`submodules/TelegramCore/Sources/TelegramEngine/Peers/RecentPeers.swift` (+545/-109 lines,
13.3.0/notes/reconstructed-core.md). Outside these six files, a MATCH shows that Telegram's own executables contain no code
that the public source does not compile to (the Swift runtime libraries are Apple's, as Xcode copies them into the build).
For these six files the MATCH is just as strong about behavior: the shipped code is what our reconstructed source
compiles to, so it does exactly what that source says, and anything hidden there would be in it, readable. What differs
is who published that source: we did, not Telegram, so there it is our reconstruction you read and audit, and nobody
can compare it with Telegram's own code.

It does not prove that the source is safe (that is an audit), or anything about Telegram's servers. Assets.car is
compared by content, all but the random names of the icons actool renders (rule 6).

## Layout and licenses

- `scripts/`: the pipeline (MIT, see LICENSE).
- `13.3.0/`: manifest, outputs, notes, `object-hashes.txt` (the hash of every compiled object of our matching build) (MIT); `13.3.0/patches/` and `13.3.0/controls/*.patch` change Telegram's code and are
  under Telegram's license, GPL-2.0 (see 13.3.0/patches/README.md).
- The direct download from Telegram's site (Stable channel, Developer ID) of the same version:
  [reproducible-telegram-macos-direct](https://github.com/niddhogg/reproducible-telegram-macos-direct).

## Related repositories

- **[Reproducible IPA](https://github.com/niddhogg/reproducible-ipa)**: the tool and the overview: checks an App Store copy against a build from source, without decryption
- **[reproducible-telegram-ios](https://github.com/niddhogg/reproducible-telegram-ios)**: Telegram for iPhone 13.5 with its Apple Watch app (and the Watch app's TDLib) rebuilt from source: MATCH
- **reproducible-telegram-macos-appstore** (this one): Telegram for Mac 13.3.0, Mac App Store build, rebuilt from source (six core files reconstructed): MATCH
- **[reproducible-telegram-macos-direct](https://github.com/niddhogg/reproducible-telegram-macos-direct)**: Telegram for Mac 13.3.0, the build from osx.telegram.org, rebuilt from source (six core files reconstructed, one function from spliced IR): MATCH
