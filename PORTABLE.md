# mpv for Windows x64 · Alpha 0.0.1

## Quick start

1. [Download the portable ZIP](https://github.com/haaisexyz/mpv/releases/download/v0.0.1-alpha-win64/mpv-0.0.1-alpha-windows-x64.zip). The source code archives are for developers.
2. Extract the entire folder to a writable location such as Downloads. Keep **mpv.exe**, **ffmpeg.exe** and **portable_config** together.
3. Open **mpv.exe** and drop a video onto the player. You can also drop a video directly onto **mpv.exe**.

No installer, administrator access or PATH changes are required for playback and GIF export. To upgrade from the configuration-only package, extract this release into a new folder. Keep any existing settings and exported GIFs until you have backed them up.

## Controls

| Key | Action |
| --- | --- |
| F2 | Switch between the gray chapter timeline and the full playback controls |
| F3 | Adjust picture quality, brightness, contrast, saturation, gamma and color banding |
| F4 | Crop a local video, select a range and preview a GIF |
| F5, then F6 | Mark the start and export directly at the end |
| F7 | Cancel the selection |
| Mouse wheel or 9 and 0 | Change volume by 0.5 percentage points |
| Ctrl with the wheel or 9 and 0 | Change volume by 0.1 percentage points |

In the picture panel, select **Save** to keep changes or press **Esc** to discard them. Saved settings are local to this folder.

## GIF export

Press **F4**. Drag the crop corners and the timeline handles. Set the output dimensions and frame rate. **Calculate** measures the encoded file. **Preview** plays it in a loop. Choose **Save GIF** to save the result next to mpv.exe.

Thumbnails are available when the visible timeline covers 60 seconds or less. Timing is rounded to GIF frames. Audio, subtitle overlays and F3 adjustments are excluded. Longer previews need more temporary disk space.

## Components and source

This community edition ships unmodified Windows binaries with a custom configuration. Its version number is independent of the upstream player.

- [mpv 0.42.0 full Windows x64 build](https://github.com/mpv-player/mpv/releases/tag/v0.42.0) and [build script](https://github.com/mpv-player/mpv/blob/v0.42.0/ci/build-mingw64-full.sh). See LICENSE.GPL, LICENSE.LGPL and Copyright. The local OSC script and menu are adapted from this release.
- [FFmpeg 9.1 full build by Gyan Doshi](https://github.com/GyanD/codexffmpeg/releases/tag/9.1). See licenses/ffmpeg/LICENSE and licenses/ffmpeg/README.txt. Run ffmpeg.exe -buildconf for the build configuration.
- [Source downloads for this release](https://github.com/haaisexyz/mpv/releases/tag/v0.0.1-alpha-win64) include mpv 0.42.0, FFmpeg 9.1 and the separate FFmpeg revision used by mpv. The GitHub source archives contain the fork and portable configuration. The Windows package can be assembled with TOOLS/package-portable.py using the two upstream ZIPs.
