# lua-polars

Unofficial **LuaJIT DataFrame bindings for the Rust [Polars](https://pola.rs)
engine**.

`lua-polars` is not a Lua reimplementation of Polars. It loads a small Rust
`cdylib` through LuaJIT FFI; every DataFrame operation runs in Polars.

```lua
local polars = require("polars")

local df = polars.read_csv("data.csv")
print(df:shape())                 -- rows, columns

local top = df:sql([[
  SELECT "team", sum("score") AS total
  FROM df
  GROUP BY "team"
  ORDER BY "total" DESC
]])

for _, row in ipairs(top:to_table()) do
  print(row.team, row.total)
end
```

## Status

`0.29.0` is an eager-first MVP:

- CSV, Parquet, and JSON readers and writers
- CSV reader options: one-byte `delimiter`, `header = false` for headerless
  files, a one-byte `quote` character (or `false` to disable quote parsing),
  a one-byte `comment` prefix (or `false` to disable comment skipping), a
  `columns` name/list projection returned in the requested order, a
  `rename_columns` positional name list, a `dtypes` table that overrides
  inferred dtypes by column name (`bool`, `i32`, `i64`, `u32`, `u64`, `f32`,
  `f64`, `str`), `null_values` as a literal marker string or list of markers
  applied to every column, or a table mapping column names to one marker each,
  a `skip_rows`/`n_rows` window over the rows before and after the header,
  `skip_rows_after_header` to drop data rows after the header before `n_rows`,
  a non-negative `infer_schema_length` that limits dtype inference (`0` reads
  every column as a string), `decimal_comma = true` for comma-decimal fields,
  `try_parse_dates = true` for ISO date/datetime inference,
  `encoding = "utf8-lossy"` for invalid UTF-8 input,
  `truncate_ragged_lines = true` to truncate rows wider than the header,
  `ignore_errors = true` to keep parsable rows when a value cannot be parsed,
  `low_memory = true` for Polars' lower-memory reader path,
  `rechunk = true` to consolidate the returned frame, and
  `raise_if_empty = false` to read an empty file as an empty frame
- CSV writer options: a one-byte `delimiter`, `header = false` to omit the
  header row, a literal `null_value` placeholder for null fields, a
  `line_terminator` of `"\n"` or `"\r\n"`, a `quote_style` of
  `"necessary"`, `"always"`, `"non_numeric"`, or `"never"`, a
  non-negative `float_precision` for float columns, `include_bom = true` for a
  UTF-8 byte-order mark, and `decimal_comma = true` for comma-decimal floats
- Parquet reader options: a `columns` name/list projection, a
  `skip_rows`/`n_rows` window that keeps the file schema for empty results,
  `low_memory = true` for Polars' lower-memory reader path, and
  `rechunk = true` to consolidate the result into single-chunk columns
- Parquet footer inspection: `parquet_metadata`, `parquet_num_rows`,
  `parquet_num_row_groups`, `parquet_created_by`,
  `parquet_key_value_metadata`, `parquet_column_names`, `parquet_num_columns`,
  `parquet_num_physical_columns`, `parquet_physical_column_names`,
  `parquet_physical_column_type`,
  `parquet_physical_column_max_definition_level`,
  `parquet_physical_column_max_repetition_level`,
  `parquet_row_groups`, `parquet_row_group_num_rows`,
  `parquet_row_group_bytes`, `parquet_row_group_num_columns`,
  `parquet_row_group_compressed_bytes`,
  `parquet_row_group_byte_range_start`,
  `parquet_row_group_byte_range_end`,
  `parquet_row_group_has_sorting_columns`, `parquet_column_chunks`,
  `parquet_column_chunk_num_values`,
  `parquet_column_chunk_compressed_bytes`,
  `parquet_column_chunk_uncompressed_bytes`, `parquet_column_chunk_offset`,
  `parquet_column_chunk_has_index_page`,
  `parquet_column_chunk_index_offset`,
  `parquet_column_chunk_dictionary_offset`,
  `parquet_column_chunk_has_dictionary_page`,
  `parquet_column_chunk_bloom_filter_offset`,
  `parquet_column_chunk_compression`,
  `parquet_column_chunk_has_bloom_filter`,
  `parquet_column_chunk_bloom_filter_length`,
  `parquet_column_chunk_offset_index_offset`,
  `parquet_column_chunk_column_index_offset`,
  `parquet_column_chunk_has_offset_index`,
  `parquet_column_chunk_offset_index_length`,
  `parquet_column_chunk_column_index_length`,
  `parquet_column_chunk_byte_range_start`,
  `parquet_column_chunk_byte_range_end`,
  `parquet_column_chunk_statistics`,
  `parquet_column_chunk_has_statistics`,
  `parquet_column_chunk_null_count`,
  `parquet_column_chunk_distinct_count`, and
  `parquet_column_chunk_has_min_max`
- Parquet writer options: a `compression` codec (`zstd`, `snappy`, `gzip`,
  `brotli`, `lz4`, `uncompressed`), a codec-specific `compression_level`,
  `statistics = false` to skip column statistics, positive
  `row_group_size`/`data_page_size` chunk controls, file-level `metadata`,
  and `parallel = false` to disable parallel column serialization
- JSON reader options: `format = "array"` (default; alias `"json"`) or
  `"lines"`/`"ndjson"`, a `columns` name/list projection, a non-negative
  `infer_schema_length` for JSON Lines (`0` scans the whole stream), and
  `ignore_errors = true` to turn unparsable JSON Lines values into nulls; JSON
  writers support the same array/lines formats, with `pretty = true` for an
  indented array
- schema, shape, head/tail/slice, ordered columns, `with_row_index`, column
  lookup (`has_column`, `column_dtype`, `column_index`,
  `is_numeric_column`, `is_temporal_column`), selection/drop by dtype
  (`select_numeric`, `select_strings`, `select_booleans`, `select_temporal`,
  `drop_by_dtype`, `drop_constant_columns`, `drop_all_null_columns`,
  `drop_columns_with_nulls`, `drop_duplicate_columns`,
  `drop_columns_by_prefix`, `select_columns_by_prefix`,
  `select_columns_by_suffix`, `select_columns_by_pattern`,
  `drop_columns_by_suffix`, `drop_columns_by_pattern`), column renaming
  (`uppercase_columns`, `lowercase_columns`, `replace_column_prefix`,
  `replace_column_suffix`, `trim_column_names`), layout helpers (`reorder`,
  `move_column`, `swap_columns`,
  `prefix_columns`, `suffix_columns`), and positional column helpers
  (`head_columns`, `tail_columns`, `slice_columns`, `take_columns`,
  `drop_columns`), and null/constancy/duplicate profiling (`has_nulls`,
  `is_constant`, `null_fraction`, `non_null_fraction`,
  `duplicate_row_count`, `has_blank`, `has_empty_string`, `has_whitespace`,
  `has_duplicates`, `has_constant_columns`, `has_positive`, `has_negative`,
  `has_zero`, `has_even`, `has_odd`, `has_integer_string`,
  `has_decimal_string`, `has_hex_string`, `has_uuid`, `has_email`,
  `has_ipv4`, `has_url`, `has_date_string`, `has_time_string`,
  `has_datetime_string`)
- SQL queries against the DataFrame registered as `df`
- helpers for select, filter, sort (including null placement), sortedness
  checks, scalar `count`/`sum`/`sum_positive`/`sum_negative`/`sum_abs`/
  `sum_even`/`sum_odd`/`sum_above`/`sum_below`/`sum_between`/`count_above`/
  `count_below`/`count_between`/`mean`/`mean_positive`/`mean_negative`/
  `mean_abs`/`mean_above`/`mean_between`/`min_above`/`max_between`/
  `std_above`/`std_between`/`var_above`/`var_between`/`median_between`/
  `mean_even`/`mean_odd`/`min_positive`/`max_positive`/`min_negative`/
  `max_negative`/`min_abs`/`std`/`var`/`std_positive`/`var_positive`/
  `std_negative`/`var_negative`/`std_abs`/`min`/`max`/`median`/
  `median_positive`/`median_negative`/`median_abs`/`median_even`/`median_odd`/
  `quantile`/`percentile`/`q1`/`q3`/`n_unique`/`first`/`last`/`product`/
  `count_true`/`count_false`/`has_true`/`has_false`/`columns_with_true`/
  `columns_with_false`/`count_boolean_columns`/`count_blank`/
  `contains_space`/`contains_tab`/`contains_newline`/
  `contains_carriage_return`/`contains_punctuation`/`contains_digit`/
  `contains_letter`/`contains_uppercase`/`contains_lowercase`/
  `contains_alphanumeric`/`count_has_letter`/`count_has_alphanumeric`/
  `count_has_space`/`count_has_tab`/`count_has_punctuation`/
  `count_has_newline`/`count_has_carriage_return`/`count_has_whitespace`/
  `count_has_control`/`count_printable_ascii`/`has_letter`/
  `has_alphanumeric`/`has_punctuation`/`has_control`/
  `has_printable_ascii`/
  `count_empty_string`/
  `count_whitespace`/`count_positive`/`count_negative`/`count_non_negative`/
  `count_zero`/`count_not_blank`/`count_even`/`count_odd`/`count_contains`/
  `count_starts_with`/`count_ends_with`/`count_regex`/`has_contains`/
  `has_starts_with`/`has_ends_with`/`has_regex_match`/`has_like`/
  `count_not_contains`/`count_not_starts_with`/`count_not_ends_with`/
  `count_not_regex`/`count_not_like`/`count_eq_ignore_case`/
  `count_ne_ignore_case`/`count_contains_ignore_case`/
  `count_starts_with_ignore_case`/`count_ends_with_ignore_case`/
  `has_eq_ignore_case`/`has_ne_ignore_case`/`has_contains_ignore_case`/
  `has_starts_with_ignore_case`/`has_ends_with_ignore_case`/
  `count_not_contains_ignore_case`/
  `count_not_starts_with_ignore_case`/
  `count_not_ends_with_ignore_case`/`count_like_ignore_case`/
  `count_not_like_ignore_case`/`has_not_contains_ignore_case`/
  `has_not_starts_with_ignore_case`/`has_not_ends_with_ignore_case`/
  `has_like_ignore_case`/`has_not_like_ignore_case`/
  `count_contains_any_ignore_case`/
  `count_not_contains_any_ignore_case`/
  `count_starts_with_any_ignore_case`/
  `count_ends_with_any_ignore_case`/`count_like_any_ignore_case`/
  `count_contains_all`/`count_not_contains_all`/
  `count_contains_all_ignore_case`/`count_not_contains_all_ignore_case`/
  `has_contains_all`/`has_contains_any`/`has_not_contains_any`/
  `has_starts_with_any`/`has_ends_with_any`/`has_like_any`/
  `has_contains_any_ignore_case`/`has_not_contains_any_ignore_case`/
  `has_starts_with_any_ignore_case`/`has_ends_with_any_ignore_case`/
  `has_like_any_ignore_case`/
  `count_not_alpha`/
  `count_not_uppercase`/`count_not_lowercase`/`count_not_has_uppercase`/
  `count_not_has_digit`/`count_alpha`/
  `count_uppercase`/`count_lowercase`/`count_has_uppercase`/
  `count_has_lowercase`/`count_has_digit`/`count_integer_string`/
  `count_decimal_string`/`count_hex_string`/`count_uuid`/`count_email`/
  `count_ipv4`/`count_url`/`count_date_string`/`count_time_string`/
  `count_datetime_string`/`corr`/
  `covar`/
  `covar_pop`, plus
  `column_values`/`distinct_values`/`first_non_null`/`last_non_null`/
  `value_at`, `row_values`/`row_array`/`first_row_values`/
  `last_row_values`/`cell`, `row_number`/`row_number_desc`/
  `group_row_number`/`group_row_number_desc`/`row_number_by`/
  `percent_rank`/`group_sum_over`/`group_mean_over`/`group_min_over`/
  `group_max_over`,
  `min_max`/`range`/`midrange`/`iqr`/`five_number_summary` and
  `column_summary`/`numeric_summary`/`string_summary`/`temporal_summary`/
  `describe`,
  `any`/`all`, scalar `replace`, `filter_in`/`filter_not_in`/
  `filter_in_ignore_case`/`filter_not_in_ignore_case`,
  `filter_true`/`filter_false`/`filter_null`/`filter_not_null`/
  `filter_between`/`filter_eq`/`filter_ne`/`filter_less`/
  `filter_less_equal`/`filter_greater`/`filter_greater_equal`/
  `filter_contains`/`filter_starts_with`/`filter_ends_with`/`filter_like`/
  `filter_not_contains`/`filter_not_starts_with`/`filter_not_ends_with`/
  `filter_not_like`/`filter_eq_ignore_case`/`filter_ne_ignore_case`/
  `filter_contains_ignore_case`/`filter_starts_with_ignore_case`/
  `filter_ends_with_ignore_case`/`filter_blank`/`filter_not_blank`/
  `filter_regex`/
  `filter_alpha`/`filter_digit`/`filter_ascii`/`filter_uppercase`/
  `filter_lowercase`/`filter_not_alpha`/`filter_not_digit`/
  `filter_not_ascii`/`filter_not_uppercase`/`filter_not_lowercase`/
  `filter_not_alnum`/`filter_not_snake_case`/`filter_not_kebab_case`/
  `filter_not_camel_case`/`filter_not_pascal_case`/
  `filter_integer_string`/`filter_decimal_string`/`filter_hex_string`/
  `filter_uuid`/`filter_email`/`filter_ipv4`/`filter_url`/
  `filter_date_string`/`filter_time_string`/`filter_datetime_string`/
  `filter_not_integer_string`/`filter_not_decimal_string`/
  `filter_not_hex_string`/`filter_not_uuid`/`filter_not_email`/
  `filter_not_ipv4`/`filter_not_url`/`filter_not_date_string`/
  `filter_not_time_string`/`filter_not_datetime_string`/
  `filter_not_printable_ascii`/`filter_not_upper_snake_case`/
  `filter_not_upper_kebab_case`/`filter_not_title_case`/
  `filter_not_sentence_case`/`filter_bool`/
  `filter_not_true`/`filter_not_false`/`filter_true_or_null`/
  `filter_false_or_null`/
  `filter_alnum`/`filter_snake_case`/`filter_kebab_case`/
  `filter_camel_case`/`filter_pascal_case`/`filter_printable_ascii`/
  `filter_upper_snake_case`/`filter_upper_kebab_case`/`filter_title_case`/
  `filter_sentence_case`/
  `filter_contains_any`/`filter_not_contains_any`/
  `filter_contains_all`/`filter_not_contains_all`/
  `filter_starts_with_any`/`filter_not_starts_with_any`/
  `filter_ends_with_any`/`filter_not_ends_with_any`/
  `filter_like_any`/`filter_not_like_any`/
  `filter_contains_any_ignore_case`/
  `filter_not_contains_any_ignore_case`/
  `filter_starts_with_any_ignore_case`/
  `filter_ends_with_any_ignore_case`/`filter_like_any_ignore_case`/
  `filter_not_starts_with_any_ignore_case`/
  `filter_not_ends_with_any_ignore_case`/
  `filter_not_like_any_ignore_case`/`filter_contains_all_ignore_case`/
  `filter_has_space`/`filter_has_tab`/`filter_has_newline`/
  `filter_has_control`/`filter_has_punctuation`/
  `filter_not_has_space`/`filter_not_has_tab`/`filter_not_has_newline`/
  `filter_not_has_control`/`filter_not_has_punctuation`/
  `filter_contains_digit`/`filter_contains_letter`/
  `filter_contains_uppercase`/`filter_contains_lowercase`/
  `filter_contains_alphanumeric`/`filter_not_contains_digit`/
  `filter_not_contains_letter`/`filter_not_contains_uppercase`/
  `filter_not_contains_lowercase`/`filter_not_contains_alphanumeric`/
  `filter_not_contains_all_ignore_case`/
  `filter_not_regex`/`filter_positive`/`filter_negative`/`filter_zero`/
  `filter_even`/`filter_odd`/`filter_not_positive`/`filter_not_negative`/
  `filter_not_zero`/`filter_not_even`/`filter_not_odd`/`filter_eq_column`/
  `filter_ne_column`/
  `filter_less_column`/`filter_less_equal_column`/`filter_greater_column`/
  `filter_greater_equal_column`/`filter_between_columns`/
  `filter_eq_column_ignore_case`/`filter_ne_column_ignore_case`/
  `filter_less_column_ignore_case`/
  `filter_less_equal_column_ignore_case`/
  `filter_greater_column_ignore_case`,
  `contains`/`starts_with`/`ends_with`/`contains_ignore_case`/
  `not_contains_ignore_case`/`starts_with_ignore_case`/
  `not_starts_with_ignore_case`/`ends_with_ignore_case`/
  `not_ends_with_ignore_case`/`equals_ignore_case`/
  `not_equals_ignore_case`/`contains_any_ignore_case`/
  `starts_with_any_ignore_case`/`ends_with_any_ignore_case`/
  `not_contains_any_ignore_case`/`not_starts_with_any_ignore_case`/
  `not_ends_with_any_ignore_case`/`like_any_ignore_case`/
  `regex_any`/`filter_regex_any`/`filter_not_regex_any`/
  `count_regex_any`/`has_regex_any`/`regex_all`/`filter_regex_all`/
  `filter_not_regex_all`/`count_regex_all`/`has_regex_all`/
  `regex_any_ignore_case`/`filter_regex_any_ignore_case`/
  `filter_not_regex_any_ignore_case`/`count_regex_any_ignore_case`/
  `has_regex_any_ignore_case`/`regex_all_ignore_case`/
  `filter_regex_all_ignore_case`/`filter_not_regex_all_ignore_case`/
  `count_regex_all_ignore_case`/`has_regex_all_ignore_case`/
  `regex_match_ignore_case`/`not_regex_match_ignore_case`/
  `filter_regex_ignore_case`/`filter_not_regex_ignore_case`/
  `count_regex_ignore_case`/`group_count_regex_ignore_case`/
  `group_has_regex_ignore_case`/`group_count_not_regex`/
  `group_count_not_regex_ignore_case`/`group_has_not_regex`/
  `group_has_not_regex_ignore_case`/`group_count_regex_any`/
  `group_has_regex_any`/`group_count_not_regex_any`/
  `group_has_not_regex_any`/`group_count_regex_any_ignore_case`/
  `group_has_regex_any_ignore_case`/
  `group_count_not_regex_any_ignore_case`/
  `group_has_not_regex_any_ignore_case`/`group_count_regex_all`/
  `group_has_regex_all`/`group_count_not_regex_all`/
  `group_has_not_regex_all`/`group_count_regex_all_ignore_case`/
  `group_has_regex_all_ignore_case`/`count_not_regex_ignore_case`/
  `has_regex_match_ignore_case`/`has_not_regex_ignore_case`/
  `group_count_not_regex_all_ignore_case`/
  `group_has_not_regex_all_ignore_case`/`group_count_contains_any`/
  `group_has_contains_any`/`group_count_contains_all`/
  `group_has_contains_all`/`group_count_not_contains_any`/
  `group_has_not_contains_any`/`group_count_not_contains_all`/
  `group_has_not_contains_all`/`group_count_contains_any_ignore_case`/
  `group_has_contains_any_ignore_case`/
  `group_count_contains_all_ignore_case`/
  `group_has_contains_all_ignore_case`/
  `group_count_not_contains_any_ignore_case`/
  `group_has_not_contains_any_ignore_case`/
  `group_count_not_contains_all_ignore_case`/
  `group_has_not_contains_all_ignore_case`/`group_count_starts_with_any`/
  `group_has_starts_with_any`/`group_count_ends_with_any`/
  `group_has_ends_with_any`/`group_count_starts_with_any_ignore_case`/
  `group_has_starts_with_any_ignore_case`/
  `group_count_ends_with_any_ignore_case`/
  `group_has_ends_with_any_ignore_case`/`group_has_not_starts_with_any`/
  `group_count_not_starts_with_any`/
  `group_has_not_starts_with_any_ignore_case`/
  `group_count_not_ends_with_any`/`group_has_not_ends_with_any`/
  `group_count_not_ends_with_any_ignore_case`/
  `group_has_not_ends_with_any_ignore_case`/`group_count_starts_with_all`/
  `group_has_starts_with_all`/`group_count_ends_with_all`/
  `group_has_ends_with_all`/`group_count_starts_with_all_ignore_case`/
  `group_has_starts_with_all_ignore_case`/
  `group_count_ends_with_all_ignore_case`/
  `group_has_ends_with_all_ignore_case`/
  `group_count_not_starts_with_any_ignore_case`/
  `group_count_not_starts_with_all`/`group_has_not_starts_with_all`/
  `group_count_not_ends_with_all`/`group_has_not_ends_with_all`/
  `group_count_not_ends_with_all_ignore_case`/
  `group_count_not_starts_with_all_ignore_case`/
  `group_has_not_starts_with_all_ignore_case`/
  `group_has_not_ends_with_all_ignore_case`/`group_count_like_any`/
  `group_has_like_any`/`group_count_like_any_ignore_case`/
  `group_has_like_any_ignore_case`/`group_count_not_like_any`/
  `group_has_not_like_any`/`group_count_like_all`/
  `group_has_like_all`/`group_count_not_like_all`/
  `group_has_not_like_all`/`group_count_like_all_ignore_case`/
  `group_has_like_all_ignore_case`/`group_count_like`/`group_has_like`/
  `group_count_not_like_all_ignore_case`/
  `group_has_not_like_all_ignore_case`/
  `group_has_not_like_any_ignore_case`/`group_count_like_ignore_case`/
  `group_has_like_ignore_case`/`group_count_not_like`/
  `group_has_not_like`/`group_count_not_like_any_ignore_case`/
  `group_count_not_like_ignore_case`/`group_has_not_like_ignore_case`/
  `group_count_equals`/`group_has_equals`/`group_count_not_equals`/
  `group_has_not_equals`/`group_count_equals_ignore_case`/
  `group_has_equals_ignore_case`/`group_count_not_equals_ignore_case`/
  `group_has_not_equals_ignore_case`/`group_count_equals_any`/
  `group_has_equals_any`/`group_count_equals_any_ignore_case`/
  `group_has_equals_any_ignore_case`/`group_count_not_equals_any`/
  `group_has_not_equals_any`/`group_count_not_equals_any_ignore_case`/
  `group_has_not_equals_any_ignore_case`/`group_count_not_empty_string`/
  `group_has_not_empty_string`/`group_count_null`/`group_has_null`/
  `group_count_not_null`/`group_has_not_null`/
  `group_count_null_or_empty_string`/
  `group_has_null_or_empty_string`/`group_count_not_null_or_empty_string`/
  `group_has_not_null_or_empty_string`/`group_count_not_whitespace`/
  `group_has_not_whitespace`/`group_count_not_letter`/
  `group_has_not_letter`/`group_count_not_alphanumeric`/
  `group_has_not_alphanumeric`/`group_has_not_punctuation`/
  `group_count_not_punctuation`/`group_count_not_digit`/
  `group_has_not_digit`/`group_count_not_uppercase`/
  `group_has_not_uppercase`/`group_count_not_lowercase`/
  `group_has_not_lowercase`/`group_count_not_control`/
  `group_has_not_control`/`group_has_not_space`/
  `group_count_not_space`/`group_count_not_tab`/`group_has_not_tab`/
  `group_count_not_newline`/`group_has_not_newline`/
  `group_count_not_carriage_return`/`group_has_not_carriage_return`/
  `group_count_contains_ignore_case`/`group_has_contains_ignore_case`/
  `group_count_starts_with_ignore_case`/`group_has_starts_with_ignore_case`/
  `group_count_ends_with_ignore_case`/`group_has_ends_with_ignore_case`/
  `group_count_not_starts_with`/`group_has_not_starts_with`/
  `group_count_not_ends_with`/`group_has_not_ends_with`/
  `group_count_not_starts_with_ignore_case`/
  `group_has_not_starts_with_ignore_case`/
  `group_count_not_ends_with_ignore_case`/
  `group_has_not_ends_with_ignore_case`/`group_count_not_contains`/
  `group_has_not_contains`/`group_count_not_contains_ignore_case`/
  `group_has_not_contains_ignore_case`/`group_min_length`/
  `group_max_length`/`group_sum_length`/`group_avg_length`/
  `group_count_distinct_length`/`filter_length_eq`/`filter_length_gt`/
  `filter_length_lt`/`filter_length_between`/`count_length_between`/
  `filter_length_gte`/`filter_length_lte`/`count_length_eq`/
  `count_length_gt`/`count_length_lt`/`count_length_gte`/
  `count_length_lte`/`filter_length_not_eq`/
  `filter_length_not_between`/`count_length_not_between`/
  `is_length_eq`/`is_length_gt`/`is_length_lt`/`is_length_gte`/
  `is_length_lte`/`is_length_not_eq`/`is_length_between`/
  `is_length_not_between`/`has_length_eq`/`has_length_gt`/
  `has_length_lt`/`has_length_gte`/`has_length_lte`/
  `has_length_between`/`has_length_not_between`/
  `is_in`/`is_not_in`/
  `is_in_ignore_case`/`is_not_in_ignore_case`/`equals`/
  `not_equals`/`is_true`/`is_false`/`between` Boolean markers,
  `contains_any`/`not_contains_any`/`starts_with_any`/`ends_with_any`/
  `like_any`,
  `is_null`/`is_not_null`/`like`/`not_like`/`is_blank`,
  `is_positive`/`is_negative`/`is_zero`/`is_even`/`is_odd`/
  `is_not_positive`/`is_not_negative`/`is_not_zero`/`is_not_even`/
  `is_not_odd`/`is_equal`/`is_not_equal`/`is_not_below`/`is_not_above`/
  `is_not_between`/`is_below`/
  `is_at_most`/`is_above`/`is_at_least`/`is_approx`,
  `regex_match`/`not_regex_match`/`is_not_blank`/`is_empty_string`/
  `is_whitespace` markers,
  `if_else`/`if_null`/`if_zero`/`if_negative`/`if_positive`,
  `coalesce`/`concat_str`/`lower`/`upper`/`length`/`trim`/`ltrim`/`rtrim`/
  `replace_str`/`substr`/`prepend_str`/`append_str`/`surround_str`/
  `quote_str`/`parenthesize`/`square_bracket`/`brace_str`/
  `angle_bracket`/`double_quote_str`/`backtick_str`/`remove_spaces`/`remove_tabs`/
  `remove_newlines`/`remove_carriage_returns`/`remove_whitespace`/
  `remove_hyphens`/`remove_underscores`/`remove_dots`/`remove_slashes`/
  `remove_commas`/`remove_colons`/`remove_semicolons`/`remove_quotes`/
  `remove_parentheses`/`remove_pipes`/`remove_asterisks`/
  `remove_plus_signs`/`remove_exclamation_marks`/`remove_question_marks`/
  `remove_square_brackets`/`remove_curly_braces`/`remove_equals_signs`/
  `remove_at_signs`/`remove_hash_signs`/`remove_percent_signs`/
  `remove_dollar_signs`/`remove_caret_signs`/`remove_tildes`/
  `remove_ampersands`/`remove_digits`/`remove_binary_digits`/
  `remove_apostrophes`/`remove_backticks`/`remove_angle_brackets`/
  `remove_lowercase_letters`/`remove_uppercase_letters`/`remove_vowels`/
  `remove_even_digits`/`remove_odd_digits`/`remove_lowercase_vowels`/
  `remove_uppercase_vowels`/`remove_hex_letters`/
  `remove_lowercase_hex_letters`/`remove_uppercase_hex_letters`/
  `remove_octal_digits`/`remove_nonzero_digits`/`remove_nonbinary_digits`/
  `remove_lowercase_consonants`/`remove_uppercase_consonants`/
  `remove_hex_digits`/`remove_lowercase_hex_digits`/
  `remove_uppercase_hex_digits`/`remove_brackets`/`remove_punctuation`/
  `remove_backslashes`/
  `before`/`after`/`before_last`/`after_last`/
  `split_count`/`split_first`/`split_second`/`split_third`/`split_last`/
  `split_penultimate`/`strip_prefix`/`strip_suffix`/
  `strip_prefix_ignore_case`/`strip_suffix_ignore_case`/`ensure_prefix`/
  `ensure_suffix`/`strip_affixes`/`ensure_prefix_ignore_case`/
  `ensure_suffix_ignore_case`/`ensure_affixes`/
  `ensure_affixes_ignore_case`/`strip_affixes_ignore_case`/
  `count_substring`/
  `is_alpha`/`is_digit`/`is_alnum`/`is_not_alpha`/`is_not_digit`/
  `is_not_alnum`/`is_not_uppercase`/`is_not_lowercase`/
  `is_not_integer_string`/`is_not_decimal_string`/`is_not_hex_string`/
  `is_not_uuid`/`is_not_email`/`is_not_ipv4`/`is_not_url`/
  `is_not_date_string`/`is_not_time_string`/`is_not_datetime_string`/
  `is_not_printable_ascii`/`is_not_upper_snake_case`/
  `is_not_upper_kebab_case`/`is_not_title_case`/`is_not_sentence_case`/
  `is_equal_ignore_case`/`is_not_equal_ignore_case`/`is_less_ignore_case`/
  `is_less_equal_ignore_case`/`is_greater_ignore_case`/
  `is_printable_ascii`/`is_snake_case`/
  `is_kebab_case`/`is_camel_case`/`is_pascal_case`/`is_upper_snake_case`/
  `is_upper_kebab_case`/`is_title_case`/`is_sentence_case`/
  `is_integer_string`/`is_decimal_string`/
  `is_hex_string`/`is_uuid`/`is_email`/`is_ipv4`/`is_url`/
  `is_date_string`/`is_time_string`/`is_datetime_string`/`is_uppercase`/
  `is_lowercase`/`has_uppercase`/`has_lowercase`/`has_digit`/
  `pad_left`/`pad_right`/`pad_left_zeros`/`pad_right_zeros`/
  `pad_left_spaces`/`pad_right_spaces`/`pad_center`/`repeat_str`/
  `reverse_str`/
  `capitalize`/`left`/`right`/`split_part`/`strpos`/`strpos_from_right`/
  `char_at`/`char_at_from_end`/`first_char`/`last_char`/`trimmed_length`/
  `abs`/`round`/
  `floor`/`ceil`/`sign`/`standardize`/`min_max_scale`/`center`/`log1p`/`exp`/
  `sqrt`/`cbrt`/`ln`/`log10`/`log2`/`log`/`pow`/`pow_base`/`root`/`exp10`/
  `sqrt_or`/`ln_or`/`log2_or`/`log_or`/`root_or`/
  `to_percent`/`to_permille`/`to_basis_points`/`from_percent`/
  `from_basis_points`/`from_permille`/`fraction_of_total`/
  `percent_of_total`/`permille_of_total`/`basis_points_of_total`/
  `cum_fraction`/`cum_percent`/`cum_permille`/`cum_basis_points`/
  `cum_remaining_fraction`/`negate`/
  `square`/`cube`/`reciprocal`/`linear`/`trunc`/
  `trunc_to`/`fract`/
  `floor_to`/`ceil_to`/`clip_min`/`clip_max`/`clip_range`/`clip_symmetric`/
  `clip_columns`/
  `sin`/`cos`/`tan`/`asin`/`acos`/
  `degrees`/`radians`/`cot`/`sec`/`atan2`/`asin_or`/`acos_or`/`cot_or`/
  `sec_or`/`atan2_or` and scalar
  `add`/`subtract`/`multiply`/`divide`/`modulo`, plus row-wise
  `add_columns`/`subtract_columns`/`multiply_columns`/`divide_columns`/
  `modulo_columns`/`divide_or`/`divide_columns_or`/`reciprocal_or`/
  `modulo_or`/`modulo_columns_or`, plus horizontal `sum_columns`/`mean_columns`/
  `min_columns`/`max_columns`/`count_columns`/`null_count_columns`/
  `any_null_columns`/`all_null_columns`/`any_non_null_columns`/
  `all_non_null_columns`/`product_columns`/
  `any_columns`/`all_columns`/`none_columns`/`nand_columns`/
  `count_true_columns`/`count_false_columns`/`count_null_columns`/
  `count_non_null_columns`/
  `first_non_null_columns` derived columns and
  `equal_columns`/`not_equal_columns`/`less_columns`/`less_equal_columns`/
  `greater_columns`/`greater_equal_columns`/
  `equal_columns_ignore_case`/`not_equal_columns_ignore_case`/
  `less_columns_ignore_case`/`less_equal_columns_ignore_case`/
  `greater_columns_ignore_case` markers and
  `and_columns`/`or_columns`/`xor_columns`/`not_column` Boolean markers,
  `year`/`month`/`day`/`hour`/`minute`/`second`/`millisecond`/
  `microsecond`/`nanosecond`/`epoch` and `quarter`/`week`/`weekday`/
  `day_of_year`/`weekday_name`/`month_name`/`weekday_short_name`/
  `month_short_name` date/time parts, `is_weekend`/`is_weekday`/
  `is_month_start`/`is_year_start`/`is_quarter_start`/`is_week_start`/
  `is_week_end`/`is_month_end`/`is_year_end`/`is_quarter_end` calendar
  markers, and
  `epoch`/`epoch_ms`/`epoch_us`/`epoch_ns`,
  `to_date`/`to_datetime`/`strftime`/`strptime` conversions,
  `to_int`/`to_float`/`to_boolean`/`to_string`/`to_uint`/`to_int8`/
  `to_int16`/`to_int32`/`to_float32`/`to_uint32` typed casts and
  `to_i8`/`to_i16`/`to_f32`/`to_u32`/`to_u64` aliases,
  `format_date`/`format_time`/`format_datetime`/`format_iso_week`/
  `format_compact`/`parse_date`/`parse_datetime`/`parse_iso_datetime`/
  `parse_compact_date`/`parse_us_date`,
  `to_i32`/`to_i64`/`to_f64`/`to_str`/`to_bool` cast copies, `top_k`/`bottom_k`,
  group-by with `group_count`/`group_sum`/`group_mean`/`group_min`/
  `group_max`/`group_median`/`group_std`/`group_var`/`group_n_unique`/
  `group_first`/`group_last`/`group_any`/`group_all`/`group_count_true`/
  `group_count_false`/`group_quantile`/`group_q1`/`group_q3`/`group_iqr`/
  `group_range`/`group_sum_positive`/`group_sum_negative`/`group_sum_abs`/
  `group_sum_even`/`group_sum_odd`/`group_mean_positive`/
  `group_mean_negative`/`group_mean_abs`/`group_mean_even`/`group_mean_odd`/
  `group_min_positive`/`group_max_positive`/`group_min_negative`/
  `group_max_negative`/`group_min_abs`/`group_median_positive`/
  `group_median_negative`/`group_median_abs`/`group_median_even`/
  `group_median_odd`/`group_std_positive`/`group_var_positive`/
  `group_std_negative`/`group_var_negative`/`group_std_abs`/
  `group_count_positive`/`group_count_negative`/`group_count_zero`/
  `group_count_even`/`group_count_odd`/`group_count_not_blank`/
  `group_count_contains`/`group_count_starts_with`/`group_count_ends_with`/
  `group_count_regex`/`group_count_integer_string`/
  `group_count_decimal_string`/`group_count_hex_string`/`group_count_uuid`/
  `group_count_email`/`group_count_ipv4`/`group_count_url`/
  `group_count_date_string`/`group_count_time_string`/
  `group_count_datetime_string`/`group_count_uppercase`/
  `group_count_lowercase`/`group_count_has_uppercase`/
  `group_count_has_lowercase`/`group_count_has_digit`/`group_has_positive`/
  `group_has_negative`/`group_has_zero`/`group_has_even`/`group_has_odd`/
  `group_has_blank`/`group_has_not_blank`/`group_has_contains`/
  `group_has_starts_with`/`group_has_ends_with`/`group_has_regex`/
  `group_has_integer_string`/`group_has_decimal_string`/
  `group_has_hex_string`/`group_has_uuid`/`group_has_email`/
  `group_has_ipv4`/`group_has_url`/`group_has_date_string`/
  `group_has_time_string`/`group_has_datetime_string`/
  `group_has_uppercase`/`group_has_lowercase`/`group_has_digit`/
  `group_has_alpha`/`group_count_empty_string`/`group_count_whitespace`/
  `group_count_alpha`/`group_count_alnum`/`group_count_snake_case`/
  `group_count_kebab_case`/`group_count_camel_case`/
  `group_count_pascal_case`/`group_count_printable_ascii`/
  `group_count_upper_snake_case`/`group_count_upper_kebab_case`/
  `group_count_title_case`/`group_count_sentence_case`/`group_has_alnum`/
  `group_has_snake_case`/`group_has_kebab_case`/`group_has_camel_case`/
  `group_has_pascal_case`/`group_has_printable_ascii`/`group_has_letter`/
  `group_has_alphanumeric`/`group_has_punctuation`/`group_has_control`/
  `group_has_space`/`group_count_has_letter`/
  `group_count_has_alphanumeric`/`group_count_has_punctuation`/
  `group_count_has_control`/`group_count_has_space`/`group_has_tab`/
  `group_has_newline`/`group_has_carriage_return`/`group_count_has_tab`/
  `group_count_has_newline`/
  `group_has_upper_snake_case`/`group_has_upper_kebab_case`/
  `group_has_title_case`/`group_has_sentence_case`/
  `group_has_empty_string`/
  `group_has_whitespace`/
  `group_min_text`/`group_max_text`/
  `group_concat`/
  `group_concat_distinct`/`group_count_blank`, `value_counts`, drop, rename,
  `prefix_columns`/`suffix_columns`/`strip_column_prefix`/
  `strip_column_suffix`/`replace_column_names`/`has_column`/`column_index`/
  `rename_column`/`move_column_to_front`/`move_column_to_back`/
  `move_column_before`/`move_column_after`/`swap_columns`/`keep_columns`/
  `reorder_columns`/`columns_with_prefix`/`columns_with_suffix`/
  `drop_columns_by_suffix`/`keep_columns_by_prefix`/`keep_columns_by_suffix`/
  `columns_with_substring`/`drop_columns_by_substring`/
  `keep_columns_by_substring`/`columns_with_regex`/`keep_columns_by_regex`/
  `columns_with_dtype`/`count_columns_with_dtype`/`has_dtype`/
  `select_columns_with_dtype`/`dtype_counts`,
  and with-columns that preserve column order
- eager inner, left, full/outer, semi, anti, and cross joins on one or more
  keys, plus row-wise `concat(other)` and column-wise `hstack(other)`
- row-oriented `to_table()`, `to_json([options])` for compact, pretty, or JSON
  Lines strings, and `to_csv([options])` for CSV text, plus
  `read_json`/`write_json`
- `reverse()` for row order, `transpose([options])` for swapping rows and
  columns, `shift(periods [, columns])` for lag/lead, `diff(periods
  [, columns])` for numeric differences and `clip(min, max [, columns])` for
  inclusive numeric bounds, `cum_sum`/`cum_min`/`cum_max`/`cum_count`/
  `cum_prod` for forward cumulative columns, `cast(mapping)` for strict column
  dtype changes, `unique([columns, options])` with subsets and
  first/last/none/any keep strategies, `explode(columns [, options])` for list
  columns, and `unnest([columns [, separator]])` for struct columns
- `estimated_size()` reports the approximate in-memory byte footprint,
  `max_chunks()` reports the largest chunk count, `rechunk()` consolidates each
  column into one chunk, and `shrink_to_fit()` releases excess capacity
- `take(indices)` selects rows by 1-based or negative position, with
  `row(index)`, `drop_row(index)`, `duplicate_row(index)`, `drop_first(n)`,
  and `drop_last(n)` for single/edge row edits; `shuffle([seed])`,
  `sample(n [, seed])`, `sample_frac(fraction [, seed])`,
  `bootstrap(n [, seed])`, and `train_test_split(ratio [, seed])` provide
  reproducible row sampling, while `split_at(index)`, `chunks(size)`, and
  `random_split(ratios [, seed])` partition rows; `is_duplicated([name])`/
  `is_unique([name])` append
  a Boolean marker column for repeated or single-occurrence full rows,
  `null_mask([name])` appends a row-level any-null marker, and
  `gather_every(n [, offset])` returns a strided row window
- `drop_nulls([columns])` with an optional column subset, `fill_null(value
  [, columns])` for scalar and column-scoped replacement,
  `fill_null_forward/backward([columns])` for direction-aware fills,
  `fill_null_mean/median/min/max/mode(columns)` for aggregate fills,
  `fill_null_first/last(columns)` for endpoint fills, and
  `fill_null_zero/empty_string/false(columns)` for typed fills,
  `fill_nan(value [, columns])`/`drop_nans([columns])` for the separate
  floating-point NaN state, `unique()`/`null_count()`/`total_null_count`/
  `has_any_nulls`/`has_no_nulls`/`columns_with_nulls`/`columns_without_nulls`/
  `count_rows_with_nulls`/`count_complete_rows`/`filter_rows_with_nulls`/
  `filter_complete_rows`/`row_null_counts`/`row_null_count`/`row_has_null`/
  `row_is_complete`/`first_null_row`/`last_null_row`/`first_complete_row`/
  `last_complete_row`/`null_row_indices`/`complete_row_indices`/
  `has_complete_rows`/`null_cell_at`/`null_columns_in_row`/
  `null_cell_indices`/`first_null_cell`/`last_null_cell`/
  `complete_cell_count`/`null_cell_fraction`/`complete_cell_fraction`/
  `null_positions_in_column`/`complete_positions_in_column`/
  `column_null_count`/`column_complete_count`/`first_null_position`/
  `last_null_position`/`first_complete_position`/`last_complete_position`/
  `is_column_complete`/`is_column_all_null`/`first_all_null_column`/
  `last_all_null_column`/`filter_rows_with_nulls_in`/
  `filter_complete_rows_in`/`count_rows_with_nulls_in`/
  `count_complete_rows_in`/`row_null_counts_in`/`row_null_count_in`/
  `row_has_null_in`/`row_is_complete_in`/`first_null_row_in`/
  `last_null_row_in`/`first_complete_row_in`/`last_complete_row_in`/
  `null_row_indices_in`/`complete_row_indices_in`/`has_complete_rows_in`,
  and row iteration helpers
- explicit `:close()` plus Lua GC finalization
- a LuaRocks source rockspec and a self-contained prefix install

Not implemented yet: LazyFrame expressions, Arrow zero-copy exchange, and
streaming/scan APIs.

## Requirements

- LuaJIT 2.1 (PUC Lua is not the target because the binding uses FFI)
- Rust 1.99+ and Cargo
- a C linker
- Linux or macOS
- LuaRocks 3.x for the source-rock install path (optional; the prefix install
  only needs LuaJIT)

Polars `0.55.2` is pinned. The build is large; on a 7 GB laptop use one Cargo
job:

```sh
CARGO_BUILD_JOBS=1 ./scripts/build.sh
```

## Build and test

```sh
./scripts/build.sh        # target/release/libpolars_lua.so
./scripts/test.sh         # reuses/rebuilds the bridge, then runs the suite
make test
./scripts/smoke.sh        # installs into a temporary prefix and loads it
make smoke
./scripts/rockspec.sh     # installs through LuaRocks and loads the rock
make rockspec
```

`scripts/ensure-bridge.sh` is shared by the test, prefix-install, and rockspec
checks. It reuses `target/release/libpolars_lua.so` when it is newer than the
Rust inputs and otherwise runs Cargo incrementally, so repeating an install
check does not restart the Polars build.

The test suite is dependency-free and covers CSV/Parquet/JSON parsing and
writing, custom CSV delimiters, quote characters, comment prefixes, headerless
files, read-time column projection, positional column renaming, dtype overrides,
literal and per-column null markers, UTF-8 lossy decoding,
skip-rows/row-limit windows, post-header row skipping, CSV/JSON schema-inference
limits, decimal-comma numbers, CSV date inference and writer quote styles,
empty-file reads, NaN fill/drop, shift/diff/clip transforms, indexed row take,
strided row windows, Parquet footer metadata, columns, row groups, and column
chunks inspection, top/bottom k, null masks, forward/backward and
aggregate/mode null fills, dtype-based selection and drops, duplicate and
unique markers, writer delimiter/header/null/line-terminator options, UTF-8
BOM, pretty JSON output, and decimal-comma output,
Parquet column projections, row windows, low-memory and rechunk reads,
compression codecs, statistics and chunk-size writer options, JSON array/JSON
Lines round-trips, lenient JSON Lines parsing, and JSON Lines string output,
CSV low-memory and rechunked reads and CSV text output, scalar counts,
statistical aggregates, spread/five-number summaries and quantiles, distinct
counts, first/last values, products, correlations and covariances, boolean
any/all, scalar replacement,
membership, conditional, scalar-order, positive/negative string, blank, regex,
column-equality/order, and column-range filtering,
string/range/null/LIKE/blank/numeric predicate markers,
coalesced, trimmed, replaced, substring, padded, repeated, reversed,
capitalized, left/right, split, substring-position, character, absolute,
rounded, floored, ceiled, signed, standardized, min-max-scaled, centered,
logged, exponentiated, rooted, logarithmic, powered, trigonometric,
scalar-arithmetic, row-wise arithmetic, and horizontal aggregate columns,
row-wise column comparisons and Boolean logic, aggregate and mode null fills,
calendar, clock, quarter, week, weekday, ordinal-day, second,
and epoch extraction, temporal casts and formatting, scalar dtype casts,
seeded
shuffle/sample/bootstrap/splits, index/chunk/random partitions, Parquet
metadata and serialization controls, row/column stacking, schema and column
lookup, column reordering/renaming/slicing/cleaning,
null/constancy/duplicate profiling, estimated size,
chunk counts, rechunking, shrinking, head, tail, slice, row indexing/editing
and window numbering,
projection, row reversal, transpose,
sortedness checks, cumulative transforms, struct unnest, strict casting, subset
distinct rows, list-column explode, filtering, sorting with null placement,
grouping and grouped aggregates, all eager join types, column operations, SQL,
JSON conversion and
pretty strings,
and error paths. The smoke test installs the module and bridge
into a prefix and verifies that `require("polars")` finds the bridge without
`POLARS_LUA_LIB`.
The rockspec check validates the release version references, installs the same
checkout through LuaRocks into the ignored `.luarocks-tree/` directory, and
requires it from there. A content stamp skips `luarocks make` while the rockspec, Lua
modules, install script, and native bridge are unchanged, so repeated checks are
incremental. Set `POLARS_LUA_ROCK_TREE=/path` to use another tree and
`POLARS_LUA_ROCK_FORCE=1` to force a reinstall. The native bridge itself is
reused whenever it is newer than the Rust sources.

## Install with LuaRocks

The repository carries the current release rockspec,
`lua-polars-0.29.0-1.rockspec`; older rockspecs stay on their GitHub releases.
LuaRocks runs
`scripts/ensure-bridge.sh`, installs the Lua modules through `$(LUADIR)`, and
places the native bridge in `$(LIBDIR)`. A release library that is newer than
the Rust sources is reused; otherwise the bridge is built incrementally. The
Lua loader also searches the directories on `package.cpath`, so no
`POLARS_LUA_LIB` is needed.

```sh
luarocks make lua-polars-0.29.0-1.rockspec --tree=/tmp/lua-polars-rock
eval "$(luarocks path --tree=/tmp/lua-polars-rock)"
luajit -e 'print(require("polars").version())'
```

For a clean checkout the first command compiles Polars; set
`CARGO_BUILD_JOBS=1` on a memory-constrained machine (the rockspec and
`scripts/build.sh` default to one job). The source URL points at the `v0.29.0`
tag, which is created as part of the release: use `luarocks make` from a
checkout before the tag exists, and
`luarocks build lua-polars-0.29.0-1.rockspec` afterwards. Both use the same
build and install commands.

## Install into a prefix

`scripts/install.sh` copies the Lua module, its JSON helper, and the native
bridge into a self-contained prefix:

```sh
./scripts/install.sh /tmp/lua-polars
LUA_PATH='/tmp/lua-polars/share/lua/5.1/?.lua;;' \
  luajit -e 'local p = require("polars"); print(p.version())'
```

The bridge is installed beside `polars.lua`, which is the first default lookup
location after `POLARS_LUA_LIB`.

## API

See [`docs/api.md`](docs/api.md). In short:

```lua
polars.version()
polars.read_csv(path)
polars.read_csv(path, {
  delimiter = ";",
  header = false,
  quote = "'",
  comment = "#",
  columns = { "name", "score" },
  rename_columns = { "person", "points" },
  dtypes = { score = "f64" },
  null_values = { "NA", "missing" },
  encoding = "utf8-lossy",
  try_parse_dates = true,
  truncate_ragged_lines = true,
  ignore_errors = true,
  skip_rows = 1,
  skip_rows_after_header = 10,
  infer_schema_length = 200,
  low_memory = true,
  rechunk = true,
  decimal_comma = true,
  n_rows = 100,
})
polars.read_csv(path, {
  null_values = { note = "NA", score = "9" },
})
polars.read_csv(path, {
  raise_if_empty = false,
})
polars.read_parquet(path)
polars.read_parquet(path, {
  columns = { "score", "name" },
  skip_rows = 10,
  n_rows = 100,
  low_memory = true,
  rechunk = true,
})
polars.parquet_metadata(path)
polars.parquet_num_rows(path)
polars.parquet_num_row_groups(path)
polars.parquet_created_by(path)
polars.parquet_key_value_metadata(path)
polars.parquet_column_names(path)
polars.parquet_num_columns(path)
polars.parquet_num_physical_columns(path)
polars.parquet_physical_column_names(path)
polars.parquet_physical_column_type(path, 1)
polars.parquet_physical_column_max_definition_level(path, 1)
polars.parquet_physical_column_max_repetition_level(path, 1)
polars.parquet_row_groups(path)
polars.parquet_row_group_num_rows(path, 1)
polars.parquet_row_group_bytes(path, 1)
polars.parquet_row_group_num_columns(path, 1)
polars.parquet_row_group_compressed_bytes(path, 1)
polars.parquet_row_group_byte_range_start(path, 1)
polars.parquet_row_group_byte_range_end(path, 1)
polars.parquet_row_group_has_sorting_columns(path, 1)
polars.parquet_column_chunks(path, 1)
polars.parquet_column_chunk_num_values(path, 1, 1)
polars.parquet_column_chunk_compressed_bytes(path, 1, 1)
polars.parquet_column_chunk_uncompressed_bytes(path, 1, 1)
polars.parquet_column_chunk_offset(path, 1, 1)
polars.parquet_column_chunk_has_index_page(path, 1, 1)
polars.parquet_column_chunk_index_offset(path, 1, 1)
polars.parquet_column_chunk_dictionary_offset(path, 1, 1)
polars.parquet_column_chunk_has_dictionary_page(path, 1, 1)
polars.parquet_column_chunk_bloom_filter_offset(path, 1, 1)
polars.parquet_column_chunk_compression(path, 1, 1)
polars.parquet_column_chunk_has_bloom_filter(path, 1, 1)
polars.parquet_column_chunk_bloom_filter_length(path, 1, 1)
polars.parquet_column_chunk_offset_index_offset(path, 1, 1)
polars.parquet_column_chunk_column_index_offset(path, 1, 1)
polars.parquet_column_chunk_has_offset_index(path, 1, 1)
polars.parquet_column_chunk_offset_index_length(path, 1, 1)
polars.parquet_column_chunk_column_index_length(path, 1, 1)
polars.parquet_column_chunk_byte_range_start(path, 1, 1)
polars.parquet_column_chunk_byte_range_end(path, 1, 1)
polars.parquet_column_chunk_statistics(path, 1, 1)
polars.parquet_column_chunk_has_statistics(path, 1, 1)
polars.parquet_column_chunk_null_count(path, 1, 1)
polars.parquet_column_chunk_distinct_count(path, 1, 1)
polars.parquet_column_chunk_has_min_max(path, 1, 1)
polars.read_json(path)
polars.read_json(path, {
  format = "lines",
  columns = { "time", "event" },
  infer_schema_length = 0,
  ignore_errors = true,
})

df:shape()                -- rows, cols
df:schema()               -- { column = "i64", ... }
df:columns()              -- ordered column names
df:has_column("score")
df:column_dtype("score")
df:column_index("score")
df:is_numeric_column("score")
df:is_temporal_column("score")
df:reorder({ "score", "name" })
df:move_column("active", 1)
df:swap_columns("name", "score")
df:prefix_columns("p_")
df:suffix_columns("_s")
df:head_columns(2)
df:tail_columns(2)
df:slice_columns(1, 2)
df:take_columns({ 1, -1 })
df:drop_columns({ 2, 3 })
df:drop_constant_columns()
df:drop_all_null_columns()
df:drop_columns_with_nulls()
df:drop_duplicate_columns()
df:drop_columns_by_prefix("tmp_")
df:select_columns_by_prefix("score_")
df:select_columns_by_suffix("_id")
df:select_columns_by_pattern("^tmp_")
df:drop_columns_by_suffix("_id")
df:drop_columns_by_pattern("^tmp_")
df:uppercase_columns()
df:lowercase_columns()
df:replace_column_prefix("tmp_", "x_")
df:replace_column_suffix("_v", "_x")
df:trim_column_names()
df:has_nulls("score")
df:has_blank("name")
df:has_empty_string("name")
df:has_whitespace("name")
df:contains_space("name")
df:contains_tab("name")
df:contains_newline("name")
df:contains_carriage_return("name")
df:contains_punctuation("name")
df:contains_digit("name")
df:contains_letter("name")
df:contains_uppercase("name")
df:contains_lowercase("name")
df:contains_alphanumeric("name")
df:count_has_letter("name")
df:count_has_alphanumeric("name")
df:count_has_space("name")
df:count_has_tab("name")
df:count_has_punctuation("name")
df:count_has_newline("name")
df:count_has_carriage_return("name")
df:count_has_whitespace("name")
df:count_has_control("name")
df:count_printable_ascii("name")
df:has_letter("name")
df:has_alphanumeric("name")
df:has_punctuation("name")
df:has_control("name")
df:has_printable_ascii("name")
df:has_duplicates()
df:has_constant_columns()
df:has_positive("score")
df:has_negative("score")
df:has_zero("score")
df:has_even("score")
df:has_odd("score")
df:has_integer_string("name")
df:has_decimal_string("name")
df:has_hex_string("name")
df:has_uuid("name")
df:has_email("name")
df:has_ipv4("name")
df:has_url("name")
df:has_date_string("name")
df:has_time_string("name")
df:has_datetime_string("name")
df:is_constant("team")
df:null_fraction("score")
df:non_null_fraction("score")
df:total_null_count()
df:has_any_nulls()
df:has_no_nulls()
df:columns_with_nulls()
df:columns_without_nulls()
df:count_rows_with_nulls()
df:count_complete_rows()
df:filter_rows_with_nulls()
df:filter_complete_rows()
df:row_null_counts()
df:row_null_count(1)
df:row_has_null(1)
df:row_is_complete(1)
df:first_null_row()
df:last_null_row()
df:first_complete_row()
df:last_complete_row()
df:null_row_indices()
df:complete_row_indices()
df:has_complete_rows()
df:null_cell_at("score", 1)
df:null_columns_in_row(1)
df:null_cell_indices()
df:first_null_cell()
df:last_null_cell()
df:complete_cell_count()
df:null_cell_fraction()
df:complete_cell_fraction()
df:null_positions_in_column("score")
df:complete_positions_in_column("score")
df:column_null_count("score")
df:column_complete_count("score")
df:first_null_position("score")
df:last_null_position("score")
df:first_complete_position("score")
df:last_complete_position("score")
df:is_column_complete("score")
df:is_column_all_null("score")
df:first_all_null_column()
df:last_all_null_column()
df:filter_rows_with_nulls_in({ "score" })
df:filter_complete_rows_in({ "score" })
df:count_rows_with_nulls_in({ "score" })
df:count_complete_rows_in({ "score" })
df:row_null_counts_in({ "score" })
df:row_null_count_in({ "score" }, 1)
df:row_has_null_in({ "score" }, 1)
df:row_is_complete_in({ "score" }, 1)
df:first_null_row_in({ "score" })
df:last_null_row_in({ "score" })
df:first_complete_row_in({ "score" })
df:last_complete_row_in({ "score" })
df:null_row_indices_in({ "score" })
df:complete_row_indices_in({ "score" })
df:has_complete_rows_in({ "score" })
df:duplicate_row_count()
df:estimated_size()       -- approximate bytes
df:max_chunks()
df:rechunk()
df:shrink_to_fit()
df:count()
df:count("score")
df:sum("score")
df:sum_positive("score")
df:sum_negative("score")
df:sum_abs("score")
df:sum_even("score")
df:sum_odd("score")
df:sum_above("score", 5)
df:sum_below("score", 5)
df:sum_between("score", 7, 10)
df:count_above("score", 5)
df:count_below("score", 5)
df:count_between("score", 7, 10)
df:mean("score")
df:mean_positive("score")
df:mean_negative("score")
df:mean_abs("score")
df:mean_above("score", 5)
df:mean_between("score", 7, 10)
df:min_above("score", 5)
df:max_between("score", 7, 10)
df:std_above("score", 5)
df:std_between("score", 7, 10)
df:var_above("score", 5)
df:var_between("score", 7, 10)
df:median_between("score", 7, 10)
df:mean_even("score")
df:mean_odd("score")
df:min_positive("score")
df:max_positive("score")
df:min_negative("score")
df:max_negative("score")
df:min_abs("score")
df:std("score")
df:std_positive("score")
df:var_positive("score")
df:std_negative("score")
df:var_negative("score")
df:std_abs("score")
df:var("score")
df:min("score")
df:max("score")
df:median("score")
df:median_positive("score")
df:median_negative("score")
df:median_abs("score")
df:median_even("score")
df:median_odd("score")
df:quantile("score", 0.5)
df:percentile("score", 0.5)
df:q1("score")
df:q3("score")
df:count_true("active")
df:count_false("active")
df:has_true("active")
df:has_false("active")
df:columns_with_true()
df:columns_with_false()
df:count_boolean_columns()
df:count_blank("name")
df:count_empty_string("name")
df:count_whitespace("name")
df:count_positive("score")
df:count_negative("score")
df:count_non_negative("score")
df:count_zero("score")
df:count_not_blank("name")
df:count_even("score")
df:count_odd("score")
df:count_contains("name", "a")
df:count_starts_with("name", "a")
df:has_contains("name", "a")
df:has_starts_with("name", "a")
df:has_ends_with("name", "a")
df:has_regex_match("name", "ba")
df:has_like("name", "a%")
df:count_not_contains("name", "zz")
df:count_not_starts_with("name", "a")
df:count_not_ends_with("name", "a")
df:count_not_regex("name", "^a")
df:count_not_like("name", "a%")
df:count_eq_ignore_case("name", "ANA")
df:count_ne_ignore_case("name", "ANA")
df:count_contains_ignore_case("name", "A")
df:count_starts_with_ignore_case("name", "A")
df:count_ends_with_ignore_case("name", "A")
df:has_eq_ignore_case("name", "ANA")
df:has_ne_ignore_case("name", "ANA")
df:has_contains_ignore_case("name", "A")
df:has_starts_with_ignore_case("name", "A")
df:has_ends_with_ignore_case("name", "A")
df:count_not_contains_ignore_case("name", "A")
df:count_not_starts_with_ignore_case("name", "A")
df:count_not_ends_with_ignore_case("name", "A")
df:count_like_ignore_case("name", "A%")
df:count_not_like_ignore_case("name", "A%")
df:has_not_contains_ignore_case("name", "A")
df:has_not_starts_with_ignore_case("name", "A")
df:has_not_ends_with_ignore_case("name", "A")
df:has_like_ignore_case("name", "A%")
df:has_not_like_ignore_case("name", "A%")
df:count_contains_any_ignore_case("name", { "A", "O" })
df:count_not_contains_any_ignore_case("name", { "A" })
df:count_starts_with_any_ignore_case("name", { "A", "B" })
df:count_ends_with_any_ignore_case("name", { "A", "O" })
df:count_like_any_ignore_case("name", { "C%", "D%" })
df:count_contains_all("name", { "a", "i" })
df:count_not_contains_all("name", { "a", "i" })
df:count_contains_all_ignore_case("name", { "A", "I" })
df:count_not_contains_all_ignore_case("name", { "A", "I" })
df:has_contains_all("name", { "a", "i" })
df:has_contains_any("name", { "an", "io" })
df:has_not_contains_any("name", { "zz" })
df:has_starts_with_any("name", { "a", "e" })
df:has_ends_with_any("name", { "a", "o" })
df:has_like_any("name", { "a%", "c%" })
df:has_contains_any_ignore_case("name", { "A", "O" })
df:has_not_contains_any_ignore_case("name", { "A" })
df:has_starts_with_any_ignore_case("name", { "A", "B" })
df:has_ends_with_any_ignore_case("name", { "A", "O" })
df:has_like_any_ignore_case("name", { "C%", "D%" })
df:count_not_alpha("name")
df:count_not_uppercase("name")
df:count_not_lowercase("name")
df:count_not_has_uppercase("name")
df:count_not_has_digit("name")
df:count_ends_with("name", "a")
df:count_regex("name", "^a")
df:count_alpha("name")
df:count_uppercase("name")
df:count_lowercase("name")
df:count_has_uppercase("name")
df:count_has_lowercase("name")
df:count_has_digit("name")
df:count_integer_string("name")
df:count_decimal_string("name")
df:count_hex_string("name")
df:count_uuid("name")
df:count_email("name")
df:count_ipv4("name")
df:count_url("name")
df:count_date_string("name")
df:count_time_string("name")
df:count_datetime_string("name")
df:column_values("name")
df:distinct_values("team")
df:first_non_null("note")
df:last_non_null("note")
df:value_at("name", 2)
df:row_values(1)
df:row_array(1)
df:first_row_values()
df:last_row_values()
df:cell(1, "name")
df:row_number("score")
df:row_number_desc("score")
df:group_row_number("team", "score")
df:group_row_number_desc("team", "score")
df:row_number_by({ "team", "score" })
df:percent_rank("score")
df:group_sum_over("team", "score")
df:group_mean_over("team", "score")
df:group_min_over("team", "score")
df:group_max_over("team", "score")
df:min_max("score")
df:range("score")
df:midrange("score")
df:iqr("score")
df:five_number_summary("score")
df:column_summary("score")
df:numeric_summary("score")
df:string_summary("name")
df:temporal_summary("day")
df:describe({ "team", "score" })
df:n_unique()
df:n_unique("team")
df:first("name")
df:last("name")
df:product("score")
df:corr("score", "score")
df:covar("score", "score")
df:covar_pop("score", "score")
df:any("active")
df:all("active")
df:replace("red", "RED", "team")
df:filter_in("team", { "red", "blue" })
df:filter_in_ignore_case("name", { "ANA", "BIA" })
df:filter_not_in_ignore_case("name", { "ANA", "BIA" })
df:filter_not_in("team", { "red" })
df:filter_true("active")
df:filter_false("active")
df:filter_null("note")
df:filter_not_null("note")
df:filter_between("score", 7, 10)
df:filter_eq("score", 10)
df:filter_ne("score", 10)
df:filter_less("score", 10)
df:filter_less_equal("score", 9)
df:filter_greater("score", 7)
df:filter_greater_equal("score", 9)
df:filter_contains("name", "n")
df:filter_starts_with("name", "a")
df:filter_ends_with("name", "o")
df:filter_like("name", "a%")
df:filter_not_contains("name", "n")
df:filter_not_starts_with("name", "a")
df:filter_not_ends_with("name", "o")
df:filter_not_like("name", "a%")
df:filter_eq_ignore_case("name", "ANA")
df:filter_ne_ignore_case("name", "ANA")
df:filter_contains_ignore_case("name", "A")
df:filter_starts_with_ignore_case("name", "A")
df:filter_ends_with_ignore_case("name", "A")
df:filter_blank("note")
df:filter_not_blank("name")
df:filter_regex("name", "^a")
df:filter_not_regex("name", "^a")
df:filter_alpha("name")
df:filter_digit("name")
df:filter_ascii("name")
df:filter_uppercase("name")
df:filter_lowercase("name")
df:filter_not_alpha("name")
df:filter_not_digit("name")
df:filter_not_ascii("name")
df:filter_not_uppercase("name")
df:filter_not_lowercase("name")
df:filter_not_alnum("name")
df:filter_not_snake_case("name")
df:filter_not_kebab_case("name")
df:filter_not_camel_case("name")
df:filter_not_pascal_case("name")
df:filter_integer_string("name")
df:filter_decimal_string("name")
df:filter_hex_string("name")
df:filter_uuid("name")
df:filter_email("name")
df:filter_ipv4("name")
df:filter_url("name")
df:filter_date_string("name")
df:filter_time_string("name")
df:filter_datetime_string("name")
df:filter_not_integer_string("name")
df:filter_not_decimal_string("name")
df:filter_not_hex_string("name")
df:filter_not_uuid("name")
df:filter_not_email("name")
df:filter_not_ipv4("name")
df:filter_not_url("name")
df:filter_not_date_string("name")
df:filter_not_time_string("name")
df:filter_not_datetime_string("name")
df:filter_not_printable_ascii("name")
df:filter_not_upper_snake_case("name")
df:filter_not_upper_kebab_case("name")
df:filter_not_title_case("name")
df:filter_not_sentence_case("name")
df:filter_bool("active", true)
df:filter_not_true("active")
df:filter_not_false("active")
df:filter_true_or_null("active")
df:filter_false_or_null("active")
df:filter_alnum("name")
df:filter_snake_case("name")
df:filter_kebab_case("name")
df:filter_camel_case("name")
df:filter_pascal_case("name")
df:filter_printable_ascii("name")
df:filter_upper_snake_case("name")
df:filter_upper_kebab_case("name")
df:filter_title_case("name")
df:filter_sentence_case("name")
df:filter_positive("score")
df:filter_negative("score")
df:filter_zero("score")
df:filter_even("score")
df:filter_odd("score")
df:filter_not_positive("score")
df:filter_not_negative("score")
df:filter_not_zero("score")
df:filter_not_even("score")
df:filter_not_odd("score")
df:filter_contains_any("name", { "an", "io" })
df:filter_not_contains_any("name", { "zz" })
df:filter_contains_all("name", { "a", "i" })
df:filter_not_contains_all("name", { "a", "i" })
df:filter_starts_with_any("name", { "a", "e" })
df:filter_not_starts_with_any("name", { "a", "b" })
df:filter_ends_with_any("name", { "a", "o" })
df:filter_not_ends_with_any("name", { "a" })
df:filter_like_any("name", { "a%", "c%" })
df:filter_not_like_any("name", { "a%", "b%" })
df:filter_contains_any_ignore_case("name", { "A", "O" })
df:filter_not_contains_any_ignore_case("name", { "A" })
df:filter_starts_with_any_ignore_case("name", { "A", "B" })
df:filter_ends_with_any_ignore_case("name", { "A", "O" })
df:filter_like_any_ignore_case("name", { "C%", "D%" })
df:filter_not_starts_with_any_ignore_case("name", { "A", "B" })
df:filter_not_ends_with_any_ignore_case("name", { "A" })
df:filter_not_like_any_ignore_case("name", { "C%", "D%" })
df:filter_contains_all_ignore_case("name", { "A", "I" })
df:filter_not_contains_all_ignore_case("name", { "A", "I" })
df:filter_has_space("name")
df:filter_has_tab("name")
df:filter_has_newline("name")
df:filter_has_control("name")
df:filter_has_punctuation("name")
df:filter_not_has_space("name")
df:filter_not_has_tab("name")
df:filter_not_has_newline("name")
df:filter_not_has_control("name")
df:filter_not_has_punctuation("name")
df:filter_contains_digit("name")
df:filter_contains_letter("name")
df:filter_contains_uppercase("name")
df:filter_contains_lowercase("name")
df:filter_contains_alphanumeric("name")
df:filter_not_contains_digit("name")
df:filter_not_contains_letter("name")
df:filter_not_contains_uppercase("name")
df:filter_not_contains_lowercase("name")
df:filter_not_contains_alphanumeric("name")
df:filter_eq_column("score", "bonus")
df:filter_ne_column("score", "bonus")
df:filter_less_column("score", "bonus")
df:filter_less_equal_column("score", "bonus")
df:filter_greater_column("score", "bonus")
df:filter_greater_equal_column("score", "bonus")
df:filter_between_columns("score", "score", "bonus")
df:filter_eq_column_ignore_case("name", "team")
df:filter_ne_column_ignore_case("name", "team")
df:filter_less_column_ignore_case("name", "team")
df:filter_less_equal_column_ignore_case("name", "team")
df:filter_greater_column_ignore_case("name", "team")
df:contains("name", "a")
df:starts_with("name", "a")
df:contains_ignore_case("name", "A")
df:not_contains_ignore_case("name", "ZZ")
df:starts_with_ignore_case("name", "A")
df:not_starts_with_ignore_case("name", "B")
df:ends_with_ignore_case("name", "A")
df:not_ends_with_ignore_case("name", "B")
df:equals_ignore_case("name", "ANA")
df:not_equals_ignore_case("name", "ANA")
df:contains_any_ignore_case("name", { "A", "O" })
df:starts_with_any_ignore_case("name", { "A", "B" })
df:ends_with_any_ignore_case("name", { "A", "O" })
df:not_contains_any_ignore_case("name", { "A" })
df:not_starts_with_any_ignore_case("name", { "Z" })
df:not_ends_with_any_ignore_case("name", { "B" })
df:like_any_ignore_case("name", { "A%" })
df:regex_any("name", { "^a", "^c" })
df:filter_regex_any("name", { "^a", "^c" })
df:filter_not_regex_any("name", { "^a" })
df:count_regex_any("name", { "^a", "^b" })
df:has_regex_any("name", { "^a" })
df:regex_all("name", { "^a", "a$" })
df:filter_regex_all("name", { "^a", "a$" })
df:filter_not_regex_all("name", { "^a", "a$" })
df:count_regex_all("name", { "^a", "a$" })
df:has_regex_all("name", { "^a", "a$" })
df:regex_any_ignore_case("name", { "^A" })
df:filter_regex_any_ignore_case("name", { "^A" })
df:filter_not_regex_any_ignore_case("name", { "^A" })
df:count_regex_any_ignore_case("name", { "^A" })
df:has_regex_any_ignore_case("name", { "^A" })
df:regex_all_ignore_case("name", { "^A", "A$" })
df:filter_regex_all_ignore_case("name", { "^A", "A$" })
df:filter_not_regex_all_ignore_case("name", { "^A", "A$" })
df:count_regex_all_ignore_case("name", { "^A", "A$" })
df:has_regex_all_ignore_case("name", { "^A", "A$" })
df:regex_match_ignore_case("name", "A")
df:not_regex_match_ignore_case("name", "Z")
df:filter_regex_ignore_case("name", "^A")
df:filter_not_regex_ignore_case("name", "^A")
df:count_regex_ignore_case("name", "^A")
df:group_count_regex_ignore_case("team", "name", "^A")
df:group_has_regex_ignore_case("team", "name", "^A")
df:group_count_not_regex("team", "name", "^A")
df:group_count_not_regex_ignore_case("team", "name", "^A")
df:group_has_not_regex("team", "name", "^A")
df:group_has_not_regex_ignore_case("team", "name", "^A")
df:group_count_regex_any("team", "name", { "^a" })
df:group_has_regex_any("team", "name", { "^a" })
df:group_count_not_regex_any("team", "name", { "^a" })
df:group_has_not_regex_any("team", "name", { "^a" })
df:group_count_regex_any_ignore_case("team", "name", { "^A" })
df:group_has_regex_any_ignore_case("team", "name", { "^A" })
df:group_count_not_regex_any_ignore_case("team", "name", { "^A" })
df:group_has_not_regex_any_ignore_case("team", "name", { "^A" })
df:group_count_regex_all("team", "name", { "^a", "a$" })
df:group_has_regex_all("team", "name", { "^a", "a$" })
df:group_count_not_regex_all("team", "name", { "^a", "a$" })
df:group_has_not_regex_all("team", "name", { "^a", "a$" })
df:group_count_regex_all_ignore_case("team", "name", { "^A", "A$" })
df:group_has_regex_all_ignore_case("team", "name", { "^A", "A$" })
df:count_not_regex_ignore_case("name", "^A")
df:has_regex_match_ignore_case("name", "^A")
df:has_not_regex_ignore_case("name", "^A")
df:group_count_not_regex_all_ignore_case("team", "name", { "^A", "A$" })
df:group_has_not_regex_all_ignore_case("team", "name", { "^A", "A$" })
df:group_count_contains_any("team", "name", { "an", "io" })
df:group_has_contains_any("team", "name", { "an", "io" })
df:group_count_contains_all("team", "name", { "a", "i" })
df:group_has_contains_all("team", "name", { "an", "a" })
df:group_count_not_contains_any("team", "name", { "an", "io" })
df:group_has_not_contains_any("team", "name", { "an", "io" })
df:group_count_not_contains_all("team", "name", { "a", "i" })
df:group_has_not_contains_all("team", "name", { "a", "i" })
df:group_count_contains_any_ignore_case("team", "name", { "AN", "IO" })
df:group_has_contains_any_ignore_case("team", "name", { "AN", "IO" })
df:group_count_contains_all_ignore_case("team", "name", { "A", "N" })
df:group_has_contains_all_ignore_case("team", "name", { "A", "N" })
df:group_count_not_contains_any_ignore_case("team", "name",
  { "AN", "IO" })
df:group_has_not_contains_any_ignore_case("team", "name", { "AN", "IO" })
df:group_count_not_contains_all_ignore_case("team", "name", { "A", "I" })
df:group_has_not_contains_all_ignore_case("team", "name", { "A", "I" })
df:group_count_starts_with_any("team", "name", { "a", "b" })
df:group_has_starts_with_any("team", "name", { "a", "b" })
df:group_count_ends_with_any("team", "name", { "a", "o" })
df:group_has_ends_with_any("team", "name", { "a", "o" })
df:group_count_starts_with_any_ignore_case("team", "name", { "A", "B" })
df:group_has_starts_with_any_ignore_case("team", "name", { "A", "B" })
df:group_count_ends_with_any_ignore_case("team", "name", { "A", "O" })
df:group_has_ends_with_any_ignore_case("team", "name", { "A", "O" })
df:group_has_not_starts_with_any("team", "name", { "a", "b" })
df:group_count_not_starts_with_any("team", "name", { "a", "b" })
df:group_has_not_starts_with_any_ignore_case("team", "name", { "A", "B" })
df:group_count_not_ends_with_any("team", "name", { "a" })
df:group_has_not_ends_with_any("team", "name", { "a" })
df:group_count_not_ends_with_any_ignore_case("team", "name", { "A" })
df:group_has_not_ends_with_any_ignore_case("team", "name", { "A" })
df:group_count_starts_with_all("team", "name", { "a", "an" })
df:group_has_starts_with_all("team", "name", { "a", "an" })
df:group_count_ends_with_all("team", "name", { "a", "na" })
df:group_has_ends_with_all("team", "name", { "a", "na" })
df:group_count_starts_with_all_ignore_case("team", "name", { "A", "AN" })
df:group_has_starts_with_all_ignore_case("team", "name", { "A", "AN" })
df:group_count_ends_with_all_ignore_case("team", "name", { "A", "NA" })
df:group_has_ends_with_all_ignore_case("team", "name", { "A", "NA" })
df:group_count_not_starts_with_any_ignore_case("team", "name", { "A", "B" })
df:group_count_not_starts_with_all("team", "name", { "a" })
df:group_has_not_starts_with_all("team", "name", { "a" })
df:group_count_not_ends_with_all("team", "name", { "a" })
df:group_has_not_ends_with_all("team", "name", { "a" })
df:group_count_not_ends_with_all_ignore_case("team", "name", { "A" })
df:group_count_not_starts_with_all_ignore_case("team", "name", { "A" })
df:group_has_not_starts_with_all_ignore_case("team", "name", { "A" })
df:group_has_not_ends_with_all_ignore_case("team", "name", { "A" })
df:group_count_like_any("team", "name", { "a%", "b%" })
df:group_has_like_any("team", "name", { "a%", "b%" })
df:group_count_like_any_ignore_case("team", "name", { "A%", "B%" })
df:group_has_like_any_ignore_case("team", "name", { "A%", "B%" })
df:group_count_not_like_any("team", "name", { "a%", "b%" })
df:group_has_not_like_any("team", "name", { "a%", "b%" })
df:group_count_like_all("team", "name", { "a%", "%a" })
df:group_has_like_all("team", "name", { "a%", "%a" })
df:group_count_not_like_all("team", "name", { "a%", "%a" })
df:group_has_not_like_all("team", "name", { "a%", "%a" })
df:group_count_like_all_ignore_case("team", "name", { "A%", "%A" })
df:group_has_like_all_ignore_case("team", "name", { "A%", "%A" })
df:group_count_like("team", "name", "a%")
df:group_has_like("team", "name", "a%")
df:group_count_not_like_all_ignore_case("team", "name", { "A%", "%A" })
df:group_has_not_like_all_ignore_case("team", "name", { "A%", "%A" })
df:group_has_not_like_any_ignore_case("team", "name", { "A%", "B%" })
df:group_count_like_ignore_case("team", "name", "A%")
df:group_has_like_ignore_case("team", "name", "A%")
df:group_count_not_like("team", "name", "a%")
df:group_has_not_like("team", "name", "a%")
df:group_count_not_like_any_ignore_case("team", "name", { "A%", "B%" })
df:group_count_not_like_ignore_case("team", "name", "A%")
df:group_has_not_like_ignore_case("team", "name", "A%")
df:group_count_equals("team", "name", "ana")
df:group_has_equals("team", "name", "ana")
df:group_count_not_equals("team", "name", "ana")
df:group_has_not_equals("team", "name", "ana")
df:group_count_equals_ignore_case("team", "name", "ANA")
df:group_has_equals_ignore_case("team", "name", "ANA")
df:group_count_not_equals_ignore_case("team", "name", "ANA")
df:group_has_not_equals_ignore_case("team", "name", "ANA")
df:group_count_equals_any("team", "name", { "ana", "bia" })
df:group_has_equals_any("team", "name", { "ana", "bia" })
df:group_count_equals_any_ignore_case("team", "name", { "ANA", "BIA" })
df:group_has_equals_any_ignore_case("team", "name", { "ANA", "BIA" })
df:group_count_not_equals_any("team", "name", { "ana" })
df:group_has_not_equals_any("team", "name", { "ana" })
df:group_count_not_equals_any_ignore_case("team", "name", { "ANA" })
df:group_has_not_equals_any_ignore_case("team", "name", { "ANA" })
df:group_count_not_empty_string("team", "name")
df:group_has_not_empty_string("team", "name")
df:group_count_null("team", "score")
df:group_has_null("team", "score")
df:group_count_not_null("team", "score")
df:group_has_not_null("team", "score")
df:group_count_null_or_empty_string("team", "name")
df:group_has_null_or_empty_string("team", "name")
df:group_count_not_null_or_empty_string("team", "name")
df:group_has_not_null_or_empty_string("team", "name")
df:group_count_not_whitespace("team", "name")
df:group_has_not_whitespace("team", "name")
df:group_count_not_letter("team", "name")
df:group_has_not_letter("team", "name")
df:group_count_not_alphanumeric("team", "name")
df:group_has_not_alphanumeric("team", "name")
df:group_has_not_punctuation("team", "name")
df:group_count_not_punctuation("team", "name")
df:group_count_not_digit("team", "name")
df:group_has_not_digit("team", "name")
df:group_count_not_uppercase("team", "name")
df:group_has_not_uppercase("team", "name")
df:group_count_not_lowercase("team", "name")
df:group_has_not_lowercase("team", "name")
df:group_count_not_control("team", "name")
df:group_has_not_control("team", "name")
df:group_has_not_space("team", "name")
df:group_count_not_space("team", "name")
df:group_count_not_tab("team", "name")
df:group_has_not_tab("team", "name")
df:group_count_not_newline("team", "name")
df:group_has_not_newline("team", "name")
df:group_count_not_carriage_return("team", "name")
df:group_has_not_carriage_return("team", "name")
df:group_count_contains_ignore_case("team", "name", "AN")
df:group_has_contains_ignore_case("team", "name", "AN")
df:group_count_starts_with_ignore_case("team", "name", "A")
df:group_has_starts_with_ignore_case("team", "name", "A")
df:group_count_ends_with_ignore_case("team", "name", "A")
df:group_has_ends_with_ignore_case("team", "name", "A")
df:group_count_not_starts_with("team", "name", "a")
df:group_has_not_starts_with("team", "name", "a")
df:group_count_not_ends_with("team", "name", "a")
df:group_has_not_ends_with("team", "name", "a")
df:group_count_not_starts_with_ignore_case("team", "name", "A")
df:group_has_not_starts_with_ignore_case("team", "name", "A")
df:group_count_not_ends_with_ignore_case("team", "name", "A")
df:group_has_not_ends_with_ignore_case("team", "name", "A")
df:group_count_not_contains("team", "name", "an")
df:group_has_not_contains("team", "name", "an")
df:group_count_not_contains_ignore_case("team", "name", "AN")
df:group_has_not_contains_ignore_case("team", "name", "AN")
df:group_min_length("team", "name")
df:group_max_length("team", "name")
df:group_sum_length("team", "name")
df:group_avg_length("team", "name")
df:group_count_distinct_length("team", "name")
df:filter_length_eq("name", 3)
df:filter_length_gt("name", 3)
df:filter_length_lt("name", 3)
df:filter_length_between("name", 3, 4)
df:count_length_between("name", 3, 4)
df:filter_length_gte("name", 3)
df:filter_length_lte("name", 3)
df:count_length_eq("name", 3)
df:count_length_gt("name", 3)
df:count_length_lt("name", 3)
df:count_length_gte("name", 3)
df:count_length_lte("name", 3)
df:filter_length_not_eq("name", 3)
df:filter_length_not_between("name", 3, 3)
df:count_length_not_between("name", 3, 3)
df:is_length_eq("name", 3)
df:is_length_gt("name", 3)
df:is_length_lt("name", 3)
df:is_length_gte("name", 3)
df:is_length_lte("name", 3)
df:is_length_not_eq("name", 3)
df:is_length_between("name", 3, 4)
df:is_length_not_between("name", 3, 3)
df:has_length_eq("name", 3)
df:has_length_gt("name", 3)
df:has_length_lt("name", 3)
df:has_length_gte("name", 3)
df:has_length_lte("name", 3)
df:has_length_between("name", 3, 4)
df:has_length_not_between("name", 3, 3)
df:ends_with("name", "a")
df:is_in("team", { "red", "blue" })
df:is_not_in("team", { "red" })
df:is_in_ignore_case("name", { "ANA", "BIA" })
df:is_not_in_ignore_case("name", { "ANA", "BIA" })
df:count_in_ignore_case("name", { "ANA", "BIA" })
df:equals("name", "ana")
df:not_equals("name", "ana")
df:is_true("active")
df:is_false("active")
df:between("score", 7, 10)
df:contains_any("name", { "an", "io" })
df:not_contains_any("name", { "zz" })
df:starts_with_any("name", { "a", "e" })
df:ends_with_any("name", { "a", "o" })
df:like_any("name", { "a%", "c%" })
df:is_null("note")
df:is_not_null("note")
df:like("name", "a%")
df:not_like("name", "a%")
df:is_blank("note")
df:is_positive("score")
df:is_negative("score")
df:is_zero("score")
df:is_even("score")
df:is_odd("score")
df:is_not_positive("score")
df:is_not_negative("score")
df:is_not_zero("score")
df:is_not_even("score")
df:is_not_odd("score")
df:is_equal("score", 10)
df:is_not_equal("score", 10)
df:is_not_below("score", 10)
df:is_not_above("score", 10)
df:is_not_between("score", 7, 10)
df:is_below("score", 10)
df:is_at_most("score", 10)
df:is_above("score", 10)
df:is_at_least("score", 10)
df:is_approx("score", 10, 1)
df:regex_match("name", "^a")
df:not_regex_match("name", "^a")
df:is_not_blank("name")
df:is_empty_string("name")
df:is_whitespace("name")
df:if_else("active", "name", "team")
df:if_null("note", "missing")
df:if_zero("score", 0)
df:if_negative("score", 0)
df:if_positive("score", 0)
df:coalesce({ "note", "name" })
df:concat_str({ "name", "team" }, "-")
df:lower("name")
df:upper("name")
df:length("name")
df:trim("name")
df:ltrim("name")
df:rtrim("name")
df:replace_str("name", "a", "A")
df:substr("name", 2, 2)
df:abs("score")
df:round("score", 1)
df:floor("score")
df:ceil("score")
df:sign("score")
df:standardize("score")
df:min_max_scale("score")
df:center("score")
df:log1p("score")
df:exp("score")
df:sqrt("score")
df:sqrt_or("score", 0)
df:ln_or("score", 0)
df:log2_or("score", 0)
df:log_or("score", 2, 0)
df:root_or("score", 2, 0)
df:cbrt("score")
df:ln("score")
df:log10("score")
df:pow("score", 2)
df:log2("score")
df:log("score", 2)
df:pow_base(2, "score")
df:root("score", 2)
df:exp10("score")
df:negate("score")
df:square("score")
df:cube("score")
df:reciprocal("score")
df:linear("score", 2, 3)
df:trunc("score")
df:trunc_to("score", 2)
df:fract("score")
df:floor_to("score", 2)
df:ceil_to("score", 2)
df:clip_min("score", 0)
df:clip_max("score", 100)
df:clip_range("score", 0, 100)
df:clip_symmetric("score", 50)
df:clip_columns("score", "min_score", "max_score")
df:sin("score")
df:cos("score")
df:tan("score")
df:asin("score")
df:acos("score")
df:degrees("score")
df:radians("score")
df:cot("score")
df:sec("score")
df:atan2("score", "bonus")
df:asin_or("score", 0)
df:acos_or("score", 0)
df:cot_or("score", 0)
df:sec_or("score", 0)
df:atan2_or("score", "bonus", 0)
df:add("score", 5)
df:subtract("score", 5)
df:multiply("score", 3)
df:divide("score", 2)
df:to_percent("score")
df:to_permille("score")
df:to_basis_points("score")
df:from_percent("score")
df:from_basis_points("score")
df:from_permille("score")
df:fraction_of_total("score")
df:percent_of_total("score")
df:permille_of_total("score")
df:basis_points_of_total("score")
df:cum_fraction("score")
df:cum_percent("score")
df:cum_permille("score")
df:cum_basis_points("score")
df:cum_remaining_fraction("score")
df:modulo("score", 4)
df:add_columns("score", "bonus")
df:subtract_columns("score", "bonus")
df:multiply_columns("score", "bonus")
df:divide_columns("score", "bonus")
df:modulo_columns("score", "bonus")
df:divide_or("score", 0, 0)
df:divide_columns_or("score", "bonus", 0)
df:reciprocal_or("score", 0)
df:modulo_or("score", 0, 0)
df:modulo_columns_or("score", "bonus", 0)
df:sum_columns({ "score", "bonus" })
df:mean_columns({ "score", "bonus" })
df:min_columns({ "score", "bonus" })
df:max_columns({ "score", "bonus" })
df:count_columns({ "score", "bonus" })
df:null_count_columns({ "score", "bonus" })
df:any_null_columns({ "score", "bonus" })
df:all_null_columns({ "score", "bonus" })
df:any_non_null_columns({ "score", "bonus" })
df:all_non_null_columns({ "score", "bonus" })
df:product_columns({ "score", "bonus" })
df:any_columns({ "active", "verified" })
df:all_columns({ "active", "verified" })
df:none_columns({ "active", "verified" })
df:nand_columns({ "active", "verified" })
df:count_true_columns({ "active", "verified" })
df:count_false_columns({ "active", "verified" })
df:count_null_columns({ "active", "verified" })
df:count_non_null_columns({ "active", "verified" })
df:first_non_null_columns({ "score", "bonus" })
df:equal_columns("score", "bonus")
df:not_equal_columns("score", "bonus")
df:less_columns("score", "bonus")
df:less_equal_columns("score", "bonus")
df:greater_columns("score", "bonus")
df:greater_equal_columns("score", "bonus")
df:equal_columns_ignore_case("name", "team")
df:not_equal_columns_ignore_case("name", "team")
df:less_columns_ignore_case("name", "team")
df:less_equal_columns_ignore_case("name", "team")
df:greater_columns_ignore_case("name", "team")
df:and_columns("active", "active")
df:or_columns("active", "active")
df:xor_columns("active", "active")
df:not_column("active")
df:pad_left("name", 5, "x")
df:pad_right("name", 5)
df:pad_left_zeros("name", 5)
df:pad_right_zeros("name", 5)
df:pad_left_spaces("name", 5)
df:pad_right_spaces("name", 5)
df:pad_center("name", 5, ".")
df:repeat_str("name", 2)
df:reverse_str("name")
df:capitalize("name")
df:left("name", 2)
df:right("name", 2)
df:strip_prefix("name", "a")
df:strip_prefix_ignore_case("name", "A")
df:strip_suffix_ignore_case("name", "A")
df:ensure_prefix("name", "pre-")
df:ensure_suffix("name", "-end")
df:strip_affixes("name", "a", "a")
df:ensure_prefix_ignore_case("name", "A-")
df:ensure_suffix_ignore_case("name", "-A")
df:ensure_affixes("name", "pre-", "-end")
df:ensure_affixes_ignore_case("name", "PRE-", "-END")
df:strip_affixes_ignore_case("name", "A", "A")
df:strip_suffix("name", "a")
df:prepend_str("name", "<")
df:append_str("name", ">")
df:surround_str("name", "[", "]")
df:quote_str("name")
df:parenthesize("name")
df:square_bracket("name")
df:brace_str("name")
df:angle_bracket("name")
df:double_quote_str("name")
df:backtick_str("name")
df:equals_signs("name")
df:pipe_str("name")
df:slash_str("name")
df:tilde_str("name")
df:asterisk_str("name")
df:second_char("name")
df:middle_char("name")
df:penultimate_char("name")
df:drop_left("name", 1)
df:drop_right("name", 1)
df:is_trimmed("name")
df:has_leading_whitespace("name")
df:has_trailing_whitespace("name")
df:count_has_leading_whitespace("name")
df:count_has_trailing_whitespace("name")
df:has_not_leading_whitespace("name")
df:has_not_trailing_whitespace("name")
df:count_not_has_leading_whitespace("name")
df:count_not_has_trailing_whitespace("name")
df:filter_is_trimmed("name")
df:filter_has_leading_whitespace("name")
df:filter_has_trailing_whitespace("name")
df:filter_not_has_leading_whitespace("name")
df:filter_not_has_trailing_whitespace("name")
df:has_edge_whitespace("name")
df:count_edge_whitespace("name")
df:has_not_edge_whitespace("name")
df:count_not_has_edge_whitespace("name")
df:filter_has_edge_whitespace("name")
df:filter_not_has_edge_whitespace("name")
df:group_count_edge_whitespace("team", "name")
df:group_has_edge_whitespace("team", "name")
df:group_count_not_edge_whitespace("team", "name")
df:group_has_not_edge_whitespace("team", "name")
df:group_has_leading_whitespace("team", "name")
df:group_has_not_leading_whitespace("team", "name")
df:group_count_has_leading_whitespace("team", "name")
df:group_count_not_has_leading_whitespace("team", "name")
df:group_has_trailing_whitespace("team", "name")
df:group_count_has_trailing_whitespace("team", "name")
df:group_has_not_trailing_whitespace("team", "name")
df:group_count_not_has_trailing_whitespace("team", "name")
df:group_count_length_eq("team", "name", 3)
df:group_has_length_eq("team", "name", 3)
df:group_count_length_gt("team", "name", 3)
df:group_count_length_lt("team", "name", 3)
df:group_has_length_gt("team", "name", 3)
df:group_has_length_lt("team", "name", 3)
df:group_count_length_between("team", "name", 3, 4)
df:group_has_length_between("team", "name", 3, 4)
df:group_count_length_gte("team", "name", 3)
df:group_count_length_lte("team", "name", 3)
df:group_has_length_gte("team", "name", 3)
df:group_has_length_lte("team", "name", 3)
df:group_count_length_not_between("team", "name", 3, 3)
df:group_has_length_not_between("team", "name", 3, 3)
df:filter_empty_string("name")
df:filter_not_empty_string("name")
df:count_not_empty_string("name")
df:has_not_empty_string("name")
df:filter_has_whitespace("name")
df:filter_not_has_whitespace("name")
df:filter_has_carriage_return("name")
df:filter_not_has_carriage_return("name")
df:filter_equals_ignore_case("name", "ANA")
df:filter_not_equals_ignore_case("name", "ANA")
df:count_equals_ignore_case("name", "ANA")
df:count_not_equals_ignore_case("name", "ANA")
df:has_equals_ignore_case("name", "ANA")
df:has_not_equals_ignore_case("name", "ANA")
df:filter_equals("name", "ana")
df:filter_not_equals("name", "ana")
df:count_equals("name", "ana")
df:count_not_equals("name", "ana")
df:has_equals("name", "ana")
df:has_not_equals("name", "zz")
df:has_not_contains("name", "zz")
df:filter_not_contains_ignore_case("name", "AN")
df:filter_not_starts_with_ignore_case("name", "A")
df:filter_not_ends_with_ignore_case("name", "A")
df:count_like("name", "a%")
df:filter_like_ignore_case("name", "A%")
df:filter_not_like_ignore_case("name", "A%")
df:has_not_like("name", "z%")
df:has_not_like_any("name", { "a%", "b%" })
df:filter_not_eq("name", "ana")
df:count_eq("name", "ana")
df:count_not_eq("name", "ana")
df:has_eq("name", "ana")
df:has_not_eq("name", "ana")
df:has_not_regex("name", "z")
df:count_not_regex_any("name", { "^a", "^b" })
df:has_not_regex_any("name", { "^a", "^b" })
df:count_not_regex_all("name", { "^a", "^b" })
df:has_not_regex_all("name", { "^a", "^b" })
df:count_not_regex_any_ignore_case("name", { "^A", "^B" })
df:has_not_regex_any_ignore_case("name", { "^A", "^B" })
df:count_not_regex_all_ignore_case("name", { "^A", "^B" })
df:has_not_regex_all_ignore_case("name", { "^A", "^B" })
df:count_not_like_any("name", { "a%", "b%" })
df:count_eq_column("name", "name")
df:has_eq_column("name", "name")
df:count_ne_column("name", "name")
df:has_ne_column("name", "name")
df:count_eq_column_ignore_case("name", "name")
df:count_ne_column_ignore_case("name", "name")
df:has_ne_column_ignore_case("name", "name")
df:count_less_column("name", "name")
df:has_less_column("name", "name")
df:count_less_equal_column("name", "name")
df:has_less_equal_column("name", "name")
df:count_greater_column("name", "name")
df:has_greater_column("name", "name")
df:count_greater_equal_column("name", "name")
df:has_greater_equal_column("name", "name")
df:filter_greater_equal_column_ignore_case("name", "name")
df:count_less_column_ignore_case("name", "name")
df:has_less_column_ignore_case("name", "name")
df:count_less_equal_column_ignore_case("name", "name")
df:has_less_equal_column_ignore_case("name", "name")
df:has_eq_column_ignore_case("name", "name")
df:count_greater_column_ignore_case("name", "name")
df:has_greater_column_ignore_case("name", "name")
df:count_greater_equal_column_ignore_case("name", "name")
df:has_greater_equal_column_ignore_case("name", "name")
df:count_between_columns("score", "score", "score")
df:has_between_columns("score", "score", "score")
df:filter_not_between_columns("score", "score", "score")
df:count_not_between_columns("score", "score", "score")
df:has_not_between_columns("score", "score", "score")
df:has_between("score", 7, 10)
df:filter_not_between("score", 7, 10)
df:count_not_between("score", 7, 10)
df:has_not_between("score", 7, 10)
df:not_between("score", 7, 10)
df:remove_spaces("name")
df:remove_tabs("name")
df:remove_newlines("name")
df:remove_carriage_returns("name")
df:remove_whitespace("name")
df:remove_hyphens("name")
df:remove_underscores("name")
df:remove_dots("name")
df:remove_slashes("name")
df:remove_backslashes("name")
df:remove_commas("name")
df:remove_colons("name")
df:remove_semicolons("name")
df:remove_quotes("name")
df:remove_parentheses("name")
df:remove_pipes("name")
df:remove_asterisks("name")
df:remove_plus_signs("name")
df:remove_exclamation_marks("name")
df:remove_question_marks("name")
df:remove_square_brackets("name")
df:remove_curly_braces("name")
df:remove_equals_signs("name")
df:remove_at_signs("name")
df:remove_hash_signs("name")
df:remove_percent_signs("name")
df:remove_dollar_signs("name")
df:remove_caret_signs("name")
df:remove_tildes("name")
df:remove_ampersands("name")
df:remove_digits("name")
df:remove_binary_digits("name")
df:remove_apostrophes("name")
df:remove_backticks("name")
df:remove_angle_brackets("name")
df:remove_lowercase_letters("name")
df:remove_uppercase_letters("name")
df:remove_vowels("name")
df:remove_even_digits("name")
df:remove_odd_digits("name")
df:remove_lowercase_vowels("name")
df:remove_uppercase_vowels("name")
df:remove_hex_letters("name")
df:remove_lowercase_hex_letters("name")
df:remove_uppercase_hex_letters("name")
df:remove_octal_digits("name")
df:remove_nonzero_digits("name")
df:remove_nonbinary_digits("name")
df:remove_lowercase_consonants("name")
df:remove_uppercase_consonants("name")
df:remove_hex_digits("name")
df:remove_lowercase_hex_digits("name")
df:remove_uppercase_hex_digits("name")
df:remove_brackets("name")
df:remove_punctuation("name")
df:before("name", "-")
df:after("name", "-")
df:before_last("name", "-")
df:after_last("name", "-")
df:split_count("name", "-")
df:split_first("name", "-")
df:split_second("name", "-")
df:split_third("name", "-")
df:split_last("name", "-")
df:split_penultimate("name", "-")
df:count_substring("name", "a")
df:is_alpha("name")
df:is_not_alpha("name")
df:is_not_digit("name")
df:is_not_alnum("name")
df:is_not_uppercase("name")
df:is_not_lowercase("name")
df:is_not_integer_string("name")
df:is_not_decimal_string("name")
df:is_not_hex_string("name")
df:is_not_uuid("name")
df:is_not_email("name")
df:is_not_ipv4("name")
df:is_not_url("name")
df:is_not_date_string("name")
df:is_not_time_string("name")
df:is_not_datetime_string("name")
df:is_not_printable_ascii("name")
df:is_not_upper_snake_case("name")
df:is_not_upper_kebab_case("name")
df:is_not_title_case("name")
df:is_not_sentence_case("name")
df:is_equal_ignore_case("name", "ANA")
df:is_not_equal_ignore_case("name", "ANA")
df:is_less_ignore_case("name", "ANA")
df:is_less_equal_ignore_case("name", "ANA")
df:is_greater_ignore_case("name", "ANA")
df:is_digit("name")
df:is_integer_string("name")
df:is_decimal_string("name")
df:is_hex_string("name")
df:is_uuid("name")
df:is_email("name")
df:is_ipv4("name")
df:is_url("name")
df:is_date_string("name")
df:is_time_string("name")
df:is_datetime_string("name")
df:is_uppercase("name")
df:is_lowercase("name")
df:has_uppercase("name")
df:has_lowercase("name")
df:has_digit("name")
df:split_part("name", "a", 2)
df:strpos("name", "a")
df:strpos_from_right("name", "a")
df:char_at("name", 2)
df:char_at_from_end("name", 1)
df:first_char("name")
df:last_char("name")
df:trimmed_length("name")
df:year("day")
df:month("day")
df:day("day")
df:hour("stamp")
df:minute("stamp")
df:second("stamp")
df:millisecond("stamp")
df:microsecond("stamp")
df:nanosecond("stamp")
df:quarter("day")
df:week("day")
df:weekday("day")
df:day_of_year("day")
df:weekday_name("day")
df:month_name("day")
df:weekday_short_name("day")
df:month_short_name("day")
df:is_weekend("day")
df:is_weekday("day")
df:is_month_start("day")
df:is_year_start("day")
df:is_quarter_start("day")
df:is_week_start("day")
df:is_week_end("day")
df:is_month_end("day")
df:is_year_end("day")
df:is_quarter_end("day")
df:epoch("stamp")
df:epoch_ms("stamp")
df:epoch_us("stamp")
df:epoch_ns("stamp")
df:to_date("stamp")
df:to_datetime("day")
df:to_int("score")
df:to_float("score")
df:to_boolean("score")
df:to_string("score")
df:to_uint("score")
df:to_int8("score")
df:to_int16("score")
df:to_int32("score")
df:to_float32("score")
df:to_uint32("score")
df:to_i8("score")
df:to_i16("score")
df:to_f32("score")
df:to_u32("score")
df:to_u64("score")
df:strftime("stamp", "%Y-%m-%d %H:%M")
df:strptime("date_text", "%Y-%m-%d")
df:format_date("day")
df:format_time("stamp")
df:format_datetime("stamp")
df:format_iso_week("day")
df:format_compact("day")
df:parse_date("date_text")
df:parse_datetime("stamp_text")
df:parse_iso_datetime("iso_text")
df:parse_compact_date("compact_text")
df:parse_us_date("us_text")
df:to_i32("score")
df:to_i64("score")
df:to_f64("score")
df:to_str("score")
df:to_bool("active")
df:is_sorted("score", false)
df:transpose({ keep_names_as = "field" })
df:unnest("meta", "_")
df:head(n)
df:tail(n)
df:slice(offset, length)
df:take({ 2, 4 })
df:take({ -1, -2 })
df:row(2)
df:drop_row(2)
df:duplicate_row(2)
df:drop_first(2)
df:drop_last(2)
df:shuffle(42)
df:sample(2, 42)
df:sample_frac(0.4, 42)
df:bootstrap(7, 42)
local train, test = df:train_test_split(0.8, 42)
df:with_row_index("row_id", 100)
df:reverse()
df:shift(1, "score")
df:diff(1, "score")
df:cum_sum("score")
df:cum_min("score")
df:cum_max("score")
df:cum_count("score")
df:cum_prod("score")
df:clip(0, 100, { "score", "bonus" })
df:cast({ score = "f64" })
df:unique("team", { keep = "last" })
df:is_duplicated()
df:is_unique("only_row")
df:null_mask("has_holes")
df:gather_every(2, 1)
df:explode("tags", { keep_nulls = false })
df:fill_null_forward("note")
df:fill_null_backward({ "note", "score" })
df:fill_null_mean({ "note", "score" })
df:fill_null_median({ "note", "score" })
df:fill_null_min({ "note", "score" })
df:fill_null_max({ "note", "score" })
df:fill_null_first({ "note", "score" })
df:fill_null_last({ "note", "score" })
df:fill_null_zero({ "score" })
df:fill_null_empty_string({ "note" })
df:fill_null_false({ "active" })
df:fill_null_mode({ "note", "team" })
df:fill_nan(0, "score")
df:drop_nans({ "score", "bonus" })
df:sql(query)
df:select("a", "b")
df:select_numeric()
df:select_strings()
df:select_booleans()
df:select_temporal()
df:drop_by_dtype("string")
df:filter('"a" > 3')
df:sort("a", true)
df:sort("a", true, { nulls_last = true })
df:top_k(5, "score")
df:bottom_k(5, "score")
df:group_by("team", { 'sum("score") AS total' })
df:group_count("team")
df:group_sum("team", "score")
df:group_mean("team", "score")
df:group_min("team", "score")
df:group_max("team", "score")
df:group_median("team", "score")
df:group_std("team", "score")
df:group_var("team", "score")
df:group_n_unique("team", "score")
df:group_first("team", "score")
df:group_last("team", "score")
df:group_any("team", "active")
df:group_all("team", "active")
df:group_count_true("team", "active")
df:group_count_false("team", "active")
df:group_quantile("team", "score", 0.5)
df:group_q1("team", "score")
df:group_q3("team", "score")
df:group_iqr("team", "score")
df:group_range("team", "score")
df:group_sum_positive("team", "score")
df:group_sum_negative("team", "score")
df:group_sum_abs("team", "score")
df:group_sum_even("team", "score")
df:group_sum_odd("team", "score")
df:group_mean_positive("team", "score")
df:group_mean_negative("team", "score")
df:group_mean_abs("team", "score")
df:group_mean_even("team", "score")
df:group_mean_odd("team", "score")
df:group_min_positive("team", "score")
df:group_max_positive("team", "score")
df:group_min_negative("team", "score")
df:group_max_negative("team", "score")
df:group_min_abs("team", "score")
df:group_median_positive("team", "score")
df:group_median_negative("team", "score")
df:group_median_abs("team", "score")
df:group_median_even("team", "score")
df:group_median_odd("team", "score")
df:group_std_positive("team", "score")
df:group_var_positive("team", "score")
df:group_std_negative("team", "score")
df:group_var_negative("team", "score")
df:group_std_abs("team", "score")
df:group_count_positive("team", "score")
df:group_count_negative("team", "score")
df:group_count_zero("team", "score")
df:group_count_even("team", "score")
df:group_count_odd("team", "score")
df:group_count_not_blank("team", "name")
df:group_count_contains("team", "name", "a")
df:group_count_starts_with("team", "name", "a")
df:group_count_ends_with("team", "name", "a")
df:group_count_regex("team", "name", "^a")
df:group_count_integer_string("team", "name")
df:group_count_decimal_string("team", "name")
df:group_count_hex_string("team", "name")
df:group_count_uuid("team", "name")
df:group_count_email("team", "name")
df:group_count_ipv4("team", "name")
df:group_count_url("team", "name")
df:group_count_date_string("team", "name")
df:group_count_time_string("team", "name")
df:group_count_datetime_string("team", "name")
df:group_count_uppercase("team", "name")
df:group_count_lowercase("team", "name")
df:group_count_has_uppercase("team", "name")
df:group_count_has_lowercase("team", "name")
df:group_count_has_digit("team", "name")
df:group_has_positive("team", "score")
df:group_has_negative("team", "score")
df:group_has_zero("team", "score")
df:group_has_even("team", "score")
df:group_has_odd("team", "score")
df:group_has_blank("team", "name")
df:group_has_not_blank("team", "name")
df:group_has_contains("team", "name", "a")
df:group_has_starts_with("team", "name", "a")
df:group_has_ends_with("team", "name", "a")
df:group_has_regex("team", "name", "^a")
df:group_has_integer_string("team", "name")
df:group_has_decimal_string("team", "name")
df:group_has_hex_string("team", "name")
df:group_has_uuid("team", "name")
df:group_has_email("team", "name")
df:group_has_ipv4("team", "name")
df:group_has_url("team", "name")
df:group_has_date_string("team", "name")
df:group_has_time_string("team", "name")
df:group_has_datetime_string("team", "name")
df:group_has_uppercase("team", "name")
df:group_has_lowercase("team", "name")
df:group_has_digit("team", "name")
df:group_has_alpha("team", "name")
df:group_count_empty_string("team", "name")
df:group_count_whitespace("team", "name")
df:group_count_alpha("team", "name")
df:group_count_alnum("team", "name")
df:group_count_snake_case("team", "name")
df:group_count_kebab_case("team", "name")
df:group_count_camel_case("team", "name")
df:group_count_pascal_case("team", "name")
df:group_count_printable_ascii("team", "name")
df:group_count_upper_snake_case("team", "name")
df:group_count_upper_kebab_case("team", "name")
df:group_count_title_case("team", "name")
df:group_count_sentence_case("team", "name")
df:group_has_alnum("team", "name")
df:group_has_snake_case("team", "name")
df:group_has_kebab_case("team", "name")
df:group_has_camel_case("team", "name")
df:group_has_pascal_case("team", "name")
df:group_has_printable_ascii("team", "name")
df:group_has_letter("team", "name")
df:group_has_alphanumeric("team", "name")
df:group_has_punctuation("team", "name")
df:group_has_control("team", "name")
df:group_has_space("team", "name")
df:group_count_has_letter("team", "name")
df:group_count_has_alphanumeric("team", "name")
df:group_count_has_punctuation("team", "name")
df:group_count_has_control("team", "name")
df:group_count_has_space("team", "name")
df:group_has_tab("team", "name")
df:group_has_newline("team", "name")
df:group_has_carriage_return("team", "name")
df:group_count_has_tab("team", "name")
df:group_count_has_newline("team", "name")
df:group_has_upper_snake_case("team", "name")
df:group_has_upper_kebab_case("team", "name")
df:group_has_title_case("team", "name")
df:group_has_sentence_case("team", "name")
df:group_has_empty_string("team", "name")
df:group_has_whitespace("team", "name")
df:group_min_text("team", "name")
df:group_max_text("team", "name")
df:group_concat("team", "name", ", ")
df:group_concat_distinct("team", "name", ", ")
df:group_count_blank("team", "name")
df:value_counts("team")
df:prefix_columns("x_")
df:suffix_columns("_x")
df:strip_column_prefix("x_")
df:strip_column_suffix("_x")
df:replace_column_names("a", "A")
df:has_column("score")
df:column_index("score")
df:rename_column("score", "points")
df:move_column_to_front("active")
df:move_column_to_back("name")
df:move_column_before("active", "team")
df:move_column_after("name", "score")
df:swap_columns("name", "score")
df:keep_columns({ "score", "name" })
df:reorder_columns({ "active", "score", "team", "name" })
df:columns_with_prefix("x_")
df:columns_with_suffix("_x")
df:drop_columns_by_suffix("_x")
df:keep_columns_by_prefix("x_")
df:keep_columns_by_suffix("_x")
df:columns_with_substring("am")
df:drop_columns_by_substring("am")
df:keep_columns_by_substring("am")
df:columns_with_regex("^s")
df:keep_columns_by_regex("^[ns]")
df:columns_with_dtype("numeric")
df:count_columns_with_dtype("numeric")
df:has_dtype("boolean")
df:select_columns_with_dtype("numeric")
df:dtype_counts()
df:join(other, { on = "id", how = "full" })
df:concat(other)
df:hstack(other)
df:drop("unused")
df:rename({ old = "new" })
df:with_columns('"score" * 2 AS double_score')
df:write_csv("out.csv")
df:write_csv("out.tsv", {
  delimiter = "\t",
  header = false,
  null_value = "NA",
})
df:write_csv("out-crlf.csv", { line_terminator = "\r\n" })
df:write_csv("quoted.csv", { quote_style = "always" })
df:write_csv("rounded.csv", { float_precision = 2 })
df:write_csv("utf8.csv", { include_bom = true })
df:write_csv("european.csv", { delimiter = ";", decimal_comma = true })
df:to_csv({ delimiter = ";", header = false })
df:write_parquet("out.parquet")
df:write_parquet("out.parquet", {
  compression = "zstd",
  compression_level = 5,
  statistics = false,
  row_group_size = 1000,
  data_page_size = 65536,
  metadata = { source = "lua-polars" },
  parallel = false,
})
df:write_json("out.json")
df:write_json("pretty.json", { pretty = true })
df:write_json("out.jsonl", { format = "lines" })
df:to_table()
df:to_json()
df:to_json({ pretty = true })
df:to_json({ format = "lines" })
df:close()
```

JSON `null` becomes the `polars.null` sentinel so it is not confused with a
missing key. Numeric values pass through Lua numbers; large 64-bit integers
may lose precision in `to_table()`.

## Architecture

```text
LuaJIT FFI  →  extern "C" bridge (Rust)  →  polars 0.55
```

- The bridge catches Rust panics before they cross the C ABI.
- The bridge is discovered through `POLARS_LUA_LIB`, beside `polars.lua`, or in
  the directories listed by `package.cpath` (the LuaRocks layout).
- Opaque handles are owned by Lua tables with explicit close/GC cleanup.
- `polars-ffi` 0.55 is available for a later Arrow C Data exchange; it is not
  used in this eager MVP.
- The binding does not depend on luatorch or numlua.

## License

BSD-3-Clause. Polars is MIT-licensed; this repository is an independent,
unofficial binding.
