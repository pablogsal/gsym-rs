# Changelog

## 0.2.2 - 2026-12-25

### Performance

- Avoid a second pass over DWARF entries and reuse address range storage across inline calls.
- Release each function after encoding it and use binary search to find the enclosing inline range.
- Let `Gsym::verify` check line, inline and call-site records without building a function tree.
- Skip unused inline names and decode short line deltas directly during address lookup.

### Fixed

- Keep the parent DWARF sections available while `gimli` 0.34.1 reads a separate `.dwo` file.

### Dependencies

- Update `object` to 0.41.1 and `mimalloc` to 3.7.3. The minimum Rust version remains 1.88.
- Update the locked versions of `serde_json` and `url` to 1.0.157 and 2.5.9.

## 0.2.1 - 2026-10-02

### Performance

- Populate DWARF abbreviation caches and reuse referenced compilation units and DIEs through bounded caches, including supplementary and split debug information.
- Execute DWARF line programs once, index file tables densely, and avoid retaining unused DIE attributes.
- Reduce allocation and sorting during GSYM encoding, and avoid repeated validation during building, verification, and owned decoding.
- Find segment boundaries using measured encoded sizes while preserving exact output and maximal fitting prefixes.

### Fixed

- Update test assertions and documentation links for Rust 1.99 checks while retaining the Rust 1.88 minimum version.
- Publish `gsym-cache` 0.1.1 with a cache-verification adjustment for Clippy 1.99.
- Replace the yanked `chacha20` 0.10.1 lockfile entry with 0.10.2.

### Security

- Update the locked Rustls dependency to 0.23.45 to address RUSTSEC-2026-0285.

## 0.2.0 - 2026-08-21

### Added

- Add the Linux-only `gsym-cache` crate for build-ID-addressed GSYM lookup, access tracking, process-safe population, negative caching, pruning, and recovery.

### Performance

- Keep cache hits, misses, and debounced access tracking allocation-free after directory setup.
- Bound pruning memory and avoid per-entry build-ID allocation for common SHA-1 and SHA-256 identifiers.

### Security

- Pin trusted cache directories, reject unsafe ownership and permissions, and prevent symlink traversal during object lookup.
- Verify complete GSYM structure and the embedded build ID before atomically publishing generated files.

## 0.1.7 - 2026-08-20

### Fixed

- Reconstruct absolute DWARF source paths with LLVM-compatible compilation-directory handling for DWARF 2 through 5.

### Changed

- Make command-line-only dependencies optional behind the default `cli` feature so reader-only builds omit them.

## 0.1.6 - 2026-08-18

### Added

- Report the number of split-DWARF units imported from DWO and DWP data in conversion statistics and `gsymtool` output.

### Fixed

- Copy relocated skeleton attributes into split units so indexed addresses and pre-DWARF 5 range lists use the linked image's bases.
- Match loose and packaged split units by DWO ID, reject ambiguous matches, and fall back from incompatible loose DWO files to DWP packages.
- Keep byte-input conversion isolated from filesystem DWO discovery through an explicit resolver capability.

### Changed

- Validate the fuzz workspace lockfile as part of the release contract.

## 0.1.5 - 2026-08-17

### Fixed

- Make disabled discovery ignore supplementary debug objects, individual DWO files, DWP packages, separate debug files, and debuginfod sources consistently.
- Skip supplementary and split-DWARF searches when DWARF import is disabled or no enabled source can use a companion file.

## 0.1.4 - 2026-08-17

### Added

- Publish `gsymtool` with the `gsym-rs` crate so `cargo install gsym-rs --locked` installs the complete command-line tool.

### Changed

- Enable conversion, memory mapping, and debuginfod in the default feature set.
- Keep binary release metadata, SBOM generation, and fuzzing aligned with the unified Cargo package.

## 0.1.3 - 2026-08-17

### Fixed

- Resolve relative split-DWARF files from both linked-image and recorded working-directory locations, validating DWO identifiers before import.
- Preserve executable line rows and declaration and inline file indexes across GCC DWARF 4 and 5 DWO and DWP data.
- Normalize duplicate and overlapping inline ranges without changing address coverage, and apply the GSYM depth limit only to the resulting inline tree.

### Performance

- Reduce conversion time and peak memory by compacting retained inline trees and replacing hash-based relocation maps with sorted tables.

## 0.1.2 - 2026-08-16

### Fixed

- Treat zero, `-1`, and `-2` DWARF addresses outside executable sections as linker tombstones while retaining diagnostics for unexpected ranges.
- Aggregate repeated range diagnostics, suppress nonfatal warnings in quiet mode, and retain individual diagnostics in verbose mode.

### Documentation

- Add LLVM benchmark results and expand the format, conversion, and symbolication guides.

## 0.1.1 - 2026-08-15

### Added

- Resolve supplementary DWARF from `.gnu_debugaltlink`, including debuginfod fallback.
- Report debuginfod activity to callers, show live discovery progress in `gsymtool`, and honor configured servers in batch mode unless `--no-debuginfod` is used.
- Add explicit function-set policies while retaining the existing builder controls.

### Fixed

- Reject malformed nested records, invalid inline file references, bad reserved entries, and unsupported records during full decode and transcode.
- Preserve the richest duplicate function regardless of name ordering and compact redundant line states without changing lookup results.
- Correct statement-sequence selection, declaration fallback, cross-unit references, integer decoding, and bounded LEB handling.
- Coalesce concurrent debuginfod requests without preventing later retries.

### Performance

- Avoid duplicate symbol-name storage during ELF conversion and redundant reference walks during owned decoding.
- Keep lookup validation off the hot path and reserve result storage exactly.
- Use mimalloc for the Linux `gsymtool` binaries.

## 0.1.0 - 2026-08-15

Initial release.
