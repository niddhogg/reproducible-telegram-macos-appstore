# ffmpeg: the literal pool order of tx_float_neon.S

ffmpeg's `libavutil/aarch64/tx_float_neon.S` goes through `gas-preprocessor.pl` before clang assembles it. The script
collects 20 `ldr xN, =constant` literals and writes the pool with `foreach my $literal (keys %literal_labels)`: Perl hash
order, which is random per run. So two builds of the same source give a different `tx_float_neon.o` (same code, literals in
another order, other load offsets).

[../patches/gas-preprocessor-literal-order.patch](../patches/gas-preprocessor-literal-order.patch) adds an environment
variable `GASPP_LITERAL_ORDER`: the pool is written in that order. `GASPP_DUMP_LITERALS=1` prints the order of a run.

The order in Telegram's Mac App Store build 13.3.0 (283611), read from the pool of the object linked into our matching
build (8-byte `.quad` literals, decoded back to the expressions):

```
(512 - 4*7)|(32768*6 + 32768/2)|(8192 - 4*7)|(2048 - 4*7)|(32768 - 4*7)|(4096 - 4*7)|(8192*6 + 8192/2)|(64 - 4*7)|(1024 - 4*7)|(128 - 4*7)|(131072 - 4*7)|(131072*6 + 131072/2)|(16384*6 + 16384/2)|(2048*6 + 2048/2)|(16384 - 4*7)|(65536*6 + 65536/2)|(256 - 4*7)|(4096*6 + 4096/2)|(65536 - 4*7)|(32 - 4*7)
```

The direct download (Stable channel) of the same version has another order (see reproducible-telegram-macos-direct): each build
of Telegram rolls its own.

## Steps

`scripts/ffmpeg-order.sh` does it (step 7 of the recipe):

1. copies `submodules/telegram-ios/submodules/ffmpeg/Sources/FFMpeg/gas-preprocessor.pl` from the build tree to
   `tools/gaspp/gas-preprocessor-order.pl` and applies the patch;
2. assembles the file with the archive's flags and the order above (`GASPP_LITERAL_ORDER=... ./ffasm.sh`); the object's md5
   is `3b07dc16ef57a1f8a9727533f2072c25` (without the order, a random one);
3. replaces the member `tx_float_neon.o` in the arm64 slice of
   `/Users/mikerenoir/build-Appstore/telegrammacos/core-xprojects/ffmpeg/build/ffmpeg/lib/libavutil.a`
   (`lipo -thin arm64`, `ar -r`, `lipo -replace arm64`), keeping the original as `libavutil.a.before-order`.

The executables that link libavutil are relinked in step 10 (relink-appstore.sh).
