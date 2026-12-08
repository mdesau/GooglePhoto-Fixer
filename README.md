# GooglePhoto-Fixer

![Version 0.1.0](https://img.shields.io/badge/version-0.1.0-blue)

**macOS** | [Changes](docs/CHANGELOG.md) | [Issues](docs/BUGS.md)

Some Google Photos downloads use video codecs that may not work in a particular
editing or playback workflow. This tool watches its own folder and subfolders
for new MOV and MP4 files and creates H.264/AAC MOV copies using FFmpeg and
Apple VideoToolbox. It does not repair every damaged file or guarantee
compatibility with every app.

## Requirements

- macOS with VideoToolbox H.264 encoding available.
- [Homebrew](https://brew.sh/), FFmpeg with `h264_videotoolbox`, and fswatch:

  ```sh
  brew install ffmpeg fswatch
  ```

Python 3 and `ffprobe` (included with FFmpeg) are needed to run the tests.

## Use

1. Copy `watch_fcp.sh` into the folder you want to monitor. Its location, not
   the terminal's current folder, determines what is watched.
2. In Terminal, start it:

   ```sh
   bash "/path/to/your/folder/watch_fcp.sh"
   ```

3. While it is running, download or copy MOV/MP4 files into that folder or a
   subfolder. Stop with Ctrl-C.

The script reacts to **new filesystem events**; it does not scan existing files
on startup. If a file is already there, move or copy it into the watched folder
after starting the script. It processes one file at a time.

The output is placed next to the original, e.g. `clip.MOV_converted.mov`.
Including the input extension distinguishes `clip.MOV` from `clip.MP4`; this
differs from older versions that used `clip_converted.mov`. Existing output
files are never overwritten, and original files are never deleted. Generated
outputs, hidden filenames, and Git's `.git` directory are ignored. Symbolic-link
directories are not followed.

The watcher waits for five consecutive seconds without a size or modification
time change (up to five minutes). This is a **heuristic**, not proof that a
paused download has finished. Failed conversions are reported; trigger a new
file event after correcting the problem to retry. Interruptions that cannot be
handled, such as a forced kill, may leave a hidden `.gpf-*` temporary file.
Output publication requires a filesystem that supports hard links; on other
filesystems, publication fails with an error and the original remains intact.

Video is re-encoded at a target 8 Mb/s, audio at 192 kb/s; conversion is lossy
and output may be larger or lower quality than the original. Only the first
video and first audio stream are selected; subtitles, additional tracks, and
some metadata may not be preserved. Keep your original and check the result in
your intended application before discarding anything.

To protect a local copy of the script from accidental deletion, optionally run
`chflags uchg "/path/to/your/folder/watch_fcp.sh"`. Unlock it with
`chflags nouchg "/path/to/your/folder/watch_fcp.sh"` before editing or updating.
Git does not preserve that macOS flag across clones.

## Tests

```sh
python3 -m unittest discover -s tests -v
bash -n watch_fcp.sh
```

Tests create short synthetic files in temporary directories; no personal videos
are uploaded or required. See [agent instructions](AGENTS.md) for handoff
details and [issue tracker](docs/BUGS.md) for limitations.

## Versioning and license

The project follows [Semantic Versioning](https://semver.org/); `0.x` denotes
initial development. Licensed under the [MIT License](LICENSE).
