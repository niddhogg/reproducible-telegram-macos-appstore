# Compiler variants: objects that had to be picked

Swift 6.2.3 (Xcode 26.2) does not always give the same machine code for the same compile command: for some functions the
block layout, a removed bounds check or a stack slot changes from run to run. The variation follows address randomization:
with ASLR off the compiler became almost deterministic (tested on one file of the site build, see
reproducible-telegram-macos-direct's 13.3.0/notes/step.md); we did not identify the code responsible. For these files the archive build gives one of several variants, and the
App Store binary has one particular variant.

`scripts/variants.sh` (step 8 of the recipe) does all of the below: it compares every object of the archive with
[../object-hashes.txt](../object-hashes.txt), compiles each differing file again until the listed variant comes out, puts
it in place and redoes the prelink. The pieces it uses:

`onefile2.sh MODULE File.swift STORE_THIN` compiles one file with the archive's exact frontend command;
`lottery2.sh MODULE File.swift N P 'function'` runs it N times and keeps each distinct object under `dec/lottery/`, named by
`texthash.py` (md5 of code and data sections, no debug info). Put the matching variant into the archive intermediates
(`/Users/mikerenoir/Library/Caches/TelegramCI/Appstore/DerivedData/Build/Intermediates.noindex/ArchiveIntermediates/Release/IntermediateBuildFilesPath/<path below>`),
run `prelink.sh MODULE`, then relink.

The variant that went into our matching build (texthash of the object, as linked):

| Object (arch) | Function that varies | texthash | Notes |
|---|---|---|---|
| HiddenChats.build/.../arm64/HiddenChatsSettings.o | HiddenChatsSettings.closingMainSessions(at:) | 3ee7ed6bbb53 | store variant in about 9 of 10 runs |
| RevealOptions.build/.../arm64/RevealMotion.o | RevealMotion.snapToTargets() | fafe1d9d4a01 | |
| TelegramMedia.build/Release/ProfileMusicAnalysis.build/.../arm64/ProfileMusicAnalysis.o | smooth #1 in ProfileMusicAnalysis.init(bassDB:levelDB:flux:rate:) | 7aa7094c2dfa | |
| BusinessUI.build/.../arm64/BusinessChatbotController.o | closure #1 in closure #15 in BusinessChatbotController(context:) | b6e9d9971486 | about 1 run in 30 |
| NeuralActivityUI.build/.../arm64/ChatNeuralActivityView.o | ChatNeuralCloud.step(to:size:) | 772f0f38dd5f | about 1 run in 4 |
| NeuralActivityUI.build/.../x86_64/ChatNeuralActivityView.o | ChatNeuralCloud.step(to:size:) | 9f07ad3ee132 | about 1 run in 20 |
| AIAssistantUI.build/.../x86_64/AIDuckModel.o | AIDuckClipLayout.locate(_:) | f5f52450522b | about 1 run in 2 |
| TGUIKit.build/.../x86_64/PieChart.o | optimizeArray | ec7778918aa7 | |
| TGUIKit.build/.../arm64/PieChart.o | optimizeArray(array:minPercent:) | d694a6411b13 | found in the from-scratch test |
| HiddenChats.build/.../x86_64/HiddenChatsSettings.o | HiddenChatsSettings.closingMainSessions(at:) | 07ab13d21ff3 | found in the from-scratch test |
| AIAssistantUI.build/.../arm64/AIDuckBubblePhysics.o | AIDuckBubblePhysics.step(_:) | da87f3ed4214 | found in the from-scratch test |
| AIAssistantUI.build/.../x86_64/AIDuckBubblePhysics.o | AIDuckBubblePhysics.step(_:) | c2843e4e5821 | found in the from-scratch test |
| ChatExportUI.build/Release/ExportArchive.build/.../x86_64/ExportCrypto.o | static ExportCrypto.deriveKeys(password:salt:iterations:) | 1654e91c0ba3 | found in the from-scratch test |

The last five rows: the lab's archive happened to compile Telegram's variant of these, so the lab never saw them vary.
The rerun from scratch on 2026-12-10 got another variant. That is why `variants.sh` does not use this table but compares
every object with [../object-hashes.txt](../object-hashes.txt) (`texthash.py --list` of the archive intermediates of our
matching build): a file that varies rarely is caught too, whether or not it is listed here.

`...` is `Release/<Module>.build/Objects-normal`. The frequencies are from the lab's runs on one Mac (Apple M1 Max) and
are rough.

The four Postbox objects (MediaBox, MediaBoxContent, MediaBoxEncryptionMigration, MediaBoxFileCipher, both archs) are not
lottery picks: they come from the reconstructed sources (../patches) compiled in their batch partition by `finalsc.sh`;
those compiles were deterministic in the lab (144 arm64 and 40 x86_64 repeats gave the same objects).

`texthash.py` leaves out debug info and the section `__LLVM,__swift_modhash`: a hash of the compiler's intermediate code
that includes the object's output path, so it differs for every output file; the linker drops it, and Telegram's binary
does not have it. (An earlier version of texthash.py included it; then every compile got its own hash and no table entry
could be found again from another folder. Found when the recipe was rerun from scratch.)

A texthash depends on the build paths, so it matches only when you build in the same paths as Telegram's CI
(/Users/mikerenoir/build-Appstore/telegrammacos).
