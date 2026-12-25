use super::{FunctionRef, owned};
use crate::endian::Cursor;
use crate::format::function::{
    EncodedFunction, InfoType, RecordSet, read_call_site_header, read_inline_header,
};
use crate::format::line;
use crate::{AddressRange, Result};

pub(super) fn decode(reference: &FunctionRef<'_>, files: &mut [bool]) -> Result<EncodedFunction> {
    let decoded = reference.decode_encoded()?;
    owned::validate(reference, &decoded, files)?;
    Ok(decoded)
}

pub(super) fn function(
    reference: &FunctionRef<'_>,
    files: &mut [bool],
    ranges: &mut Vec<AddressRange>,
) -> Result<()> {
    // The full decoder reports structural errors before semantic errors.
    // Fall back to it on any failure to preserve that order. Only successful
    // file reads can have set bits in the shared file cache.
    if check_records(reference, files, ranges).is_none() {
        decode(reference, files)?;
    }
    Ok(())
}

fn check_records(
    reference: &FunctionRef<'_>,
    files: &mut [bool],
    ranges: &mut Vec<AddressRange>,
) -> Option<()> {
    let range = reference.range();
    let endian = reference.layout.endian;
    let mut seen = RecordSet::default();
    for record in reference.raw.records(endian) {
        let record = record.ok()?;
        seen.observe(record.kind).ok()?;
        let mut cursor = Cursor::new(record.payload, endian);
        match record.kind {
            InfoType::LineTable => {
                let mut valid = true;
                line::parse(&mut cursor, range.start, |row| {
                    valid = (range.is_empty() || row.address < range.end)
                        && owned::verify_file(reference, row.file, files).is_ok();
                    valid
                })
                .ok()?;
                valid.then_some(())?;
            }
            InfoType::Inline => {
                ranges.clear();
                ranges.push(range);
                if !check_inline(reference, files, &mut cursor, ranges, 0, 0)? || !cursor.is_empty()
                {
                    return None;
                }
            }
            InfoType::CallSite => {
                let count = cursor.read_u32().ok()?;
                for _ in 0..count {
                    let site = read_call_site_header(&mut cursor).ok()?;
                    if !range.is_empty() && site.return_offset >= range.size() {
                        return None;
                    }
                    for _ in 0..site.regex_count {
                        let offset = cursor.read_uint(reference.layout.string_offset_size).ok()?;
                        reference.string(offset).ok()?;
                    }
                }
                cursor.is_empty().then_some(())?;
            }
            InfoType::Merged | InfoType::Unknown(_) => return None,
        }
    }
    Some(())
}

// A node's ranges stay on the stack until its last child. Siblings reuse
// the same storage. A child list ends with a zero range count.
fn check_inline(
    reference: &FunctionRef<'_>,
    files: &mut [bool],
    cursor: &mut Cursor<'_>,
    ranges: &mut Vec<AddressRange>,
    parent: usize,
    depth: usize,
) -> Option<bool> {
    let start = ranges.len();
    let base = ranges.get(parent)?.start;
    let Some(header) = read_inline_header(
        cursor,
        reference.layout.string_offset_size,
        base,
        depth,
        ranges,
    )
    .ok()?
    else {
        return Some(false);
    };
    let parents = ranges.get(parent..start)?;
    for range in ranges.get(start..)? {
        if range.is_empty() || !range.is_contained_in(parents) {
            return None;
        }
    }
    if header.name != 0 {
        reference.string(header.name).ok()?;
    }
    owned::verify_file(reference, header.call_file.into(), files).ok()?;
    if header.has_children {
        while check_inline(
            reference,
            files,
            cursor,
            ranges,
            start,
            depth.saturating_add(1),
        )? {}
    }
    ranges.truncate(start);
    Some(true)
}

#[cfg(test)]
mod tests {
    use crate::{
        AddressRange, CallSite, CallSiteFlags, Endian, FileEntry, Function, Gsym, GsymBuilder,
        GsymVersion, InlineNode, LineEntry,
    };

    fn image(version: GsymVersion, endian: Endian) -> Vec<u8> {
        let mut builder = GsymBuilder::new().version(version).endian(endian);
        let file = builder.add_file(FileEntry::new("src", "f.rs")).unwrap();
        let range = AddressRange::new(100, 200);
        let leaf = |start, end| InlineNode {
            ranges: vec![AddressRange::new(start, end)],
            name: b"child".to_vec(),
            call_file: file,
            ..InlineNode::default()
        };
        builder
            .add_function(Function {
                lines: vec![LineEntry::new(100, file, 10), LineEntry::new(125, file, 20)],
                inline: Some(InlineNode {
                    ranges: vec![AddressRange::new(110, 130), AddressRange::new(140, 180)],
                    children: vec![leaf(112, 117), leaf(150, 155)],
                    ..InlineNode::default()
                }),
                call_sites: vec![
                    CallSite {
                        return_offset: 0,
                        flags: CallSiteFlags::INTERNAL,
                        match_regex: Vec::new(),
                    },
                    CallSite {
                        return_offset: 99,
                        flags: CallSiteFlags::EXTERNAL,
                        match_regex: vec![b"callee".to_vec(), b"other.*".to_vec()],
                    },
                ],
                ..Function::new(range, b"outer")
            })
            .unwrap();
        builder.to_bytes().unwrap()
    }

    fn compare(bytes: &[u8]) {
        let Ok(reader) = Gsym::parse(bytes) else {
            return;
        };
        let expected = reader.decode_all_verified().map(|(report, _)| report);
        assert_eq!(format!("{:?}", reader.verify()), format!("{expected:?}"));
    }

    fn compare_mutations(bytes: &[u8]) {
        Gsym::parse(bytes).unwrap().verify().unwrap();
        for index in 0..bytes.len() {
            compare(bytes.split_at(index).0);
            let mut mutated = bytes.to_vec();
            for value in 0..=u8::MAX {
                if let Some(byte) = mutated.get_mut(index) {
                    *byte = value;
                }
                compare(&mutated);
            }
        }
    }

    #[test]
    fn verification_preserves_owned_results_and_error_order() {
        for version in [GsymVersion::V1, GsymVersion::V2] {
            for endian in [Endian::Little, Endian::Big] {
                compare_mutations(&image(version, endian));
            }
        }
    }
}
