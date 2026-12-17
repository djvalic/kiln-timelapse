# Changelog

## kiln-timelapse 1.0.4 (Kiln OS plugin)

- `TIMELAPSE_TAKE_FRAME` reads the extruder position as
  `gcode_position[printer.gcode_move.axis_map.E]` instead of `gcode_position.e`, which Klipper
  deprecated on 20251106 (extra axes can move E off index 3). Where Klipper has no `axis_map`
  (older builds such as zMod's), it uses index 3 as before. Checked on Klipper 9ef7a5b01
  (Kiln OS 1.3), 29d4ec2d6 (Kiln OS 1.2.x) and kiln-host, which all publish `axis_map`.

## kiln-timelapse 1.0.3 (Kiln OS plugin)

- ffmpeg 6.1.5 -> 6.1.7, the 6.1 branch's security fixes. `tools/build_ffmpeg.sh` pins ffmpeg.org's
  release archive (sha256; its signature checks with FFmpeg's release key) and builds it with
  Buildroot's ffmpeg package through `FFMPEG_OVERRIDE_SRCDIR`, since Buildroot 2026.02.3 still
  has 6.1.5. Of Buildroot's ffmpeg patches it applies 0002-0004; 0005 and 0007 are in 6.1.7,
  0001 is x86 only and 0006 big-endian only. Same options (`tools/ffmpeg.config`) and x264.
  The script also takes ffmpeg from a per-package output (`BR2_PER_PACKAGE_DIRECTORIES`).
- `ffmpeg/` is 15504436 bytes (was 15332392). Checked under qemu: JPEG frames to H.264 MP4 with
  the rotate and flip filters. `ffmpeg/SOURCES` names the archive with its sha256 and patches.

## kiln-timelapse 1.0.2 (Kiln OS plugin)

- `plugin.json` now says which Klipper hosts the plugin runs on: `"hosts": ["klippy", "kiln-host"]`
  (Kiln OS plugin API 1.13). It was checked on both. Kiln OS 1.12 and older ignore the line, so
  installs there work as before.
