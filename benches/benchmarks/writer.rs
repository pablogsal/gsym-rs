use std::hint::black_box;

use criterion::{BatchSize, BenchmarkId, Criterion, Throughput};
use gsym::{AddressRange, Endian, Function, GsymBuilder, GsymVersion, InlineNode};

use super::fixture::{Shape, builder};

const FORMAT_FUNCTIONS: usize = 10_000;

pub(crate) fn benchmarks(criterion: &mut Criterion) {
    formats(criterion);
    scaling(criterion);
    record_richness(criterion);
    fragmented_inline_ranges(criterion);
}

fn formats(criterion: &mut Criterion) {
    let mut group = criterion.benchmark_group("writer/format");
    group.throughput(Throughput::Elements(FORMAT_FUNCTIONS as u64));
    for version in [GsymVersion::V1, GsymVersion::V2] {
        for endian in [Endian::Little, Endian::Big] {
            group.bench_with_input(
                BenchmarkId::new(format!("{version:?}"), format!("{endian:?}")),
                &(version, endian),
                |bencher, &(version, endian)| {
                    bencher.iter_batched(
                        || builder(version, endian, FORMAT_FUNCTIONS, Shape::Lean),
                        |builder| {
                            black_box(builder.to_bytes().expect("fixture writer must succeed"))
                        },
                        BatchSize::LargeInput,
                    );
                },
            );
        }
    }
    group.finish();
}

fn scaling(criterion: &mut Criterion) {
    let mut group = criterion.benchmark_group("writer/scaling");
    for count in [1_000, 10_000, 100_000] {
        group.throughput(Throughput::Elements(count as u64));
        group.bench_with_input(
            BenchmarkId::from_parameter(count),
            &count,
            |bencher, &count| {
                bencher.iter_batched(
                    || builder(GsymVersion::V1, Endian::Little, count, Shape::Lean),
                    |builder| black_box(builder.to_bytes().expect("fixture writer must succeed")),
                    BatchSize::LargeInput,
                );
            },
        );
    }
    group.finish();
}

fn record_richness(criterion: &mut Criterion) {
    let count = 5_000;
    let mut group = criterion.benchmark_group("writer/record_richness");
    group.throughput(Throughput::Elements(count as u64));
    for shape in [Shape::Lean, Shape::Rich] {
        group.bench_function(shape.name(), |bencher| {
            bencher.iter_batched(
                || builder(GsymVersion::V1, Endian::Little, count, shape),
                |builder| black_box(builder.to_bytes().expect("fixture writer must succeed")),
                BatchSize::LargeInput,
            );
        });
    }
    group.finish();
}

fn fragmented_inline_ranges(criterion: &mut Criterion) {
    let mut group = criterion.benchmark_group("writer/fragmented_inline_ranges");
    for count in [1_000_u64, 10_000] {
        let ranges: Vec<_> = (0..count)
            .map(|i| AddressRange::new(4 * i, 4 * i + 2))
            .collect();
        let mut function = Function::new(AddressRange::new(0, 4 * count), b"function");
        function.inline = Some(InlineNode {
            ranges: ranges.clone(),
            name: b"outer".to_vec(),
            children: vec![InlineNode {
                ranges,
                name: b"inner".to_vec(),
                ..InlineNode::default()
            }],
            ..InlineNode::default()
        });
        group.throughput(Throughput::Elements(count));
        group.bench_function(BenchmarkId::from_parameter(count), |bencher| {
            bencher.iter_batched(
                || function.clone(),
                |function| {
                    let mut builder = GsymBuilder::new();
                    builder.add_function(function).expect("valid inline ranges");
                    black_box(builder.to_bytes().expect("valid function"))
                },
                BatchSize::LargeInput,
            );
        });
    }
    group.finish();
}
