#!/bin/sh
# Build this plugin's ffmpeg (bin/ffmpeg + its libraries in ffmpeg/) from
# source with Kiln OS's Buildroot toolchain, so it runs on the printer.
#
# usage: tools/build_ffmpeg.sh KILN_OS_DIR
#   KILN_OS_DIR: a Kiln OS checkout (github.com/kilnos-labs/kiln-os) whose
#   buildroot/output has been built (its toolchain and C library are the
#   printer's). Adds tools/ffmpeg.config to that output, builds x264 and
#   ffmpeg, then copies the program and the libraries Kiln OS doesn't have
#   into ffmpeg/bin and ffmpeg/lib (ffmpeg/ffmpeg, the wrapper, stays), and
#   the source archives' names into ffmpeg/SOURCES.
#
# ffmpeg is the release pinned below, newer than Buildroot's package (the
# 6.1 branch's security fixes): the script downloads it (sha256 checked),
# applies the Buildroot ffmpeg patches it still needs and builds it with
# Buildroot's ffmpeg package through FFMPEG_OVERRIDE_SRCDIR (Buildroot's
# options and configure line; no Buildroot patches applied a second time).
# The download goes to $KILN_FFMPEG_CACHE (default
# ~/.cache/kiln-timelapse-build), outside this repository.
set -e

# ffmpeg.org's release archive; the sha256 is the archive whose signature
# (ffmpeg-6.1.7.tar.xz.asc) checks with the FFmpeg release signing key
# FCF9 86EA 15E6 E293 A564 4F10 B432 2F04 D676 58D8.
FFMPEG_VERSION=6.1.7
FFMPEG_SHA256=bda602e66efa78163a8c6d3280b984f75e680d6fe4d521761fa8d72c816e2e08
FFMPEG_SITE=https://ffmpeg.org/releases
# Buildroot's package/ffmpeg patches applied to it, in order. Not applied:
# 0005 and 0007 (already in 6.1.7), 0001 (x86 only) and 0006 (big-endian
# only; its pcm-dvd half is in 6.1.7).
FFMPEG_BR_PATCHES="
0002-avcodec-vaapi_h264-skip-decode-if-pic-has-no-slices.patch
0003-libavutil-Fix-mips-build.patch
0004-configure-add-extralibs-to-extralibs_xxx.patch
"

K=$(cd "${1:?usage: build_ffmpeg.sh KILN_OS_DIR}" && pwd)
HERE=$(cd "$(dirname "$0")/.." && pwd)
O=$K/buildroot/output
BR=$K/buildroot/src
CACHE=${KILN_FFMPEG_CACHE:-$HOME/.cache/kiln-timelapse-build}
mkdir -p "$CACHE"

# ffmpeg source: download, check, unpack, patch
TXZ=ffmpeg-$FFMPEG_VERSION.tar.xz
if [ ! -f "$CACHE/$TXZ" ]; then
	curl -fsSL -o "$CACHE/$TXZ.part" "$FFMPEG_SITE/$TXZ"
	mv "$CACHE/$TXZ.part" "$CACHE/$TXZ"
fi
echo "$FFMPEG_SHA256  $CACHE/$TXZ" | sha256sum -c -
SRC=$CACHE/ffmpeg-$FFMPEG_VERSION
rm -rf "$SRC"
tar -xJf "$CACHE/$TXZ" -C "$CACHE"
PATCH_LINES=""
for p in $FFMPEG_BR_PATCHES; do
	patch -d "$SRC" -p1 -N -s < "$BR/package/ffmpeg/$p"
	PATCH_LINES="$PATCH_LINES
    patch: Buildroot package/ffmpeg/$p"
done

cat "$HERE/tools/ffmpeg.config" >> "$O/.config"
make -C "$BR" O="$O" BR2_EXTERNAL="$K/buildroot" olddefconfig >/dev/null
make -C "$BR" O="$O" BR2_EXTERNAL="$K/buildroot" ffmpeg-dirclean
make -C "$BR" O="$O" BR2_EXTERNAL="$K/buildroot" \
	FFMPEG_OVERRIDE_SRCDIR="$SRC" ffmpeg
F=$HERE/ffmpeg
rm -rf "$F/bin" "$F/lib"; mkdir -p "$F/bin" "$F/lib"
# With BR2_PER_PACKAGE_DIRECTORIES (Kiln OS's outputs) ffmpeg and its
# libraries land in its own target folder, not in output/target.
T=$O/target
[ -d "$O/per-package/ffmpeg/target" ] && T=$O/per-package/ffmpeg/target
cp "$T/usr/bin/ffmpeg" "$F/bin/"
for l in libavcodec libavdevice libavfilter libavformat libavutil \
		libswresample libswscale libx264; do
	for f in "$T/usr/lib/$l".so.*; do
		[ -L "$f" ] || cp "$f" "$F/lib/$(basename "$f" | sed 's/^\(lib[a-z0-9]*\.so\.[0-9]*\).*/\1/')"
	done
done
{
	echo "Built from source by tools/build_ffmpeg.sh (Kiln OS $(git -C "$K" describe --tags --always 2>/dev/null), Buildroot $(sed -n 's/^export BR2_VERSION := //p' "$BR/Makefile"))."
	echo "Licence: GPL-2.0-or-later (ffmpeg with --enable-gpl, x264)."
	echo "Source archives (attached to this repository's releases):"
	echo "  ffmpeg-$FFMPEG_VERSION  $FFMPEG_SITE  sha256 $FFMPEG_SHA256$PATCH_LINES"
	d=$(ls -d "$O/build/x264"-* | head -1)
	echo "  $(basename "$d")  $(sed -n 's/^X264_SITE = //p' "$BR/package/x264/x264.mk")"
	echo "Options: tools/ffmpeg.config"
} > "$F/SOURCES"
cat "$F/SOURCES"
ls -la "$F/bin" "$F/lib"
