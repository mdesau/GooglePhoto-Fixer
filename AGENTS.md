# Agent instructions

Read [Principles and Practices](Principles%20and%20Practices.md) before changes.
The [README](README.md) explains installation and use; [BUGS](docs/BUGS.md) is
the issue tracker and [CHANGELOG](docs/CHANGELOG.md) records changes.

## Project and commands

A macOS Bash watcher converts newly observed MOV/MP4 files to H.264/AAC MOV
using FFmpeg VideoToolbox. Dependencies: `brew install ffmpeg fswatch`.

```sh
bash watch_fcp.sh
bash -n watch_fcp.sh
python3 -m unittest discover -s tests -v
```

## Current state

- Version: 0.1.0, initial development; no tagged release.
- Git: initial setup; no tagged release yet.
- Real sample videos are local only and must never be committed or uploaded.
- The maintainer intentionally marks their working script `uchg` to prevent
  accidental deletion. Ask before unlocking it; restore the flag after editing.

## Function map and flow

`watch_fcp.sh`: `main` validates dependencies and watches recursively;
`wait_until_stable` checks size/mtime; `convert_file` transcodes and atomically
publishes without overwriting; `cleanup` stops the watcher and removes its
temporary files; `file_signature` and `log` support those operations.

New filesystem event → settle check → FFmpeg temporary MOV → atomic output
beside original. One file is processed at a time; no startup scan.

## Conventions and handoff

- Preserve original videos and never publish personal media, filenames, or
  embedded metadata. Inspect staged files before any commit or push.
- Keep Bash compatible with macOS's system Bash 3.2 and use no network at runtime.
- Check FFmpeg and fswatch documentation before changing their interfaces.
- Update the issue tracker, changelog, and this handoff when behavior changes.
- Confirm public GitHub visibility and review the exact staged content before
  publishing. GitHub.com authentication is required.

### Handoff — 2026-12-08

Shell syntax and two synthetic test cases passed; a local copy of the supplied
video converted and decoded successfully. Verify the result in QuickTime/Final
Cut Pro before treating it as a stable release.
