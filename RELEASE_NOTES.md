# lua-polars 0.29.0

0.29.0 collects the Unreleased work since 0.28.0: one continuous batch of
grouped string helpers across regex, literal-substring, prefix/suffix, LIKE
and equality families, with case-insensitive, negated, all-list and any-list
variants. Every helper reuses existing grouped validation and SQL predicates,
adds no C ABI symbol, and keeps earlier signatures and defaults.

## Regex helpers

- Scalar, any-list and all-list regex projections, filters, counts, and
  markers: `regex_any`, `regex_all`, `filter_regex_any`, `filter_regex_all`,
  `filter_not_regex_any`, `filter_not_regex_all`, `count_regex_any`,
  `count_regex_all`, `has_regex_any`, `has_regex_all`.
- Case-insensitive variants of the same family (`*_ignore_case`), plus
  `regex_match_ignore_case`, `not_regex_match_ignore_case`,
  `count_not_regex_ignore_case`, `has_regex_match_ignore_case`, and
  `has_not_regex_ignore_case`.
- Grouped scalar, any-list and all-list regex helpers (`group_count_regex*`,
  `group_has_regex*`) including negated and ignore-case forms.

## Literal substring helpers

- Grouped literal-list containment: `group_count_contains_any`,
  `group_count_contains_all`, `group_has_contains_any`,
  `group_has_contains_all`, negated `group_count_not_contains_any`,
  `group_count_not_contains_all`, `group_has_not_contains_any`,
  `group_has_not_contains_all`, and their ignore-case forms built on
  `STRPOS`/`STRPOS(LOWER(...))`.

## Prefix and suffix helpers

- Grouped `starts_with`/`ends_with` counts and markers for single-value,
  any-list and all-list forms, with ignore-case and negated complements
  (`group_count_starts_with*`, `group_has_starts_with*`,
  `group_count_ends_with*`, `group_has_ends_with*`, `group_count_not_*`,
  `group_has_not_*`).

## LIKE helpers

- Grouped `LIKE`/`ILIKE` helpers for single patterns, all-list and any-list
  forms, with negated and ignore-case complements, plus
  `group_count_like`/`group_has_like` single-pattern variants.

## Equality helpers

- Grouped equality counts and markers for scalar values and value lists,
  negated and ignore-case forms (`group_count_equals*`,
  `group_has_equals*`, `group_count_not_equals*`,
  `group_has_not_equals*`).
- Grouped empty-string checks: `group_count_not_empty_string` and
  `group_has_not_empty_string`.

## Verification

- `./scripts/test.sh` passes 713 tests.
- `./scripts/smoke.sh` and `./scripts/rockspec.sh` validate the installed
  layouts.

# lua-polars 0.28.0

0.28.0 collects the Unreleased work since 0.27.0: a large additive batch of
column and naming helpers, null and completeness profiling, temporal and
threshold aggregates, string filters/counts/markers, case-insensitive string
helpers, string cleanup and padding, character-class helpers, casts, and
positional split/affix utilities. Every helper reuses existing SQL and
expression paths, adds no C ABI symbol, and keeps earlier signatures and
defaults.

## Column and naming helpers

- Column-name transforms: `prefix_columns`, `suffix_columns`,
  `strip_column_prefix`, `strip_column_suffix`, `replace_column_names`.
- Column position helpers: `has_column`, `column_index`, `rename_column`,
  `move_column_to_front`, `move_column_to_back`, `move_column_before`,
  `move_column_after`, `swap_columns`, `keep_columns`, `reorder_columns`.
- Column selection by affix, substring, and regex: `columns_with_prefix`,
  `columns_with_suffix`, `drop_columns_by_suffix`,
  `keep_columns_by_prefix`, `keep_columns_by_suffix`,
  `columns_with_substring`, `drop_columns_by_substring`,
  `keep_columns_by_substring`, `columns_with_regex`, `keep_columns_by_regex`.
- String naming markers: `is_alnum`, `is_printable_ascii`, `is_snake_case`,
  `is_kebab_case`, `is_camel_case`, `is_pascal_case`,
  `is_upper_snake_case`, `is_upper_kebab_case`, `is_title_case`,
  `is_sentence_case`.
- Matching naming filters (`filter_*`), grouped naming counts
  (`group_count_*`) and presence markers (`group_has_*`).

## Nulls and completeness

- Null summaries and row-null helpers, row-null index helpers, row
  completeness indices, null-cell helpers, and cell completeness helpers.
- Column-null position helpers, column-completeness helpers, and
  selected-column row-null, row-index, and completeness-index variants.
- `fill_null_first`, `fill_null_last`, `fill_null_zero`,
  `fill_null_empty_string`.
