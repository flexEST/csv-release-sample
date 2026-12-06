# CSV Release Sample

Produce small, reproducible CI fixtures from larger tab-separated exports. Each stratum gets up to the same quota, even when the input is dominated by one group. Use the explicit projection to avoid copying unused columns.

## Quick start

Perl 5 with standard modules, no install or network access:

```sh
perl sample.pl --id id --group region --quota 2 --keep id,region,result examples/jobs.tsv
prove t
```

The sample matches `examples/expected.tsv`. The first row is a header. Input is plain TSV with no quoting or fields containing literal tabs or line breaks; export to TSV first if your input is CSV. Header names use ASCII letters, digits, hyphens and underscores and start with a letter or underscore. Stable IDs must be unique across the entire table, and both IDs and group values must be nonempty.

Within each group, SHA-256 ranks length-prefixed seed, group and ID bytes. Rows are emitted in byte-sorted group order and then hash order. Reordering the input does not affect output. Use `--seed` for a different reproducible sample. An appended row can displace an existing sample if its rank is smaller; this does not freeze a snapshot. Groups with fewer than the quota emit every row.

The tool reads local files and writes only the requested output columns to stdout. A bad input exits 2 without partial output. The tool holds ranks and projected data in memory; use it on exports that fit comfortably in RAM. Sampling and projection are not anonymization: verify that the chosen columns contain no personal information, secrets or sensitive values before publishing.
