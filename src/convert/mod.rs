//! Linux ELF and DWARF conversion support.
//!
//! [`ElfConverter`] imports `STT_FUNC` symbols and DWARF subprograms from an ELF
//! image. It returns a populated [`GsymBuilder`](crate::GsymBuilder). You can
//! inspect or edit the model before you choose an encoding.
//!
//! ```no_run
//! use gsym::convert::ElfConverter;
//!
//! let report = ElfConverter::default().convert_path("./app")?;
//! std::fs::write("./app.gsym", report.builder.to_bytes()?)?;
//! # Ok::<(), gsym::Error>(())
//! ```
//!
//! [`convert_path`](crate::convert::ElfConverter::convert_path) also searches
//! for separate debug files: `.gnu_debuglink` targets validated by CRC,
//! build-ID trees, debuginfod when it is configured, embedded
//! `.gnu_debugdata`, supplementary `.gnu_debugaltlink` objects, and split
//! DWARF. [`convert`](crate::convert::ElfConverter::convert) takes
//! [`ElfInputs`] from the caller and skips discovery.
//!
//! The converter records skipped data in [`ConversionStats`] and explains
//! each omission in a [`ConversionWarning`]. It returns an error if it cannot
//! use the input, for example if a companion file belongs to a different build.
//!
//! See the [conversion guide](crate::docs::conversion) for details.

mod diagnostic;
mod dwarf;
mod elf;

use object::{ObjectSection, SectionKind};

pub use diagnostic::ConversionWarning;
pub use elf::{
    ConversionOptions, ConversionReport, ConversionStats, DiscoveryEvent, DiscoveryPolicy,
    DwarfImportOptions, ElfConverter, ElfInputs,
};

fn is_debug_section(section: &object::Section<'_, '_>) -> bool {
    section.kind() == SectionKind::Debug
        || section
            .name_bytes()
            .is_ok_and(|name| name.starts_with(b".debug_") || name.starts_with(b".zdebug_"))
}