- Boolean profiles and horizontal helpers (`has_true`, `has_false`,
  `columns_with_true`, `columns_with_false`, `count_boolean_columns`,
  `none_columns`, `count_false_columns`, `count_null_columns`,
  `null_count_columns`, `any_null_columns`, `any_non_null_columns`).

## Numeric helpers

- Scale helpers: `to_percent`, `to_permille`, `from_percent`,
  `from_permille`.
- Total shares: `fraction_of_total`, `percent_of_total`,
  `permille_of_total`, `basis_points_of_total`.
- Cumulative shares: `cum_fraction`, `cum_percent`,
  `cum_remaining_fraction`.
- Complementary numeric filters and markers (`filter_not_positive`,
  `filter_not_zero`, `filter_not_even`, `filter_not_odd`,
  `is_not_positive`, `is_not_zero`, `is_not_even`, `is_not_odd`,
  `is_equal`, `is_not_below`, `is_not_between`).
- Equality and boolean markers: `is_not_in`, `equals`, `is_true`,
  `is_false`, plus `filter_bool`, `filter_not_true`, `filter_not_false`,
  `filter_true_or_null`.
- Threshold aggregates: `sum_above`, `sum_below`, `sum_between`,
  `mean_above`, `mean_between`, `count_above`, `count_below`,
  `count_between`, `min_above`, `max_between`, `std_above`,
  `std_between`, `var_above`, `var_between`, `median_between`.
- Typed casts (`to_int`, `to_float`, `to_boolean`, `to_string`, `to_uint`),
  narrow casts (`to_int8`, `to_int16`, `to_int32`, `to_float32`,
  `to_uint32`), and aliases (`to_i8`, `to_i16`, `to_f32`, `to_u32`,
  `to_u64`).

## Temporal helpers

- Components and names: `millisecond`, `microsecond`, `nanosecond`,
  `weekday_name`, `month_name`, `weekday_short_name`,
  `month_short_name`.
- Epoch seconds and sub-second helpers: `epoch_ms`, `epoch_us`,
  `epoch_ns`.
- Calendar markers: `is_weekend`, `is_weekday`, `is_month_start`,
  `is_year_start`, `is_quarter_start`, `is_week_start`, `is_week_end`,
  `is_month_end`, `is_year_end`, `is_quarter_end`.
- Grouped network, temporal, datetime, and case presence helpers
  (`group_has_email`, `group_has_ipv4`, `group_has_url`,
  `group_has_date_string`, `group_has_time_string`,
  `group_has_datetime_string`, `group_has_uppercase`,
  `group_has_lowercase`, `group_has_digit`, `group_has_alpha`).

## String helpers

- Position and character helpers: `strpos_from_right`, `first_char`,
  `last_char`, `char_at_from_end`, `trimmed_length`.
- Presence helpers (`has_contains`, `has_starts_with`, `has_ends_with`,
  `has_regex_match`, `has_like`) and complementary counts and markers.
- String-class, naming, format, and negative format filters; all/none and
  any-list filters; case-insensitive filters, counts, markers, list
  helpers, and column comparisons.
- Character-class presence and count helpers, scalar character-class
  markers, whitespace/control/punctuation filters and their negatives.
- Removal helpers for punctuation, brackets, symbols, digits, quotes,
  letters, vowels, parity characters, hex letters, octal, and consonants.
- Positional split helpers: `split_first`, `split_second`, `split_third`,
  `split_last`, `split_penultimate`.
- Affix utilities: `strip_prefix_ignore_case`,
  `strip_suffix_ignore_case`, `ensure_prefix`, `ensure_suffix`,
  `strip_affixes`, `ensure_prefix_ignore_case`,
  `ensure_suffix_ignore_case`, `ensure_affixes`,
  `ensure_affixes_ignore_case`, `strip_affixes_ignore_case`.
- Case-insensitive markers: `contains_ignore_case`,
  `not_contains_ignore_case`, `starts_with_ignore_case`,
  `not_starts_with_ignore_case`, `ends_with_ignore_case`,
  `not_ends_with_ignore_case`, `equals_ignore_case`,
  `not_equals_ignore_case`, `contains_any_ignore_case`,
  `starts_with_any_ignore_case`, `ends_with_any_ignore_case`,
  `not_contains_any_ignore_case`, `not_starts_with_any_ignore_case`,
  `not_ends_with_any_ignore_case`, `like_any_ignore_case`.
- Padding helpers: `pad_left_zeros`, `pad_right_zeros`,
  `pad_left_spaces`, `pad_right_spaces`, `pad_center`.
