# Changelog

## [Unreleased]

### Changed

- Each crate now has its own version and is released only when it changes, so
  the versions of the crates can differ from the next release on.

## [0.5.0] - 2026-10-01

This release makes canonical AST locations and located semantic views
part of the public `rd-ast` API. Consumers migrating from 0.4.x should follow
the [`rd-ast` 0.5.0 migration guide](docs/rd-ast-0.5-migration.md), especially
for the `RdPath` to `RdAstPath` transition and renamed `_lossy` accessors. The
canonical Rd tree, its ordering, whitespace, and option-presence semantics
remain unchanged.

### Added

- [rd-source] Add exact canonical-path source maps to parsed documents, with
  original-byte spans for nodes and present options. The map is exposed as an
  opaque `RdSourceMap`; source-map lookup is covered by consumer-oriented
  contracts, including writer error paths and located semantic views (#52,
  #53, #54).
- [rd-rds] Add bounded installed-package metadata and code-database inspection:
  - Thin installed-package readers cover the canonical `Meta/nsInfo.rds` and
    `Meta/package.rds` artifacts, with explicit separation between bounded
    file-read and typed-view validation errors (#51).
  - `package::InstalledCodeDb` provides explicit `R/<pkg>.rdx`/`.rdb` access,
    an index-order stored-binding inventory, structured unknown and duplicate
    handling for ambiguity-aware inspection, direct and compound
    persistence-reference handling, raw and zlib records, and best-effort
    database provenance (#40).
  - The opt-in `lazyload` feature provides bounded `.rdx` index and `.rdb`
    record reading, preserving stored variables and persistence references in
    index order. It includes the standalone `gzip` feature required by normal
    installed-package `.rdx` indexes (#35). `LazyLoadIndex` also supports
    bounded `.rdx` inspection without a companion `.rdb` (#58).
  - Expose bounded closure-prefix inspection through
    `inspection::inspect` and `inspect_with_options`, with no optional codec
    feature requirement. It preserves formal order and default presence,
    validates reference alignment, stops at the body tag, and enforces
    explicit byte and formal-count limits without validating unvisited raw
    payloads. `InstalledCodeDb` reuses the inspector and preserves existing
    package-level inspection type paths (#39, #65).
  - The owned `package::NamespaceMetadata` view reads static `Meta/nsInfo.rds`
    declarations with field-local diagnostics, import aliases and exclusions,
    source/namespace export pairs, separate S3 registration and evidence
    information, and explicit S4 export declarations. An R CMD INSTALL fixture
    covers named exports, import exclusions and aliases, and S3 declarations
    (#37).
- [rd-helpdb] Add standalone readers for installed-package help metadata:
  - `HelpTopicIndex` reads `Meta/Rd.rds` without a compiled help database and
    preserves ordered alias groups, source file names, optional titles, and
    missing, NA, or invalid field states. Metadata alias lookup uses the first
    matching row (#59).
  - `HelpSearchIndex` reads the four `Meta/hsearch.rds` matrices without
    opening the compiled help database, preserving stored row order,
    duplicates, empty strings, and R `NA` values with limited historical
    schema compatibility (#66).

### Changed

- [rd-source] `Parsed::into_parts()` remains the document/diagnostics
  projection; use `into_parts_with_source_map()` for owned provenance.
  `Parsed` equality intentionally excludes the source map (#53).
- [rd-ast] Split the breaking location model: canonical `RdAstPath` is now
  separate from producer-side `LowerPath`; position-aware cursors and sibling
  ranges are available, and node-level semantic inspection goes through
  `RdNodeRef` (#48).
- [rd-ast] Rename intentional best-effort APIs with `*_lossy`. Singleton
  lossy section accessors now return located `RdField` values; obtain the
  legacy slice projection with `body()` (#49).
- [rd-rds] Rename the lazy-load `UnsupportedVariableReference` error to
  `UnsupportedRecordReference`, covering both variable reads and persistence
  reference reads (#40).
- [rd-writer] No writer behavior changes in this release. The existing
  provisional classification rule continues through the 0.5.x series for
  failures between `WriteError::Verification` and
  `WriteError::Unserializable`: a future patch release may reclassify
  `Verification` as `Unserializable` when the input has no faithful Rd source
  representation, but not the reverse. Existing errors and the successful-
  write guarantee are unchanged in 0.5.0.
- [rd-helpdb] The internal `rd-rds/lazyload` feature is now always enabled;
  because it includes gzip for normal `.rdx` files, `--no-default-features`
  still retains gzip while disabling the optional xz, bzip2, and zstd
  standalone `.rds` codecs. Compiled help database `.rdx` parsing and `.rdb`
  record access use `rd-rds`'s bounded `lazyload` reader while retaining the
  `PackageHelpDb` API and lower-level compatibility adapters (#36).

## [0.4.0] - 2026-08-17

This is a minor release because [rd-rds]'s `RStr` changed shape: `RStr::Value`
no longer exposes public struct-variant fields. Code that matches on those
fields or constructs the variant directly must move to the accessors on
`RStrValue` and to the now-public `RStr::new`. Nothing else in this release is
a source break.

### Changed

- [rd-rds] Reshape `RStr::Value` to wrap an opaque `RStrValue` with accessors.
  `NativeEncodingSource` now records whether native-encoding context came from
  the stream header or a caller assumption, and consumers constructing `RStr`
  values use the now-public `RStr::new` (#30).

- [rd-rds] The xz decoder is now pure Rust, replacing the `xz2` bindings to the
  system `liblzma`. `rd-rds` links no C library at all, so building it needs no
  C toolchain and running it needs no `liblzma` present on the host. Decode
  output is unchanged: every xz fixture in the repository and inputs generated
  across R's `saveRDS` and the `xz` CLI's compression levels decode
  byte-identically to the previous decoder. In release builds decode speed is
  comparable on realistic inputs, and up to roughly 3x slower on incompressible
  data, where decoding is a few tens of milliseconds either way (#27).

- [rd-writer] The provisional classification of a failed write between
  `WriteError::Verification` and `WriteError::Unserializable`, declared for the
  0.3.x series in 0.3.0, now applies to the 0.4.x series. Several unrepresentable
  inputs still reach `Verification`, where `ast_path()` returns `None`, so a patch
  release may still reclassify those as `Unserializable`; the reverse
  reclassification remains disallowed.

### Added

- [rd-rds] Add `ParseOptions` and an explicit `NativeEncodingPolicy` for
  callers that have an external UTF-8 contract for format-2 RDS streams.
  Native-string bytes remain available for lazy conversion: the default
  provides unknown native-encoding provenance, while `AssumeUtf8` supplies an
  assumed UTF-8 context and conversion validates the bytes. Format-3 header
  evidence remains authoritative (#30).

## [0.3.1] - 2026-08-11

A consumer that does not disable default features is unaffected by this
release: the effective default codec set of every crate is unchanged. Two
configurations do change, both recorded under Changed below: [rd-helpdb] with
default features disabled, and [rd-ast] with default features disabled plus
`rds`. Before this release neither crate had codec features of its own, so
disabling defaults on them did not stop [rd-rds]'s defaults from passing
through.

### Fixed

- [rd-helpdb] and [rd-ast] depended on [rd-rds] with its default features enabled, so a consumer could not exclude a codec even by disabling default features on its own `rd-rds` dependency: Cargo unions features, and either of these crates re-enabled all four. A binary that never needed xz was therefore linked against the system liblzma and failed to start where that library was absent. Both crates now take `rd-rds` with default features disabled and forward the codec selection instead, so disabling default features on every edge a consumer depends on now excludes the codec (#25).

### Added

- [rd-helpdb] Add `gzip`, `xz`, `bzip2`, and `zstd` features forwarding to [rd-rds]. They select the compression envelopes accepted for standalone `.rds` files only; `.rdb` record zlib decompression is required by the help-database format and remains unconditional, so `--no-default-features` does not drop the `flate2` dependency (#25).
- [rd-ast] Add the same four codec features. They forward only when the `rds` feature is enabled, so a plain AST build still has no [rd-rds] dependency (#25).

### Changed

- [rd-helpdb] and [rd-ast] keep all four codec features in `default`, so a consumer that does not disable default features is unaffected (#25).
- [rd-helpdb] A consumer that previously used `default-features = false` received all four codecs transitively, because the crate had no features of its own and the setting was a no-op. It now receives none and must name the codecs it needs (#25).
- [rd-ast] A consumer that previously used `default-features = false, features = ["rds"]` received all four codecs transitively and now receives none. Such a consumer must name the codecs it needs; otherwise a compressed standalone `.rds` file is reported as an unsupported envelope at runtime (#25).

## [0.3.0] - 2026-08-11

This is a minor release because the value of [rd-writer]'s already-published
`WriteError::Unserializable.path` changed. There are no breaking source or
public API changes: code that compiles against 0.2.0 still compiles, but code
that resolves a write error's `path` against its own document must be updated.

### Changed

- [rd-writer] Report `WriteError::Unserializable`'s `path` as a location in the input document rather than in the writer's traversal. A consumer that resolves these paths against its own `RdDocument` must update: a top-level node is now `TopLevel(i)` instead of `Child(i)`, and the virtual `Child(0)` the writer previously interposed when entering the single argument of a tag whose group the parser flattened is gone, so such a child is now `Child(i)` instead of `Child(0)/Child(i)`. Errors are also anchored to the narrowest responsible node instead of an enclosing container: an invalid option now reports the offending option descendant rather than the option as a whole, a tag carrying an option it does not accept now reports the option location, a wrong-kind positional child reports that child rather than its tag, and a conditional whose body leaves `#endif` off a line start reports the body group. For failures that were already `WriteError::Unserializable`, the reported `UnserializableKind` is unchanged; the `\item` correction below is the only error reclassification. The set of documents that fail to serialize and the bytes emitted for documents that succeed are unchanged (#21).
- [rd-writer] State the canonical path grammar and the error-anchoring rules in [STABILITY.md](STABILITY.md): a path may end in a bare `Option` segment, which identifies the option itself and does not denote an `RdNode`, and `UnrepresentableLeafBoundary` is anchored at the later of the two adjacent leaves. For the 0.3.x series only, the classification of a failed write between `WriteError::Verification` and `WriteError::Unserializable` is declared provisional: a patch release may reclassify `Verification` as `Unserializable` when the input has no faithful Rd source representation, but not the reverse. Several unrepresentable inputs still reach `Verification`, where `ast_path()` returns `None` (#23).

### Fixed

- [rd-writer] A `\item` that was otherwise serializable but carried an option previously had that option silently dropped and failed with `WriteError::Verification` without an AST location. It is now rejected as `WriteError::Unserializable` with `UnserializableKind::InvalidTagShape` at the bare `Option` path. R rejects `\item[...]` in the two-group contexts and treats the brackets as ordinary sibling text in itemize context, so the shape is unrepresentable (#22).

### Added

- [rd-writer] Add `WriteError::ast_path()`, returning the canonical location in the input document for `WriteError::Unserializable` and `None` for `WriteError::Io` and `WriteError::Verification`. This is the supported way to consume an `Unserializable` path without reconstructing the writer's traversal rules from the tag it happens to be writing (#21).

## [0.2.0] - 2026-08-09

This is a minor release because [rd-source] now requires oracle parity for
grammar-native Rd syntax, which its contract previously left open, and because
three inputs consequently parse differently. There are no breaking source or
public API changes. Under the revised policy, later corrections of this kind
may ship in patch releases.

### Changed

- [rd-source] Require a parser implementation to match the pinned `tools::parse_Rd` oracle on acceptance and recovery for grammar-native Rd syntax within the documented scope. The contract previously described the oracle as evidence rather than a requirement, which left the three parse-behavior corrections below formally unspecified.
- Revise the stability policy accordingly: a patch release may correct behavior that violated the normative contract published with the previous release, provided the pinned oracle is unchanged and no contract rule is added or revised. Changing a contract, changing the pinned oracle version, or resolving previously unspecified behavior still requires a minor release (#15).
- Share the R-like lexical transition engine between [rd-source] and [rd-writer] through the new `unstable_rlike` implementation-sharing surface on [rd-source]. The two crates previously carried separate copies of it, which is why the raw-string defect below was present in both and invisible to the round-trip tests. This surface is excluded from every stability guarantee and must not be used by external consumers (#16).

### Fixed

Each of these was verified against R 4.6.1. Affected documents parse to
different nodes or produce different diagnostics after upgrading.

- [rd-source] Treat single-quoted R raw strings (`r'(...)'`, `R'[...]'`, and their dashed forms) as opaque, like the double-quoted forms. A bare `%` inside such a string previously started an Rd comment and a backslash sequence could be read as Rd syntax (#14).
- [rd-source] and [rd-writer] End a pending backslash escape at a newline inside an ordinary quoted string. A backslash at end of line inside a quoted string previously produced a spurious `UnclosedGroup` diagnostic, and the input now parses without it. For [rd-writer], a document that previously failed to serialize with `UnterminatedRLikeState` now serializes successfully (#16).
- [rd-source] and [rd-writer] Reset partial raw-string closer progress at a newline, because R requires a closer to be contiguous. A closer split across a newline previously terminated the raw string, and such input now produces `UnclosedGroup`. For [rd-writer], a document that previously serialized is now correctly rejected with `UnterminatedRLikeState` (#16).
- [rd-writer] Preserve the contents of single-quoted R raw strings instead of escaping them as ordinary quoted content. `f(x = r'(100%\q)')` was emitted as `f(x = r'(100\%\\q)')`, which recovers the R value `100\%\\q` instead of `100%\q` when parsed back, because the Rd layer never unescapes raw-string contents (#14).

### Added

- [rd-rds] Document CRAN and manually verified R-universe repository-index interoperability profiles, including package-index schema and envelope variations.
- [rd-rds] Add deterministic fixtures and tests for `PACKAGES.rds` envelope and schema variations and `Meta/archive.rds` archive-metadata format variation.
- [rd-rds] Add the `inspect_packages` and `inspect_rds` examples for inspecting supported `.rds` files from the command line.

## [0.1.0] - 2026-07-26

### Added

- [rd-rds] Add a validated general character-matrix view with optional dimension names.
- [rd-helpdb] Add typed readers for installed-package vignette and demo indexes.

## [0.0.1] - 2026-07-20

### Added

- [rd-rds] Initial scoped, read-only RDS reader for installed R package information.
- [rd-ast] Initial canonical, producer-agnostic AST for R's Rd documentation format.
- [rd-helpdb] Initial reader for installed R package help databases, including aliases, topics, and help search.
- [rd-source] Initial parser for Rd source files producing `rd-ast` documents with diagnostics and recovery.
- [rd-writer] Initial serializer producing `.Rd` source text from `rd-ast` documents with a strict parse-back guarantee.
