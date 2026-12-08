# Issues and known caveats

This is the canonical issue tracker; release notes link to entries here.

## Contents

- [Bugs](#bugs): [Open](#bugs-open) · [Resolved or closed](#bugs-resolved-or-closed)
- [Enhancements](#enhancements): [Open](#enhancements-open) · [Resolved or closed](#enhancements-resolved-or-closed)
- [Server](#server): [Open](#server-open) · [Resolved or closed](#server-resolved-or-closed)
- [Docs](#docs): [Open](#docs-open) · [Resolved or closed](#docs-resolved-or-closed)
- [Known caveats](#known-caveats): [Open](#known-caveats-open) · [Resolved or closed](#known-caveats-resolved-or-closed)

## Severity guide

Critical: data loss or total failure; High: major failure without a workaround;
Medium: degraded behavior with a workaround; Low: minor issue; Enh: enhancement.

## Status definitions

O: open; IP: in progress; R: resolved but not released/verified; RV: resolved,
verified, and released; C: closed without a fix.

## Bugs

### Bugs open

None.

### Bugs resolved or closed

- [(R) BUG-001 — Prevent output collisions and incomplete conversions](#bug-001--status-r)

### Detailed entries

## BUG-001 · [STATUS: R]

**Title:** Prevent output collisions and incomplete conversions
**Severity:** Medium
**Reported Date:** 2026-12-08
**Release Found:** Pre-release
**Found By:** Copilot
**Resolved Date:** 2026-12-08
**Resolved By:** Copilot
**Integrated Release:** N/A — Unreleased

### Observable Problem

Inputs sharing a base name could target the same output, and a brief pause in
writing could start conversion prematurely. Failed or interrupted runs could
leave locks or partial output behind.

### Expected Behavior

Keep originals, distinguish input names, avoid replacing output, and report
failures.

### Root Cause Analysis (RCA)

The original watcher removed the input extension for output naming, checked
stability for only one second, wrote directly to the final name, and used an
extended regex without selecting fswatch's extended-regex mode.

### Fix Explanation (Exec Level — No Code)

Use distinct output names and publish only completed conversions without
overwriting an existing result.

### Fix Details (Technical)

The <span style="color:red">watch_fcp.sh</span> watcher waits for stability,
uses temporary output, checks for input changes, and publishes with a hard link.
It selects extended-regex mode for the MOV/MP4 filter. The stability check
remains a heuristic; see KC-001.

### Verification

Synthetic watcher integration tests passed; the supplied local sample converted
to H.264/AAC and decoded successfully. Application verification is pending.

### Workaround

Keep original files and re-trigger the file event if conversion fails.

## Enhancements

### Enhancements open

None.

### Enhancements resolved or closed

- [(R) BUG-002 (Enh) — Prepare the watcher for reuse](#bug-002-enh--status-r)

### Detailed entries

## BUG-002 (Enh) · [STATUS: R]

**Title:** Prepare the watcher for reuse
**Severity:** Enh
**Reported Date:** 2026-12-08
**Release Found:** N/A — Enhancement
**Found By:** Maintainer
**Resolved Date:** 2026-12-08
**Resolved By:** Copilot
**Integrated Release:** N/A — Unreleased

### Observable Problem

The script lacked installation, usage, testing, and project handoff guidance.

### Expected Behavior

Provide a reusable macOS watcher with documented setup and safe local tests.

### Root Cause Analysis (RCA)

N/A — Enhancement.

### Fix Explanation (Exec Level — No Code)

Document the workflow, dependencies, limitations, and project practices.

### Fix Details (Technical)

Added <span style="color:red">README.md</span>,
<span style="color:red">AGENTS.md</span>, and synthetic integration tests.

### Verification

See the session handoff for current test and application verification status.

### Workaround

None.

## Server

### Server open

None.

### Server resolved or closed

None.

## Docs

### Docs open

None.

### Docs resolved or closed

None.

## Known caveats

### Known caveats open

- [KC-001 — Download completion cannot be guaranteed](#kc-001--status-active)

### Known caveats resolved or closed

None.

## KC-001 · [STATUS: Active]

**Title:** Download completion cannot be guaranteed
**Date Identified:** 2026-12-08

### Exec Description

A paused download may appear finished before all its data has arrived.

### Eng Description

Size and modification time remaining unchanged for five seconds is only a
heuristic. Some download clients also rename temporary files after completion.

### Alternative Solutions

Chosen: wait for stability and report conversion failures. Alternatively, only
copy known-complete files into the watched folder.