- Grouped character-class, tab/newline, and blank/alpha presence and count
  helpers.

## Verification

- `./scripts/test.sh` passes 657 tests.
- `./scripts/smoke.sh` and `./scripts/rockspec.sh` validate the installed
  layouts.

# lua-polars 0.27.0

0.27.0 collects the Unreleased work since 0.26.0: an additive batch of
temporal presets, row filters, conditional and grouped aggregates, string
cleanup, presence profiling, and Parquet schema helpers. Existing APIs keep
their signatures and defaults, and no new C ABI symbol is added.

## Temporal helpers

- `df:parse_date`, `df:parse_datetime`, `df:parse_iso_datetime`,
  `df:parse_compact_date`, and `df:parse_us_date` reuse `strptime`.
- `df:format_date`, `df:format_time`, `df:format_datetime`,
  `df:format_iso_week`, and `df:format_compact` reuse `strftime`.

## Filters and aggregates

- Row filters for numeric sign and parity: `filter_positive`,
  `filter_negative`, `filter_zero`, `filter_even`, `filter_odd`.
- Conditional aggregates: `sum`, `mean`, `median`, `deviation`, and
  `extrema` over a row predicate.
- Grouped conditional variants of the same five aggregates.
- String filters and markers that accept multiple values.

## Counting and profiling

- Case, digit, pattern, sign, parity, non-blank, text, and format counts.
- Network and temporal shape counts.
- Boolean, numeric-presence, format-presence, and shape-presence profiling.
- Grouped count helpers for shape, format, text, conditional values, case,
  digits, and presence.

## Strings and Parquet

- Whitespace, delimiter, and punctuation removal helpers.
- Parquet physical-schema and column-chunk statistics helpers.

## Verification

- `./scripts/test.sh` passes 435 tests.
- `./scripts/smoke.sh` and `./scripts/rockspec.sh` validate the installed
  layouts.

# lua-polars 0.26.0

0.26.0 collects the Unreleased work since 0.25.0: an additive batch of
Parquet metadata, window/rank, string-shape, numeric fallback, and IO helpers.
Existing APIs keep their signatures and defaults.

## Parquet metadata

- row-group summaries: column count, compressed bytes, byte range, sorting
  columns;
- column-chunk compression/bloom filter and offset/column index lengths;
- column-chunk byte ranges and offset/column index presence;
- all exposed through the existing `pl_parquet_metadata_json` fields.

## DataFrames

- row-number, group row-number, percent-rank and grouped window aggregates;
- delimiter-relative string helpers, case/digit markers, IPv4/URL/shape
  markers, string validation markers;
- domain-safe math fallbacks and safe division/modulo helpers.

## Validation

- 361 tests passing; `scripts/smoke.sh` and `scripts/rockspec.sh` validate the
  installed layouts.

# lua-polars 0.25.0

0.25.0 collects the Unreleased work since 0.24.0: a large additive batch of
DataFrame/IO, aggregation, column, string, numeric, temporal, filtering, and
Parquet metadata helpers. Every existing API keeps its signature and default
behavior.

## DataFrame and IO

- `df:diff(periods [, columns])` computes first differences, leaving the first
  `periods` values null.
- `df:sort(columns, descending [, options])` accepts `nulls_last` as a boolean
  or per-column list.
- `df:rechunk()`, `df:max_chunks()`, and `df:shrink_to_fit()` expose chunk
  consolidation, chunk counts, and capacity release.
- `polars.read_csv(..., { low_memory = true })` selects Polars' lower-memory
  reader path; `rechunk = true` consolidates the returned frame. Both compose
  with projection, inference, renames, dtype overrides, and row windows.
- `df:write_json(..., { pretty = true })` and
  `df:to_json({ pretty = true })` produce indented JSON arrays. JSON Lines
  stays unformatted and rejects `pretty`.
- `df:to_csv([options])` returns CSV text with the same writer options as
  `write_csv`, byte-identical by default.
- `df:cum_sum`, `df:cum_min`, `df:cum_max`, `df:cum_count`, and `df:cum_prod`
  apply forward cumulative operations.
- `df:concat(other)` stacks rows and `df:hstack(other)` appends columns;
  `df:unnest([columns [, separator]])` expands struct columns.
- Seeded row sampling through `df:shuffle`, `df:sample`, `df:sample_frac`,
  `df:bootstrap`, and `df:train_test_split`; row partitions through
  `df:split_at`, `df:chunks`, and `df:random_split`.
- Parquet writer controls: codec-specific `compression_level`, file-level
  `metadata`, and `parallel = false`.

## Aggregates and groups

