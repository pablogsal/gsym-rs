# Cache population

Run TLC from the repository root with a JDK and an absolute path to
`tla2tools.jar` in `TLA_JAR`.

```sh
mkdir -p target/tlc
(cd scripts/tla && java -cp "$TLA_JAR" tlc2.TLC -metadir ../../target/tlc Population)
```

The model covers five population attempts for one build ID in one epoch.
The initial object can be missing, corrupt, or valid. Each attempt can pause
between its first inspection and the lock attempt in
[`try_begin_population`](../../gsym-cache/src/manage.rs). A competing writer
can publish, cache a failure, abandon its work, or crash during the pause.
The model keeps the lock through the interval between publication and reopen.

TLC checks that only one writer owns the slot, a hit or active failure blocks
new work, and only verified bytes become visible at publication. It also
checks that [maintenance](../../gsym-cache/src/maintenance.rs) preserves
active staging files and that only pruning can remove a valid object.

The model assumes cooperating processes, exclusive file locks, and atomic
publication. Any object can qualify for pruning and any staging file can be
old enough to scrub. Time can expire a failure at any step. The checks cover
safety in this model. They do not establish progress, power-loss durability,
or agreement between the model and the Rust code.

# Split DWARF

Run the command above with `SplitDwarf` in place of `Population`.
The model follows [one skeleton](../../src/convert/dwarf.rs) through loose
file lookup, package lookup, and fallback. It covers DWARF 4 and 5. It checks
which unit supplies the relocated bases and counts successful split imports.

The model starts with the outcome of each lookup. It excludes fatal parse
errors. The Rust compiler checks the lifetimes of the borrowed sections.

# Inline range containment

Run the same command with `Containment` in place of `Population`.
TLC compares the [range search](../../src/model.rs) with a full scan.
It checks every list of up to four sorted, disjoint parent ranges with
endpoints from 0 through 5. It includes touching and empty ranges, gaps,
and all child endpoints, including reversed pairs. The model assumes that
`partition_point` returns the length of the matching prefix.

# Special line opcodes

Run the same command with `LineOpcode` in place of `Population`.
TLC compares the address and line deltas for every special opcode in the
[line reader](../../src/format/line.rs) before and after the divisor is
limited to one byte. Width 256 represents all larger widths. Each exceeds
the largest adjusted opcode, so the quotient is zero and the remainder is
the adjusted opcode.

# Inline tree traversal

Run the same command with `InlineStack` in place of `Population`.
The model follows up to six inline calls, each with one or two ranges.
It compares the [importer's](../../src/convert/dwarf/dies.rs) list of
completed children with the list derived from their original parent IDs.
It also checks that the [verifier](../../src/reader/verify.rs) restores
the parent's ranges after each child. The model tracks the owner of each
range. The containment model covers the address comparisons.
