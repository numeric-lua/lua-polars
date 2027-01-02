# lua-polars API — 0.29.0

## Modules

```lua
local polars = require("polars")
```

The native bridge is loaded from `POLARS_LUA_LIB`, then
`libpolars_lua.so` next to `polars.lua`, `target/release/...`,
`target/debug/...`, `build/...`, or the directories listed by
`package.cpath` (the LuaRocks layout).

## Top-level

### `polars.version() -> string`

Returns the bridge version (`"0.29.0"`).

### `polars.read_csv(path [, options]) -> DataFrame`

Reads a CSV file. UTF-8 is the default text encoding; invalid bytes fail the
read unless `encoding = "utf8-lossy"` asks Polars to substitute U+FFFD. With no
options it expects a header row and commas, as before. Type inference is
Polars' default.

`options` is an optional table:

- `delimiter`: a one-byte string, default `","`. Quote, newline, carriage
  return, and NUL bytes are rejected.
- `header`: a boolean, default `true`. With `header = false` the first row is
  data and Polars names the columns `column_1`, `column_2`, and so on.
- `skip_rows`: a non-negative integer, default `0`. Rows are skipped before the
  header is parsed, so leading metadata lines can be discarded; Polars respects
  CSV quoting and comments while skipping. The window counts CSV rows, not Lua
  indices, and must be at most `2^53 - 1`.
- `skip_rows_after_header`: a non-negative integer, default `0`. Drops that
  many data rows after the header before `n_rows` is applied, so it can skip a
  section of data without losing the header-derived schema. With
  `header = false` there is no header row, so it drops that many leading data
  rows instead. It composes with every other reader option and, like
  `skip_rows`, must be at most `2^53 - 1`.
- `n_rows`: a non-negative integer, default unlimited. Limits the number of
  data rows read after the header. `n_rows = 0` reads no data rows while
  keeping the header-derived schema; a limit larger than the file reads the
  remaining rows. Like `skip_rows`, it must be at most `2^53 - 1`.
- `infer_schema_length`: a non-negative integer limiting how many data rows
  Polars uses to infer dtypes. The default is Polars' 100-row window. `0`
  reads every column as `str` instead of inferring numeric, Boolean, or date
  types; a positive value narrows or widens the window. The whole requested
  row window is still read after inference, and explicit `dtypes` overrides
  still win. It composes with every other reader option and must be at most
  `2^53 - 1`.
- `raise_if_empty`: a boolean, default `true`. Polars treats a file with no
  header and no records as empty and raises. Set it to `false` to read such a
  file as an empty frame instead; the result has no columns because no header
  was available. A header-only file is not empty and keeps its header-derived
  schema in either mode. It composes with every other reader option. Non-boolean
  values are errors, and malformed or ragged files still fail the read.
- `decimal_comma`: a boolean, default `false`. When true, a comma is parsed as
  the decimal separator for numeric columns, which is useful with a semicolon
  or tab `delimiter`. It does not change the field delimiter; the delimiter
  still has to be one byte and differ from the quote and comment bytes.
  Non-boolean values are errors.
- `quote`: a one-byte string used to quote fields, default `"`. Set it to
  `false` or `""` to disable quote parsing. NUL, newline, and carriage-return
  bytes are rejected.
- `comment`: a one-byte line prefix, default disabled. Lines whose first byte
  matches are ignored, including comment lines before the header. Set it to
  `false` or `""` to disable comment skipping.
- `columns`: a column name or a list of names to read. The resulting frame
  keeps the requested order and contains only those columns. Unknown,
  duplicate, and empty names are errors.
- `rename_columns`: a non-empty, contiguous list of replacement names. Names
  are applied positionally to the columns of the frame that would otherwise be
  returned, so they compose with `columns`, `dtypes`, `null_values`, and the row
  window. Supplying fewer names renames only that prefix; supplying more names
  than the frame has columns, duplicate results, empty names, lists with holes,
  and non-string entries are errors. `dtypes` still names the file's original
  columns because it is applied before the rename.
- `encoding`: `"utf8"` (default) or `"utf8-lossy"`, matched
  case-insensitively. Strict UTF-8 raises on invalid bytes; lossy mode replaces
  each invalid byte sequence with `U+FFFD` (`"\239\191\189"` in Lua strings).
  Other values are errors.
- `try_parse_dates`: a boolean, default `false`. When true, Polars infers ISO
  date and datetime columns instead of leaving them as strings; without it an
  ISO-looking column still has dtype `str`. The option composes with projection,
  dtype overrides, null markers, renames, the row window, and the encoding.
  Non-boolean values are errors.
- `truncate_ragged_lines`: a boolean, default `false`. When true, rows with
  more fields than the header are truncated to the header width instead of
  failing the read. It composes with projection, dtype overrides, null markers,
  renames, the row window, encoding, and date inference.
- `ignore_errors`: a boolean, default `false`. When true, values Polars cannot
  parse for the inferred or overridden dtype become null and the remaining
  rows are kept instead of failing the whole read. The affected rows may have
  nulls in only the failed column; use a matching dtype override and
  `null_values` policy to make the recovery explicit. Both lenient options are
  rejected when non-boolean.
- `low_memory`: a boolean, default `false`. `true` selects Polars' lower-memory
  CSV reader path, trading read speed for a smaller peak footprint. It composes
  with projection, dtype overrides, inference, and the row window without
  changing the schema or values.
- `rechunk`: a boolean, default `false`. `true` consolidates the returned frame
  into single-chunk columns after reading. It composes with projection,
  inference, `low_memory`, and the row window without changing the schema or
  values.
- `dtypes`: a table mapping column names to dtype names, applied by name at
  read time instead of relying on inference. Supported dtypes are `bool` /
  `boolean`, `i32`, `i64`, `u32`, `u64`, `f32`, `f64`, and `str` / `string` /
  `utf8`; matching is case-insensitive and the `int32`, `uint32`, and
  `float32` long forms are accepted. The table must not be empty, and every key
  must be a read column: an override outside `columns` or absent from the file
  is an error. Parsing failures (for example `name = "i64"` on text) are
  reported by Polars.
- `null_values`: null markers, either a literal marker string or a non-empty
  list of markers applied to every column, or a table mapping column names to
  one marker each. Per-column markers are read as null only in their own
  column, while empty fields remain null in every column. Markers are compared
  after surrounding CSV quotes are removed, so a quoted `"NA"` field uses
  `null_values = "NA"`, not the quotes themselves. Empty strings, empty lists,
  non-string entries, lists with holes, duplicate list markers, mixed list and
  column keys, empty column names, and non-string or empty per-column markers
  are errors. A per-column marker outside `columns` is rejected before the
  read, and a marker column absent from the file is reported by Polars.
  Per-column markers name the file's original columns because they are applied
  before `rename_columns`.

`quote` and `comment` must differ from each other and from `delimiter`.

```lua
local semicolons = polars.read_csv("data.csv", { delimiter = ";" })
local headerless = polars.read_csv("data.tsv", {
  delimiter = "\t",
  header = false,
})
local quoted = polars.read_csv("notes.csv", {
  quote = "'",
  comment = "#",
})
local projected = polars.read_csv("data.csv", {
  columns = { "score", "name" },
})
local typed = polars.read_csv("data.csv", {
  columns = { "score", "name" },
  dtypes = { score = "f64" },
})
local null_markers = polars.read_csv("data.csv", {
  null_values = { "NA", "missing" },
})
local scoped_nulls = polars.read_csv("data.csv", {
  null_values = { note = "NA", score = "9" },
})
local window = polars.read_csv("export.csv", {
  skip_rows = 2,
  n_rows = 100,
})
local section = polars.read_csv("export.csv", {
  skip_rows_after_header = 10,
  n_rows = 25,
})
local european = polars.read_csv("prices.csv", {
  delimiter = ";",
  decimal_comma = true,
})
local renamed = polars.read_csv("headerless.csv", {
  header = false,
  rename_columns = { "id", "name", "score" },
})
local lossy = polars.read_csv("legacy.csv", { encoding = "utf8-lossy" })
local dated = polars.read_csv("events.csv", { try_parse_dates = true })
local ragged = polars.read_csv("export.csv", {
  truncate_ragged_lines = true,
})
local recovered = polars.read_csv("legacy.csv", {
  dtypes = { score = "i64" },
  ignore_errors = true,
})
local optional = polars.read_csv("maybe-empty.csv", {
  raise_if_empty = false,
})
local strings = polars.read_csv("wide.csv", { infer_schema_length = 0 })
```

Unknown option keys are errors so typos do not silently fall back to defaults.
Errors also cover invalid option types, invalid one-byte values, option
collisions, invalid projection names, unsupported or missing dtype overrides,
invalid or per-column null-value markers, invalid rename lists, unsupported
encodings, non-boolean lenient options, non-boolean `raise_if_empty`, invalid
post-header or pre-header row counts, invalid `infer_schema_length`,
non-boolean `decimal_comma`, a missing or unreadable path, and files that cannot
be parsed.

### `polars.read_parquet(path [, options]) -> DataFrame`

Reads a Parquet file. With no options it reads every row and column.

`options` is an optional table:

- `columns`: a column name or a non-empty list of names to read. The returned
  frame keeps the requested order and contains only those columns. Unknown,
  duplicate, and empty names are errors.
- `skip_rows`: a non-negative integer, default `0`. Drops that many leading
  data rows. Like `n_rows`, it must be at most `2^53 - 1`.
- `n_rows`: a non-negative integer, default unlimited. Limits the data rows
  read after `skip_rows`. `n_rows = 0` reads no rows while keeping the file
  schema; a window past the end returns an empty frame.
- `low_memory`: a boolean, default `false`. `true` selects Polars' lower-memory
  Parquet reader path, trading read speed for a smaller peak footprint. The
  returned schema and values are unchanged.
- `rechunk`: a boolean, default `false`. `true` consolidates the result into a
  single chunk per column. It composes with `low_memory`, projection, and the
  row window without changing the schema or values.

```lua
polars.read_parquet("data.parquet")
polars.read_parquet("data.parquet", {
  columns = { "score", "name" },
  skip_rows = 10,
  n_rows = 100,
  low_memory = true,
  rechunk = true,
})
```

Unknown option keys and invalid types are errors, as are a missing or
unreadable path, unknown projection names, and files that cannot be parsed.

### `polars.parquet_metadata(path) -> table`

Reads the Parquet footer without materializing the data. The returned table has
`version`, `num_rows`, `num_row_groups`, `created_by` (string or
`polars.null`), and `key_value_metadata` (a table; values may be
`polars.null`).

```lua
local meta = polars.parquet_metadata("data.parquet")
print(meta.num_rows, meta.created_by)
```

### `polars.parquet_num_rows(path) -> integer`

Returns the row count recorded in the Parquet footer.

```lua
local rows = polars.parquet_num_rows("data.parquet")
```

### `polars.parquet_num_row_groups(path) -> integer`

Returns the number of row groups in the footer.

```lua
local groups = polars.parquet_num_row_groups("data.parquet")
```

### `polars.parquet_created_by(path) -> string|nil`

Returns the writer description recorded in the footer, or `nil` when absent.

```lua
local writer = polars.parquet_created_by("data.parquet")
```

### `polars.parquet_key_value_metadata(path) -> table`

Returns the file-level key/value metadata table. An absent metadata section
returns an empty table.

```lua
local metadata = polars.parquet_key_value_metadata("data.parquet")
```

A non-string or empty path, a missing or unreadable file, and a file that is not
valid Parquet are errors.

### `polars.parquet_column_names(path) -> table`

Returns top-level column names in footer order.

```lua
local names = polars.parquet_column_names("data.parquet")
```

### `polars.parquet_num_columns(path) -> integer`

Returns the number of top-level columns.

```lua
local count = polars.parquet_num_columns("data.parquet")
```

### `polars.parquet_num_physical_columns(path) -> integer`

Returns the number of physical leaf columns, including nested paths.

```lua
local count = polars.parquet_num_physical_columns("data.parquet")
```

### `polars.parquet_physical_column_names(path) -> table`

Returns physical leaf column paths in schema order.

```lua
local names = polars.parquet_physical_column_names("data.parquet")
```

### `polars.parquet_physical_column_type(path, index) -> string`

Returns the lowercase physical type of a 1-based leaf column.

```lua
local kind = polars.parquet_physical_column_type("data.parquet", 1)
```

### `polars.parquet_physical_column_max_definition_level(path, index) -> integer`

Returns the maximum definition level of a 1-based leaf column.

```lua
local level =
  polars.parquet_physical_column_max_definition_level("data.parquet", 1)
```

### `polars.parquet_physical_column_max_repetition_level(path, index) -> integer`

Returns the maximum repetition level of a 1-based leaf column.

```lua
local level =
  polars.parquet_physical_column_max_repetition_level("data.parquet", 1)
```

Invalid 1-based indexes, invalid paths, missing files, and non-Parquet files are
errors.

### `polars.parquet_row_groups(path) -> table`

Returns one table per row group with `num_rows`, `total_byte_size` (uncompressed
bytes), and `num_columns`.

```lua
local groups = polars.parquet_row_groups("data.parquet")
for i, group in ipairs(groups) do
  print(i, group.num_rows, group.total_byte_size)
end
```

### `polars.parquet_row_group_num_rows(path, index) -> integer`

Returns the row count of a 1-based row group.

```lua
local rows = polars.parquet_row_group_num_rows("data.parquet", 1)
```

### `polars.parquet_row_group_bytes(path, index) -> integer`

Returns the uncompressed byte size of a 1-based row group.

```lua
local bytes = polars.parquet_row_group_bytes("data.parquet", 1)
```

Invalid or out-of-range 1-based row-group indexes, invalid paths, missing
files, and non-Parquet files are errors.

### `polars.parquet_row_group_num_columns(path, index) -> integer`

Returns the column count of a 1-based row group.

```lua
local columns = polars.parquet_row_group_num_columns("data.parquet", 1)
```

### `polars.parquet_row_group_compressed_bytes(path, index) -> integer`

Returns the compressed byte size of a 1-based row group.

```lua
local bytes = polars.parquet_row_group_compressed_bytes("data.parquet", 1)
```

### `polars.parquet_row_group_byte_range_start(path, index) -> integer`

Returns the first file offset of a 1-based row group.

```lua
local start = polars.parquet_row_group_byte_range_start("data.parquet", 1)
```

### `polars.parquet_row_group_byte_range_end(path, index) -> integer`

Returns the exclusive end file offset of a 1-based row group.

```lua
local finish = polars.parquet_row_group_byte_range_end("data.parquet", 1)
```

### `polars.parquet_row_group_has_sorting_columns(path, index) -> boolean`

Reports whether a 1-based row group records sorting columns.

```lua
local sorted = polars.parquet_row_group_has_sorting_columns("data.parquet", 1)
```

Invalid or out-of-range 1-based row-group indexes, invalid paths, missing
files, and non-Parquet files are errors.

### `polars.parquet_column_chunks(path, row_group) -> table`

Returns one table per column chunk in a 1-based row group, with `num_values`,
`total_compressed_size`, `total_uncompressed_size`, and `data_page_offset`.

```lua
local chunks = polars.parquet_column_chunks("data.parquet", 1)
```

### `polars.parquet_column_chunk_num_values(path, row_group, column) -> integer`

Returns the value count of a 1-based column chunk.

```lua
local values = polars.parquet_column_chunk_num_values("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_compressed_bytes(path, row_group, column) -> integer`

Returns the compressed byte size of a 1-based column chunk.

```lua
local bytes = polars.parquet_column_chunk_compressed_bytes("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_uncompressed_bytes(path, row_group, column) -> integer`

Returns the uncompressed byte size of a 1-based column chunk.

```lua
local bytes =
  polars.parquet_column_chunk_uncompressed_bytes("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_offset(path, row_group, column) -> integer`

Returns the data page offset of a 1-based column chunk.

```lua
local offset = polars.parquet_column_chunk_offset("data.parquet", 1, 1)
```

Invalid 1-based row-group or column indexes, invalid paths, missing files, and
non-Parquet files are errors.

### `polars.parquet_column_chunk_has_index_page(path, row_group, column) -> boolean`

Reports whether a 1-based column chunk has an index page.

```lua
local present = polars.parquet_column_chunk_has_index_page("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_index_offset(path, row_group, column) -> integer|nil`

Returns the index page offset, or `polars.null` when absent.

```lua
local offset = polars.parquet_column_chunk_index_offset("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_dictionary_offset(path, row_group, column) -> integer|nil`

Returns the dictionary page offset, or `polars.null` when absent.

```lua
local offset =
  polars.parquet_column_chunk_dictionary_offset("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_has_dictionary_page(path, row_group, column) -> boolean`

Reports whether a 1-based column chunk has a dictionary page.

```lua
local present =
  polars.parquet_column_chunk_has_dictionary_page("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_bloom_filter_offset(path, row_group, column) -> integer|nil`

Returns the bloom filter offset, or `polars.null` when absent.

```lua
local offset =
  polars.parquet_column_chunk_bloom_filter_offset("data.parquet", 1, 1)
```

Invalid 1-based row-group or column indexes, invalid paths, missing files, and
non-Parquet files are errors.

### `polars.parquet_column_chunk_compression(path, row_group, column) -> string`

Returns the compression codec name of a 1-based column chunk, lowercased.

```lua
local codec = polars.parquet_column_chunk_compression("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_has_bloom_filter(path, row_group, column) -> boolean`

Reports whether a 1-based column chunk has a bloom filter offset or length.

```lua
local present =
  polars.parquet_column_chunk_has_bloom_filter("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_bloom_filter_length(path, row_group, column) -> integer|nil`

Returns the bloom filter length, or `polars.null` when absent.

```lua
local length =
  polars.parquet_column_chunk_bloom_filter_length("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_offset_index_offset(path, row_group, column) -> integer|nil`

Returns the offset-index offset, or `polars.null` when absent.

```lua
local offset =
  polars.parquet_column_chunk_offset_index_offset("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_column_index_offset(path, row_group, column) -> integer|nil`

Returns the column-index offset, or `polars.null` when absent.

```lua
local offset =
  polars.parquet_column_chunk_column_index_offset("data.parquet", 1, 1)
```

Invalid 1-based row-group or column indexes, invalid paths, missing files, and
non-Parquet files are errors.

### `polars.parquet_column_chunk_has_offset_index(path, row_group, column) -> boolean`

Reports whether a 1-based column chunk has an offset-index offset or length.

```lua
local present =
  polars.parquet_column_chunk_has_offset_index("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_offset_index_length(path, row_group, column) -> integer|nil`

Returns the offset-index length, or `polars.null` when absent.

```lua
local length =
  polars.parquet_column_chunk_offset_index_length("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_column_index_length(path, row_group, column) -> integer|nil`

Returns the column-index length, or `polars.null` when absent.

```lua
local length =
  polars.parquet_column_chunk_column_index_length("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_byte_range_start(path, row_group, column) -> integer`

Returns the first file offset of a 1-based column chunk.

```lua
local start =
  polars.parquet_column_chunk_byte_range_start("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_byte_range_end(path, row_group, column) -> integer`

Returns the exclusive end file offset of a 1-based column chunk.

```lua
local finish =
  polars.parquet_column_chunk_byte_range_end("data.parquet", 1, 1)
```

Invalid 1-based row-group or column indexes, invalid paths, missing files, and
non-Parquet files are errors.

### `polars.parquet_column_chunk_statistics(path, row_group, column) -> table`

Returns a statistics summary table with `has_statistics`, `null_count`,
`distinct_count`, `has_min_max`, and `min_max_exact`. Unavailable numeric
fields are `polars.null`.

```lua
local statistics = polars.parquet_column_chunk_statistics("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_has_statistics(path, row_group, column) -> boolean`

Reports whether a 1-based column chunk has footer statistics.

```lua
local present = polars.parquet_column_chunk_has_statistics("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_null_count(path, row_group, column) -> integer|nil`

Returns the statistics null count, or `polars.null` when absent.

```lua
local nulls = polars.parquet_column_chunk_null_count("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_distinct_count(path, row_group, column) -> integer|nil`

Returns the statistics distinct count, or `polars.null` when absent.

```lua
local distinct = polars.parquet_column_chunk_distinct_count("data.parquet", 1, 1)
```

### `polars.parquet_column_chunk_has_min_max(path, row_group, column) -> boolean`

Reports whether a 1-based column chunk records min/max bounds.

```lua
local bounded = polars.parquet_column_chunk_has_min_max("data.parquet", 1, 1)
```

Invalid 1-based row-group or column indexes, invalid paths, missing files, and
non-Parquet files are errors.

### `polars.read_json(path [, options]) -> DataFrame`

Reads a JSON file whose top level is either a single array of row objects or
JSON Lines (one object per line). Columns and dtypes are inferred by Polars;
JSON `null` becomes `polars.null` in `to_table()`. With no options it expects a
single JSON array.

`options` is an optional table:

- `format`: `"array"` (default; aliases `"json"`) or `"lines"` (aliases
  `"ndjson"`, `"jsonl"`, `"json-lines"`, and `"jsonlines"`), matched
  case-insensitively. Other values are errors.
- `columns`: a column name or a non-empty list of names to read. The returned
  frame keeps the requested order and contains only those columns. Unknown,
  duplicate, and empty names are errors.
- `infer_schema_length`: a non-negative integer controlling JSON Lines schema
  inference. The default keeps Polars' 100-record window; `0` scans the whole
  stream, and a positive value limits inference to that many records. JSON
  arrays are read as a whole by Polars, so the option is accepted but has no
  effect there. It must be at most `2^53 - 1`.
- `ignore_errors`: a boolean, default `false`. For JSON Lines, `true` turns
  values that cannot be parsed under the inferred or narrowed schema into nulls
  and keeps the remaining records. It composes with `infer_schema_length` and
  projection. Polars does not support it for JSON arrays, so that combination
  is an error.

```lua
local rows = polars.read_json("rows.json")
local events = polars.read_json("events.jsonl", {
  format = "lines",
  columns = { "time", "event" },
  infer_schema_length = 0,
  ignore_errors = true,
})
```

Unknown option keys and invalid types are errors, as are a missing or
unreadable path, malformed JSON, unknown projection names, invalid
`infer_schema_length`, non-boolean `ignore_errors`, `ignore_errors` on an
array, and files whose top level is not a supported array or object stream.

### `polars.null`

Sentinel used by `to_table()` for JSON `null`. It stringifies as `null`.

## DataFrame

All methods require an open handle. Calling a method after `:close()` raises
an error.

### `df:shape() -> rows, cols`

### `df:estimated_size() -> bytes`

Returns Polars' approximate in-memory size for the frame in bytes. The value
excludes allocator overhead beyond the column buffers and is `0` for an empty
frame. Calling it on a closed frame is an error.

```lua
local bytes = df:estimated_size()
```

### `df:max_chunks() -> integer`

Returns the largest chunk count across the frame's columns. A fresh or
rechunked frame typically reports `1`.

```lua
local chunks = df:max_chunks()
```

### `df:rechunk() -> DataFrame`

Returns a new frame with a single chunk per column. The schema, values, and row
order are unchanged, and the input frame stays open. Calling it on a closed
frame is an error.

```lua
local compact = df:rechunk()
```

### `df:shrink_to_fit() -> DataFrame`

Returns a copy with excess allocation capacity released. Schema, values, and
row order are unchanged, and the input frame stays open.

```lua
local compact = df:shrink_to_fit()
```

### `df:schema() -> table`

Maps column names to Polars dtype names, e.g. `{ score = "i64" }`. The order
of keys in the returned Lua table is not significant.

### `df:columns() -> table`

Returns the column names as an array in frame order.

```lua
for _, name in ipairs(df:columns()) do
  print(name)
end
```

### `df:has_column(name) -> boolean`

Reports whether `name` exists. Unknown names return `false`.

```lua
local present = df:has_column("score")
```

### `df:column_dtype(name) -> string`

Returns the Polars dtype of an existing column.

```lua
local dtype = df:column_dtype("score")
```

### `df:column_index(name) -> integer`

Returns the 1-based position of an existing column.

```lua
local position = df:column_index("score")
```

### `df:is_numeric_column(name) -> boolean`

Reports whether an existing column has a numeric dtype (`i*`, `u*`, `f*`).

```lua
local numeric = df:is_numeric_column("score")
```

### `df:is_temporal_column(name) -> boolean`

Reports whether an existing column has a `date` or `datetime` dtype.

```lua
local temporal = df:is_temporal_column("day")
```

Empty or non-string names and closed frames are errors. `column_dtype`,
`column_index`, `is_numeric_column`, and `is_temporal_column` also reject
unknown columns.

### `df:head(n) -> DataFrame`

Returns a new frame with at most `n` rows. Negative or non-integer values are
rejected.

### `df:tail(n) -> DataFrame`

Returns a new frame with at most the last `n` rows. `n` defaults to `5`, `0`
returns an empty frame with the same schema, and a count larger than the frame
returns every row. Negative, fractional, non-numeric, and above-`2^53 - 1`
counts are rejected.

```lua
local latest = df:tail(10)
```

### `df:slice(offset, length) -> DataFrame`

Returns `length` rows starting at `offset`. A negative offset counts from the
end, so `df:slice(-2, 2)` returns the last two rows; an offset outside the frame
returns an empty frame with the same schema. `length` must be a non-negative
integer. Both arguments must be integers and at most `2^53 - 1` in magnitude.

```lua
local page = df:slice(20, 10)
local last_two = df:slice(-2, 2)
```

### `df:take(indices) -> DataFrame`

Returns rows at the requested positions. `indices` is a non-empty contiguous
list of integers; positive values are 1-based and negative values count from
the end (`-1` is the last row). Order and duplicates are preserved, and the
result keeps the input schema. Every resolved position must be inside the
frame.

```lua
local picked = df:take({ 2, 4 })
local last_two = df:take({ -1, -2 })
local repeated = df:take({ 5, 1, 5 })
```

An empty, non-contiguous, or non-list argument, zero, fractional, non-numeric,
out-of-range, or above-`2^53 - 1` positions, and closed frames are errors.

### `df:row(index) -> DataFrame`

Returns a one-row frame at a 1-based or negative position.

```lua
local second = df:row(2)
local last = df:row(-1)
```

### `df:drop_row(index) -> DataFrame`

Returns a new frame without the row at a 1-based or negative position. Dropping
the only row returns an empty frame.

```lua
local without_second = df:drop_row(2)
```

### `df:duplicate_row(index) -> DataFrame`

Returns a new frame with the selected row duplicated immediately after its
position.

```lua
local repeated = df:duplicate_row(1)
```

### `df:drop_first(n) -> DataFrame`

Drops the first non-negative integer `n` rows. Counts at or above the row count
return an empty frame.

```lua
local tail = df:drop_first(2)
```

### `df:drop_last(n) -> DataFrame`

Drops the last non-negative integer `n` rows. Counts at or above the row count
return an empty frame.

```lua
local head = df:drop_last(2)
```

Zero, fractional, or out-of-range row positions, negative or fractional drop
counts, and closed frames are errors.

### `df:shuffle([seed]) -> DataFrame`

Returns a new frame with every row in shuffled order. `seed` is an optional
non-negative integer; the same seed produces the same order. Omitting it uses
the current time. The input frame is unchanged.

```lua
local shuffled = df:shuffle(42)
```

### `df:sample(n [, seed]) -> DataFrame`

Returns `n` distinct rows sampled without replacement. `n` must be an integer
from `0` through the frame height. The result keeps the input schema.

```lua
local picked = df:sample(2, 42)
```

### `df:sample_frac(fraction [, seed]) -> DataFrame`

Samples `floor(row_count * fraction)` rows without replacement. `fraction`
must be a finite number between `0` and `1`.

```lua
local subset = df:sample_frac(0.4, 42)
```

### `df:bootstrap(n [, seed]) -> DataFrame`

Returns `n` rows sampled with replacement. `n` must be a non-negative integer;
a positive `n` requires a non-empty input frame.

```lua
local resampled = df:bootstrap(7, 42)
```

### `df:train_test_split(ratio [, seed]) -> DataFrame, DataFrame`

Shuffles the rows and returns two new frames. The training frame receives
`floor(row_count * ratio)` rows and the test frame receives the remainder.
`ratio` must be finite and between `0` and `1`; either result may be empty.

```lua
local train, test = df:train_test_split(0.8, 42)
```

Sampling seeds must be non-negative integers no greater than `2^53 - 1`.
Invalid counts, fractions, ratios, or seeds, sampling a positive count from an
empty frame, and closed frames are errors. Seeded sampling is reproducible but
is not a cryptographic random source.

### `df:split_at(index) -> DataFrame, DataFrame`

Returns the rows before the 0-based `index` and the rows from `index` onward.
`index` must be an integer from `0` through the row count; either result may be
empty. Row order and schema are preserved.

```lua
local before, after = df:split_at(2)
```

### `df:chunks(size) -> table`

Returns a list of consecutive frames with at most `size` rows each. `size` must
be a positive integer. The final chunk may be shorter; an empty frame returns
an empty list.

```lua
local parts = df:chunks(1000)
for _, part in ipairs(parts) do
  process(part)
  part:close()
end
```

### `df:random_split(ratios [, seed]) -> table`

Shuffles rows and partitions them according to a non-empty contiguous list of
non-negative fractions that sum to `1`. The result is a list of frames; zero
ratios may produce empty frames. Cumulative boundaries use `floor`, and the
final frame receives the remaining rows.

```lua
local parts = df:random_split({ 0.8, 0.2 }, 42)
local train, test = parts[1], parts[2]
```

Invalid indexes, chunk sizes, ratio lists, non-finite or out-of-range ratios,
ratios not summing to one, invalid seeds, and closed frames are errors.

### `df:with_row_index([name, offset]) -> DataFrame`

Returns a new frame with a row-index column prepended. `name` defaults to
`"index"` and must be a non-empty string that does not collide with an existing
column. `offset` is a non-negative integer, default `0`, added to the first row
index; indexes then increase by one per row. Offset values above `2^53 - 1`
are rejected.

```lua
local indexed = df:with_row_index("row_id", 100)
```

### `df:reverse() -> DataFrame`

Returns a new frame with the row order reversed. Column names, order, dtypes,
and nulls are preserved; the input frame is unchanged. An empty frame stays
empty. Calling it on a closed frame is an error.

```lua
local newest_first = df:reverse()
```

### `df:transpose([options]) -> DataFrame`

Transposes the frame so columns become rows and rows become columns. Polars
finds a common supertype across all values, so mixed dtypes are cast to that
type. Output columns are named `column_0`, `column_1`, and so on unless
`options.keep_names_as` supplies a non-empty column name for the original
column names. Empty frames cannot be transposed; the input frame is unchanged.

```lua
local swapped = df:transpose()
local named = df:transpose({ keep_names_as = "field" })
```

Unknown option keys, a non-table options argument, empty `keep_names_as`,
empty frames, and closed frames are errors.

### `df:shift(periods [, columns]) -> DataFrame`

Shifts column values by `periods` rows, keeping the column names, order, and
dtypes. Positive periods move values toward later rows and insert nulls at the
start; negative periods move values toward earlier rows and insert nulls at the
end; `0` returns an unchanged copy. With no `columns` every column shifts. A
single column name or a non-empty contiguous list limits the shift to those
columns and leaves the others untouched. The input frame is unchanged.

```lua
local lagged = df:shift(1)
local lead_score = df:shift(-1, "score")
local paired = df:shift(2, { "score", "bonus" })
```

Non-integer, non-numeric, or above-`2^53 - 1` periods, malformed, duplicate,
empty, or unknown column subsets, and closed frames are errors.

### `df:diff(periods [, columns]) -> DataFrame`

Computes each numeric value minus the value `periods` rows before it. The first
`periods` rows are null because no earlier value exists. With no `columns`
every primitive numeric column participates; a single name or a non-empty
contiguous list restricts the operation and must name numeric columns.
Unsigned inputs widen to `i64` through Polars' diff implementation, while nulls
stay null. Column order and the input frame are preserved.

```lua
local changes = df:diff(1, "score")
local wider = df:diff(2)
```

Zero, negative, fractional, non-numeric, or above-`2^53 - 1` periods,
malformed, duplicate, empty, unknown, or non-numeric column subsets, and closed
frames are errors.

### `df:cum_sum([columns]) -> DataFrame`

Computes a forward running sum over every primitive numeric column or a
validated numeric subset. Nulls remain null and a later value resumes the
running total. Column order, the input frame, and non-selected columns are
preserved.

```lua
local total = df:cum_sum("score")
local all_numeric = df:cum_sum()
```

### `df:cum_min([columns]) -> DataFrame`

Computes a forward running minimum with the same all-numeric default and
validated numeric subset rules as `cum_sum`.

```lua
local floor = df:cum_min("score")
```

### `df:cum_max([columns]) -> DataFrame`

Computes a forward running maximum with the same all-numeric default and
validated numeric subset rules as `cum_sum`.

```lua
local ceiling = df:cum_max("score")
```

### `df:cum_count([columns]) -> DataFrame`

Computes a forward running count of non-null values. The result is `u32`;
nulls do not advance the count. It uses the same all-numeric default and
validated numeric subset rules as the other cumulative operations.

```lua
local seen = df:cum_count("score")
```

### `df:cum_prod([columns]) -> DataFrame`

Computes a forward running product with the same all-numeric default and
validated numeric subset rules as the other cumulative operations.

```lua
local product = df:cum_prod("score")
```

Malformed, duplicate, empty, unknown, or non-numeric column subsets and closed
frames are errors for all five cumulative operations.

### `df:clip(min, max [, columns]) -> DataFrame`

Clamps numeric values to the inclusive `[min, max]` range. `min` and `max`
must be finite numbers with `min <= max`; a non-integral bound on an integer
column is an error instead of being silently truncated. With no `columns` every
primitive numeric column is clipped and string, Boolean, and other non-numeric
columns are left unchanged. A single name or a non-empty contiguous list
restricts the operation and must name only numeric columns. Nulls are
preserved, column order is preserved, and the input frame is unchanged.

```lua
local bounded = df:clip(0, 100)
local scored = df:clip(0, 10, "score")
local paired = df:clip(-1, 1, { "score", "bonus" })
```

NaN or infinite bounds, `min > max`, a fractional bound on an integer column,
unknown or non-numeric columns in an explicit subset, malformed or duplicate
subsets, and closed frames are errors.

### `df:clip_min(column, minimum [, name]) -> DataFrame`

Appends a numeric column with values raised to the finite `minimum`, named
`name` (default `"clip_min"`).

```lua
local bounded = df:clip_min("score", 0)
```

### `df:clip_max(column, maximum [, name]) -> DataFrame`

Appends a numeric column with values lowered to the finite `maximum`, named
`name` (default `"clip_max"`).

```lua
local bounded = df:clip_max("score", 100)
```

### `df:clip_range(column, minimum, maximum [, name]) -> DataFrame`

Appends a numeric column clipped to the inclusive finite range, named `name`
(default `"clip_range"`). `minimum` must not exceed `maximum`.

```lua
local bounded = df:clip_range("score", 0, 100)
```

### `df:clip_symmetric(column, limit [, name]) -> DataFrame`

Appends a numeric column clipped to `[-limit, limit]`, named `name` (default
`"clip_symmetric"`). `limit` must be finite and non-negative.

```lua
local bounded = df:clip_symmetric("score", 50)
```

### `df:clip_columns(column, lower, upper [, name]) -> DataFrame`

Appends a numeric column clipped between two numeric columns, named `name`
(default `"clip_columns"`). Rows where `lower > upper` are not pre-validated;
the case expression follows column order.

```lua
local bounded = df:clip_columns("score", "min_score", "max_score")
```

Non-numeric or unknown columns, infinite bounds, inverted scalar ranges,
negative symmetric limits, and closed frames are errors.

### `df:cast(mapping) -> DataFrame`

Casts one or more columns to new dtypes. `mapping` is a non-empty table of
`column = dtype` pairs. Supported dtype names are `bool`/`boolean`, `i32`/
`int32`, `i64`/`int64`, `u32`/`uint32`, `u64`/`uint64`, `f32`/`float32`,
`f64`/`float64`, and `str`/`string`/`utf8`, matched case-insensitively.
Casting is strict: a value that cannot be converted fails the whole operation
instead of becoming null. The result keeps the original column order and the
input frame is unchanged.

```lua
local typed = df:cast({ score = "f64", active = "str" })
```

An empty mapping, non-table input, empty or non-string column/dtype names,
unsupported dtypes, unknown columns, unparsable values, and closed frames are
errors.

### `df:unique([columns, options]) -> DataFrame`

Returns distinct rows. With no column argument every column participates,
preserving the earlier `unique()` result. `columns` may be a single name or a
non-empty contiguous list to compare only those columns; unknown, duplicate,
empty, and malformed names are errors.

`options` is an optional table:

- `keep`: `"first"` (default), `"last"`, `"none"`, or `"any"`, matched
  case-insensitively. `first` and `last` keep that occurrence, `none` drops
  every row whose key repeats, and `any` allows Polars to choose.
- `maintain_order`: a boolean, default `true`. Keeps the first-seen row order
  for a stable result; `false` permits the faster unstable distinct.

```lua
local all_unique = df:unique()
local one_per_id = df:unique("id")
local last_per_id = df:unique("id", { keep = "last" })
local only_unrepeated = df:unique("id", { keep = "none" })
```

Unknown option keys, non-string or unsupported `keep` values, non-boolean
`maintain_order`, malformed column lists, and closed frames are errors.

### `df:explode(columns [, options]) -> DataFrame`

Flattens one or more list columns into long form, repeating the other columns
for each element. `columns` is a single name or a non-empty contiguous list,
and every named column must have a list dtype; a non-list column is an error.

`options` is an optional table:

- `keep_nulls`: a boolean, default `true`. Keeps one null row for a null list.
- `empty_as_null`: a boolean, default `true`. Keeps one null row for an empty
  list instead of dropping it.

```lua
local tagged = df:explode("tags")
local compact = df:explode("tags", {
  keep_nulls = false,
  empty_as_null = false,
})
```

Unknown option keys, non-boolean flags, empty or malformed column lists,
non-list columns, unknown columns, and closed frames are errors.

### `df:unnest([columns [, separator]]) -> DataFrame`

Expands one or more `Struct` columns into their field columns. With no
`columns` every struct column is expanded; an explicit name or contiguous list
must name struct columns. `separator` is an optional prefix: when set, each
output field is named `column{separator}field`. The input frame is unchanged
and the result keeps the non-struct columns in frame order.

```lua
local expanded = df:unnest("meta")
local prefixed = df:unnest({ "meta" }, "_")
```

Malformed, duplicate, empty, or unknown column subsets, non-struct columns, a
non-string separator, a frame with no struct columns, and closed frames are
errors.

### `df:drop_nulls([columns]) -> DataFrame`

Drops rows that contain a null in any selected column. With no argument every
column participates, preserving the earlier behavior. `columns` may be a single
column name or a non-empty contiguous list of names; unknown, empty, duplicate,
and malformed names are errors, and the result keeps the original schema and
column order.

```lua
local complete = df:drop_nulls()               -- any null
local scored = df:drop_nulls("score")          -- only null scores
local keyed = df:drop_nulls({ "id", "name" })  -- either key null
```

### `df:fill_null(value [, columns]) -> DataFrame`

Replaces nulls with a scalar, optionally only in the named columns. `value` may
be a finite number, a string, or a boolean; `nil` and the strings `"zero"` and
`"one"` keep the earlier strategy aliases for `0` and `1`. The value is
formatted as a SQL literal, so string content is escaped and `"O'Reilly"`
round-trips. `columns` is a single name or a non-empty contiguous list; when
omitted every column is filled, and when a subset is given the non-selected
columns keep their nulls.

```lua
local labeled = df:fill_null("unknown", "note")
local scored = df:fill_null(0, { "score", "bonus" })
local flagged = df:fill_null(false, "active")
```

Non-finite numbers, NUL in a fill string, tables/functions, and malformed,
unknown, or duplicate column subsets are errors. Type conflicts between the
fill value and a column are reported by Polars.

### `df:fill_null_forward([columns]) -> DataFrame`

Replaces each null with the previous non-null value in the same column. Leading
nulls stay null because no previous value exists. With no argument every column
is filled; a single name or a non-empty contiguous list restricts the fill and
leaves unselected columns untouched. The input frame is unchanged and column
order is preserved.

```lua
local ordered = df:fill_null_forward()
local note = df:fill_null_forward("note")
local paired = df:fill_null_forward({ "note", "score" })
```

### `df:fill_null_backward([columns]) -> DataFrame`

Replaces each null with the next non-null value in the same column. Trailing
nulls stay null because no following value exists. It uses the same optional
all-column default and validated subsets as `fill_null_forward`.

```lua
local ordered = df:fill_null_backward()
local note = df:fill_null_backward("note")
```

Malformed, duplicate, empty, or unknown column subsets and closed frames are
errors for both directions.

### `df:fill_null_mean(columns) -> DataFrame`

Replaces nulls in the selected numeric columns with each column's mean. The
column list is required and may be one name or a non-empty contiguous list.
Other columns are untouched; an all-null column stays null.

```lua
local filled = df:fill_null_mean({ "score", "bonus" })
```

### `df:fill_null_median(columns) -> DataFrame`

Replaces nulls in the selected numeric columns with each column's median.

```lua
local filled = df:fill_null_median("score")
```

### `df:fill_null_min(columns) -> DataFrame`

Replaces nulls in the selected numeric columns with each column's minimum.

```lua
local filled = df:fill_null_min({ "score", "bonus" })
```

### `df:fill_null_max(columns) -> DataFrame`

Replaces nulls in the selected numeric columns with each column's maximum.

```lua
local filled = df:fill_null_max({ "score", "bonus" })
```

### `df:fill_null_first(columns) -> DataFrame`

Replaces nulls in selected columns with each column's first non-null value.

```lua
local filled = df:fill_null_first({ "name", "score" })
```

### `df:fill_null_last(columns) -> DataFrame`

Replaces nulls in selected columns with each column's last non-null value.

```lua
local filled = df:fill_null_last({ "name", "score" })
```

### `df:fill_null_zero(columns) -> DataFrame`

Replaces nulls in selected numeric columns with zero.

```lua
local filled = df:fill_null_zero({ "score", "bonus" })
```

### `df:fill_null_empty_string(columns) -> DataFrame`

Replaces nulls in selected string columns with `""`.

```lua
local filled = df:fill_null_empty_string({ "name" })
```

### `df:fill_null_false(columns) -> DataFrame`

Replaces nulls in selected boolean columns with `false`.

```lua
local filled = df:fill_null_false({ "active" })
```

### `df:fill_null_mode(columns) -> DataFrame`

Replaces nulls in the selected numeric, string, or boolean columns with each
column's most frequent non-null value. Ties follow the deterministic
`value_counts` order (count descending, then key ascending). An all-null column
stays null; other columns are untouched.

```lua
local filled = df:fill_null_mode({ "team", "active" })
```

The aggregate fills require explicit columns and may widen integer columns when
the mean or median is fractional. Missing, malformed, unknown, or non-numeric
aggregate columns, unsupported mode dtypes, and closed frames are errors.

### `df:fill_nan(value [, columns]) -> DataFrame`

Replaces floating-point NaN values with a finite scalar. NaN is a separate
missing-value state from null: `fill_nan` leaves null values untouched, unlike
`fill_null`. With no column argument every `Float32`/`Float64` column is
targeted. `columns` is a single name or a non-empty contiguous list; each named
column must exist, and non-float columns in the subset are left unchanged
because they cannot contain NaN. The input frame is unchanged and column order
is preserved.

```lua
local cleaned = df:fill_nan(0)
local scored = df:fill_nan(2.5, "score")
```

`value` must be a finite number; strings, booleans, tables, NaN, and positive or
negative infinity are errors. Unknown, duplicate, empty, or non-contiguous
column subsets and closed frames are also errors.

### `df:drop_nans([columns]) -> DataFrame`

Drops rows that contain a NaN in any targeted float column. Nulls are kept
because they are a distinct missing-value state. With no argument every
`Float32`/`Float64` column participates. `columns` is a single name or a
non-empty contiguous list; every named column must exist, and non-float columns
in the subset are ignored because they cannot contain NaN. The result keeps the
original schema and column order, and the input frame is unchanged.

```lua
local finite = df:drop_nans()
local scored = df:drop_nans("score")
local paired = df:drop_nans({ "score", "bonus" })
```

Unknown, duplicate, empty, or non-contiguous column subsets and closed frames
are errors.

### `df:gather_every(n [, offset]) -> DataFrame`

Returns every `n`th row starting at the zero-based `offset`, which defaults to
`0`. The result keeps the column names, order, and dtypes of the input; an
offset at or past the frame height returns an empty frame with the same schema.
`n` must be a positive integer, and `offset` must be a non-negative integer.

```lua
local every_other = df:gather_every(2)
local odd_rows = df:gather_every(2, 1)
```

Zero, negative, fractional, non-numeric, or above-`2^53 - 1` counts and
offsets, and closed frames are errors.

### `df:null_mask([name]) -> DataFrame`

Returns a new frame with a Boolean row mask appended after the existing
columns. The mask is `true` when any column in that row is null. `name`
defaults to `"has_nulls"` and must be a non-empty string that does not collide
with an existing column. A zero-column frame has no values to test and is an
error; the input frame is unchanged.

```lua
local flagged = df:null_mask()
local custom = df:null_mask("has_holes")
```

Empty, non-string, or colliding names, zero-column frames, and closed frames
are errors.

### `df:is_duplicated([name]) -> DataFrame`

Returns a new frame with a Boolean marker column appended after the existing
columns. The marker is `true` for every row whose complete row value occurs
more than once; full-row values are compared, including nulls. `name` defaults
to `"duplicated"` and must be a non-empty string that does not collide with an
existing column. The input frame is unchanged.

```lua
local flagged = df:is_duplicated()
local custom = df:is_duplicated("repeat")
```

### `df:is_unique([name]) -> DataFrame`

The inverse of `is_duplicated`: appends a Boolean column that is `true` for rows
whose complete row value occurs exactly once. `name` defaults to `"unique"` and
follows the same non-empty, non-colliding rules. The input frame is unchanged.

```lua
local singles = df:is_unique()
local named = df:is_unique("only_row")
```

Empty, non-string, or colliding marker names and closed frames are errors.

### `df:sql(query) -> DataFrame`

Runs a Polars SQL query with the current frame registered as table `df`. The
result is collected eagerly.

### `df:select(...) -> DataFrame`

Accepts column names as varargs or a table. Builds a quoted `SELECT`; returns a
new frame.

```lua
df:select("name", "score")
df:select({ "name", "score" })
```

### `df:select_numeric() -> DataFrame`

Returns a new frame with only numeric columns (`i*`, `u*`, `f*`), preserving
their relative order. The input frame is unchanged.

```lua
local numeric = df:select_numeric()
```

### `df:select_strings() -> DataFrame`

Returns a new frame with only `str` columns.

```lua
local strings = df:select_strings()
```

### `df:select_booleans() -> DataFrame`

Returns a new frame with only `bool` columns.

```lua
local booleans = df:select_booleans()
```

### `df:select_temporal() -> DataFrame`

Returns a new frame with only `date` and `datetime` columns.

```lua
local temporal = df:select_temporal()
```

### `df:drop_by_dtype(kind) -> DataFrame`

Returns a new frame without columns matching `kind`. `kind` is one of the
categories `"numeric"`, `"string"`, `"boolean"`, or `"temporal"`, or an exact
dtype name such as `"i64"`. Column order is preserved.

```lua
local without_strings = df:drop_by_dtype("string")
local without_i64 = df:drop_by_dtype("i64")
```

An empty or unknown dtype, a selection with no matching columns, dropping every
column, and closed frames are errors.

### `df:columns_with_dtype(kind) -> table`

Returns column names matching a dtype category or exact dtype. Unknown dtype
strings match no columns.

```lua
local numeric = df:columns_with_dtype("numeric")
```

### `df:count_columns_with_dtype(kind) -> integer`

Returns how many columns match a dtype category or exact dtype.

```lua
local count = df:count_columns_with_dtype("numeric")
```

### `df:has_dtype(kind) -> boolean`

Reports whether any column matches a dtype category or exact dtype.

```lua
local present = df:has_dtype("boolean")
```

### `df:select_columns_with_dtype(kind) -> DataFrame`

Keeps only columns matching a non-empty dtype category or exact dtype.

```lua
local numeric = df:select_columns_with_dtype("numeric")
```

### `df:dtype_counts() -> table`

Returns a table mapping each dtype to its number of columns.

```lua
local counts = df:dtype_counts()
```

### `df:drop_constant_columns() -> DataFrame`

Drops columns with at most one distinct non-null value. All-null columns also
count as constant. An empty frame is returned unchanged.

```lua
local informative = df:drop_constant_columns()
```

### `df:drop_all_null_columns() -> DataFrame`

Drops columns whose values are all null. An empty frame is returned unchanged.

```lua
local populated = df:drop_all_null_columns()
```

### `df:drop_columns_with_nulls() -> DataFrame`

Drops every column containing at least one null.

```lua
local complete = df:drop_columns_with_nulls()
```

### `df:drop_duplicate_columns() -> DataFrame`

Drops later columns whose dtype and values duplicate an earlier column. The
first occurrence is preserved.

```lua
local distinct = df:drop_duplicate_columns()
```

### `df:drop_columns_by_prefix(prefix) -> DataFrame`

Drops columns whose names start with the non-empty `prefix`.

```lua
local without_tmp = df:drop_columns_by_prefix("tmp_")
```

Dropping every column, empty or non-string prefixes, and closed frames are
errors.

### `df:columns_with_prefix(prefix) -> table`

Returns column names starting with the non-empty `prefix`.

```lua
local names = df:columns_with_prefix("tmp_")
```

### `df:columns_with_suffix(suffix) -> table`

Returns column names ending with the non-empty `suffix`.

```lua
local names = df:columns_with_suffix("_id")
```

### `df:drop_columns_by_suffix(suffix) -> DataFrame`

Drops columns whose names end with the non-empty `suffix`.

```lua
local without_id = df:drop_columns_by_suffix("_id")
```

### `df:keep_columns_by_prefix(prefix) -> DataFrame`

Keeps columns whose names start with the non-empty `prefix`.

```lua
local kept = df:keep_columns_by_prefix("tmp_")
```

### `df:keep_columns_by_suffix(suffix) -> DataFrame`

Keeps columns whose names end with the non-empty `suffix`.

```lua
local kept = df:keep_columns_by_suffix("_id")
```

Empty affixes, no matches, dropping every column, and closed frames are errors.

### `df:columns_with_substring(text) -> table`

Returns column names containing the non-empty literal `text`.

```lua
local names = df:columns_with_substring("am")
```

### `df:drop_columns_by_substring(text) -> DataFrame`

Drops columns whose names contain the non-empty literal `text`.

```lua
local remaining = df:drop_columns_by_substring("am")
```

### `df:keep_columns_by_substring(text) -> DataFrame`

Keeps columns whose names contain the non-empty literal `text`.

```lua
local kept = df:keep_columns_by_substring("am")
```

### `df:columns_with_regex(pattern) -> table`

Returns column names matching a non-empty Lua pattern.

```lua
local names = df:columns_with_regex("^s")
```

### `df:keep_columns_by_regex(pattern) -> DataFrame`

Keeps columns whose names match a non-empty Lua pattern.

```lua
local kept = df:keep_columns_by_regex("^[ns]")
```

Empty values, invalid patterns, no matches, dropping every column, and closed
frames are errors.

### `df:select_columns_by_prefix(prefix) -> DataFrame`

Returns a new frame with columns whose names start with the non-empty `prefix`,
preserving their order.

```lua
local score_columns = df:select_columns_by_prefix("score_")
```

### `df:select_columns_by_suffix(suffix) -> DataFrame`

Returns a new frame with columns whose names end with the non-empty `suffix`,
preserving their order.

```lua
local id_columns = df:select_columns_by_suffix("_id")
```

### `df:select_columns_by_pattern(pattern) -> DataFrame`

Returns a new frame with columns whose names match the non-empty Lua
`pattern`, preserving their order.

```lua
local temporary = df:select_columns_by_pattern("^tmp_")
```

### `df:drop_columns_by_suffix(suffix) -> DataFrame`

Drops columns whose names end with the non-empty `suffix`.

```lua
local without_ids = df:drop_columns_by_suffix("_id")
```

### `df:drop_columns_by_pattern(pattern) -> DataFrame`

Drops columns whose names match the non-empty Lua `pattern`.

```lua
local without_tmp = df:drop_columns_by_pattern("^tmp_")
```

Selectors require at least one match; drops must retain at least one column.
Empty or non-string affixes, invalid patterns, and closed frames are errors.

### `df:uppercase_columns() -> DataFrame`

Renames every column to uppercase. Resulting name collisions are reported by
Polars.

```lua
local upper = df:uppercase_columns()
```

### `df:lowercase_columns() -> DataFrame`

Renames every column to lowercase. Resulting name collisions are reported by
Polars.

```lua
local lower = df:lowercase_columns()
```

### `df:replace_column_prefix(old, new) -> DataFrame`

Replaces the non-empty `old` name prefix with `new`, preserving the remainder.
At least one column must match.

```lua
local rewritten = df:replace_column_prefix("tmp_", "x_")
```

### `df:replace_column_suffix(old, new) -> DataFrame`

Replaces the non-empty `old` name suffix with `new`, preserving the prefix. At
least one column must match.

```lua
local rewritten = df:replace_column_suffix("_v", "_x")
```

### `df:trim_column_names() -> DataFrame`

Removes leading and trailing whitespace from every column name. At least one
name must change.

```lua
local trimmed = df:trim_column_names()
```

Empty or unmatched affixes, NUL replacements, resulting name collisions, and
closed frames are errors.

### `df:reorder(columns) -> DataFrame`

Returns a new frame with the requested columns first, in the given order,
followed by the remaining columns in their original order. `columns` may be a
name or a non-empty contiguous list; duplicates and unknown names are errors.

```lua
local ordered = df:reorder({ "score", "name" })
```

### `df:move_column(column, index) -> DataFrame`

Moves one column to a 1-based `index` between `1` and the column count,
preserving the order of the others.

```lua
local moved = df:move_column("active", 1)
```

### `df:swap_columns(left, right) -> DataFrame`

Swaps the positions of two existing columns, preserving all other positions.

```lua
local swapped = df:swap_columns("name", "score")
```

### `df:prefix_columns(prefix) -> DataFrame`

Renames every column by prepending a non-empty `prefix`; the affix must not
contain NUL.

```lua
local prefixed = df:prefix_columns("p_")
```

### `df:suffix_columns(suffix) -> DataFrame`

Renames every column by appending a non-empty `suffix`; the affix must not
contain NUL.

```lua
local suffixed = df:suffix_columns("_s")
```

Malformed or unknown column lists, invalid positions, empty or NUL affixes,
resulting name collisions reported by Polars, and closed frames are errors.

### `df:head_columns(n) -> DataFrame`

Returns the first `n` columns. `n` must be a positive integer; values above the
column count are clamped.

```lua
local first_two = df:head_columns(2)
```

### `df:tail_columns(n) -> DataFrame`

Returns the last `n` columns. `n` must be a positive integer; values above the
column count are clamped.

```lua
local last_two = df:tail_columns(2)
```

### `df:slice_columns(offset, length) -> DataFrame`

Returns a 0-based column slice. `offset` must be non-negative and less than the
column count; `length` must be positive. The slice is clamped to the available
columns.

```lua
local middle = df:slice_columns(1, 2)
```

### `df:take_columns(indices) -> DataFrame`

Returns columns at a non-empty contiguous list of positions. Positive values are
1-based and negative values count from the end (`-1` is the last column).
Duplicate resolved positions are rejected.

```lua
local picked = df:take_columns({ 1, -1 })
```

### `df:drop_columns(indices) -> DataFrame`

Drops columns at a non-empty contiguous list of 1-based or negative positions,
preserving the order of the remaining columns. Dropping every column is an
error.

```lua
local remaining = df:drop_columns({ 2, 3 })
```

Invalid counts, offsets, lengths, or positions, duplicate selections, empty
lists, dropping every column, and closed frames are errors.

### `df:filter(condition) -> DataFrame`

Wraps a raw SQL condition:

```lua
df:filter('"score" >= 9 AND "active" = true')
```

The condition is SQL, not a Lua expression; only pass trusted strings.

### `df:sort(columns, descending [, options]) -> DataFrame`

`columns` is a name or list. `descending` is a boolean or a per-column list of
booleans. `options` may set `nulls_last` to a boolean or a per-column list of
booleans; `true` writes `NULLS LAST`, `false` writes `NULLS FIRST`, and omitting
the option keeps the previous SQL ordering exactly.

```lua
local ordered = df:sort("score", false, { nulls_last = true })
local keyed = df:sort({ "team", "score" }, { false, false },
  { nulls_last = { true, true } })
```

A non-table options argument, unknown option keys, a `nulls_last` list whose
length differs from the column count, non-boolean `nulls_last` entries, and
closed frames are errors.

### `df:is_sorted(columns [, descending [, nulls_last]]) -> boolean`

Reports whether the current row order is sorted by one or more columns.
`descending` is a boolean or a per-column list of booleans and defaults to
`false`; `nulls_last` is a single boolean applied to every key and defaults to
`false`. The input frame is unchanged.

```lua
local ordered = df:is_sorted("score")
local desc = df:is_sorted("score", true)
local keyed = df:is_sorted({ "team", "score" }, { false, false }, true)
```

Missing, malformed, duplicate, empty, or unknown key lists, a descending list
whose length differs from the key count, non-boolean descending or
`nulls_last` values, and closed frames are errors.

### `df:top_k(k, columns) -> DataFrame`

Returns the `k` largest rows ordered by one or more key columns, all descending,
with null keys placed last. `k` must be a non-negative integer; `k = 0` returns
an empty frame with the same schema, and a larger `k` returns every row. Ties
are left to Polars. `columns` is a single name or a non-empty contiguous list.

```lua
local highest = df:top_k(5, "score")
```

### `df:bottom_k(k, columns) -> DataFrame`

Returns the `k` smallest rows ordered by one or more key columns, all ascending,
with null keys placed last. It uses the same count and column validation as
`top_k`.

```lua
local lowest = df:bottom_k(5, { "score" })
```

Negative, fractional, non-numeric, or above-`2^53 - 1` counts, malformed,
duplicate, empty, or unknown key lists, and closed frames are errors.

### `df:group_by(keys, aggregates) -> DataFrame`

`keys` is a name or list; `aggregates` is a list of SQL aggregate expressions.

```lua
df:group_by("team", { 'sum("score") AS total' })
```

Aggregate expressions are trusted SQL strings.

### `df:group_count(keys [, name]) -> DataFrame`

Groups rows by one or more existing key columns and appends a row count named
`name` (default `"count"`). The grouped result order is unspecified.

```lua
local counts = df:group_count("team")
```

### `df:group_sum(keys, column [, name]) -> DataFrame`

Groups rows and appends the sum of one numeric column, named `name` (default
`"sum"`).

```lua
local totals = df:group_sum("team", "score")
```

### `df:group_mean(keys, column [, name]) -> DataFrame`

Groups rows and appends the mean of one numeric column, named `name` (default
`"mean"`).

```lua
local averages = df:group_mean("team", "score")
```

### `df:group_min(keys, column [, name]) -> DataFrame`

Groups rows and appends the minimum of one numeric column, named `name`
(default `"min"`).

```lua
local lows = df:group_min("team", "score")
```

### `df:group_max(keys, column [, name]) -> DataFrame`

Groups rows and appends the maximum of one numeric column, named `name`
(default `"max"`).

```lua
local highs = df:group_max("team", "score")
```

Keys must be a non-empty list of distinct existing column names. Aggregate
columns must be numeric; output names must not collide with group keys; closed
frames are errors.

### `df:group_median(keys, column [, name]) -> DataFrame`

Groups rows and appends the median of one numeric column, named `name`
(default `"median"`).

```lua
local medians = df:group_median("team", "score")
```

### `df:group_std(keys, column [, name]) -> DataFrame`

Groups rows and appends the sample standard deviation of one numeric column,
named `name` (default `"std"`).

```lua
local deviations = df:group_std("team", "score")
```

### `df:group_var(keys, column [, name]) -> DataFrame`

Groups rows and appends the sample variance of one numeric column, named `name`
(default `"var"`).

```lua
local variances = df:group_var("team", "score")
```

### `df:group_n_unique(keys, column [, name]) -> DataFrame`

Groups rows and appends the count of distinct non-null values in one column,
named `name` (default `"n_unique"`). Any column dtype is accepted.

```lua
local counts = df:group_n_unique("team", "score")
```

### `df:group_first(keys, column [, name]) -> DataFrame`

Groups rows and appends the first value of one column, named `name` (default
`"first"`). Any column dtype is accepted; row order inside a group may be
nondeterministic.

```lua
local firsts = df:group_first("team", "score")
```

Keys must be non-empty, distinct, and existing. Numeric aggregates require
numeric columns; output names must not collide with group keys; closed frames
are errors.

### `df:group_last(keys, column [, name]) -> DataFrame`

Groups rows and appends the last value of one column, named `name` (default
`"last"`). Any column dtype is accepted; row order inside a group may be
nondeterministic.

```lua
local lasts = df:group_last("team", "score")
```

### `df:group_any(keys, column [, name]) -> DataFrame`

Groups rows and reports whether any `bool` value is true, named `name`
(default `"any"`). Nulls are treated as false.

```lua
local any = df:group_any("team", "active")
```

### `df:group_all(keys, column [, name]) -> DataFrame`

Groups rows and reports whether every `bool` value is true, named `name`
(default `"all"`). Nulls are treated as false.

```lua
local all = df:group_all("team", "active")
```

### `df:group_count_true(keys, column [, name]) -> DataFrame`

Groups rows and counts true `bool` values, named `name` (default
`"count_true"`). Nulls are not counted.

```lua
local truths = df:group_count_true("team", "active")
```

### `df:group_count_false(keys, column [, name]) -> DataFrame`

Groups rows and counts false `bool` values, named `name` (default
`"count_false"`). Nulls are not counted.

```lua
local falses = df:group_count_false("team", "active")
```

Keys must be non-empty, distinct, and existing. Boolean aggregates require
`bool` columns; output names must not collide with group keys; closed frames are
errors.

### `df:group_quantile(keys, column, probability [, name]) -> DataFrame`

Groups numeric rows and appends the continuous quantile for a probability in
`[0, 1]`, named `name` (default `"quantile"`).

```lua
local medians = df:group_quantile("team", "score", 0.5)
```

### `df:group_q1(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the first quartile, named `name` (default
`"q1"`).

```lua
local lower = df:group_q1("team", "score")
```

### `df:group_q3(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the third quartile, named `name` (default
`"q3"`).

```lua
local upper = df:group_q3("team", "score")
```

### `df:group_iqr(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the interquartile range, named `name` (default
`"iqr"`).

```lua
local spread = df:group_iqr("team", "score")
```

### `df:group_range(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends `max - min`, named `name` (default `"range"`).

```lua
local spread = df:group_range("team", "score")
```

### `df:group_sum_positive(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the sum of positive values, named `name`
(default `"sum_positive"`).

```lua
local totals = df:group_sum_positive("team", "score")
```

### `df:group_sum_negative(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the sum of negative values, named `name`
(default `"sum_negative"`).

```lua
local totals = df:group_sum_negative("team", "score")
```

### `df:group_sum_abs(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the sum of absolute values, named `name`
(default `"sum_abs"`).

```lua
local totals = df:group_sum_abs("team", "score")
```

### `df:group_sum_even(keys, column [, name]) -> DataFrame`

Groups integer rows and appends the sum of even values, named `name` (default
`"sum_even"`).

```lua
local totals = df:group_sum_even("team", "score")
```

### `df:group_sum_odd(keys, column [, name]) -> DataFrame`

Groups integer rows and appends the sum of odd values, named `name` (default
`"sum_odd"`).

```lua
local totals = df:group_sum_odd("team", "score")
```

### `df:group_mean_positive(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the mean of positive values, named `name`
(default `"mean_positive"`).

```lua
local averages = df:group_mean_positive("team", "score")
```

### `df:group_mean_negative(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the mean of negative values, named `name`
(default `"mean_negative"`).

```lua
local averages = df:group_mean_negative("team", "score")
```

### `df:group_mean_abs(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the mean of absolute values, named `name`
(default `"mean_abs"`).

```lua
local averages = df:group_mean_abs("team", "score")
```

### `df:group_mean_even(keys, column [, name]) -> DataFrame`

Groups integer rows and appends the mean of even values, named `name` (default
`"mean_even"`).

```lua
local averages = df:group_mean_even("team", "score")
```

### `df:group_mean_odd(keys, column [, name]) -> DataFrame`

Groups integer rows and appends the mean of odd values, named `name` (default
`"mean_odd"`).

```lua
local averages = df:group_mean_odd("team", "score")
```

### `df:group_min_positive(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the minimum positive value, named `name`
(default `"min_positive"`).

```lua
local smallest = df:group_min_positive("team", "score")
```

### `df:group_max_positive(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the maximum positive value, named `name`
(default `"max_positive"`).

```lua
local largest = df:group_max_positive("team", "score")
```

### `df:group_min_negative(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the minimum negative value, named `name`
(default `"min_negative"`).

```lua
local smallest = df:group_min_negative("team", "score")
```

### `df:group_max_negative(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the maximum negative value, named `name`
(default `"max_negative"`).

```lua
local largest = df:group_max_negative("team", "score")
```

### `df:group_min_abs(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the minimum absolute value, named `name`
(default `"min_abs"`).

```lua
local smallest = df:group_min_abs("team", "score")
```

### `df:group_median_positive(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the median of positive values, named `name`
(default `"median_positive"`).

```lua
local middles = df:group_median_positive("team", "score")
```

### `df:group_median_negative(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the median of negative values, named `name`
(default `"median_negative"`).

```lua
local middles = df:group_median_negative("team", "score")
```

### `df:group_median_abs(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the median of absolute values, named `name`
(default `"median_abs"`).

```lua
local middles = df:group_median_abs("team", "score")
```

### `df:group_median_even(keys, column [, name]) -> DataFrame`

Groups integer rows and appends the median of even values, named `name`
(default `"median_even"`).

```lua
local middles = df:group_median_even("team", "score")
```

### `df:group_median_odd(keys, column [, name]) -> DataFrame`

Groups integer rows and appends the median of odd values, named `name`
(default `"median_odd"`).

```lua
local middles = df:group_median_odd("team", "score")
```

### `df:group_std_positive(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the positive sample standard deviation, named
`name` (default `"std_positive"`).

```lua
local deviations = df:group_std_positive("team", "score")
```

### `df:group_var_positive(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the positive sample variance, named `name`
(default `"var_positive"`).

```lua
local variances = df:group_var_positive("team", "score")
```

### `df:group_std_negative(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the negative sample standard deviation, named
`name` (default `"std_negative"`).

```lua
local deviations = df:group_std_negative("team", "score")
```

### `df:group_var_negative(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the negative sample variance, named `name`
(default `"var_negative"`).

```lua
local variances = df:group_var_negative("team", "score")
```

### `df:group_std_abs(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the absolute sample standard deviation, named
`name` (default `"std_abs"`).

```lua
local deviations = df:group_std_abs("team", "score")
```

### `df:group_count_positive(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the count of positive values, named `name`
(default `"count_positive"`).

```lua
local counts = df:group_count_positive("team", "score")
```

### `df:group_count_negative(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the count of negative values, named `name`
(default `"count_negative"`).

```lua
local counts = df:group_count_negative("team", "score")
```

### `df:group_count_zero(keys, column [, name]) -> DataFrame`

Groups numeric rows and appends the count of zero values, named `name`
(default `"count_zero"`).

```lua
local counts = df:group_count_zero("team", "score")
```

### `df:group_count_even(keys, column [, name]) -> DataFrame`

Groups integer rows and appends the count of even values, named `name`
(default `"count_even"`).

```lua
local counts = df:group_count_even("team", "score")
```

### `df:group_count_odd(keys, column [, name]) -> DataFrame`

Groups integer rows and appends the count of odd values, named `name` (default
`"count_odd"`).

```lua
local counts = df:group_count_odd("team", "score")
```

### `df:group_count_not_blank(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of non-blank values, named `name`
(default `"count_not_blank"`).

```lua
local counts = df:group_count_not_blank("team", "name")
```

### `df:group_count_not_contains(keys, column, needle [, name]) -> DataFrame`

Groups text rows and appends the count not containing a non-empty literal.

```lua
local counts = df:group_count_not_contains("team", "name", "an")
```

### `df:group_count_not_contains_ignore_case(keys, column, needle [, name]) -> DataFrame`

Groups text rows and appends the count not containing a literal, ignoring ASCII
case.

```lua
local counts = df:group_count_not_contains_ignore_case("team", "name", "AN")
```

### `df:group_count_contains(keys, column, needle [, name]) -> DataFrame`

Groups text rows and appends the count containing a non-empty literal.

```lua
local counts = df:group_count_contains("team", "name", "a")
```

### `df:group_count_contains_ignore_case(keys, column, needle [, name]) -> DataFrame`

Groups text rows and appends the count containing a literal, ignoring ASCII
case.

```lua
local counts = df:group_count_contains_ignore_case("team", "name", "AN")
```

### `df:group_count_starts_with_ignore_case(keys, column, prefix [, name]) -> DataFrame`

Groups text rows and appends the count starting with a prefix, ignoring ASCII
case.

```lua
local counts = df:group_count_starts_with_ignore_case("team", "name", "A")
```

### `df:group_count_ends_with_ignore_case(keys, column, suffix [, name]) -> DataFrame`

Groups text rows and appends the count ending with a suffix, ignoring ASCII case.

```lua
local counts = df:group_count_ends_with_ignore_case("team", "name", "A")
```

### `df:group_count_not_starts_with(keys, column, prefix [, name]) -> DataFrame`

Groups text rows and appends the count not starting with a prefix.

```lua
local counts = df:group_count_not_starts_with("team", "name", "a")
```

### `df:group_count_not_ends_with(keys, column, suffix [, name]) -> DataFrame`

Groups text rows and appends the count not ending with a suffix.

```lua
local counts = df:group_count_not_ends_with("team", "name", "a")
```

### `df:group_count_not_starts_with_ignore_case(keys, column, prefix [, name]) -> DataFrame`

Groups text rows and appends the count not starting with a prefix, ignoring
ASCII case.

```lua
local counts = df:group_count_not_starts_with_ignore_case("team", "name", "A")
```

### `df:group_count_not_ends_with_ignore_case(keys, column, suffix [, name]) -> DataFrame`

Groups text rows and appends the count not ending with a suffix, ignoring ASCII
case.

```lua
local counts = df:group_count_not_ends_with_ignore_case("team", "name", "A")
```

### `df:group_has_not_ends_with_ignore_case(keys, column, suffix [, name]) -> DataFrame`

Groups text rows and marks groups with rows not ending with a suffix, ignoring
ASCII case.

```lua
local marked = df:group_has_not_ends_with_ignore_case("team", "name", "A")
```

### `df:group_count_contains_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count containing any listed literal.

```lua
local counts = df:group_count_contains_any("team", "name", { "an", "io" })
```

### `df:group_count_contains_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count containing every listed literal.

```lua
local counts = df:group_count_contains_all("team", "name", { "a", "i" })
```

### `df:group_count_not_contains_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count containing none of the listed literals.

```lua
local counts = df:group_count_not_contains_any("team", "name",
  { "an", "io" })
```

### `df:group_count_not_contains_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one listed literal.

```lua
local counts = df:group_count_not_contains_all("team", "name",
  { "a", "i" })
```

### `df:group_count_contains_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count containing any listed literal, ignoring
ASCII case.

```lua
local counts = df:group_count_contains_any_ignore_case("team", "name",
  { "AN", "IO" })
```

### `df:group_count_contains_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count containing every listed literal,
ignoring ASCII case.

```lua
local counts = df:group_count_contains_all_ignore_case("team", "name",
  { "A", "N" })
```

### `df:group_count_not_contains_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count containing no listed literal, ignoring
ASCII case.

```lua
local counts = df:group_count_not_contains_any_ignore_case("team", "name",
  { "AN", "IO" })
```

### `df:group_count_not_contains_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one listed literal,
ignoring ASCII case.

```lua
local counts = df:group_count_not_contains_all_ignore_case("team", "name",
  { "A", "I" })
```

### `df:group_count_not_starts_with_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one listed prefix,
ignoring ASCII case.

```lua
local counts = df:group_count_not_starts_with_all_ignore_case("team", "name",
  { "A" })
```

### `df:group_count_not_starts_with_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one listed prefix.

```lua
local counts = df:group_count_not_starts_with_all("team", "name", { "a" })
```

### `df:group_count_starts_with_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count starting with every listed prefix,
ignoring ASCII case.

```lua
local counts = df:group_count_starts_with_all_ignore_case("team", "name",
  { "A", "AN" })
```

### `df:group_count_starts_with_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count starting with every listed prefix.

```lua
local counts = df:group_count_starts_with_all("team", "name",
  { "a", "an" })
```

### `df:group_count_like(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and appends the count matching a non-empty SQL `LIKE` pattern.

```lua
local counts = df:group_count_like("team", "name", "a%")
```

### `df:group_count_like_ignore_case(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and appends the count matching a `LIKE` pattern, ignoring ASCII
case.

```lua
local counts = df:group_count_like_ignore_case("team", "name", "A%")
```

### `df:group_count_not_like_ignore_case(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and appends the count not matching a `LIKE` pattern, ignoring
ASCII case.

```lua
local counts = df:group_count_not_like_ignore_case("team", "name", "A%")
```

### `df:group_count_not_like(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and appends the count not matching a SQL `LIKE` pattern.

```lua
local counts = df:group_count_not_like("team", "name", "a%")
```

### `df:group_count_equals(keys, column, value [, name]) -> DataFrame`

Groups text rows and appends the count equal to a non-empty string.

```lua
local counts = df:group_count_equals("team", "name", "ana")
```

### `df:group_count_not_equals(keys, column, value [, name]) -> DataFrame`

Groups text rows and appends the count different from a non-empty string.

```lua
local counts = df:group_count_not_equals("team", "name", "ana")
```

### `df:group_count_equals_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count equal to any listed value.

```lua
local counts = df:group_count_equals_any("team", "name", { "ana", "bia" })
```

### `df:group_count_equals_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count equal to any listed value, ignoring ASCII
case.

```lua
local counts = df:group_count_equals_any_ignore_case("team", "name",
  { "ANA", "BIA" })
```

### `df:group_count_equals_ignore_case(keys, column, value [, name]) -> DataFrame`

Groups text rows and appends the count equal to a string, ignoring ASCII case.

```lua
local counts = df:group_count_equals_ignore_case("team", "name", "ANA")
```

### `df:group_count_not_equals_ignore_case(keys, column, value [, name]) -> DataFrame`

Groups text rows and appends the count different from a string, ignoring ASCII
case.

```lua
local counts = df:group_count_not_equals_ignore_case("team", "name", "ANA")
```

### `df:group_count_not_equals_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count different from every listed value.

```lua
local counts = df:group_count_not_equals_any("team", "name", { "ana" })
```

### `df:group_count_not_equals_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count different from every listed value,
ignoring ASCII case.

```lua
local counts = df:group_count_not_equals_any_ignore_case("team", "name",
  { "ANA" })
```

### `df:group_count_like_any(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching any listed SQL `LIKE` pattern.

```lua
local counts = df:group_count_like_any("team", "name", { "a%", "b%" })
```

### `df:group_count_like_any_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching any listed `LIKE` pattern,
ignoring ASCII case.

```lua
local counts = df:group_count_like_any_ignore_case("team", "name",
  { "A%", "B%" })
```

### `df:group_count_not_like_any(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching no listed `LIKE` pattern.

```lua
local counts = df:group_count_not_like_any("team", "name", { "a%", "b%" })
```

### `df:group_count_like_all(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching every listed `LIKE` pattern.

```lua
local counts = df:group_count_like_all("team", "name", { "a%", "%a" })
```

### `df:group_count_like_all_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching every `LIKE` pattern, ignoring
ASCII case.

```lua
local counts = df:group_count_like_all_ignore_case("team", "name",
  { "A%", "%A" })
```

### `df:group_count_not_like_any_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching no `LIKE` pattern, ignoring
ASCII case.

```lua
local counts = df:group_count_not_like_any_ignore_case("team", "name",
  { "A%", "B%" })
```

### `df:group_count_not_like_all(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one listed `LIKE`
pattern.

```lua
local counts = df:group_count_not_like_all("team", "name", { "a%", "%a" })
```

### `df:group_count_not_like_all_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one `LIKE` pattern,
ignoring ASCII case.

```lua
local counts = df:group_count_not_like_all_ignore_case("team", "name",
  { "A%", "%A" })
```

### `df:group_count_starts_with_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count starting with any listed prefix.

```lua
local counts = df:group_count_starts_with_any("team", "name", { "a", "b" })
```

### `df:group_count_not_ends_with_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one listed suffix.

```lua
local counts = df:group_count_not_ends_with_all("team", "name", { "a" })
```

### `df:group_count_ends_with_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count ending with every listed suffix,
ignoring ASCII case.

```lua
local counts = df:group_count_ends_with_all_ignore_case("team", "name",
  { "A", "NA" })
```

### `df:group_count_ends_with_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count ending with every listed suffix.

```lua
local counts = df:group_count_ends_with_all("team", "name", { "a", "na" })
```

### `df:group_count_ends_with_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count ending with any listed suffix.

```lua
local counts = df:group_count_ends_with_any("team", "name", { "a", "o" })
```

### `df:group_count_starts_with_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count starting with any listed prefix, ignoring
ASCII case.

```lua
local counts = df:group_count_starts_with_any_ignore_case("team", "name",
  { "A", "B" })
```

### `df:group_count_ends_with_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count ending with any listed suffix, ignoring
ASCII case.

```lua
local counts = df:group_count_ends_with_any_ignore_case("team", "name",
  { "A", "O" })
```

### `df:group_count_not_starts_with_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count starting with no listed prefix.

```lua
local counts = df:group_count_not_starts_with_any("team", "name",
  { "a", "b" })
```

### `df:group_count_not_starts_with_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count starting with no listed prefix, ignoring
ASCII case.

```lua
local counts = df:group_count_not_starts_with_any_ignore_case("team", "name",
  { "A", "B" })
```

### `df:group_count_not_ends_with_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count ending with no listed suffix.

```lua
local counts = df:group_count_not_ends_with_any("team", "name", { "a" })
```

### `df:group_count_not_ends_with_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count ending with no listed suffix, ignoring
ASCII case.

```lua
local counts = df:group_count_not_ends_with_any_ignore_case("team", "name",
  { "A" })
```

### `df:group_count_not_ends_with_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one listed suffix,
ignoring ASCII case.

```lua
local counts = df:group_count_not_ends_with_all_ignore_case("team", "name",
  { "A" })
```

### `df:group_count_starts_with(keys, column, prefix [, name]) -> DataFrame`

Groups text rows and appends the count starting with a non-empty prefix.

```lua
local counts = df:group_count_starts_with("team", "name", "a")
```

### `df:group_count_ends_with(keys, column, suffix [, name]) -> DataFrame`

Groups text rows and appends the count ending with a non-empty suffix.

```lua
local counts = df:group_count_ends_with("team", "name", "a")
```

### `df:group_count_regex(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and appends the count matching a non-empty regular expression.

```lua
local counts = df:group_count_regex("team", "name", "^a")
```

### `df:group_count_regex_ignore_case(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and appends the count matching a regex, ignoring ASCII case.

```lua
local counts = df:group_count_regex_ignore_case("team", "name", "^A")
```

### `df:group_count_not_regex(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and appends the count not matching a regular expression.

```lua
local counts = df:group_count_not_regex("team", "name", "^A")
```

### `df:group_count_not_regex_ignore_case(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and appends the count not matching a regex, ignoring ASCII
case.

```lua
local counts = df:group_count_not_regex_ignore_case("team", "name", "^A")
```

### `df:group_count_regex_any(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching any listed regex.

```lua
local counts = df:group_count_regex_any("team", "name", { "^a" })
```

### `df:group_has_regex_any(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching any listed regex.

```lua
local marked = df:group_has_regex_any("team", "name", { "^a" })
```

### `df:group_count_not_regex_any(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count not matching any listed regex.

```lua
local counts = df:group_count_not_regex_any("team", "name", { "^a" })
```

### `df:group_has_not_regex_any(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups with rows matching no listed regex.

```lua
local marked = df:group_has_not_regex_any("team", "name", { "^a" })
```

### `df:group_count_regex_any_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching any listed regex, ignoring
ASCII case.

```lua
local counts = df:group_count_regex_any_ignore_case("team", "name", { "^A" })
```

### `df:group_has_regex_any_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching any listed regex, ignoring ASCII
case.

```lua
local marked = df:group_has_regex_any_ignore_case("team", "name", { "^A" })
```

### `df:group_count_not_regex_any_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count not matching any listed regex, ignoring
ASCII case.

```lua
local counts = df:group_count_not_regex_any_ignore_case("team", "name",
  { "^A" })
```

### `df:group_has_not_regex_any_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups with rows matching no listed regex, ignoring
ASCII case.

```lua
local marked = df:group_has_not_regex_any_ignore_case("team", "name",
  { "^A" })
```

### `df:group_count_regex_all(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching every listed regex.

```lua
local counts = df:group_count_regex_all("team", "name", { "^a", "a$" })
```

### `df:group_has_regex_all(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching every listed regex.

```lua
local marked = df:group_has_regex_all("team", "name", { "^a", "a$" })
```

### `df:group_count_not_regex_all(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one listed regex.

```lua
local counts = df:group_count_not_regex_all("team", "name", { "^a", "a$" })
```

### `df:group_has_not_regex_all(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one listed regex.

```lua
local marked = df:group_has_not_regex_all("team", "name", { "^a", "a$" })
```

### `df:group_count_regex_all_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count matching every listed regex, ignoring
ASCII case.

```lua
local counts = df:group_count_regex_all_ignore_case("team", "name",
  { "^A", "A$" })
```

### `df:group_has_regex_all_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching every listed regex, ignoring ASCII
case.

```lua
local marked = df:group_has_regex_all_ignore_case("team", "name",
  { "^A", "A$" })
```

### `df:group_count_not_regex_all_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and appends the count missing at least one listed regex,
ignoring ASCII case.

```lua
local counts = df:group_count_not_regex_all_ignore_case("team", "name",
  { "^A", "A$" })
```

### `df:group_has_not_regex_all_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one listed regex,
ignoring ASCII case.

```lua
local marked = df:group_has_not_regex_all_ignore_case("team", "name",
  { "^A", "A$" })
```

### `df:group_count_integer_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of integer-shaped values.

```lua
local counts = df:group_count_integer_string("team", "name")
```

### `df:group_count_decimal_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of decimal-shaped values.

```lua
local counts = df:group_count_decimal_string("team", "name")
```

### `df:group_count_hex_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of hexadecimal values.

```lua
local counts = df:group_count_hex_string("team", "name")
```

### `df:group_count_uuid(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of UUID-shaped values.

```lua
local counts = df:group_count_uuid("team", "name")
```

### `df:group_count_email(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of email-shaped values.

```lua
local counts = df:group_count_email("team", "name")
```

### `df:group_count_ipv4(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of IPv4-shaped values.

```lua
local counts = df:group_count_ipv4("team", "name")
```

### `df:group_count_url(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of scheme-based URL-shaped values.

```lua
local counts = df:group_count_url("team", "name")
```

### `df:group_count_date_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of `YYYY-MM-DD` shaped values.

```lua
local counts = df:group_count_date_string("team", "name")
```

### `df:group_count_time_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of `HH:MM` or `HH:MM:SS` shaped values.

```lua
local counts = df:group_count_time_string("team", "name")
```

### `df:group_count_datetime_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of date-and-time shaped values.

```lua
local counts = df:group_count_datetime_string("team", "name")
```

### `df:group_count_uppercase(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of uppercase values.

```lua
local counts = df:group_count_uppercase("team", "name")
```

### `df:group_count_lowercase(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of lowercase values.

```lua
local counts = df:group_count_lowercase("team", "name")
```

### `df:group_count_has_uppercase(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing uppercase characters.

```lua
local counts = df:group_count_has_uppercase("team", "name")
```

### `df:group_count_has_lowercase(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing lowercase characters.

```lua
local counts = df:group_count_has_lowercase("team", "name")
```

### `df:group_count_has_digit(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing ASCII digits.

```lua
local counts = df:group_count_has_digit("team", "name")
```

### `df:group_has_positive(keys, column [, name]) -> DataFrame`

Groups numeric rows and marks groups with positive values.

```lua
local marked = df:group_has_positive("team", "score")
```

### `df:group_has_negative(keys, column [, name]) -> DataFrame`

Groups numeric rows and marks groups with negative values.

```lua
local marked = df:group_has_negative("team", "score")
```

### `df:group_has_zero(keys, column [, name]) -> DataFrame`

Groups numeric rows and marks groups with zero values.

```lua
local marked = df:group_has_zero("team", "score")
```

### `df:group_has_even(keys, column [, name]) -> DataFrame`

Groups integer rows and marks groups with even values.

```lua
local marked = df:group_has_even("team", "score")
```

### `df:group_has_odd(keys, column [, name]) -> DataFrame`

Groups integer rows and marks groups with odd values.

```lua
local marked = df:group_has_odd("team", "score")
```

### `df:group_has_blank(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with blank values.

```lua
local marked = df:group_has_blank("team", "name")
```

### `df:group_has_not_blank(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with non-blank values.

```lua
local marked = df:group_has_not_blank("team", "name")
```

### `df:group_has_not_contains(keys, column, needle [, name]) -> DataFrame`

Groups text rows and marks groups not containing a non-empty literal.

```lua
local marked = df:group_has_not_contains("team", "name", "an")
```

### `df:group_has_not_contains_ignore_case(keys, column, needle [, name]) -> DataFrame`

Groups text rows and marks groups not containing a literal, ignoring ASCII case.

```lua
local marked = df:group_has_not_contains_ignore_case("team", "name", "AN")
```

### `df:group_has_contains(keys, column, needle [, name]) -> DataFrame`

Groups text rows and marks groups containing a non-empty literal.

```lua
local marked = df:group_has_contains("team", "name", "a")
```

### `df:group_has_contains_ignore_case(keys, column, needle [, name]) -> DataFrame`

Groups text rows and marks groups containing a literal, ignoring ASCII case.

```lua
local marked = df:group_has_contains_ignore_case("team", "name", "AN")
```

### `df:group_has_starts_with_ignore_case(keys, column, prefix [, name]) -> DataFrame`

Groups text rows and marks groups starting with a prefix, ignoring ASCII case.

```lua
local marked = df:group_has_starts_with_ignore_case("team", "name", "A")
```

### `df:group_has_ends_with_ignore_case(keys, column, suffix [, name]) -> DataFrame`

Groups text rows and marks groups ending with a suffix, ignoring ASCII case.

```lua
local marked = df:group_has_ends_with_ignore_case("team", "name", "A")
```

### `df:group_has_not_starts_with(keys, column, prefix [, name]) -> DataFrame`

Groups text rows and marks groups with rows not starting with a prefix.

```lua
local marked = df:group_has_not_starts_with("team", "name", "a")
```

### `df:group_has_not_ends_with(keys, column, suffix [, name]) -> DataFrame`

Groups text rows and marks groups with rows not ending with a suffix.

```lua
local marked = df:group_has_not_ends_with("team", "name", "a")
```

### `df:group_has_not_starts_with_ignore_case(keys, column, prefix [, name]) -> DataFrame`

Groups text rows and marks groups with rows not starting with a prefix, ignoring
ASCII case.

```lua
local marked = df:group_has_not_starts_with_ignore_case("team", "name", "A")
```

### `df:group_has_contains_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups containing any listed literal.

```lua
local marked = df:group_has_contains_any("team", "name", { "an", "io" })
```

### `df:group_has_contains_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups containing every listed literal.

```lua
local marked = df:group_has_contains_all("team", "name", { "an", "a" })
```

### `df:group_has_not_contains_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups containing none of the listed literals.

```lua
local marked = df:group_has_not_contains_any("team", "name",
  { "an", "io" })
```

### `df:group_has_not_contains_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one listed literal.

```lua
local marked = df:group_has_not_contains_all("team", "name", { "a", "i" })
```

### `df:group_has_contains_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups containing any listed literal, ignoring ASCII
case.

```lua
local marked = df:group_has_contains_any_ignore_case("team", "name",
  { "AN", "IO" })
```

### `df:group_has_contains_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups containing every listed literal, ignoring
ASCII case.

```lua
local marked = df:group_has_contains_all_ignore_case("team", "name",
  { "A", "N" })
```

### `df:group_has_not_contains_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups containing no listed literal, ignoring ASCII
case.

```lua
local marked = df:group_has_not_contains_any_ignore_case("team", "name",
  { "AN", "IO" })
```

### `df:group_has_not_contains_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one listed literal,
ignoring ASCII case.

```lua
local marked = df:group_has_not_contains_all_ignore_case("team", "name",
  { "A", "I" })
```

### `df:group_has_not_starts_with_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one listed prefix,
ignoring ASCII case.

```lua
local marked = df:group_has_not_starts_with_all_ignore_case("team", "name",
  { "A" })
```

### `df:group_has_not_starts_with_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one listed prefix.

```lua
local marked = df:group_has_not_starts_with_all("team", "name", { "a" })
```

### `df:group_has_starts_with_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups starting with every listed prefix, ignoring
ASCII case.

```lua
local marked = df:group_has_starts_with_all_ignore_case("team", "name",
  { "A", "AN" })
```

### `df:group_has_starts_with_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups starting with every listed prefix.

```lua
local marked = df:group_has_starts_with_all("team", "name", { "a", "an" })
```

### `df:group_has_like(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and marks groups matching a non-empty SQL `LIKE` pattern.

```lua
local marked = df:group_has_like("team", "name", "a%")
```

### `df:group_has_like_ignore_case(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and marks groups matching a `LIKE` pattern, ignoring ASCII
case.

```lua
local marked = df:group_has_like_ignore_case("team", "name", "A%")
```

### `df:group_has_not_like_ignore_case(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and marks groups with rows not matching a `LIKE` pattern,
ignoring ASCII case.

```lua
local marked = df:group_has_not_like_ignore_case("team", "name", "A%")
```

### `df:group_has_not_like(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and marks groups with rows not matching a SQL `LIKE` pattern.

```lua
local marked = df:group_has_not_like("team", "name", "a%")
```

### `df:group_has_equals(keys, column, value [, name]) -> DataFrame`

Groups text rows and marks groups with a row equal to a non-empty string.

```lua
local marked = df:group_has_equals("team", "name", "ana")
```

### `df:group_has_not_equals(keys, column, value [, name]) -> DataFrame`

Groups text rows and marks groups with a row different from a non-empty string.

```lua
local marked = df:group_has_not_equals("team", "name", "ana")
```

### `df:group_has_not_equals_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with a row different from every listed value.

```lua
local marked = df:group_has_not_equals_any("team", "name", { "ana" })
```

### `df:group_has_not_equals_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with a row different from every listed value,
ignoring ASCII case.

```lua
local marked = df:group_has_not_equals_any_ignore_case("team", "name",
  { "ANA" })
```

### `df:group_has_equals_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with a row equal to any listed value.

```lua
local marked = df:group_has_equals_any("team", "name", { "ana", "bia" })
```

### `df:group_has_equals_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with a row equal to any listed value, ignoring
ASCII case.

```lua
local marked = df:group_has_equals_any_ignore_case("team", "name",
  { "ANA", "BIA" })
```

### `df:group_has_equals_ignore_case(keys, column, value [, name]) -> DataFrame`

Groups text rows and marks groups with a row equal to a string, ignoring ASCII
case.

```lua
local marked = df:group_has_equals_ignore_case("team", "name", "ANA")
```

### `df:group_has_not_equals_ignore_case(keys, column, value [, name]) -> DataFrame`

Groups text rows and marks groups with a row different from a string, ignoring
ASCII case.

```lua
local marked = df:group_has_not_equals_ignore_case("team", "name", "ANA")
```

### `df:group_has_like_any(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching any listed SQL `LIKE` pattern.

```lua
local marked = df:group_has_like_any("team", "name", { "a%", "b%" })
```

### `df:group_has_like_any_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching any listed `LIKE` pattern, ignoring
ASCII case.

```lua
local marked = df:group_has_like_any_ignore_case("team", "name",
  { "A%", "B%" })
```

### `df:group_has_not_like_any(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching no listed `LIKE` pattern.

```lua
local marked = df:group_has_not_like_any("team", "name", { "a%", "b%" })
```

### `df:group_has_not_like_any_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching no `LIKE` pattern, ignoring ASCII
case.

```lua
local marked = df:group_has_not_like_any_ignore_case("team", "name",
  { "A%", "B%" })
```

### `df:group_has_like_all(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching every listed `LIKE` pattern.

```lua
local marked = df:group_has_like_all("team", "name", { "a%", "%a" })
```

### `df:group_has_like_all_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups matching every `LIKE` pattern, ignoring ASCII
case.

```lua
local marked = df:group_has_like_all_ignore_case("team", "name",
  { "A%", "%A" })
```

### `df:group_has_not_like_all(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one listed `LIKE`
pattern.

```lua
local marked = df:group_has_not_like_all("team", "name", { "a%", "%a" })
```

### `df:group_has_not_like_all_ignore_case(keys, column, patterns [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one `LIKE` pattern,
ignoring ASCII case.

```lua
local marked = df:group_has_not_like_all_ignore_case("team", "name",
  { "A%", "%A" })
```

### `df:group_has_starts_with_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups starting with any listed prefix.

```lua
local marked = df:group_has_starts_with_any("team", "name", { "a", "b" })
```

### `df:group_has_not_ends_with_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one listed suffix,
ignoring ASCII case.

```lua
local marked = df:group_has_not_ends_with_all_ignore_case("team", "name",
  { "A" })
```

### `df:group_has_not_ends_with_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows missing at least one listed suffix.

```lua
local marked = df:group_has_not_ends_with_all("team", "name", { "a" })
```

### `df:group_has_ends_with_all_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups ending with every listed suffix, ignoring
ASCII case.

```lua
local marked = df:group_has_ends_with_all_ignore_case("team", "name",
  { "A", "NA" })
```

### `df:group_has_ends_with_all(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups ending with every listed suffix.

```lua
local marked = df:group_has_ends_with_all("team", "name", { "a", "na" })
```

### `df:group_has_ends_with_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups ending with any listed suffix.

```lua
local marked = df:group_has_ends_with_any("team", "name", { "a", "o" })
```

### `df:group_has_starts_with_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups starting with any listed prefix, ignoring
ASCII case.

```lua
local marked = df:group_has_starts_with_any_ignore_case("team", "name",
  { "A", "B" })
```

### `df:group_has_ends_with_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups ending with any listed suffix, ignoring ASCII
case.

```lua
local marked = df:group_has_ends_with_any_ignore_case("team", "name",
  { "A", "O" })
```

### `df:group_has_not_ends_with_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows ending with no listed suffix,
ignoring ASCII case.

```lua
local marked = df:group_has_not_ends_with_any_ignore_case("team", "name",
  { "A" })
```

### `df:group_has_not_starts_with_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows starting with no listed prefix.

```lua
local marked = df:group_has_not_starts_with_any("team", "name",
  { "a", "b" })
```

### `df:group_has_not_starts_with_any_ignore_case(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows starting with no listed prefix,
ignoring ASCII case.

```lua
local marked = df:group_has_not_starts_with_any_ignore_case("team", "name",
  { "A", "B" })
```

### `df:group_has_not_ends_with_any(keys, column, values [, name]) -> DataFrame`

Groups text rows and marks groups with rows ending with no listed suffix.

```lua
local marked = df:group_has_not_ends_with_any("team", "name", { "a" })
```

### `df:group_has_starts_with(keys, column, prefix [, name]) -> DataFrame`

Groups text rows and marks groups starting with a non-empty prefix.

```lua
local marked = df:group_has_starts_with("team", "name", "a")
```

### `df:group_has_ends_with(keys, column, suffix [, name]) -> DataFrame`

Groups text rows and marks groups ending with a non-empty suffix.

```lua
local marked = df:group_has_ends_with("team", "name", "a")
```

### `df:group_has_regex(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and marks groups matching a non-empty regular expression.

```lua
local marked = df:group_has_regex("team", "name", "^a")
```

### `df:group_has_regex_ignore_case(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and marks groups matching a regex, ignoring ASCII case.

```lua
local marked = df:group_has_regex_ignore_case("team", "name", "^A")
```

### `df:group_has_not_regex(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and marks groups containing rows that do not match a regular
expression.

```lua
local marked = df:group_has_not_regex("team", "name", "^A")
```

### `df:group_has_not_regex_ignore_case(keys, column, pattern [, name]) -> DataFrame`

Groups text rows and marks groups containing rows that do not match a regex,
ignoring ASCII case.

```lua
local marked = df:group_has_not_regex_ignore_case("team", "name", "^A")
```

### `df:group_has_integer_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with integer-shaped values.

```lua
local marked = df:group_has_integer_string("team", "name")
```

### `df:group_has_decimal_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with decimal-shaped values.

```lua
local marked = df:group_has_decimal_string("team", "name")
```

### `df:group_has_hex_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with hexadecimal values.

```lua
local marked = df:group_has_hex_string("team", "name")
```

### `df:group_has_uuid(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with UUID-shaped values.

```lua
local marked = df:group_has_uuid("team", "name")
```

### `df:group_has_email(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with email-shaped values.

```lua
local marked = df:group_has_email("team", "name")
```

### `df:group_has_ipv4(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with IPv4-shaped values.

```lua
local marked = df:group_has_ipv4("team", "name")
```

### `df:group_has_url(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with URL-shaped values.

```lua
local marked = df:group_has_url("team", "name")
```

### `df:group_has_date_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with date-shaped values.

```lua
local marked = df:group_has_date_string("team", "name")
```

### `df:group_has_time_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with time-shaped values.

```lua
local marked = df:group_has_time_string("team", "name")
```

### `df:group_has_datetime_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with datetime-shaped values.

```lua
local marked = df:group_has_datetime_string("team", "name")
```

### `df:group_has_uppercase(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with uppercase values.

```lua
local marked = df:group_has_uppercase("team", "name")
```

### `df:group_has_lowercase(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with lowercase values.

```lua
local marked = df:group_has_lowercase("team", "name")
```

### `df:group_has_digit(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups containing ASCII digits.

```lua
local marked = df:group_has_digit("team", "name")
```

### `df:group_has_alpha(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with only ASCII letters.

```lua
local marked = df:group_has_alpha("team", "name")
```

### `df:group_count_null(keys, column [, name]) -> DataFrame`

Groups rows and appends the count of null values in any column.

```lua
local counts = df:group_count_null("team", "score")
```

### `df:group_has_null(keys, column [, name]) -> DataFrame`

Groups rows and marks groups with null values in any column.

```lua
local marked = df:group_has_null("team", "score")
```

### `df:group_count_not_null(keys, column [, name]) -> DataFrame`

Groups rows and appends the count of non-null values in any column.

```lua
local counts = df:group_count_not_null("team", "score")
```

### `df:group_has_not_null(keys, column [, name]) -> DataFrame`

Groups rows and marks groups with non-null values in any column.

```lua
local marked = df:group_has_not_null("team", "score")
```

### `df:group_count_null_or_empty_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of null or empty values.

```lua
local counts = df:group_count_null_or_empty_string("team", "name")
```

### `df:group_has_null_or_empty_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with null or empty values.

```lua
local marked = df:group_has_null_or_empty_string("team", "name")
```

### `df:group_count_not_null_or_empty_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of non-null, non-empty values.

```lua
local counts = df:group_count_not_null_or_empty_string("team", "name")
```

### `df:group_has_not_null_or_empty_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with non-null, non-empty values.

```lua
local marked = df:group_has_not_null_or_empty_string("team", "name")
```

### `df:group_count_empty_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of exactly empty values.

```lua
local counts = df:group_count_empty_string("team", "name")
```

### `df:group_count_not_empty_string(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of non-empty values.

```lua
local counts = df:group_count_not_empty_string("team", "name")
```

### `df:group_count_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of whitespace-only values.

```lua
local counts = df:group_count_whitespace("team", "name")
```

### `df:group_count_not_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of non-whitespace-only values.

```lua
local counts = df:group_count_not_whitespace("team", "name")
```

### `df:group_count_alpha(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of only-letter values.

```lua
local counts = df:group_count_alpha("team", "name")
```

### `df:group_count_alnum(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of ASCII letters and digits.

```lua
local counts = df:group_count_alnum("team", "name")
```

### `df:group_count_snake_case(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count in `lower_snake_case`.

```lua
local counts = df:group_count_snake_case("team", "name")
```

### `df:group_count_kebab_case(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count in `lower-kebab-case`.

```lua
local counts = df:group_count_kebab_case("team", "name")
```

### `df:group_count_camel_case(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count in `lowerCamelCase`.

```lua
local counts = df:group_count_camel_case("team", "name")
```

### `df:group_count_pascal_case(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count in `PascalCase`.

```lua
local counts = df:group_count_pascal_case("team", "name")
```

### `df:group_count_printable_ascii(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count of printable ASCII values.

```lua
local counts = df:group_count_printable_ascii("team", "name")
```

### `df:group_count_upper_snake_case(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count in `UPPER_SNAKE_CASE`.

```lua
local counts = df:group_count_upper_snake_case("team", "name")
```

### `df:group_count_upper_kebab_case(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count in `UPPER-KEBAB-CASE`.

```lua
local counts = df:group_count_upper_kebab_case("team", "name")
```

### `df:group_count_title_case(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count in `Title Case` words.

```lua
local counts = df:group_count_title_case("team", "name")
```

### `df:group_count_sentence_case(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count in `Sentence case` words.

```lua
local counts = df:group_count_sentence_case("team", "name")
```

### `df:group_has_alnum(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with ASCII letters and digits.

```lua
local marked = df:group_has_alnum("team", "name")
```

### `df:group_has_snake_case(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups in `lower_snake_case`.

```lua
local marked = df:group_has_snake_case("team", "name")
```

### `df:group_has_kebab_case(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups in `lower-kebab-case`.

```lua
local marked = df:group_has_kebab_case("team", "name")
```

### `df:group_has_camel_case(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups in `lowerCamelCase`.

```lua
local marked = df:group_has_camel_case("team", "name")
```

### `df:group_has_pascal_case(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups in `PascalCase`.

```lua
local marked = df:group_has_pascal_case("team", "name")
```

### `df:group_has_printable_ascii(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with printable ASCII values.

```lua
local marked = df:group_has_printable_ascii("team", "name")
```

### `df:group_has_letter(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups containing an ASCII letter.

```lua
local marked = df:group_has_letter("team", "name")
```

### `df:group_has_alphanumeric(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups containing an ASCII letter or digit.

```lua
local marked = df:group_has_alphanumeric("team", "name")
```

### `df:group_has_punctuation(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups containing ASCII punctuation.

```lua
local marked = df:group_has_punctuation("team", "name")
```

### `df:group_has_control(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups containing an ASCII control character.

```lua
local marked = df:group_has_control("team", "name")
```

### `df:group_has_space(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups containing an ASCII space.

```lua
local marked = df:group_has_space("team", "name")
```

### `df:group_count_not_letter(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no ASCII letter.

```lua
local counts = df:group_count_not_letter("team", "name")
```

### `df:group_has_not_letter(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no ASCII letter.

```lua
local marked = df:group_has_not_letter("team", "name")
```

### `df:group_count_not_alphanumeric(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no ASCII letter or digit.

```lua
local counts = df:group_count_not_alphanumeric("team", "name")
```

### `df:group_has_not_alphanumeric(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no ASCII letter or digit.

```lua
local marked = df:group_has_not_alphanumeric("team", "name")
```

### `df:group_has_not_punctuation(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no ASCII punctuation.

```lua
local marked = df:group_has_not_punctuation("team", "name")
```

### `df:group_count_not_punctuation(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no ASCII punctuation.

```lua
local counts = df:group_count_not_punctuation("team", "name")
```

### `df:group_count_not_digit(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no ASCII digit.

```lua
local counts = df:group_count_not_digit("team", "name")
```

### `df:group_has_not_digit(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no ASCII digit.

```lua
local marked = df:group_has_not_digit("team", "name")
```

### `df:group_count_not_uppercase(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no uppercase ASCII letter.

```lua
local counts = df:group_count_not_uppercase("team", "name")
```

### `df:group_has_not_uppercase(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no uppercase letter.

```lua
local marked = df:group_has_not_uppercase("team", "name")
```

### `df:group_count_not_lowercase(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no lowercase ASCII letter.

```lua
local counts = df:group_count_not_lowercase("team", "name")
```

### `df:group_has_not_lowercase(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no lowercase letter.

```lua
local marked = df:group_has_not_lowercase("team", "name")
```

### `df:group_count_not_control(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no ASCII control character.

```lua
local counts = df:group_count_not_control("team", "name")
```

### `df:group_has_not_control(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no control character.

```lua
local marked = df:group_has_not_control("team", "name")
```

### `df:group_has_not_space(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no ASCII space.

```lua
local marked = df:group_has_not_space("team", "name")
```

### `df:group_count_not_space(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no ASCII space.

```lua
local counts = df:group_count_not_space("team", "name")
```

### `df:group_count_not_tab(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no tab character.

```lua
local counts = df:group_count_not_tab("team", "name")
```

### `df:group_has_not_tab(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no tab character.

```lua
local marked = df:group_has_not_tab("team", "name")
```

### `df:group_count_not_newline(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no newline character.

```lua
local counts = df:group_count_not_newline("team", "name")
```

### `df:group_has_not_newline(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no newline character.

```lua
local marked = df:group_has_not_newline("team", "name")
```

### `df:group_count_not_carriage_return(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with no carriage-return character.

```lua
local counts = df:group_count_not_carriage_return("team", "name")
```

### `df:group_has_not_carriage_return(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with rows having no carriage return.

```lua
local marked = df:group_has_not_carriage_return("team", "name")
```

### `df:group_count_has_letter(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing ASCII letters.

```lua
local grouped = df:group_count_has_letter("team", "name")
```

### `df:group_count_has_alphanumeric(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing ASCII letters or digits.

```lua
local grouped = df:group_count_has_alphanumeric("team", "name")
```

### `df:group_count_has_punctuation(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing ASCII punctuation.

```lua
local grouped = df:group_count_has_punctuation("team", "name")
```

### `df:group_count_has_control(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing ASCII control characters.

```lua
local grouped = df:group_count_has_control("team", "name")
```

### `df:group_count_has_space(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing ASCII spaces.

```lua
local grouped = df:group_count_has_space("team", "name")
```

### `df:group_has_tab(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups containing a tab character.

```lua
local marked = df:group_has_tab("team", "name")
```

### `df:group_has_newline(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups containing a newline character.

```lua
local marked = df:group_has_newline("team", "name")
```

### `df:group_has_carriage_return(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups containing a carriage-return character.

```lua
local marked = df:group_has_carriage_return("team", "name")
```

### `df:group_count_has_tab(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing tab characters.

```lua
local grouped = df:group_count_has_tab("team", "name")
```

### `df:group_count_has_newline(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count containing newline characters.

```lua
local grouped = df:group_count_has_newline("team", "name")
```

### `df:group_has_upper_snake_case(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups in `UPPER_SNAKE_CASE`.

```lua
local marked = df:group_has_upper_snake_case("team", "name")
```

### `df:group_has_upper_kebab_case(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups in `UPPER-KEBAB-CASE`.

```lua
local marked = df:group_has_upper_kebab_case("team", "name")
```

### `df:group_has_title_case(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups in `Title Case` words.

```lua
local marked = df:group_has_title_case("team", "name")
```

### `df:group_has_sentence_case(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups in `Sentence case` words.

```lua
local marked = df:group_has_sentence_case("team", "name")
```

### `df:group_has_empty_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with exactly empty values.

```lua
local marked = df:group_has_empty_string("team", "name")
```

### `df:group_has_not_empty_string(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with non-empty values.

```lua
local marked = df:group_has_not_empty_string("team", "name")
```

### `df:group_has_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with whitespace-only values.

```lua
local marked = df:group_has_whitespace("team", "name")
```

### `df:group_has_not_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with non-whitespace-only values.

```lua
local marked = df:group_has_not_whitespace("team", "name")
```

### `df:group_count_edge_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with leading or trailing whitespace.

```lua
local counts = df:group_count_edge_whitespace("team", "name")
```

### `df:group_has_edge_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with leading or trailing whitespace.

```lua
local marked = df:group_has_edge_whitespace("team", "name")
```

### `df:group_count_not_edge_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count without leading or trailing whitespace.

```lua
local counts = df:group_count_not_edge_whitespace("team", "name")
```

### `df:group_has_not_edge_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups without leading or trailing whitespace.

```lua
local marked = df:group_has_not_edge_whitespace("team", "name")
```

### `df:group_has_leading_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with leading whitespace.

```lua
local marked = df:group_has_leading_whitespace("team", "name")
```

### `df:group_has_not_leading_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups without leading whitespace.

```lua
local marked = df:group_has_not_leading_whitespace("team", "name")
```

### `df:group_count_has_leading_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with leading whitespace.

```lua
local counts = df:group_count_has_leading_whitespace("team", "name")
```

### `df:group_count_not_has_leading_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count without leading whitespace.

```lua
local counts = df:group_count_not_has_leading_whitespace("team", "name")
```

### `df:group_has_trailing_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups with trailing whitespace.

```lua
local marked = df:group_has_trailing_whitespace("team", "name")
```

### `df:group_count_has_trailing_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count with trailing whitespace.

```lua
local counts = df:group_count_has_trailing_whitespace("team", "name")
```

### `df:group_has_not_trailing_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and marks groups without trailing whitespace.

```lua
local marked = df:group_has_not_trailing_whitespace("team", "name")
```

### `df:group_count_not_has_trailing_whitespace(keys, column [, name]) -> DataFrame`

Groups text rows and appends the count without trailing whitespace.

```lua
local counts = df:group_count_not_has_trailing_whitespace("team", "name")
```

Keys must be non-empty, distinct, and existing. Aggregate columns must be
numeric or string as appropriate, probabilities must be finite and within
`[0, 1]`, output names must not collide with group keys, and closed frames are
errors.

### `df:group_min_length(keys, column [, name]) -> DataFrame`

Groups text rows and appends the minimum string length.

```lua
local values = df:group_min_length("team", "name")
```

### `df:group_max_length(keys, column [, name]) -> DataFrame`

Groups text rows and appends the maximum string length.

```lua
local values = df:group_max_length("team", "name")
```

### `df:group_sum_length(keys, column [, name]) -> DataFrame`

Groups text rows and appends the sum of string lengths.

```lua
local values = df:group_sum_length("team", "name")
```

### `df:group_avg_length(keys, column [, name]) -> DataFrame`

Groups text rows and appends the average string length.

```lua
local values = df:group_avg_length("team", "name")
```

### `df:group_count_distinct_length(keys, column [, name]) -> DataFrame`

Groups text rows and appends the number of distinct string lengths.

```lua
local values = df:group_count_distinct_length("team", "name")
```

### `df:group_count_length_eq(keys, column, length [, name]) -> DataFrame`

Groups text rows and appends the count with an exact string length.

```lua
local counts = df:group_count_length_eq("team", "name", 3)
```

### `df:group_has_length_eq(keys, column, length [, name]) -> DataFrame`

Groups text rows and marks groups with a string of the exact length.

```lua
local marked = df:group_has_length_eq("team", "name", 3)
```

### `df:group_count_length_gt(keys, column, length [, name]) -> DataFrame`

Groups text rows and appends the count strictly longer than the given length.

```lua
local counts = df:group_count_length_gt("team", "name", 3)
```

### `df:group_count_length_lt(keys, column, length [, name]) -> DataFrame`

Groups text rows and appends the count strictly shorter than the given length.

```lua
local counts = df:group_count_length_lt("team", "name", 3)
```

### `df:group_has_length_gt(keys, column, length [, name]) -> DataFrame`

Groups text rows and marks groups with a string strictly longer than the given
length.

```lua
local marked = df:group_has_length_gt("team", "name", 3)
```

### `df:group_has_length_lt(keys, column, length [, name]) -> DataFrame`

Groups text rows and marks groups with a string strictly shorter than the given
length.

```lua
local marked = df:group_has_length_lt("team", "name", 3)
```

### `df:group_count_length_between(keys, column, min_length, max_length [, name]) -> DataFrame`

Groups text rows and appends the count within the inclusive length bounds.

```lua
local counts = df:group_count_length_between("team", "name", 3, 4)
```

### `df:group_has_length_between(keys, column, min_length, max_length [, name]) -> DataFrame`

Groups text rows and marks groups with a string within the inclusive length
bounds.

```lua
local marked = df:group_has_length_between("team", "name", 3, 4)
```

### `df:group_count_length_gte(keys, column, length [, name]) -> DataFrame`

Groups text rows and appends the count at least as long as the given length.

```lua
local counts = df:group_count_length_gte("team", "name", 3)
```

### `df:group_count_length_lte(keys, column, length [, name]) -> DataFrame`

Groups text rows and appends the count at most as long as the given length.

```lua
local counts = df:group_count_length_lte("team", "name", 3)
```

### `df:group_has_length_gte(keys, column, length [, name]) -> DataFrame`

Groups text rows and marks groups with a string at least as long as the given
length.

```lua
local marked = df:group_has_length_gte("team", "name", 3)
```

### `df:group_has_length_lte(keys, column, length [, name]) -> DataFrame`

Groups text rows and marks groups with a string at most as long as the given
length.

```lua
local marked = df:group_has_length_lte("team", "name", 3)
```

### `df:group_count_length_not_between(keys, column, min_length, max_length [, name]) -> DataFrame`

Groups text rows and appends the count outside the inclusive length bounds.

```lua
local counts = df:group_count_length_not_between("team", "name", 3, 3)
```

### `df:group_has_length_not_between(keys, column, min_length, max_length [, name]) -> DataFrame`

Groups text rows and marks groups with a string outside the inclusive length
bounds.

```lua
local marked = df:group_has_length_not_between("team", "name", 3, 3)
```

### `df:group_min_text(keys, column [, name]) -> DataFrame`

Groups text rows and appends the lexicographic minimum, named `name` (default
`"min_text"`).

```lua
local first = df:group_min_text("team", "name")
```

### `df:group_max_text(keys, column [, name]) -> DataFrame`

Groups text rows and appends the lexicographic maximum, named `name` (default
`"max_text"`).

```lua
local last = df:group_max_text("team", "name")
```

### `df:group_concat(keys, column, separator [, name]) -> DataFrame`

Groups text rows and concatenates non-null values with `separator`, named `name`
(default `"concat"`). The order inside a group may be nondeterministic.

```lua
local joined = df:group_concat("team", "name", ", ")
```

### `df:group_concat_distinct(keys, column, separator [, name]) -> DataFrame`

Like `group_concat`, but concatenates distinct non-null values. The default
output name is `"concat_distinct"`.

```lua
local joined = df:group_concat_distinct("team", "name", ", ")
```

### `df:group_count_blank(keys, column [, name]) -> DataFrame`

Groups text rows and counts empty or whitespace-only values, named `name`
(default `"count_blank"`). Nulls are not counted.

```lua
local blanks = df:group_count_blank("team", "name")
```

Keys must be non-empty, distinct, and existing. Text aggregates require `str`
columns; separators must be strings without NUL; output names must not collide
with group keys; closed frames are errors.

### `df:value_counts(columns [, options]) -> DataFrame`

Counts the distinct combinations of one or more key columns. The result keeps
the keys in the requested order and appends a `count` column. By default rows
are sorted by count descending, with ties ordered by the key columns for stable
output. `columns` is a single name or a non-empty contiguous list and is
required.

`options` is an optional table:

- `sort`: a boolean, default `true`. `false` returns the groups without an
  `ORDER BY`.
- `name`: the count column name, default `"count"`. It must be non-empty and
  must not collide with a grouping key.

```lua
local by_team = df:value_counts("team")
local by_team_active = df:value_counts({ "team", "active" })
local unsorted = df:value_counts("team", { sort = false, name = "n" })
```

Unknown option keys, non-boolean `sort`, invalid or colliding names, empty,
duplicate, unknown, or non-contiguous key lists, and closed frames are errors.

### `df:sum(column) -> number|nil`

Returns the scalar sum of one numeric column. Nulls are ignored; an empty
column or a column with no non-null values returns `polars.null`. Summing an
unsupported dtype is reported by Polars.

```lua
local total = df:sum("score")
```

### `df:sum_positive(column) -> number|nil`

Returns the sum of values greater than zero; other values and nulls contribute
zero.

```lua
local total = df:sum_positive("score")
```

### `df:sum_negative(column) -> number|nil`

Returns the sum of values less than zero; other values and nulls contribute
zero.

```lua
local total = df:sum_negative("score")
```

### `df:sum_abs(column) -> number|nil`

Returns the sum of absolute values.

```lua
local total = df:sum_abs("score")
```

### `df:sum_even(column) -> number|nil`

Returns the sum of even integer values.

```lua
local total = df:sum_even("score")
```

### `df:sum_odd(column) -> number|nil`

Returns the sum of odd integer values.

```lua
local total = df:sum_odd("score")
```

### `df:sum_above(column, threshold) -> number|nil`

Returns the sum of numeric values strictly above a finite threshold;
`polars.null` when none are present.

```lua
local total = df:sum_above("score", 5)
```

### `df:sum_below(column, threshold) -> number|nil`

Returns the sum of numeric values strictly below a finite threshold.

```lua
local total = df:sum_below("score", 5)
```

### `df:sum_between(column, lower, upper) -> number|nil`

Returns the sum of numeric values within the inclusive finite range.

```lua
local total = df:sum_between("score", 7, 10)
```

### `df:count_above(column, threshold) -> integer`

Returns the count of numeric values strictly above a finite threshold.

```lua
local count = df:count_above("score", 5)
```

### `df:count_below(column, threshold) -> integer`

Returns the count of numeric values strictly below a finite threshold.

```lua
local count = df:count_below("score", 5)
```

### `df:count_between(column, lower, upper) -> integer`

Returns the count of numeric values within the inclusive finite range.

```lua
local count = df:count_between("score", 7, 10)
```

### `df:has_between(column, lower, upper) -> boolean`

Reports whether any numeric value falls within the inclusive finite range.

```lua
local present = df:has_between("score", 7, 10)
```

### `df:count_not_between(column, lower, upper) -> integer`

Returns the count of numeric values outside the inclusive finite range.

```lua
local count = df:count_not_between("score", 7, 10)
```

### `df:has_not_between(column, lower, upper) -> boolean`

Reports whether any numeric value falls outside the inclusive finite range.

```lua
local present = df:has_not_between("score", 7, 10)
```

Non-numeric columns, non-integer parity inputs, non-finite thresholds, inverted
ranges, and closed frames are errors.

### `df:mean(column) -> number|nil`

Returns the scalar mean of one numeric column. Nulls are ignored; no values
returns `polars.null`.

```lua
local average = df:mean("score")
```

### `df:mean_positive(column) -> number|nil`

Returns the mean of positive values; `polars.null` when none are present.

```lua
local average = df:mean_positive("score")
```

### `df:mean_negative(column) -> number|nil`

Returns the mean of negative values; `polars.null` when none are present.

```lua
local average = df:mean_negative("score")
```

### `df:mean_abs(column) -> number|nil`

Returns the mean of absolute values.

```lua
local average = df:mean_abs("score")
```

### `df:mean_even(column) -> number|nil`

Returns the mean of even integer values; `polars.null` when none are present.

```lua
local average = df:mean_even("score")
```

### `df:mean_odd(column) -> number|nil`

Returns the mean of odd integer values; `polars.null` when none are present.

```lua
local average = df:mean_odd("score")
```

### `df:mean_above(column, threshold) -> number|nil`

Returns the mean of numeric values strictly above a finite threshold.

```lua
local average = df:mean_above("score", 5)
```

### `df:mean_between(column, lower, upper) -> number|nil`

Returns the mean of numeric values within the inclusive finite range.

```lua
local average = df:mean_between("score", 7, 10)
```

### `df:min_above(column, threshold) -> number|nil`

Returns the smallest numeric value strictly above a finite threshold.

```lua
local minimum = df:min_above("score", 5)
```

### `df:max_between(column, lower, upper) -> number|nil`

Returns the largest numeric value within the inclusive finite range.

```lua
local maximum = df:max_between("score", 7, 10)
```

### `df:std_above(column, threshold) -> number|nil`

Returns the sample standard deviation of numeric values strictly above a
finite threshold.

```lua
local deviation = df:std_above("score", 5)
```

### `df:std_between(column, lower, upper) -> number|nil`

Returns the sample standard deviation of numeric values within the inclusive
finite range.

```lua
local deviation = df:std_between("score", 7, 10)
```

### `df:var_above(column, threshold) -> number|nil`

Returns the sample variance of numeric values strictly above a finite
threshold.

```lua
local variance = df:var_above("score", 5)
```

### `df:var_between(column, lower, upper) -> number|nil`

Returns the sample variance of numeric values within the inclusive finite
range.

```lua
local variance = df:var_between("score", 7, 10)
```

### `df:median_between(column, lower, upper) -> number|nil`

Returns the median of numeric values within the inclusive finite range.

```lua
local middle = df:median_between("score", 7, 10)
```

Non-numeric columns, non-integer parity inputs, non-finite thresholds, inverted
ranges, and closed frames are errors.

### `df:min_positive(column) -> number|nil`

Returns the smallest positive value; `polars.null` when none are present.

```lua
local smallest = df:min_positive("score")
```

### `df:max_positive(column) -> number|nil`

Returns the largest positive value; `polars.null` when none are present.

```lua
local largest = df:max_positive("score")
```

### `df:min_negative(column) -> number|nil`

Returns the smallest negative value; `polars.null` when none are present.

```lua
local smallest = df:min_negative("score")
```

### `df:max_negative(column) -> number|nil`

Returns the largest negative value; `polars.null` when none are present.

```lua
local largest = df:max_negative("score")
```

### `df:min_abs(column) -> number|nil`

Returns the smallest absolute value; `polars.null` when no values are present.

```lua
local smallest = df:min_abs("score")
```

Non-numeric or unknown columns and closed frames are errors.

### `df:min(column) -> value|nil`

Returns the scalar minimum of one orderable column, including string columns.
No values returns `polars.null`.

```lua
local lowest = df:min("score")
local first_name = df:min("name")
```

### `df:max(column) -> value|nil`

Returns the scalar maximum of one orderable column, including string columns.
No values returns `polars.null`.

```lua
local highest = df:max("score")
local last_name = df:max("name")
```

### `df:count([column]) -> integer`

Without an argument returns the row count. With one column name returns the
number of non-null values in that column. An empty frame returns `0`.

```lua
local rows = df:count()
local scored = df:count("score")
```

### `df:std(column) -> number|nil`

Returns the sample standard deviation of one numeric column. Nulls are
ignored; no values returns `polars.null`.

```lua
local spread = df:std("score")
```

### `df:var(column) -> number|nil`

Returns the sample variance of one numeric column with the same null handling
as `std`.

```lua
local variance = df:var("score")
```

### `df:std_positive(column) -> number|nil`

Returns the sample standard deviation of positive values.

```lua
local deviation = df:std_positive("score")
```

### `df:var_positive(column) -> number|nil`

Returns the sample variance of positive values.

```lua
local variance = df:var_positive("score")
```

### `df:std_negative(column) -> number|nil`

Returns the sample standard deviation of negative values.

```lua
local deviation = df:std_negative("score")
```

### `df:var_negative(column) -> number|nil`

Returns the sample variance of negative values.

```lua
local variance = df:var_negative("score")
```

### `df:std_abs(column) -> number|nil`

Returns the sample standard deviation of absolute values.

```lua
local deviation = df:std_abs("score")
```

Non-numeric or unknown columns and closed frames are errors.

### `df:median(column) -> value|nil`

Returns the median of one orderable column. No values returns `polars.null`.

```lua
local middle = df:median("score")
```

### `df:median_positive(column) -> number|nil`

Returns the median of positive values; `polars.null` when none are present.

```lua
local middle = df:median_positive("score")
```

### `df:median_negative(column) -> number|nil`

Returns the median of negative values; `polars.null` when none are present.

```lua
local middle = df:median_negative("score")
```

### `df:median_abs(column) -> number|nil`

Returns the median of absolute values.

```lua
local middle = df:median_abs("score")
```

### `df:median_even(column) -> number|nil`

Returns the median of even integer values; `polars.null` when none are present.

```lua
local middle = df:median_even("score")
```

### `df:median_odd(column) -> number|nil`

Returns the median of odd integer values; `polars.null` when none are present.

```lua
local middle = df:median_odd("score")
```

Non-numeric columns, non-integer parity inputs, and closed frames are errors.

### `df:quantile(column, probability) -> number|nil`

Returns the continuous quantile for a probability in `[0, 1]` for one numeric
column. `0` and `1` return the minimum and maximum; no values returns
`polars.null`.

```lua
local median = df:quantile("score", 0.5)
local upper = df:quantile("score", 0.9)
```

Non-string, empty, or unknown column names, non-numeric or out-of-range
probabilities, and closed frames are errors. A Polars type error is surfaced
when an aggregate is not supported for the column's dtype.

### `df:q1(column) -> number|nil`

Returns the first quartile (`quantile 0.25`) of a numeric column.

```lua
local lower = df:q1("score")
```

### `df:q3(column) -> number|nil`

Returns the third quartile (`quantile 0.75`) of a numeric column.

```lua
local upper = df:q3("score")
```

### `df:percentile(column, probability) -> number|nil`

Alias for a continuous quantile probability in `[0, 1]`.

```lua
local median = df:percentile("score", 0.5)
```

### `df:min_max(column) -> table`

Returns `{ min = ..., max = ... }` for one numeric column. Empty or all-null
columns return `polars.null` for both fields.

```lua
local bounds = df:min_max("score")
```

### `df:range(column) -> number|nil`

Returns `max - min` for one numeric column, or `polars.null` when no numeric
bounds exist.

```lua
local spread = df:range("score")
```

### `df:midrange(column) -> number|nil`

Returns `(min + max) / 2` for one numeric column, or `polars.null` when no
numeric bounds exist.

```lua
local middle = df:midrange("score")
```

### `df:iqr(column) -> number|nil`

Returns the interquartile range (`Q3 - Q1`) for one numeric column, or
`polars.null` when quantiles are unavailable.

```lua
local spread = df:iqr("score")
```

### `df:five_number_summary(column) -> table`

Returns `{ min, q1, median, q3, max }` for one numeric column. Unavailable
values are `polars.null`.

```lua
local summary = df:five_number_summary("score")
```

Non-numeric or unknown columns, empty names, and closed frames are errors.

### `df:column_summary(column) -> table`

Returns `name`, `dtype`, `count` (non-null), `null_count`, and `n_unique`.
Numeric columns also include `mean`, `std`, `median`, `min`, and `max`; `str`,
`date`, and `datetime` columns include `min` and `max`.

```lua
local summary = df:column_summary("score")
```

### `df:numeric_summary(column) -> table`

Returns the summary fields for one numeric column, including `mean`, `std`,
`median`, `min`, and `max`.

```lua
local summary = df:numeric_summary("score")
```

### `df:string_summary(column) -> table`

Returns the summary fields for one `str` column, including `min` and `max`.

```lua
local summary = df:string_summary("name")
```

### `df:temporal_summary(column) -> table`

Returns the summary fields for one `date` or `datetime` column, including
`min` and `max`.

```lua
local summary = df:temporal_summary("day")
```

### `df:describe([columns]) -> table`

Returns an array of `column_summary` tables for every column, or only for the
selected name or name list.

```lua
local summaries = df:describe({ "team", "score" })
```

Wrong dtype families for the typed summaries, unknown or empty columns, unknown
`describe` selections, and closed frames are errors.

### `df:n_unique([column]) -> integer`

Without an argument returns the number of distinct full rows. With one column
name returns the number of distinct non-null values in that column.

```lua
local distinct_rows = df:n_unique()
local teams = df:n_unique("team")
```

### `df:has_nulls(column) -> boolean`

Reports whether a column contains at least one null.

```lua
local missing = df:has_nulls("note")
```

### `df:has_blank(column) -> boolean`

Reports whether a `str` column has empty or whitespace-only values.

```lua
local blanks = df:has_blank("note")
```

### `df:has_empty_string(column) -> boolean`

Reports whether a `str` column has exactly empty values.

```lua
local empty = df:has_empty_string("note")
```

### `df:has_not_empty_string(column) -> boolean`

Reports whether a `str` column has non-empty values.

```lua
local present = df:has_not_empty_string("note")
```

### `df:has_whitespace(column) -> boolean`

Reports whether a `str` column has non-empty whitespace-only values.

```lua
local spaces = df:has_whitespace("note")
```

### `df:has_duplicates() -> boolean`

Reports whether the frame has excess duplicate full rows.

```lua
local repeated = df:has_duplicates()
```

### `df:has_constant_columns() -> boolean`

Reports whether any column has at most one distinct non-null value.

```lua
local constants = df:has_constant_columns()
```

### `df:has_positive(column) -> boolean`

Reports whether a numeric column has values greater than zero.

```lua
local positive = df:has_positive("score")
```

### `df:has_negative(column) -> boolean`

Reports whether a numeric column has values less than zero.

```lua
local negative = df:has_negative("score")
```

### `df:has_zero(column) -> boolean`

Reports whether a numeric column has values equal to zero.

```lua
local zero = df:has_zero("score")
```

### `df:has_even(column) -> boolean`

Reports whether an integer column has even values.

```lua
local even = df:has_even("score")
```

### `df:has_odd(column) -> boolean`

Reports whether an integer column has odd values.

```lua
local odd = df:has_odd("score")
```

Non-string columns for the string checks, non-numeric columns, non-integer
parity inputs, and closed frames are errors.

### `df:has_integer_string(column) -> boolean`

Reports whether a string column has optionally signed integer values.

```lua
local integers = df:has_integer_string("value")
```

### `df:has_decimal_string(column) -> boolean`

Reports whether a string column has optionally signed decimal values.

```lua
local decimals = df:has_decimal_string("value")
```

### `df:has_hex_string(column) -> boolean`

Reports whether a string column has hexadecimal values.

```lua
local hex = df:has_hex_string("value")
```

### `df:has_uuid(column) -> boolean`

Reports whether a string column has canonical UUID-shaped values.

```lua
local ids = df:has_uuid("value")
```

### `df:has_email(column) -> boolean`

Reports whether a string column has simple email-shaped values.

```lua
local emails = df:has_email("value")
```

### `df:has_ipv4(column) -> boolean`

Reports whether a string column has IPv4-shaped values.

```lua
local addresses = df:has_ipv4("value")
```

### `df:has_url(column) -> boolean`

Reports whether a string column has scheme-based URL-shaped values.

```lua
local urls = df:has_url("value")
```

### `df:has_date_string(column) -> boolean`

Reports whether a string column has `YYYY-MM-DD` shaped values.

```lua
local dates = df:has_date_string("value")
```

### `df:has_time_string(column) -> boolean`

Reports whether a string column has `HH:MM` or `HH:MM:SS` shaped values.

```lua
local times = df:has_time_string("value")
```

### `df:has_datetime_string(column) -> boolean`

Reports whether a string column has date-and-time shaped values.

```lua
local stamps = df:has_datetime_string("value")
```

Non-string or unknown columns and closed frames are errors.

### `df:is_constant(column) -> boolean`

Reports whether a column has at most one distinct non-null value. Nulls are
ignored, so an empty or all-null column is constant.

```lua
local constant = df:is_constant("team")
```

### `df:null_fraction(column) -> number`

Returns the fraction of rows where the column is null. Empty frames return
`0`.

```lua
local ratio = df:null_fraction("note")
```

### `df:non_null_fraction(column) -> number`

Returns the fraction of rows where the column is non-null. Empty frames return
`0`.

```lua
local ratio = df:non_null_fraction("note")
```

### `df:total_null_count() -> integer`

Returns the total number of null cells across all columns.

```lua
local nulls = df:total_null_count()
```

### `df:has_any_nulls() -> boolean`

Reports whether any cell is null.

```lua
local missing = df:has_any_nulls()
```

### `df:has_no_nulls() -> boolean`

Reports whether no cell is null.

```lua
local clean = df:has_no_nulls()
```

### `df:columns_with_nulls() -> table`

Returns column names containing at least one null.

```lua
local columns = df:columns_with_nulls()
```

### `df:columns_without_nulls() -> table`

Returns column names containing no nulls.

```lua
local columns = df:columns_without_nulls()
```

### `df:count_rows_with_nulls() -> integer`

Counts rows containing at least one null.

```lua
local rows = df:count_rows_with_nulls()
```

### `df:count_complete_rows() -> integer`

Counts rows containing no nulls.

```lua
local rows = df:count_complete_rows()
```

### `df:filter_rows_with_nulls() -> DataFrame`

Keeps rows containing at least one null.

```lua
local partial = df:filter_rows_with_nulls()
```

### `df:filter_complete_rows() -> DataFrame`

Keeps rows containing no nulls.

```lua
local complete = df:filter_complete_rows()
```

### `df:row_null_counts() -> table`

Returns per-row null counts as a 1-based list.

```lua
local counts = df:row_null_counts()
```

### `df:row_null_count(index) -> integer`

Returns the null count of a 1-based row.

```lua
local count = df:row_null_count(1)
```

### `df:row_has_null(index) -> boolean`

Reports whether a 1-based row contains at least one null.

```lua
local partial = df:row_has_null(1)
```

### `df:row_is_complete(index) -> boolean`

Reports whether a 1-based row contains no nulls.

```lua
local complete = df:row_is_complete(1)
```

### `df:first_null_row() -> integer|nil`

Returns the first 1-based row index containing a null, or `polars.null`.

```lua
local first = df:first_null_row()
```

### `df:last_null_row() -> integer|nil`

Returns the last 1-based row index containing a null, or `polars.null`.

```lua
local last = df:last_null_row()
```

### `df:first_complete_row() -> integer|nil`

Returns the first 1-based row index containing no nulls, or `polars.null`.

```lua
local first = df:first_complete_row()
```

### `df:last_complete_row() -> integer|nil`

Returns the last 1-based row index containing no nulls, or `polars.null`.

```lua
local last = df:last_complete_row()
```

### `df:null_row_indices() -> table`

Returns a 1-based list of row indexes containing at least one null.

```lua
local indexes = df:null_row_indices()
```

### `df:complete_row_indices() -> table`

Returns a 1-based list of row indexes containing no nulls.

```lua
local indexes = df:complete_row_indices()
```

### `df:has_complete_rows() -> boolean`

Reports whether the frame has at least one complete row.

```lua
local present = df:has_complete_rows()
```

### `df:null_cell_at(column, index) -> boolean`

Reports whether a 1-based row cell in a non-empty column is null.

```lua
local missing = df:null_cell_at("score", 1)
```

### `df:null_columns_in_row(index) -> table`

Returns columns whose cell is null in a 1-based row.

```lua
local names = df:null_columns_in_row(1)
```

### `df:null_cell_indices() -> table`

Returns a 1-based list of `{ row, column }` pairs for null cells.

```lua
local cells = df:null_cell_indices()
```

### `df:first_null_cell() -> table|nil`

Returns the first null cell as `{ row, column }`, or `polars.null`.

```lua
local cell = df:first_null_cell()
```

### `df:last_null_cell() -> table|nil`

Returns the last null cell as `{ row, column }`, or `polars.null`.

```lua
local cell = df:last_null_cell()
```

### `df:complete_cell_count() -> integer`

Returns the number of non-null cells.

```lua
local cells = df:complete_cell_count()
```

### `df:null_cell_fraction() -> number`

Returns the fraction of cells that are null, or `0` for an empty frame.

```lua
local ratio = df:null_cell_fraction()
```

### `df:complete_cell_fraction() -> number`

Returns the fraction of cells that are non-null, or `0` for an empty frame.

```lua
local ratio = df:complete_cell_fraction()
```

### `df:null_positions_in_column(column) -> table`

Returns 1-based row positions where a non-empty column is null.

```lua
local positions = df:null_positions_in_column("score")
```

### `df:complete_positions_in_column(column) -> table`

Returns 1-based row positions where a non-empty column is non-null.

```lua
local positions = df:complete_positions_in_column("score")
```

### `df:column_null_count(column) -> integer`

Returns the number of null cells in a non-empty column.

```lua
local count = df:column_null_count("score")
```

### `df:column_complete_count(column) -> integer`

Returns the number of non-null cells in a non-empty column.

```lua
local count = df:column_complete_count("score")
```

### `df:first_null_position(column) -> integer|nil`

Returns the first 1-based null position in a column, or `polars.null`.

```lua
local position = df:first_null_position("score")
```

### `df:last_null_position(column) -> integer|nil`

Returns the last 1-based null position in a column, or `polars.null`.

```lua
local position = df:last_null_position("score")
```

### `df:first_complete_position(column) -> integer|nil`

Returns the first 1-based non-null position in a column, or `polars.null`.

```lua
local position = df:first_complete_position("score")
```

### `df:last_complete_position(column) -> integer|nil`

Returns the last 1-based non-null position in a column, or `polars.null`.

```lua
local position = df:last_complete_position("score")
```

### `df:is_column_complete(column) -> boolean`

Reports whether a non-empty column has no nulls.

```lua
local complete = df:is_column_complete("score")
```

### `df:is_column_all_null(column) -> boolean`

Reports whether a non-empty column contains only nulls. Empty frames return
`false`.

```lua
local empty = df:is_column_all_null("score")
```

### `df:first_all_null_column() -> string|nil`

Returns the first all-null column name, or `polars.null`.

```lua
local name = df:first_all_null_column()
```

### `df:last_all_null_column() -> string|nil`

Returns the last all-null column name, or `polars.null`.

```lua
local name = df:last_all_null_column()
```

### `df:filter_rows_with_nulls_in(columns) -> DataFrame`

Keeps rows containing a null in any selected column.

```lua
local partial = df:filter_rows_with_nulls_in({ "score" })
```

### `df:filter_complete_rows_in(columns) -> DataFrame`

Keeps rows containing no nulls in selected columns.

```lua
local complete = df:filter_complete_rows_in({ "score" })
```

### `df:count_rows_with_nulls_in(columns) -> integer`

Counts rows containing a null in any selected column.

```lua
local count = df:count_rows_with_nulls_in({ "score" })
```

### `df:count_complete_rows_in(columns) -> integer`

Counts rows containing no nulls in selected columns.

```lua
local count = df:count_complete_rows_in({ "score" })
```

### `df:row_null_counts_in(columns) -> table`

Returns per-row null counts over selected columns as a 1-based list.

```lua
local counts = df:row_null_counts_in({ "score" })
```

### `df:row_null_count_in(columns, index) -> integer`

Returns the null count of a 1-based row over selected columns.

```lua
local count = df:row_null_count_in({ "score" }, 1)
```

### `df:row_has_null_in(columns, index) -> boolean`

Reports whether a 1-based row has a null in selected columns.

```lua
local partial = df:row_has_null_in({ "score" }, 1)
```

### `df:row_is_complete_in(columns, index) -> boolean`

Reports whether a 1-based row has no nulls in selected columns.

```lua
local complete = df:row_is_complete_in({ "score" }, 1)
```

### `df:first_null_row_in(columns) -> integer|nil`

Returns the first 1-based row index with a null in selected columns.

```lua
local first = df:first_null_row_in({ "score" })
```

### `df:last_null_row_in(columns) -> integer|nil`

Returns the last 1-based row index with a null in selected columns.

```lua
local last = df:last_null_row_in({ "score" })
```

### `df:first_complete_row_in(columns) -> integer|nil`

Returns the first 1-based row index complete in selected columns.

```lua
local first = df:first_complete_row_in({ "score" })
```

### `df:last_complete_row_in(columns) -> integer|nil`

Returns the last 1-based row index complete in selected columns.

```lua
local last = df:last_complete_row_in({ "score" })
```

### `df:null_row_indices_in(columns) -> table`

Returns 1-based row indexes with a null in selected columns.

```lua
local indexes = df:null_row_indices_in({ "score" })
```

### `df:complete_row_indices_in(columns) -> table`

Returns 1-based row indexes complete in selected columns.

```lua
local indexes = df:complete_row_indices_in({ "score" })
```

### `df:has_complete_rows_in(columns) -> boolean`

Reports whether selected columns have at least one complete row.

```lua
local present = df:has_complete_rows_in({ "score" })
```

Empty or non-contiguous column lists, unknown columns, non-integer or
out-of-range 1-based row indexes, and closed frames are errors.

### `df:duplicate_row_count() -> integer`

Returns the row count minus the number of distinct full rows. This counts
excess duplicate rows, not every row that has a duplicate.

```lua
local excess = df:duplicate_row_count()
```

Non-string, empty, or unknown column names, and closed frames are errors.

### `df:first(column) -> value|nil`

Returns the first value in frame order for one column. An empty frame returns
`polars.null`.

```lua
local first_name = df:first("name")
```

### `df:last(column) -> value|nil`

Returns the last value in frame order for one column. An empty frame returns
`polars.null`.

```lua
local last_name = df:last("name")
```

### `df:column_values(column) -> table`

Returns all values of one column as an array in frame order.

```lua
local names = df:column_values("name")
```

### `df:distinct_values(column) -> table`

Returns distinct values in first-occurrence order.

```lua
local teams = df:distinct_values("team")
```

### `df:first_non_null(column) -> value|nil`

Returns the first non-null value in frame order, or `polars.null` when none
exists.

```lua
local first = df:first_non_null("note")
```

### `df:last_non_null(column) -> value|nil`

Returns the last non-null value in frame order, or `polars.null` when none
exists.

```lua
local last = df:last_non_null("note")
```

### `df:value_at(column, index) -> value|nil`

Returns one value at a 1-based or negative position (`-1` is the last row).

```lua
local second = df:value_at("name", 2)
local last = df:value_at("name", -1)
```

Non-string, empty, or unknown columns, zero or out-of-range positions, and
closed frames are errors.

### `df:row_values(index) -> table`

Returns one row as a table keyed by column name, at a 1-based or negative
position.

```lua
local first = df:row_values(1)
```

### `df:row_array(index) -> table`

Returns one row as an array in column order, at a 1-based or negative position.

```lua
local values = df:row_array(-1)
```

### `df:first_row_values() -> table|nil`

Returns the first row as a keyed table, or `nil` for an empty frame.

```lua
local first = df:first_row_values()
```

### `df:last_row_values() -> table|nil`

Returns the last row as a keyed table, or `nil` for an empty frame.

```lua
local last = df:last_row_values()
```

### `df:cell(row, column) -> value|nil`

Returns one cell at a 1-based or negative row position.

```lua
local name = df:cell(2, "name")
```

Zero, fractional, or out-of-range row positions, unknown or non-string columns,
and closed frames are errors.

### `df:row_number(column [, name]) -> DataFrame`

Appends a 1-based row number ordered ascending by one column, named `name`
(default `"row_number"`). Ties may receive arbitrary positions.

```lua
local numbered = df:row_number("score")
```

### `df:row_number_desc(column [, name]) -> DataFrame`

Appends a 1-based row number ordered descending by one column, named `name`
(default `"row_number_desc"`).

```lua
local numbered = df:row_number_desc("score")
```

### `df:group_row_number(keys, column [, name]) -> DataFrame`

Appends a 1-based row number within partitions defined by `keys`, ordered
ascending by `column`, named `name` (default `"group_row_number"`).

```lua
local numbered = df:group_row_number("team", "score")
```

### `df:group_row_number_desc(keys, column [, name]) -> DataFrame`

Appends a 1-based row number within partitions defined by `keys`, ordered
descending by `column`, named `name` (default `"group_row_number_desc"`).

```lua
local numbered = df:group_row_number_desc("team", "score")
```

### `df:row_number_by(columns [, name]) -> DataFrame`

Appends a 1-based row number ordered ascending by a name or list of columns,
named `name` (default `"row_number_by"`).

```lua
local numbered = df:row_number_by({ "team", "score" })
```

Empty, non-contiguous, duplicate, or unknown columns, colliding output names,
and closed frames are errors.

### `df:percent_rank(column [, name]) -> DataFrame`

Appends a 0..1 percent rank ordered ascending by one numeric column, named
`name` (default `"percent_rank"`). Ties may receive arbitrary ranks; a
one-row frame yields null.

```lua
local ranks = df:percent_rank("score")
```

### `df:group_sum_over(keys, column [, name]) -> DataFrame`

Appends the per-partition sum of one numeric column to every row, named `name`
(default `"group_sum_over"`).

```lua
local totals = df:group_sum_over("team", "score")
```

### `df:group_mean_over(keys, column [, name]) -> DataFrame`

Appends the per-partition mean of one numeric column to every row, named `name`
(default `"group_mean_over"`).

```lua
local averages = df:group_mean_over("team", "score")
```

### `df:group_min_over(keys, column [, name]) -> DataFrame`

Appends the per-partition minimum of one numeric column to every row, named
`name` (default `"group_min_over"`).

```lua
local lows = df:group_min_over("team", "score")
```

### `df:group_max_over(keys, column [, name]) -> DataFrame`

Appends the per-partition maximum of one numeric column to every row, named
`name` (default `"group_max_over"`).

```lua
local highs = df:group_max_over("team", "score")
```

Non-numeric or unknown columns, empty/unknown keys, colliding output names, and
closed frames are errors.

### `df:corr(left, right) -> number|nil`

Returns the Pearson correlation between two numeric columns. Both columns must
exist and have a numeric dtype; insufficient data returns `polars.null`.

```lua
local perfect = df:corr("score", "score")
```

Non-string, empty, unknown, or non-numeric column names and closed frames are
errors.

### `df:covar(left, right) -> number|nil`

Returns the sample covariance between two numeric columns. Both columns must
exist and be numeric; insufficient data returns `polars.null`.

```lua
local covariance = df:covar("score", "score")
```

### `df:covar_pop(left, right) -> number|nil`

Returns the population covariance between two numeric columns with the same
validation and null behavior as `covar`.

```lua
local population = df:covar_pop("score", "score")
```

### `df:product(column) -> number|nil`

Returns the product of one numeric column. An empty or all-null column returns
`polars.null`.

```lua
local product = df:product("score")
```

Non-string, empty, unknown, or non-numeric columns and closed frames are
errors.

### `df:any(column) -> boolean`

Returns true when at least one non-null value in a `bool` column is true.
Nulls are ignored; an empty or all-null column returns false.

```lua
local has_active = df:any("active")
```

### `df:all(column) -> boolean`

Returns true when every non-null value in a `bool` column is true. Nulls are
ignored; an empty or all-null column returns true.

```lua
local all_active = df:all("active")
```

Non-string, empty, unknown, or non-boolean columns and closed frames are
errors.

### `df:count_true(column) -> integer`

Counts true values in a `bool` column; nulls are ignored.

```lua
local truths = df:count_true("active")
```

### `df:count_false(column) -> integer`

Counts false values in a `bool` column; nulls are ignored.

```lua
local falses = df:count_false("active")
```

### `df:has_true(column) -> boolean`

Reports whether a `bool` column contains at least one true.

```lua
local has_true = df:has_true("active")
```

### `df:has_false(column) -> boolean`

Reports whether a `bool` column contains at least one false.

```lua
local has_false = df:has_false("active")
```

### `df:columns_with_true() -> table`

Returns `bool` column names containing at least one true.

```lua
local names = df:columns_with_true()
```

### `df:columns_with_false() -> table`

Returns `bool` column names containing at least one false.

```lua
local names = df:columns_with_false()
```

### `df:count_boolean_columns() -> integer`

Returns the number of `bool` columns.

```lua
local count = df:count_boolean_columns()
```

### `df:count_blank(column) -> integer`

Counts empty or whitespace-only strings; nulls are ignored.

```lua
local blanks = df:count_blank("note")
```

### `df:count_empty_string(column) -> integer`

Counts exactly empty strings; nulls are ignored.

```lua
local empty = df:count_empty_string("note")
```

### `df:count_not_empty_string(column) -> integer`

Counts non-empty strings; nulls are ignored.

```lua
local present = df:count_not_empty_string("note")
```

### `df:count_whitespace(column) -> integer`

Counts non-empty strings containing only whitespace; nulls are ignored.

```lua
local spaces = df:count_whitespace("note")
```

### `df:contains_space(column) -> boolean`

Reports whether any string contains an ASCII space.

```lua
local present = df:contains_space("note")
```

### `df:contains_tab(column) -> boolean`

Reports whether any string contains a tab character.

```lua
local present = df:contains_tab("note")
```

### `df:contains_newline(column) -> boolean`

Reports whether any string contains a newline character.

```lua
local present = df:contains_newline("note")
```

### `df:contains_carriage_return(column) -> boolean`

Reports whether any string contains a carriage-return character.

```lua
local present = df:contains_carriage_return("note")
```

### `df:contains_punctuation(column) -> boolean`

Reports whether any string contains ASCII punctuation.

```lua
local present = df:contains_punctuation("note")
```

### `df:contains_digit(column) -> boolean`

Reports whether any string contains an ASCII digit.

```lua
local present = df:contains_digit("note")
```

### `df:contains_letter(column) -> boolean`

Reports whether any string contains an ASCII letter.

```lua
local present = df:contains_letter("note")
```

### `df:contains_uppercase(column) -> boolean`

Reports whether any string contains an uppercase ASCII letter.

```lua
local present = df:contains_uppercase("note")
```

### `df:contains_lowercase(column) -> boolean`

Reports whether any string contains a lowercase ASCII letter.

```lua
local present = df:contains_lowercase("note")
```

### `df:contains_alphanumeric(column) -> boolean`

Reports whether any string contains an ASCII letter or digit.

```lua
local present = df:contains_alphanumeric("note")
```

### `df:count_has_letter(column) -> integer`

Counts strings containing an ASCII letter.

```lua
local count = df:count_has_letter("note")
```

### `df:count_has_alphanumeric(column) -> integer`

Counts strings containing an ASCII letter or digit.

```lua
local count = df:count_has_alphanumeric("note")
```

### `df:count_has_space(column) -> integer`

Counts strings containing an ASCII space.

```lua
local count = df:count_has_space("note")
```

### `df:count_has_tab(column) -> integer`

Counts strings containing a tab character.

```lua
local count = df:count_has_tab("note")
```

### `df:count_has_punctuation(column) -> integer`

Counts strings containing ASCII punctuation.

```lua
local count = df:count_has_punctuation("note")
```

### `df:count_has_newline(column) -> integer`

Counts strings containing a newline character.

```lua
local count = df:count_has_newline("note")
```

### `df:count_has_carriage_return(column) -> integer`

Counts strings containing a carriage-return character.

```lua
local count = df:count_has_carriage_return("note")
```

### `df:count_has_whitespace(column) -> integer`

Counts strings containing any ASCII whitespace character.

```lua
local count = df:count_has_whitespace("note")
```

### `df:count_has_control(column) -> integer`

Counts strings containing any ASCII control character.

```lua
local count = df:count_has_control("note")
```

### `df:count_printable_ascii(column) -> integer`

Counts strings composed only of printable ASCII characters.

```lua
local count = df:count_printable_ascii("note")
```

### `df:has_letter(column) -> boolean`

Reports whether any string contains an ASCII letter.

```lua
local present = df:has_letter("note")
```

### `df:has_alphanumeric(column) -> boolean`

Reports whether any string contains an ASCII letter or digit.

```lua
local present = df:has_alphanumeric("note")
```

### `df:has_punctuation(column) -> boolean`

Reports whether any string contains ASCII punctuation.

```lua
local present = df:has_punctuation("note")
```

### `df:has_control(column) -> boolean`

Reports whether any string contains an ASCII control character.

```lua
local present = df:has_control("note")
```

### `df:has_printable_ascii(column) -> boolean`

Reports whether any string is composed only of printable ASCII.

```lua
local present = df:has_printable_ascii("note")
```

### `df:count_positive(column) -> integer`

Counts numeric values greater than zero; nulls are ignored.

```lua
local positive = df:count_positive("score")
```

### `df:count_negative(column) -> integer`

Counts numeric values less than zero; nulls are ignored.

```lua
local negative = df:count_negative("score")
```

### `df:count_non_negative(column) -> integer`

Counts numeric values greater than or equal to zero; nulls are ignored.

```lua
local values = df:count_non_negative("score")
```

### `df:count_zero(column) -> integer`

Counts numeric values equal to zero; nulls are ignored.

```lua
local zeros = df:count_zero("score")
```

### `df:count_not_blank(column) -> integer`

Counts strings with at least one non-whitespace character; nulls are ignored.

```lua
local present = df:count_not_blank("note")
```

### `df:count_even(column) -> integer`

Counts even integer values; nulls are ignored.

```lua
local even = df:count_even("score")
```

### `df:count_odd(column) -> integer`

Counts odd integer values; nulls are ignored.

```lua
local odd = df:count_odd("score")
```

### `df:count_contains(column, needle) -> integer`

Counts strings containing the non-empty literal `needle`; nulls are ignored.

```lua
local matched = df:count_contains("name", "a")
```

### `df:count_starts_with(column, prefix) -> integer`

Counts strings starting with the non-empty literal `prefix`.

```lua
local matched = df:count_starts_with("name", "a")
```

### `df:count_ends_with(column, suffix) -> integer`

Counts strings ending with the non-empty literal `suffix`.

```lua
local matched = df:count_ends_with("name", "a")
```

### `df:has_contains(column, needle) -> boolean`

Reports whether any string contains the non-empty literal `needle`.

```lua
local present = df:has_contains("name", "a")
```

### `df:has_not_contains(column, needle) -> boolean`

Reports whether any string does not contain the non-empty literal `needle`.

```lua
local present = df:has_not_contains("name", "zz")
```

### `df:has_starts_with(column, prefix) -> boolean`

Reports whether any string starts with the non-empty literal `prefix`.

```lua
local present = df:has_starts_with("name", "a")
```

### `df:has_ends_with(column, suffix) -> boolean`

Reports whether any string ends with the non-empty literal `suffix`.

```lua
local present = df:has_ends_with("name", "a")
```

### `df:has_regex_match(column, pattern) -> boolean`

Reports whether any string matches the non-empty regular expression.

```lua
local present = df:has_regex_match("name", "^c")
```

### `df:has_like(column, pattern) -> boolean`

Reports whether any string matches the non-empty SQL `LIKE` pattern.

```lua
local present = df:has_like("name", "d%")
```

### `df:has_not_like(column, pattern) -> boolean`

Reports whether any string fails a SQL `LIKE` pattern.

```lua
local present = df:has_not_like("name", "z%")
```

### `df:count_not_contains(column, needle) -> integer`

Counts strings not containing the non-empty literal `needle`.

```lua
local matched = df:count_not_contains("name", "zz")
```

### `df:count_not_starts_with(column, prefix) -> integer`

Counts strings not starting with the non-empty literal `prefix`.

```lua
local matched = df:count_not_starts_with("name", "a")
```

### `df:count_not_ends_with(column, suffix) -> integer`

Counts strings not ending with the non-empty literal `suffix`.

```lua
local matched = df:count_not_ends_with("name", "a")
```

### `df:count_not_regex(column, pattern) -> integer`

Counts strings not matching the non-empty regular expression.

```lua
local matched = df:count_not_regex("name", "^a")
```

### `df:has_not_regex(column, pattern) -> boolean`

Reports whether any string fails the regular expression.

```lua
local present = df:has_not_regex("name", "z")
```

### `df:count_not_like(column, pattern) -> integer`

Counts strings not matching the non-empty SQL `LIKE` pattern.

```lua
local matched = df:count_not_like("name", "a%")
```

### `df:count_eq_ignore_case(column, value) -> integer`

Counts strings equal to a string literal, ignoring ASCII case.

```lua
local matched = df:count_eq_ignore_case("name", "ANA")
```

### `df:count_ne_ignore_case(column, value) -> integer`

Counts strings different from a string literal, ignoring ASCII case.

```lua
local matched = df:count_ne_ignore_case("name", "ANA")
```

### `df:count_contains_ignore_case(column, needle) -> integer`

Counts strings containing a non-empty literal, ignoring ASCII case.

```lua
local matched = df:count_contains_ignore_case("name", "A")
```

### `df:count_starts_with_ignore_case(column, prefix) -> integer`

Counts strings starting with a non-empty literal, ignoring ASCII case.

```lua
local matched = df:count_starts_with_ignore_case("name", "A")
```

### `df:count_ends_with_ignore_case(column, suffix) -> integer`

Counts strings ending with a non-empty literal, ignoring ASCII case.

```lua
local matched = df:count_ends_with_ignore_case("name", "A")
```

### `df:has_eq_ignore_case(column, value) -> boolean`

Reports whether any string equals a string literal, ignoring ASCII case.

```lua
local present = df:has_eq_ignore_case("name", "ANA")
```

### `df:has_ne_ignore_case(column, value) -> boolean`

Reports whether any string differs from a string literal, ignoring ASCII case.

```lua
local present = df:has_ne_ignore_case("name", "ANA")
```

### `df:has_contains_ignore_case(column, needle) -> boolean`

Reports whether any string contains a non-empty literal, ignoring ASCII case.

```lua
local present = df:has_contains_ignore_case("name", "A")
```

### `df:has_starts_with_ignore_case(column, prefix) -> boolean`

Reports whether any string starts with a non-empty literal, ignoring ASCII
case.

```lua
local present = df:has_starts_with_ignore_case("name", "A")
```

### `df:has_ends_with_ignore_case(column, suffix) -> boolean`

Reports whether any string ends with a non-empty literal, ignoring ASCII case.

```lua
local present = df:has_ends_with_ignore_case("name", "A")
```

### `df:count_not_contains_ignore_case(column, needle) -> integer`

Counts strings not containing a non-empty literal, ignoring ASCII case.

```lua
local matched = df:count_not_contains_ignore_case("name", "A")
```

### `df:count_not_starts_with_ignore_case(column, prefix) -> integer`

Counts strings not starting with a non-empty literal, ignoring ASCII case.

```lua
local matched = df:count_not_starts_with_ignore_case("name", "A")
```

### `df:count_not_ends_with_ignore_case(column, suffix) -> integer`

Counts strings not ending with a non-empty literal, ignoring ASCII case.

```lua
local matched = df:count_not_ends_with_ignore_case("name", "A")
```

### `df:count_like(column, pattern) -> integer`

Counts strings matching a SQL `LIKE` pattern.

```lua
local matched = df:count_like("name", "a%")
```

### `df:count_like_ignore_case(column, pattern) -> integer`

Counts strings matching a non-empty SQL `LIKE` pattern, ignoring ASCII case via
`ILIKE`.

```lua
local matched = df:count_like_ignore_case("name", "A%")
```

### `df:count_not_like_ignore_case(column, pattern) -> integer`

Counts strings not matching a non-empty SQL `LIKE` pattern, ignoring ASCII case
via `ILIKE`.

```lua
local matched = df:count_not_like_ignore_case("name", "A%")
```

### `df:has_not_contains_ignore_case(column, needle) -> boolean`

Reports whether any string contains no occurrence of a non-empty literal,
ignoring ASCII case.

```lua
local present = df:has_not_contains_ignore_case("name", "A")
```

### `df:has_not_starts_with_ignore_case(column, prefix) -> boolean`

Reports whether any string does not start with a non-empty literal, ignoring
ASCII case.

```lua
local present = df:has_not_starts_with_ignore_case("name", "A")
```

### `df:has_not_ends_with_ignore_case(column, suffix) -> boolean`

Reports whether any string does not end with a non-empty literal, ignoring
ASCII case.

```lua
local present = df:has_not_ends_with_ignore_case("name", "A")
```

### `df:has_like_ignore_case(column, pattern) -> boolean`

Reports whether any string matches a non-empty SQL `LIKE` pattern, ignoring
ASCII case via `ILIKE`.

```lua
local present = df:has_like_ignore_case("name", "A%")
```

### `df:has_not_like_ignore_case(column, pattern) -> boolean`

Reports whether any string fails a non-empty SQL `LIKE` pattern, ignoring ASCII
case via `ILIKE`.

```lua
local present = df:has_not_like_ignore_case("name", "A%")
```

### `df:count_contains_any_ignore_case(column, values) -> integer`

Counts strings containing any listed literal, ignoring ASCII case.

```lua
local matched = df:count_contains_any_ignore_case("name", { "A", "O" })
```

### `df:count_not_contains_any_ignore_case(column, values) -> integer`

Counts strings containing none of the listed literals, ignoring ASCII case.

```lua
local matched = df:count_not_contains_any_ignore_case("name", { "A" })
```

### `df:count_starts_with_any_ignore_case(column, values) -> integer`

Counts strings starting with any listed prefix, ignoring ASCII case.

```lua
local matched = df:count_starts_with_any_ignore_case("name", { "A", "B" })
```

### `df:count_ends_with_any_ignore_case(column, values) -> integer`

Counts strings ending with any listed suffix, ignoring ASCII case.

```lua
local matched = df:count_ends_with_any_ignore_case("name", { "A", "O" })
```

### `df:count_like_any_ignore_case(column, patterns) -> integer`

Counts strings matching any listed SQL `LIKE` pattern, ignoring ASCII case via
`ILIKE`.

```lua
local matched = df:count_like_any_ignore_case("name", { "C%", "D%" })
```

### `df:count_contains_all(column, values) -> integer`

Counts strings containing every listed literal.

```lua
local matched = df:count_contains_all("name", { "a", "i" })
```

### `df:count_not_contains_all(column, values) -> integer`

Counts strings that do not contain every listed literal.

```lua
local matched = df:count_not_contains_all("name", { "a", "i" })
```

### `df:count_contains_all_ignore_case(column, values) -> integer`

Counts strings containing every listed literal, ignoring ASCII case.

```lua
local matched = df:count_contains_all_ignore_case("name", { "A", "I" })
```

### `df:count_not_contains_all_ignore_case(column, values) -> integer`

Counts strings that do not contain every listed literal, ignoring ASCII case.

```lua
local matched = df:count_not_contains_all_ignore_case("name", { "A", "I" })
```

### `df:has_contains_all(column, values) -> boolean`

Reports whether any string contains every listed literal.

```lua
local present = df:has_contains_all("name", { "a", "i" })
```

### `df:count_not_alpha(column) -> integer`

Counts strings not containing only ASCII letters.

```lua
local matched = df:count_not_alpha("name")
```

### `df:count_not_uppercase(column) -> integer`

Counts strings that are not uppercase.

```lua
local matched = df:count_not_uppercase("name")
```

### `df:count_not_lowercase(column) -> integer`

Counts strings that are not lowercase.

```lua
local matched = df:count_not_lowercase("name")
```

### `df:count_not_has_uppercase(column) -> integer`

Counts strings without uppercase characters.

```lua
local matched = df:count_not_has_uppercase("name")
```

### `df:count_not_has_digit(column) -> integer`

Counts strings without ASCII digits.

```lua
local matched = df:count_not_has_digit("name")
```

### `df:count_regex(column, pattern) -> integer`

Counts strings matching the non-empty regular expression `pattern`.

```lua
local matched = df:count_regex("name", "^a")
```

### `df:count_alpha(column) -> integer`

Counts strings containing only ASCII letters.

```lua
local alpha = df:count_alpha("name")
```

### `df:count_uppercase(column) -> integer`

Counts uppercase strings with at least one cased character.

```lua
local upper = df:count_uppercase("name")
```

### `df:count_lowercase(column) -> integer`

Counts lowercase strings with at least one cased character.

```lua
local lower = df:count_lowercase("name")
```

### `df:count_has_uppercase(column) -> integer`

Counts strings containing at least one uppercase character.

```lua
local mixed = df:count_has_uppercase("name")
```

### `df:count_has_lowercase(column) -> integer`

Counts strings containing at least one lowercase character.

```lua
local mixed = df:count_has_lowercase("name")
```

### `df:count_has_digit(column) -> integer`

Counts strings containing at least one ASCII digit.

```lua
local numbered = df:count_has_digit("name")
```

### `df:count_integer_string(column) -> integer`

Counts optionally signed decimal integer strings.

```lua
local integers = df:count_integer_string("value")
```

### `df:count_decimal_string(column) -> integer`

Counts optionally signed decimal strings.

```lua
local decimals = df:count_decimal_string("value")
```

### `df:count_hex_string(column) -> integer`

Counts hexadecimal strings.

```lua
local hex = df:count_hex_string("value")
```

### `df:count_uuid(column) -> integer`

Counts canonical UUID-shaped strings.

```lua
local ids = df:count_uuid("value")
```

### `df:count_email(column) -> integer`

Counts simple `local@domain.tld` shaped strings.

```lua
local emails = df:count_email("value")
```

### `df:count_ipv4(column) -> integer`

Counts dotted-quad IPv4-shaped strings with octets in `0..255`.

```lua
local addresses = df:count_ipv4("value")
```

### `df:count_url(column) -> integer`

Counts scheme-based URL-shaped strings.

```lua
local urls = df:count_url("value")
```

### `df:count_date_string(column) -> integer`

Counts `YYYY-MM-DD` shaped strings.

```lua
local dates = df:count_date_string("value")
```

### `df:count_time_string(column) -> integer`

Counts `HH:MM` or `HH:MM:SS` shaped strings.

```lua
local times = df:count_time_string("value")
```

### `df:count_datetime_string(column) -> integer`

Counts date-and-time shaped strings separated by `T` or space.

```lua
local stamps = df:count_datetime_string("value")
```

Non-string or unknown columns and closed frames are errors.

### `df:replace(old, new, columns) -> DataFrame`

Replaces scalar `old` values with scalar `new` in the selected columns. Each
value must be a finite number, string, or boolean; strings are SQL-escaped and
NUL is rejected. `columns` is a required name or non-empty contiguous list.
Nulls are not matched; use `fill_null` for nulls. Unselected columns and the
input frame are preserved.

```lua
local renamed = df:replace("red", "RED", "team")
local rescored = df:replace(10, 0, { "score" })
```

A missing or malformed column list, a non-scalar value, a type mismatch
reported by Polars, and closed frames are errors.

### `df:filter_in(column, values) -> DataFrame`

Keeps rows whose column equals one of a non-empty contiguous list of scalar
values. Values may be finite numbers, strings, or booleans. Null column values
do not match. The input frame is unchanged.

```lua
local red_or_blue = df:filter_in("team", { "red", "blue" })
local middle = df:filter_in("score", { 7, 9 })
```

### `df:filter_not_in(column, values) -> DataFrame`

Drops rows whose column equals one of the listed scalar values, using the same
value validation as `filter_in`.

```lua
local other = df:filter_not_in("team", { "red" })
```

Malformed, empty, or non-contiguous value lists, non-scalar entries, unknown
columns, type mismatches reported by Polars, and closed frames are errors.

### `df:filter_true(column) -> DataFrame`

Keeps rows where a `bool` column is true. Null values are not kept.

```lua
local active = df:filter_true("active")
```

### `df:filter_false(column) -> DataFrame`

Keeps rows where a `bool` column is false. Null values are not kept.

```lua
local inactive = df:filter_false("active")
```

### `df:filter_bool(column, value) -> DataFrame`

Keeps rows where a `bool` column equals a boolean `value`.

```lua
local active = df:filter_bool("active", true)
```

### `df:filter_not_true(column) -> DataFrame`

Keeps rows where a `bool` column is not true (false).

```lua
local inactive = df:filter_not_true("active")
```

### `df:filter_not_false(column) -> DataFrame`

Keeps rows where a `bool` column is not false (true).

```lua
local active = df:filter_not_false("active")
```

### `df:filter_true_or_null(column) -> DataFrame`

Keeps rows where a `bool` column is true or null.

```lua
local rows = df:filter_true_or_null("active")
```

### `df:filter_false_or_null(column) -> DataFrame`

Keeps rows where a `bool` column is false or null.

```lua
local rows = df:filter_false_or_null("active")
```

### `df:filter_null(column) -> DataFrame`

Keeps rows where the column is null. Any column dtype is accepted.

```lua
local missing = df:filter_null("note")
```

### `df:filter_not_null(column) -> DataFrame`

Keeps rows where the column is not null. Any column dtype is accepted.

```lua
local present = df:filter_not_null("note")
```

### `df:filter_between(column, lower, upper) -> DataFrame`

Keeps rows where a numeric column is within the inclusive `[lower, upper]`
range. Bounds must be finite and `lower <= upper`.

```lua
local middle = df:filter_between("score", 7, 10)
```

### `df:filter_not_between(column, lower, upper) -> DataFrame`

Keeps rows where a numeric column is outside the inclusive `[lower, upper]`
range.

```lua
local outside = df:filter_not_between("score", 7, 10)
```

Non-Boolean columns for `filter_true`/`filter_false`, non-numeric ranges,
inverted bounds, unknown columns, and closed frames are errors.

### `df:filter_eq(column, value) -> DataFrame`

Keeps rows equal to a finite number, string, or Boolean scalar. Null values are
not matched.

```lua
local tens = df:filter_eq("score", 10)
```

### `df:filter_ne(column, value) -> DataFrame`

Keeps rows different from a finite number, string, or Boolean scalar. Null
values are not matched.

```lua
local others = df:filter_ne("score", 10)
```

### `df:filter_less(column, value) -> DataFrame`

Keeps rows less than a finite number, string, or Boolean scalar.

```lua
local lower = df:filter_less("score", 10)
```

### `df:filter_less_equal(column, value) -> DataFrame`

Keeps rows less than or equal to a finite number, string, or Boolean scalar.

```lua
local lower_or_equal = df:filter_less_equal("score", 9)
```

### `df:filter_greater(column, value) -> DataFrame`

Keeps rows greater than a finite number, string, or Boolean scalar.

```lua
local higher = df:filter_greater("score", 7)
```

Non-string or unknown columns, non-scalar values, NUL strings, and closed
frames are errors.

### `df:filter_greater_equal(column, value) -> DataFrame`

Keeps rows greater than or equal to a finite number, string, or Boolean scalar.

```lua
local higher_or_equal = df:filter_greater_equal("score", 9)
```

### `df:filter_contains(column, needle) -> DataFrame`

Keeps rows where a `str` column contains the non-empty literal `needle`. Null
values are not matched.

```lua
local matching = df:filter_contains("name", "n")
```

### `df:filter_starts_with(column, prefix) -> DataFrame`

Keeps rows where a `str` column starts with the non-empty literal `prefix`.

```lua
local matching = df:filter_starts_with("name", "a")
```

### `df:filter_ends_with(column, suffix) -> DataFrame`

Keeps rows where a `str` column ends with the non-empty literal `suffix`.

```lua
local matching = df:filter_ends_with("name", "o")
```

### `df:filter_like(column, pattern) -> DataFrame`

Keeps rows where a `str` column matches the SQL `LIKE` `pattern`. `%` and `_`
are wildcards and the match is case-sensitive.

```lua
local matching = df:filter_like("name", "a%")
```

Non-string or unknown columns, empty or non-string literals, non-string
patterns, NUL strings, and closed frames are errors.

### `df:filter_not_contains(column, needle) -> DataFrame`

Keeps rows where a `str` column does not contain the non-empty literal
`needle`. Null values are not matched.

```lua
local matching = df:filter_not_contains("name", "n")
```

### `df:filter_not_starts_with(column, prefix) -> DataFrame`

Keeps rows where a `str` column does not start with the non-empty literal
`prefix`.

```lua
local matching = df:filter_not_starts_with("name", "a")
```

### `df:filter_not_ends_with(column, suffix) -> DataFrame`

Keeps rows where a `str` column does not end with the non-empty literal
`suffix`.

```lua
local matching = df:filter_not_ends_with("name", "o")
```

### `df:filter_not_like(column, pattern) -> DataFrame`

Keeps rows where a `str` column does not match the SQL `LIKE` `pattern`.

```lua
local matching = df:filter_not_like("name", "a%")
```

### `df:filter_like_ignore_case(column, pattern) -> DataFrame`

Keeps rows matching a SQL `LIKE` pattern, ignoring ASCII case.

```lua
local matching = df:filter_like_ignore_case("name", "A%")
```

### `df:filter_not_like_ignore_case(column, pattern) -> DataFrame`

Keeps rows not matching a SQL `LIKE` pattern, ignoring ASCII case.

```lua
local matching = df:filter_not_like_ignore_case("name", "A%")
```

### `df:filter_eq_ignore_case(column, value) -> DataFrame`

Keeps rows equal to a string literal, ignoring ASCII case.

```lua
local matching = df:filter_eq_ignore_case("name", "ANA")
```

### `df:filter_ne_ignore_case(column, value) -> DataFrame`

Keeps rows different from a string literal, ignoring ASCII case.

```lua
local matching = df:filter_ne_ignore_case("name", "ANA")
```

### `df:filter_contains_ignore_case(column, needle) -> DataFrame`

Keeps rows containing a non-empty literal, ignoring ASCII case.

```lua
local matching = df:filter_contains_ignore_case("name", "A")
```

### `df:filter_not_contains_ignore_case(column, needle) -> DataFrame`

Keeps rows not containing a non-empty literal, ignoring ASCII case.

```lua
local matching = df:filter_not_contains_ignore_case("name", "A")
```

### `df:filter_starts_with_ignore_case(column, prefix) -> DataFrame`

Keeps rows starting with a non-empty literal, ignoring ASCII case.

```lua
local matching = df:filter_starts_with_ignore_case("name", "A")
```

### `df:filter_not_starts_with_ignore_case(column, prefix) -> DataFrame`

Keeps rows not starting with a non-empty literal, ignoring ASCII case.

```lua
local matching = df:filter_not_starts_with_ignore_case("name", "A")
```

### `df:filter_ends_with_ignore_case(column, suffix) -> DataFrame`

Keeps rows ending with a non-empty literal, ignoring ASCII case.

```lua
local matching = df:filter_ends_with_ignore_case("name", "A")
```

### `df:filter_not_ends_with_ignore_case(column, suffix) -> DataFrame`

Keeps rows not ending with a non-empty literal, ignoring ASCII case.

```lua
local matching = df:filter_not_ends_with_ignore_case("name", "A")
```

### `df:filter_blank(column) -> DataFrame`

Keeps rows where a `str` column is empty or whitespace-only. Null values are
not matched.

```lua
local blanks = df:filter_blank("name")
```

Non-string or unknown columns, empty or non-string literals, non-string
patterns, and closed frames are errors.

### `df:filter_not_blank(column) -> DataFrame`

Keeps rows where a `str` column is not empty and not whitespace-only. Null
values are not matched.

```lua
local non_blank = df:filter_not_blank("name")
```

### `df:filter_empty_string(column) -> DataFrame`

Keeps rows where a `str` column is exactly empty.

```lua
local empty = df:filter_empty_string("name")
```

### `df:filter_not_empty_string(column) -> DataFrame`

Keeps rows where a `str` column is not empty.

```lua
local nonempty = df:filter_not_empty_string("name")
```

### `df:filter_has_whitespace(column) -> DataFrame`

Keeps rows whose string contains whitespace.

```lua
local matched = df:filter_has_whitespace("note")
```

### `df:filter_not_has_whitespace(column) -> DataFrame`

Keeps rows whose string contains no whitespace.

```lua
local matched = df:filter_not_has_whitespace("note")
```

### `df:filter_equals_ignore_case(column, value) -> DataFrame`

Keeps rows equal to a literal, ignoring ASCII case.

```lua
local matched = df:filter_equals_ignore_case("name", "ANA")
```

### `df:filter_not_equals_ignore_case(column, value) -> DataFrame`

Keeps rows different from a literal, ignoring ASCII case.

```lua
local matched = df:filter_not_equals_ignore_case("name", "ANA")
```

### `df:filter_equals(column, value) -> DataFrame`

Keeps rows equal to a literal.

```lua
local matched = df:filter_equals("name", "ana")
```

### `df:filter_not_equals(column, value) -> DataFrame`

Keeps rows different from a literal.

```lua
local matched = df:filter_not_equals("name", "ana")
```

### `df:count_equals(column, value) -> integer`

Counts strings equal to a literal.

```lua
local count = df:count_equals("name", "ana")
```

### `df:count_not_equals(column, value) -> integer`

Counts strings different from a literal.

```lua
local count = df:count_not_equals("name", "ana")
```

### `df:has_equals(column, value) -> boolean`

Reports whether any string equals a literal.

```lua
local present = df:has_equals("name", "ana")
```

### `df:has_not_equals(column, value) -> boolean`

Reports whether any string differs from a literal.

```lua
local present = df:has_not_equals("name", "zz")
```

### `df:filter_not_eq(column, value) -> DataFrame`

Keeps rows whose `str` column differs from a literal.

```lua
local matched = df:filter_not_eq("name", "ana")
```

### `df:count_eq(column, value) -> integer`

Counts strings equal to a literal.

```lua
local count = df:count_eq("name", "ana")
```

### `df:count_not_eq(column, value) -> integer`

Counts strings different from a literal.

```lua
local count = df:count_not_eq("name", "ana")
```

### `df:has_eq(column, value) -> boolean`

Reports whether any string equals a literal.

```lua
local present = df:has_eq("name", "ana")
```

### `df:has_not_eq(column, value) -> boolean`

Reports whether any string differs from a literal.

```lua
local present = df:has_not_eq("name", "ana")
```

### `df:count_equals_ignore_case(column, value) -> integer`

Counts strings equal to a literal, ignoring ASCII case.

```lua
local count = df:count_equals_ignore_case("name", "ANA")
```

### `df:count_not_equals_ignore_case(column, value) -> integer`

Counts strings different from a literal, ignoring ASCII case.

```lua
local count = df:count_not_equals_ignore_case("name", "ANA")
```

### `df:has_equals_ignore_case(column, value) -> boolean`

Reports whether any string equals a literal, ignoring ASCII case.

```lua
local present = df:has_equals_ignore_case("name", "ANA")
```

### `df:has_not_equals_ignore_case(column, value) -> boolean`

Reports whether any string differs from a literal, ignoring ASCII case.

```lua
local present = df:has_not_equals_ignore_case("name", "ANA")
```

### `df:filter_has_space(column) -> DataFrame`

Keeps rows whose string contains an ASCII space.

```lua
local marked = df:filter_has_space("note")
```

### `df:filter_has_tab(column) -> DataFrame`

Keeps rows whose string contains a tab character.

```lua
local marked = df:filter_has_tab("note")
```

### `df:filter_has_newline(column) -> DataFrame`

Keeps rows whose string contains a newline character.

```lua
local marked = df:filter_has_newline("note")
```

### `df:filter_has_carriage_return(column) -> DataFrame`

Keeps rows whose string contains a carriage-return character.

```lua
local matched = df:filter_has_carriage_return("note")
```

### `df:filter_not_has_carriage_return(column) -> DataFrame`

Keeps rows whose string contains no carriage-return character.

```lua
local matched = df:filter_not_has_carriage_return("note")
```

### `df:filter_has_control(column) -> DataFrame`

Keeps rows whose string contains an ASCII control character.

```lua
local marked = df:filter_has_control("note")
```

### `df:filter_has_punctuation(column) -> DataFrame`

Keeps rows whose string contains ASCII punctuation.

```lua
local marked = df:filter_has_punctuation("note")
```

### `df:filter_not_has_space(column) -> DataFrame`

Keeps rows whose string contains no ASCII space.

```lua
local marked = df:filter_not_has_space("note")
```

### `df:filter_not_has_tab(column) -> DataFrame`

Keeps rows whose string contains no tab character.

```lua
local marked = df:filter_not_has_tab("note")
```

### `df:filter_not_has_newline(column) -> DataFrame`

Keeps rows whose string contains no newline character.

```lua
local marked = df:filter_not_has_newline("note")
```

### `df:filter_not_has_control(column) -> DataFrame`

Keeps rows whose string contains no ASCII control character.

```lua
local marked = df:filter_not_has_control("note")
```

### `df:filter_not_has_punctuation(column) -> DataFrame`

Keeps rows whose string contains no ASCII punctuation.

```lua
local marked = df:filter_not_has_punctuation("note")
```

### `df:filter_contains_digit(column) -> DataFrame`

Keeps rows whose string contains an ASCII digit.

```lua
local marked = df:filter_contains_digit("note")
```

### `df:filter_contains_letter(column) -> DataFrame`

Keeps rows whose string contains an ASCII letter.

```lua
local marked = df:filter_contains_letter("note")
```

### `df:filter_contains_uppercase(column) -> DataFrame`

Keeps rows whose string contains an uppercase ASCII letter.

```lua
local marked = df:filter_contains_uppercase("note")
```

### `df:filter_contains_lowercase(column) -> DataFrame`

Keeps rows whose string contains a lowercase ASCII letter.

```lua
local marked = df:filter_contains_lowercase("note")
```

### `df:filter_contains_alphanumeric(column) -> DataFrame`

Keeps rows whose string contains an ASCII letter or digit.

```lua
local marked = df:filter_contains_alphanumeric("note")
```

### `df:filter_not_contains_digit(column) -> DataFrame`

Keeps rows whose string contains no ASCII digit.

```lua
local marked = df:filter_not_contains_digit("note")
```

### `df:filter_not_contains_letter(column) -> DataFrame`

Keeps rows whose string contains no ASCII letter.

```lua
local marked = df:filter_not_contains_letter("note")
```

### `df:filter_not_contains_uppercase(column) -> DataFrame`

Keeps rows whose string contains no uppercase ASCII letter.

```lua
local marked = df:filter_not_contains_uppercase("note")
```

### `df:filter_not_contains_lowercase(column) -> DataFrame`

Keeps rows whose string contains no lowercase ASCII letter.

```lua
local marked = df:filter_not_contains_lowercase("note")
```

### `df:filter_not_contains_alphanumeric(column) -> DataFrame`

Keeps rows whose string contains no ASCII letter or digit.

```lua
local marked = df:filter_not_contains_alphanumeric("note")
```

### `df:filter_regex(column, pattern) -> DataFrame`

Keeps rows where a `str` column matches the non-empty regular expression
`pattern`.

```lua
local matching = df:filter_regex("name", "^a")
```

### `df:filter_not_regex(column, pattern) -> DataFrame`

Keeps rows where a `str` column does not match the non-empty regular expression
`pattern`.

```lua
local other = df:filter_not_regex("name", "^a")
```

### `df:filter_contains_any(column, values) -> DataFrame`

Keeps rows containing any non-empty literal from `values`.

```lua
local marked = df:filter_contains_any("name", { "an", "io" })
```

### `df:filter_not_contains_any(column, values) -> DataFrame`

Keeps rows containing none of the listed literals.

```lua
local marked = df:filter_not_contains_any("name", { "zz" })
```

### `df:filter_contains_all(column, values) -> DataFrame`

Keeps rows containing every listed literal.

```lua
local marked = df:filter_contains_all("name", { "a", "i" })
```

### `df:filter_not_contains_all(column, values) -> DataFrame`

Keeps rows that do not contain every listed literal.

```lua
local marked = df:filter_not_contains_all("name", { "a", "i" })
```

### `df:filter_starts_with_any(column, values) -> DataFrame`

Keeps rows starting with any listed prefix.

```lua
local marked = df:filter_starts_with_any("name", { "a", "e" })
```

### `df:filter_not_starts_with_any(column, values) -> DataFrame`

Keeps rows starting with none of the listed prefixes.

```lua
local marked = df:filter_not_starts_with_any("name", { "a", "b" })
```

### `df:filter_ends_with_any(column, values) -> DataFrame`

Keeps rows ending with any listed suffix.

```lua
local marked = df:filter_ends_with_any("name", { "a", "o" })
```

### `df:filter_not_ends_with_any(column, values) -> DataFrame`

Keeps rows ending with none of the listed suffixes.

```lua
local marked = df:filter_not_ends_with_any("name", { "a" })
```

### `df:filter_like_any(column, patterns) -> DataFrame`

Keeps rows matching any listed SQL `LIKE` pattern.

```lua
local marked = df:filter_like_any("name", { "a%", "c%" })
```

### `df:filter_not_like_any(column, patterns) -> DataFrame`

Keeps rows matching none of the listed SQL `LIKE` patterns.

```lua
local marked = df:filter_not_like_any("name", { "a%", "b%" })
```

### `df:filter_contains_any_ignore_case(column, values) -> DataFrame`

Keeps rows containing any listed literal, ignoring ASCII case.

```lua
local marked = df:filter_contains_any_ignore_case("name", { "A", "O" })
```

### `df:filter_not_contains_any_ignore_case(column, values) -> DataFrame`

Keeps rows containing none of the listed literals, ignoring ASCII case.

```lua
local marked = df:filter_not_contains_any_ignore_case("name", { "A" })
```

### `df:filter_starts_with_any_ignore_case(column, values) -> DataFrame`

Keeps rows starting with any listed prefix, ignoring ASCII case.

```lua
local marked = df:filter_starts_with_any_ignore_case("name", { "A", "B" })
```

### `df:filter_ends_with_any_ignore_case(column, values) -> DataFrame`

Keeps rows ending with any listed suffix, ignoring ASCII case.

```lua
local marked = df:filter_ends_with_any_ignore_case("name", { "A", "O" })
```

### `df:filter_like_any_ignore_case(column, patterns) -> DataFrame`

Keeps rows matching any listed SQL `LIKE` pattern, ignoring ASCII case via
`ILIKE`.

```lua
local marked = df:filter_like_any_ignore_case("name", { "C%", "D%" })
```

### `df:filter_not_starts_with_any_ignore_case(column, values) -> DataFrame`

Keeps rows starting with none of the listed prefixes, ignoring ASCII case.

```lua
local marked = df:filter_not_starts_with_any_ignore_case("name", { "A", "B" })
```

### `df:filter_not_ends_with_any_ignore_case(column, values) -> DataFrame`

Keeps rows ending with none of the listed suffixes, ignoring ASCII case.

```lua
local marked = df:filter_not_ends_with_any_ignore_case("name", { "A" })
```

### `df:filter_not_like_any_ignore_case(column, patterns) -> DataFrame`

Keeps rows matching none of the listed SQL `LIKE` patterns, ignoring ASCII case
via `ILIKE`.

```lua
local marked = df:filter_not_like_any_ignore_case("name", { "C%", "D%" })
```

### `df:filter_contains_all_ignore_case(column, values) -> DataFrame`

Keeps rows containing every listed literal, ignoring ASCII case.

```lua
local marked = df:filter_contains_all_ignore_case("name", { "A", "I" })
```

### `df:filter_not_contains_all_ignore_case(column, values) -> DataFrame`

Keeps rows that do not contain every listed literal, ignoring ASCII case.

```lua
local marked = df:filter_not_contains_all_ignore_case("name", { "A", "I" })
```

### `df:has_contains_any(column, values) -> boolean`

Reports whether any row contains any listed literal.

```lua
local present = df:has_contains_any("name", { "an", "io" })
```

### `df:has_not_contains_any(column, values) -> boolean`

Reports whether any row contains none of the listed literals.

```lua
local present = df:has_not_contains_any("name", { "zz" })
```

### `df:has_starts_with_any(column, values) -> boolean`

Reports whether any row starts with any listed prefix.

```lua
local present = df:has_starts_with_any("name", { "a", "e" })
```

### `df:has_ends_with_any(column, values) -> boolean`

Reports whether any row ends with any listed suffix.

```lua
local present = df:has_ends_with_any("name", { "a", "o" })
```

### `df:has_like_any(column, patterns) -> boolean`

Reports whether any row matches any listed SQL `LIKE` pattern.

```lua
local present = df:has_like_any("name", { "a%", "c%" })
```

### `df:has_not_like_any(column, patterns) -> boolean`

Reports whether any row fails every listed SQL `LIKE` pattern.

```lua
local present = df:has_not_like_any("name", { "a%", "b%" })
```

### `df:count_not_like_any(column, patterns) -> integer`

Counts rows failing every listed SQL `LIKE` pattern.

```lua
local count = df:count_not_like_any("name", { "a%", "b%" })
```

### `df:has_contains_any_ignore_case(column, values) -> boolean`

Reports whether any row contains any listed literal, ignoring ASCII case.

```lua
local present = df:has_contains_any_ignore_case("name", { "A", "O" })
```

### `df:has_not_contains_any_ignore_case(column, values) -> boolean`

Reports whether any row contains none of the listed literals, ignoring ASCII
case.

```lua
local present = df:has_not_contains_any_ignore_case("name", { "A" })
```

### `df:has_starts_with_any_ignore_case(column, values) -> boolean`

Reports whether any row starts with any listed prefix, ignoring ASCII case.

```lua
local present = df:has_starts_with_any_ignore_case("name", { "A", "B" })
```

### `df:has_ends_with_any_ignore_case(column, values) -> boolean`

Reports whether any row ends with any listed suffix, ignoring ASCII case.

```lua
local present = df:has_ends_with_any_ignore_case("name", { "A", "O" })
```

### `df:has_like_any_ignore_case(column, patterns) -> boolean`

Reports whether any row matches any listed SQL `LIKE` pattern, ignoring ASCII
case via `ILIKE`.

```lua
local present = df:has_like_any_ignore_case("name", { "C%", "D%" })
```

Non-string or unknown columns, empty/non-contiguous lists, empty or non-string
entries, and closed frames are errors.

### `df:filter_alnum(column) -> DataFrame`

Keeps rows with only ASCII letters and digits.

```lua
local marked = df:filter_alnum("name")
```

### `df:filter_snake_case(column) -> DataFrame`

Keeps rows in `lower_snake_case`.

```lua
local marked = df:filter_snake_case("name")
```

### `df:filter_kebab_case(column) -> DataFrame`

Keeps rows in `lower-kebab-case`.

```lua
local marked = df:filter_kebab_case("name")
```

### `df:filter_camel_case(column) -> DataFrame`

Keeps rows in `lowerCamelCase`.

```lua
local marked = df:filter_camel_case("name")
```

### `df:filter_pascal_case(column) -> DataFrame`

Keeps rows in `PascalCase`.

```lua
local marked = df:filter_pascal_case("name")
```

### `df:filter_printable_ascii(column) -> DataFrame`

Keeps rows with printable ASCII characters.

```lua
local marked = df:filter_printable_ascii("name")
```

### `df:filter_upper_snake_case(column) -> DataFrame`

Keeps rows in `UPPER_SNAKE_CASE`.

```lua
local marked = df:filter_upper_snake_case("name")
```

### `df:filter_upper_kebab_case(column) -> DataFrame`

Keeps rows in `UPPER-KEBAB-CASE`.

```lua
local marked = df:filter_upper_kebab_case("name")
```

### `df:filter_title_case(column) -> DataFrame`

Keeps rows in `Title Case` words.

```lua
local marked = df:filter_title_case("name")
```

### `df:filter_sentence_case(column) -> DataFrame`

Keeps rows in `Sentence case` words.

```lua
local marked = df:filter_sentence_case("name")
```

### `df:filter_alpha(column) -> DataFrame`

Keeps rows with only ASCII letters.

```lua
local marked = df:filter_alpha("name")
```

### `df:filter_digit(column) -> DataFrame`

Keeps rows with only ASCII digits.

```lua
local marked = df:filter_digit("name")
```

### `df:filter_ascii(column) -> DataFrame`

Keeps rows with printable ASCII characters.

```lua
local marked = df:filter_ascii("name")
```

### `df:filter_uppercase(column) -> DataFrame`

Keeps rows that are uppercase and contain a cased character.

```lua
local marked = df:filter_uppercase("name")
```

### `df:filter_lowercase(column) -> DataFrame`

Keeps rows that are lowercase and contain a cased character.

```lua
local marked = df:filter_lowercase("name")
```

### `df:filter_not_alpha(column) -> DataFrame`

Keeps rows that are not only ASCII letters.

```lua
local marked = df:filter_not_alpha("name")
```

### `df:filter_not_digit(column) -> DataFrame`

Keeps rows that are not only ASCII digits.

```lua
local marked = df:filter_not_digit("name")
```

### `df:filter_not_ascii(column) -> DataFrame`

Keeps rows containing non-printable or non-ASCII characters.

```lua
local marked = df:filter_not_ascii("name")
```

### `df:filter_not_uppercase(column) -> DataFrame`

Keeps rows that are not uppercase.

```lua
local marked = df:filter_not_uppercase("name")
```

### `df:filter_not_lowercase(column) -> DataFrame`

Keeps rows that are not lowercase.

```lua
local marked = df:filter_not_lowercase("name")
```

### `df:filter_not_alnum(column) -> DataFrame`

Keeps rows that are not only ASCII letters and digits.

```lua
local marked = df:filter_not_alnum("name")
```

### `df:filter_not_snake_case(column) -> DataFrame`

Keeps rows that are not `lower_snake_case`.

```lua
local marked = df:filter_not_snake_case("name")
```

### `df:filter_not_kebab_case(column) -> DataFrame`

Keeps rows that are not `lower-kebab-case`.

```lua
local marked = df:filter_not_kebab_case("name")
```

### `df:filter_not_camel_case(column) -> DataFrame`

Keeps rows that are not `lowerCamelCase`.

```lua
local marked = df:filter_not_camel_case("name")
```

### `df:filter_not_pascal_case(column) -> DataFrame`

Keeps rows that are not `PascalCase`.

```lua
local marked = df:filter_not_pascal_case("name")
```

### `df:filter_integer_string(column) -> DataFrame`

Keeps rows that are optionally signed integer strings.

```lua
local values = df:filter_integer_string("value")
```

### `df:filter_decimal_string(column) -> DataFrame`

Keeps rows that are optionally signed decimal strings.

```lua
local values = df:filter_decimal_string("value")
```

### `df:filter_hex_string(column) -> DataFrame`

Keeps rows containing only hexadecimal digits.

```lua
local values = df:filter_hex_string("value")
```

### `df:filter_uuid(column) -> DataFrame`

Keeps rows with a canonical UUID shape.

```lua
local values = df:filter_uuid("value")
```

### `df:filter_email(column) -> DataFrame`

Keeps rows with a simple email shape.

```lua
local values = df:filter_email("value")
```

### `df:filter_ipv4(column) -> DataFrame`

Keeps rows with a dotted-quad IPv4 shape.

```lua
local values = df:filter_ipv4("value")
```

### `df:filter_url(column) -> DataFrame`

Keeps rows with a scheme-based URL shape.

```lua
local values = df:filter_url("value")
```

### `df:filter_date_string(column) -> DataFrame`

Keeps rows with a `YYYY-MM-DD` shape.

```lua
local values = df:filter_date_string("value")
```

### `df:filter_time_string(column) -> DataFrame`

Keeps rows with an `HH:MM` or `HH:MM:SS` shape.

```lua
local values = df:filter_time_string("value")
```

### `df:filter_datetime_string(column) -> DataFrame`

Keeps rows with a date-and-time shape.

```lua
local values = df:filter_datetime_string("value")
```

### `df:filter_not_integer_string(column) -> DataFrame`

Keeps rows that are not optionally signed integer strings.

```lua
local values = df:filter_not_integer_string("value")
```

### `df:filter_not_decimal_string(column) -> DataFrame`

Keeps rows that are not optionally signed decimal strings.

```lua
local values = df:filter_not_decimal_string("value")
```

### `df:filter_not_hex_string(column) -> DataFrame`

Keeps rows that are not only hexadecimal digits.

```lua
local values = df:filter_not_hex_string("value")
```

### `df:filter_not_uuid(column) -> DataFrame`

Keeps rows without a canonical UUID shape.

```lua
local values = df:filter_not_uuid("value")
```

### `df:filter_not_email(column) -> DataFrame`

Keeps rows without a simple email shape.

```lua
local values = df:filter_not_email("value")
```

### `df:filter_not_ipv4(column) -> DataFrame`

Keeps rows without a dotted-quad IPv4 shape.

```lua
local values = df:filter_not_ipv4("value")
```

### `df:filter_not_url(column) -> DataFrame`

Keeps rows without a scheme-based URL shape.

```lua
local values = df:filter_not_url("value")
```

### `df:filter_not_date_string(column) -> DataFrame`

Keeps rows without a `YYYY-MM-DD` shape.

```lua
local values = df:filter_not_date_string("value")
```

### `df:filter_not_time_string(column) -> DataFrame`

Keeps rows without an `HH:MM` or `HH:MM:SS` shape.

```lua
local values = df:filter_not_time_string("value")
```

### `df:filter_not_datetime_string(column) -> DataFrame`

Keeps rows without a date-and-time shape.

```lua
local values = df:filter_not_datetime_string("value")
```

### `df:filter_not_printable_ascii(column) -> DataFrame`

Keeps rows containing non-printable or non-ASCII characters.

```lua
local values = df:filter_not_printable_ascii("value")
```

### `df:filter_not_upper_snake_case(column) -> DataFrame`

Keeps rows that are not `UPPER_SNAKE_CASE`.

```lua
local values = df:filter_not_upper_snake_case("value")
```

### `df:filter_not_upper_kebab_case(column) -> DataFrame`

Keeps rows that are not `UPPER-KEBAB-CASE`.

```lua
local values = df:filter_not_upper_kebab_case("value")
```

### `df:filter_not_title_case(column) -> DataFrame`

Keeps rows that are not `Title Case` words.

```lua
local values = df:filter_not_title_case("value")
```

### `df:filter_not_sentence_case(column) -> DataFrame`

Keeps rows that are not `Sentence case` words.

```lua
local values = df:filter_not_sentence_case("value")
```

Non-string or unknown columns and closed frames are errors.

### `df:filter_positive(column) -> DataFrame`

Keeps rows with numeric values greater than zero. Nulls are not matched.

```lua
local positive = df:filter_positive("score")
```

### `df:filter_negative(column) -> DataFrame`

Keeps rows with numeric values less than zero.

```lua
local negative = df:filter_negative("score")
```

### `df:filter_zero(column) -> DataFrame`

Keeps rows with numeric values equal to zero.

```lua
local zero = df:filter_zero("score")
```

### `df:filter_even(column) -> DataFrame`

Keeps rows whose integer values are even.

```lua
local even = df:filter_even("score")
```

### `df:filter_odd(column) -> DataFrame`

Keeps rows whose integer values are odd.

```lua
local odd = df:filter_odd("score")
```

### `df:filter_not_positive(column) -> DataFrame`

Keeps rows with numeric values less than or equal to zero.

```lua
local values = df:filter_not_positive("score")
```

### `df:filter_not_negative(column) -> DataFrame`

Keeps rows with numeric values greater than or equal to zero.

```lua
local values = df:filter_not_negative("score")
```

### `df:filter_not_zero(column) -> DataFrame`

Keeps rows with non-zero numeric values.

```lua
local values = df:filter_not_zero("score")
```

### `df:filter_not_even(column) -> DataFrame`

Keeps rows with odd integer values.

```lua
local values = df:filter_not_even("score")
```

### `df:filter_not_odd(column) -> DataFrame`

Keeps rows with even integer values.

```lua
local values = df:filter_not_odd("score")
```

Non-numeric or unknown columns, non-integer columns for parity filters, and
closed frames are errors.

### `df:filter_eq_column(left, right) -> DataFrame`

Keeps rows where two columns are equal. Null comparisons do not match and the
operands must have compatible types.

```lua
local same = df:filter_eq_column("score", "bonus")
```

### `df:count_eq_column(left, right) -> integer`

Counts rows where two columns are equal.

```lua
local count = df:count_eq_column("name", "name")
```

### `df:has_eq_column(left, right) -> boolean`

Reports whether any row has two equal columns.

```lua
local present = df:has_eq_column("name", "name")
```

### `df:filter_ne_column(left, right) -> DataFrame`

Keeps rows where two columns differ. Null comparisons do not match and the
operands must have compatible types.

```lua
local different = df:filter_ne_column("score", "bonus")
```

### `df:count_ne_column(left, right) -> integer`

Counts rows where two columns differ.

```lua
local count = df:count_ne_column("name", "name")
```

### `df:has_ne_column(left, right) -> boolean`

Reports whether any row has two differing columns.

```lua
local present = df:has_ne_column("name", "name")
```

Non-string or unknown columns, empty or invalid regular expressions,
incompatible comparison types, and closed frames are errors.

### `df:filter_less_column(left, right) -> DataFrame`

Keeps rows where `left < right`. Null comparisons do not match.

```lua
local lower = df:filter_less_column("score", "bonus")
```

### `df:count_less_column(left, right) -> integer`

Counts rows where `left < right`.

```lua
local count = df:count_less_column("score", "bonus")
```

### `df:has_less_column(left, right) -> boolean`

Reports whether any row has `left < right`.

```lua
local present = df:has_less_column("score", "bonus")
```

### `df:filter_less_equal_column(left, right) -> DataFrame`

Keeps rows where `left <= right`.

```lua
local lower_or_equal = df:filter_less_equal_column("score", "bonus")
```

### `df:count_less_equal_column(left, right) -> integer`

Counts rows where `left <= right`.

```lua
local count = df:count_less_equal_column("score", "bonus")
```

### `df:has_less_equal_column(left, right) -> boolean`

Reports whether any row has `left <= right`.

```lua
local present = df:has_less_equal_column("score", "bonus")
```

### `df:filter_greater_column(left, right) -> DataFrame`

Keeps rows where `left > right`.

```lua
local higher = df:filter_greater_column("score", "bonus")
```

### `df:count_greater_column(left, right) -> integer`

Counts rows where `left > right`.

```lua
local count = df:count_greater_column("score", "bonus")
```

### `df:has_greater_column(left, right) -> boolean`

Reports whether any row has `left > right`.

```lua
local present = df:has_greater_column("score", "bonus")
```

### `df:filter_greater_equal_column(left, right) -> DataFrame`

Keeps rows where `left >= right`.

```lua
local higher_or_equal = df:filter_greater_equal_column("score", "bonus")
```

### `df:count_greater_equal_column(left, right) -> integer`

Counts rows where `left >= right`.

```lua
local count = df:count_greater_equal_column("score", "bonus")
```

### `df:has_greater_equal_column(left, right) -> boolean`

Reports whether any row has `left >= right`.

```lua
local present = df:has_greater_equal_column("score", "bonus")
```

### `df:filter_eq_column_ignore_case(left, right) -> DataFrame`

Keeps rows where two string columns are equal, ignoring ASCII case.

```lua
local matching = df:filter_eq_column_ignore_case("name", "team")
```

### `df:count_eq_column_ignore_case(left, right) -> integer`

Counts rows where two string columns are equal, ignoring ASCII case.

```lua
local count = df:count_eq_column_ignore_case("name", "name")
```

### `df:count_ne_column_ignore_case(left, right) -> integer`

Counts rows where two string columns differ, ignoring ASCII case.

```lua
local count = df:count_ne_column_ignore_case("name", "name")
```

### `df:has_ne_column_ignore_case(left, right) -> boolean`

Reports whether any row has two differing string columns ignoring ASCII case.

```lua
local present = df:has_ne_column_ignore_case("name", "name")
```

### `df:filter_ne_column_ignore_case(left, right) -> DataFrame`

Keeps rows where two string columns differ, ignoring ASCII case.

```lua
local matching = df:filter_ne_column_ignore_case("name", "team")
```

### `df:filter_less_column_ignore_case(left, right) -> DataFrame`

Keeps rows where `left < right` as strings, ignoring ASCII case.

```lua
local matching = df:filter_less_column_ignore_case("name", "team")
```

### `df:filter_less_equal_column_ignore_case(left, right) -> DataFrame`

Keeps rows where `left <= right` as strings, ignoring ASCII case.

```lua
local matching = df:filter_less_equal_column_ignore_case("name", "team")
```

### `df:filter_greater_column_ignore_case(left, right) -> DataFrame`

Keeps rows where `left > right` as strings, ignoring ASCII case.

```lua
local matching = df:filter_greater_column_ignore_case("name", "team")
```

### `df:filter_greater_equal_column_ignore_case(left, right) -> DataFrame`

Keeps rows where `left >= right` as strings, ignoring ASCII case.

```lua
local matching = df:filter_greater_equal_column_ignore_case("name", "team")
```

### `df:has_eq_column_ignore_case(left, right) -> boolean`

Reports whether any row has two equal string columns ignoring ASCII case.

```lua
local present = df:has_eq_column_ignore_case("name", "team")
```

### `df:count_less_column_ignore_case(left, right) -> integer`

Counts rows where `left < right` as strings, ignoring ASCII case.

```lua
local count = df:count_less_column_ignore_case("name", "team")
```

### `df:has_less_column_ignore_case(left, right) -> boolean`

Reports whether any row has `left < right` as strings, ignoring ASCII case.

```lua
local present = df:has_less_column_ignore_case("name", "team")
```

### `df:count_less_equal_column_ignore_case(left, right) -> integer`

Counts rows where `left <= right` as strings, ignoring ASCII case.

```lua
local count = df:count_less_equal_column_ignore_case("name", "team")
```

### `df:has_less_equal_column_ignore_case(left, right) -> boolean`

Reports whether any row has `left <= right` as strings, ignoring ASCII case.

```lua
local present = df:has_less_equal_column_ignore_case("name", "team")
```

### `df:count_greater_column_ignore_case(left, right) -> integer`

Counts rows where `left > right` as strings, ignoring ASCII case.

```lua
local count = df:count_greater_column_ignore_case("name", "team")
```

### `df:has_greater_column_ignore_case(left, right) -> boolean`

Reports whether any row has `left > right` as strings, ignoring ASCII case.

```lua
local present = df:has_greater_column_ignore_case("name", "team")
```

### `df:count_greater_equal_column_ignore_case(left, right) -> integer`

Counts rows where `left >= right` as strings, ignoring ASCII case.

```lua
local count = df:count_greater_equal_column_ignore_case("name", "team")
```

### `df:has_greater_equal_column_ignore_case(left, right) -> boolean`

Reports whether any row has `left >= right` as strings, ignoring ASCII case.

```lua
local present = df:has_greater_equal_column_ignore_case("name", "team")
```

### `df:filter_between_columns(column, lower, upper) -> DataFrame`

Keeps rows where a numeric column is within the inclusive range between two
numeric columns.

```lua
local middle = df:filter_between_columns("score", "min_score", "max_score")
```

Non-string or unknown columns, non-numeric range operands, incompatible
comparison types, and closed frames are errors.

### `df:count_between_columns(column, lower, upper) -> integer`

Counts rows where a numeric column is within the inclusive range between two
numeric columns.

```lua
local count = df:count_between_columns("score", "score", "score")
```

### `df:has_between_columns(column, lower, upper) -> boolean`

Reports whether any row has a numeric column within the inclusive range between
two numeric columns.

```lua
local present = df:has_between_columns("score", "score", "score")
```

### `df:filter_not_between_columns(column, lower, upper) -> DataFrame`

Keeps rows where a numeric column is outside the inclusive range between two
numeric columns.

```lua
local outside = df:filter_not_between_columns("score", "score", "score")
```

### `df:count_not_between_columns(column, lower, upper) -> integer`

Counts rows where a numeric column is outside the inclusive range between two
numeric columns.

```lua
local count = df:count_not_between_columns("score", "score", "score")
```

### `df:has_not_between_columns(column, lower, upper) -> boolean`

Reports whether any row has a numeric column outside the inclusive range between
two numeric columns.

```lua
local present = df:has_not_between_columns("score", "score", "score")
```

### `df:contains(column, needle [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"contains"`) that is true when
the `str` column contains the non-empty literal `needle`. Null source values
produce false. The input frame is unchanged.

```lua
local marked = df:contains("name", "an")
```

### `df:starts_with(column, prefix [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"starts_with"`) for a non-empty
literal prefix on a `str` column.

```lua
local marked = df:starts_with("name", "a")
```

### `df:ends_with(column, suffix [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"ends_with"`) for a non-empty
literal suffix on a `str` column.

```lua
local marked = df:ends_with("name", "a")
```

### `df:contains_ignore_case(column, needle [, name]) -> DataFrame`

Appends a Boolean marker true when the string contains a literal, ignoring ASCII
case.

```lua
local marked = df:contains_ignore_case("name", "A")
```

### `df:not_contains_ignore_case(column, needle [, name]) -> DataFrame`

Appends a Boolean marker true when the string does not contain a literal,
ignoring ASCII case.

```lua
local marked = df:not_contains_ignore_case("name", "ZZ")
```

### `df:starts_with_ignore_case(column, prefix [, name]) -> DataFrame`

Appends a Boolean marker true when the string starts with a literal, ignoring
ASCII case.

```lua
local marked = df:starts_with_ignore_case("name", "A")
```

### `df:not_starts_with_ignore_case(column, prefix [, name]) -> DataFrame`

Appends a Boolean marker true when the string does not start with a literal,
ignoring ASCII case.

```lua
local marked = df:not_starts_with_ignore_case("name", "B")
```

### `df:ends_with_ignore_case(column, suffix [, name]) -> DataFrame`

Appends a Boolean marker true when the string ends with a literal, ignoring
ASCII case.

```lua
local marked = df:ends_with_ignore_case("name", "A")
```

### `df:not_ends_with_ignore_case(column, suffix [, name]) -> DataFrame`

Appends a Boolean marker true when the string does not end with a literal,
ignoring ASCII case.

```lua
local marked = df:not_ends_with_ignore_case("name", "B")
```

### `df:equals_ignore_case(column, value [, name]) -> DataFrame`

Appends a Boolean marker true when the string equals a literal, ignoring ASCII
case.

```lua
local marked = df:equals_ignore_case("name", "ANA")
```

### `df:not_equals_ignore_case(column, value [, name]) -> DataFrame`

Appends a Boolean marker true when the string differs from a literal, ignoring
ASCII case.

```lua
local marked = df:not_equals_ignore_case("name", "ANA")
```

### `df:contains_any_ignore_case(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string contains any listed literal,
ignoring ASCII case.

```lua
local marked = df:contains_any_ignore_case("name", { "A", "O" })
```

### `df:starts_with_any_ignore_case(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string starts with any listed prefix,
ignoring ASCII case.

```lua
local marked = df:starts_with_any_ignore_case("name", { "A", "B" })
```

### `df:ends_with_any_ignore_case(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string ends with any listed suffix,
ignoring ASCII case.

```lua
local marked = df:ends_with_any_ignore_case("name", { "A", "O" })
```

### `df:not_contains_any_ignore_case(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string contains none of the listed
literals, ignoring ASCII case.

```lua
local marked = df:not_contains_any_ignore_case("name", { "A" })
```

### `df:not_starts_with_any_ignore_case(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string starts with none of the listed
prefixes, ignoring ASCII case.

```lua
local marked = df:not_starts_with_any_ignore_case("name", { "Z" })
```

### `df:not_ends_with_any_ignore_case(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string ends with none of the listed
suffixes, ignoring ASCII case.

```lua
local marked = df:not_ends_with_any_ignore_case("name", { "B" })
```

### `df:like_any_ignore_case(column, patterns [, name]) -> DataFrame`

Appends a Boolean marker true when the string matches any listed SQL `LIKE`
pattern, ignoring ASCII case via `ILIKE`.

```lua
local marked = df:like_any_ignore_case("name", { "A%" })
```

### `df:regex_any(column, patterns [, name]) -> DataFrame`

Appends a Boolean marker true when the string matches any listed regular
expression.

```lua
local marked = df:regex_any("name", { "^a", "^c" })
```

### `df:filter_regex_any(column, patterns) -> DataFrame`

Keeps rows matching any listed regular expression.

```lua
local marked = df:filter_regex_any("name", { "^a", "^c" })
```

### `df:filter_not_regex_any(column, patterns) -> DataFrame`

Keeps rows matching none of the listed regular expressions.

```lua
local marked = df:filter_not_regex_any("name", { "^a" })
```

### `df:count_regex_any(column, patterns) -> integer`

Counts rows matching any listed regular expression.

```lua
local count = df:count_regex_any("name", { "^a", "^b" })
```

### `df:has_regex_any(column, patterns) -> boolean`

Reports whether any row matches any listed regular expression.

```lua
local present = df:has_regex_any("name", { "^a" })
```

### `df:count_not_regex_any(column, patterns) -> integer`

Counts rows matching none of the listed regular expressions.

```lua
local count = df:count_not_regex_any("name", { "^a", "^b" })
```

### `df:has_not_regex_any(column, patterns) -> boolean`

Reports whether any row matches none of the listed regular expressions.

```lua
local present = df:has_not_regex_any("name", { "^a", "^b" })
```

### `df:regex_all(column, patterns [, name]) -> DataFrame`

Appends a Boolean marker true when the string matches every listed regular
expression.

```lua
local marked = df:regex_all("name", { "^a", "a$" })
```

### `df:filter_regex_all(column, patterns) -> DataFrame`

Keeps rows matching every listed regular expression.

```lua
local marked = df:filter_regex_all("name", { "^a", "a$" })
```

### `df:filter_not_regex_all(column, patterns) -> DataFrame`

Keeps rows missing at least one listed regular expression.

```lua
local marked = df:filter_not_regex_all("name", { "^a", "a$" })
```

### `df:count_regex_all(column, patterns) -> integer`

Counts rows matching every listed regular expression.

```lua
local count = df:count_regex_all("name", { "^a", "a$" })
```

### `df:has_regex_all(column, patterns) -> boolean`

Reports whether any row matches every listed regular expression.

```lua
local present = df:has_regex_all("name", { "^a", "a$" })
```

### `df:count_not_regex_all(column, patterns) -> integer`

Counts rows missing at least one listed regular expression.

```lua
local count = df:count_not_regex_all("name", { "^a", "^b" })
```

### `df:has_not_regex_all(column, patterns) -> boolean`

Reports whether any row misses at least one listed regular expression.

```lua
local present = df:has_not_regex_all("name", { "^a", "^b" })
```

### `df:regex_any_ignore_case(column, patterns [, name]) -> DataFrame`

Appends a Boolean marker true when the string matches any listed regex,
ignoring ASCII case.

```lua
local marked = df:regex_any_ignore_case("name", { "^A" })
```

### `df:filter_regex_any_ignore_case(column, patterns) -> DataFrame`

Keeps rows matching any listed regex, ignoring ASCII case.

```lua
local marked = df:filter_regex_any_ignore_case("name", { "^A" })
```

### `df:filter_not_regex_any_ignore_case(column, patterns) -> DataFrame`

Keeps rows matching none of the listed regex, ignoring ASCII case.

```lua
local marked = df:filter_not_regex_any_ignore_case("name", { "^A" })
```

### `df:count_regex_any_ignore_case(column, patterns) -> integer`

Counts rows matching any listed regex, ignoring ASCII case.

```lua
local count = df:count_regex_any_ignore_case("name", { "^A" })
```

### `df:has_regex_any_ignore_case(column, patterns) -> boolean`

Reports whether any row matches any listed regex, ignoring ASCII case.

```lua
local present = df:has_regex_any_ignore_case("name", { "^A" })
```

### `df:count_not_regex_any_ignore_case(column, patterns) -> integer`

Counts rows matching none of the listed regex, ignoring ASCII case.

```lua
local count = df:count_not_regex_any_ignore_case("name", { "^A", "^B" })
```

### `df:has_not_regex_any_ignore_case(column, patterns) -> boolean`

Reports whether any row matches none of the listed regex, ignoring ASCII case.

```lua
local present = df:has_not_regex_any_ignore_case("name", { "^A", "^B" })
```

### `df:regex_all_ignore_case(column, patterns [, name]) -> DataFrame`

Appends a Boolean marker true when the string matches every listed regex,
ignoring ASCII case.

```lua
local marked = df:regex_all_ignore_case("name", { "^A", "A$" })
```

### `df:filter_regex_all_ignore_case(column, patterns) -> DataFrame`

Keeps rows matching every listed regex, ignoring ASCII case.

```lua
local marked = df:filter_regex_all_ignore_case("name", { "^A", "A$" })
```

### `df:filter_not_regex_all_ignore_case(column, patterns) -> DataFrame`

Keeps rows missing at least one listed regex, ignoring ASCII case.

```lua
local marked = df:filter_not_regex_all_ignore_case("name", { "^A", "A$" })
```

### `df:count_regex_all_ignore_case(column, patterns) -> integer`

Counts rows matching every listed regex, ignoring ASCII case.

```lua
local count = df:count_regex_all_ignore_case("name", { "^A", "A$" })
```

### `df:has_regex_all_ignore_case(column, patterns) -> boolean`

Reports whether any row matches every listed regex, ignoring ASCII case.

```lua
local present = df:has_regex_all_ignore_case("name", { "^A", "A$" })
```

### `df:count_not_regex_all_ignore_case(column, patterns) -> integer`

Counts rows missing at least one listed regex, ignoring ASCII case.

```lua
local count = df:count_not_regex_all_ignore_case("name", { "^A", "^B" })
```

### `df:has_not_regex_all_ignore_case(column, patterns) -> boolean`

Reports whether any row misses at least one listed regex, ignoring ASCII case.

```lua
local present = df:has_not_regex_all_ignore_case("name", { "^A", "^B" })
```

### `df:contains_any(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string contains any non-empty literal
from `values`, named `name` (default `"contains_any"`).

```lua
local marked = df:contains_any("name", { "an", "io" })
```

### `df:not_contains_any(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string contains none of the literals.

```lua
local marked = df:not_contains_any("name", { "zz" })
```

### `df:starts_with_any(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string starts with any listed prefix.

```lua
local marked = df:starts_with_any("name", { "a", "e" })
```

### `df:ends_with_any(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string ends with any listed suffix.

```lua
local marked = df:ends_with_any("name", { "a", "o" })
```

### `df:like_any(column, patterns [, name]) -> DataFrame`

Appends a Boolean marker true when the string matches any SQL `LIKE` pattern.

```lua
local marked = df:like_any("name", { "a%", "c%" })
```

Non-string or unknown columns, empty or non-contiguous lists, empty or
non-string entries, colliding marker names, and closed frames are errors.

### `df:is_in(column, values [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_in"`) that is true when the
column equals one of a non-empty contiguous list of scalar values. Null source
values produce false.

```lua
local marked = df:is_in("team", { "red", "blue" })
```

### `df:is_not_in(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the column is not one of a non-empty
contiguous list of scalar values.

```lua
local marked = df:is_not_in("team", { "red" })
```

### `df:filter_in_ignore_case(column, values) -> DataFrame`

Keeps rows whose string equals any listed value, ignoring ASCII case.

```lua
local marked = df:filter_in_ignore_case("name", { "ANA", "BIA" })
```

### `df:filter_not_in_ignore_case(column, values) -> DataFrame`

Keeps rows whose string is none of the listed values, ignoring ASCII case.

```lua
local marked = df:filter_not_in_ignore_case("name", { "ANA", "BIA" })
```

### `df:is_in_ignore_case(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string equals any listed value,
ignoring ASCII case.

```lua
local marked = df:is_in_ignore_case("name", { "ANA", "BIA" })
```

### `df:is_not_in_ignore_case(column, values [, name]) -> DataFrame`

Appends a Boolean marker true when the string is none of the listed values,
ignoring ASCII case.

```lua
local marked = df:is_not_in_ignore_case("name", { "ANA", "BIA" })
```

### `df:count_in_ignore_case(column, values) -> integer`

Counts rows whose string equals any listed value, ignoring ASCII case.

```lua
local count = df:count_in_ignore_case("name", { "ANA", "BIA" })
```

### `df:equals(column, value [, name]) -> DataFrame`

Appends a Boolean marker true when the column equals a scalar string, number,
or boolean value.

```lua
local marked = df:equals("name", "ana")
```

### `df:not_equals(column, value [, name]) -> DataFrame`

Appends a Boolean marker true when the column differs from a scalar value.

```lua
local marked = df:not_equals("name", "ana")
```

### `df:is_true(column [, name]) -> DataFrame`

Appends a Boolean marker true when a `bool` column is true.

```lua
local marked = df:is_true("active")
```

### `df:is_false(column [, name]) -> DataFrame`

Appends a Boolean marker true when a `bool` column is false.

```lua
local marked = df:is_false("active")
```

### `df:between(column, lower, upper [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"between"`) that is true when a
numeric column falls within the inclusive `[lower, upper]` range. Both bounds
must be finite numbers and `lower <= upper`; null source values produce false.

```lua
local marked = df:between("score", 7, 10)
```

### `df:not_between(column, lower, upper [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"not_between"`) that is true
when a numeric column falls outside the inclusive `[lower, upper]` range.

```lua
local marked = df:not_between("score", 7, 10)
```

Non-string or wrong-dtype source columns, empty match literals, malformed or
empty value lists, non-scalar membership values, non-numeric columns, invalid
range bounds, empty or colliding marker names, and closed frames are errors.

### `df:is_null(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_null"`) that is true when
the column value is null. Any column dtype is accepted.

```lua
local missing = df:is_null("note")
```

### `df:is_not_null(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_not_null"`) that is true
when the column value is not null. Any column dtype is accepted.

```lua
local present = df:is_not_null("note")
```

### `df:like(column, pattern [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"like"`) that is true when a
`str` column matches the SQL `LIKE` `pattern`. `%` and `_` are wildcards; the
match follows Polars' case-sensitive `LIKE` semantics. A null value produces
false.

```lua
local marked = df:like("name", "a%")
```

### `df:not_like(column, pattern [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"not_like"`) that is true when
a `str` column does not match the SQL `LIKE` `pattern`. A null value produces
false.

```lua
local marked = df:not_like("name", "a%")
```

### `df:is_blank(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_blank"`) that is true when
a `str` column is empty or contains only whitespace. A null value produces
false.

```lua
local blank = df:is_blank("note")
```

Unknown or non-string columns, wrong dtypes for `like`/`not_like`/`is_blank`,
non-string or NUL patterns, empty or colliding marker names, and closed frames
are errors.

### `df:is_not_blank(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_not_blank"`) that is true
when a `str` column has at least one non-whitespace character. Nulls produce
false.

```lua
local present = df:is_not_blank("note")
```

### `df:is_empty_string(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_empty_string"`) that is
true only when a `str` column is exactly empty. Nulls produce false. The name
avoids colliding with the existing `df:is_empty()` frame check.

```lua
local empty = df:is_empty_string("note")
```

### `df:is_whitespace(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_whitespace"`) that is true
when a non-null `str` value is non-empty but contains only whitespace.

```lua
local spaces = df:is_whitespace("note")
```

### `df:regex_match(column, pattern [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"regex_match"`) that is true
when a `str` column matches the non-empty regular expression `pattern`. Nulls
produce false.

```lua
local matching = df:regex_match("name", "^a")
```

### `df:not_regex_match(column, pattern [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"not_regex_match"`) that is
true when a `str` column does not match the non-empty regular expression
`pattern`. Nulls produce false.

```lua
local other = df:not_regex_match("name", "^a")
```

Non-string or unknown columns, empty or invalid regular expressions, empty or
colliding marker names, and closed frames are errors.

### `df:regex_match_ignore_case(column, pattern [, name]) -> DataFrame`

Appends a Boolean marker true when a string matches the non-empty regular
expression `pattern`, ignoring ASCII case.

```lua
local marked = df:regex_match_ignore_case("name", "A")
```

### `df:not_regex_match_ignore_case(column, pattern [, name]) -> DataFrame`

Appends a Boolean marker true when a string does not match the non-empty regular
expression `pattern`, ignoring ASCII case.

```lua
local marked = df:not_regex_match_ignore_case("name", "Z")
```

### `df:filter_regex_ignore_case(column, pattern) -> DataFrame`

Keeps rows whose string matches the regular expression, ignoring ASCII case.

```lua
local marked = df:filter_regex_ignore_case("name", "^A")
```

### `df:filter_not_regex_ignore_case(column, pattern) -> DataFrame`

Keeps rows whose string fails the regular expression, ignoring ASCII case.

```lua
local marked = df:filter_not_regex_ignore_case("name", "^A")
```

### `df:count_regex_ignore_case(column, pattern) -> integer`

Counts rows whose string matches the regular expression, ignoring ASCII case.

```lua
local count = df:count_regex_ignore_case("name", "^A")
```

### `df:count_not_regex_ignore_case(column, pattern) -> integer`

Counts rows whose string fails the regular expression, ignoring ASCII case.

```lua
local count = df:count_not_regex_ignore_case("name", "^A")
```

### `df:has_regex_match_ignore_case(column, pattern) -> boolean`

Reports whether any row matches the regular expression, ignoring ASCII case.

```lua
local present = df:has_regex_match_ignore_case("name", "^A")
```

### `df:has_not_regex_ignore_case(column, pattern) -> boolean`

Reports whether any row fails the regular expression, ignoring ASCII case.

```lua
local present = df:has_not_regex_ignore_case("name", "^A")
```

### `df:is_positive(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_positive"`) that is true
when a numeric column is greater than zero. Nulls produce false.

```lua
local positive = df:is_positive("score")
```

### `df:is_negative(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_negative"`) that is true
when a numeric column is less than zero.

```lua
local negative = df:is_negative("score")
```

### `df:is_zero(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_zero"`) that is true when a
numeric column equals zero.

```lua
local zero = df:is_zero("score")
```

### `df:is_even(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_even"`) for an integer
column whose value is divisible by two.

```lua
local even = df:is_even("score")
```

### `df:is_odd(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_odd"`) for an integer column
whose value is not divisible by two.

```lua
local odd = df:is_odd("score")
```

### `df:is_not_positive(column [, name]) -> DataFrame`

Appends a Boolean marker true for numeric values less than or equal to zero.

```lua
local marker = df:is_not_positive("score")
```

### `df:is_not_negative(column [, name]) -> DataFrame`

Appends a Boolean marker true for numeric values greater than or equal to zero.

```lua
local marker = df:is_not_negative("score")
```

### `df:is_not_zero(column [, name]) -> DataFrame`

Appends a Boolean marker true for non-zero numeric values.

```lua
local marker = df:is_not_zero("score")
```

### `df:is_not_even(column [, name]) -> DataFrame`

Appends a Boolean marker true for odd integer values.

```lua
local marker = df:is_not_even("score")
```

### `df:is_not_odd(column [, name]) -> DataFrame`

Appends a Boolean marker true for even integer values.

```lua
local marker = df:is_not_odd("score")
```

Non-numeric or unknown columns, non-integer columns for parity markers, empty
or colliding marker names, and closed frames are errors.

### `df:is_below(column, threshold [, name]) -> DataFrame`

Appends a Boolean marker that is true when a numeric value is strictly below a
finite `threshold`, named `name` (default `"is_below"`).

```lua
local below = df:is_below("score", 10)
```

### `df:is_at_most(column, threshold [, name]) -> DataFrame`

Appends a Boolean marker that is true when a numeric value is at most the finite
`threshold`, named `name` (default `"is_at_most"`).

```lua
local at_most = df:is_at_most("score", 10)
```

### `df:is_above(column, threshold [, name]) -> DataFrame`

Appends a Boolean marker that is true when a numeric value is strictly above a
finite `threshold`, named `name` (default `"is_above"`).

```lua
local above = df:is_above("score", 10)
```

### `df:is_at_least(column, threshold [, name]) -> DataFrame`

Appends a Boolean marker that is true when a numeric value is at least the
finite `threshold`, named `name` (default `"is_at_least"`).

```lua
local at_least = df:is_at_least("score", 10)
```

### `df:is_equal(column, threshold [, name]) -> DataFrame`

Appends a Boolean marker true when a numeric value equals the finite threshold.

```lua
local marker = df:is_equal("score", 10)
```

### `df:is_not_equal(column, threshold [, name]) -> DataFrame`

Appends a Boolean marker true when a numeric value differs from the threshold.

```lua
local marker = df:is_not_equal("score", 10)
```

### `df:is_not_below(column, threshold [, name]) -> DataFrame`

Appends a Boolean marker true when a numeric value is not below the threshold.

```lua
local marker = df:is_not_below("score", 10)
```

### `df:is_not_above(column, threshold [, name]) -> DataFrame`

Appends a Boolean marker true when a numeric value is not above the threshold.

```lua
local marker = df:is_not_above("score", 10)
```

### `df:is_not_between(column, lower, upper [, name]) -> DataFrame`

Appends a Boolean marker true when a numeric value is outside the inclusive
range.

```lua
local marker = df:is_not_between("score", 7, 10)
```

Non-numeric columns, non-finite thresholds, inverted ranges, colliding marker
names, and closed frames are errors.

### `df:is_approx(column, value, tolerance [, name]) -> DataFrame`

Appends a Boolean marker that is true when `abs(column - value) <= tolerance`,
named `name` (default `"is_approx"`). Both scalars must be finite and
`tolerance` must be non-negative.

```lua
local near_ten = df:is_approx("score", 10, 1)
```

Non-numeric columns, infinite thresholds or tolerances, negative tolerances,
colliding marker names, and closed frames are errors.

### `df:if_else(condition, true_column, false_column [, name]) -> DataFrame`

Appends a column named `name` (default `"if_else"`) choosing `true_column` when
a `bool` condition is true and `false_column` otherwise. A null condition takes
the false branch. Operand dtypes must be compatible.

```lua
local chosen = df:if_else("active", "name", "team")
```

### `df:if_null(column, fallback [, name]) -> DataFrame`

Appends a column named `name` (default `"if_null"`) replacing nulls with the
finite number, string, or Boolean `fallback`.

```lua
local filled = df:if_null("note", "missing")
```

### `df:if_zero(column, fallback [, name]) -> DataFrame`

Appends a numeric column named `name` (default `"if_zero"`) replacing zeros
with the finite numeric `fallback`.

```lua
local filled = df:if_zero("score", 0)
```

### `df:if_negative(column, fallback [, name]) -> DataFrame`

Appends a numeric column named `name` (default `"if_negative"`) replacing
negative values with the finite numeric `fallback`.

```lua
local filled = df:if_negative("score", 0)
```

### `df:if_positive(column, fallback [, name]) -> DataFrame`

Appends a numeric column named `name` (default `"if_positive"`) replacing
positive values with the finite numeric `fallback`.

```lua
local filled = df:if_positive("score", 0)
```

Non-Boolean conditions, non-numeric columns or fallbacks, unknown columns,
empty or colliding output names, and closed frames are errors.

### `df:coalesce(columns [, name]) -> DataFrame`

Appends a column named `name` (default `"coalesce"`) with the first non-null
value across the selected columns for each row. `columns` is a name or
non-empty contiguous list. The input frame is unchanged.

```lua
local filled = df:coalesce({ "preferred_name", "name" }, "display_name")
```

All-selected-null rows produce null. Unknown or malformed column lists,
incompatible types reported by Polars, colliding names, and closed frames are
errors.

### `df:concat_str(columns, separator [, name]) -> DataFrame`

Appends a string column named `name` (default `"concat_str"`) containing the
selected columns joined by the literal `separator`. An empty separator is
allowed. `columns` is a name or non-empty contiguous list.

```lua
local label = df:concat_str({ "name", "team" }, "-", "label")
```

Null input values are treated as empty strings, so the separators still appear
in the result. Unknown or malformed column lists, non-string or NUL separators,
colliding names, and closed frames are errors.

### `df:lower(column [, name]) -> DataFrame`

Appends a lowercase copy of a `str` column named `name` (default `"lower"`).
Null values stay null.

```lua
local lowered = df:lower("name")
```

### `df:upper(column [, name]) -> DataFrame`

Appends an uppercase copy of a `str` column named `name` (default `"upper"`).

```lua
local uppercased = df:upper("name", "shout")
```

### `df:length(column [, name]) -> DataFrame`

Appends the character length of a `str` column named `name` (default
`"length"`). Null values stay null.

```lua
local lengths = df:length("name")
```

Non-string, empty, or unknown source columns, non-`str` dtypes, empty or
colliding output names, and closed frames are errors.

### `df:filter_length_eq(column, length) -> DataFrame`

Keeps string rows with exactly the given character length.

```lua
local matched = df:filter_length_eq("name", 3)
```

### `df:filter_length_gt(column, length) -> DataFrame`

Keeps string rows strictly longer than the given length.

```lua
local matched = df:filter_length_gt("name", 3)
```

### `df:filter_length_lt(column, length) -> DataFrame`

Keeps string rows strictly shorter than the given length.

```lua
local matched = df:filter_length_lt("name", 3)
```

### `df:filter_length_gte(column, length) -> DataFrame`

Keeps string rows at least as long as the given length.

```lua
local matched = df:filter_length_gte("name", 3)
```

### `df:filter_length_lte(column, length) -> DataFrame`

Keeps string rows at most as long as the given length.

```lua
local matched = df:filter_length_lte("name", 3)
```

### `df:filter_length_not_eq(column, length) -> DataFrame`

Keeps string rows whose length differs from the given length.

```lua
local matched = df:filter_length_not_eq("name", 3)
```

### `df:filter_length_not_between(column, min_length, max_length) -> DataFrame`

Keeps string rows whose length is outside the inclusive bounds.

```lua
local matched = df:filter_length_not_between("name", 3, 3)
```

### `df:filter_length_between(column, min_length, max_length) -> DataFrame`

Keeps string rows whose length is within the inclusive bounds.

```lua
local matched = df:filter_length_between("name", 3, 4)
```

### `df:count_length_between(column, min_length, max_length) -> integer`

Counts string rows whose length is within the inclusive bounds.

```lua
local count = df:count_length_between("name", 3, 4)
```

### `df:count_length_eq(column, length) -> integer`

Counts string rows with exactly the given character length.

```lua
local count = df:count_length_eq("name", 3)
```

### `df:count_length_gt(column, length) -> integer`

Counts string rows strictly longer than the given length.

```lua
local count = df:count_length_gt("name", 3)
```

### `df:count_length_lt(column, length) -> integer`

Counts string rows strictly shorter than the given length.

```lua
local count = df:count_length_lt("name", 3)
```

### `df:count_length_gte(column, length) -> integer`

Counts string rows at least as long as the given length.

```lua
local count = df:count_length_gte("name", 3)
```

### `df:count_length_lte(column, length) -> integer`

Counts string rows at most as long as the given length.

```lua
local count = df:count_length_lte("name", 3)
```

### `df:count_length_not_between(column, min_length, max_length) -> integer`

Counts string rows whose length is outside the inclusive bounds.

```lua
local count = df:count_length_not_between("name", 3, 3)
```

### `df:is_length_eq(column, length [, name]) -> DataFrame`

Appends a Boolean marker true when the string has exactly the given length.

```lua
local marked = df:is_length_eq("name", 3)
```

### `df:is_length_gt(column, length [, name]) -> DataFrame`

Appends a Boolean marker true when the string is strictly longer than the given
length.

```lua
local marked = df:is_length_gt("name", 3)
```

### `df:is_length_lt(column, length [, name]) -> DataFrame`

Appends a Boolean marker true when the string is strictly shorter than the given
length.

```lua
local marked = df:is_length_lt("name", 3)
```

### `df:is_length_gte(column, length [, name]) -> DataFrame`

Appends a Boolean marker true when the string is at least as long as the given
length.

```lua
local marked = df:is_length_gte("name", 3)
```

### `df:is_length_lte(column, length [, name]) -> DataFrame`

Appends a Boolean marker true when the string is at most as long as the given
length.

```lua
local marked = df:is_length_lte("name", 3)
```

### `df:is_length_not_eq(column, length [, name]) -> DataFrame`

Appends a Boolean marker true when the string length differs from the given
length.

```lua
local marked = df:is_length_not_eq("name", 3)
```

### `df:is_length_between(column, min_length, max_length [, name]) -> DataFrame`

Appends a Boolean marker true when the string length is within the inclusive
bounds.

```lua
local marked = df:is_length_between("name", 3, 4)
```

### `df:is_length_not_between(column, min_length, max_length [, name]) -> DataFrame`

Appends a Boolean marker true when the string length is outside the inclusive
bounds.

```lua
local marked = df:is_length_not_between("name", 3, 3)
```

### `df:has_length_eq(column, length) -> boolean`

Reports whether any string has exactly the given length.

```lua
local present = df:has_length_eq("name", 3)
```

### `df:has_length_gt(column, length) -> boolean`

Reports whether any string is strictly longer than the given length.

```lua
local present = df:has_length_gt("name", 3)
```

### `df:has_length_lt(column, length) -> boolean`

Reports whether any string is strictly shorter than the given length.

```lua
local present = df:has_length_lt("name", 3)
```

### `df:has_length_gte(column, length) -> boolean`

Reports whether any string is at least as long as the given length.

```lua
local present = df:has_length_gte("name", 3)
```

### `df:has_length_lte(column, length) -> boolean`

Reports whether any string is at most as long as the given length.

```lua
local present = df:has_length_lte("name", 3)
```

### `df:has_length_between(column, min_length, max_length) -> boolean`

Reports whether any string length is within the inclusive bounds.

```lua
local present = df:has_length_between("name", 3, 4)
```

### `df:has_length_not_between(column, min_length, max_length) -> boolean`

Reports whether any string length is outside the inclusive bounds.

```lua
local present = df:has_length_not_between("name", 3, 3)
```

### `df:trim(column [, name]) -> DataFrame`

Appends whitespace-trimmed values from a `str` column named `name` (default
`"trim"`). Null values stay null.

```lua
local cleaned = df:trim("name")
```

### `df:ltrim(column [, name]) -> DataFrame`

Appends left-trimmed values from a `str` column named `name` (default
`"ltrim"`). Null values stay null.

```lua
local cleaned = df:ltrim("name")
```

### `df:rtrim(column [, name]) -> DataFrame`

Appends right-trimmed values from a `str` column named `name` (default
`"rtrim"`). Null values stay null.

```lua
local cleaned = df:rtrim("name")
```

### `df:is_trimmed(column [, name]) -> DataFrame`

Appends a Boolean marker true when the string has no surrounding whitespace to
trim.

```lua
local marked = df:is_trimmed("name")
```

### `df:has_leading_whitespace(column [, name]) -> DataFrame`

Appends a Boolean marker true when the string starts with whitespace.

```lua
local marked = df:has_leading_whitespace("name")
```

### `df:has_trailing_whitespace(column [, name]) -> DataFrame`

Appends a Boolean marker true when the string ends with whitespace.

```lua
local marked = df:has_trailing_whitespace("name")
```

### `df:count_has_leading_whitespace(column) -> integer`

Counts strings starting with whitespace.

```lua
local count = df:count_has_leading_whitespace("name")
```

### `df:count_has_trailing_whitespace(column) -> integer`

Counts strings ending with whitespace.

```lua
local count = df:count_has_trailing_whitespace("name")
```

### `df:has_not_leading_whitespace(column [, name]) -> DataFrame`

Appends a Boolean marker true when the string has no leading whitespace.

```lua
local marked = df:has_not_leading_whitespace("name")
```

### `df:has_not_trailing_whitespace(column [, name]) -> DataFrame`

Appends a Boolean marker true when the string has no trailing whitespace.

```lua
local marked = df:has_not_trailing_whitespace("name")
```

### `df:count_not_has_leading_whitespace(column) -> integer`

Counts strings without leading whitespace.

```lua
local count = df:count_not_has_leading_whitespace("name")
```

### `df:count_not_has_trailing_whitespace(column) -> integer`

Counts strings without trailing whitespace.

```lua
local count = df:count_not_has_trailing_whitespace("name")
```

### `df:filter_is_trimmed(column) -> DataFrame`

Keeps strings with no surrounding whitespace to trim.

```lua
local matched = df:filter_is_trimmed("name")
```

### `df:filter_has_leading_whitespace(column) -> DataFrame`

Keeps strings starting with whitespace.

```lua
local matched = df:filter_has_leading_whitespace("name")
```

### `df:filter_has_trailing_whitespace(column) -> DataFrame`

Keeps strings ending with whitespace.

```lua
local matched = df:filter_has_trailing_whitespace("name")
```

### `df:filter_not_has_leading_whitespace(column) -> DataFrame`

Keeps strings without leading whitespace.

```lua
local matched = df:filter_not_has_leading_whitespace("name")
```

### `df:filter_not_has_trailing_whitespace(column) -> DataFrame`

Keeps strings without trailing whitespace.

```lua
local matched = df:filter_not_has_trailing_whitespace("name")
```

### `df:has_edge_whitespace(column [, name]) -> DataFrame`

Appends a Boolean marker true when the string has leading or trailing
whitespace.

```lua
local marked = df:has_edge_whitespace("name")
```

### `df:count_edge_whitespace(column) -> integer`

Counts strings with leading or trailing whitespace.

```lua
local count = df:count_edge_whitespace("name")
```

### `df:has_not_edge_whitespace(column [, name]) -> DataFrame`

Appends a Boolean marker true when the string has no leading or trailing
whitespace.

```lua
local marked = df:has_not_edge_whitespace("name")
```

### `df:count_not_has_edge_whitespace(column) -> integer`

Counts strings without leading or trailing whitespace.

```lua
local count = df:count_not_has_edge_whitespace("name")
```

### `df:filter_has_edge_whitespace(column) -> DataFrame`

Keeps strings with leading or trailing whitespace.

```lua
local matched = df:filter_has_edge_whitespace("name")
```

### `df:filter_not_has_edge_whitespace(column) -> DataFrame`

Keeps strings without leading or trailing whitespace.

```lua
local matched = df:filter_not_has_edge_whitespace("name")
```

### `df:replace_str(column, old, new [, name]) -> DataFrame`

Appends a `str` column named `name` (default `"replace_str"`) replacing every
literal occurrence of the non-empty `old` string with `new`. `new` may be
empty. Null source values stay null.

```lua
local renamed = df:replace_str("name", "a", "A")
```

### `df:substr(column, start, length [, name]) -> DataFrame`

Appends a `str` column named `name` (default `"substr"`) containing the
1-based character substring beginning at `start` with `length` characters.
`length` may be `0`; null source values stay null.

```lua
local middle = df:substr("name", 2, 2)
```

Non-string or unknown source columns, non-`str` dtypes, empty or non-string
replacement values, non-positive or fractional starts, negative lengths,
empty or colliding output names, and closed frames are errors.

### `df:pad_left(column, width [, fill [, name]]) -> DataFrame`

Appends a `str` column named `name` (default `"pad_left"`) padded on the left
to `width` characters using `fill` (default a space). `width` must be a
positive integer and `fill` a non-empty string.

```lua
local padded = df:pad_left("name", 5, "x")
```

### `df:pad_right(column, width [, fill [, name]]) -> DataFrame`

Appends a right-padded `str` column named `name` (default `"pad_right"`) with
the same validation as `pad_left`.

```lua
local padded = df:pad_right("name", 5)
```

### `df:pad_left_zeros(column, width [, name]) -> DataFrame`

Left-pads a string column with `"0"`.

```lua
local padded = df:pad_left_zeros("id", 5)
```

### `df:pad_right_zeros(column, width [, name]) -> DataFrame`

Right-pads a string column with `"0"`.

```lua
local padded = df:pad_right_zeros("id", 5)
```

### `df:pad_left_spaces(column, width [, name]) -> DataFrame`

Left-pads a string column with spaces.

```lua
local padded = df:pad_left_spaces("name", 5)
```

### `df:pad_right_spaces(column, width [, name]) -> DataFrame`

Right-pads a string column with spaces.

```lua
local padded = df:pad_right_spaces("name", 5)
```

### `df:pad_center(column, width [, fill, name]) -> DataFrame`

Centers a string within `width`, using `fill` (default space). Values already at
least `width` long are unchanged.

```lua
local centered = df:pad_center("name", 5, ".")
```

### `df:repeat_str(column, count [, name]) -> DataFrame`

Appends a `str` column named `name` (default `"repeat_str"`) repeating the
source `count` times. `count` must be an integer from `0` through `1000`; zero
produces an empty string.

```lua
local repeated = df:repeat_str("name", 2)
```

### `df:reverse_str(column [, name]) -> DataFrame`

Appends a reversed `str` column named `name` (default `"reverse_str"`). Null
values stay null.

```lua
local reversed = df:reverse_str("name")
```

### `df:capitalize(column [, name]) -> DataFrame`

Appends a `str` column named `name` (default `"capitalize"`) with the first
character uppercased and the remaining characters lowercased. Null values stay
null.

```lua
local capitalized = df:capitalize("name")
```

Non-string or unknown source columns, non-`str` dtypes, non-positive or
fractional widths, empty fills, invalid repeat counts, empty or colliding
output names, and closed frames are errors.

### `df:left(column, count [, name]) -> DataFrame`

Appends the first `count` characters of a `str` column named `name` (default
`"left"`). `count` must be a non-negative integer.

```lua
local prefix = df:left("name", 2)
```

### `df:right(column, count [, name]) -> DataFrame`

Appends the last `count` characters of a `str` column named `name` (default
`"right"`).

```lua
local suffix = df:right("name", 2)
```

### `df:prepend_str(column, prefix [, name]) -> DataFrame`

Prepends a string literal to each value, named `name` (default
`"prepend_str"`).

```lua
local decorated = df:prepend_str("name", "<")
```

### `df:append_str(column, suffix [, name]) -> DataFrame`

Appends a string literal to each value, named `name` (default `"append_str"`).

```lua
local decorated = df:append_str("name", ">")
```

### `df:surround_str(column, left, right [, name]) -> DataFrame`

Wraps each value with `left` and `right` literals, named `name` (default
`"surround_str"`).

```lua
local decorated = df:surround_str("name", "[", "]")
```

### `df:quote_str(column [, name]) -> DataFrame`

Wraps each value in single quotes, named `name` (default `"quote_str"`).

```lua
local quoted = df:quote_str("name")
```

### `df:parenthesize(column [, name]) -> DataFrame`

Wraps each value in parentheses, named `name` (default `"parenthesize"`).

```lua
local wrapped = df:parenthesize("name")
```

Non-string or unknown columns, non-string literals, empty or colliding output
names, and closed frames are errors.

### `df:square_bracket(column [, name]) -> DataFrame`

Wraps each value in square brackets.

```lua
local wrapped = df:square_bracket("name")
```

### `df:brace_str(column [, name]) -> DataFrame`

Wraps each value in curly braces.

```lua
local wrapped = df:brace_str("name")
```

### `df:angle_bracket(column [, name]) -> DataFrame`

Wraps each value in angle brackets.

```lua
local wrapped = df:angle_bracket("name")
```

### `df:double_quote_str(column [, name]) -> DataFrame`

Wraps each value in double quotes.

```lua
local wrapped = df:double_quote_str("name")
```

### `df:backtick_str(column [, name]) -> DataFrame`

Wraps each value in backticks.

```lua
local wrapped = df:backtick_str("name")
```

### `df:equals_signs(column [, name]) -> DataFrame`

Wraps each value in equals signs.

```lua
local wrapped = df:equals_signs("name")
```

### `df:pipe_str(column [, name]) -> DataFrame`

Wraps each value in vertical bars.

```lua
local wrapped = df:pipe_str("name")
```

### `df:slash_str(column [, name]) -> DataFrame`

Wraps each value in slashes.

```lua
local wrapped = df:slash_str("name")
```

### `df:tilde_str(column [, name]) -> DataFrame`

Wraps each value in tildes.

```lua
local wrapped = df:tilde_str("name")
```

### `df:asterisk_str(column [, name]) -> DataFrame`

Wraps each value in asterisks.

```lua
local wrapped = df:asterisk_str("name")
```

### `df:remove_spaces(column [, name]) -> DataFrame`

Removes ASCII spaces from each value, named `name` (default
`"remove_spaces"`).

```lua
local compact = df:remove_spaces("name")
```

### `df:remove_tabs(column [, name]) -> DataFrame`

Removes tab characters, named `name` (default `"remove_tabs"`).

```lua
local compact = df:remove_tabs("name")
```

### `df:remove_newlines(column [, name]) -> DataFrame`

Removes newline characters, named `name` (default `"remove_newlines"`).

```lua
local compact = df:remove_newlines("name")
```

### `df:remove_carriage_returns(column [, name]) -> DataFrame`

Removes carriage-return characters, named `name` (default
`"remove_carriage_returns"`).

```lua
local compact = df:remove_carriage_returns("name")
```

### `df:remove_whitespace(column [, name]) -> DataFrame`

Removes spaces, tabs, newlines, and carriage returns, named `name` (default
`"remove_whitespace"`).

```lua
local compact = df:remove_whitespace("name")
```

### `df:remove_hyphens(column [, name]) -> DataFrame`

Removes hyphens, named `name` (default `"remove_hyphens"`).

```lua
local compact = df:remove_hyphens("name")
```

### `df:remove_underscores(column [, name]) -> DataFrame`

Removes underscores, named `name` (default `"remove_underscores"`).

```lua
local compact = df:remove_underscores("name")
```

### `df:remove_dots(column [, name]) -> DataFrame`

Removes periods, named `name` (default `"remove_dots"`).

```lua
local compact = df:remove_dots("name")
```

### `df:remove_slashes(column [, name]) -> DataFrame`

Removes forward slashes, named `name` (default `"remove_slashes"`).

```lua
local compact = df:remove_slashes("name")
```

### `df:remove_backslashes(column [, name]) -> DataFrame`

Removes backslashes, named `name` (default `"remove_backslashes"`).

```lua
local compact = df:remove_backslashes("name")
```

### `df:remove_commas(column [, name]) -> DataFrame`

Removes commas, named `name` (default `"remove_commas"`).

```lua
local compact = df:remove_commas("name")
```

### `df:remove_colons(column [, name]) -> DataFrame`

Removes colons, named `name` (default `"remove_colons"`).

```lua
local compact = df:remove_colons("name")
```

### `df:remove_semicolons(column [, name]) -> DataFrame`

Removes semicolons, named `name` (default `"remove_semicolons"`).

```lua
local compact = df:remove_semicolons("name")
```

### `df:remove_quotes(column [, name]) -> DataFrame`

Removes single and double quotes, named `name` (default `"remove_quotes"`).

```lua
local compact = df:remove_quotes("name")
```

### `df:remove_parentheses(column [, name]) -> DataFrame`

Removes opening and closing parentheses, named `name` (default
`"remove_parentheses"`).

```lua
local compact = df:remove_parentheses("name")
```

### `df:remove_pipes(column [, name]) -> DataFrame`

Removes pipe characters from a string column.

```lua
local compact = df:remove_pipes("name")
```

### `df:remove_asterisks(column [, name]) -> DataFrame`

Removes asterisks from a string column.

```lua
local compact = df:remove_asterisks("name")
```

### `df:remove_plus_signs(column [, name]) -> DataFrame`

Removes plus signs from a string column.

```lua
local compact = df:remove_plus_signs("name")
```

### `df:remove_exclamation_marks(column [, name]) -> DataFrame`

Removes exclamation marks from a string column.

```lua
local compact = df:remove_exclamation_marks("name")
```

### `df:remove_question_marks(column [, name]) -> DataFrame`

Removes question marks from a string column.

```lua
local compact = df:remove_question_marks("name")
```

### `df:remove_square_brackets(column [, name]) -> DataFrame`

Removes opening and closing square brackets from a string column.

```lua
local compact = df:remove_square_brackets("name")
```

### `df:remove_curly_braces(column [, name]) -> DataFrame`

Removes opening and closing curly braces from a string column.

```lua
local compact = df:remove_curly_braces("name")
```

### `df:remove_equals_signs(column [, name]) -> DataFrame`

Removes equals signs from a string column.

```lua
local compact = df:remove_equals_signs("name")
```

### `df:remove_at_signs(column [, name]) -> DataFrame`

Removes at signs from a string column.

```lua
local compact = df:remove_at_signs("name")
```

### `df:remove_hash_signs(column [, name]) -> DataFrame`

Removes hash signs from a string column.

```lua
local compact = df:remove_hash_signs("name")
```

### `df:remove_percent_signs(column [, name]) -> DataFrame`

Removes percent signs from a string column.

```lua
local compact = df:remove_percent_signs("name")
```

### `df:remove_dollar_signs(column [, name]) -> DataFrame`

Removes dollar signs from a string column.

```lua
local compact = df:remove_dollar_signs("name")
```

### `df:remove_caret_signs(column [, name]) -> DataFrame`

Removes caret signs from a string column.

```lua
local compact = df:remove_caret_signs("name")
```

### `df:remove_tildes(column [, name]) -> DataFrame`

Removes tildes from a string column.

```lua
local compact = df:remove_tildes("name")
```

### `df:remove_ampersands(column [, name]) -> DataFrame`

Removes ampersands from a string column.

```lua
local compact = df:remove_ampersands("name")
```

### `df:remove_digits(column [, name]) -> DataFrame`

Removes ASCII digits (`0`–`9`) from a string column.

```lua
local compact = df:remove_digits("name")
```

### `df:remove_binary_digits(column [, name]) -> DataFrame`

Removes binary digits (`0` and `1`) from a string column.

```lua
local compact = df:remove_binary_digits("name")
```

### `df:remove_apostrophes(column [, name]) -> DataFrame`

Removes apostrophes from a string column.

```lua
local compact = df:remove_apostrophes("name")
```

### `df:remove_backticks(column [, name]) -> DataFrame`

Removes backticks from a string column.

```lua
local compact = df:remove_backticks("name")
```

### `df:remove_angle_brackets(column [, name]) -> DataFrame`

Removes opening and closing angle brackets from a string column.

```lua
local compact = df:remove_angle_brackets("name")
```

### `df:remove_lowercase_letters(column [, name]) -> DataFrame`

Removes lowercase ASCII letters (`a`–`z`).

```lua
local compact = df:remove_lowercase_letters("name")
```

### `df:remove_uppercase_letters(column [, name]) -> DataFrame`

Removes uppercase ASCII letters (`A`–`Z`).

```lua
local compact = df:remove_uppercase_letters("name")
```

### `df:remove_vowels(column [, name]) -> DataFrame`

Removes ASCII vowels (`a`, `e`, `i`, `o`, `u`, and uppercase forms).

```lua
local compact = df:remove_vowels("name")
```

### `df:remove_even_digits(column [, name]) -> DataFrame`

Removes even ASCII digits (`0`, `2`, `4`, `6`, `8`).

```lua
local compact = df:remove_even_digits("name")
```

### `df:remove_odd_digits(column [, name]) -> DataFrame`

Removes odd ASCII digits (`1`, `3`, `5`, `7`, `9`).

```lua
local compact = df:remove_odd_digits("name")
```

### `df:remove_lowercase_vowels(column [, name]) -> DataFrame`

Removes lowercase ASCII vowels (`a`, `e`, `i`, `o`, `u`).

```lua
local compact = df:remove_lowercase_vowels("name")
```

### `df:remove_uppercase_vowels(column [, name]) -> DataFrame`

Removes uppercase ASCII vowels (`A`, `E`, `I`, `O`, `U`).

```lua
local compact = df:remove_uppercase_vowels("name")
```

### `df:remove_hex_letters(column [, name]) -> DataFrame`

Removes ASCII hexadecimal letters (`a`–`f`, `A`–`F`).

```lua
local compact = df:remove_hex_letters("name")
```

### `df:remove_lowercase_hex_letters(column [, name]) -> DataFrame`

Removes lowercase ASCII hexadecimal letters (`a`–`f`).

```lua
local compact = df:remove_lowercase_hex_letters("name")
```

### `df:remove_uppercase_hex_letters(column [, name]) -> DataFrame`

Removes uppercase ASCII hexadecimal letters (`A`–`F`).

```lua
local compact = df:remove_uppercase_hex_letters("name")
```

### `df:remove_octal_digits(column [, name]) -> DataFrame`

Removes octal ASCII digits (`0`–`7`).

```lua
local compact = df:remove_octal_digits("name")
```

### `df:remove_nonzero_digits(column [, name]) -> DataFrame`

Removes non-zero ASCII digits (`1`–`9`).

```lua
local compact = df:remove_nonzero_digits("name")
```

### `df:remove_nonbinary_digits(column [, name]) -> DataFrame`

Removes ASCII digits other than `0` and `1`.

```lua
local compact = df:remove_nonbinary_digits("name")
```

### `df:remove_lowercase_consonants(column [, name]) -> DataFrame`

Removes lowercase ASCII consonants.

```lua
local compact = df:remove_lowercase_consonants("name")
```

### `df:remove_uppercase_consonants(column [, name]) -> DataFrame`

Removes uppercase ASCII consonants.

```lua
local compact = df:remove_uppercase_consonants("name")
```

### `df:remove_hex_digits(column [, name]) -> DataFrame`

Removes ASCII hexadecimal digits (`0`–`9`, `a`–`f`, `A`–`F`).

```lua
local compact = df:remove_hex_digits("name")
```

### `df:remove_lowercase_hex_digits(column [, name]) -> DataFrame`

Removes lowercase ASCII hexadecimal digits (`0`–`9`, `a`–`f`).

```lua
local compact = df:remove_lowercase_hex_digits("name")
```

### `df:remove_uppercase_hex_digits(column [, name]) -> DataFrame`

Removes uppercase ASCII hexadecimal digits (`0`–`9`, `A`–`F`).

```lua
local compact = df:remove_uppercase_hex_digits("name")
```

### `df:remove_brackets(column [, name]) -> DataFrame`

Removes round, square, and curly brackets.

```lua
local compact = df:remove_brackets("name")
```

### `df:remove_punctuation(column [, name]) -> DataFrame`

Removes ASCII punctuation characters.

```lua
local compact = df:remove_punctuation("name")
```

Non-string or unknown columns, colliding output names, and closed frames are
errors.

### `df:strip_prefix(column, prefix [, name]) -> DataFrame`

Removes one leading non-empty literal `prefix` when present, otherwise leaves
the value unchanged. The result is named `name` (default `"strip_prefix"`).

```lua
local stripped = df:strip_prefix("name", "pre-")
```

### `df:strip_suffix(column, suffix [, name]) -> DataFrame`

Removes one trailing non-empty literal `suffix` when present, otherwise leaves
the value unchanged. The result is named `name` (default `"strip_suffix"`).

```lua
local stripped = df:strip_suffix("name", "-old")
```

### `df:strip_prefix_ignore_case(column, prefix [, name]) -> DataFrame`

Removes one leading non-empty literal prefix when present, ignoring ASCII case.

```lua
local stripped = df:strip_prefix_ignore_case("name", "PRE-")
```

### `df:strip_suffix_ignore_case(column, suffix [, name]) -> DataFrame`

Removes one trailing non-empty literal suffix when present, ignoring ASCII case.

```lua
local stripped = df:strip_suffix_ignore_case("name", "-OLD")
```

### `df:ensure_prefix(column, prefix [, name]) -> DataFrame`

Prepends a non-empty literal prefix when the string does not already start with
it.

```lua
local ensured = df:ensure_prefix("name", "pre-")
```

### `df:ensure_suffix(column, suffix [, name]) -> DataFrame`

Appends a non-empty literal suffix when the string does not already end with
it.

```lua
local ensured = df:ensure_suffix("name", "-end")
```

### `df:strip_affixes(column, prefix, suffix [, name]) -> DataFrame`

Removes one leading prefix and one trailing suffix when present.

```lua
local stripped = df:strip_affixes("name", "pre-", "-end")
```

### `df:ensure_prefix_ignore_case(column, prefix [, name]) -> DataFrame`

Prepends a non-empty literal prefix when the string does not start with it,
ignoring ASCII case.

```lua
local ensured = df:ensure_prefix_ignore_case("name", "PRE-")
```

### `df:ensure_suffix_ignore_case(column, suffix [, name]) -> DataFrame`

Appends a non-empty literal suffix when the string does not end with it,
ignoring ASCII case.

```lua
local ensured = df:ensure_suffix_ignore_case("name", "-END")
```

### `df:ensure_affixes(column, prefix, suffix [, name]) -> DataFrame`

Ensures both a leading prefix and trailing suffix around each string.

```lua
local ensured = df:ensure_affixes("name", "pre-", "-end")
```

### `df:ensure_affixes_ignore_case(column, prefix, suffix [, name]) -> DataFrame`

Ensures leading/trailing affixes around each string, ignoring ASCII case.

```lua
local ensured = df:ensure_affixes_ignore_case("name", "PRE-", "-END")
```

### `df:strip_affixes_ignore_case(column, prefix, suffix [, name]) -> DataFrame`

Removes one leading prefix and one trailing suffix when present, ignoring ASCII
case.

```lua
local stripped = df:strip_affixes_ignore_case("name", "PRE-", "-END")
```

### `df:count_substring(column, needle [, name]) -> DataFrame`

Counts non-overlapping occurrences of the non-empty literal `needle` in a `str`
column, named `name` (default `"count_substring"`).

```lua
local count = df:count_substring("name", "a")
```

### `df:is_alpha(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_alpha"`) that is true when
the value contains only ASCII letters.

```lua
local alpha = df:is_alpha("name")
```

### `df:is_digit(column [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"is_digit"`) that is true when
the value contains only ASCII digits.

```lua
local digits = df:is_digit("name")
```

### `df:is_not_alpha(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not only ASCII letters.

```lua
local marker = df:is_not_alpha("name")
```

### `df:is_not_digit(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not only ASCII digits.

```lua
local marker = df:is_not_digit("name")
```

### `df:is_not_alnum(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not only ASCII letters/digits.

```lua
local marker = df:is_not_alnum("name")
```

### `df:is_not_uppercase(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not uppercase.

```lua
local marker = df:is_not_uppercase("name")
```

### `df:is_not_lowercase(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not lowercase.

```lua
local marker = df:is_not_lowercase("name")
```

Non-string or unknown columns, empty affixes or needles, colliding marker
names, and closed frames are errors.

### `df:is_integer_string(column [, name]) -> DataFrame`

Appends a Boolean marker that is true for an optionally signed decimal integer
string, named `name` (default `"is_integer_string"`).

```lua
local integers = df:is_integer_string("value")
```

### `df:is_decimal_string(column [, name]) -> DataFrame`

Appends a Boolean marker that is true for an optionally signed decimal string,
including forms such as `1`, `1.`, `.5`, and `-2.75`, named `name` (default
`"is_decimal_string"`).

```lua
local decimals = df:is_decimal_string("value")
```

### `df:is_hex_string(column [, name]) -> DataFrame`

Appends a Boolean marker that is true when the value contains only hexadecimal
digits, named `name` (default `"is_hex_string"`).

```lua
local hex = df:is_hex_string("value")
```

### `df:is_uuid(column [, name]) -> DataFrame`

Appends a Boolean marker that is true for a canonical UUID shape, named `name`
(default `"is_uuid"`). It validates shape, not version bits.

```lua
local ids = df:is_uuid("value")
```

### `df:is_email(column [, name]) -> DataFrame`

Appends a Boolean marker that is true for a simple `local@domain.tld` shape,
named `name` (default `"is_email"`). It is a syntactic check, not full RFC
validation.

```lua
local emails = df:is_email("value")
```

### `df:is_not_integer_string(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not an optionally signed
integer string.

```lua
local marker = df:is_not_integer_string("value")
```

### `df:is_not_decimal_string(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not an optionally signed
decimal string.

```lua
local marker = df:is_not_decimal_string("value")
```

### `df:is_not_hex_string(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not only hexadecimal digits.

```lua
local marker = df:is_not_hex_string("value")
```

### `df:is_not_uuid(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value does not have a canonical UUID
shape.

```lua
local marker = df:is_not_uuid("value")
```

### `df:is_not_email(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value does not have a simple email
shape.

```lua
local marker = df:is_not_email("value")
```

Non-string or unknown columns, colliding marker names, and closed frames are
errors.

### `df:is_ipv4(column [, name]) -> DataFrame`

Appends a Boolean marker that is true for a dotted-quad IPv4 address with
octets in `0..255`, named `name` (default `"is_ipv4"`).

```lua
local addresses = df:is_ipv4("value")
```

### `df:is_url(column [, name]) -> DataFrame`

Appends a Boolean marker that is true for a scheme-based URL shape such as
`https://host/path`, named `name` (default `"is_url"`). It is a syntactic
check, not a full URL parser.

```lua
local urls = df:is_url("value")
```

### `df:is_date_string(column [, name]) -> DataFrame`

Appends a Boolean marker that is true for a `YYYY-MM-DD` shape, named `name`
(default `"is_date_string"`). Calendar validity is not checked.

```lua
local dates = df:is_date_string("value")
```

### `df:is_time_string(column [, name]) -> DataFrame`

Appends a Boolean marker that is true for `HH:MM` or `HH:MM:SS` shapes, named
`name` (default `"is_time_string"`). Range validity is not checked.

```lua
local times = df:is_time_string("value")
```

### `df:is_datetime_string(column [, name]) -> DataFrame`

Appends a Boolean marker that is true for a date followed by `T` or space and a
time, named `name` (default `"is_datetime_string"`). Calendar and clock
validity are not checked.

```lua
local stamps = df:is_datetime_string("value")
```

### `df:is_not_ipv4(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value does not have a dotted-quad IPv4
shape.

```lua
local marker = df:is_not_ipv4("value")
```

### `df:is_not_url(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value does not have a scheme-based URL
shape.

```lua
local marker = df:is_not_url("value")
```

### `df:is_not_date_string(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value does not have a `YYYY-MM-DD`
shape.

```lua
local marker = df:is_not_date_string("value")
```

### `df:is_not_time_string(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value does not have an `HH:MM` or
`HH:MM:SS` shape.

```lua
local marker = df:is_not_time_string("value")
```

### `df:is_not_datetime_string(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value does not have a date-and-time
shape.

```lua
local marker = df:is_not_datetime_string("value")
```

Non-string or unknown columns, colliding marker names, and closed frames are
errors.

### `df:is_uppercase(column [, name]) -> DataFrame`

Appends a Boolean marker that is true when the value equals its uppercase form
and contains at least one cased character, named `name` (default
`"is_uppercase"`).

```lua
local upper = df:is_uppercase("value")
```

### `df:is_lowercase(column [, name]) -> DataFrame`

Appends a Boolean marker that is true when the value equals its lowercase form
and contains at least one cased character, named `name` (default
`"is_lowercase"`).

```lua
local lower = df:is_lowercase("value")
```

### `df:is_alnum(column [, name]) -> DataFrame`

Appends a Boolean marker true for strings with only ASCII letters and digits.

```lua
local marker = df:is_alnum("value")
```

### `df:is_printable_ascii(column [, name]) -> DataFrame`

Appends a Boolean marker true for strings with printable ASCII characters.

```lua
local marker = df:is_printable_ascii("value")
```

### `df:is_snake_case(column [, name]) -> DataFrame`

Appends a Boolean marker true for lower_snake_case strings.

```lua
local marker = df:is_snake_case("value")
```

### `df:is_kebab_case(column [, name]) -> DataFrame`

Appends a Boolean marker true for lower-kebab-case strings.

```lua
local marker = df:is_kebab_case("value")
```

### `df:is_camel_case(column [, name]) -> DataFrame`

Appends a Boolean marker true for lowerCamelCase strings.

```lua
local marker = df:is_camel_case("value")
```

### `df:is_pascal_case(column [, name]) -> DataFrame`

Appends a Boolean marker true for PascalCase strings.

```lua
local marker = df:is_pascal_case("value")
```

### `df:is_upper_snake_case(column [, name]) -> DataFrame`

Appends a Boolean marker true for `UPPER_SNAKE_CASE` strings.

```lua
local marker = df:is_upper_snake_case("value")
```

### `df:is_upper_kebab_case(column [, name]) -> DataFrame`

Appends a Boolean marker true for `UPPER-KEBAB-CASE` strings.

```lua
local marker = df:is_upper_kebab_case("value")
```

### `df:is_title_case(column [, name]) -> DataFrame`

Appends a Boolean marker true for `Title Case` words.

```lua
local marker = df:is_title_case("value")
```

### `df:is_sentence_case(column [, name]) -> DataFrame`

Appends a Boolean marker true for `Sentence case` words.

```lua
local marker = df:is_sentence_case("value")
```

### `df:is_not_printable_ascii(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value has non-printable or non-ASCII
characters.

```lua
local marker = df:is_not_printable_ascii("value")
```

### `df:is_not_upper_snake_case(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not `UPPER_SNAKE_CASE`.

```lua
local marker = df:is_not_upper_snake_case("value")
```

### `df:is_not_upper_kebab_case(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not `UPPER-KEBAB-CASE`.

```lua
local marker = df:is_not_upper_kebab_case("value")
```

### `df:is_not_title_case(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not `Title Case` words.

```lua
local marker = df:is_not_title_case("value")
```

### `df:is_not_sentence_case(column [, name]) -> DataFrame`

Appends a Boolean marker true when the value is not `Sentence case` words.

```lua
local marker = df:is_not_sentence_case("value")
```

### `df:is_equal_ignore_case(column, value [, name]) -> DataFrame`

Appends a Boolean marker true when a string equals a literal, ignoring ASCII
case.

```lua
local marker = df:is_equal_ignore_case("name", "ANA")
```

### `df:is_not_equal_ignore_case(column, value [, name]) -> DataFrame`

Appends a Boolean marker true when a string differs from a literal, ignoring
ASCII case.

```lua
local marker = df:is_not_equal_ignore_case("name", "ANA")
```

### `df:is_less_ignore_case(column, value [, name]) -> DataFrame`

Appends a Boolean marker true when a string is lexicographically less than a
literal, ignoring ASCII case.

```lua
local marker = df:is_less_ignore_case("name", "ANA")
```

### `df:is_less_equal_ignore_case(column, value [, name]) -> DataFrame`

Appends a Boolean marker true when a string is lexicographically at most a
literal, ignoring ASCII case.

```lua
local marker = df:is_less_equal_ignore_case("name", "ANA")
```

### `df:is_greater_ignore_case(column, value [, name]) -> DataFrame`

Appends a Boolean marker true when a string is lexicographically greater than a
literal, ignoring ASCII case.

```lua
local marker = df:is_greater_ignore_case("name", "ANA")
```

### `df:has_uppercase(column [, name]) -> DataFrame`

Appends a Boolean marker that is true when lowercasing the value changes it,
named `name` (default `"has_uppercase"`).

```lua
local mixed = df:has_uppercase("value")
```

### `df:has_lowercase(column [, name]) -> DataFrame`

Appends a Boolean marker that is true when uppercasing the value changes it,
named `name` (default `"has_lowercase"`).

```lua
local mixed = df:has_lowercase("value")
```

### `df:has_digit(column [, name]) -> DataFrame`

Appends a Boolean marker that is true when the value contains an ASCII digit,
named `name` (default `"has_digit"`).

```lua
local numbered = df:has_digit("value")
```

Non-string or unknown columns, colliding marker names, and closed frames are
errors.

### `df:split_part(column, separator, index [, name]) -> DataFrame`

Appends the 1-based field `index` from splitting a `str` column by the
non-empty literal `separator`. The result is named `name` (default
`"split_part"`). Missing fields produce an empty string.

```lua
local field = df:split_part("name", "a", 2)
```

### `df:split_first(column, separator [, name]) -> DataFrame`

Appends the first separator-delimited field.

```lua
local field = df:split_first("name", "-")
```

### `df:split_second(column, separator [, name]) -> DataFrame`

Appends the second separator-delimited field.

```lua
local field = df:split_second("name", "-")
```

### `df:split_third(column, separator [, name]) -> DataFrame`

Appends the third separator-delimited field.

```lua
local field = df:split_third("name", "-")
```

### `df:split_last(column, separator [, name]) -> DataFrame`

Appends the last separator-delimited field.

```lua
local field = df:split_last("name", "-")
```

### `df:split_penultimate(column, separator [, name]) -> DataFrame`

Appends the second-to-last separator-delimited field, or an empty string when
fewer than two fields exist.

```lua
local field = df:split_penultimate("name", "-")
```

### `df:before(column, separator [, name]) -> DataFrame`

Appends the text before the first occurrence of the non-empty literal
`separator`. When absent, the original value is returned. The result is named
`name` (default `"before"`).

```lua
local prefix = df:before("path", "/")
```

### `df:after(column, separator [, name]) -> DataFrame`

Appends the text after the first occurrence of the separator, or the original
value when absent. The result is named `name` (default `"after"`).

```lua
local suffix = df:after("path", "/")
```

### `df:before_last(column, separator [, name]) -> DataFrame`

Appends the text before the last occurrence of the separator, or the original
value when absent. The result is named `name` (default `"before_last"`).

```lua
local prefix = df:before_last("path", "/")
```

### `df:after_last(column, separator [, name]) -> DataFrame`

Appends the text after the last occurrence of the separator, or the original
value when absent. The result is named `name` (default `"after_last"`).

```lua
local suffix = df:after_last("path", "/")
```

### `df:split_count(column, separator [, name]) -> DataFrame`

Appends the number of separator-delimited fields, named `name` (default
`"split_count"`). A value without the separator counts as one field.

```lua
local fields = df:split_count("path", "/")
```

Non-string columns, empty separators, colliding output names, and closed frames
are errors.

### `df:strpos(column, needle [, name]) -> DataFrame`

Appends the 1-based position of the non-empty literal `needle` in a `str`
column, or `0` when absent, named `name` (default `"strpos"`).

```lua
local position = df:strpos("name", "a")
```

### `df:char_at(column, index [, name]) -> DataFrame`

Appends the 1-based character at `index` from a `str` column, named `name`
(default `"char_at"`). `index` must be a positive integer.

```lua
local character = df:char_at("name", 2)
```

### `df:strpos_from_right(column, needle [, name]) -> DataFrame`

Appends the 1-based position of a non-empty literal searched from the right,
or zero when absent.

```lua
local position = df:strpos_from_right("name", "a")
```

### `df:first_char(column [, name]) -> DataFrame`

Appends the first character of each string.

```lua
local character = df:first_char("name")
```

### `df:last_char(column [, name]) -> DataFrame`

Appends the last character of each string.

```lua
local character = df:last_char("name")
```

### `df:char_at_from_end(column, index [, name]) -> DataFrame`

Appends the 1-based character counted from the end; `index` must be a positive
integer.

```lua
local character = df:char_at_from_end("name", 1)
```

### `df:second_char(column [, name]) -> DataFrame`

Appends the second character of each string.

```lua
local character = df:second_char("name")
```

### `df:middle_char(column [, name]) -> DataFrame`

Appends the middle character of each string (left-biased for even lengths).

```lua
local character = df:middle_char("name")
```

### `df:penultimate_char(column [, name]) -> DataFrame`

Appends the penultimate character of each string, or an empty string when
shorter than two characters.

```lua
local character = df:penultimate_char("name")
```

### `df:drop_left(column, count [, name]) -> DataFrame`

Removes the first `count` characters from each string.

```lua
local trimmed = df:drop_left("name", 1)
```

### `df:drop_right(column, count [, name]) -> DataFrame`

Removes the last `count` characters from each string.

```lua
local trimmed = df:drop_right("name", 1)
```

### `df:trimmed_length(column [, name]) -> DataFrame`

Appends the character length after trimming whitespace.

```lua
local length = df:trimmed_length("name")
```

Non-string or unknown source columns, non-`str` dtypes, negative or fractional
counts and indexes, empty separators or needles, empty or colliding output
names, and closed frames are errors.

### `df:abs(column [, name]) -> DataFrame`

Appends the absolute value of a numeric column named `name` (default `"abs"`).
Null values stay null.

```lua
local magnitudes = df:abs("score")
```

### `df:round(column, decimals [, name]) -> DataFrame`

Appends a rounded numeric column named `name` (default `"round"`).
`decimals` must be a non-negative integer. Null values stay null.

```lua
local rounded = df:round("score", 1)
```

### `df:floor(column [, name]) -> DataFrame`

Appends the floor of a numeric column named `name` (default `"floor"`).

```lua
local floored = df:floor("score")
```

### `df:ceil(column [, name]) -> DataFrame`

Appends the ceiling of a numeric column named `name` (default `"ceil"`).

```lua
local ceiled = df:ceil("score")
```

### `df:trunc(column [, name]) -> DataFrame`

Appends the integer part of a numeric column toward zero, named `name` (default
`"trunc"`).

```lua
local truncated = df:trunc("score")
```

### `df:trunc_to(column, decimals [, name]) -> DataFrame`

Truncates a numeric column toward zero at `decimals` places (`0..15`), named
`name` (default `"trunc_to"`).

```lua
local truncated = df:trunc_to("score", 2)
```

### `df:fract(column [, name]) -> DataFrame`

Appends the fractional part `value - trunc(value)`, named `name` (default
`"fract"`). Negative inputs keep a negative fraction.

```lua
local fraction = df:fract("score")
```

### `df:floor_to(column, decimals [, name]) -> DataFrame`

Floors a numeric column at `decimals` places (`0..15`), named `name` (default
`"floor_to"`).

```lua
local floored = df:floor_to("score", 2)
```

### `df:ceil_to(column, decimals [, name]) -> DataFrame`

Ceils a numeric column at `decimals` places (`0..15`), named `name` (default
`"ceil_to"`).

```lua
local ceiled = df:ceil_to("score", 2)
```

### `df:sign(column [, name]) -> DataFrame`

Appends the sign (`-1`, `0`, or `1`) of a numeric column named `name` (default
`"sign"`).

```lua
local signed = df:sign("score")
```

Non-numeric or unknown source columns, negative or fractional decimal counts,
empty or colliding output names, and closed frames are errors.

### `df:standardize(column [, name]) -> DataFrame`

Appends a z-score column named `name` (default `"standardize"`) using the
column mean and sample standard deviation. A constant column follows Polars'
division-by-zero behavior.

```lua
local z = df:standardize("score")
```

### `df:min_max_scale(column [, name]) -> DataFrame`

Appends `(x - min) / (max - min)` for a numeric column, named `name` (default
`"min_max_scale"`). Constant columns follow Polars' division-by-zero behavior.

```lua
local scaled = df:min_max_scale("score")
```

### `df:center(column [, name]) -> DataFrame`

Appends the column centered on its mean, named `name` (default `"center"`).

```lua
local centered = df:center("score")
```

### `df:log1p(column [, name]) -> DataFrame`

Appends `ln(1 + x)` for a numeric column, named `name` (default `"log1p"`).
Values at or below `-1` follow the SQL engine's math behavior.

```lua
local logged = df:log1p("score")
```

### `df:exp(column [, name]) -> DataFrame`

Appends `e^x` for a numeric column, named `name` (default `"exp"`). Large values
may overflow to infinity.

```lua
local exponentiated = df:exp("score")
```

Non-numeric or unknown source columns, empty or colliding output names, and
closed frames are errors.

### `df:sqrt(column [, name]) -> DataFrame`

Appends the square root of a numeric column, named `name` (default `"sqrt"`).
Negative inputs follow the SQL engine's math behavior.

```lua
local root = df:sqrt("score")
```

### `df:cbrt(column [, name]) -> DataFrame`

Appends the cube root of a numeric column, named `name` (default `"cbrt"`).

```lua
local root = df:cbrt("score")
```

### `df:ln(column [, name]) -> DataFrame`

Appends the natural logarithm of a numeric column, named `name` (default
`"ln"`). Values at or below zero follow the SQL engine's math behavior.

```lua
local logged = df:ln("score")
```

### `df:log10(column [, name]) -> DataFrame`

Appends the base-10 logarithm of a numeric column, named `name` (default
`"log10"`). Values at or below zero follow the SQL engine's math behavior.

```lua
local logged = df:log10("score")
```

### `df:log2(column [, name]) -> DataFrame`

Appends the base-2 logarithm of a numeric column, named `name` (default
`"log2"`).

```lua
local logged = df:log2("score")
```

### `df:log(column, base [, name]) -> DataFrame`

Appends the logarithm in a finite `base` greater than zero and not one, named
`name` (default `"log"`).

```lua
local logged = df:log("score", 2)
```

### `df:pow_base(base, column [, name]) -> DataFrame`

Appends the finite scalar `base` raised to each numeric column value, named
`name` (default `"pow_base"`). The base is cast to double to avoid integer
overflow.

```lua
local powered = df:pow_base(2, "score")
```

### `df:root(column, degree [, name]) -> DataFrame`

Appends the `degree`-th root of a numeric column, named `name` (default
`"root"`). `degree` must be an integer greater than one.

```lua
local rooted = df:root("score", 2)
```

### `df:sqrt_or(column, fallback [, name]) -> DataFrame`

Appends a square root, using the finite `fallback` for negative values. The
output is named `name` (default `"sqrt_or"`).

```lua
local rooted = df:sqrt_or("score", 0)
```

### `df:ln_or(column, fallback [, name]) -> DataFrame`

Appends a natural logarithm, using `fallback` for values at or below zero,
named `name` (default `"ln_or"`).

```lua
local logged = df:ln_or("score", 0)
```

### `df:log2_or(column, fallback [, name]) -> DataFrame`

Appends a base-2 logarithm, using `fallback` for values at or below zero,
named `name` (default `"log2_or"`).

```lua
local logged = df:log2_or("score", 0)
```

### `df:log_or(column, base, fallback [, name]) -> DataFrame`

Appends a logarithm in a finite valid `base`, using `fallback` for values at
or below zero, named `name` (default `"log_or"`).

```lua
local logged = df:log_or("score", 2, 0)
```

### `df:root_or(column, degree, fallback [, name]) -> DataFrame`

Appends an nth root. For even degrees, negative values use `fallback`; odd
degrees handle negative values. The output is named `name` (default
`"root_or"`).

```lua
local rooted = df:root_or("score", 2, 0)
```

Non-numeric or unknown columns, invalid bases or degrees, non-finite fallbacks,
empty or colliding output names, and closed frames are errors.

### `df:exp10(column [, name]) -> DataFrame`

Appends ten raised to each numeric column value, named `name` (default
`"exp10"`). The base is double, avoiding integer overflow.

```lua
local powered = df:exp10("score")
```

Non-numeric or unknown columns, invalid bases or degrees, empty or colliding
output names, and closed frames are errors.

### `df:pow(column, exponent [, name]) -> DataFrame`

Appends the numeric column raised to a finite scalar `exponent`, named `name`
(default `"pow"`).

```lua
local squared = df:pow("score", 2)
```

Non-numeric or unknown source columns, non-finite exponents, empty or colliding
output names, and closed frames are errors.

### `df:sin(column [, name]) -> DataFrame`

Appends the sine (radians) of a numeric column, named `name` (default `"sin"`).

```lua
local values = df:sin("angle")
```

### `df:cos(column [, name]) -> DataFrame`

Appends the cosine (radians) of a numeric column, named `name` (default
`"cos"`).

```lua
local values = df:cos("angle")
```

### `df:tan(column [, name]) -> DataFrame`

Appends the tangent (radians) of a numeric column, named `name` (default
`"tan"`).

```lua
local values = df:tan("angle")
```

### `df:asin(column [, name]) -> DataFrame`

Appends the arcsine of a numeric column, named `name` (default `"asin"`).
Inputs outside `[-1, 1]` follow the SQL engine's math behavior.

```lua
local angles = df:asin("unit_value")
```

### `df:acos(column [, name]) -> DataFrame`

Appends the arccosine of a numeric column, named `name` (default `"acos"`).
Inputs outside `[-1, 1]` follow the SQL engine's math behavior.

```lua
local angles = df:acos("unit_value")
```

Non-numeric or unknown source columns, empty or colliding output names, and
closed frames are errors.

### `df:degrees(column [, name]) -> DataFrame`

Converts radians to degrees for a numeric column, named `name` (default
`"degrees"`).

```lua
local angles = df:degrees("radians")
```

### `df:radians(column [, name]) -> DataFrame`

Converts degrees to radians for a numeric column, named `name` (default
`"radians"`).

```lua
local angles = df:radians("degrees")
```

### `df:cot(column [, name]) -> DataFrame`

Appends the cotangent of a numeric column, named `name` (default `"cot"`).
Zeros and poles follow the SQL engine's math behavior.

```lua
local values = df:cot("angle")
```

### `df:sec(column [, name]) -> DataFrame`

Appends the secant of a numeric column, named `name` (default `"sec"`). Poles
follow the SQL engine's math behavior.

```lua
local values = df:sec("angle")
```

### `df:atan2(left, right [, name]) -> DataFrame`

Appends the two-argument arctangent of two numeric columns, named `name`
(default `"atan2"`).

```lua
local angles = df:atan2("y", "x")
```

Non-numeric or unknown columns, empty or colliding output names, and closed
frames are errors.

### `df:asin_or(column, fallback [, name]) -> DataFrame`

Appends an arcsine, using the finite `fallback` outside `[-1, 1]`, named `name`
(default `"asin_or"`).

```lua
local angles = df:asin_or("value", 0)
```

### `df:acos_or(column, fallback [, name]) -> DataFrame`

Appends an arccosine, using `fallback` outside `[-1, 1]`, named `name`
(default `"acos_or"`).

```lua
local angles = df:acos_or("value", 0)
```

### `df:cot_or(column, fallback [, name]) -> DataFrame`

Appends a cotangent, using `fallback` where `TAN(value)` is zero, named `name`
(default `"cot_or"`).

```lua
local values = df:cot_or("angle", 0)
```

### `df:sec_or(column, fallback [, name]) -> DataFrame`

Appends a secant, using `fallback` where `COS(value)` is zero, named `name`
(default `"sec_or"`).

```lua
local values = df:sec_or("angle", 0)
```

### `df:atan2_or(left, right, fallback [, name]) -> DataFrame`

Appends the two-argument arctangent, using `fallback` when both columns are
zero, named `name` (default `"atan2_or"`).

```lua
local angles = df:atan2_or("y", "x", 0)
```

Non-numeric or unknown columns, non-finite fallbacks, empty or colliding output
names, and closed frames are errors.

### `df:negate(column [, name]) -> DataFrame`

Appends the additive inverse of a numeric column, named `name` (default
`"negate"`).

```lua
local inverted = df:negate("score")
```

### `df:square(column [, name]) -> DataFrame`

Appends the square of a numeric column, named `name` (default `"square"`).

```lua
local squared = df:square("score")
```

### `df:cube(column [, name]) -> DataFrame`

Appends the cube of a numeric column, named `name` (default `"cube"`).

```lua
local cubed = df:cube("score")
```

### `df:reciprocal(column [, name]) -> DataFrame`

Appends the reciprocal of a numeric column, named `name` (default
`"reciprocal"`). Zero divisors follow the SQL engine's math behavior.

```lua
local inverted = df:reciprocal("score")
```

### `df:linear(column, factor, offset [, name]) -> DataFrame`

Appends `column * factor + offset`, named `name` (default `"linear"`). Both
parameters must be finite.

```lua
local scaled = df:linear("score", 2, 3)
```

### `df:add(column, value [, name]) -> DataFrame`

Appends a numeric column named `name` (default `"add"`) containing the source
column plus the finite scalar `value`.

```lua
local shifted = df:add("score", 5)
```

### `df:subtract(column, value [, name]) -> DataFrame`

Appends the source column minus a finite scalar, named `name` (default
`"subtract"`).

```lua
local shifted = df:subtract("score", 5)
```

### `df:multiply(column, value [, name]) -> DataFrame`

Appends the source column multiplied by a finite scalar, named `name` (default
`"multiply"`).

```lua
local scaled = df:multiply("score", 3)
```

### `df:divide(column, value [, name]) -> DataFrame`

Appends the source column divided by a finite, non-zero scalar, named `name`
(default `"divide"`). Integer columns may produce float results.

```lua
local halved = df:divide("score", 2)
```

### `df:to_percent(column [, name]) -> DataFrame`

Appends values multiplied by `100`, named `name` (default `"to_percent"`).

```lua
local percent = df:to_percent("ratio")
```

### `df:to_permille(column [, name]) -> DataFrame`

Appends values multiplied by `1000`, named `name` (default `"to_permille"`).

```lua
local permille = df:to_permille("ratio")
```

### `df:to_basis_points(column [, name]) -> DataFrame`

Appends values multiplied by `10000`, named `name` (default
`"to_basis_points"`).

```lua
local points = df:to_basis_points("ratio")
```

### `df:from_percent(column [, name]) -> DataFrame`

Appends values divided by `100`, named `name` (default `"from_percent"`).

```lua
local ratio = df:from_percent("percent")
```

### `df:from_basis_points(column [, name]) -> DataFrame`

Appends values divided by `10000`, named `name` (default
`"from_basis_points"`).

```lua
local ratio = df:from_basis_points("points")
```

### `df:from_permille(column [, name]) -> DataFrame`

Appends values divided by `1000`, named `name` (default `"from_permille"`).

```lua
local ratio = df:from_permille("permille")
```

### `df:fraction_of_total(column [, name]) -> DataFrame`

Appends each value divided by the column total, named `name` (default
`"fraction_of_total"`). A zero total produces null values.

```lua
local share = df:fraction_of_total("score")
```

### `df:percent_of_total(column [, name]) -> DataFrame`

Appends each value as a percentage of the column total, named `name` (default
`"percent_of_total"`).

```lua
local share = df:percent_of_total("score")
```

### `df:permille_of_total(column [, name]) -> DataFrame`

Appends each value as permille of the column total, named `name` (default
`"permille_of_total"`).

```lua
local share = df:permille_of_total("score")
```

### `df:basis_points_of_total(column [, name]) -> DataFrame`

Appends each value as basis points of the column total, named `name` (default
`"basis_points_of_total"`).

```lua
local share = df:basis_points_of_total("score")
```

### `df:cum_fraction(column [, name]) -> DataFrame`

Appends the running fraction of the column total, named `name` (default
`"cum_fraction"`).

```lua
local share = df:cum_fraction("score")
```

### `df:cum_percent(column [, name]) -> DataFrame`

Appends the running percentage of the column total.

```lua
local share = df:cum_percent("score")
```

### `df:cum_permille(column [, name]) -> DataFrame`

Appends the running permille of the column total.

```lua
local share = df:cum_permille("score")
```

### `df:cum_basis_points(column [, name]) -> DataFrame`

Appends the running basis points of the column total.

```lua
local share = df:cum_basis_points("score")
```

### `df:cum_remaining_fraction(column [, name]) -> DataFrame`

Appends the remaining fraction (`1 - cumulative fraction`) after each row.

```lua
local remaining = df:cum_remaining_fraction("score")
```

Non-numeric columns, zero column totals, colliding output names, and closed
frames are errors.

### `df:modulo(column, value [, name]) -> DataFrame`

Appends the source column modulo a finite, non-zero scalar, named `name`
(default `"modulo"`).

```lua
local remainder = df:modulo("score", 4)
```

Non-numeric or unknown source columns, non-finite scalars, zero divisors,
empty or colliding output names, and closed frames are errors.

### `df:add_columns(left, right [, name]) -> DataFrame`

Appends the row-wise sum of two numeric columns, named `name` (default
`"add_columns"`).

```lua
local total = df:add_columns("score", "bonus")
```

### `df:subtract_columns(left, right [, name]) -> DataFrame`

Appends the row-wise difference of two numeric columns, named `name` (default
`"subtract_columns"`).

```lua
local delta = df:subtract_columns("score", "bonus")
```

### `df:multiply_columns(left, right [, name]) -> DataFrame`

Appends the row-wise product of two numeric columns, named `name` (default
`"multiply_columns"`).

```lua
local product = df:multiply_columns("score", "bonus")
```

### `df:divide_columns(left, right [, name]) -> DataFrame`

Appends the row-wise quotient of two numeric columns, named `name` (default
`"divide_columns"`). Per-row zero divisors follow the SQL engine's behavior.

```lua
local ratio = df:divide_columns("score", "bonus")
```

### `df:modulo_columns(left, right [, name]) -> DataFrame`

Appends the row-wise remainder of two numeric columns, named `name` (default
`"modulo_columns"`). Per-row zero divisors follow the SQL engine's behavior.

```lua
local remainder = df:modulo_columns("score", "bonus")
```

Non-numeric or unknown operands, empty or colliding output names, and closed
frames are errors.

### `df:divide_or(column, divisor, fallback [, name]) -> DataFrame`

Divides a numeric column by a finite scalar, returning the finite `fallback`
when `divisor` is zero. The output is named `name` (default `"divide_or"`).

```lua
local ratio = df:divide_or("score", 0, 0)
```

### `df:divide_columns_or(left, right, fallback [, name]) -> DataFrame`

Divides two numeric columns, returning `fallback` for rows where `right` is
zero. The output is named `name` (default `"divide_columns_or"`).

```lua
local ratio = df:divide_columns_or("score", "bonus", 0)
```

### `df:reciprocal_or(column, fallback [, name]) -> DataFrame`

Appends `1 / column`, returning `fallback` where the column is zero, named
`name` (default `"reciprocal_or"`).

```lua
local inverse = df:reciprocal_or("score", 0)
```

### `df:modulo_or(column, divisor, fallback [, name]) -> DataFrame`

Takes the modulo by a finite scalar, returning `fallback` when `divisor` is
zero, named `name` (default `"modulo_or"`).

```lua
local remainder = df:modulo_or("score", 0, 0)
```

### `df:modulo_columns_or(left, right, fallback [, name]) -> DataFrame`

Takes the row-wise modulo of two numeric columns, returning `fallback` where
the right operand is zero, named `name` (default `"modulo_columns_or"`).

```lua
local remainder = df:modulo_columns_or("score", "bonus", 0)
```

Non-numeric or unknown operands, non-finite divisors or fallbacks, empty or
colliding output names, and closed frames are errors.

### `df:sum_columns(columns [, name]) -> DataFrame`

Appends the row-wise sum of a non-empty list of numeric columns, named `name`
(default `"sum_columns"`). A null operand makes the row result null.

```lua
local total = df:sum_columns({ "score", "bonus" })
```

### `df:mean_columns(columns [, name]) -> DataFrame`

Appends the row-wise mean of a non-empty list of numeric columns, named `name`
(default `"mean_columns"`). A null operand makes the row result null.

```lua
local average = df:mean_columns({ "score", "bonus" })
```

### `df:min_columns(columns [, name]) -> DataFrame`

Appends the row-wise minimum of a non-empty list of numeric columns, named
`name` (default `"min_columns"`). Null operands are ignored.

```lua
local lowest = df:min_columns({ "score", "bonus" })
```

### `df:max_columns(columns [, name]) -> DataFrame`

Appends the row-wise maximum of a non-empty list of numeric columns, named
`name` (default `"max_columns"`). Null operands are ignored.

```lua
local highest = df:max_columns({ "score", "bonus" })
```

### `df:count_columns(columns [, name]) -> DataFrame`

Appends the row-wise count of non-null values across a non-empty list of
columns, named `name` (default `"count_columns"`). Columns may have any dtype.

```lua
local present = df:count_columns({ "score", "bonus" })
```

### `df:null_count_columns(columns [, name]) -> DataFrame`

Appends the row-wise count of null values across selected columns of any
dtype.

```lua
local missing = df:null_count_columns({ "score", "bonus" })
```

### `df:any_null_columns(columns [, name]) -> DataFrame`

Appends a Boolean marker true when any selected column is null on the row.

```lua
local marker = df:any_null_columns({ "score", "bonus" })
```

### `df:all_null_columns(columns [, name]) -> DataFrame`

Appends a Boolean marker true when every selected column is null on the row.

```lua
local marker = df:all_null_columns({ "score", "bonus" })
```

### `df:any_non_null_columns(columns [, name]) -> DataFrame`

Appends a Boolean marker true when any selected column is non-null on the row.

```lua
local marker = df:any_non_null_columns({ "score", "bonus" })
```

### `df:all_non_null_columns(columns [, name]) -> DataFrame`

Appends a Boolean marker true when every selected column is non-null on the
row.

```lua
local marker = df:all_non_null_columns({ "score", "bonus" })
```

Empty, non-contiguous, duplicate, unknown, or non-numeric (except for
`count_columns` and horizontal null helpers) column lists, empty or colliding
output names, and closed frames are errors.

### `df:product_columns(columns [, name]) -> DataFrame`

Appends the row-wise product of a non-empty list of numeric columns, named
`name` (default `"product_columns"`). A null operand makes the row result null.

```lua
local product = df:product_columns({ "score", "bonus" })
```

### `df:any_columns(columns [, name]) -> DataFrame`

Appends the row-wise Boolean OR of a non-empty list of `bool` columns, named
`name` (default `"any_columns"`). Null operands follow SQL three-valued logic.

```lua
local any = df:any_columns({ "active", "verified" })
```

### `df:all_columns(columns [, name]) -> DataFrame`

Appends the row-wise Boolean AND of a non-empty list of `bool` columns, named
`name` (default `"all_columns"`). Null operands follow SQL three-valued logic.

```lua
local all = df:all_columns({ "active", "verified" })
```

### `df:count_true_columns(columns [, name]) -> DataFrame`

Appends the row-wise count of true values across a non-empty list of `bool`
columns, named `name` (default `"count_true_columns"`). Null values are not
counted.

```lua
local truths = df:count_true_columns({ "active", "verified" })
```

### `df:none_columns(columns [, name]) -> DataFrame`

Appends the row-wise Boolean NOR (true when no input column is true).

```lua
local none = df:none_columns({ "active", "verified" })
```

### `df:nand_columns(columns [, name]) -> DataFrame`

Appends the row-wise Boolean NAND (true when not all input columns are true).

```lua
local nand = df:nand_columns({ "active", "verified" })
```

### `df:count_false_columns(columns [, name]) -> DataFrame`

Appends the row-wise count of false values across `bool` columns.

```lua
local falses = df:count_false_columns({ "active", "verified" })
```

### `df:count_null_columns(columns [, name]) -> DataFrame`

Appends the row-wise count of null values across `bool` columns.

```lua
local nulls = df:count_null_columns({ "active", "verified" })
```

### `df:count_non_null_columns(columns [, name]) -> DataFrame`

Appends the row-wise count of non-null values across `bool` columns.

```lua
local present = df:count_non_null_columns({ "active", "verified" })
```

### `df:first_non_null_columns(columns [, name]) -> DataFrame`

Appends the first non-null value across a non-empty list of compatible columns,
named `name` (default `"first_non_null_columns"`).

```lua
local first = df:first_non_null_columns({ "score", "bonus" })
```

Empty, non-contiguous, duplicate, unknown, non-numeric, non-Boolean, or
incompatible column lists, empty or colliding output names, and closed frames
are errors.

### `df:equal_columns(left, right [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"equal_columns"`) for
`left = right`. Null comparisons produce false.

```lua
local same = df:equal_columns("score", "bonus")
```

### `df:not_equal_columns(left, right [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"not_equal_columns"`) for
`left <> right`.

```lua
local different = df:not_equal_columns("score", "bonus")
```

### `df:less_columns(left, right [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"less_columns"`) for
`left < right`.

```lua
local lower = df:less_columns("score", "bonus")
```

### `df:less_equal_columns(left, right [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"less_equal_columns"`) for
`left <= right`.

```lua
local lower_or_equal = df:less_equal_columns("score", "bonus")
```

### `df:greater_columns(left, right [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"greater_columns"`) for
`left > right`.

```lua
local greater = df:greater_columns("score", "bonus")
```

Both operands must exist and have compatible comparison types; type mismatches
are reported by Polars. Non-string, empty, or unknown operands, empty or
colliding output names, and closed frames are errors.

### `df:greater_equal_columns(left, right [, name]) -> DataFrame`

Appends a Boolean marker named `name` (default `"greater_equal_columns"`) for
`left >= right`.

```lua
local greater_or_equal = df:greater_equal_columns("score", "bonus")
```

### `df:equal_columns_ignore_case(left, right [, name]) -> DataFrame`

Appends a Boolean marker for case-insensitive equality of two string columns.

```lua
local same = df:equal_columns_ignore_case("name", "team")
```

### `df:not_equal_columns_ignore_case(left, right [, name]) -> DataFrame`

Appends a Boolean marker for case-insensitive inequality of two string columns.

```lua
local different = df:not_equal_columns_ignore_case("name", "team")
```

### `df:less_columns_ignore_case(left, right [, name]) -> DataFrame`

Appends a Boolean marker for `left < right` as strings, ignoring ASCII case.

```lua
local smaller = df:less_columns_ignore_case("name", "team")
```

### `df:less_equal_columns_ignore_case(left, right [, name]) -> DataFrame`

Appends a Boolean marker for `left <= right` as strings, ignoring ASCII case.

```lua
local smaller_or_equal = df:less_equal_columns_ignore_case("name", "team")
```

### `df:greater_columns_ignore_case(left, right [, name]) -> DataFrame`

Appends a Boolean marker for `left > right` as strings, ignoring ASCII case.

```lua
local greater = df:greater_columns_ignore_case("name", "team")
```

### `df:and_columns(left, right [, name]) -> DataFrame`

Appends the row-wise Boolean AND of two `bool` columns, named `name` (default
`"and_columns"`). Null logic results produce false.

```lua
local both = df:and_columns("active", "verified")
```

### `df:or_columns(left, right [, name]) -> DataFrame`

Appends the row-wise Boolean OR of two `bool` columns, named `name` (default
`"or_columns"`). Null logic results produce false.

```lua
local either = df:or_columns("active", "verified")
```

### `df:xor_columns(left, right [, name]) -> DataFrame`

Appends the row-wise Boolean XOR of two `bool` columns, named `name` (default
`"xor_columns"`).

```lua
local exactly_one = df:xor_columns("active", "verified")
```

### `df:not_column(column [, name]) -> DataFrame`

Appends the row-wise Boolean negation of a `bool` column, named `name` (default
`"not_column"`).

```lua
local inactive = df:not_column("active")
```

Logic helpers require `bool` columns; comparison helpers require compatible
operand types. Non-string, empty, or unknown operands, empty or colliding
output names, and closed frames are errors.

### `df:year(column [, name]) -> DataFrame`

Appends the year of a `date` or `datetime` column named `name` (default
`"year"`). Null values stay null.

```lua
local years = df:year("day")
```

### `df:month(column [, name]) -> DataFrame`

Appends the month of a `date` or `datetime` column named `name` (default
`"month"`).

```lua
local months = df:month("day")
```

### `df:day(column [, name]) -> DataFrame`

Appends the day of a `date` or `datetime` column named `name` (default
`"day"`).

```lua
local days = df:day("day")
```

### `df:hour(column [, name]) -> DataFrame`

Appends the hour of a `datetime` column named `name` (default `"hour"`).
Date-only columns are rejected.

```lua
local hours = df:hour("stamp")
```

### `df:minute(column [, name]) -> DataFrame`

Appends the minute of a `datetime` column named `name` (default `"minute"`).
Date-only columns are rejected.

```lua
local minutes = df:minute("stamp")
```

Non-temporal or unknown source columns, clock parts requested from date-only
columns, empty or colliding output names, and closed frames are errors.

### `df:quarter(column [, name]) -> DataFrame`

Appends the quarter (`1`–`4`) of a `date` or `datetime` column named `name`
(default `"quarter"`).

```lua
local quarters = df:quarter("day")
```

### `df:week(column [, name]) -> DataFrame`

Appends the week number of a `date` or `datetime` column named `name` (default
`"week"`). The value follows Polars' `DATE_PART('week', ...)` semantics.

```lua
local weeks = df:week("day")
```

### `df:weekday(column [, name]) -> DataFrame`

Appends the weekday number (`1` = Monday through `7` = Sunday) of a `date` or
`datetime` column named `name` (default `"weekday"`).

```lua
local weekdays = df:weekday("day")
```

### `df:day_of_year(column [, name]) -> DataFrame`

Appends the 1-based day-of-year number of a `date` or `datetime` column named
`name` (default `"day_of_year"`).

```lua
local ordinals = df:day_of_year("day")
```

### `df:second(column [, name]) -> DataFrame`

Appends the second (`0`–`59`) of a `datetime` column named `name` (default
`"second"`). Date-only columns are rejected.

```lua
local seconds = df:second("stamp")
```

### `df:millisecond(column [, name]) -> DataFrame`

Appends the millisecond component of a `datetime` column (including fractional
seconds).

```lua
local values = df:millisecond("stamp")
```

### `df:microsecond(column [, name]) -> DataFrame`

Appends the microsecond component of a `datetime` column.

```lua
local values = df:microsecond("stamp")
```

### `df:nanosecond(column [, name]) -> DataFrame`

Appends the nanosecond component of a `datetime` column.

```lua
local values = df:nanosecond("stamp")
```

### `df:weekday_name(column [, name]) -> DataFrame`

Appends the locale-independent weekday name (`Monday`..`Sunday`) of a date or
datetime column.

```lua
local names = df:weekday_name("day")
```

### `df:month_name(column [, name]) -> DataFrame`

Appends the locale-independent month name (`January`..`December`) of a date or
datetime column.

```lua
local names = df:month_name("day")
```

### `df:weekday_short_name(column [, name]) -> DataFrame`

Appends the abbreviated weekday name (`Mon`..`Sun`).

```lua
local names = df:weekday_short_name("day")
```

### `df:month_short_name(column [, name]) -> DataFrame`

Appends the abbreviated month name (`Jan`..`Dec`).

```lua
local names = df:month_short_name("day")
```

### `df:is_weekend(column [, name]) -> DataFrame`

Appends a Boolean marker true for Saturday or Sunday.

```lua
local marker = df:is_weekend("day")
```

### `df:is_weekday(column [, name]) -> DataFrame`

Appends a Boolean marker true for Monday through Friday.

```lua
local marker = df:is_weekday("day")
```

### `df:is_month_start(column [, name]) -> DataFrame`

Appends a Boolean marker true for the first day of a month.

```lua
local marker = df:is_month_start("day")
```

### `df:is_year_start(column [, name]) -> DataFrame`

Appends a Boolean marker true for January 1st.

```lua
local marker = df:is_year_start("day")
```

### `df:is_quarter_start(column [, name]) -> DataFrame`

Appends a Boolean marker true for the first day of a quarter.

```lua
local marker = df:is_quarter_start("day")
```

### `df:is_week_start(column [, name]) -> DataFrame`

Appends a Boolean marker true for Mondays.

```lua
local marker = df:is_week_start("day")
```

### `df:is_week_end(column [, name]) -> DataFrame`

Appends a Boolean marker true for Sundays.

```lua
local marker = df:is_week_end("day")
```

### `df:is_month_end(column [, name]) -> DataFrame`

Appends a Boolean marker true for the last day of a month.

```lua
local marker = df:is_month_end("day")
```

### `df:is_year_end(column [, name]) -> DataFrame`

Appends a Boolean marker true for December 31st.

```lua
local marker = df:is_year_end("day")
```

### `df:is_quarter_end(column [, name]) -> DataFrame`

Appends a Boolean marker true for the last day of a quarter.

```lua
local marker = df:is_quarter_end("day")
```

### `df:epoch_ms(column [, name]) -> DataFrame`

Appends Unix epoch milliseconds of a date or datetime column.

```lua
local values = df:epoch_ms("stamp")
```

### `df:epoch_us(column [, name]) -> DataFrame`

Appends Unix epoch microseconds of a date or datetime column.

```lua
local values = df:epoch_us("stamp")
```

### `df:epoch_ns(column [, name]) -> DataFrame`

Appends Unix epoch nanoseconds of a date or datetime column.

```lua
local values = df:epoch_ns("stamp")
```

Non-temporal or unknown source columns, second/subsecond extraction from
date-only columns, empty or colliding output names, and closed frames are
errors.

### `df:epoch(column [, name]) -> DataFrame`

Appends Unix epoch seconds for a `date` or `datetime` column, named `name`
(default `"epoch"`).

```lua
local epochs = df:epoch("stamp")
```

### `df:to_date(column [, name]) -> DataFrame`

Appends the `date` form of a `date` or `datetime` column, named `name`
(default `"to_date"`).

```lua
local dates = df:to_date("stamp")
```

### `df:to_datetime(column [, name]) -> DataFrame`

Appends the `datetime` form of a `date` or `datetime` column, named `name`
(default `"to_datetime"`).

```lua
local datetimes = df:to_datetime("day")
```

### `df:to_int(column [, name]) -> DataFrame`

Appends a signed 64-bit integer cast of a column, named `name` (default
`"to_int"`).

```lua
local integers = df:to_int("score")
```

### `df:to_float(column [, name]) -> DataFrame`

Appends a 64-bit floating-point cast of a column, named `name` (default
`"to_float"`).

```lua
local numbers = df:to_float("score")
```

### `df:to_boolean(column [, name]) -> DataFrame`

Appends a Boolean cast of a column, named `name` (default `"to_boolean"`).

```lua
local flags = df:to_boolean("score")
```

### `df:to_string(column [, name]) -> DataFrame`

Appends a string cast of a column, named `name` (default `"to_string"`).

```lua
local texts = df:to_string("score")
```

### `df:to_uint(column [, name]) -> DataFrame`

Appends an unsigned 64-bit integer cast of a column, named `name` (default
`"to_uint"`).

```lua
local unsigned = df:to_uint("score")
```

### `df:to_int8(column [, name]) -> DataFrame`

Appends a signed 8-bit integer cast of a column.

```lua
local values = df:to_int8("score")
```

### `df:to_int16(column [, name]) -> DataFrame`

Appends a signed 16-bit integer cast of a column.

```lua
local values = df:to_int16("score")
```

### `df:to_int32(column [, name]) -> DataFrame`

Appends a signed 32-bit integer cast of a column.

```lua
local values = df:to_int32("score")
```

### `df:to_float32(column [, name]) -> DataFrame`

Appends a 32-bit floating-point cast of a column.

```lua
local values = df:to_float32("score")
```

### `df:to_uint32(column [, name]) -> DataFrame`

Appends an unsigned 32-bit integer cast of a column.

```lua
local values = df:to_uint32("score")
```

### `df:to_i8(column [, name]) -> DataFrame`

Appends an 8-bit integer cast of a column.

```lua
local values = df:to_i8("score")
```

### `df:to_i16(column [, name]) -> DataFrame`

Appends a 16-bit integer cast of a column.

```lua
local values = df:to_i16("score")
```

### `df:to_f32(column [, name]) -> DataFrame`

Appends a 32-bit floating-point cast of a column.

```lua
local values = df:to_f32("score")
```

### `df:to_u32(column [, name]) -> DataFrame`

Appends an unsigned 32-bit integer cast of a column.

```lua
local values = df:to_u32("score")
```

### `df:to_u64(column [, name]) -> DataFrame`

Appends an unsigned 64-bit integer cast of a column.

```lua
local values = df:to_u64("score")
```

### `df:strftime(column, format [, name]) -> DataFrame`

Appends a formatted string for a `date` or `datetime` column, named `name`
(default `"strftime"`). `format` must be a non-empty string and follows
Polars' `STRFTIME` directives.

```lua
local labels = df:strftime("stamp", "%Y-%m-%d %H:%M")
```

### `df:strptime(column, format [, name]) -> DataFrame`

Parses a `str` column with a non-empty `format` and appends a `datetime` column
named `name` (default `"strptime"`).

```lua
local parsed = df:strptime("date_text", "%Y-%m-%d")
```

Non-temporal or unknown columns, `strptime` on non-string columns, empty or
non-string formats, invalid format/data combinations reported by Polars, empty
or colliding output names, and closed frames are errors.

### `df:format_date(column [, name]) -> DataFrame`

Formats a `date` or `datetime` column as `YYYY-MM-DD`, named `name` (default
`"format_date"`).

```lua
local dates = df:format_date("day")
```

### `df:format_time(column [, name]) -> DataFrame`

Formats a `datetime` column as `HH:MM:SS`, named `name` (default
`"format_time"`). A date-only column is an error.

```lua
local times = df:format_time("stamp")
```

### `df:format_datetime(column [, name]) -> DataFrame`

Formats a `datetime` column as `YYYY-MM-DD HH:MM:SS`, named `name` (default
`"format_datetime"`). A date-only column is an error.

```lua
local stamps = df:format_datetime("stamp")
```

### `df:format_iso_week(column [, name]) -> DataFrame`

Formats a `date` or `datetime` column as ISO week `YYYY-Www`, named `name`
(default `"format_iso_week"`).

```lua
local weeks = df:format_iso_week("day")
```

### `df:format_compact(column [, name]) -> DataFrame`

Formats a `date` or `datetime` column as compact `YYYYMMDD`, named `name`
(default `"format_compact"`).

```lua
local compact = df:format_compact("day")
```

Non-temporal or unknown columns, date-only inputs for time formats, colliding
output names, and closed frames are errors.

### `df:parse_date(column [, name]) -> DataFrame`

Parses `YYYY-MM-DD` text into a `datetime` column, named `name` (default
`"parse_date"`).

```lua
local parsed = df:parse_date("date_text")
```

### `df:parse_datetime(column [, name]) -> DataFrame`

Parses `YYYY-MM-DD HH:MM:SS` text into a `datetime` column, named `name`
(default `"parse_datetime"`).

```lua
local parsed = df:parse_datetime("stamp_text")
```

### `df:parse_iso_datetime(column [, name]) -> DataFrame`

Parses `YYYY-MM-DDTHH:MM:SS` text into a `datetime` column, named `name`
(default `"parse_iso_datetime"`).

```lua
local parsed = df:parse_iso_datetime("stamp_text")
```

### `df:parse_compact_date(column [, name]) -> DataFrame`

Parses compact `YYYYMMDD` text into a `datetime` column, named `name`
(default `"parse_compact_date"`).

```lua
local parsed = df:parse_compact_date("date_text")
```

### `df:parse_us_date(column [, name]) -> DataFrame`

Parses `MM/DD/YYYY` text into a `datetime` column, named `name` (default
`"parse_us_date"`).

```lua
local parsed = df:parse_us_date("date_text")
```

Non-string or unknown columns, invalid format/data combinations reported by
Polars, colliding output names, and closed frames are errors.

### `df:to_i32(column [, name]) -> DataFrame`

Appends a 32-bit integer cast of a column, named `name` (default `"to_i32"`).

```lua
local numbers = df:to_i32("score")
```

### `df:to_i64(column [, name]) -> DataFrame`

Appends a 64-bit integer cast of a column, named `name` (default `"to_i64"`).

```lua
local numbers = df:to_i64("score")
```

### `df:to_f64(column [, name]) -> DataFrame`

Appends a 64-bit float cast of a column, named `name` (default `"to_f64"`).

```lua
local numbers = df:to_f64("score")
```

### `df:to_str(column [, name]) -> DataFrame`

Appends a string cast of a column, named `name` (default `"to_str"`).

```lua
local labels = df:to_str("score")
```

### `df:to_bool(column [, name]) -> DataFrame`

Appends a Boolean cast of a column, named `name` (default `"to_bool"`).

```lua
local flags = df:to_bool("active")
```

Casts are strict: unsupported or invalid conversions are reported by Polars.
Non-string or unknown columns, empty or colliding output names, and closed
frames are errors.

### `df:drop(...) -> DataFrame`

Returns a new frame without the named columns. Accepts one or more column-name
strings as varargs.

```lua
df:drop("unused", "debug")
```

Dropping every column is an error. The remaining columns keep their frame
order.

### `df:rename(mapping) -> DataFrame`

Renames columns whose names appear as keys in `mapping`; other columns are
kept. Values are the new column names. Column order is preserved.

```lua
df:rename({ score = "points" })
```

### `df:prefix_columns(prefix) -> DataFrame`

Prefixes every column name with a non-empty string.

```lua
local prefixed = df:prefix_columns("x_")
```

### `df:suffix_columns(suffix) -> DataFrame`

Suffixes every column name with a non-empty string.

```lua
local suffixed = df:suffix_columns("_x")
```

### `df:strip_column_prefix(prefix) -> DataFrame`

Removes a non-empty literal prefix from matching column names.

```lua
local restored = df:strip_column_prefix("x_")
```

### `df:strip_column_suffix(suffix) -> DataFrame`

Removes a non-empty literal suffix from matching column names.

```lua
local restored = df:strip_column_suffix("_x")
```

### `df:replace_column_names(old, new) -> DataFrame`

Replaces literal occurrences of `old` with `new` in every column name.

```lua
local replaced = df:replace_column_names("a", "A")
```

Empty arguments, empty transformed names, duplicate resulting names, and closed
frames are errors.

### `df:has_column(column) -> boolean`

Reports whether a non-empty column name exists.

```lua
local present = df:has_column("score")
```

### `df:column_index(column) -> integer`

Returns the 1-based position of a non-empty column name.

```lua
local position = df:column_index("score")
```

### `df:rename_column(old, new) -> DataFrame`

Renames exactly one column. Renaming to the same name returns an unchanged
frame.

```lua
local renamed = df:rename_column("score", "points")
```

### `df:move_column_to_front(column) -> DataFrame`

Moves a column to the first position, preserving the other columns' order.

```lua
local moved = df:move_column_to_front("active")
```

### `df:move_column_to_back(column) -> DataFrame`

Moves a column to the last position, preserving the other columns' order.

```lua
local moved = df:move_column_to_back("name")
```

### `df:move_column_before(column, before) -> DataFrame`

Moves `column` immediately before `before`.

```lua
local moved = df:move_column_before("active", "team")
```

### `df:move_column_after(column, after) -> DataFrame`

Moves `column` immediately after `after`.

```lua
local moved = df:move_column_after("name", "score")
```

### `df:swap_columns(left, right) -> DataFrame`

Swaps two columns while preserving every other position.

```lua
local swapped = df:swap_columns("name", "score")
```

### `df:keep_columns(columns) -> DataFrame`

Keeps a non-empty, duplicate-free list of existing columns in the listed order.

```lua
local kept = df:keep_columns({ "score", "name" })
```

### `df:reorder_columns(columns) -> DataFrame`

Reorders every column using an exact, duplicate-free permutation.

```lua
local ordered = df:reorder_columns({ "active", "score", "team", "name" })
```

Empty or unknown names, duplicate entries, incomplete permutations, rename
collisions, and closed frames are errors.

### `df:with_columns(...) -> DataFrame`

Appends trusted SQL expressions as new columns, keeping the existing columns
in their original order.

```lua
df:with_columns('"score" * 2 AS double_score')
```

### `df:join(other, options) -> DataFrame`

Eagerly joins `df` (the left frame) with `other` (the right frame). Both frames
stay open; the result is a new frame.

```lua
local joined = left:join(right, {
  on = { "region", "id" },  -- same keys on both sides
  how = "left",
})
```

`options` fields:

- `on`: a column name or list of names. Uses the same keys on both frames.
- `left_on`, `right_on`: column names or lists for each side. Use these instead
  of `on` when the key names differ.
- `how`: `"inner"` (default), `"left"`, `"full"`/`"outer"`, `"semi"`, `"anti"`,
  or `"cross"`.
- `nulls_equal`: optional boolean (default `false`). When false, null keys do
  not match; when true, null keys match null keys.

Join semantics:

- `inner` keeps rows whose keys match on both sides.
- `left` keeps every left row, with null right columns when no key matches.
- `full` and `outer` are aliases; they keep every row from both sides.
- `semi` keeps left rows that have a match and returns only left columns.
- `anti` keeps left rows without a match and returns only left columns.
- `cross` is a Cartesian product and does not accept `on`, `left_on`, or
  `right_on`.

Key lists must be non-empty, have the same length on both sides, contain no
duplicate names, and name columns that exist in the corresponding frame. The
result coalesces the join keys into one set of columns. Duplicate non-key column
names are suffixed by Polars (`_right`).

The error path covers missing keys, duplicate keys, mismatched key counts,
keys passed to a cross join, invalid join types, invalid options, and closed
handles.

### `df:concat(other) -> DataFrame`

Appends `other`'s rows below the receiver's rows. Both frames stay open, and
Polars validates the schema compatibility. The result is a new frame.

```lua
local all_rows = first:concat(second)
```

A non-DataFrame argument, incompatible schemas, and closed handles are errors.

### `df:hstack(other) -> DataFrame`

Appends `other`'s columns beside the receiver's columns. Both frames must have
the same height and both stay open. The result is a new frame.

```lua
local wider = left:hstack(right)
```

A non-DataFrame argument, a height mismatch, duplicate resulting column names,
and closed handles are errors.

### `df:write_csv(path [, options]) -> DataFrame`

Writes the frame as CSV and returns `df` for chaining. The file is created or
truncated. With no options it writes a comma-separated file with a header row
and empty fields for nulls, as before.

`options` is an optional table:

- `delimiter`: a one-byte field separator, default `","`. Quote, newline,
  carriage return, and NUL bytes are rejected.
- `header`: a boolean, default `true`. Set it to `false` to omit the header row.
- `null_value`: the literal placeholder written for null fields, default the
  empty string. Polars writes it without quoting, so a value containing the
  delimiter, `"`, NUL, newline, or carriage return is rejected.
- `line_terminator`: `"\n"` (default) or `"\r\n"`; the terminator is written
  after the header and every record. Other values are errors, keeping the
  output readable by the reader and by RFC 4180 consumers.
- `quote_style`: `"necessary"` (default; quote only fields that need it),
  `"always"` (quote every field), `"non_numeric"` (quote string fields even when
  quoting is not strictly needed; `"non-numeric"` is an alias), or `"never"`
  (never quote). Values are matched case-insensitively. `"never"` can produce
  invalid CSV when a field contains the delimiter, a quote, or a line break,
  matching Polars; use it only for controlled output.
- `float_precision`: a non-negative integer number of digits after the decimal
  point for float columns. `0` writes whole-number-rounded floats, `2` writes
  values such as `2.50`, and omitting the option keeps Polars' shortest
  round-trippable representation. It composes with every other writer option.
- `include_bom`: a boolean, default `false`. `true` prepends a UTF-8 byte-order
  mark (`"\239\187\191"`) before the header or first record, which helps some
  spreadsheet tools detect UTF-8. The reader accepts the BOM and keeps the
  header name clean. It composes with every other writer option.
- `decimal_comma`: a boolean, default `false`. `true` serializes float fields
  with a comma decimal separator, intended with a semicolon or tab `delimiter`.
  It changes only how floats are formatted; the field delimiter is still
  controlled by `delimiter`, and integers, strings, and nulls are unaffected.
  Read the result back with `read_csv(..., { delimiter = ";", decimal_comma =
  true })`.

```lua
df:write_csv("out.csv")
df:write_csv("out.tsv", {
  delimiter = "\t",
  header = false,
  null_value = "NA",
})
df:write_csv("crlf.csv", { line_terminator = "\r\n" })
df:write_csv("quoted.csv", { quote_style = "always" })
df:write_csv("rounded.csv", { float_precision = 2 })
df:write_csv("utf8.csv", { include_bom = true })
df:write_csv("european.csv", { delimiter = ";", decimal_comma = true })
```

Unknown option keys and invalid types are errors, as are negative, fractional,
non-numeric, or above-`2^53 - 1` float precision values, non-boolean
`include_bom`/`decimal_comma`, closed frames, non-string or empty paths, and
write failures.

### `df:to_csv([options]) -> string`

Returns the frame as CSV text. `options` is the same table accepted by
`write_csv`, including delimiter, header, null placeholder, line terminator,
quote style, float precision, BOM, and decimal-comma controls. With no options
the text is byte-identical to `write_csv`'s default comma/header/empty-null
output.

```lua
local text = df:to_csv()
local headerless = df:to_csv({ delimiter = ";", header = false })
```

Unknown option keys, invalid option values, and closed frames are errors.

### `df:write_json(path [, options]) -> DataFrame`

Writes the frame as JSON and returns `df` for chaining. The file is created or
truncated. With no options it writes one JSON array of row objects, matching
`to_json()` and `read_json`'s default.

`options` is an optional table:

- `format`: `"array"` (default; aliases `"json"`) or `"lines"` (aliases
  `"ndjson"`, `"jsonl"`, `"json-lines"`, and `"jsonlines"`), matched
  case-insensitively. JSON Lines writes one object per line and is not valid
  JSON as a whole, so read it back with `format = "lines"`. Other values are
  errors.
- `pretty`: a boolean, default `false`. `true` writes a pretty-printed JSON
  array with the same values as the compact form. Pretty output is not
  available for `format = "lines"` because indentation would break the
  one-object-per-line contract.

```lua
df:write_json("rows.json")
df:write_json("pretty.json", { pretty = true })
df:write_json("rows.jsonl", { format = "lines" })
```

Unknown option keys and invalid types are errors, as are `pretty` with JSON
Lines, closed frames, non-string or empty paths, and write failures.

### `df:write_parquet(path [, options]) -> DataFrame`

Writes the frame as Parquet and returns `df` for chaining. The file is created
or truncated. With no options it writes Zstd-compressed pages with Polars'
default statistics and chunk sizes.

`options` is an optional table:

- `compression`: `"zstd"` (default), `"snappy"`, `"gzip"`, `"brotli"`,
  `"lz4"` (alias `"lz4-raw"`), or `"uncompressed"` (alias `"none"`), matched
  case-insensitively.
- `compression_level`: a non-negative integer selecting the codec level.
  Zstd accepts `1..=22`, gzip `0..=9`, and brotli `0..=11`; omitting it keeps
  the codec default. Snappy, lz4, and uncompressed reject an explicit level.
- `statistics`: a boolean, default `true`. `false` skips the column statistics
  (min/max/null count) that predicate pushdown readers can use.
- `row_group_size`: a positive integer row count per row group. Omitted uses
  Polars' default 262144-row chunks; `1` writes one row per group.
- `data_page_size`: a positive integer maximum data-page size in bytes.
  Omitted uses Polars' default 1 MiB pages.
- `metadata`: a non-empty table of non-empty string keys to string values,
  written as file-level Parquet key/value metadata.
- `parallel`: a boolean, default `true`. `false` disables parallel column
  serialization.

```lua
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
```

Unknown option keys and invalid types are errors, as are unsupported codec
names, malformed or empty metadata tables, non-boolean `parallel`, a
non-positive or fractional chunk size, closed frames, non-string or empty
paths, and write failures.

### `df:to_json([options]) -> string`

Row-oriented JSON. With no options it returns a JSON array with one object per
row. `options` may set `format` to `"array"` (default; alias `"json"`) or
`"lines"` (aliases `"ndjson"`, `"jsonl"`, `"json-lines"`, and `"jsonlines"`),
matched case-insensitively. `pretty = true` returns an indented array; it
composes with the array format only. JSON Lines returns one object per line and
is not valid JSON as a whole; read it back with
`read_json(..., { format = "lines" })`. Non-JSON types are formatted by Polars'
Arrow JSON writer.

```lua
local array = df:to_json()
local pretty = df:to_json({ pretty = true })
local lines = df:to_json({ format = "lines" })
```

Unknown option keys, non-string or unsupported formats, non-boolean `pretty`,
`pretty` with JSON Lines, and closed frames are errors.

### `df:to_table() -> table`

Decodes `to_json()` into an array of row tables. JSON `null` becomes
`polars.null`. Large integers may lose precision as Lua doubles.

### `df:close()`

Frees the Rust handle. Idempotent. Also called by `__gc`.

## C ABI

The exported functions are:

```c
const char *pl_version(void);
PlFrame *pl_dataframe_read_csv(const char *path, char **err);
PlFrame *pl_dataframe_read_csv_options(
    const char *path, const char *delimiter, int32_t has_header, char **err);
PlFrame *pl_dataframe_read_csv_ex(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment, char **err);
PlFrame *pl_dataframe_read_csv_projected(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count, char **err);
PlFrame *pl_dataframe_read_csv_typed(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count, char **err);
PlFrame *pl_dataframe_read_csv_null_values(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count, char **err);
PlFrame *pl_dataframe_read_csv_row_window(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count,
    uint64_t skip_rows, int64_t n_rows, char **err);
PlFrame *pl_dataframe_read_csv_encoded(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count,
    uint64_t skip_rows, int64_t n_rows, const char *encoding, char **err);
PlFrame *pl_dataframe_read_csv_renamed(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count,
    uint64_t skip_rows, int64_t n_rows,
    const char *const *rename_columns, uint64_t rename_column_count,
    const char *encoding, char **err);
PlFrame *pl_dataframe_read_csv_named_nulls(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_columns, const char *const *null_values,
    uint64_t null_value_count,
    uint64_t skip_rows, int64_t n_rows,
    const char *const *rename_columns, uint64_t rename_column_count,
    const char *encoding, char **err);
PlFrame *pl_dataframe_read_csv_parsed(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count,
    const char *const *null_columns, const char *const *named_null_values,
    uint64_t named_null_value_count,
    uint64_t skip_rows, int64_t n_rows,
    const char *const *rename_columns, uint64_t rename_column_count,
    const char *encoding, int32_t try_parse_dates, char **err);
PlFrame *pl_dataframe_read_csv_lenient(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count,
    const char *const *null_columns, const char *const *named_null_values,
    uint64_t named_null_value_count,
    uint64_t skip_rows, int64_t n_rows,
    const char *const *rename_columns, uint64_t rename_column_count,
    const char *encoding, int32_t try_parse_dates,
    int32_t truncate_ragged_lines, int32_t ignore_errors, char **err);
PlFrame *pl_dataframe_read_csv_extended(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count,
    const char *const *null_columns, const char *const *named_null_values,
    uint64_t named_null_value_count,
    uint64_t skip_rows, uint64_t skip_rows_after_header, int64_t n_rows,
    const char *const *rename_columns, uint64_t rename_column_count,
    const char *encoding, int32_t try_parse_dates,
    int32_t decimal_comma, int32_t truncate_ragged_lines,
    int32_t ignore_errors, char **err);
PlFrame *pl_dataframe_read_csv_empty_policy(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count,
    const char *const *null_columns, const char *const *named_null_values,
    uint64_t named_null_value_count,
    uint64_t skip_rows, uint64_t skip_rows_after_header, int64_t n_rows,
    const char *const *rename_columns, uint64_t rename_column_count,
    const char *encoding, int32_t try_parse_dates,
    int32_t decimal_comma, int32_t truncate_ragged_lines,
    int32_t ignore_errors, int32_t raise_if_empty, char **err);
PlFrame *pl_dataframe_read_csv_inferred(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count,
    const char *const *null_columns, const char *const *named_null_values,
    uint64_t named_null_value_count,
    uint64_t skip_rows, uint64_t skip_rows_after_header, int64_t n_rows,
    const char *const *rename_columns, uint64_t rename_column_count,
    const char *encoding, int32_t try_parse_dates,
    int32_t decimal_comma, int32_t truncate_ragged_lines,
    int32_t ignore_errors, int32_t raise_if_empty,
    int64_t infer_schema_length, char **err);
PlFrame *pl_dataframe_read_csv_low_memory(
    const char *path, const char *delimiter, int32_t has_header,
    const char *quote, const char *comment,
    const char *const *columns, uint64_t column_count,
    const char *const *dtypes, uint64_t dtype_count,
    const char *const *null_values, uint64_t null_value_count,
    const char *const *null_columns, const char *const *named_null_values,
    uint64_t named_null_value_count,
    uint64_t skip_rows, uint64_t skip_rows_after_header, int64_t n_rows,
    const char *const *rename_columns, uint64_t rename_column_count,
    const char *encoding, int32_t try_parse_dates,
    int32_t decimal_comma, int32_t truncate_ragged_lines,
    int32_t ignore_errors, int32_t raise_if_empty,
    int64_t infer_schema_length, int32_t low_memory, char **err);
PlFrame *pl_dataframe_read_parquet(const char *path, char **err);
PlFrame *pl_dataframe_read_parquet_options(
    const char *path, const char *const *columns, uint64_t column_count,
    uint64_t skip_rows, int64_t n_rows, char **err);
PlFrame *pl_dataframe_read_parquet_low_memory(
    const char *path, const char *const *columns, uint64_t column_count,
    uint64_t skip_rows, int64_t n_rows, int32_t low_memory, char **err);
PlFrame *pl_dataframe_read_parquet_full(
    const char *path, const char *const *columns, uint64_t column_count,
    uint64_t skip_rows, int64_t n_rows, int32_t low_memory, int32_t rechunk,
    char **err);
char *pl_parquet_metadata_json(const char *path, char **err);
PlFrame *pl_dataframe_read_json(
    const char *path, int32_t json_lines,
    const char *const *columns, uint64_t column_count, char **err);
PlFrame *pl_dataframe_read_json_inferred(
    const char *path, int32_t json_lines,
    const char *const *columns, uint64_t column_count,
    int64_t infer_schema_length, char **err);
PlFrame *pl_dataframe_read_json_full(
    const char *path, int32_t json_lines,
    const char *const *columns, uint64_t column_count,
    int64_t infer_schema_length, int32_t ignore_errors, char **err);
void pl_dataframe_free(PlFrame *frame);
int pl_dataframe_shape(PlFrame *frame, uint64_t *rows, uint64_t *cols);
int pl_dataframe_estimated_size(
    PlFrame *frame, uint64_t *bytes, char **err);
int pl_dataframe_max_chunks(
    PlFrame *frame, uint64_t *out, char **err);
int pl_dataframe_is_sorted(
    PlFrame *frame, const char *const *columns, uint64_t column_count,
    const int32_t *descending, uint64_t descending_count,
    int32_t nulls_last, int32_t *out, char **err);
char *pl_dataframe_schema_json(PlFrame *frame, char **err);
char *pl_dataframe_columns_json(PlFrame *frame, char **err);
PlFrame *pl_dataframe_head(PlFrame *frame, int64_t n, char **err);
PlFrame *pl_dataframe_tail(PlFrame *frame, int64_t n, char **err);
PlFrame *pl_dataframe_slice(
    PlFrame *frame, int64_t offset, uint64_t length, char **err);
PlFrame *pl_dataframe_with_row_index(
    PlFrame *frame, const char *name, uint64_t offset, char **err);
PlFrame *pl_dataframe_reverse(PlFrame *frame, char **err);
PlFrame *pl_dataframe_rechunk(PlFrame *frame, char **err);
PlFrame *pl_dataframe_shrink_to_fit(PlFrame *frame, char **err);
PlFrame *pl_dataframe_unnest(
    PlFrame *frame, const char *const *columns, uint64_t column_count,
    const char *separator, char **err);
PlFrame *pl_dataframe_transpose(
    PlFrame *frame, const char *keep_names_as, char **err);
PlFrame *pl_dataframe_shift(
    PlFrame *frame, int64_t periods, const char *const *columns,
    uint64_t column_count, char **err);
PlFrame *pl_dataframe_clip(
    PlFrame *frame, double minimum, double maximum, const char *const *columns,
    uint64_t column_count, char **err);
PlFrame *pl_dataframe_diff(
    PlFrame *frame, int64_t periods, const char *const *columns,
    uint64_t column_count, char **err);
PlFrame *pl_dataframe_cumulative(
    PlFrame *frame, const char *operation, const char *const *columns,
    uint64_t column_count, char **err);
PlFrame *pl_dataframe_gather_every(
    PlFrame *frame, uint64_t n, uint64_t offset, char **err);
PlFrame *pl_dataframe_null_mask(
    PlFrame *frame, const char *name, char **err);
PlFrame *pl_dataframe_take(
    PlFrame *frame, const int64_t *indices, uint64_t count, char **err);
PlFrame *pl_dataframe_cast(
    PlFrame *frame, const char *const *pairs, uint64_t pair_count, char **err);
PlFrame *pl_dataframe_fill_nan(
    PlFrame *frame, double value, const char *const *columns,
    uint64_t column_count, char **err);
PlFrame *pl_dataframe_drop_nans(
    PlFrame *frame, const char *const *columns, uint64_t column_count,
    char **err);
PlFrame *pl_dataframe_fill_null_forward(
    PlFrame *frame, const char *const *columns, uint64_t column_count,
    char **err);
PlFrame *pl_dataframe_fill_null_backward(
    PlFrame *frame, const char *const *columns, uint64_t column_count,
    char **err);
PlFrame *pl_dataframe_is_duplicated(
    PlFrame *frame, const char *name, char **err);
PlFrame *pl_dataframe_is_unique(
    PlFrame *frame, const char *name, char **err);
PlFrame *pl_dataframe_unique(
    PlFrame *frame, const char *const *columns, uint64_t column_count,
    const char *keep, int32_t maintain_order, char **err);
PlFrame *pl_dataframe_explode(
    PlFrame *frame, const char *const *columns, uint64_t column_count,
    int32_t keep_nulls, int32_t empty_as_null, char **err);
PlFrame *pl_dataframe_join(
    PlFrame *left, PlFrame *right, const char *how,
    const char *const *left_on, uint64_t left_count,
    const char *const *right_on, uint64_t right_count,
    int32_t nulls_equal, char **err);
PlFrame *pl_dataframe_vstack(
    PlFrame *left, PlFrame *right, char **err);
PlFrame *pl_dataframe_hstack(
    PlFrame *left, PlFrame *right, char **err);
PlFrame *pl_dataframe_sql(PlFrame *frame, const char *query, char **err);
int pl_dataframe_write_csv(PlFrame *frame, const char *path, char **err);
int pl_dataframe_write_csv_options(
    PlFrame *frame, const char *path, const char *delimiter,
    int32_t has_header, const char *null_value, char **err);
int pl_dataframe_write_csv_full(
    PlFrame *frame, const char *path, const char *delimiter,
    int32_t has_header, const char *null_value,
    const char *line_terminator, char **err);
int pl_dataframe_write_csv_configured(
    PlFrame *frame, const char *path, const char *delimiter,
    int32_t has_header, const char *null_value,
    const char *line_terminator, const char *quote_style, char **err);
int pl_dataframe_write_csv_precise(
    PlFrame *frame, const char *path, const char *delimiter,
    int32_t has_header, const char *null_value,
    const char *line_terminator, const char *quote_style,
    int64_t float_precision, char **err);
int pl_dataframe_write_csv_complete(
    PlFrame *frame, const char *path, const char *delimiter,
    int32_t has_header, const char *null_value,
    const char *line_terminator, const char *quote_style,
    int64_t float_precision, int32_t include_bom, int32_t decimal_comma,
    char **err);
char *pl_dataframe_to_csv(
    PlFrame *frame, const char *delimiter, int32_t has_header,
    const char *null_value, const char *line_terminator,
    const char *quote_style, int64_t float_precision, int32_t include_bom,
    int32_t decimal_comma, char **err);
int pl_dataframe_write_parquet(PlFrame *frame, const char *path, char **err);
int pl_dataframe_write_parquet_options(
    PlFrame *frame, const char *path, const char *compression,
    int32_t statistics, uint64_t row_group_size, uint64_t data_page_size,
    char **err);
int pl_dataframe_write_parquet_leveled(
    PlFrame *frame, const char *path, const char *compression,
    int32_t statistics, uint64_t row_group_size, uint64_t data_page_size,
    int64_t compression_level, char **err);
int pl_dataframe_write_parquet_metadata(
    PlFrame *frame, const char *path, const char *compression,
    int32_t statistics, uint64_t row_group_size, uint64_t data_page_size,
    int64_t compression_level, const char *const *metadata_keys,
    const char *const *metadata_values, uint64_t metadata_count,
    int32_t parallel, char **err);
int pl_dataframe_write_json(
    PlFrame *frame, const char *path, int32_t json_lines, char **err);
int pl_dataframe_write_json_pretty(
    PlFrame *frame, const char *path, int32_t json_lines, char **err);
char *pl_dataframe_to_json(PlFrame *frame, char **err);
char *pl_dataframe_to_json_format(
    PlFrame *frame, int32_t json_lines, char **err);
char *pl_dataframe_to_json_pretty(PlFrame *frame, char **err);
void pl_string_free(char *value);
```

`pl_dataframe_read_csv_lenient` is additive and carries every option from
`pl_dataframe_read_csv_parsed` plus two non-zero flags. `truncate_ragged_lines`
truncates rows wider than the header, and `ignore_errors` turns values that
cannot be parsed into nulls while keeping the rest of the rows. Both flags are
zero by default in every earlier reader entry point.

`pl_dataframe_read_csv_extended` is additive and carries every option from
`pl_dataframe_read_csv_lenient` plus `uint64_t skip_rows_after_header` and
`int32_t decimal_comma`. The post-header count drops data rows after the header
before `n_rows` applies; a non-zero `decimal_comma` parses a comma as the
decimal separator while the one-byte delimiter keeps its earlier rules. Both
default to zero in every earlier reader entry point.

`pl_dataframe_read_csv_empty_policy` is additive and carries every argument from
`pl_dataframe_read_csv_extended` plus `int32_t raise_if_empty`. A non-zero value
keeps Polars' default where an empty file with no header is an error; zero
returns an empty frame instead. The argument affects only the empty-file check,
so malformed content still fails. Earlier reader entry points keep
`raise_if_empty` enabled.

`pl_dataframe_read_csv_inferred` is additive and carries every argument from
`pl_dataframe_read_csv_empty_policy` plus `int64_t infer_schema_length`.
`-1` keeps Polars' default 100-row inference window, `0` infers every column as
`str`, and a non-negative value sets the row count used for inference. The
argument is a `usize` after conversion, so an out-of-range value is an error.
Explicit `dtypes` overrides still take precedence.

`pl_dataframe_read_csv_low_memory` is additive and carries every argument from
`pl_dataframe_read_csv_inferred` plus `int32_t low_memory`. Non-zero selects
Polars' lower-memory CSV reader path; the schema and values are unchanged.

`pl_dataframe_estimated_size` writes Polars' approximate in-memory byte count to
`uint64_t *bytes` and returns zero on success. `pl_dataframe_max_chunks` writes
the largest chunk count across columns to `uint64_t *out`.
`pl_dataframe_is_sorted` checks one or more keys with a parallel
descending-flag array and a single `nulls_last` flag, writing the Boolean result
to `int32_t *out`.

`pl_dataframe_reverse` returns a newly owned frame with the same columns and
reversed row order. `pl_dataframe_rechunk` returns a copy consolidated into
single-chunk columns, and `pl_dataframe_shrink_to_fit` returns a copy with
excess allocation capacity released. `pl_dataframe_unnest` expands borrowed
struct columns; a null/zero list targets every struct column, and an optional
non-empty separator prefixes each output field with its struct name.
`pl_dataframe_transpose` swaps rows and columns,
optionally naming the output column that receives the original column names;
Polars casts all values to a common supertype. `pl_dataframe_shift` borrows an
optional column list; a
null/zero count shifts every column, a positive `periods` inserts leading nulls,
and a negative value inserts trailing nulls. `pl_dataframe_clip` clamps every
numeric column (or only the borrowed explicit list) to the inclusive
`[minimum, maximum]` range, preserves nulls, and rejects non-integral bounds on
integer columns. `pl_dataframe_diff` computes the difference against the value
`periods` rows earlier for every numeric column or a borrowed numeric subset;
the first `periods` rows are null. `pl_dataframe_gather_every` returns rows
`offset`, `offset+n`,
and so on, with a positive `n` and a non-negative zero-based offset.
`pl_dataframe_take` resolves a borrowed array of signed indexes: negative
values count from the end and every position must be in bounds. Order and
duplicates are preserved, and a zero count returns an empty frame with the
input schema. `pl_dataframe_null_mask` appends a Boolean any-null row mask
named by the borrowed `name` (or `has_nulls` for a null pointer) and rejects
collisions and zero-column frames. `pl_dataframe_is_duplicated` and
`pl_dataframe_is_unique`
append a Boolean marker column whose name is the borrowed `name` (or
`duplicated`/`unique` for a null pointer) and reject collisions with existing
columns. `pl_dataframe_cast` borrows `pair_count` `column`, `dtype` string pairs
(a flat array of `2 * pair_count` names); casting is strict and preserves column
order. `pl_dataframe_unique` borrows an optional column list and a keep string
(`first`, `last`, `none`, or `any`), with a non-zero `maintain_order` selecting
the stable distinct. `pl_dataframe_explode` borrows a non-empty list of
list-typed columns; `keep_nulls` and `empty_as_null` control the null/empty-list
rows. All of these are additive and leave the input handle open.

`pl_dataframe_fill_nan` replaces NaN in Float32/Float64 columns with the finite
`double value`; a null/zero column count targets every float column, and a
non-empty list is validated against the frame. `pl_dataframe_drop_nans` filters
out rows with a NaN in any targeted float column and keeps nulls. Both ignore
non-float columns in a subset, borrow their name arrays for the call, and
return a newly owned frame while leaving the input open.
`pl_dataframe_fill_null_forward` and `pl_dataframe_fill_null_backward` carry
the previous or next non-null value into each null; leading/trailing nulls
remain null, an empty column list targets every column, and explicit subsets are
validated and applied independently while preserving column order.

`pl_dataframe_write_csv_precise` is additive and carries every option from
`pl_dataframe_write_csv_configured` plus `int64_t float_precision`, where `-1`
keeps Polars' default formatting and non-negative values set the number of
digits after the decimal point for float columns.

`pl_dataframe_write_csv_complete` is additive and carries every argument from
`pl_dataframe_write_csv_precise` plus `int32_t include_bom` and `int32_t
decimal_comma`. A non-zero `include_bom` prepends `EF BB BF`; a non-zero
`decimal_comma` formats float fields with a comma decimal separator. Both
default to zero in every earlier writer entry point.

`pl_dataframe_to_csv` takes the same writer configuration as
`pl_dataframe_write_csv_complete` and returns the CSV bytes as a
NUL-terminated string instead of writing a file. The returned string must be
freed with `pl_string_free`.

Returned `char *` values and error strings must be freed with
`pl_string_free`. A null frame pointer indicates an error when `err` is set.
`pl_dataframe_join` borrows both input handles, including the key-name arrays
for the duration of the call, and returns a newly owned frame.
`pl_dataframe_vstack` appends the right frame's rows below the left frame, and
`pl_dataframe_hstack` appends the right frame's columns beside the left frame;
both borrow their handles and return a newly owned frame. The write functions
return `0` on success and non-zero on error.

`pl_dataframe_read_csv_ex` is additive; the existing
`pl_dataframe_read_csv` and `pl_dataframe_read_csv_options` keep their
signatures and defaults. Both option entry points borrow their string
arguments for the duration of the call. A null `delimiter` means `","`;
`has_header` is zero for headerless input and non-zero for a header row. The
delimiter must be exactly one byte, and quote, newline, carriage-return, and
NUL bytes are rejected.

For `pl_dataframe_read_csv_ex`, a null `quote` keeps the `"` default while an
empty `quote` disables quote parsing. A null or empty `comment` disables
comment lines. Quote and comment values are one byte and may not equal the
delimiter or each other; NUL, newline, and carriage-return bytes are rejected.

`pl_dataframe_read_csv_projected` is additive and keeps the earlier reader
signatures and defaults. It borrows `column_count` UTF-8 column names for the
duration of the call and returns a frame containing only those columns in the
requested order. A null array or a zero count reads every column; empty,
duplicate, and unknown names are errors.

`pl_dataframe_read_csv_typed` is the superset entry point for projection and
dtype overrides. It borrows `dtype_count` `column`, `dtype` string pairs (a
flat array of `2 * dtype_count` names) in addition to the projection.
Overrides are applied by name after the header is known; `dtype_count` is zero
for inference only. A null array with a non-zero count is an error. The
supported dtype names match the Lua option, and a projection that omits an
overridden column is rejected. The earlier reader signatures and defaults are
unchanged.

`pl_dataframe_read_csv_null_values` is additive and combines the full reader
configuration with literal null markers. It borrows `null_value_count` UTF-8
strings beyond the typed-reader arguments; a null array or zero count keeps
Polars' default where only empty fields are null. One marker selects Polars'
single-value policy and several markers are all interpreted as null. Markers
are compared with unquoted field bytes, so a quoted `"NA"` field uses the
marker `NA`. Empty and duplicate markers are errors, as is a null array with a
non-zero count.

`pl_dataframe_read_csv_row_window` is additive and combines every earlier
reader option with a row window. `skip_rows` is the number of CSV rows skipped
before the header is parsed. `n_rows` limits the data rows read after the
header: `-1` reads every remaining row and any other negative value is an
error. `skip_rows = 0` with `n_rows = -1` matches the earlier defaults. Both
counts are `uint64_t`/`int64_t` at the ABI; the Lua wrapper restricts them to
non-negative safe integers and rejects fractional or non-numeric values before
the call.

`pl_dataframe_read_csv_encoded` is additive and combines every earlier reader
option with a text encoding. `encoding` is borrowed for the duration of the
call; a null or empty string keeps strict UTF-8, `utf8` selects it explicitly,
`utf8-lossy` substitutes U+FFFD for invalid bytes, and other names are errors.
The remaining arguments match `pl_dataframe_read_csv_row_window`.

`pl_dataframe_read_csv_renamed` is additive and combines every earlier reader
option with positionally applied replacement names. It borrows
`rename_column_count` UTF-8 names; a null array or zero count disables renaming.
Names replace the leading columns of the returned frame, so they apply after
projection and dtype overrides. Fewer names than columns renames only that
prefix; more names than columns, empty names, and duplicate resulting names are
errors. The encoding argument follows `pl_dataframe_read_csv_encoded`.

`pl_dataframe_read_csv_named_nulls` is additive and combines every earlier
reader option, including the encoding and positional renames, with per-column
null markers. `null_columns` and `null_values` are parallel arrays of
`null_value_count` UTF-8 strings: each named column gets exactly one marker,
and columns without an entry keep Polars' default where only empty fields are
null. Empty names or markers and duplicate columns are errors. A marker column
outside the projection is rejected, and a marker column absent from the file is
reported by Polars. Markers are applied before positional renames, so they name
the file's original columns, like dtype overrides.

`pl_dataframe_read_csv_parsed` is additive and combines every earlier reader
option with date inference. It accepts both the shared `null_values` array and
the parallel `null_columns`/`named_null_values` arrays; supplying both policies
is an error. `try_parse_dates` is zero for the string default and non-zero to
infer ISO date and datetime columns. All other arguments match
`pl_dataframe_read_csv_named_nulls` plus the shared null-marker array.

`pl_dataframe_write_csv_options` is additive; `pl_dataframe_write_csv` keeps
its signature and comma/header/empty-null defaults. A null `delimiter` means
`","`; `has_header` is zero to omit the header row. A null or empty
`null_value` writes empty fields for nulls. The placeholder is written
literally, so it may not contain the delimiter, `"`, NUL, newline, or
carriage-return bytes. All string arguments are borrowed for the duration of
the call.

`pl_dataframe_write_csv_full` is the superset writer entry point. It combines
the earlier delimiter, header, and null-value arguments with `line_terminator`:
a null or empty string keeps `"\n"`, `"\r\n"` writes CRLF records, and every
other value is an error. The terminator is written literally after the header
and each data row. Earlier writer signatures and defaults are unchanged.

`pl_dataframe_write_csv_configured` adds `quote_style` to the `_full` writer:
a null or empty string keeps `necessary`, and `always`, `non_numeric`
(alias `non-numeric`), and `never` are accepted case-insensitively. `never`
can produce invalid CSV for fields containing the delimiter, quote, or a line
break, matching Polars.

`pl_dataframe_read_parquet_options` is additive; `pl_dataframe_read_parquet`
keeps its signature and reads every row and column. It borrows
`column_count` UTF-8 column names; a null array or zero count reads every
column, while empty, duplicate, and unknown names are errors. `skip_rows`
drops that many leading data rows. `n_rows` limits the rows read after the
offset: `-1` reads every remaining row and any other negative value is an
error. `n_rows = 0` materializes an empty frame with the file schema.

`pl_dataframe_read_parquet_low_memory` is additive and carries the same
projection and row-window arguments as `pl_dataframe_read_parquet_options` plus
`int32_t low_memory`. Non-zero selects Polars' lower-memory reader path; zero
keeps the default. The schema and values are unchanged.

`pl_dataframe_read_parquet_full` is additive and carries both `int32_t
low_memory` and `int32_t rechunk`. A non-zero `rechunk` consolidates the result
into single-chunk columns after reading; both flags compose with projection and
the row window.

`pl_parquet_metadata_json` is additive and returns a newly allocated JSON object
with the Parquet footer fields `version`, `num_rows`, `num_row_groups`,
`created_by`, `key_value_metadata`, `num_columns`, `column_names`,
`num_physical_columns`, `physical_columns`, and `row_groups`. Each physical
column exposes `name`, `physical_type`, `max_definition_level`, and
`max_repetition_level`. Each row-group entry exposes `num_rows`,
`total_byte_size`,
`num_columns`, `compressed_size`, `byte_range_start`, `byte_range_end`,
`has_sorting_columns`, and a `column_chunks` array with `num_values`,
`total_compressed_size`, `total_uncompressed_size`, `data_page_offset`,
`has_index_page`, `index_page_offset`, `dictionary_page_offset`,
`bloom_filter_offset`, `compression`, `bloom_filter_length`,
`offset_index_offset`, `column_index_offset`, `offset_index_length`,
`column_index_length`, `byte_range_start`, `byte_range_end`,
`has_statistics`, `null_count`, `distinct_count`, `has_min_max`, and
`min_max_exact`. The result must be freed with `pl_string_free`; errors return
null with `err` set.

`pl_dataframe_write_parquet_options` is additive; `pl_dataframe_write_parquet`
keeps its signature and Zstd/statistics/default-chunking behavior. A null or
empty `compression` keeps Zstd; the accepted names are `zstd`, `snappy`,
`gzip`, `brotli`, `lz4`/`lz4-raw`, and `uncompressed`/`none`, matched
case-insensitively. `statistics` is zero to skip column statistics and
non-zero for the Polars defaults. A zero `row_group_size` or
`data_page_size` keeps the Polars default; non-zero values are row and byte
counts respectively. The compression string is borrowed for the duration of
the call.

`pl_dataframe_write_parquet_leveled` is additive and carries the same
arguments plus `int64_t compression_level`. A negative level keeps the codec
default; zstd, gzip, and brotli validate their codec-specific ranges, while
other codecs reject an explicit level.

`pl_dataframe_write_parquet_metadata` is additive and adds parallel metadata
key/value arrays plus a `parallel` flag. A zero count writes no custom
metadata; otherwise both arrays must be non-null, keys must be non-empty and
unique, and all strings are borrowed for the duration of the call.

`pl_dataframe_read_json` is additive and reads a JSON array (`json_lines` zero)
or JSON Lines (`json_lines` non-zero) with an optional projection. It borrows
`column_count` UTF-8 column names; a null array or zero count reads every
column, while empty and duplicate names are errors. The returned frame keeps
the requested order. `pl_dataframe_write_json` writes the same two formats from
an open frame and returns zero on success or non-zero with `err` set on
failure.

`pl_dataframe_write_json_pretty` writes an indented JSON array and returns zero
on success. A non-zero `json_lines` is rejected because pretty JSON Lines would
break the one-object-per-line format.

`pl_dataframe_read_json_inferred` is additive and carries every argument from
`pl_dataframe_read_json` plus `int64_t infer_schema_length`. For JSON Lines,
`-1` keeps Polars' default 100-record window, `0` scans the whole stream, and a
positive value limits inference to that many records. JSON arrays are read as
a whole, so the argument is validated but has no effect there.

`pl_dataframe_read_json_full` is additive and carries the inference window plus
`int32_t ignore_errors`. Non-zero keeps JSON Lines records whose values cannot
be parsed by substituting nulls; JSON arrays reject the flag. The remaining
arguments match `pl_dataframe_read_json_inferred`.

`pl_dataframe_to_json_format` is additive and serializes a frame as a JSON
array when `json_lines` is zero or as one object per line otherwise. The
returned string has the same Polars conventions as `pl_dataframe_to_json` and
must be freed with `pl_string_free`.

`pl_dataframe_cumulative` applies `sum`, `min`, `max`, `count`, or `prod`
forward over every numeric column or a borrowed validated subset. `count` is a
running count of non-null values and produces `u32`; the other operations
preserve their input dtypes.

`pl_dataframe_to_json_pretty` returns an indented JSON array string with the
same values as `pl_dataframe_to_json`. JSON Lines is not supported by this
entry point, and the returned string must be freed with `pl_string_free`.

## Install layouts

### LuaRocks source rock

`lua-polars-0.29.0-1.rockspec` uses a `command` build. The repository carries
the current rockspec, whose version matches `Cargo.toml`; older rockspecs
stay on their GitHub releases. Its build command runs
`scripts/ensure-bridge.sh`, which reuses a release bridge newer than the Rust
inputs and otherwise builds incrementally. LuaRocks then calls
`scripts/install-rock.sh` with `$(LUADIR)` and `$(LIBDIR)`, so Lua modules are
deployed under `share/lua/<version>/` and the native bridge under
`lib/lua/<version>/`. The loader searches `package.cpath` directories for
`libpolars_lua.<ext>`, so the rock works without `POLARS_LUA_LIB`:

```sh
luarocks make lua-polars-0.29.0-1.rockspec --tree=/tmp/lua-polars-rock
eval "$(luarocks path --tree=/tmp/lua-polars-rock)"
luajit -e 'print(require("polars").version())'
```

If `target/release/libpolars_lua.so` is absent or older than the Rust sources,
the bridge is built with `CARGO_BUILD_JOBS` defaulting to one. The `v0.29.0`
source tag referenced by the rockspec is created with the release; before that,
`luarocks make` from a checkout exercises the same build and install commands.
`scripts/rockspec.sh` runs `scripts/check-version.sh` first, so a mismatch
between `Cargo.toml`, `Cargo.lock`, `polars.lua`, the current rockspec, README,
API docs, and release notes fails before a build. It then validates the install
in the ignored `.luarocks-tree/` directory, so repeated checks are incremental
without forcing a cold rebuild. A content stamp skips `luarocks make` while the
rockspec, Lua modules, install script, and native bridge are unchanged. Set
`POLARS_LUA_ROCK_TREE=/tmp/lua-polars-rock` to use another tree and
`POLARS_LUA_ROCK_FORCE=1` to force a reinstall into it.

### Prefix install

`scripts/install.sh PREFIX` installs `polars.lua`, `polars/json.lua`, and
`libpolars_lua.so` into `PREFIX/share/lua/5.1/`. The bridge sits beside
`polars.lua`, so a module loaded from that prefix finds it without
`POLARS_LUA_LIB`:

```sh
./scripts/install.sh /tmp/lua-polars
LUA_PATH='/tmp/lua-polars/share/lua/5.1/?.lua;;' \
  luajit -e 'print(require("polars").version())'
```

`scripts/smoke.sh` performs this install into a temporary prefix and runs
`tests/install_smoke.lua` against it.

## Roadmap

- [x] Eager inner/left/full/outer/semi/anti/cross DataFrame joins.
- [x] CSV/Parquet writers and drop/rename/with-columns helpers.
- [x] Ordered `columns()` and order-preserving column operations.
- [x] Prefix install and smoke test.
- [x] CSV reader delimiter and header options.
- [x] CSV reader quote and comment options.
- [x] CSV reader column projection and dtype overrides.
- [x] CSV reader null-value markers.
- [x] CSV reader per-column null-value markers.
- [x] CSV reader row windows (`skip_rows`, `n_rows`).
- [x] CSV reader positional column renaming and UTF-8 lossy decoding.
- [x] CSV reader post-header row windows and decimal-comma numbers.
- [x] CSV reader empty-file handling with `raise_if_empty = false`.
- [x] DataFrame NaN filling and dropping with column subsets.
- [x] DataFrame row reversal and strict column casting.
- [x] DataFrame row shifting and numeric clipping.
- [x] DataFrame row striding and null masks.
- [x] Forward and backward null filling.
- [x] DataFrame transpose, size estimates, and sortedness checks.
- [x] Lenient JSON Lines reads and Parquet rechunking.
- [x] Indexed row take and top/bottom k helpers.
- [x] Parquet low-memory reads and JSON Lines string output.
- [x] Duplicate and unique row markers.
- [x] CSV and JSON schema-inference length control.
- [x] Distinct rows with column subsets and keep strategies.
- [x] List-column explode with null/empty-list controls.
- [x] CSV writer delimiter, header, and null-value options.
- [x] CSV writer line terminator (`\n`, `\r\n`).
- [x] CSV writer UTF-8 BOM and decimal-comma output.
- [x] Parquet reader column projection and row windows.
- [x] Parquet writer compression, statistics, and chunk-size options.
- [x] LuaRocks source-rock packaging.
- [ ] LazyFrame/expressions.
- [ ] Arrow C Data Interface with `polars-ffi` and a numlua adapter.
- [ ] Streaming and scan APIs.