- Scalar aggregates: `sum`, `mean`, `min`, `max`, `count`, `std`, `var`,
  `median`, `quantile`, `percentile`, `q1`, `q3`, `n_unique`, `first`, `last`,
  `product`, `corr`, `covar`, `covar_pop`, `count_true`, and `count_false`.
- Numeric summaries: `min_max`, `range`, `midrange`, `iqr`, and
  `five_number_summary`.
- Dtype-aware summaries: `column_summary`, `numeric_summary`, `string_summary`,
  `temporal_summary`, and `describe([columns])`.
- Aggregate null fills: `fill_null_mean`, `fill_null_median`, `fill_null_min`,
  `fill_null_max`, and `fill_null_mode`.
- Horizontal aggregates: `sum_columns`, `mean_columns`, `min_columns`,
  `max_columns`, `count_columns`, `product_columns`, `any_columns`,
  `all_columns`, `count_true_columns`, and `first_non_null_columns`.
- Grouped aggregates: `group_count`, `group_sum`, `group_mean`, `group_min`,
  `group_max`, `group_median`, `group_std`, `group_var`, `group_n_unique`,
  `group_first`, `group_last`, `group_any`, `group_all`, `group_count_true`,
  `group_count_false`, `group_quantile`, `group_q1`, `group_q3`, `group_iqr`,
  `group_range`, `group_min_text`, `group_max_text`, `group_concat`,
  `group_concat_distinct`, and `group_count_blank`.

## Columns, rows, and schema

- Schema lookup: `has_column`, `column_dtype`, `column_index`,
  `is_numeric_column`, and `is_temporal_column`.
- Layout: `reorder`, `move_column`, `swap_columns`, `prefix_columns`, and
  `suffix_columns`.
- Positional selection: `head_columns`, `tail_columns`, `slice_columns`,
  `take_columns`, and `drop_columns`.
- Profiling: `has_nulls`, `is_constant`, `null_fraction`,
  `non_null_fraction`, and `duplicate_row_count`.
- Cast copies: `to_i32`, `to_i64`, `to_f64`, `to_str`, and `to_bool`.
- Dtype selection: `select_numeric`, `select_strings`, `select_booleans`,
  `select_temporal`, and `drop_by_dtype`.
- Cleaning, selectors, and renaming: `drop_constant_columns`,
  `drop_all_null_columns`, `drop_columns_with_nulls`,
  `drop_duplicate_columns`, `drop_columns_by_prefix`,
  `select_columns_by_prefix`, `select_columns_by_suffix`,
  `select_columns_by_pattern`, `drop_columns_by_suffix`,
  `drop_columns_by_pattern`, `uppercase_columns`, `lowercase_columns`,
  `replace_column_prefix`, `replace_column_suffix`, and `trim_column_names`.
- Row editing: `row`, `drop_row`, `duplicate_row`, `drop_first`, and
  `drop_last`.
- Value access: `column_values`, `distinct_values`, `first_non_null`,
  `last_non_null`, `value_at`, `row_values`, `row_array`, `first_row_values`,
  `last_row_values`, and `cell`.

## Filters, predicates, and Boolean logic

- Row filters: `filter_true`, `filter_false`, `filter_null`,
  `filter_not_null`, `filter_between`, `filter_eq`, `filter_ne`,
  `filter_less`, `filter_less_equal`, `filter_greater`,
  `filter_greater_equal`, `filter_contains`, `filter_starts_with`,
  `filter_ends_with`, `filter_like`, `filter_not_contains`,
  `filter_not_starts_with`, `filter_not_ends_with`, `filter_not_like`,
  `filter_blank`, `filter_not_blank`, `filter_regex`, `filter_not_regex`,
  `filter_eq_column`, `filter_ne_column`, `filter_less_column`,
  `filter_less_equal_column`, `filter_greater_column`,
  `filter_greater_equal_column`, and `filter_between_columns`.
- Membership and convenience: `any`, `all`, `replace`, `filter_in`, and
  `filter_not_in`.
- Predicate markers: `is_null`, `is_not_null`, `like`, `not_like`,
  `is_blank`, `is_positive`, `is_negative`, `is_zero`, `is_even`, `is_odd`,
  `is_below`, `is_at_most`, `is_above`, `is_at_least`, and `is_approx`.
- Row-wise comparisons and logic: `equal_columns`, `not_equal_columns`,
  `less_columns`, `less_equal_columns`, `greater_columns`,
  `greater_equal_columns`, `and_columns`, `or_columns`, `xor_columns`, and
  `not_column`.
- String/range markers: `contains`, `starts_with`, `ends_with`, `is_in`, and
  `between`.
- Conditional columns: `if_else`, `if_null`, `if_zero`, `if_negative`, and
  `if_positive`.

## Strings

- `trim`, `ltrim`, `rtrim`, `replace_str`, `substr`, `pad_left`, `pad_right`,
  `repeat_str`, `reverse_str`, `capitalize`, `left`, `right`, `split_part`,
  `strpos`, `char_at`, `strip_prefix`, `strip_suffix`, `count_substring`,
  `is_alpha`, `is_digit`, `prepend_str`, `append_str`, `surround_str`,
  `quote_str`, and `parenthesize`.
- Regex and text-content markers: `regex_match`, `not_regex_match`,
  `is_not_blank`, `is_empty_string`, and `is_whitespace`.
  `is_empty_string` avoids colliding with the frame-level `is_empty()`.
- First-non-null, concatenation, and case/length helpers: `coalesce`,
  `concat_str`, `lower`, `upper`, and `length`.

## Numeric, math, and temporal

- Rounding and sign: `abs`, `floor`, `ceil`, `sign`, and `round`.
- Scalar arithmetic: `add`, `subtract`, `multiply`, `divide`, and `modulo`.
- Normalization: `standardize`, `min_max_scale`, `center`, `log1p`, and `exp`.
- Row-wise arithmetic: `add_columns`, `subtract_columns`, `multiply_columns`,
  `divide_columns`, and `modulo_columns`.
- Roots, logs, and powers: `sqrt`, `cbrt`, `ln`, `log10`, `pow`, `log2`,
  `log`, `pow_base`, `root`, and `exp10`.
- Trigonometry: `sin`, `cos`, `tan`, `asin`, `acos`, `degrees`, `radians`,
  `cot`, `sec`, and `atan2`.
- Unary, truncation, and clipping helpers: `negate`, `square`, `cube`,
  `reciprocal`, `linear`, `trunc`, `trunc_to`, `fract`, `floor_to`,
  `ceil_to`, `clip_min`, `clip_max`, `clip_range`, `clip_symmetric`, and
  `clip_columns`.
- Temporal parts and conversions: `year`, `month`, `day`, `hour`, `minute`,
  `quarter`, `week`, `weekday`, `day_of_year`, `second`, `to_date`,
  `to_datetime`, `strftime`, `strptime`, and `epoch`.

## Parquet metadata

- Footer inspection: `parquet_metadata`, `parquet_num_rows`,
  `parquet_num_row_groups`, `parquet_created_by`,
  `parquet_key_value_metadata`, `parquet_column_names`,
  `parquet_num_columns`, `parquet_row_groups`,
  `parquet_row_group_num_rows`, and `parquet_row_group_bytes`.
- Column chunks: `parquet_column_chunks`,
  `parquet_column_chunk_num_values`,
  `parquet_column_chunk_compressed_bytes`,
  `parquet_column_chunk_uncompressed_bytes`, and
  `parquet_column_chunk_offset`.
- Page metadata: `parquet_column_chunk_has_index_page`,
  `parquet_column_chunk_index_offset`,
  `parquet_column_chunk_dictionary_offset`,
  `parquet_column_chunk_has_dictionary_page`, and
  `parquet_column_chunk_bloom_filter_offset`.
- Row-group and column indexes are 1-based; missing files, non-Parquet files,
  and out-of-range indexes are errors. Optional footer fields return
  `polars.null`.

## ABI, validation, and tests

The C ABI gains 15 additive entry points: `pl_dataframe_diff`,
`pl_dataframe_rechunk`, `pl_dataframe_read_csv_low_memory`,
`pl_dataframe_write_json_pretty`, `pl_dataframe_cumulative`,
`pl_dataframe_to_json_pretty`, `pl_dataframe_to_csv`,
`pl_dataframe_max_chunks`, `pl_dataframe_shrink_to_fit`,
`pl_dataframe_unnest`, `pl_dataframe_vstack`, `pl_dataframe_hstack`,
`pl_dataframe_write_parquet_leveled`,
`pl_dataframe_write_parquet_metadata`, and `pl_parquet_metadata_json`. Every
earlier entry point keeps its signature and defaults. `pl_parquet_metadata_json`
includes the expanded footer, row-group, column-chunk, index-page,
dictionary-page, and bloom-filter fields.

Every new helper validates its arguments and closed frames; the suite covers
the new success and error paths. `./scripts/test.sh` passes 340 tests, while
`./scripts/smoke.sh` and `./scripts/rockspec.sh` validate the installed-prefix
and LuaRocks layouts for `0.25.0-1`. The version is reported by both
`polars.version()` and `polars._VERSION`.

This release is tagged `v0.25.0`.
