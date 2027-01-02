--
-- lua-polars: eager DataFrame bindings over the Rust Polars engine.
--
-- The module loads a small C ABI bridge (libpolars_lua.so / .dylib).  LuaJIT
-- never calls Rust directly; every handle crossing the boundary is opaque.
--
local ffi = require("ffi")
local json = require("polars.json")

ffi.cdef[[
typedef struct PlFrame PlFrame;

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
]]

local function module_root()
  local source = debug.getinfo(1, "S").source
  if source:sub(1, 1) == "@" then
    local path = source:sub(2)
    return path:match("^(.*)[/\\][^/\\]+$") or "."
  end
  return "."
end

local function cpath_candidates(suffix)
  local result = {}
  local seen = {}
  for entry in package.cpath:gmatch("[^;]+") do
    -- An installed LuaRocks tree keeps native modules in lib/lua/<version>;
    -- look for the bridge in the same directories C modules come from.
    local directory = entry:match("^(.*)[/\\][^/\\]+$")
    if directory then
      local candidate = directory .. "/libpolars_lua" .. suffix
      if not seen[candidate] then
        seen[candidate] = true
        result[#result + 1] = candidate
      end
    end
  end
  return result
end

local function library_candidates()
  local root = module_root()
  local suffix = jit.os == "OSX" and ".dylib" or ".so"
  local result = {
    root .. "/libpolars_lua" .. suffix,
    root .. "/target/release/libpolars_lua" .. suffix,
    root .. "/target/debug/libpolars_lua" .. suffix,
    root .. "/build/libpolars_lua" .. suffix,
  }
  for _, candidate in ipairs(cpath_candidates(suffix)) do
    result[#result + 1] = candidate
  end
  local configured = os.getenv("POLARS_LUA_LIB")
  if configured and configured ~= "" then
    table.insert(result, 1, configured)
  end
  return result
end

local lib
local load_errors = {}
for _, candidate in ipairs(library_candidates()) do
  local ok, loaded = pcall(ffi.load, candidate)
  if ok then
    lib = loaded
    break
  end
  load_errors[#load_errors + 1] = candidate .. ": " .. tostring(loaded)
end
if lib == nil then
  local ok, loaded = pcall(ffi.load, "polars_lua")
  if ok then
    lib = loaded
  else
    load_errors[#load_errors + 1] = "polars_lua: " .. tostring(loaded)
  end
end
if lib == nil then
  error("lua-polars: could not load the native bridge; tried\n  " ..
    table.concat(load_errors, "\n  "), 2)
end

local function take_error(err)
  local pointer = err[0]
  if pointer == nil then
    return "unknown Polars error"
  end
  local message = ffi.string(pointer)
  lib.pl_string_free(pointer)
  err[0] = nil
  return message
end

local function string_result(pointer, err)
  if pointer == nil then
    error(take_error(err), 3)
  end
  local value = ffi.string(pointer)
  lib.pl_string_free(pointer)
  return value
end

local DataFrame = {}
DataFrame.__index = DataFrame

local function new_frame(pointer, err)
  if pointer == nil then
    error(take_error(err), 3)
  end
  return setmetatable({ _ptr = pointer }, DataFrame)
end

function DataFrame:_require_open()
  if self._ptr == nil then
    error("DataFrame is closed", 2)
  end
  return self._ptr
end

function DataFrame:close()
  local pointer = self._ptr
  if pointer ~= nil then
    self._ptr = nil
    lib.pl_dataframe_free(pointer)
  end
end

DataFrame.__gc = DataFrame.close

function DataFrame:shape()
  local rows = ffi.new("uint64_t[1]")
  local cols = ffi.new("uint64_t[1]")
  local status = lib.pl_dataframe_shape(self:_require_open(), rows, cols)
  if status ~= 0 then
    error("could not read DataFrame shape (status " .. status .. ")", 2)
  end
  return tonumber(rows[0]), tonumber(cols[0])
end

-- Approximate in-memory size in bytes reported by Polars.
function DataFrame:estimated_size()
  local bytes = ffi.new("uint64_t[1]")
  local err = ffi.new("char *[1]")
  local status = lib.pl_dataframe_estimated_size(self:_require_open(), bytes,
    err)
  if status ~= 0 then
    error(take_error(err), 2)
  end
  return tonumber(bytes[0])
end

-- Largest chunk count across the frame's columns.
function DataFrame:max_chunks()
  local chunks = ffi.new("uint64_t[1]")
  local err = ffi.new("char *[1]")
  local status = lib.pl_dataframe_max_chunks(self:_require_open(), chunks, err)
  if status ~= 0 then
    error(take_error(err), 2)
  end
  return tonumber(chunks[0])
end

function DataFrame:schema()
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_schema_json(self:_require_open(), err)
  return json.decode(string_result(pointer, err))
end

function DataFrame:columns()
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_columns_json(self:_require_open(), err)
  return json.decode(string_result(pointer, err))
end

local function column_name_argument(name, label)
  if type(name) ~= "string" or name == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  return name
end

-- Reports whether a column exists.
function DataFrame:has_column(name)
  name = column_name_argument(name, "has_column")
  return self:schema()[name] ~= nil
end

-- Returns the dtype of an existing column.
function DataFrame:column_dtype(name)
  name = column_name_argument(name, "column_dtype")
  local dtype = self:schema()[name]
  if dtype == nil then
    error("column_dtype column '" .. name ..
      "' is not a column in the DataFrame", 2)
  end
  return dtype
end

-- Returns the 1-based position of an existing column.
function DataFrame:column_index(name)
  name = column_name_argument(name, "column_index")
  for index, column in ipairs(self:columns()) do
    if column == name then
      return index
    end
  end
  error("column_index column '" .. name ..
    "' is not a column in the DataFrame", 2)
end

-- Reports whether a column has a numeric dtype.
function DataFrame:is_numeric_column(name)
  local dtype = self:column_dtype(name)
  return dtype:match("^[iuf]%d+$") ~= nil
end

-- Reports whether a column has a date or datetime dtype.
function DataFrame:is_temporal_column(name)
  local dtype = self:column_dtype(name)
  return dtype == "date" or dtype:match("^datetime") ~= nil
end

function DataFrame:head(count)
  count = count == nil and 5 or count
  if type(count) ~= "number" or count < 0 or count % 1 ~= 0 or
      count > 9007199254740991 then
    error("head count must be a non-negative integer", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_head(self:_require_open(), count, err)
  return new_frame(pointer, err)
end

function DataFrame:tail(count)
  count = count == nil and 5 or count
  if type(count) ~= "number" or count < 0 or count % 1 ~= 0 or
      count > 9007199254740991 then
    error("tail count must be a non-negative integer", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_tail(self:_require_open(), count, err)
  return new_frame(pointer, err)
end

-- A negative offset counts from the end, matching Polars' eager slice. The
-- length is a row count and never negative; an offset past either end yields
-- an empty frame with the same schema instead of an error.
function DataFrame:slice(offset, length)
  if type(offset) ~= "number" or offset % 1 ~= 0 or
      offset < -9007199254740991 or offset > 9007199254740991 then
    error("slice offset must be an integer", 2)
  end
  if type(length) ~= "number" or length < 0 or length % 1 ~= 0 or
      length > 9007199254740991 then
    error("slice length must be a non-negative integer", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_slice(self:_require_open(), offset, length,
    err)
  return new_frame(pointer, err)
end

-- The row index is prepended, matching Polars' with_row_index. An offset
-- shifts the first value; the default is zero. The bridge and Polars reject
-- an empty name or one that collides with an existing column.
function DataFrame:with_row_index(name, offset)
  name = name == nil and "index" or name
  if type(name) ~= "string" or name == "" then
    error("with_row_index name must be a non-empty string", 2)
  end
  offset = offset == nil and 0 or offset
  if type(offset) ~= "number" or offset < 0 or offset % 1 ~= 0 or
      offset > 9007199254740991 then
    error("with_row_index offset must be a non-negative integer", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_with_row_index(self:_require_open(), name,
    offset, err)
  return new_frame(pointer, err)
end

-- Reverses the row order while preserving the column order, names, dtypes,
-- and nulls. The input frame is unchanged.
function DataFrame:reverse()
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_reverse(self:_require_open(), err)
  return new_frame(pointer, err)
end

-- Returns a copy with one chunk per column; the schema and values are unchanged.
function DataFrame:rechunk()
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_rechunk(self:_require_open(), err)
  return new_frame(pointer, err)
end

-- Releases excess allocation capacity in a copy of the frame.
function DataFrame:shrink_to_fit()
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_shrink_to_fit(self:_require_open(), err)
  return new_frame(pointer, err)
end

-- Transposes columns into rows. Polars finds a common supertype for the output;
-- `keep_names_as` optionally receives the original column names.
function DataFrame:transpose(options)
  local keep_names_as
  if options ~= nil then
    if type(options) ~= "table" then
      error("transpose options must be a table", 2)
    end
    for key in pairs(options) do
      if key ~= "keep_names_as" then
        error("transpose options: unknown field '" .. tostring(key) .. "'", 2)
      end
    end
    keep_names_as = options.keep_names_as
    if keep_names_as ~= nil and
        (type(keep_names_as) ~= "string" or keep_names_as == "") then
      error("transpose keep_names_as must be a non-empty string", 2)
    end
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_transpose(self:_require_open(),
    keep_names_as, err)
  return new_frame(pointer, err)
end

-- `mapping` maps a column name to a supported dtype name. Casting is strict,
-- so a value that cannot be converted fails the whole operation instead of
-- producing a null. The input frame is unchanged.
function DataFrame:cast(mapping)
  if type(mapping) ~= "table" then
    error("cast expects a table of column = dtype pairs", 2)
  end
  local entries = {}
  for column, dtype in pairs(mapping) do
    if type(column) ~= "string" or column == "" then
      error("cast keys must be non-empty column names", 2)
    end
    if type(dtype) ~= "string" or dtype == "" then
      error("cast dtypes must be non-empty dtype names", 2)
    end
    entries[#entries + 1] = { column, dtype }
  end
  if #entries == 0 then
    error("cast requires at least one column", 2)
  end
  table.sort(entries, function(left, right)
    return left[1] < right[1]
  end)
  local flat = ffi.new("const char *[?]", #entries * 2)
  for index, entry in ipairs(entries) do
    flat[(index - 1) * 2] = entry[1]
    flat[(index - 1) * 2 + 1] = entry[2]
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_cast(self:_require_open(), flat, #entries,
    err)
  return new_frame(pointer, err)
end

function DataFrame:sql(query)
  if type(query) ~= "string" or query == "" then
    error("sql query must be a non-empty string", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_sql(self:_require_open(), query, err)
  return new_frame(pointer, err)
end

local function quote_ident(name)
  return '"' .. tostring(name):gsub('"', '""') .. '"'
end

function DataFrame:sql_select(columns, suffix)
  local parts = {}
  for _, column in ipairs(columns) do parts[#parts + 1] = quote_ident(column) end
  if suffix and #suffix > 0 then
    for _, expression in ipairs(suffix) do parts[#parts + 1] = expression end
  end
  return self:sql("SELECT " .. table.concat(parts, ", ") .. " FROM df")
end

function DataFrame:drop(...)
  local drop = {}
  for _, name in ipairs({ ... }) do drop[name] = true end
  local columns = {}
  for _, name in ipairs(self:columns()) do
    if not drop[name] then columns[#columns + 1] = name end
  end
  if #columns == 0 then
    error("drop must leave at least one column", 2)
  end
  return self:sql_select(columns)
end

function DataFrame:rename(mapping)
  if type(mapping) ~= "table" then error("rename expects a table", 2) end
  local parts = {}
  for _, name in ipairs(self:columns()) do
    if mapping[name] ~= nil then
      parts[#parts + 1] = quote_ident(name) .. " AS " .. quote_ident(mapping[name])
    else parts[#parts + 1] = quote_ident(name) end
  end
  return self:sql("SELECT " .. table.concat(parts, ", ") .. " FROM df")
end

local function transform_column_names(self, transform, label)
  local mapping = {}
  local seen = {}
  for _, name in ipairs(self:columns()) do
    local renamed = transform(name)
    if type(renamed) ~= "string" or renamed == "" then
      error(label .. " produced an empty column name", 2)
    end
    if seen[renamed] then
      error(label .. " produced duplicate column name '" .. renamed .. "'", 2)
    end
    seen[renamed] = true
    mapping[name] = renamed
  end
  return self:rename(mapping)
end

-- Prefixes every column name.
function DataFrame:prefix_columns(prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("prefix_columns prefix must be a non-empty string", 2)
  end
  return transform_column_names(self, function(name)
    return prefix .. name
  end, "prefix_columns")
end

-- Suffixes every column name.
function DataFrame:suffix_columns(suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("suffix_columns suffix must be a non-empty string", 2)
  end
  return transform_column_names(self, function(name)
    return name .. suffix
  end, "suffix_columns")
end

-- Removes a literal prefix from matching column names.
function DataFrame:strip_column_prefix(prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("strip_column_prefix prefix must be a non-empty string", 2)
  end
  return transform_column_names(self, function(name)
    if name:sub(1, #prefix) == prefix then
      return name:sub(#prefix + 1)
    end
    return name
  end, "strip_column_prefix")
end

-- Removes a literal suffix from matching column names.
function DataFrame:strip_column_suffix(suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("strip_column_suffix suffix must be a non-empty string", 2)
  end
  return transform_column_names(self, function(name)
    if #name > #suffix and name:sub(-#suffix) == suffix then
      return name:sub(1, #name - #suffix)
    end
    return name
  end, "strip_column_suffix")
end

local function replace_literal(text, old, new)
  local parts = {}
  local start = 1
  while true do
    local first, last = text:find(old, start, true)
    if first == nil then
      parts[#parts + 1] = text:sub(start)
      break
    end
    parts[#parts + 1] = text:sub(start, first - 1) .. new
    start = last + 1
  end
  return table.concat(parts)
end

-- Replaces literal substrings in every column name.
function DataFrame:replace_column_names(old, new)
  if type(old) ~= "string" or old == "" then
    error("replace_column_names old value must be a non-empty string", 2)
  end
  if type(new) ~= "string" then
    error("replace_column_names new value must be a string", 2)
  end
  return transform_column_names(self, function(name)
    return replace_literal(name, old, new)
  end, "replace_column_names")
end

-- Reports whether a column name exists.
function DataFrame:has_column(column)
  if type(column) ~= "string" or column == "" then
    error("has_column column must be a non-empty string", 2)
  end
  return self:schema()[column] ~= nil
end

-- Returns the 1-based position of a column.
function DataFrame:column_index(column)
  if type(column) ~= "string" or column == "" then
    error("column_index column must be a non-empty string", 2)
  end
  for index, name in ipairs(self:columns()) do
    if name == column then
      return index
    end
  end
  error("column_index column '" .. column .. "' is not a column", 2)
end

-- Renames exactly one column.
function DataFrame:rename_column(old, new)
  if type(old) ~= "string" or old == "" then
    error("rename_column old name must be a non-empty string", 2)
  end
  if type(new) ~= "string" or new == "" then
    error("rename_column new name must be a non-empty string", 2)
  end
  if old == new then
    return self:sql_select(self:columns())
  end
  if self:schema()[new] ~= nil then
    error("rename_column target '" .. new .. "' already exists", 2)
  end
  return self:rename({ [old] = new })
end

local function move_column(self, column, to_front, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local order = {}
  for _, name in ipairs(self:columns()) do
    if name ~= column then
      order[#order + 1] = name
    end
  end
  if #order == #self:columns() then
    error(label .. " column '" .. column .. "' is not a column", 2)
  end
  if to_front then
    table.insert(order, 1, column)
  else
    order[#order + 1] = column
  end
  return self:sql_select(order)
end

-- Moves a column to the first position.
function DataFrame:move_column_to_front(column)
  return move_column(self, column, true, "move_column_to_front")
end

-- Moves a column to the last position.
function DataFrame:move_column_to_back(column)
  return move_column(self, column, false, "move_column_to_back")
end

local function checked_column_order(self, columns, label, require_all)
  if type(columns) ~= "table" or #columns == 0 then
    error(label .. " columns must be a non-empty list", 2)
  end
  local schema = self:schema()
  local seen = {}
  local order = {}
  for index, name in ipairs(columns) do
    if type(name) ~= "string" or name == "" then
      error(label .. " columns entries must be non-empty strings", 2)
    end
    if schema[name] == nil then
      error(label .. " column '" .. name .. "' is not a column", 2)
    end
    if seen[name] then
      error(label .. " columns must not contain duplicates", 2)
    end
    seen[name] = true
    order[index] = name
  end
  if require_all and #order ~= #self:columns() then
    error(label .. " columns must list every column exactly once", 2)
  end
  return order
end

-- Moves one column immediately before another.
function DataFrame:move_column_before(column, before)
  if type(column) ~= "string" or column == "" then
    error("move_column_before column must be a non-empty string", 2)
  end
  if type(before) ~= "string" or before == "" then
    error("move_column_before before must be a non-empty string", 2)
  end
  if column == before then
    return self:sql_select(self:columns())
  end
  local order = {}
  for _, name in ipairs(self:columns()) do
    if name ~= column then
      order[#order + 1] = name
    end
  end
  if #order == #self:columns() then
    error("move_column_before column '" .. column .. "' is not a column", 2)
  end
  local target = nil
  for index, name in ipairs(order) do
    if name == before then target = index; break end
  end
  if target == nil then
    error("move_column_before before '" .. before .. "' is not a column", 2)
  end
  table.insert(order, target, column)
  return self:sql_select(order)
end

-- Moves one column immediately after another.
function DataFrame:move_column_after(column, after)
  if type(column) ~= "string" or column == "" then
    error("move_column_after column must be a non-empty string", 2)
  end
  if type(after) ~= "string" or after == "" then
    error("move_column_after after must be a non-empty string", 2)
  end
  if column == after then
    return self:sql_select(self:columns())
  end
  local order = {}
  for _, name in ipairs(self:columns()) do
    if name ~= column then
      order[#order + 1] = name
    end
  end
  if #order == #self:columns() then
    error("move_column_after column '" .. column .. "' is not a column", 2)
  end
  local target = nil
  for index, name in ipairs(order) do
    if name == after then target = index; break end
  end
  if target == nil then
    error("move_column_after after '" .. after .. "' is not a column", 2)
  end
  table.insert(order, target + 1, column)
  return self:sql_select(order)
end

-- Swaps two columns while preserving all other positions.
function DataFrame:swap_columns(left, right)
  if type(left) ~= "string" or left == "" then
    error("swap_columns left column must be a non-empty string", 2)
  end
  if type(right) ~= "string" or right == "" then
    error("swap_columns right column must be a non-empty string", 2)
  end
  local order = {}
  local left_index = nil
  local right_index = nil
  for index, name in ipairs(self:columns()) do
    order[index] = name
    if name == left then left_index = index end
    if name == right then right_index = index end
  end
  if left_index == nil then
    error("swap_columns left column '" .. left .. "' is not a column", 2)
  end
  if right_index == nil then
    error("swap_columns right column '" .. right .. "' is not a column", 2)
  end
  order[left_index], order[right_index] = order[right_index], order[left_index]
  return self:sql_select(order)
end

-- Keeps only the listed columns in the listed order.
function DataFrame:keep_columns(columns)
  return self:sql_select(checked_column_order(self, columns, "keep_columns",
    false))
end

-- Reorders every column using an exact permutation.
function DataFrame:reorder_columns(columns)
  return self:sql_select(checked_column_order(self, columns,
    "reorder_columns", true))
end

function DataFrame:with_columns(...)
  local expressions = { ... }
  local parts = {}
  for _, name in ipairs(self:columns()) do parts[#parts + 1] = quote_ident(name) end
  for _, expression in ipairs(expressions) do parts[#parts + 1] = expression end
  return self:sql("SELECT " .. table.concat(parts, ", ") .. " FROM df")
end

local function write_frame(self, path, method)
  if type(path) ~= "string" or path == "" then error(method .. " path must be a string", 2) end
  local err = ffi.new("char *[1]")
  local status = lib[method](self:_require_open(), path, err)
  if status ~= 0 then
    error(take_error(err), 2)
  end
  return self
end

local MAX_SAFE_INTEGER = 9007199254740991

local WRITE_CSV_OPTION_KEYS = {
  delimiter = true,
  header = true,
  null_value = true,
  line_terminator = true,
  quote_style = true,
  float_precision = true,
  include_bom = true,
  decimal_comma = true,
}

local CSV_QUOTE_STYLES = {
  necessary = "necessary",
  always = "always",
  non_numeric = "non_numeric",
  ["non-numeric"] = "non_numeric",
  never = "never",
}

-- The default is Necessary, so an absent option keeps the earlier writer ABI
-- path. Never deliberately permits invalid CSV when a field needs quoting; the
-- other styles preserve a readable file.
local function write_csv_quote_style(value)
  if value == nil then
    return nil
  end
  if type(value) ~= "string" or value == "" then
    error("write_csv quote_style must be a non-empty string", 3)
  end
  local canonical = CSV_QUOTE_STYLES[value:lower()]
  if canonical == nil then
    error("write_csv quote_style must be one of necessary, always, " ..
      "non_numeric, or never", 3)
  end
  return canonical
end

local function write_csv_delimiter(value)
  if value == nil then
    return ","
  end
  if type(value) ~= "string" then
    error("write_csv delimiter must be a one-byte string", 3)
  end
  if #value ~= 1 then
    error("write_csv delimiter must be exactly one byte", 3)
  end
  if value == "\n" or value == "\r" or value == "\0" or value == '"' then
    error("write_csv delimiter byte is not allowed", 3)
  end
  return value
end

-- Polars writes the placeholder literally, so a value containing structure
-- bytes would make the output ambiguous instead of quoted.
local function write_csv_null_value(value, delimiter)
  if value == nil then
    return ""
  end
  if type(value) ~= "string" then
    error("write_csv null_value must be a string", 3)
  end
  if value:find("\0", 1, true) or value:find("\n", 1, true) or
      value:find("\r", 1, true) then
    error("write_csv null_value must not contain NUL, newline, or carriage return", 3)
  end
  if value:find(delimiter, 1, true) then
    error("write_csv null_value must not contain the delimiter", 3)
  end
  if value:find('"', 1, true) then
    error("write_csv null_value must not contain the quote character", 3)
  end
  return value
end

-- Polars formats float columns with this many digits after the decimal point.
-- A nil option keeps its shortest round-trippable representation, so zero and
-- positive counts are both meaningful.
local function write_csv_float_precision(value)
  if value == nil then
    return nil
  end
  if type(value) ~= "number" or value < 0 or value % 1 ~= 0 or
      value > MAX_SAFE_INTEGER then
    error("write_csv float_precision must be a non-negative integer", 3)
  end
  return value
end

-- Both new writer flags default to false, so an absent option keeps the
-- earlier writer path and output exactly as before.
local function write_csv_boolean_option(options, key)
  local value = options[key]
  if value == nil then
    return false
  end
  if type(value) ~= "boolean" then
    error("write_csv " .. key .. " must be a boolean", 3)
  end
  return value
end

local function write_csv_options(options)
  if type(options) ~= "table" then
    error("write_csv options must be a table", 3)
  end
  for key in pairs(options) do
    if not WRITE_CSV_OPTION_KEYS[key] then
      error("write_csv options: unknown field '" .. tostring(key) .. "'", 3)
    end
  end
  local delimiter = write_csv_delimiter(options.delimiter)
  local header = options.header
  if header == nil then
    header = true
  end
  if type(header) ~= "boolean" then
    error("write_csv header must be a boolean", 3)
  end
  local line_terminator = options.line_terminator
  if line_terminator == nil then
    line_terminator = "\n"
  end
  if type(line_terminator) ~= "string" then
    error("write_csv line_terminator must be a string", 3)
  end
  if line_terminator ~= "\n" and line_terminator ~= "\r\n" then
    error("write_csv line_terminator must be \"\\n\" or \"\\r\\n\"", 3)
  end
  return delimiter, header,
    write_csv_null_value(options.null_value, delimiter), line_terminator,
    write_csv_quote_style(options.quote_style),
    write_csv_float_precision(options.float_precision),
    write_csv_boolean_option(options, "include_bom"),
    write_csv_boolean_option(options, "decimal_comma")
end

local function quote_identifier(name)
  return '"' .. tostring(name):gsub('"', '""') .. '"'
end

local PARQUET_WRITE_OPTION_KEYS = {
  compression = true,
  compression_level = true,
  statistics = true,
  row_group_size = true,
  data_page_size = true,
  metadata = true,
  parallel = true,
}

-- The ABI accepts these names case-insensitively; `none`/`lz4-raw` are
-- readability aliases and map to the same Polars codec.
local PARQUET_COMPRESSION_ALIASES = {
  zstd = "zstd",
  snappy = "snappy",
  gzip = "gzip",
  brotli = "brotli",
  lz4 = "lz4",
  ["lz4-raw"] = "lz4",
  uncompressed = "uncompressed",
  none = "uncompressed",
}

-- Zero is the ABI sentinel for "use the Polars default", so Lua only accepts
-- an explicit positive integer. Row group sizes are row counts and data page
-- sizes are byte counts.
local function parquet_size_option(options, key)
  local value = options[key]
  if value == nil then
    return 0
  end
  if type(value) ~= "number" or value < 1 or value % 1 ~= 0 or
      value > MAX_SAFE_INTEGER then
    error("write_parquet " .. key .. " must be a positive integer", 3)
  end
  return value
end

local function write_parquet_options(options)
  if type(options) ~= "table" then
    error("write_parquet options must be a table", 3)
  end
  for key in pairs(options) do
    if not PARQUET_WRITE_OPTION_KEYS[key] then
      error("write_parquet options: unknown field '" .. tostring(key) .. "'", 3)
    end
  end
  local compression = options.compression
  if compression == nil then
    compression = "zstd"
  end
  if type(compression) ~= "string" or compression == "" then
    error("write_parquet compression must be a non-empty string", 3)
  end
  local canonical = PARQUET_COMPRESSION_ALIASES[compression:lower()]
  if canonical == nil then
    error("write_parquet compression must be one of zstd, snappy, gzip, " ..
      "brotli, lz4, or uncompressed", 3)
  end
  local statistics = options.statistics
  if statistics == nil then
    statistics = true
  end
  if type(statistics) ~= "boolean" then
    error("write_parquet statistics must be a boolean", 3)
  end
  local level = options.compression_level
  if level ~= nil and
      (type(level) ~= "number" or level < 0 or level % 1 ~= 0 or
        level > MAX_SAFE_INTEGER) then
    error("write_parquet compression_level must be a non-negative integer", 3)
  end
  local metadata = options.metadata
  if metadata ~= nil then
    if type(metadata) ~= "table" then
      error("write_parquet metadata must be a table", 3)
    end
    if next(metadata) == nil then
      error("write_parquet metadata must not be empty", 3)
    end
    for key, value in pairs(metadata) do
      if type(key) ~= "string" or key == "" or key:find("\0", 1, true) then
        error("write_parquet metadata keys must be non-empty strings " ..
          "without NUL", 3)
      end
      if type(value) ~= "string" or value:find("\0", 1, true) then
        error("write_parquet metadata values must be strings without NUL", 3)
      end
    end
  end
  local parallel = options.parallel
  if parallel == nil then
    parallel = true
  end
  if type(parallel) ~= "boolean" then
    error("write_parquet parallel must be a boolean", 3)
  end
  return canonical, statistics,
    parquet_size_option(options, "row_group_size"),
    parquet_size_option(options, "data_page_size"), level, metadata, parallel
end

local JSON_FORMAT_ALIASES = {
  array = "array",
  json = "array",
  lines = "lines",
  ndjson = "lines",
  jsonl = "lines",
  ["json-lines"] = "lines",
  jsonlines = "lines",
}

-- Both JSON readers and writers default to a single JSON array. JSON Lines is
-- opt-in because the whole-file result is not valid JSON and needs the matching
-- read format to round-trip.
local function json_format(value, label)
  if value == nil then
    return "array"
  end
  if type(value) ~= "string" or value == "" then
    error(label .. " format must be a non-empty string", 3)
  end
  local canonical = JSON_FORMAT_ALIASES[value:lower()]
  if canonical == nil then
    error(label .. " format must be 'array' or 'lines'", 3)
  end
  return canonical
end

function DataFrame:null_count()
  local counts = {}
  for _, name in ipairs(self:columns()) do
    local query = string.format("SELECT COUNT(*) AS n FROM df WHERE %s IS NULL",
      quote_identifier(name))
    local frame = self:sql(query)
    local rows = frame:to_table()
    counts[name] = rows[1] and rows[1].n or 0
    frame:close()
  end
  return counts
end

-- Returns the total number of null cells across all columns.
function DataFrame:total_null_count()
  local total = 0
  for _, count in pairs(self:null_count()) do
    total = total + count
  end
  return total
end

-- Reports whether any cell is null.
function DataFrame:has_any_nulls()
  return self:total_null_count() > 0
end

-- Reports whether no cell is null.
function DataFrame:has_no_nulls()
  return self:total_null_count() == 0
end

-- Returns column names containing at least one null.
function DataFrame:columns_with_nulls()
  local counts = self:null_count()
  local names = {}
  for _, name in ipairs(self:columns()) do
    if counts[name] > 0 then
      names[#names + 1] = name
    end
  end
  return names
end

-- Returns column names containing no nulls.
function DataFrame:columns_without_nulls()
  local counts = self:null_count()
  local names = {}
  for _, name in ipairs(self:columns()) do
    if counts[name] == 0 then
      names[#names + 1] = name
    end
  end
  return names
end

local function any_null_condition(self)
  local parts = {}
  for _, name in ipairs(self:columns()) do
    parts[#parts + 1] = quote_identifier(name) .. " IS NULL"
  end
  return table.concat(parts, " OR ")
end

local function null_row_scalar(self, query)
  local frame = self:sql(query)
  local rows = frame:to_table()
  local value = rows[1] and rows[1].value or 0
  frame:close()
  return value
end

-- Counts rows containing at least one null.
function DataFrame:count_rows_with_nulls()
  if #self:columns() == 0 then return 0 end
  return null_row_scalar(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    any_null_condition(self))
end

-- Counts rows containing no nulls.
function DataFrame:count_complete_rows()
  return select(1, self:shape()) - self:count_rows_with_nulls()
end

-- Keeps rows containing at least one null.
function DataFrame:filter_rows_with_nulls()
  if #self:columns() == 0 then
    return self:sql("SELECT * FROM df WHERE false")
  end
  return self:sql("SELECT * FROM df WHERE " .. any_null_condition(self))
end

-- Keeps rows containing no nulls.
function DataFrame:filter_complete_rows()
  if #self:columns() == 0 then return self:sql("SELECT * FROM df") end
  return self:sql("SELECT * FROM df WHERE NOT (" ..
    any_null_condition(self) .. ")")
end

-- Returns the per-row null count table.
function DataFrame:row_null_counts()
  if #self:columns() == 0 then return {} end
  local parts = {}
  for _, name in ipairs(self:columns()) do
    local quoted = quote_identifier(name)
    parts[#parts + 1] = "CASE WHEN " .. quoted ..
      " IS NULL THEN 1 ELSE 0 END"
  end
  local frame = self:sql("SELECT (" .. table.concat(parts, " + ") ..
    ") AS value FROM df")
  local rows = frame:to_table()
  local counts = {}
  for index, row in ipairs(rows) do
    counts[index] = row.value
  end
  frame:close()
  return counts
end

local function checked_row_index(self, index, label)
  local rows = select(1, self:shape())
  if type(index) ~= "number" or index % 1 ~= 0 or
      index < 1 or index > rows then
    error(label .. " index must be between 1 and " .. rows, 2)
  end
  return index
end

-- Returns the null count of a 1-based row.
function DataFrame:row_null_count(index)
  checked_row_index(self, index, "row_null_count")
  return self:row_null_counts()[index]
end

-- Reports whether a 1-based row contains at least one null.
function DataFrame:row_has_null(index)
  return self:row_null_count(index) > 0
end

-- Reports whether a 1-based row contains no nulls.
function DataFrame:row_is_complete(index)
  return self:row_null_count(index) == 0
end

-- Returns the first 1-based row index containing a null.
function DataFrame:first_null_row()
  local counts = self:row_null_counts()
  for index = 1, #counts do
    if counts[index] > 0 then return index end
  end
  return json.null
end

-- Returns the last 1-based row index containing a null.
function DataFrame:last_null_row()
  local counts = self:row_null_counts()
  for index = #counts, 1, -1 do
    if counts[index] > 0 then return index end
  end
  return json.null
end

-- Returns the first 1-based complete row index.
function DataFrame:first_complete_row()
  local counts = self:row_null_counts()
  for index = 1, #counts do
    if counts[index] == 0 then return index end
  end
  return json.null
end

-- Returns the last 1-based complete row index.
function DataFrame:last_complete_row()
  local counts = self:row_null_counts()
  for index = #counts, 1, -1 do
    if counts[index] == 0 then return index end
  end
  return json.null
end

-- Returns 1-based indexes of rows containing at least one null.
function DataFrame:null_row_indices()
  local counts = self:row_null_counts()
  local indices = {}
  for index = 1, #counts do
    if counts[index] > 0 then indices[#indices + 1] = index end
  end
  return indices
end

-- Returns 1-based indexes of rows containing no nulls.
function DataFrame:complete_row_indices()
  local counts = self:row_null_counts()
  local indices = {}
  for index = 1, #counts do
    if counts[index] == 0 then indices[#indices + 1] = index end
  end
  return indices
end

-- Reports whether the frame has at least one complete row.
function DataFrame:has_complete_rows()
  return #self:complete_row_indices() > 0
end

-- Reports whether a 1-based row and column cell is null.
function DataFrame:null_cell_at(column, index)
  if type(column) ~= "string" or column == "" then
    error("null_cell_at column must be a non-empty string", 2)
  end
  local schema = self:schema()
  if schema[column] == nil then
    error("null_cell_at column '" .. column .. "' is not a column", 2)
  end
  checked_row_index(self, index, "null_cell_at")
  return self:value_at(column, index) == json.null
end

-- Returns columns whose cell is null in a 1-based row.
function DataFrame:null_columns_in_row(index)
  checked_row_index(self, index, "null_columns_in_row")
  local rows = self:to_table()
  local row = rows[index]
  local names = {}
  for _, name in ipairs(self:columns()) do
    if row[name] == json.null then
      names[#names + 1] = name
    end
  end
  return names
end

-- Returns 1-based row/column pairs for every null cell.
function DataFrame:null_cell_indices()
  local rows = self:to_table()
  local columns = self:columns()
  local cells = {}
  for row_index, row in ipairs(rows) do
    for _, name in ipairs(columns) do
      if row[name] == json.null then
        cells[#cells + 1] = { row = row_index, column = name }
      end
    end
  end
  return cells
end

-- Returns the first null cell as a { row, column } table.
function DataFrame:first_null_cell()
  local cells = self:null_cell_indices()
  return cells[1] or json.null
end

-- Returns the last null cell as a { row, column } table.
function DataFrame:last_null_cell()
  local cells = self:null_cell_indices()
  return cells[#cells] or json.null
end

-- Returns the number of non-null cells.
function DataFrame:complete_cell_count()
  local rows, columns = self:shape()
  return rows * columns - self:total_null_count()
end

-- Returns the fraction of cells that are null, or 0 for an empty frame.
function DataFrame:null_cell_fraction()
  local rows, columns = self:shape()
  local total = rows * columns
  if total == 0 then return 0 end
  return self:total_null_count() / total
end

-- Returns the fraction of cells that are non-null, or 0 for an empty frame.
function DataFrame:complete_cell_fraction()
  local rows, columns = self:shape()
  local total = rows * columns
  if total == 0 then return 0 end
  return self:complete_cell_count() / total
end

local function column_null_positions(self, column, label, want_null)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  if self:schema()[column] == nil then
    error(label .. " column '" .. column .. "' is not a column", 2)
  end
  local values = self:column_values(column)
  local positions = {}
  for index = 1, #values do
    local is_null = values[index] == json.null
    if is_null == want_null then
      positions[#positions + 1] = index
    end
  end
  return positions
end

-- Returns 1-based row positions where a column is null.
function DataFrame:null_positions_in_column(column)
  return column_null_positions(self, column, "null_positions_in_column", true)
end

-- Returns 1-based row positions where a column is non-null.
function DataFrame:complete_positions_in_column(column)
  return column_null_positions(self, column,
    "complete_positions_in_column", false)
end

-- Returns the number of null cells in a column.
function DataFrame:column_null_count(column)
  return #self:null_positions_in_column(column)
end

-- Returns the number of non-null cells in a column.
function DataFrame:column_complete_count(column)
  return #self:complete_positions_in_column(column)
end

-- Returns the first 1-based null position in a column.
function DataFrame:first_null_position(column)
  local positions = self:null_positions_in_column(column)
  return positions[1] or json.null
end

-- Returns the last 1-based null position in a column.
function DataFrame:last_null_position(column)
  local positions = self:null_positions_in_column(column)
  return positions[#positions] or json.null
end

-- Returns the first 1-based non-null position in a column.
function DataFrame:first_complete_position(column)
  local positions = self:complete_positions_in_column(column)
  return positions[1] or json.null
end

-- Returns the last 1-based non-null position in a column.
function DataFrame:last_complete_position(column)
  local positions = self:complete_positions_in_column(column)
  return positions[#positions] or json.null
end

-- Reports whether a column has no nulls.
function DataFrame:is_column_complete(column)
  return self:column_null_count(column) == 0
end

-- Reports whether a non-empty column contains only nulls.
function DataFrame:is_column_all_null(column)
  local rows = select(1, self:shape())
  return rows > 0 and self:column_null_count(column) == rows
end

-- Returns the first all-null column name, or polars.null.
function DataFrame:first_all_null_column()
  for _, name in ipairs(self:columns()) do
    if self:is_column_all_null(name) then return name end
  end
  return json.null
end

-- Returns the last all-null column name, or polars.null.
function DataFrame:last_all_null_column()
  local columns = self:columns()
  for index = #columns, 1, -1 do
    local name = columns[index]
    if self:is_column_all_null(name) then return name end
  end
  return json.null
end

-- Accepts a column name or a contiguous list of names and checks it against
-- the live frame. The helpers that take an optional subset use this to report
-- typos before Polars sees the SQL, while a nil subset keeps the all-column
-- behavior of the earlier API.
local function subset_columns(frame, value, label)
  if value == nil then
    return nil
  end
  local columns
  if type(value) == "string" then
    columns = { value }
  elseif type(value) == "table" then
    columns = value
  else
    error(label .. " columns must be a column name or a list of names", 3)
  end
  local keys = {}
  for key in pairs(columns) do
    if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
      error(label .. " columns must be a column name or a list of names", 3)
    end
    keys[#keys + 1] = key
  end
  if #keys == 0 then
    error(label .. " columns must not be empty", 3)
  end
  table.sort(keys)
  for index, key in ipairs(keys) do
    if key ~= index then
      error(label .. " columns must be a contiguous list of names", 3)
    end
  end
  local available = {}
  for _, name in ipairs(frame:columns()) do
    available[name] = true
  end
  local seen = {}
  local result = {}
  for index = 1, #keys do
    local name = columns[index]
    if type(name) ~= "string" or name == "" then
      error(label .. " columns entries must be non-empty strings", 3)
    end
    if seen[name] then
      error("duplicate " .. label .. " column '" .. name .. "'", 3)
    end
    seen[name] = true
    if not available[name] then
      error(label .. " column '" .. name ..
        "' is not a column in the DataFrame", 3)
    end
    result[index] = name
  end
  return result
end

local function subset_null_condition(selected)
  local parts = {}
  for _, name in ipairs(selected) do
    parts[#parts + 1] = quote_identifier(name) .. " IS NULL"
  end
  return table.concat(parts, " OR ")
end

-- Keeps rows with a null in any selected column.
function DataFrame:filter_rows_with_nulls_in(columns)
  local selected = subset_columns(self, columns,
    "filter_rows_with_nulls_in")
  if selected == nil then
    error("filter_rows_with_nulls_in columns must be a column name or a list of names", 2)
  end
  return self:sql("SELECT * FROM df WHERE " ..
    subset_null_condition(selected))
end

-- Keeps rows with no nulls in selected columns.
function DataFrame:filter_complete_rows_in(columns)
  local selected = subset_columns(self, columns, "filter_complete_rows_in")
  if selected == nil then
    error("filter_complete_rows_in columns must be a column name or a list of names", 2)
  end
  return self:sql("SELECT * FROM df WHERE NOT (" ..
    subset_null_condition(selected) .. ")")
end

-- Counts rows with a null in any selected column.
function DataFrame:count_rows_with_nulls_in(columns)
  local selected = subset_columns(self, columns,
    "count_rows_with_nulls_in")
  if selected == nil then
    error("count_rows_with_nulls_in columns must be a column name or a list of names", 2)
  end
  return null_row_scalar(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    subset_null_condition(selected))
end

-- Counts rows with no nulls in selected columns.
function DataFrame:count_complete_rows_in(columns)
  return select(1, self:shape()) - self:count_rows_with_nulls_in(columns)
end

-- Returns per-row null counts over selected columns.
function DataFrame:row_null_counts_in(columns)
  local selected = subset_columns(self, columns, "row_null_counts_in")
  if selected == nil then
    error("row_null_counts_in columns must be a column name or a list of names", 2)
  end
  local parts = {}
  for _, name in ipairs(selected) do
    local quoted = quote_identifier(name)
    parts[#parts + 1] = "CASE WHEN " .. quoted ..
      " IS NULL THEN 1 ELSE 0 END"
  end
  local frame = self:sql("SELECT (" .. table.concat(parts, " + ") ..
    ") AS value FROM df")
  local rows = frame:to_table()
  local counts = {}
  for index, row in ipairs(rows) do
    counts[index] = row.value
  end
  frame:close()
  return counts
end

-- Returns the null count of a 1-based row over selected columns.
function DataFrame:row_null_count_in(columns, index)
  checked_row_index(self, index, "row_null_count_in")
  return self:row_null_counts_in(columns)[index]
end

-- Reports whether a 1-based row has a null in selected columns.
function DataFrame:row_has_null_in(columns, index)
  return self:row_null_count_in(columns, index) > 0
end

-- Reports whether a 1-based row has no nulls in selected columns.
function DataFrame:row_is_complete_in(columns, index)
  return self:row_null_count_in(columns, index) == 0
end

-- Returns the first 1-based row index with a null in selected columns.
function DataFrame:first_null_row_in(columns)
  local counts = self:row_null_counts_in(columns)
  for index = 1, #counts do
    if counts[index] > 0 then return index end
  end
  return json.null
end

-- Returns the last 1-based row index with a null in selected columns.
function DataFrame:last_null_row_in(columns)
  local counts = self:row_null_counts_in(columns)
  for index = #counts, 1, -1 do
    if counts[index] > 0 then return index end
  end
  return json.null
end

-- Returns the first 1-based row index complete in selected columns.
function DataFrame:first_complete_row_in(columns)
  local counts = self:row_null_counts_in(columns)
  for index = 1, #counts do
    if counts[index] == 0 then return index end
  end
  return json.null
end

-- Returns the last 1-based row index complete in selected columns.
function DataFrame:last_complete_row_in(columns)
  local counts = self:row_null_counts_in(columns)
  for index = #counts, 1, -1 do
    if counts[index] == 0 then return index end
  end
  return json.null
end

-- Returns 1-based row indexes with a null in selected columns.
function DataFrame:null_row_indices_in(columns)
  local counts = self:row_null_counts_in(columns)
  local indices = {}
  for index = 1, #counts do
    if counts[index] > 0 then indices[#indices + 1] = index end
  end
  return indices
end

-- Returns 1-based row indexes complete in selected columns.
function DataFrame:complete_row_indices_in(columns)
  local counts = self:row_null_counts_in(columns)
  local indices = {}
  for index = 1, #counts do
    if counts[index] == 0 then indices[#indices + 1] = index end
  end
  return indices
end

-- Reports whether selected columns have a complete row.
function DataFrame:has_complete_rows_in(columns)
  return #self:complete_row_indices_in(columns) > 0
end

-- Moves the requested columns to the front in the given order.
function DataFrame:reorder(columns)
  local selected = subset_columns(self, columns, "reorder")
  if selected == nil then
    error("reorder columns must be a column name or a list of names", 2)
  end
  local wanted = {}
  local order = {}
  for _, name in ipairs(selected) do
    wanted[name] = true
    order[#order + 1] = name
  end
  for _, name in ipairs(self:columns()) do
    if not wanted[name] then
      order[#order + 1] = name
    end
  end
  return self:select(order)
end

-- Moves one column to a 1-based position, preserving the others' order.
function DataFrame:move_column(column, index)
  column = column_name_argument(column, "move_column")
  local order = self:columns()
  if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #order then
    error("move_column index must be an integer between 1 and the column count",
      2)
  end
  local position
  for current, name in ipairs(order) do
    if name == column then
      position = current
      break
    end
  end
  if position == nil then
    error("move_column column '" .. column ..
      "' is not a column in the DataFrame", 2)
  end
  table.remove(order, position)
  table.insert(order, index, column)
  return self:select(order)
end

-- Swaps two columns, preserving all other positions.
function DataFrame:swap_columns(left, right)
  left = column_name_argument(left, "swap_columns")
  right = column_name_argument(right, "swap_columns")
  local order = self:columns()
  local left_index
  local right_index
  for index, name in ipairs(order) do
    if name == left then left_index = index end
    if name == right then right_index = index end
  end
  if left_index == nil then
    error("swap_columns column '" .. left ..
      "' is not a column in the DataFrame", 2)
  end
  if right_index == nil then
    error("swap_columns column '" .. right ..
      "' is not a column in the DataFrame", 2)
  end
  order[left_index], order[right_index] = order[right_index], order[left_index]
  return self:select(order)
end

local function affix_columns(self, affix, position, label)
  if type(affix) ~= "string" or affix == "" or affix:find("\0", 1, true) then
    error(label .. " affix must be a non-empty string without NUL", 2)
  end
  local mapping = {}
  for _, name in ipairs(self:columns()) do
    mapping[name] = position == "prefix" and affix .. name or name .. affix
  end
  return self:rename(mapping)
end

-- Prefixes every column name.
function DataFrame:prefix_columns(prefix)
  return affix_columns(self, prefix, "prefix", "prefix_columns")
end

-- Suffixes every column name.
function DataFrame:suffix_columns(suffix)
  return affix_columns(self, suffix, "suffix", "suffix_columns")
end

local function rename_columns_where(frame, transform, label)
  local mapping = {}
  local matched = 0
  for _, name in ipairs(frame:columns()) do
    local renamed = transform(name)
    if renamed ~= name then
      mapping[name] = renamed
      matched = matched + 1
    end
  end
  if matched == 0 then
    error(label .. " matched no columns", 2)
  end
  return frame:rename(mapping)
end

-- Renames every column to uppercase.
function DataFrame:uppercase_columns()
  local mapping = {}
  for _, name in ipairs(self:columns()) do
    mapping[name] = name:upper()
  end
  return self:rename(mapping)
end

-- Renames every column to lowercase.
function DataFrame:lowercase_columns()
  local mapping = {}
  for _, name in ipairs(self:columns()) do
    mapping[name] = name:lower()
  end
  return self:rename(mapping)
end

-- Replaces a column-name prefix, preserving the remainder.
function DataFrame:replace_column_prefix(old, new)
  if type(old) ~= "string" or old == "" then
    error("replace_column_prefix old prefix must be a non-empty string", 2)
  end
  if type(new) ~= "string" or new:find("\0", 1, true) then
    error("replace_column_prefix replacement must be a string without NUL", 2)
  end
  return rename_columns_where(self, function(name)
    if name:sub(1, #old) == old then
      return new .. name:sub(#old + 1)
    end
    return name
  end, "replace_column_prefix")
end

-- Replaces a column-name suffix, preserving the prefix.
function DataFrame:replace_column_suffix(old, new)
  if type(old) ~= "string" or old == "" then
    error("replace_column_suffix old suffix must be a non-empty string", 2)
  end
  if type(new) ~= "string" or new:find("\0", 1, true) then
    error("replace_column_suffix replacement must be a string without NUL", 2)
  end
  return rename_columns_where(self, function(name)
    if #name >= #old and name:sub(-#old) == old then
      return name:sub(1, #name - #old) .. new
    end
    return name
  end, "replace_column_suffix")
end

-- Trims leading and trailing whitespace from every column name.
function DataFrame:trim_column_names()
  return rename_columns_where(self, function(name)
    return name:gsub("^%s+", ""):gsub("%s+$", "")
  end, "trim_column_names")
end

local function column_position_list(frame, indices, label)
  if type(indices) ~= "table" then
    error(label .. " indices must be a non-empty list", 2)
  end
  local keys = {}
  for key in pairs(indices) do
    if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
      error(label .. " indices must be a non-empty contiguous list", 2)
    end
    keys[#keys + 1] = key
  end
  if #keys == 0 then
    error(label .. " indices must not be empty", 2)
  end
  table.sort(keys)
  for index, key in ipairs(keys) do
    if key ~= index then
      error(label .. " indices must be a contiguous list", 2)
    end
  end
  local width = #frame:columns()
  local names = frame:columns()
  local result = {}
  local seen = {}
  for index = 1, #keys do
    local value = indices[index]
    if type(value) ~= "number" or value == 0 or value % 1 ~= 0 then
      error(label .. " entries must be non-zero integers", 2)
    end
    local resolved = value > 0 and value or width + value + 1
    if resolved < 1 or resolved > width then
      error(label .. " position " .. tostring(value) .. " is out of range", 2)
    end
    if seen[resolved] then
      error(label .. " positions must not repeat", 2)
    end
    seen[resolved] = true
    result[index] = names[resolved]
  end
  return result
end

-- Returns the first `n` columns.
function DataFrame:head_columns(n)
  local width = #self:columns()
  if type(n) ~= "number" or n % 1 ~= 0 or n < 1 then
    error("head_columns n must be a positive integer", 2)
  end
  local count = math.min(n, width)
  local names = self:columns()
  local selected = {}
  for index = 1, count do
    selected[index] = names[index]
  end
  return self:select(selected)
end

-- Returns the last `n` columns.
function DataFrame:tail_columns(n)
  local names = self:columns()
  local width = #names
  if type(n) ~= "number" or n % 1 ~= 0 or n < 1 then
    error("tail_columns n must be a positive integer", 2)
  end
  local count = math.min(n, width)
  local selected = {}
  for index = width - count + 1, width do
    selected[#selected + 1] = names[index]
  end
  return self:select(selected)
end

-- Returns a 0-based column slice.
function DataFrame:slice_columns(offset, length)
  local names = self:columns()
  local width = #names
  if type(offset) ~= "number" or offset % 1 ~= 0 or offset < 0 then
    error("slice_columns offset must be a non-negative integer", 2)
  end
  if type(length) ~= "number" or length % 1 ~= 0 or length < 1 then
    error("slice_columns length must be a positive integer", 2)
  end
  if offset >= width then
    error("slice_columns offset is out of range", 2)
  end
  local selected = {}
  local finish = math.min(offset + length, width)
  for index = offset + 1, finish do
    selected[#selected + 1] = names[index]
  end
  return self:select(selected)
end

-- Returns columns at 1-based or negative positions.
function DataFrame:take_columns(indices)
  return self:select(column_position_list(self, indices, "take_columns"))
end

-- Drops columns at 1-based or negative positions.
function DataFrame:drop_columns(indices)
  local dropped = column_position_list(self, indices, "drop_columns")
  local removed = {}
  for _, name in ipairs(dropped) do
    removed[name] = true
  end
  local kept = {}
  for _, name in ipairs(self:columns()) do
    if not removed[name] then
      kept[#kept + 1] = name
    end
  end
  if #kept == 0 then
    error("drop_columns would drop every column", 2)
  end
  return self:select(kept)
end

local UNIQUE_OPTION_KEYS = {
  keep = true,
  maintain_order = true,
}

local UNIQUE_KEEP = {
  first = "first",
  last = "last",
  none = "none",
  any = "any",
}

-- `keep` describes which row survives when a subset repeats, and
-- `maintain_order` defaults to true so first-seen order is stable.
local function unique_options(options)
  if options == nil then
    return "first", true
  end
  if type(options) ~= "table" then
    error("unique options must be a table", 3)
  end
  for key in pairs(options) do
    if not UNIQUE_OPTION_KEYS[key] then
      error("unique options: unknown field '" .. tostring(key) .. "'", 3)
    end
  end
  local keep = options.keep
  if keep == nil then
    keep = "first"
  end
  if type(keep) ~= "string" or keep == "" then
    error("unique keep must be a non-empty string", 3)
  end
  local canonical = UNIQUE_KEEP[keep:lower()]
  if canonical == nil then
    error("unique keep must be one of first, last, none, or any", 3)
  end
  local maintain_order = options.maintain_order
  if maintain_order == nil then
    maintain_order = true
  end
  if type(maintain_order) ~= "boolean" then
    error("unique maintain_order must be a boolean", 3)
  end
  return canonical, maintain_order
end

-- Without a column argument every column participates, matching the earlier
-- `unique()` behavior. A name or contiguous list compares only those columns.
-- `keep` can keep the first or last duplicate or drop every duplicate row.
function DataFrame:unique(columns, options)
  local selected = subset_columns(self, columns, "unique")
  local keep, maintain_order = unique_options(options)
  local names
  local count = 0
  if selected ~= nil then
    count = #selected
    names = ffi.new("const char *[?]", count)
    for index, name in ipairs(selected) do
      names[index - 1] = name
    end
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_unique(self:_require_open(), names, count,
    keep, maintain_order and 1 or 0, err)
  return new_frame(pointer, err)
end

local EXPLODE_OPTION_KEYS = {
  keep_nulls = true,
  empty_as_null = true,
}

-- Null lists and empty lists each become one null row by default; callers can
-- drop either class by turning the matching flag off.
local function explode_options(options)
  if options == nil then
    return true, true
  end
  if type(options) ~= "table" then
    error("explode options must be a table", 3)
  end
  for key in pairs(options) do
    if not EXPLODE_OPTION_KEYS[key] then
      error("explode options: unknown field '" .. tostring(key) .. "'", 3)
    end
  end
  local keep_nulls = options.keep_nulls
  if keep_nulls == nil then
    keep_nulls = true
  end
  if type(keep_nulls) ~= "boolean" then
    error("explode keep_nulls must be a boolean", 3)
  end
  local empty_as_null = options.empty_as_null
  if empty_as_null == nil then
    empty_as_null = true
  end
  if type(empty_as_null) ~= "boolean" then
    error("explode empty_as_null must be a boolean", 3)
  end
  return keep_nulls, empty_as_null
end

-- Flattens list columns into one row per element, repeating the other
-- columns. Every named column must exist and have a list dtype.
function DataFrame:explode(columns, options)
  local selected = subset_columns(self, columns, "explode")
  if selected == nil then
    error("explode columns must be a column name or a list of names", 2)
  end
  local keep_nulls, empty_as_null = explode_options(options)
  local names = ffi.new("const char *[?]", #selected)
  for index, name in ipairs(selected) do
    names[index - 1] = name
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_explode(self:_require_open(), names,
    #selected, keep_nulls and 1 or 0, empty_as_null and 1 or 0, err)
  return new_frame(pointer, err)
end

-- With no argument every column participates, matching the earlier behavior.
-- A name or list limits the null check to those columns; rows with a null in
-- any selected column are dropped and the schema is unchanged.
function DataFrame:drop_nulls(columns)
  local selected = subset_columns(self, columns, "drop_nulls")
  if selected == nil then
    selected = self:columns()
  end
  local conditions = {}
  for _, name in ipairs(selected) do
    conditions[#conditions + 1] = quote_identifier(name) .. " IS NOT NULL"
  end
  return self:sql("SELECT * FROM df WHERE " .. table.concat(conditions, " AND "))
end

-- Formats a Lua scalar as a SQL literal for COALESCE. Strings are escaped by
-- doubling single quotes, booleans use SQL true/false, and numbers must be
-- finite so a typo cannot emit NaN or infinity into the query. `zero` and
-- `one` stay reserved strategy aliases for backward compatibility.
local function fill_null_literal(value)
  if value == nil or value == "zero" then
    return "0"
  end
  if value == "one" then
    return "1"
  end
  if type(value) == "boolean" then
    return value and "true" or "false"
  end
  if type(value) == "number" then
    if value ~= value then
      error("fill_null value must not be NaN", 3)
    end
    if value == math.huge or value == -math.huge then
      error("fill_null value must be finite", 3)
    end
    return string.format("%.17g", value)
  end
  if type(value) == "string" then
    if value:find("\0", 1, true) then
      error("fill_null string must not contain NUL", 3)
    end
    return "'" .. value:gsub("'", "''") .. "'"
  end
  error("fill_null value must be zero, one, a finite number, a string, " ..
    "or a boolean", 3)
end

-- With no columns every column is filled, matching the earlier behavior.
-- A name or list limits the replacement to those columns. The scalar may be a
-- finite number, string, or boolean; `zero` and `one` remain strategy aliases.
function DataFrame:fill_null(value, columns)
  local literal = fill_null_literal(value)
  local selected = subset_columns(self, columns, "fill_null")
  local wanted
  if selected ~= nil then
    wanted = {}
    for _, name in ipairs(selected) do
      wanted[name] = true
    end
  end
  local projections = {}
  for _, name in ipairs(self:columns()) do
    local quoted = quote_identifier(name)
    if wanted == nil or wanted[name] then
      projections[#projections + 1] = "COALESCE(" .. quoted .. ", " ..
        literal .. ") AS " .. quoted
    else
      projections[#projections + 1] = quoted
    end
  end
  return self:sql("SELECT " .. table.concat(projections, ", ") .. " FROM df")
end

local function fill_null_direction(frame, columns, label, method)
  local selected = subset_columns(frame, columns, label)
  local names
  local count = 0
  if selected ~= nil then
    count = #selected
    names = ffi.new("const char *[?]", count)
    for index, name in ipairs(selected) do
      names[index - 1] = name
    end
  end
  local err = ffi.new("char *[1]")
  local pointer = lib[method](frame:_require_open(), names, count, err)
  return new_frame(pointer, err)
end

-- Forward fill carries the previous non-null value into each null. Leading
-- nulls stay null because there is no earlier value to carry.
function DataFrame:fill_null_forward(columns)
  return fill_null_direction(self, columns, "fill_null_forward",
    "pl_dataframe_fill_null_forward")
end

-- Backward fill carries the next non-null value into each null. Trailing
-- nulls stay null because there is no later value to carry.
function DataFrame:fill_null_backward(columns)
  return fill_null_direction(self, columns, "fill_null_backward",
    "pl_dataframe_fill_null_backward")
end

-- NaN is distinct from null: a CSV null or a SQL NULL is left alone, while a
-- floating-point NaN is replaced. Only Float32/Float64 columns can carry NaN;
-- a selected non-float column is simply unchanged.
local function fill_nan_value(value)
  if type(value) ~= "number" or value ~= value or value == math.huge or
      value == -math.huge then
    error("fill_nan value must be a finite number", 3)
  end
  return value
end

-- With no columns every float column is filled. A name or contiguous list
-- limits the replacement to those columns and validates them against the live
-- frame; non-float columns in the subset are ignored.
function DataFrame:fill_nan(value, columns)
  value = fill_nan_value(value)
  local selected = subset_columns(self, columns, "fill_nan")
  local names
  local count = 0
  if selected ~= nil then
    count = #selected
    names = ffi.new("const char *[?]", count)
    for index, name in ipairs(selected) do
      names[index - 1] = name
    end
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_fill_nan(self:_require_open(), value, names,
    count, err)
  return new_frame(pointer, err)
end

-- Drops rows that contain a NaN in any targeted float column. Nulls are kept
-- because they are a separate missing-value state. With no columns every float
-- column participates; a name or contiguous list limits the check.
function DataFrame:drop_nans(columns)
  local selected = subset_columns(self, columns, "drop_nans")
  local names
  local count = 0
  if selected ~= nil then
    count = #selected
    names = ffi.new("const char *[?]", count)
    for index, name in ipairs(selected) do
      names[index - 1] = name
    end
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_drop_nans(self:_require_open(), names, count,
    err)
  return new_frame(pointer, err)
end

-- Positive periods move values toward later rows and insert nulls at the
-- start; negative periods move them toward earlier rows and insert nulls at the
-- end. With no columns every column shifts, matching Polars' DataFrame shift.
function DataFrame:shift(periods, columns)
  if type(periods) ~= "number" or periods % 1 ~= 0 or
      periods < -MAX_SAFE_INTEGER or periods > MAX_SAFE_INTEGER then
    error("shift periods must be an integer", 2)
  end
  local selected = subset_columns(self, columns, "shift")
  local names
  local count = 0
  if selected ~= nil then
    count = #selected
    names = ffi.new("const char *[?]", count)
    for index, name in ipairs(selected) do
      names[index - 1] = name
    end
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_shift(self:_require_open(), periods, names,
    count, err)
  return new_frame(pointer, err)
end

-- Both bounds are inclusive and must be finite. An explicit subset may only
-- name numeric columns; with no columns every numeric column is clipped and
-- string/boolean columns are left unchanged.
function DataFrame:clip(minimum, maximum, columns)
  if type(minimum) ~= "number" or minimum ~= minimum or
      minimum == math.huge or minimum == -math.huge then
    error("clip minimum must be a finite number", 2)
  end
  if type(maximum) ~= "number" or maximum ~= maximum or
      maximum == math.huge or maximum == -math.huge then
    error("clip maximum must be a finite number", 2)
  end
  if minimum > maximum then
    error("clip minimum must not be greater than maximum", 2)
  end
  local selected = subset_columns(self, columns, "clip")
  local names
  local count = 0
  if selected ~= nil then
    count = #selected
    names = ffi.new("const char *[?]", count)
    for index, name in ipairs(selected) do
      names[index - 1] = name
    end
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_clip(self:_require_open(), minimum, maximum,
    names, count, err)
  return new_frame(pointer, err)
end

-- First differences: each numeric value minus the value `periods` rows before
-- it. The first `periods` rows become null. Without columns every numeric
-- column participates; an explicit subset must name numeric columns.
function DataFrame:diff(periods, columns)
  if type(periods) ~= "number" or periods < 1 or periods % 1 ~= 0 or
      periods > MAX_SAFE_INTEGER then
    error("diff periods must be a positive integer", 2)
  end
  local selected = subset_columns(self, columns, "diff")
  local names
  local count = 0
  if selected ~= nil then
    count = #selected
    names = ffi.new("const char *[?]", count)
    for index, name in ipairs(selected) do
      names[index - 1] = name
    end
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_diff(self:_require_open(), periods, names,
    count, err)
  return new_frame(pointer, err)
end

local function cumulative(frame, columns, operation, label)
  local selected = subset_columns(frame, columns, label)
  local names
  local count = 0
  if selected ~= nil then
    count = #selected
    names = ffi.new("const char *[?]", count)
    for index, name in ipairs(selected) do
      names[index - 1] = name
    end
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_cumulative(frame:_require_open(), operation,
    names, count, err)
  return new_frame(pointer, err)
end

-- Running sum over every numeric column or a validated numeric subset.
function DataFrame:cum_sum(columns)
  return cumulative(self, columns, "sum", "cum_sum")
end

-- Running minimum over every numeric column or a validated numeric subset.
function DataFrame:cum_min(columns)
  return cumulative(self, columns, "min", "cum_min")
end

-- Running maximum over every numeric column or a validated numeric subset.
function DataFrame:cum_max(columns)
  return cumulative(self, columns, "max", "cum_max")
end

-- Running count of non-null values over every numeric column or a subset.
function DataFrame:cum_count(columns)
  return cumulative(self, columns, "count", "cum_count")
end

-- Running product over every numeric column or a validated numeric subset.
function DataFrame:cum_prod(columns)
  return cumulative(self, columns, "prod", "cum_prod")
end

-- Positive n keeps rows offset, offset+n, offset+2n, and so on. offset
-- defaults to 0 and is a zero-based row index; an offset past the end returns
-- an empty frame with the same schema.
function DataFrame:gather_every(n, offset)
  if type(n) ~= "number" or n < 1 or n % 1 ~= 0 or n > MAX_SAFE_INTEGER then
    error("gather_every n must be a positive integer", 2)
  end
  offset = offset == nil and 0 or offset
  if type(offset) ~= "number" or offset < 0 or offset % 1 ~= 0 or
      offset > MAX_SAFE_INTEGER then
    error("gather_every offset must be a non-negative integer", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_gather_every(self:_require_open(), n, offset,
    err)
  return new_frame(pointer, err)
end

local function take_index_list(value)
  if type(value) ~= "table" then
    error("take indices must be a non-empty contiguous list of integers", 2)
  end
  local keys = {}
  for key in pairs(value) do
    if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
      error("take indices must be a non-empty contiguous list of integers", 2)
    end
    keys[#keys + 1] = key
  end
  if #keys == 0 then
    error("take indices must not be empty", 2)
  end
  table.sort(keys)
  for index, key in ipairs(keys) do
    if key ~= index then
      error("take indices must be a contiguous list", 2)
    end
  end
  local indices = ffi.new("int64_t[?]", #keys)
  for index = 1, #keys do
    local value_at = value[index]
    if type(value_at) ~= "number" or value_at % 1 ~= 0 or value_at == 0 or
        value_at < -MAX_SAFE_INTEGER or value_at > MAX_SAFE_INTEGER then
      error("take indices entries must be non-zero integers within the safe range", 2)
    end
    -- The Lua surface is 1-based; the bridge receives zero-based positions.
    -- Negative values stay negative and count from the end with -1 as the last.
    indices[index - 1] = value_at > 0 and value_at - 1 or value_at
  end
  return indices, #keys
end

-- Positive indices are 1-based. Negative indices count from the end (-1 is the
-- last row). Order and duplicates are preserved, and every resolved index must
-- be inside the frame.
function DataFrame:take(indices)
  local rows, count = take_index_list(indices)
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_take(self:_require_open(), rows, count, err)
  return new_frame(pointer, err)
end

local function sampling_rng(seed)
  if seed == nil then
    seed = os.time() + math.floor(os.clock() * 1000000)
  end
  if type(seed) ~= "number" or seed % 1 ~= 0 or seed < 0 or
      seed > MAX_SAFE_INTEGER then
    error("sampling seed must be a non-negative integer", 2)
  end
  local state = seed % 2147483646 + 1
  return function(limit)
    state = (state * 48271) % 2147483647
    return (state % limit) + 1
  end
end

local function shuffled_indices(count, rng)
  local indices = {}
  for index = 1, count do
    indices[index] = index
  end
  for index = count, 2, -1 do
    local swap = rng(index)
    indices[index], indices[swap] = indices[swap], indices[index]
  end
  return indices
end

local function take_sampled_rows(frame, indices)
  if #indices == 0 then
    return frame:head(0)
  end
  return frame:take(indices)
end

-- Returns a new frame with all rows shuffled. The optional seed makes the
-- order reproducible.
function DataFrame:shuffle(seed)
  local rows = self:shape()
  local rng = sampling_rng(seed)
  return take_sampled_rows(self, shuffled_indices(rows, rng))
end

-- Returns a new frame with `n` rows sampled without replacement.
function DataFrame:sample(n, seed)
  local rows = self:shape()
  if type(n) ~= "number" or n % 1 ~= 0 or n < 0 or n > rows then
    error("sample n must be an integer between 0 and the row count", 2)
  end
  local rng = sampling_rng(seed)
  if n == 0 then
    return self:head(0)
  end
  local indices = shuffled_indices(rows, rng)
  local chosen = {}
  for index = 1, n do
    chosen[index] = indices[index]
  end
  return self:take(chosen)
end

-- Returns a new frame with floor(row_count * fraction) sampled rows.
function DataFrame:sample_frac(fraction, seed)
  if type(fraction) ~= "number" or fraction ~= fraction or
      fraction < 0 or fraction > 1 then
    error("sample_frac fraction must be a finite number between 0 and 1", 2)
  end
  local rows = self:shape()
  return self:sample(math.floor(rows * fraction), seed)
end

-- Returns a new frame of `n` rows sampled with replacement.
function DataFrame:bootstrap(n, seed)
  local rows = self:shape()
  if type(n) ~= "number" or n % 1 ~= 0 or n < 0 then
    error("bootstrap n must be a non-negative integer", 2)
  end
  if n > 0 and rows == 0 then
    error("bootstrap requires a non-empty frame", 2)
  end
  local rng = sampling_rng(seed)
  if n == 0 then
    return self:head(0)
  end
  local indices = {}
  for index = 1, n do
    indices[index] = rng(rows)
  end
  return self:take(indices)
end

-- Splits rows into training and test frames using floor(row_count * ratio).
function DataFrame:train_test_split(ratio, seed)
  if type(ratio) ~= "number" or ratio ~= ratio or ratio < 0 or ratio > 1 then
    error("train_test_split ratio must be a finite number between 0 and 1", 2)
  end
  local rows = self:shape()
  local rng = sampling_rng(seed)
  local indices = shuffled_indices(rows, rng)
  local train_count = math.floor(rows * ratio)
  local train = {}
  local test = {}
  for index, value in ipairs(indices) do
    if index <= train_count then
      train[#train + 1] = value
    else
      test[#test + 1] = value
    end
  end
  return take_sampled_rows(self, train), take_sampled_rows(self, test)
end

-- Splits rows at a 0-based boundary into two frames.
function DataFrame:split_at(index)
  local rows = self:shape()
  if type(index) ~= "number" or index % 1 ~= 0 or index < 0 or index > rows then
    error("split_at index must be an integer between 0 and the row count", 2)
  end
  local before = {}
  local after = {}
  for row = 1, index do
    before[#before + 1] = row
  end
  for row = index + 1, rows do
    after[#after + 1] = row
  end
  return take_sampled_rows(self, before), take_sampled_rows(self, after)
end

-- Splits rows into consecutive frames of at most `size` rows.
function DataFrame:chunks(size)
  if type(size) ~= "number" or size % 1 ~= 0 or size < 1 then
    error("chunks size must be a positive integer", 2)
  end
  local rows = self:shape()
  local result = {}
  for start = 1, rows, size do
    local finish = math.min(start + size - 1, rows)
    local indices = {}
    for row = start, finish do
      indices[#indices + 1] = row
    end
    result[#result + 1] = self:take(indices)
  end
  return result
end

-- Splits shuffled rows into frames using a list of fractions summing to one.
function DataFrame:random_split(ratios, seed)
  if type(ratios) ~= "table" then
    error("random_split ratios must be a non-empty list", 2)
  end
  local keys = {}
  for key in pairs(ratios) do
    if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
      error("random_split ratios must be a contiguous list", 2)
    end
    keys[#keys + 1] = key
  end
  if #keys == 0 then
    error("random_split ratios must not be empty", 2)
  end
  table.sort(keys)
  for index, key in ipairs(keys) do
    if key ~= index then
      error("random_split ratios must be a contiguous list", 2)
    end
  end
  local parts = {}
  for index = 1, #keys do
    parts[index] = ratios[index]
  end
  local total = 0
  for _, ratio in ipairs(parts) do
    if type(ratio) ~= "number" or ratio ~= ratio or ratio < 0 or ratio > 1 then
      error("random_split ratios must be finite numbers between 0 and 1", 2)
    end
    total = total + ratio
  end
  if math.abs(total - 1) > 1e-9 then
    error("random_split ratios must sum to 1", 2)
  end
  local rows = self:shape()
  local rng = sampling_rng(seed)
  local indices = shuffled_indices(rows, rng)
  local result = {}
  local position = 1
  local boundary = 0
  local cumulative = 0
  for index, ratio in ipairs(parts) do
    cumulative = cumulative + ratio
    local next_boundary
    if index == #parts then
      next_boundary = rows
    else
      next_boundary = math.floor(rows * cumulative + 1e-9)
    end
    local count = next_boundary - boundary
    local chosen = {}
    for offset = 0, count - 1 do
      chosen[#chosen + 1] = indices[position + offset]
    end
    result[index] = take_sampled_rows(self, chosen)
    position = position + count
    boundary = next_boundary
  end
  return result
end

local function resolved_row_index(frame, index, label)
  if type(index) ~= "number" or index == 0 or index % 1 ~= 0 then
    error(label .. " index must be a non-zero integer", 2)
  end
  local rows = select(1, frame:shape())
  local resolved = index > 0 and index or rows + index + 1
  if resolved < 1 or resolved > rows then
    error(label .. " index is out of range", 2)
  end
  return resolved, rows
end

-- Returns a one-row frame at a 1-based or negative position.
function DataFrame:row(index)
  local resolved = resolved_row_index(self, index, "row")
  return self:take({ resolved })
end

-- Returns one row as a table keyed by column name.
function DataFrame:row_values(index)
  local selected = self:row(index)
  local rows = selected:to_table()
  selected:close()
  return rows[1]
end

-- Returns one row as an array in column order.
function DataFrame:row_array(index)
  local values = self:row_values(index)
  local result = {}
  for position, name in ipairs(self:columns()) do
    result[position] = values[name]
  end
  return result
end

-- Returns the first row as a keyed table, or nil when empty.
function DataFrame:first_row_values()
  if select(1, self:shape()) == 0 then
    return nil
  end
  return self:row_values(1)
end

-- Returns the last row as a keyed table, or nil when empty.
function DataFrame:last_row_values()
  if select(1, self:shape()) == 0 then
    return nil
  end
  return self:row_values(-1)
end

-- Returns one cell at a 1-based or negative row position.
function DataFrame:cell(row, column)
  column = column_name_argument(column, "cell")
  if self:schema()[column] == nil then
    error("cell column '" .. column ..
      "' is not a column in the DataFrame", 2)
  end
  local values = self:row_values(row)
  return values[column]
end

-- Returns a frame without one 1-based or negative row.
function DataFrame:drop_row(index)
  local resolved, rows = resolved_row_index(self, index, "drop_row")
  local kept = {}
  for row = 1, rows do
    if row ~= resolved then
      kept[#kept + 1] = row
    end
  end
  return take_sampled_rows(self, kept)
end

-- Duplicates one row immediately after its position.
function DataFrame:duplicate_row(index)
  local resolved, rows = resolved_row_index(self, index, "duplicate_row")
  local indices = {}
  for row = 1, rows do
    indices[#indices + 1] = row
    if row == resolved then
      indices[#indices + 1] = row
    end
  end
  return self:take(indices)
end

-- Drops the first `n` rows.
function DataFrame:drop_first(n)
  if type(n) ~= "number" or n % 1 ~= 0 or n < 0 then
    error("drop_first n must be a non-negative integer", 2)
  end
  local rows = select(1, self:shape())
  local indices = {}
  for row = n + 1, rows do
    indices[#indices + 1] = row
  end
  return take_sampled_rows(self, indices)
end

-- Drops the last `n` rows.
function DataFrame:drop_last(n)
  if type(n) ~= "number" or n % 1 ~= 0 or n < 0 then
    error("drop_last n must be a non-negative integer", 2)
  end
  local rows = select(1, self:shape())
  local keep = math.max(rows - n, 0)
  local indices = {}
  for row = 1, keep do
    indices[#indices + 1] = row
  end
  return take_sampled_rows(self, indices)
end

-- Appends a Boolean row mask that is true when any column in the row is null.
-- The marker goes after the existing columns and does not change the input.
function DataFrame:null_mask(name)
  name = name == nil and "has_nulls" or name
  if type(name) ~= "string" or name == "" then
    error("null_mask name must be a non-empty string", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_null_mask(self:_require_open(), name, err)
  return new_frame(pointer, err)
end

-- Expands struct columns into field columns. With no columns every struct
-- column is expanded; separator optionally prefixes the field names.
function DataFrame:unnest(columns, separator)
  local selected = subset_columns(self, columns, "unnest")
  local names
  local count = 0
  if selected ~= nil then
    count = #selected
    names = ffi.new("const char *[?]", count)
    for index, name in ipairs(selected) do
      names[index - 1] = name
    end
  end
  if separator ~= nil and type(separator) ~= "string" then
    error("unnest separator must be a string", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_unnest(self:_require_open(), names, count,
    separator, err)
  return new_frame(pointer, err)
end

-- The marker is appended after the existing columns. It is true when the
-- complete row value repeats, and false for a row that occurs once.
function DataFrame:is_duplicated(name)
  name = name == nil and "duplicated" or name
  if type(name) ~= "string" or name == "" then
    error("is_duplicated name must be a non-empty string", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_is_duplicated(self:_require_open(), name, err)
  return new_frame(pointer, err)
end

-- The inverse of is_duplicated: true marks rows whose full value occurs once.
function DataFrame:is_unique(name)
  name = name == nil and "unique" or name
  if type(name) ~= "string" or name == "" then
    error("is_unique name must be a non-empty string", 2)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_is_unique(self:_require_open(), name, err)
  return new_frame(pointer, err)
end

local VALUE_COUNT_OPTION_KEYS = {
  sort = true,
  name = true,
}

-- `sort` defaults to true, matching Polars value_counts. The count column can
-- be renamed, but it must not collide with one of the grouping keys because
-- the result is built from a single SELECT.
local function value_count_options(options)
  if options == nil then
    return true, "count"
  end
  if type(options) ~= "table" then
    error("value_counts options must be a table", 3)
  end
  for key in pairs(options) do
    if not VALUE_COUNT_OPTION_KEYS[key] then
      error("value_counts options: unknown field '" .. tostring(key) .. "'", 3)
    end
  end
  local sort = options.sort
  if sort == nil then
    sort = true
  end
  if type(sort) ~= "boolean" then
    error("value_counts sort must be a boolean", 3)
  end
  local name = options.name
  if name == nil then
    name = "count"
  end
  if type(name) ~= "string" or name == "" then
    error("value_counts name must be a non-empty string", 3)
  end
  return sort, name
end

-- Counts the distinct combinations of the requested key columns. The count is
-- appended after the keys and sorted descending by count when `sort` is true;
-- ties are ordered by the key columns so repeated calls are deterministic.
function DataFrame:value_counts(columns, options)
  local keys = subset_columns(self, columns, "value_counts")
  if keys == nil then
    error("value_counts columns must be a column name or a list of names", 2)
  end
  local sort, name = value_count_options(options)
  local quoted = {}
  local grouped = {}
  for _, key in ipairs(keys) do
    local identifier = quote_identifier(key)
    quoted[#quoted + 1] = identifier
    grouped[key] = true
  end
  if grouped[name] then
    error("value_counts name '" .. name ..
      "' collides with a grouping column", 2)
  end
  local count = quote_identifier(name)
  local query = "SELECT " .. table.concat(quoted, ", ") ..
    ", COUNT(*) AS " .. count .. " FROM df GROUP BY " ..
    table.concat(quoted, ", ")
  if sort then
    local order = { count .. " DESC" }
    for _, identifier in ipairs(quoted) do
      order[#order + 1] = identifier .. " ASC"
    end
    query = query .. " ORDER BY " .. table.concat(order, ", ")
  end
  return self:sql(query)
end

local function query_value(frame, query)
  local result = frame:sql(query)
  local rows = result:to_table()
  local value = rows[1] and rows[1].value or json.null
  result:close()
  return value
end

local function aggregate_value(frame, column, function_name, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local selected = subset_columns(frame, column, label)
  local query = "SELECT " .. function_name .. "(" ..
    quote_identifier(selected[1]) .. ") AS value FROM df"
  return query_value(frame, query)
end

local function sql_scalar_literal(value, label)
  if type(value) == "boolean" then
    return value and "true" or "false"
  end
  if type(value) == "number" then
    if value ~= value or value == math.huge or value == -math.huge then
      error(label .. " must be a finite number", 2)
    end
    return string.format("%.17g", value)
  end
  if type(value) == "string" then
    if value:find("\0", 1, true) then
      error(label .. " string must not contain NUL", 2)
    end
    return "'" .. value:gsub("'", "''") .. "'"
  end
  error(label .. " must be a finite number, string, or boolean", 2)
end

local function scalar_value_list(values, label)
  if type(values) ~= "table" then
    error(label .. " values must be a non-empty list", 2)
  end
  local keys = {}
  for key in pairs(values) do
    if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
      error(label .. " values must be a non-empty contiguous list", 2)
    end
    keys[#keys + 1] = key
  end
  if #keys == 0 then
    error(label .. " values must not be empty", 2)
  end
  table.sort(keys)
  for index, key in ipairs(keys) do
    if key ~= index then
      error(label .. " values must be a contiguous list", 2)
    end
  end
  local result = {}
  for index = 1, #keys do
    result[index] = values[index]
  end
  return result
end

local function boolean_column_name(frame, column, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local selected = subset_columns(frame, column, label)
  local name = selected[1]
  if frame:schema()[name] ~= "bool" then
    error(label .. " column must have bool dtype", 2)
  end
  return name
end

local function numeric_column_name(frame, column, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local selected = subset_columns(frame, column, label)
  local name = selected[1]
  local dtype = frame:schema()[name]
  if type(dtype) ~= "string" or not dtype:match("^[iuf]%d+$") then
    error(label .. " column must be numeric", 2)
  end
  return name
end

local function selected_numeric_columns(frame, columns, label)
  local selected = subset_columns(frame, columns, label)
  if selected == nil then
    error(label .. " columns must be a column name or a list of names", 2)
  end
  local schema = frame:schema()
  for _, name in ipairs(selected) do
    local dtype = schema[name]
    if type(dtype) ~= "string" or not dtype:match("^[iuf]%d+$") then
      error(label .. " column '" .. name .. "' must be numeric", 2)
    end
  end
  return selected
end

local function fill_null_aggregate(frame, columns, function_name, label)
  local selected = selected_numeric_columns(frame, columns, label)
  local wanted = {}
  for _, name in ipairs(selected) do
    wanted[name] = true
  end
  local projections = {}
  for _, name in ipairs(frame:columns()) do
    local quoted = quote_identifier(name)
    if wanted[name] then
      projections[#projections + 1] = "COALESCE(" .. quoted .. ", " ..
        function_name .. "(" .. quoted .. ") OVER ()) AS " .. quoted
    else
      projections[#projections + 1] = quoted
    end
  end
  return frame:sql("SELECT " .. table.concat(projections, ", ") .. " FROM df")
end

-- Replaces nulls in numeric columns with the column mean.
function DataFrame:fill_null_mean(columns)
  return fill_null_aggregate(self, columns, "AVG", "fill_null_mean")
end

-- Replaces nulls in numeric columns with the column median.
function DataFrame:fill_null_median(columns)
  return fill_null_aggregate(self, columns, "MEDIAN", "fill_null_median")
end

-- Replaces nulls in numeric columns with the column minimum.
function DataFrame:fill_null_min(columns)
  return fill_null_aggregate(self, columns, "MIN", "fill_null_min")
end

-- Replaces nulls in numeric columns with the column maximum.
function DataFrame:fill_null_max(columns)
  return fill_null_aggregate(self, columns, "MAX", "fill_null_max")
end

local function fill_null_window(frame, columns, function_name, label)
  local selected = subset_columns(frame, columns, label)
  if selected == nil then
    error(label .. " columns must be a column name or a list of names", 2)
  end
  local wanted = {}
  for _, name in ipairs(selected) do wanted[name] = true end
  local projections = {}
  for _, name in ipairs(frame:columns()) do
    local quoted = quote_identifier(name)
    if wanted[name] then
      projections[#projections + 1] = "COALESCE(" .. quoted .. ", " ..
        function_name .. "(" .. quoted .. ") OVER ()) AS " .. quoted
    else
      projections[#projections + 1] = quoted
    end
  end
  return frame:sql("SELECT " .. table.concat(projections, ", ") .. " FROM df")
end

-- Replaces nulls with the column's first non-null value.
function DataFrame:fill_null_first(columns)
  return fill_null_window(self, columns, "FIRST", "fill_null_first")
end

-- Replaces nulls with the column's last non-null value.
function DataFrame:fill_null_last(columns)
  return fill_null_window(self, columns, "LAST", "fill_null_last")
end

local function fill_null_literal(frame, columns, expected, literal, label)
  local selected = subset_columns(frame, columns, label)
  if selected == nil then
    error(label .. " columns must be a column name or a list of names", 2)
  end
  local schema = frame:schema()
  for _, name in ipairs(selected) do
    local dtype = schema[name]
    local ok = expected == "numeric" and type(dtype) == "string" and
      dtype:match("^[iuf]%d+$") ~= nil or dtype == expected
    if not ok then
      error(label .. " column '" .. name .. "' must have " .. expected ..
        " dtype", 2)
    end
  end
  local wanted = {}
  for _, name in ipairs(selected) do wanted[name] = true end
  local projections = {}
  for _, name in ipairs(frame:columns()) do
    local quoted = quote_identifier(name)
    if wanted[name] then
      projections[#projections + 1] = "COALESCE(" .. quoted .. ", " ..
        literal .. ") AS " .. quoted
    else
      projections[#projections + 1] = quoted
    end
  end
  return frame:sql("SELECT " .. table.concat(projections, ", ") .. " FROM df")
end

-- Replaces nulls in numeric columns with zero.
function DataFrame:fill_null_zero(columns)
  return fill_null_literal(self, columns, "numeric", "0", "fill_null_zero")
end

-- Replaces nulls in string columns with an empty string.
function DataFrame:fill_null_empty_string(columns)
  return fill_null_literal(self, columns, "str", "''",
    "fill_null_empty_string")
end

-- Replaces nulls in bool columns with false.
function DataFrame:fill_null_false(columns)
  return fill_null_literal(self, columns, "bool", "false", "fill_null_false")
end

-- Replaces nulls in selected columns with each column's most frequent value.
function DataFrame:fill_null_mode(columns)
  local selected = subset_columns(self, columns, "fill_null_mode")
  if selected == nil then
    error("fill_null_mode columns must be a column name or a list of names", 2)
  end
  local schema = self:schema()
  local modes = {}
  local wanted = {}
  local count_name = "__lua_polars_mode_count"
  while schema[count_name] ~= nil do
    count_name = "_" .. count_name
  end
  for _, name in ipairs(selected) do
    local dtype = schema[name]
    local supported = dtype == "bool" or dtype == "str" or
      (type(dtype) == "string" and dtype:match("^[iuf]%d+$") ~= nil)
    if not supported then
      error("fill_null_mode column '" .. name ..
        "' must be numeric, string, or boolean", 2)
    end
    local counts = self:value_counts(name, { sort = true, name = count_name })
    local rows = counts:to_table()
    local mode = rows[1] and rows[1][name] or json.null
    counts:close()
    modes[name] = mode
    wanted[name] = true
  end
  local projections = {}
  for _, name in ipairs(self:columns()) do
    local quoted = quote_identifier(name)
    if wanted[name] and modes[name] ~= json.null then
      local literal = sql_scalar_literal(modes[name],
        "fill_null_mode value for '" .. name .. "'")
      projections[#projections + 1] = "CASE WHEN " .. quoted ..
        " IS NULL THEN " .. literal .. " ELSE " .. quoted .. " END AS " ..
        quoted
    else
      projections[#projections + 1] = quoted
    end
  end
  return self:sql("SELECT " .. table.concat(projections, ", ") .. " FROM df")
end

local function temporal_column_name(frame, column, label, datetime_only)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local selected = subset_columns(frame, column, label)
  local name = selected[1]
  local dtype = frame:schema()[name]
  local is_date = dtype == "date"
  local is_datetime = type(dtype) == "string" and dtype:match("^datetime") ~= nil
  if not (is_date or is_datetime) or (datetime_only and not is_datetime) then
    error(label .. " column must have " ..
      (datetime_only and "datetime" or "date or datetime") .. " dtype", 2)
  end
  return name
end

-- Scalar sum of a numeric column; null when no values are present.
function DataFrame:sum(column)
  return aggregate_value(self, column, "SUM", "sum")
end

local function sum_expression(self, column, expression, label)
  local source = numeric_column_name(self, column, label)
  return query_value(self, "SELECT " .. expression(quote_identifier(source)) ..
    " AS value FROM df")
end

-- Scalar sum of positive values; nulls and non-positive values contribute 0.
function DataFrame:sum_positive(column)
  return sum_expression(self, column, function(quoted)
    return "SUM(CASE WHEN " .. quoted .. " > 0 THEN " .. quoted ..
      " ELSE 0 END)"
  end, "sum_positive")
end

-- Scalar sum of negative values; nulls and non-negative values contribute 0.
function DataFrame:sum_negative(column)
  return sum_expression(self, column, function(quoted)
    return "SUM(CASE WHEN " .. quoted .. " < 0 THEN " .. quoted ..
      " ELSE 0 END)"
  end, "sum_negative")
end

-- Scalar sum of absolute numeric values.
function DataFrame:sum_abs(column)
  return sum_expression(self, column, function(quoted)
    return "SUM(ABS(" .. quoted .. "))"
  end, "sum_abs")
end

local function sum_parity(self, column, remainder, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  return query_value(self, "SELECT SUM(CASE WHEN " .. quote_identifier(source) ..
    " % 2 " .. remainder .. " THEN " .. quote_identifier(source) ..
    " ELSE 0 END) AS value FROM df")
end

-- Scalar sum of even integer values.
function DataFrame:sum_even(column)
  return sum_parity(self, column, "= 0", "sum_even")
end

-- Scalar sum of odd integer values.
function DataFrame:sum_odd(column)
  return sum_parity(self, column, "<> 0", "sum_odd")
end

local function conditional_aggregate(self, column, function_name, condition,
    label)
  local source = numeric_column_name(self, column, label)
  local quoted = quote_identifier(source)
  return query_value(self, "SELECT " .. function_name .. "(CASE WHEN " ..
    condition(quoted) .. " THEN " .. quoted .. " END) AS value FROM df")
end

-- Scalar sum of values strictly above a finite threshold.
function DataFrame:sum_above(column, threshold)
  local bound = sql_scalar_literal(threshold, "sum_above threshold")
  return conditional_aggregate(self, column, "SUM", function(quoted)
    return quoted .. " > " .. bound
  end, "sum_above")
end

-- Scalar sum of values strictly below a finite threshold.
function DataFrame:sum_below(column, threshold)
  local bound = sql_scalar_literal(threshold, "sum_below threshold")
  return conditional_aggregate(self, column, "SUM", function(quoted)
    return quoted .. " < " .. bound
  end, "sum_below")
end

local function threshold_range(lower, upper, label)
  local low = sql_scalar_literal(lower, label .. " lower")
  local high = sql_scalar_literal(upper, label .. " upper")
  if lower > upper then
    error(label .. " lower must not exceed upper", 2)
  end
  return low, high
end

-- Scalar sum of values within an inclusive finite range.
function DataFrame:sum_between(column, lower, upper)
  local low, high = threshold_range(lower, upper, "sum_between")
  return conditional_aggregate(self, column, "SUM", function(quoted)
    return quoted .. " BETWEEN " .. low .. " AND " .. high
  end, "sum_between")
end

-- Scalar mean of values strictly above a finite threshold.
function DataFrame:mean_above(column, threshold)
  local bound = sql_scalar_literal(threshold, "mean_above threshold")
  return conditional_aggregate(self, column, "AVG", function(quoted)
    return quoted .. " > " .. bound
  end, "mean_above")
end

-- Scalar mean of values within an inclusive finite range.
function DataFrame:mean_between(column, lower, upper)
  local low, high = threshold_range(lower, upper, "mean_between")
  return conditional_aggregate(self, column, "AVG", function(quoted)
    return quoted .. " BETWEEN " .. low .. " AND " .. high
  end, "mean_between")
end

-- Scalar count of values strictly above a finite threshold.
function DataFrame:count_above(column, threshold)
  local bound = sql_scalar_literal(threshold, "count_above threshold")
  return conditional_aggregate(self, column, "COUNT", function(quoted)
    return quoted .. " > " .. bound
  end, "count_above")
end

-- Scalar count of values strictly below a finite threshold.
function DataFrame:count_below(column, threshold)
  local bound = sql_scalar_literal(threshold, "count_below threshold")
  return conditional_aggregate(self, column, "COUNT", function(quoted)
    return quoted .. " < " .. bound
  end, "count_below")
end

-- Scalar count of values within an inclusive finite range.
function DataFrame:count_between(column, lower, upper)
  local low, high = threshold_range(lower, upper, "count_between")
  return conditional_aggregate(self, column, "COUNT", function(quoted)
    return quoted .. " BETWEEN " .. low .. " AND " .. high
  end, "count_between")
end

-- Reports whether any value falls within an inclusive finite range.
function DataFrame:has_between(column, lower, upper)
  return self:count_between(column, lower, upper) > 0
end

-- Scalar count of values outside an inclusive finite range.
function DataFrame:count_not_between(column, lower, upper)
  local low, high = threshold_range(lower, upper, "count_not_between")
  return conditional_aggregate(self, column, "COUNT", function(quoted)
    return quoted .. " NOT BETWEEN " .. low .. " AND " .. high
  end, "count_not_between")
end

-- Reports whether any value falls outside an inclusive finite range.
function DataFrame:has_not_between(column, lower, upper)
  return self:count_not_between(column, lower, upper) > 0
end

-- Scalar minimum of values strictly above a finite threshold.
function DataFrame:min_above(column, threshold)
  local bound = sql_scalar_literal(threshold, "min_above threshold")
  return conditional_aggregate(self, column, "MIN", function(quoted)
    return quoted .. " > " .. bound
  end, "min_above")
end

-- Scalar maximum of values within an inclusive finite range.
function DataFrame:max_between(column, lower, upper)
  local low, high = threshold_range(lower, upper, "max_between")
  return conditional_aggregate(self, column, "MAX", function(quoted)
    return quoted .. " BETWEEN " .. low .. " AND " .. high
  end, "max_between")
end

-- Sample standard deviation of values above a finite threshold.
function DataFrame:std_above(column, threshold)
  local bound = sql_scalar_literal(threshold, "std_above threshold")
  return conditional_aggregate(self, column, "STDDEV", function(quoted)
    return quoted .. " > " .. bound
  end, "std_above")
end

-- Sample standard deviation of values in an inclusive finite range.
function DataFrame:std_between(column, lower, upper)
  local low, high = threshold_range(lower, upper, "std_between")
  return conditional_aggregate(self, column, "STDDEV", function(quoted)
    return quoted .. " BETWEEN " .. low .. " AND " .. high
  end, "std_between")
end

-- Sample variance of values above a finite threshold.
function DataFrame:var_above(column, threshold)
  local bound = sql_scalar_literal(threshold, "var_above threshold")
  return conditional_aggregate(self, column, "VARIANCE", function(quoted)
    return quoted .. " > " .. bound
  end, "var_above")
end

-- Sample variance of values in an inclusive finite range.
function DataFrame:var_between(column, lower, upper)
  local low, high = threshold_range(lower, upper, "var_between")
  return conditional_aggregate(self, column, "VARIANCE", function(quoted)
    return quoted .. " BETWEEN " .. low .. " AND " .. high
  end, "var_between")
end

-- Median of values within an inclusive finite range.
function DataFrame:median_between(column, lower, upper)
  local low, high = threshold_range(lower, upper, "median_between")
  return conditional_aggregate(self, column, "MEDIAN", function(quoted)
    return quoted .. " BETWEEN " .. low .. " AND " .. high
  end, "median_between")
end

local function mean_expression(self, column, expression, label)
  local source = numeric_column_name(self, column, label)
  return query_value(self, "SELECT " .. expression(quote_identifier(source)) ..
    " AS value FROM df")
end

-- Scalar mean of positive values; null when none are present.
function DataFrame:mean_positive(column)
  return mean_expression(self, column, function(quoted)
    return "AVG(CASE WHEN " .. quoted .. " > 0 THEN " .. quoted .. " END)"
  end, "mean_positive")
end

-- Scalar mean of negative values; null when none are present.
function DataFrame:mean_negative(column)
  return mean_expression(self, column, function(quoted)
    return "AVG(CASE WHEN " .. quoted .. " < 0 THEN " .. quoted .. " END)"
  end, "mean_negative")
end

-- Scalar mean of absolute numeric values.
function DataFrame:mean_abs(column)
  return mean_expression(self, column, function(quoted)
    return "AVG(ABS(" .. quoted .. "))"
  end, "mean_abs")
end

local function mean_parity(self, column, remainder, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  return query_value(self, "SELECT AVG(CASE WHEN " ..
    quote_identifier(source) .. " % 2 " .. remainder .. " THEN " ..
    quote_identifier(source) .. " END) AS value FROM df")
end

-- Scalar mean of even integer values; null when none are present.
function DataFrame:mean_even(column)
  return mean_parity(self, column, "= 0", "mean_even")
end

-- Scalar mean of odd integer values; null when none are present.
function DataFrame:mean_odd(column)
  return mean_parity(self, column, "<> 0", "mean_odd")
end

local function extreme_expression(self, column, expression, label)
  local source = numeric_column_name(self, column, label)
  return query_value(self, "SELECT " .. expression(quote_identifier(source)) ..
    " AS value FROM df")
end

-- Scalar minimum positive value; null when none are present.
function DataFrame:min_positive(column)
  return extreme_expression(self, column, function(quoted)
    return "MIN(CASE WHEN " .. quoted .. " > 0 THEN " .. quoted .. " END)"
  end, "min_positive")
end

-- Scalar maximum positive value; null when none are present.
function DataFrame:max_positive(column)
  return extreme_expression(self, column, function(quoted)
    return "MAX(CASE WHEN " .. quoted .. " > 0 THEN " .. quoted .. " END)"
  end, "max_positive")
end

-- Scalar minimum negative value; null when none are present.
function DataFrame:min_negative(column)
  return extreme_expression(self, column, function(quoted)
    return "MIN(CASE WHEN " .. quoted .. " < 0 THEN " .. quoted .. " END)"
  end, "min_negative")
end

-- Scalar maximum negative value; null when none are present.
function DataFrame:max_negative(column)
  return extreme_expression(self, column, function(quoted)
    return "MAX(CASE WHEN " .. quoted .. " < 0 THEN " .. quoted .. " END)"
  end, "max_negative")
end

-- Scalar minimum absolute value; null when no values are present.
function DataFrame:min_abs(column)
  return extreme_expression(self, column, function(quoted)
    return "MIN(ABS(" .. quoted .. "))"
  end, "min_abs")
end

-- Scalar mean of a numeric column; null when no values are present.
function DataFrame:mean(column)
  return aggregate_value(self, column, "AVG", "mean")
end

-- Scalar minimum of an orderable column; null when no values are present.
function DataFrame:min(column)
  return aggregate_value(self, column, "MIN", "min")
end

-- Scalar maximum of an orderable column; null when no values are present.
function DataFrame:max(column)
  return aggregate_value(self, column, "MAX", "max")
end

-- Row count with no argument, or non-null count for one column.
function DataFrame:count(column)
  if column == nil then
    return query_value(self, "SELECT COUNT(*) AS value FROM df")
  end
  if type(column) ~= "string" or column == "" then
    error("count column must be a non-empty string", 2)
  end
  local selected = subset_columns(self, column, "count")
  return query_value(self, "SELECT COUNT(" ..
    quote_identifier(selected[1]) .. ") AS value FROM df")
end

-- Sample standard deviation of a numeric column; null when no values exist.
function DataFrame:std(column)
  return aggregate_value(self, column, "STDDEV", "std")
end

-- Sample variance of a numeric column; null when no values exist.
function DataFrame:var(column)
  return aggregate_value(self, column, "VARIANCE", "var")
end

local function deviation_expression(self, column, function_name, expression,
    label)
  local source = numeric_column_name(self, column, label)
  return query_value(self, "SELECT " .. function_name .. "(" ..
    expression(quote_identifier(source)) .. ") AS value FROM df")
end

-- Sample standard deviation of positive values.
function DataFrame:std_positive(column)
  return deviation_expression(self, column, "STDDEV", function(quoted)
    return "CASE WHEN " .. quoted .. " > 0 THEN " .. quoted .. " END"
  end, "std_positive")
end

-- Sample variance of positive values.
function DataFrame:var_positive(column)
  return deviation_expression(self, column, "VARIANCE", function(quoted)
    return "CASE WHEN " .. quoted .. " > 0 THEN " .. quoted .. " END"
  end, "var_positive")
end

-- Sample standard deviation of negative values.
function DataFrame:std_negative(column)
  return deviation_expression(self, column, "STDDEV", function(quoted)
    return "CASE WHEN " .. quoted .. " < 0 THEN " .. quoted .. " END"
  end, "std_negative")
end

-- Sample variance of negative values.
function DataFrame:var_negative(column)
  return deviation_expression(self, column, "VARIANCE", function(quoted)
    return "CASE WHEN " .. quoted .. " < 0 THEN " .. quoted .. " END"
  end, "var_negative")
end

-- Sample standard deviation of absolute values.
function DataFrame:std_abs(column)
  return deviation_expression(self, column, "STDDEV", function(quoted)
    return "ABS(" .. quoted .. ")"
  end, "std_abs")
end

local function median_expression(self, column, expression, label)
  local source = numeric_column_name(self, column, label)
  return query_value(self, "SELECT " .. expression(quote_identifier(source)) ..
    " AS value FROM df")
end

-- Median of positive values; null when none are present.
function DataFrame:median_positive(column)
  return median_expression(self, column, function(quoted)
    return "MEDIAN(CASE WHEN " .. quoted .. " > 0 THEN " .. quoted .. " END)"
  end, "median_positive")
end

-- Median of negative values; null when none are present.
function DataFrame:median_negative(column)
  return median_expression(self, column, function(quoted)
    return "MEDIAN(CASE WHEN " .. quoted .. " < 0 THEN " .. quoted .. " END)"
  end, "median_negative")
end

-- Median of absolute values; null when no values are present.
function DataFrame:median_abs(column)
  return median_expression(self, column, function(quoted)
    return "MEDIAN(ABS(" .. quoted .. "))"
  end, "median_abs")
end

local function median_parity(self, column, remainder, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  return query_value(self, "SELECT MEDIAN(CASE WHEN " ..
    quote_identifier(source) .. " % 2 " .. remainder .. " THEN " ..
    quote_identifier(source) .. " END) AS value FROM df")
end

-- Median of even integer values; null when none are present.
function DataFrame:median_even(column)
  return median_parity(self, column, "= 0", "median_even")
end

-- Median of odd integer values; null when none are present.
function DataFrame:median_odd(column)
  return median_parity(self, column, "<> 0", "median_odd")
end

-- Median of an orderable column; null when no values exist.
function DataFrame:median(column)
  return aggregate_value(self, column, "MEDIAN", "median")
end

-- Continuous quantile in [0, 1] for an orderable column.
function DataFrame:quantile(column, probability)
  if type(probability) ~= "number" or probability ~= probability or
      probability == math.huge or probability == -math.huge or
      probability < 0 or probability > 1 then
    error("quantile probability must be a finite number between 0 and 1", 2)
  end
  if type(column) ~= "string" or column == "" then
    error("quantile column must be a non-empty string", 2)
  end
  local selected = subset_columns(self, column, "quantile")
  local query = "SELECT QUANTILE_CONT(" .. quote_identifier(selected[1]) ..
    ", " .. string.format("%.17g", probability) .. ") AS value FROM df"
  return query_value(self, query)
end

-- Returns the first quartile of a numeric column.
function DataFrame:q1(column)
  local source = numeric_column_name(self, column, "q1")
  return self:quantile(source, 0.25)
end

-- Returns the third quartile of a numeric column.
function DataFrame:q3(column)
  local source = numeric_column_name(self, column, "q3")
  return self:quantile(source, 0.75)
end

-- Alias for a continuous quantile probability.
function DataFrame:percentile(column, probability)
  local source = numeric_column_name(self, column, "percentile")
  return self:quantile(source, probability)
end

-- Returns the minimum and maximum of a numeric column.
function DataFrame:min_max(column)
  local source = numeric_column_name(self, column, "min_max")
  return { min = self:min(source), max = self:max(source) }
end

-- Returns max minus min for a numeric column.
function DataFrame:range(column)
  local source = numeric_column_name(self, column, "range")
  local low = self:min(source)
  local high = self:max(source)
  if type(low) ~= "number" or type(high) ~= "number" then
    return json.null
  end
  return high - low
end

-- Returns the midpoint of the numeric min and max.
function DataFrame:midrange(column)
  local source = numeric_column_name(self, column, "midrange")
  local low = self:min(source)
  local high = self:max(source)
  if type(low) ~= "number" or type(high) ~= "number" then
    return json.null
  end
  return (low + high) / 2
end

-- Returns the interquartile range of a numeric column.
function DataFrame:iqr(column)
  local source = numeric_column_name(self, column, "iqr")
  local q1 = self:quantile(source, 0.25)
  local q3 = self:quantile(source, 0.75)
  if type(q1) ~= "number" or type(q3) ~= "number" then
    return json.null
  end
  return q3 - q1
end

-- Returns a five-number summary of a numeric column.
function DataFrame:five_number_summary(column)
  local source = numeric_column_name(self, column, "five_number_summary")
  return {
    min = self:min(source),
    q1 = self:quantile(source, 0.25),
    median = self:median(source),
    q3 = self:quantile(source, 0.75),
    max = self:max(source),
  }
end

local function summary_base(self, column)
  local source = column_name_argument(column, "column_summary")
  local dtype = self:column_dtype(source)
  local rows = select(1, self:shape())
  local count = self:count(source)
  return {
    name = source,
    dtype = dtype,
    count = count,
    null_count = rows - count,
    n_unique = self:n_unique(source),
  }
end

local function add_extrema(summary, self, source)
  summary.min = self:min(source)
  summary.max = self:max(source)
end

-- Returns a dtype-aware summary table for one column.
function DataFrame:column_summary(column)
  local summary = summary_base(self, column)
  local source = summary.name
  if summary.dtype:match("^[iuf]%d+$") then
    summary.mean = self:mean(source)
    summary.std = self:std(source)
    summary.median = self:median(source)
    add_extrema(summary, self, source)
  elseif summary.dtype == "str" or summary.dtype == "date" or
      summary.dtype:match("^datetime") then
    add_extrema(summary, self, source)
  end
  return summary
end

-- Returns a numeric summary table for one column.
function DataFrame:numeric_summary(column)
  local source = numeric_column_name(self, column, "numeric_summary")
  local summary = summary_base(self, source)
  summary.mean = self:mean(source)
  summary.std = self:std(source)
  summary.median = self:median(source)
  add_extrema(summary, self, source)
  return summary
end

-- Returns a string summary table for one column.
function DataFrame:string_summary(column)
  local source = column_name_argument(column, "string_summary")
  local dtype = self:column_dtype(source)
  if dtype ~= "str" then
    error("string_summary column must have str dtype", 2)
  end
  local summary = summary_base(self, source)
  add_extrema(summary, self, source)
  return summary
end

-- Returns a temporal summary table for one column.
function DataFrame:temporal_summary(column)
  local source = column_name_argument(column, "temporal_summary")
  local dtype = self:column_dtype(source)
  if dtype ~= "date" and dtype:match("^datetime") == nil then
    error("temporal_summary column must have date or datetime dtype", 2)
  end
  local summary = summary_base(self, source)
  add_extrema(summary, self, source)
  return summary
end

-- Returns summaries for all or selected columns.
function DataFrame:describe(columns)
  if columns == nil then
    local result = {}
    for index, name in ipairs(self:columns()) do
      result[index] = self:column_summary(name)
    end
    return result
  end
  local selected = subset_columns(self, columns, "describe")
  if selected == nil then
    error("describe columns must be a column name or a list of names", 2)
  end
  local result = {}
  for index, name in ipairs(selected) do
    result[index] = self:column_summary(name)
  end
  return result
end

-- Sample covariance between two numeric columns.
function DataFrame:covar(left, right)
  if type(left) ~= "string" or left == "" then
    error("covar left column must be a non-empty string", 2)
  end
  if type(right) ~= "string" or right == "" then
    error("covar right column must be a non-empty string", 2)
  end
  local left_name = subset_columns(self, left, "covar")[1]
  local right_name = subset_columns(self, right, "covar")[1]
  local schema = self:schema()
  local function numeric(name)
    local dtype = schema[name]
    return type(dtype) == "string" and dtype:match("^[iuf]%d+$") ~= nil
  end
  if not numeric(left_name) then
    error("covar left column must be numeric", 2)
  end
  if not numeric(right_name) then
    error("covar right column must be numeric", 2)
  end
  return query_value(self, "SELECT COVAR_SAMP(" ..
    quote_identifier(left_name) .. ", " .. quote_identifier(right_name) ..
    ") AS value FROM df")
end

-- Population covariance between two numeric columns.
function DataFrame:covar_pop(left, right)
  if type(left) ~= "string" or left == "" then
    error("covar_pop left column must be a non-empty string", 2)
  end
  if type(right) ~= "string" or right == "" then
    error("covar_pop right column must be a non-empty string", 2)
  end
  local left_name = subset_columns(self, left, "covar_pop")[1]
  local right_name = subset_columns(self, right, "covar_pop")[1]
  local schema = self:schema()
  local function numeric(name)
    local dtype = schema[name]
    return type(dtype) == "string" and dtype:match("^[iuf]%d+$") ~= nil
  end
  if not numeric(left_name) then
    error("covar_pop left column must be numeric", 2)
  end
  if not numeric(right_name) then
    error("covar_pop right column must be numeric", 2)
  end
  return query_value(self, "SELECT COVAR_POP(" ..
    quote_identifier(left_name) .. ", " .. quote_identifier(right_name) ..
    ") AS value FROM df")
end

-- Product of one numeric column.
function DataFrame:product(column)
  if type(column) ~= "string" or column == "" then
    error("product column must be a non-empty string", 2)
  end
  local selected = subset_columns(self, column, "product")
  local cumulative = self:cum_prod(selected[1])
  local value = cumulative:last(selected[1])
  cumulative:close()
  return value
end

-- True when at least one non-null value in a bool column is true.
function DataFrame:any(column)
  local name = boolean_column_name(self, column, "any")
  local count = query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    quote_identifier(name) .. " = true")
  return count > 0
end

-- True when every non-null value in a bool column is true; nulls are ignored.
function DataFrame:all(column)
  local name = boolean_column_name(self, column, "all")
  local total = self:count(name)
  if total == 0 then
    return true
  end
  local truthy = query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    quote_identifier(name) .. " = true")
  return truthy == total
end

-- Counts true values in a bool column; nulls are ignored.
function DataFrame:count_true(column)
  local name = boolean_column_name(self, column, "count_true")
  return query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    quote_identifier(name) .. " = true")
end

-- Counts false values in a bool column; nulls are ignored.
function DataFrame:count_false(column)
  local name = boolean_column_name(self, column, "count_false")
  return query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    quote_identifier(name) .. " = false")
end

-- Reports whether a bool column contains true.
function DataFrame:has_true(column)
  return self:count_true(column) > 0
end

-- Reports whether a bool column contains false.
function DataFrame:has_false(column)
  return self:count_false(column) > 0
end

-- Returns boolean columns containing at least one true.
function DataFrame:columns_with_true()
  local schema = self:schema()
  local names = {}
  for _, name in ipairs(self:columns()) do
    if schema[name] == "bool" and self:count_true(name) > 0 then
      names[#names + 1] = name
    end
  end
  return names
end

-- Returns boolean columns containing at least one false.
function DataFrame:columns_with_false()
  local schema = self:schema()
  local names = {}
  for _, name in ipairs(self:columns()) do
    if schema[name] == "bool" and self:count_false(name) > 0 then
      names[#names + 1] = name
    end
  end
  return names
end

-- Returns the number of boolean columns.
function DataFrame:count_boolean_columns()
  local total = 0
  for _, dtype in pairs(self:schema()) do
    if dtype == "bool" then total = total + 1 end
  end
  return total
end

local function count_string_condition(self, column, condition, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, label)[1]
  if self:schema()[source] ~= "str" then
    error(label .. " column must have str dtype", 2)
  end
  return query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    condition(quote_identifier(source)))
end

-- Counts blank strings; nulls are ignored.
function DataFrame:count_blank(column)
  return count_string_condition(self, column, function(quoted)
    return "TRIM(" .. quoted .. ") = ''"
  end, "count_blank")
end

-- Counts exactly empty strings; nulls are ignored.
function DataFrame:count_empty_string(column)
  return count_string_condition(self, column, function(quoted)
    return quoted .. " = ''"
  end, "count_empty_string")
end

-- Counts non-empty strings; nulls are ignored.
function DataFrame:count_not_empty_string(column)
  return count_string_condition(self, column, function(quoted)
    return quoted .. " <> ''"
  end, "count_not_empty_string")
end

-- Counts non-empty whitespace-only strings; nulls are ignored.
function DataFrame:count_whitespace(column)
  return count_string_condition(self, column, function(quoted)
    return "(TRIM(" .. quoted .. ") = '' AND " .. quoted .. " <> '')"
  end, "count_whitespace")
end

-- Reports whether any string contains an ASCII space.
function DataFrame:contains_space(column)
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", ' ') > 0"
  end, "contains_space") > 0
end

-- Reports whether any string contains a tab character.
function DataFrame:contains_tab(column)
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", " .. sql_scalar_literal("\t",
      "contains_tab character") .. ") > 0"
  end, "contains_tab") > 0
end

-- Reports whether any string contains a newline character.
function DataFrame:contains_newline(column)
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", " .. sql_scalar_literal("\n",
      "contains_newline character") .. ") > 0"
  end, "contains_newline") > 0
end

-- Reports whether any string contains a carriage-return character.
function DataFrame:contains_carriage_return(column)
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", " .. sql_scalar_literal("\r",
      "contains_carriage_return character") .. ") > 0"
  end, "contains_carriage_return") > 0
end

-- Reports whether any string contains ASCII punctuation.
function DataFrame:contains_punctuation(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[[:punct:]]')"
  end, "contains_punctuation") > 0
end

-- Reports whether any string contains an ASCII digit.
function DataFrame:contains_digit(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[0-9]')"
  end, "contains_digit") > 0
end

-- Reports whether any string contains an ASCII letter.
function DataFrame:contains_letter(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[A-Za-z]')"
  end, "contains_letter") > 0
end

-- Reports whether any string contains an uppercase ASCII letter.
function DataFrame:contains_uppercase(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[A-Z]')"
  end, "contains_uppercase") > 0
end

-- Reports whether any string contains a lowercase ASCII letter.
function DataFrame:contains_lowercase(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[a-z]')"
  end, "contains_lowercase") > 0
end

-- Reports whether any string contains an ASCII letter or digit.
function DataFrame:contains_alphanumeric(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[A-Za-z0-9]')"
  end, "contains_alphanumeric") > 0
end

-- Counts strings containing an ASCII letter.
function DataFrame:count_has_letter(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[A-Za-z]')"
  end, "count_has_letter")
end

-- Counts strings containing an ASCII letter or digit.
function DataFrame:count_has_alphanumeric(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[A-Za-z0-9]')"
  end, "count_has_alphanumeric")
end

-- Counts strings containing an ASCII space.
function DataFrame:count_has_space(column)
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", ' ') > 0"
  end, "count_has_space")
end

-- Counts strings containing a tab character.
function DataFrame:count_has_tab(column)
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", " .. sql_scalar_literal("\t",
      "count_has_tab character") .. ") > 0"
  end, "count_has_tab")
end

-- Counts strings containing ASCII punctuation.
function DataFrame:count_has_punctuation(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[[:punct:]]')"
  end, "count_has_punctuation")
end

-- Counts strings containing a newline character.
function DataFrame:count_has_newline(column)
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", " .. sql_scalar_literal("\n",
      "count_has_newline character") .. ") > 0"
  end, "count_has_newline")
end

-- Counts strings containing a carriage-return character.
function DataFrame:count_has_carriage_return(column)
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", " .. sql_scalar_literal("\r",
      "count_has_carriage_return character") .. ") > 0"
  end, "count_has_carriage_return")
end

-- Counts strings containing any ASCII whitespace character.
function DataFrame:count_has_whitespace(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[[:space:]]')"
  end, "count_has_whitespace")
end

-- Counts strings containing any ASCII control character.
function DataFrame:count_has_control(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[[:cntrl:]]')"
  end, "count_has_control")
end

-- Counts strings composed only of printable ASCII characters.
function DataFrame:count_printable_ascii(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '^[ -~]+$')"
  end, "count_printable_ascii")
end

-- Reports whether any string contains an ASCII letter.
function DataFrame:has_letter(column)
  return self:count_has_letter(column) > 0
end

-- Reports whether any string contains an ASCII letter or digit.
function DataFrame:has_alphanumeric(column)
  return self:count_has_alphanumeric(column) > 0
end

-- Reports whether any string contains ASCII punctuation.
function DataFrame:has_punctuation(column)
  return self:count_has_punctuation(column) > 0
end

-- Reports whether any string contains an ASCII control character.
function DataFrame:has_control(column)
  return self:count_has_control(column) > 0
end

-- Reports whether any string is composed only of printable ASCII.
function DataFrame:has_printable_ascii(column)
  return self:count_printable_ascii(column) > 0
end

local function count_numeric_condition(self, column, condition, label)
  local source = numeric_column_name(self, column, label)
  return query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    condition(quote_identifier(source)))
end

-- Counts positive numeric values; nulls are ignored.
function DataFrame:count_positive(column)
  return count_numeric_condition(self, column, function(quoted)
    return quoted .. " > 0"
  end, "count_positive")
end

-- Counts negative numeric values; nulls are ignored.
function DataFrame:count_negative(column)
  return count_numeric_condition(self, column, function(quoted)
    return quoted .. " < 0"
  end, "count_negative")
end

-- Counts non-negative numeric values; nulls are ignored.
function DataFrame:count_non_negative(column)
  return count_numeric_condition(self, column, function(quoted)
    return quoted .. " >= 0"
  end, "count_non_negative")
end

-- Counts zero numeric values; nulls are ignored.
function DataFrame:count_zero(column)
  return count_numeric_condition(self, column, function(quoted)
    return quoted .. " = 0"
  end, "count_zero")
end

-- Counts non-blank strings; nulls are ignored.
function DataFrame:count_not_blank(column)
  return count_string_condition(self, column, function(quoted)
    return "TRIM(" .. quoted .. ") <> ''"
  end, "count_not_blank")
end

local function count_parity(self, column, remainder, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  return query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    quote_identifier(source) .. " % 2 " .. remainder)
end

-- Counts even integer values; nulls are ignored.
function DataFrame:count_even(column)
  return count_parity(self, column, "= 0", "count_even")
end

-- Counts odd integer values; nulls are ignored.
function DataFrame:count_odd(column)
  return count_parity(self, column, "<> 0", "count_odd")
end

-- Counts strings containing a non-empty literal.
function DataFrame:count_contains(column, needle)
  if type(needle) ~= "string" or needle == "" then
    error("count_contains needle must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(needle, "count_contains needle")
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
  end, "count_contains")
end

-- Counts strings starting with a non-empty literal.
function DataFrame:count_starts_with(column, prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("count_starts_with prefix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(prefix, "count_starts_with prefix")
  return count_string_condition(self, column, function(quoted)
    return "STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "count_starts_with")
end

-- Counts strings ending with a non-empty literal.
function DataFrame:count_ends_with(column, suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("count_ends_with suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix, "count_ends_with suffix")
  return count_string_condition(self, column, function(quoted)
    return "ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "count_ends_with")
end

-- Reports whether any string contains a non-empty literal.
function DataFrame:has_contains(column, needle)
  return self:count_contains(column, needle) > 0
end

-- Reports whether any string starts with a non-empty literal.
function DataFrame:has_starts_with(column, prefix)
  return self:count_starts_with(column, prefix) > 0
end

-- Reports whether any string ends with a non-empty literal.
function DataFrame:has_ends_with(column, suffix)
  return self:count_ends_with(column, suffix) > 0
end

-- Reports whether any string matches a non-empty regular expression.
function DataFrame:has_regex_match(column, pattern)
  return self:count_regex(column, pattern) > 0
end

-- Reports whether any string matches a non-empty SQL LIKE pattern.
function DataFrame:has_like(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("has_like pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern, "has_like pattern")
  return count_string_condition(self, column, function(quoted)
    return quoted .. " LIKE " .. literal
  end, "has_like") > 0
end

-- Counts strings not containing a non-empty literal.
function DataFrame:count_not_contains(column, needle)
  if type(needle) ~= "string" or needle == "" then
    error("count_not_contains needle must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(needle, "count_not_contains needle")
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") = 0"
  end, "count_not_contains")
end

-- Counts strings not starting with a non-empty literal.
function DataFrame:count_not_starts_with(column, prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("count_not_starts_with prefix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(prefix, "count_not_starts_with prefix")
  return count_string_condition(self, column, function(quoted)
    return "NOT STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "count_not_starts_with")
end

-- Counts strings not ending with a non-empty literal.
function DataFrame:count_not_ends_with(column, suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("count_not_ends_with suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix, "count_not_ends_with suffix")
  return count_string_condition(self, column, function(quoted)
    return "NOT ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "count_not_ends_with")
end

-- Counts strings not matching a non-empty regular expression.
function DataFrame:count_not_regex(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("count_not_regex pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern, "count_not_regex pattern")
  return count_string_condition(self, column, function(quoted)
    return "NOT REGEXP_LIKE(" .. quoted .. ", " .. literal .. ")"
  end, "count_not_regex")
end

-- Counts strings not matching a non-empty SQL LIKE pattern.
function DataFrame:count_not_like(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("count_not_like pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern, "count_not_like pattern")
  return count_string_condition(self, column, function(quoted)
    return "NOT (" .. quoted .. " LIKE " .. literal .. ")"
  end, "count_not_like")
end

-- Counts strings equal to a literal, ignoring ASCII case.
function DataFrame:count_eq_ignore_case(column, value)
  if type(value) ~= "string" then
    error("count_eq_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "count_eq_ignore_case value")
  return count_string_condition(self, column, function(quoted)
    return "UPPER(" .. quoted .. ") = UPPER(" .. literal .. ")"
  end, "count_eq_ignore_case")
end

-- Counts strings different from a literal, ignoring ASCII case.
function DataFrame:count_ne_ignore_case(column, value)
  if type(value) ~= "string" then
    error("count_ne_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "count_ne_ignore_case value")
  return count_string_condition(self, column, function(quoted)
    return "UPPER(" .. quoted .. ") <> UPPER(" .. literal .. ")"
  end, "count_ne_ignore_case")
end

-- Counts strings containing a literal, ignoring ASCII case.
function DataFrame:count_contains_ignore_case(column, needle)
  if type(needle) ~= "string" or needle == "" then
    error("count_contains_ignore_case needle must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(needle,
    "count_contains_ignore_case needle")
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
  end, "count_contains_ignore_case")
end

-- Counts strings starting with a literal, ignoring ASCII case.
function DataFrame:count_starts_with_ignore_case(column, prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("count_starts_with_ignore_case prefix must be a non-empty string",
      2)
  end
  local literal = sql_scalar_literal(prefix,
    "count_starts_with_ignore_case prefix")
  return count_string_condition(self, column, function(quoted)
    return "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "count_starts_with_ignore_case")
end

-- Counts strings ending with a literal, ignoring ASCII case.
function DataFrame:count_ends_with_ignore_case(column, suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("count_ends_with_ignore_case suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix,
    "count_ends_with_ignore_case suffix")
  return count_string_condition(self, column, function(quoted)
    return "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "count_ends_with_ignore_case")
end

-- Reports whether any string equals a literal, ignoring ASCII case.
function DataFrame:has_eq_ignore_case(column, value)
  return self:count_eq_ignore_case(column, value) > 0
end

-- Reports whether any string differs from a literal, ignoring ASCII case.
function DataFrame:has_ne_ignore_case(column, value)
  return self:count_ne_ignore_case(column, value) > 0
end

-- Reports whether any string contains a literal, ignoring ASCII case.
function DataFrame:has_contains_ignore_case(column, needle)
  return self:count_contains_ignore_case(column, needle) > 0
end

-- Reports whether any string starts with a literal, ignoring ASCII case.
function DataFrame:has_starts_with_ignore_case(column, prefix)
  return self:count_starts_with_ignore_case(column, prefix) > 0
end

-- Reports whether any string ends with a literal, ignoring ASCII case.
function DataFrame:has_ends_with_ignore_case(column, suffix)
  return self:count_ends_with_ignore_case(column, suffix) > 0
end

-- Counts strings not containing a literal, ignoring ASCII case.
function DataFrame:count_not_contains_ignore_case(column, needle)
  if type(needle) ~= "string" or needle == "" then
    error("count_not_contains_ignore_case needle must be a non-empty string",
      2)
  end
  local literal = sql_scalar_literal(needle,
    "count_not_contains_ignore_case needle")
  return count_string_condition(self, column, function(quoted)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) = 0"
  end, "count_not_contains_ignore_case")
end

-- Counts strings not starting with a literal, ignoring ASCII case.
function DataFrame:count_not_starts_with_ignore_case(column, prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("count_not_starts_with_ignore_case prefix must be a non-empty " ..
      "string", 2)
  end
  local literal = sql_scalar_literal(prefix,
    "count_not_starts_with_ignore_case prefix")
  return count_string_condition(self, column, function(quoted)
    return "NOT STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal ..
      "))"
  end, "count_not_starts_with_ignore_case")
end

-- Counts strings not ending with a literal, ignoring ASCII case.
function DataFrame:count_not_ends_with_ignore_case(column, suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("count_not_ends_with_ignore_case suffix must be a non-empty string",
      2)
  end
  local literal = sql_scalar_literal(suffix,
    "count_not_ends_with_ignore_case suffix")
  return count_string_condition(self, column, function(quoted)
    return "NOT ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "count_not_ends_with_ignore_case")
end

-- Counts strings matching a SQL LIKE pattern.
function DataFrame:count_like(column, pattern)
  if type(pattern) ~= "string" then
    error("count_like pattern must be a string", 2)
  end
  local literal = sql_scalar_literal(pattern, "count_like pattern")
  return count_string_condition(self, column, function(quoted)
    return quoted .. " LIKE " .. literal
  end, "count_like")
end

-- Counts strings matching a non-empty SQL LIKE pattern, ignoring case.
function DataFrame:count_like_ignore_case(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("count_like_ignore_case pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern, "count_like_ignore_case pattern")
  return count_string_condition(self, column, function(quoted)
    return quoted .. " ILIKE " .. literal
  end, "count_like_ignore_case")
end

-- Counts strings not matching a non-empty SQL LIKE pattern, ignoring case.
function DataFrame:count_not_like_ignore_case(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("count_not_like_ignore_case pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern,
    "count_not_like_ignore_case pattern")
  return count_string_condition(self, column, function(quoted)
    return "NOT (" .. quoted .. " ILIKE " .. literal .. ")"
  end, "count_not_like_ignore_case")
end

-- Reports whether any string contains no occurrence of a literal, ignoring case.
function DataFrame:has_not_contains_ignore_case(column, needle)
  return self:count_not_contains_ignore_case(column, needle) > 0
end

-- Reports whether any string does not start with a literal, ignoring case.
function DataFrame:has_not_starts_with_ignore_case(column, prefix)
  return self:count_not_starts_with_ignore_case(column, prefix) > 0
end

-- Reports whether any string does not end with a literal, ignoring case.
function DataFrame:has_not_ends_with_ignore_case(column, suffix)
  return self:count_not_ends_with_ignore_case(column, suffix) > 0
end

-- Reports whether any string fails a regular expression.
function DataFrame:has_not_regex(column, pattern)
  return self:count_not_regex(column, pattern) > 0
end

-- Reports whether any string does not match a SQL LIKE pattern.
function DataFrame:has_not_like(column, pattern)
  if type(pattern) ~= "string" then
    error("has_not_like pattern must be a string", 2)
  end
  local literal = sql_scalar_literal(pattern, "has_not_like pattern")
  return count_string_condition(self, column, function(quoted)
    return quoted .. " NOT LIKE " .. literal
  end, "has_not_like") > 0
end

-- Reports whether any string matches no listed LIKE pattern.
function DataFrame:has_not_like_any(column, values)
  local filtered = self:filter_not_like_any(column, values)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Counts strings matching no listed LIKE pattern.
function DataFrame:count_not_like_any(column, values)
  local filtered = self:filter_not_like_any(column, values)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any string matches a non-empty SQL LIKE pattern, ignoring case.
function DataFrame:has_like_ignore_case(column, pattern)
  return self:count_like_ignore_case(column, pattern) > 0
end

-- Reports whether any string fails a SQL LIKE pattern, ignoring case.
function DataFrame:has_not_like_ignore_case(column, pattern)
  return self:count_not_like_ignore_case(column, pattern) > 0
end

-- Counts strings matching a non-empty regular expression.
function DataFrame:count_regex(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("count_regex pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern, "count_regex pattern")
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", " .. literal .. ")"
  end, "count_regex")
end

-- Counts strings containing only ASCII letters.
function DataFrame:count_alpha(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '^[A-Za-z]+$')"
  end, "count_alpha")
end

-- Counts uppercase strings with at least one cased character.
function DataFrame:count_uppercase(column)
  return count_string_condition(self, column, function(quoted)
    return "(" .. quoted .. " = UPPER(" .. quoted .. ") AND " .. quoted ..
      " <> LOWER(" .. quoted .. "))"
  end, "count_uppercase")
end

-- Counts lowercase strings with at least one cased character.
function DataFrame:count_lowercase(column)
  return count_string_condition(self, column, function(quoted)
    return "(" .. quoted .. " = LOWER(" .. quoted .. ") AND " .. quoted ..
      " <> UPPER(" .. quoted .. "))"
  end, "count_lowercase")
end

-- Counts strings containing at least one uppercase character.
function DataFrame:count_has_uppercase(column)
  return count_string_condition(self, column, function(quoted)
    return "(" .. quoted .. " <> LOWER(" .. quoted .. "))"
  end, "count_has_uppercase")
end

-- Counts strings containing at least one lowercase character.
function DataFrame:count_has_lowercase(column)
  return count_string_condition(self, column, function(quoted)
    return "(" .. quoted .. " <> UPPER(" .. quoted .. "))"
  end, "count_has_lowercase")
end

-- Counts strings containing an ASCII digit.
function DataFrame:count_has_digit(column)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '[0-9]')"
  end, "count_has_digit")
end

-- Counts strings not containing only ASCII letters.
function DataFrame:count_not_alpha(column)
  return count_string_condition(self, column, function(quoted)
    return "NOT REGEXP_LIKE(" .. quoted .. ", '^[A-Za-z]+$')"
  end, "count_not_alpha")
end

-- Counts strings that are not uppercase.
function DataFrame:count_not_uppercase(column)
  return count_string_condition(self, column, function(quoted)
    return "NOT (" .. quoted .. " = UPPER(" .. quoted .. ") AND " .. quoted ..
      " <> LOWER(" .. quoted .. "))"
  end, "count_not_uppercase")
end

-- Counts strings that are not lowercase.
function DataFrame:count_not_lowercase(column)
  return count_string_condition(self, column, function(quoted)
    return "NOT (" .. quoted .. " = LOWER(" .. quoted .. ") AND " .. quoted ..
      " <> UPPER(" .. quoted .. "))"
  end, "count_not_lowercase")
end

-- Counts strings without uppercase characters.
function DataFrame:count_not_has_uppercase(column)
  return count_string_condition(self, column, function(quoted)
    return "(" .. quoted .. " = LOWER(" .. quoted .. "))"
  end, "count_not_has_uppercase")
end

-- Counts strings without ASCII digits.
function DataFrame:count_not_has_digit(column)
  return count_string_condition(self, column, function(quoted)
    return "NOT REGEXP_LIKE(" .. quoted .. ", '[0-9]')"
  end, "count_not_has_digit")
end

local function count_regex_pattern(self, column, pattern, label)
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(" .. quoted .. ", '" .. pattern .. "')"
  end, label)
end

-- Counts optionally signed integer strings.
function DataFrame:count_integer_string(column)
  return count_regex_pattern(self, column, '^[+-]?[0-9]+$',
    "count_integer_string")
end

-- Counts optionally signed decimal strings.
function DataFrame:count_decimal_string(column)
  return count_regex_pattern(self, column,
    '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$', "count_decimal_string")
end

-- Counts hexadecimal strings.
function DataFrame:count_hex_string(column)
  return count_regex_pattern(self, column, '^[0-9A-Fa-f]+$',
    "count_hex_string")
end

-- Counts canonical UUID-shaped strings.
function DataFrame:count_uuid(column)
  return count_regex_pattern(self, column,
    '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-' ..
    '[0-9A-Fa-f]{12}$', "count_uuid")
end

-- Counts simple email-shaped strings.
function DataFrame:count_email(column)
  return count_regex_pattern(self, column,
    '^[^@ ]+@[^@ ]+[.][^@ ]+$', "count_email")
end

-- Counts dotted-quad IPv4-shaped strings.
function DataFrame:count_ipv4(column)
  return count_regex_pattern(self, column,
    '^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])[.]){3}' ..
    '(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$', "count_ipv4")
end

-- Counts scheme-based URL-shaped strings.
function DataFrame:count_url(column)
  return count_regex_pattern(self, column,
    '^[A-Za-z][A-Za-z0-9+.-]*://[^ ]+$', "count_url")
end

-- Counts YYYY-MM-DD shaped strings.
function DataFrame:count_date_string(column)
  return count_regex_pattern(self, column, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$',
    "count_date_string")
end

-- Counts HH:MM or HH:MM:SS shaped strings.
function DataFrame:count_time_string(column)
  return count_regex_pattern(self, column,
    '^[0-9]{2}:[0-9]{2}(:[0-9]{2})?$', "count_time_string")
end

-- Counts date-and-time shaped strings.
function DataFrame:count_datetime_string(column)
  return count_regex_pattern(self, column,
    '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}(:[0-9]{2})?$',
    "count_datetime_string")
end

-- Replaces scalar old values with a scalar new value in selected columns.
function DataFrame:replace(old, new, columns)
  local old_literal = sql_scalar_literal(old, "replace old value")
  local new_literal = sql_scalar_literal(new, "replace new value")
  local selected = subset_columns(self, columns, "replace")
  if selected == nil then
    error("replace columns must be a column name or a list of names", 2)
  end
  local wanted = {}
  for _, name in ipairs(selected) do
    wanted[name] = true
  end
  local projections = {}
  for _, name in ipairs(self:columns()) do
    local quoted = quote_identifier(name)
    if wanted[name] then
      projections[#projections + 1] = "CASE WHEN " .. quoted .. " = " ..
        old_literal .. " THEN " .. new_literal .. " ELSE " .. quoted ..
        " END AS " .. quoted
    else
      projections[#projections + 1] = quoted
    end
  end
  return self:sql("SELECT " .. table.concat(projections, ", ") .. " FROM df")
end

local function filter_scalar_values(frame, column, values, negate, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local selected = subset_columns(frame, column, label)
  local list = scalar_value_list(values, label)
  local literals = {}
  for index, value in ipairs(list) do
    literals[index] = sql_scalar_literal(value, label .. " value at index " ..
      tostring(index))
  end
  local operator = negate and " NOT IN (" or " IN ("
  return frame:sql("SELECT * FROM df WHERE " .. quote_identifier(selected[1]) ..
    operator .. table.concat(literals, ", ") .. ")")
end

-- Keeps rows whose column matches one of the scalar values.
function DataFrame:filter_in(column, values)
  return filter_scalar_values(self, column, values, false, "filter_in")
end

-- Drops rows whose column matches one of the scalar values.
function DataFrame:filter_not_in(column, values)
  return filter_scalar_values(self, column, values, true, "filter_not_in")
end

local function filter_boolean(frame, column, value, label)
  local source = boolean_column_name(frame, column, label)
  return frame:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    (value and " = true" or " = false"))
end

-- Keeps rows where a bool column is true.
function DataFrame:filter_true(column)
  return filter_boolean(self, column, true, "filter_true")
end

-- Keeps rows where a bool column is false.
function DataFrame:filter_false(column)
  return filter_boolean(self, column, false, "filter_false")
end

-- Keeps rows where a bool column equals a boolean value.
function DataFrame:filter_bool(column, value)
  if type(value) ~= "boolean" then
    error("filter_bool value must be a boolean", 2)
  end
  return filter_boolean(self, column, value, "filter_bool")
end

-- Keeps rows where a bool column is not true.
function DataFrame:filter_not_true(column)
  return filter_boolean(self, column, false, "filter_not_true")
end

-- Keeps rows where a bool column is not false.
function DataFrame:filter_not_false(column)
  return filter_boolean(self, column, true, "filter_not_false")
end

local function filter_boolean_or_null(self, column, value, label)
  local source = boolean_column_name(self, column, label)
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    (value and " = true OR " or " = false OR ") .. quote_identifier(source) ..
    " IS NULL")
end

-- Keeps rows where a bool column is true or null.
function DataFrame:filter_true_or_null(column)
  return filter_boolean_or_null(self, column, true, "filter_true_or_null")
end

-- Keeps rows where a bool column is false or null.
function DataFrame:filter_false_or_null(column)
  return filter_boolean_or_null(self, column, false, "filter_false_or_null")
end

-- Keeps rows where a column is null.
function DataFrame:filter_null(column)
  if type(column) ~= "string" or column == "" then
    error("filter_null column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "filter_null")[1]
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    " IS NULL")
end

-- Keeps rows where a column is not null.
function DataFrame:filter_not_null(column)
  if type(column) ~= "string" or column == "" then
    error("filter_not_null column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "filter_not_null")[1]
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    " IS NOT NULL")
end

-- Keeps numeric rows inside an inclusive range.
function DataFrame:filter_between(column, lower, upper)
  local source = numeric_column_name(self, column, "filter_between")
  for label, value in pairs({ lower = lower, upper = upper }) do
    if type(value) ~= "number" or value ~= value or value == math.huge or
        value == -math.huge then
      error("filter_between " .. label .. " must be a finite number", 2)
    end
  end
  if lower > upper then
    error("filter_between lower must not be greater than upper", 2)
  end
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    " BETWEEN " .. string.format("%.17g", lower) .. " AND " ..
    string.format("%.17g", upper))
end

-- Keeps numeric rows outside an inclusive range.
function DataFrame:filter_not_between(column, lower, upper)
  local source = numeric_column_name(self, column, "filter_not_between")
  for label, value in pairs({ lower = lower, upper = upper }) do
    if type(value) ~= "number" or value ~= value or value == math.huge or
        value == -math.huge then
      error("filter_not_between " .. label .. " must be a finite number", 2)
    end
  end
  if lower > upper then
    error("filter_not_between lower must not be greater than upper", 2)
  end
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    " NOT BETWEEN " .. string.format("%.17g", lower) .. " AND " ..
    string.format("%.17g", upper))
end

local function filter_scalar_comparison(self, column, value, operator, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, label)[1]
  local literal = sql_scalar_literal(value, label .. " value")
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    " " .. operator .. " " .. literal)
end

-- Keeps rows equal to a finite scalar.
function DataFrame:filter_eq(column, value)
  return filter_scalar_comparison(self, column, value, "=", "filter_eq")
end

-- Keeps rows different from a finite scalar.
function DataFrame:filter_ne(column, value)
  return filter_scalar_comparison(self, column, value, "<>", "filter_ne")
end

-- Keeps rows less than a finite scalar.
function DataFrame:filter_less(column, value)
  return filter_scalar_comparison(self, column, value, "<", "filter_less")
end

-- Keeps rows less than or equal to a finite scalar.
function DataFrame:filter_less_equal(column, value)
  return filter_scalar_comparison(self, column, value, "<=",
    "filter_less_equal")
end

-- Keeps rows greater than a finite scalar.
function DataFrame:filter_greater(column, value)
  return filter_scalar_comparison(self, column, value, ">", "filter_greater")
end

-- Keeps rows greater than or equal to a finite scalar.
function DataFrame:filter_greater_equal(column, value)
  return filter_scalar_comparison(self, column, value, ">=",
    "filter_greater_equal")
end

local function filter_numeric_condition(self, column, condition, label)
  local source = numeric_column_name(self, column, label)
  return self:sql("SELECT * FROM df WHERE " .. condition(
    quote_identifier(source)))
end

-- Keeps rows with positive numeric values.
function DataFrame:filter_positive(column)
  return filter_numeric_condition(self, column, function(quoted)
    return quoted .. " > 0"
  end, "filter_positive")
end

-- Keeps rows with negative numeric values.
function DataFrame:filter_negative(column)
  return filter_numeric_condition(self, column, function(quoted)
    return quoted .. " < 0"
  end, "filter_negative")
end

-- Keeps rows with zero numeric values.
function DataFrame:filter_zero(column)
  return filter_numeric_condition(self, column, function(quoted)
    return quoted .. " = 0"
  end, "filter_zero")
end

local function filter_parity(self, column, remainder, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    " % 2 " .. remainder)
end

-- Keeps rows with even integer values.
function DataFrame:filter_even(column)
  return filter_parity(self, column, "= 0", "filter_even")
end

-- Keeps rows with odd integer values.
function DataFrame:filter_odd(column)
  return filter_parity(self, column, "<> 0", "filter_odd")
end

-- Keeps rows with non-positive numeric values.
function DataFrame:filter_not_positive(column)
  return filter_numeric_condition(self, column, function(quoted)
    return quoted .. " <= 0"
  end, "filter_not_positive")
end

-- Keeps rows with non-negative numeric values.
function DataFrame:filter_not_negative(column)
  return filter_numeric_condition(self, column, function(quoted)
    return quoted .. " >= 0"
  end, "filter_not_negative")
end

-- Keeps rows with non-zero numeric values.
function DataFrame:filter_not_zero(column)
  return filter_numeric_condition(self, column, function(quoted)
    return quoted .. " <> 0"
  end, "filter_not_zero")
end

-- Keeps rows with odd integer values (not even).
function DataFrame:filter_not_even(column)
  return filter_parity(self, column, "<> 0", "filter_not_even")
end

-- Keeps rows with even integer values (not odd).
function DataFrame:filter_not_odd(column)
  return filter_parity(self, column, "= 0", "filter_not_odd")
end

local function marker_column(frame, name, label)
  name = name == nil and label or name
  if type(name) ~= "string" or name == "" then
    error(label .. " marker name must be a non-empty string", 2)
  end
  if frame:schema()[name] ~= nil then
    error(label .. " marker column '" .. name .. "' already exists", 2)
  end
  return name
end

local function string_marker_column(frame, column, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local name = subset_columns(frame, column, label)[1]
  if frame:schema()[name] ~= "str" then
    error(label .. " column must have str dtype", 2)
  end
  return name
end

local function filter_string_condition(self, column, condition, label)
  local source = string_marker_column(self, column, label)
  return self:sql("SELECT * FROM df WHERE " .. condition(source))
end

-- Keeps rows whose str column contains a non-empty literal.
function DataFrame:filter_contains(column, needle)
  if type(needle) ~= "string" or needle == "" then
    error("filter_contains needle must be a non-empty string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal(needle, "filter_contains needle") .. ") > 0"
  end, "filter_contains")
end

-- Keeps rows whose str column starts with a non-empty literal.
function DataFrame:filter_starts_with(column, prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("filter_starts_with prefix must be a non-empty string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "STARTS_WITH(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal(prefix, "filter_starts_with prefix") .. ")"
  end, "filter_starts_with")
end

-- Keeps rows whose str column ends with a non-empty literal.
function DataFrame:filter_ends_with(column, suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("filter_ends_with suffix must be a non-empty string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "ENDS_WITH(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal(suffix, "filter_ends_with suffix") .. ")"
  end, "filter_ends_with")
end

-- Keeps rows whose str column matches a SQL LIKE pattern.
function DataFrame:filter_like(column, pattern)
  if type(pattern) ~= "string" then
    error("filter_like pattern must be a string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return quote_identifier(source) .. " LIKE " ..
      sql_scalar_literal(pattern, "filter_like pattern")
  end, "filter_like")
end

-- Keeps rows whose str column does not contain a non-empty literal.
function DataFrame:filter_not_contains(column, needle)
  if type(needle) ~= "string" or needle == "" then
    error("filter_not_contains needle must be a non-empty string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal(needle, "filter_not_contains needle") .. ") = 0"
  end, "filter_not_contains")
end

-- Keeps rows whose str column does not start with a non-empty literal.
function DataFrame:filter_not_starts_with(column, prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("filter_not_starts_with prefix must be a non-empty string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "NOT STARTS_WITH(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal(prefix, "filter_not_starts_with prefix") .. ")"
  end, "filter_not_starts_with")
end

-- Keeps rows whose str column does not end with a non-empty literal.
function DataFrame:filter_not_ends_with(column, suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("filter_not_ends_with suffix must be a non-empty string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "NOT ENDS_WITH(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal(suffix, "filter_not_ends_with suffix") .. ")"
  end, "filter_not_ends_with")
end

-- Keeps rows whose str column does not match a SQL LIKE pattern.
function DataFrame:filter_not_like(column, pattern)
  if type(pattern) ~= "string" then
    error("filter_not_like pattern must be a string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return quote_identifier(source) .. " NOT LIKE " ..
      sql_scalar_literal(pattern, "filter_not_like pattern")
  end, "filter_not_like")
end

-- Keeps rows whose str column matches a SQL LIKE pattern ignoring case.
function DataFrame:filter_like_ignore_case(column, pattern)
  if type(pattern) ~= "string" then
    error("filter_like_ignore_case pattern must be a string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return quote_identifier(source) .. " ILIKE " ..
      sql_scalar_literal(pattern, "filter_like_ignore_case pattern")
  end, "filter_like_ignore_case")
end

-- Keeps rows whose str column does not match a LIKE pattern ignoring case.
function DataFrame:filter_not_like_ignore_case(column, pattern)
  if type(pattern) ~= "string" then
    error("filter_not_like_ignore_case pattern must be a string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return quote_identifier(source) .. " NOT ILIKE " ..
      sql_scalar_literal(pattern, "filter_not_like_ignore_case pattern")
  end, "filter_not_like_ignore_case")
end

-- Keeps rows equal to a literal, ignoring ASCII case.
function DataFrame:filter_eq_ignore_case(column, value)
  if type(value) ~= "string" then
    error("filter_eq_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "filter_eq_ignore_case value")
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return "UPPER(" .. quoted .. ") = UPPER(" .. literal .. ")"
  end, "filter_eq_ignore_case")
end

-- Keeps rows different from a literal, ignoring ASCII case.
function DataFrame:filter_ne_ignore_case(column, value)
  if type(value) ~= "string" then
    error("filter_ne_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "filter_ne_ignore_case value")
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return "UPPER(" .. quoted .. ") <> UPPER(" .. literal .. ")"
  end, "filter_ne_ignore_case")
end

-- Keeps rows containing a literal, ignoring ASCII case.
function DataFrame:filter_contains_ignore_case(column, needle)
  if type(needle) ~= "string" or needle == "" then
    error("filter_contains_ignore_case needle must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(needle,
    "filter_contains_ignore_case needle")
  return filter_string_condition(self, column, function(source)
    return "STRPOS(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
      literal .. ")) > 0"
  end, "filter_contains_ignore_case")
end

-- Keeps rows starting with a literal, ignoring ASCII case.
function DataFrame:filter_starts_with_ignore_case(column, prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("filter_starts_with_ignore_case prefix must be a non-empty string",
      2)
  end
  local literal = sql_scalar_literal(prefix,
    "filter_starts_with_ignore_case prefix")
  return filter_string_condition(self, column, function(source)
    return "STARTS_WITH(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
      literal .. "))"
  end, "filter_starts_with_ignore_case")
end

-- Keeps rows ending with a literal, ignoring ASCII case.
function DataFrame:filter_ends_with_ignore_case(column, suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("filter_ends_with_ignore_case suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix,
    "filter_ends_with_ignore_case suffix")
  return filter_string_condition(self, column, function(source)
    return "ENDS_WITH(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
      literal .. "))"
  end, "filter_ends_with_ignore_case")
end

-- Keeps rows whose str column is empty or whitespace-only.
function DataFrame:filter_blank(column)
  return filter_string_condition(self, column, function(source)
    return "TRIM(" .. quote_identifier(source) .. ") = ''"
  end, "filter_blank")
end

-- Keeps rows whose str column is not empty or whitespace-only.
function DataFrame:filter_not_blank(column)
  return filter_string_condition(self, column, function(source)
    return "TRIM(" .. quote_identifier(source) .. ") <> ''"
  end, "filter_not_blank")
end

-- Keeps rows whose str column is exactly empty.
function DataFrame:filter_empty_string(column)
  return filter_string_condition(self, column, function(source)
    return quote_identifier(source) .. " = ''"
  end, "filter_empty_string")
end

-- Keeps rows whose str column is not empty.
function DataFrame:filter_not_empty_string(column)
  return filter_string_condition(self, column, function(source)
    return quote_identifier(source) .. " <> ''"
  end, "filter_not_empty_string")
end

-- Keeps rows whose string contains whitespace.
function DataFrame:filter_has_whitespace(column)
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(" .. quote_identifier(source) .. ", '[[:space:]]')"
  end, "filter_has_whitespace")
end

-- Keeps rows whose string contains no whitespace.
function DataFrame:filter_not_has_whitespace(column)
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:space:]]')"
  end, "filter_not_has_whitespace")
end

-- Keeps rows whose string contains a carriage return.
function DataFrame:filter_has_carriage_return(column)
  local literal = sql_scalar_literal("\r",
    "filter_has_carriage_return character")
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", " .. literal .. ") > 0"
  end, "filter_has_carriage_return")
end

-- Keeps rows whose string contains no carriage return.
function DataFrame:filter_not_has_carriage_return(column)
  local literal = sql_scalar_literal("\r",
    "filter_not_has_carriage_return character")
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", " .. literal .. ") = 0"
  end, "filter_not_has_carriage_return")
end

-- Keeps rows equal to a literal ignoring ASCII case.
function DataFrame:filter_equals_ignore_case(column, value)
  if type(value) ~= "string" then
    error("filter_equals_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "filter_equals_ignore_case value")
  return filter_string_condition(self, column, function(source)
    return "LOWER(" .. quote_identifier(source) .. ") = LOWER(" .. literal ..
      ")"
  end, "filter_equals_ignore_case")
end

-- Keeps rows equal to a literal.
function DataFrame:filter_equals(column, value)
  if type(value) ~= "string" then
    error("filter_equals value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "filter_equals value")
  return filter_string_condition(self, column, function(source)
    return quote_identifier(source) .. " = " .. literal
  end, "filter_equals")
end

-- Keeps rows different from a literal.
function DataFrame:filter_not_equals(column, value)
  if type(value) ~= "string" then
    error("filter_not_equals value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "filter_not_equals value")
  return filter_string_condition(self, column, function(source)
    return quote_identifier(source) .. " <> " .. literal
  end, "filter_not_equals")
end

-- Counts strings equal to a literal.
function DataFrame:count_equals(column, value)
  if type(value) ~= "string" then
    error("count_equals value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "count_equals value")
  return count_string_condition(self, column, function(quoted)
    return quoted .. " = " .. literal
  end, "count_equals")
end

-- Counts strings different from a literal.
function DataFrame:count_not_equals(column, value)
  if type(value) ~= "string" then
    error("count_not_equals value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "count_not_equals value")
  return count_string_condition(self, column, function(quoted)
    return quoted .. " <> " .. literal
  end, "count_not_equals")
end

-- Reports whether any string equals a literal.
function DataFrame:has_equals(column, value)
  return self:count_equals(column, value) > 0
end

-- Reports whether any string differs from a literal.
function DataFrame:has_not_equals(column, value)
  return self:count_not_equals(column, value) > 0
end

-- Keeps rows different from a literal.
function DataFrame:filter_not_eq(column, value)
  if type(value) ~= "string" then
    error("filter_not_eq value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "filter_not_eq value")
  return filter_string_condition(self, column, function(source)
    return quote_identifier(source) .. " <> " .. literal
  end, "filter_not_eq")
end

-- Counts strings equal to a literal.
function DataFrame:count_eq(column, value)
  if type(value) ~= "string" then
    error("count_eq value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "count_eq value")
  return count_string_condition(self, column, function(quoted)
    return quoted .. " = " .. literal
  end, "count_eq")
end

-- Counts strings different from a literal.
function DataFrame:count_not_eq(column, value)
  if type(value) ~= "string" then
    error("count_not_eq value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "count_not_eq value")
  return count_string_condition(self, column, function(quoted)
    return quoted .. " <> " .. literal
  end, "count_not_eq")
end

-- Reports whether any string equals a literal.
function DataFrame:has_eq(column, value)
  return self:count_eq(column, value) > 0
end

-- Reports whether any string differs from a literal.
function DataFrame:has_not_eq(column, value)
  return self:count_not_eq(column, value) > 0
end

-- Reports whether any string does not contain a non-empty literal.
function DataFrame:has_not_contains(column, needle)
  return self:count_not_contains(column, needle) > 0
end

-- Keeps rows whose string does not contain a literal ignoring ASCII case.
function DataFrame:filter_not_contains_ignore_case(column, needle)
  if type(needle) ~= "string" or needle == "" then
    error("filter_not_contains_ignore_case needle must be a non-empty string",
      2)
  end
  local literal = sql_scalar_literal(needle,
    "filter_not_contains_ignore_case needle")
  return filter_string_condition(self, column, function(source)
    return "STRPOS(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
      literal .. ")) = 0"
  end, "filter_not_contains_ignore_case")
end

-- Keeps rows whose string does not start with a prefix ignoring ASCII case.
function DataFrame:filter_not_starts_with_ignore_case(column, prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("filter_not_starts_with_ignore_case prefix must be a non-empty string",
      2)
  end
  local literal = sql_scalar_literal(prefix,
    "filter_not_starts_with_ignore_case prefix")
  return filter_string_condition(self, column, function(source)
    return "NOT STARTS_WITH(LOWER(" .. quote_identifier(source) ..
      "), LOWER(" .. literal .. "))"
  end, "filter_not_starts_with_ignore_case")
end

-- Keeps rows whose string does not end with a suffix ignoring ASCII case.
function DataFrame:filter_not_ends_with_ignore_case(column, suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("filter_not_ends_with_ignore_case suffix must be a non-empty string",
      2)
  end
  local literal = sql_scalar_literal(suffix,
    "filter_not_ends_with_ignore_case suffix")
  return filter_string_condition(self, column, function(source)
    return "NOT ENDS_WITH(LOWER(" .. quote_identifier(source) ..
      "), LOWER(" .. literal .. "))"
  end, "filter_not_ends_with_ignore_case")
end

-- Keeps rows different from a literal ignoring ASCII case.
function DataFrame:filter_not_equals_ignore_case(column, value)
  if type(value) ~= "string" then
    error("filter_not_equals_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value,
    "filter_not_equals_ignore_case value")
  return filter_string_condition(self, column, function(source)
    return "LOWER(" .. quote_identifier(source) .. ") <> LOWER(" .. literal ..
      ")"
  end, "filter_not_equals_ignore_case")
end

-- Counts strings equal to a literal ignoring ASCII case.
function DataFrame:count_equals_ignore_case(column, value)
  if type(value) ~= "string" then
    error("count_equals_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "count_equals_ignore_case value")
  return count_string_condition(self, column, function(quoted)
    return "LOWER(" .. quoted .. ") = LOWER(" .. literal .. ")"
  end, "count_equals_ignore_case")
end

-- Counts strings different from a literal ignoring ASCII case.
function DataFrame:count_not_equals_ignore_case(column, value)
  if type(value) ~= "string" then
    error("count_not_equals_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value,
    "count_not_equals_ignore_case value")
  return count_string_condition(self, column, function(quoted)
    return "LOWER(" .. quoted .. ") <> LOWER(" .. literal .. ")"
  end, "count_not_equals_ignore_case")
end

-- Reports whether any string equals a literal ignoring ASCII case.
function DataFrame:has_equals_ignore_case(column, value)
  return self:count_equals_ignore_case(column, value) > 0
end

-- Reports whether any string differs from a literal ignoring ASCII case.
function DataFrame:has_not_equals_ignore_case(column, value)
  return self:count_not_equals_ignore_case(column, value) > 0
end

-- Keeps rows whose string contains an ASCII space.
function DataFrame:filter_has_space(column)
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", ' ') > 0"
  end, "filter_has_space")
end

-- Keeps rows whose string contains a tab character.
function DataFrame:filter_has_tab(column)
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal("\t", "filter_has_tab character") .. ") > 0"
  end, "filter_has_tab")
end

-- Keeps rows whose string contains a newline character.
function DataFrame:filter_has_newline(column)
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal("\n", "filter_has_newline character") .. ") > 0"
  end, "filter_has_newline")
end

-- Keeps rows whose string contains an ASCII control character.
function DataFrame:filter_has_control(column)
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(" .. quote_identifier(source) .. ", '[[:cntrl:]]')"
  end, "filter_has_control")
end

-- Keeps rows whose string contains ASCII punctuation.
function DataFrame:filter_has_punctuation(column)
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(" .. quote_identifier(source) .. ", '[[:punct:]]')"
  end, "filter_has_punctuation")
end

-- Keeps rows whose string contains no ASCII space.
function DataFrame:filter_not_has_space(column)
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", ' ') = 0"
  end, "filter_not_has_space")
end

-- Keeps rows whose string contains no tab character.
function DataFrame:filter_not_has_tab(column)
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal("\t", "filter_not_has_tab character") .. ") = 0"
  end, "filter_not_has_tab")
end

-- Keeps rows whose string contains no newline character.
function DataFrame:filter_not_has_newline(column)
  return filter_string_condition(self, column, function(source)
    return "STRPOS(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal("\n", "filter_not_has_newline character") ..
      ") = 0"
  end, "filter_not_has_newline")
end

-- Keeps rows whose string contains no ASCII control character.
function DataFrame:filter_not_has_control(column)
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:cntrl:]]')"
  end, "filter_not_has_control")
end

-- Keeps rows whose string contains no ASCII punctuation.
function DataFrame:filter_not_has_punctuation(column)
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:punct:]]')"
  end, "filter_not_has_punctuation")
end

-- Keeps rows whose string contains an ASCII digit.
function DataFrame:filter_contains_digit(column)
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(" .. quote_identifier(source) .. ", '[0-9]')"
  end, "filter_contains_digit")
end

-- Keeps rows whose string contains an ASCII letter.
function DataFrame:filter_contains_letter(column)
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(" .. quote_identifier(source) .. ", '[A-Za-z]')"
  end, "filter_contains_letter")
end

-- Keeps rows whose string contains an uppercase ASCII letter.
function DataFrame:filter_contains_uppercase(column)
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(" .. quote_identifier(source) .. ", '[A-Z]')"
  end, "filter_contains_uppercase")
end

-- Keeps rows whose string contains a lowercase ASCII letter.
function DataFrame:filter_contains_lowercase(column)
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(" .. quote_identifier(source) .. ", '[a-z]')"
  end, "filter_contains_lowercase")
end

-- Keeps rows whose string contains an ASCII letter or digit.
function DataFrame:filter_contains_alphanumeric(column)
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(" .. quote_identifier(source) .. ", '[A-Za-z0-9]')"
  end, "filter_contains_alphanumeric")
end

-- Keeps rows whose string contains no ASCII digit.
function DataFrame:filter_not_contains_digit(column)
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", '[0-9]')"
  end, "filter_not_contains_digit")
end

-- Keeps rows whose string contains no ASCII letter.
function DataFrame:filter_not_contains_letter(column)
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", '[A-Za-z]')"
  end, "filter_not_contains_letter")
end

-- Keeps rows whose string contains no uppercase ASCII letter.
function DataFrame:filter_not_contains_uppercase(column)
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", '[A-Z]')"
  end, "filter_not_contains_uppercase")
end

-- Keeps rows whose string contains no lowercase ASCII letter.
function DataFrame:filter_not_contains_lowercase(column)
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", '[a-z]')"
  end, "filter_not_contains_lowercase")
end

-- Keeps rows whose string contains no ASCII letter or digit.
function DataFrame:filter_not_contains_alphanumeric(column)
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Za-z0-9]')"
  end, "filter_not_contains_alphanumeric")
end

-- Keeps rows whose str column matches a regular expression.
function DataFrame:filter_regex(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("filter_regex pattern must be a non-empty string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal(pattern, "filter_regex pattern") .. ")"
  end, "filter_regex")
end

-- Keeps rows whose str column does not match a regular expression.
function DataFrame:filter_not_regex(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("filter_not_regex pattern must be a non-empty string", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", " ..
      sql_scalar_literal(pattern, "filter_not_regex pattern") .. ")"
  end, "filter_not_regex")
end

-- Keeps rows with only ASCII letters and digits.
function DataFrame:filter_alnum(column)
  return self:filter_regex(column, '^[A-Za-z0-9]+$')
end

-- Keeps rows in lower_snake_case.
function DataFrame:filter_snake_case(column)
  return self:filter_regex(column, '^[a-z][a-z0-9_]*$')
end

-- Keeps rows in lower-kebab-case.
function DataFrame:filter_kebab_case(column)
  return self:filter_regex(column, '^[a-z][a-z0-9-]*$')
end

-- Keeps rows in lowerCamelCase.
function DataFrame:filter_camel_case(column)
  return self:filter_regex(column, '^[a-z]+([A-Z][a-z0-9]*)*$')
end

-- Keeps rows in PascalCase.
function DataFrame:filter_pascal_case(column)
  return self:filter_regex(column, '^[A-Z][A-Za-z0-9]*$')
end

-- Keeps rows with printable ASCII characters.
function DataFrame:filter_printable_ascii(column)
  return self:filter_regex(column, '^[ -~]+$')
end

-- Keeps rows in UPPER_SNAKE_CASE.
function DataFrame:filter_upper_snake_case(column)
  return self:filter_regex(column, '^[A-Z][A-Z0-9_]*$')
end

-- Keeps rows in UPPER-KEBAB-CASE.
function DataFrame:filter_upper_kebab_case(column)
  return self:filter_regex(column, '^[A-Z][A-Z0-9-]*$')
end

-- Keeps rows in Title Case words.
function DataFrame:filter_title_case(column)
  return self:filter_regex(column, '^[A-Z][a-z]+( [A-Z][a-z]+)*$')
end

-- Keeps rows in Sentence case words.
function DataFrame:filter_sentence_case(column)
  return self:filter_regex(column, '^[A-Z][a-z]*( [a-z]+)*$')
end

-- Keeps rows with only ASCII letters.
function DataFrame:filter_alpha(column)
  return self:filter_regex(column, '^[A-Za-z]+$')
end

-- Keeps rows with only ASCII digits.
function DataFrame:filter_digit(column)
  return self:filter_regex(column, '^[0-9]+$')
end

-- Keeps rows with printable ASCII characters.
function DataFrame:filter_ascii(column)
  return self:filter_regex(column, '^[ -~]+$')
end

-- Keeps rows that are uppercase with a cased character.
function DataFrame:filter_uppercase(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return "(" .. quoted .. " = UPPER(" .. quoted .. ") AND " .. quoted ..
      " <> LOWER(" .. quoted .. "))"
  end, "filter_uppercase")
end

-- Keeps rows that are lowercase with a cased character.
function DataFrame:filter_lowercase(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return "(" .. quoted .. " = LOWER(" .. quoted .. ") AND " .. quoted ..
      " <> UPPER(" .. quoted .. "))"
  end, "filter_lowercase")
end

-- Keeps rows that are not only ASCII letters.
function DataFrame:filter_not_alpha(column)
  return self:filter_not_regex(column, '^[A-Za-z]+$')
end

-- Keeps rows that are not only ASCII digits.
function DataFrame:filter_not_digit(column)
  return self:filter_not_regex(column, '^[0-9]+$')
end

-- Keeps rows containing non-printable or non-ASCII characters.
function DataFrame:filter_not_ascii(column)
  return self:filter_not_regex(column, '^[ -~]+$')
end

-- Keeps rows that are not uppercase.
function DataFrame:filter_not_uppercase(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return "NOT (" .. quoted .. " = UPPER(" .. quoted .. ") AND " .. quoted ..
      " <> LOWER(" .. quoted .. "))"
  end, "filter_not_uppercase")
end

-- Keeps rows that are not lowercase.
function DataFrame:filter_not_lowercase(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return "NOT (" .. quoted .. " = LOWER(" .. quoted .. ") AND " .. quoted ..
      " <> UPPER(" .. quoted .. "))"
  end, "filter_not_lowercase")
end

-- Keeps rows that are not only ASCII letters and digits.
function DataFrame:filter_not_alnum(column)
  return self:filter_not_regex(column, '^[A-Za-z0-9]+$')
end

-- Keeps rows that are not lower_snake_case.
function DataFrame:filter_not_snake_case(column)
  return self:filter_not_regex(column, '^[a-z][a-z0-9_]*$')
end

-- Keeps rows that are not lower-kebab-case.
function DataFrame:filter_not_kebab_case(column)
  return self:filter_not_regex(column, '^[a-z][a-z0-9-]*$')
end

-- Keeps rows that are not lowerCamelCase.
function DataFrame:filter_not_camel_case(column)
  return self:filter_not_regex(column, '^[a-z]+([A-Z][a-z0-9]*)*$')
end

-- Keeps rows that are not PascalCase.
function DataFrame:filter_not_pascal_case(column)
  return self:filter_not_regex(column, '^[A-Z][A-Za-z0-9]*$')
end

-- Keeps rows that are optionally signed integer strings.
function DataFrame:filter_integer_string(column)
  return self:filter_regex(column, '^[+-]?[0-9]+$')
end

-- Keeps rows that are optionally signed decimal strings.
function DataFrame:filter_decimal_string(column)
  return self:filter_regex(column, '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$')
end

-- Keeps rows that are hexadecimal strings.
function DataFrame:filter_hex_string(column)
  return self:filter_regex(column, '^[0-9A-Fa-f]+$')
end

-- Keeps rows with canonical UUID shape.
function DataFrame:filter_uuid(column)
  return self:filter_regex(column,
    '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-' ..
    '[0-9A-Fa-f]{12}$')
end

-- Keeps rows with simple email shape.
function DataFrame:filter_email(column)
  return self:filter_regex(column, '^[^@ ]+@[^@ ]+[.][^@ ]+$')
end

-- Keeps rows with dotted-quad IPv4 shape.
function DataFrame:filter_ipv4(column)
  return self:filter_regex(column,
    '^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])[.]){3}' ..
    '(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$')
end

-- Keeps rows with scheme-based URL shape.
function DataFrame:filter_url(column)
  return self:filter_regex(column, '^[A-Za-z][A-Za-z0-9+.-]*://[^ ]+$')
end

-- Keeps rows with YYYY-MM-DD shape.
function DataFrame:filter_date_string(column)
  return self:filter_regex(column, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
end

-- Keeps rows with HH:MM or HH:MM:SS shape.
function DataFrame:filter_time_string(column)
  return self:filter_regex(column, '^[0-9]{2}:[0-9]{2}(:[0-9]{2})?$')
end

-- Keeps rows with date-and-time shape.
function DataFrame:filter_datetime_string(column)
  return self:filter_regex(column,
    '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}(:[0-9]{2})?$')
end

-- Keeps rows that are not optionally signed integer strings.
function DataFrame:filter_not_integer_string(column)
  return self:filter_not_regex(column, '^[+-]?[0-9]+$')
end

-- Keeps rows that are not optionally signed decimal strings.
function DataFrame:filter_not_decimal_string(column)
  return self:filter_not_regex(column,
    '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$')
end

-- Keeps rows that are not hexadecimal strings.
function DataFrame:filter_not_hex_string(column)
  return self:filter_not_regex(column, '^[0-9A-Fa-f]+$')
end

-- Keeps rows without canonical UUID shape.
function DataFrame:filter_not_uuid(column)
  return self:filter_not_regex(column,
    '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-' ..
    '[0-9A-Fa-f]{12}$')
end

-- Keeps rows without simple email shape.
function DataFrame:filter_not_email(column)
  return self:filter_not_regex(column, '^[^@ ]+@[^@ ]+[.][^@ ]+$')
end

-- Keeps rows without dotted-quad IPv4 shape.
function DataFrame:filter_not_ipv4(column)
  return self:filter_not_regex(column,
    '^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])[.]){3}' ..
    '(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$')
end

-- Keeps rows without scheme-based URL shape.
function DataFrame:filter_not_url(column)
  return self:filter_not_regex(column, '^[A-Za-z][A-Za-z0-9+.-]*://[^ ]+$')
end

-- Keeps rows without YYYY-MM-DD shape.
function DataFrame:filter_not_date_string(column)
  return self:filter_not_regex(column, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
end

-- Keeps rows without HH:MM or HH:MM:SS shape.
function DataFrame:filter_not_time_string(column)
  return self:filter_not_regex(column, '^[0-9]{2}:[0-9]{2}(:[0-9]{2})?$')
end

-- Keeps rows without date-and-time shape.
function DataFrame:filter_not_datetime_string(column)
  return self:filter_not_regex(column,
    '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}(:[0-9]{2})?$')
end

-- Keeps rows that are not UPPER_SNAKE_CASE.
function DataFrame:filter_not_upper_snake_case(column)
  return self:filter_not_regex(column, '^[A-Z][A-Z0-9_]*$')
end

-- Keeps rows that are not UPPER-KEBAB-CASE.
function DataFrame:filter_not_upper_kebab_case(column)
  return self:filter_not_regex(column, '^[A-Z][A-Z0-9-]*$')
end

-- Keeps rows that are not Title Case words.
function DataFrame:filter_not_title_case(column)
  return self:filter_not_regex(column, '^[A-Z][a-z]+( [A-Z][a-z]+)*$')
end

-- Keeps rows that are not Sentence case words.
function DataFrame:filter_not_sentence_case(column)
  return self:filter_not_regex(column, '^[A-Z][a-z]*( [a-z]+)*$')
end

-- Keeps rows containing non-printable or non-ASCII characters.
function DataFrame:filter_not_printable_ascii(column)
  return self:filter_not_regex(column, '^[ -~]+$')
end

local function filter_column_comparison(self, left, right, operator, label)
  if type(left) ~= "string" or left == "" then
    error(label .. " left column must be a non-empty string", 2)
  end
  if type(right) ~= "string" or right == "" then
    error(label .. " right column must be a non-empty string", 2)
  end
  local left_name = subset_columns(self, left, label)[1]
  local right_name = subset_columns(self, right, label)[1]
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(left_name) ..
    " " .. operator .. " " .. quote_identifier(right_name))
end

-- Keeps rows where two columns are equal.
function DataFrame:filter_eq_column(left, right)
  return filter_column_comparison(self, left, right, "=", "filter_eq_column")
end

-- Counts rows where two columns are equal.
function DataFrame:count_eq_column(left, right)
  local filtered = self:filter_eq_column(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has two equal columns.
function DataFrame:has_eq_column(left, right)
  local filtered = self:filter_eq_column(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Keeps rows where two columns differ.
function DataFrame:filter_ne_column(left, right)
  return filter_column_comparison(self, left, right, "<>", "filter_ne_column")
end

-- Counts rows where two columns differ.
function DataFrame:count_ne_column(left, right)
  local filtered = self:filter_ne_column(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has two differing columns.
function DataFrame:has_ne_column(left, right)
  local filtered = self:filter_ne_column(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Keeps rows where left < right.
function DataFrame:filter_less_column(left, right)
  return filter_column_comparison(self, left, right, "<",
    "filter_less_column")
end

-- Counts rows where left < right.
function DataFrame:count_less_column(left, right)
  local filtered = self:filter_less_column(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has left < right.
function DataFrame:has_less_column(left, right)
  local filtered = self:filter_less_column(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Keeps rows where left <= right.
function DataFrame:filter_less_equal_column(left, right)
  return filter_column_comparison(self, left, right, "<=",
    "filter_less_equal_column")
end

-- Counts rows where left <= right.
function DataFrame:count_less_equal_column(left, right)
  local filtered = self:filter_less_equal_column(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has left <= right.
function DataFrame:has_less_equal_column(left, right)
  local filtered = self:filter_less_equal_column(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Keeps rows where left > right.
function DataFrame:filter_greater_column(left, right)
  return filter_column_comparison(self, left, right, ">",
    "filter_greater_column")
end

-- Counts rows where left > right.
function DataFrame:count_greater_column(left, right)
  local filtered = self:filter_greater_column(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has left > right.
function DataFrame:has_greater_column(left, right)
  local filtered = self:filter_greater_column(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Keeps rows where left >= right.
function DataFrame:filter_greater_equal_column(left, right)
  return filter_column_comparison(self, left, right, ">=",
    "filter_greater_equal_column")
end

-- Counts rows where left >= right.
function DataFrame:count_greater_equal_column(left, right)
  local filtered = self:filter_greater_equal_column(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has left >= right.
function DataFrame:has_greater_equal_column(left, right)
  local filtered = self:filter_greater_equal_column(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Keeps rows where two string columns are equal, ignoring ASCII case.
function DataFrame:filter_eq_column_ignore_case(left, right)
  local left_name = string_marker_column(self, left,
    "filter_eq_column_ignore_case")
  local right_name = string_marker_column(self, right,
    "filter_eq_column_ignore_case")
  return self:sql("SELECT * FROM df WHERE LOWER(" ..
    quote_identifier(left_name) .. ") = LOWER(" ..
    quote_identifier(right_name) .. ")")
end

-- Keeps rows where two string columns differ, ignoring ASCII case.
function DataFrame:filter_ne_column_ignore_case(left, right)
  local left_name = string_marker_column(self, left,
    "filter_ne_column_ignore_case")
  local right_name = string_marker_column(self, right,
    "filter_ne_column_ignore_case")
  return self:sql("SELECT * FROM df WHERE LOWER(" ..
    quote_identifier(left_name) .. ") <> LOWER(" ..
    quote_identifier(right_name) .. ")")
end

-- Counts rows where two string columns are equal, ignoring ASCII case.
function DataFrame:count_eq_column_ignore_case(left, right)
  local filtered = self:filter_eq_column_ignore_case(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has two equal string columns ignoring ASCII case.
function DataFrame:has_eq_column_ignore_case(left, right)
  local filtered = self:filter_eq_column_ignore_case(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Counts rows where two string columns differ, ignoring ASCII case.
function DataFrame:count_ne_column_ignore_case(left, right)
  local filtered = self:filter_ne_column_ignore_case(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has two differing string columns ignoring case.
function DataFrame:has_ne_column_ignore_case(left, right)
  local filtered = self:filter_ne_column_ignore_case(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Keeps rows where left < right, ignoring ASCII case.
function DataFrame:filter_less_column_ignore_case(left, right)
  local left_name = string_marker_column(self, left,
    "filter_less_column_ignore_case")
  local right_name = string_marker_column(self, right,
    "filter_less_column_ignore_case")
  return self:sql("SELECT * FROM df WHERE LOWER(" ..
    quote_identifier(left_name) .. ") < LOWER(" ..
    quote_identifier(right_name) .. ")")
end

-- Keeps rows where left <= right, ignoring ASCII case.
function DataFrame:filter_less_equal_column_ignore_case(left, right)
  local left_name = string_marker_column(self, left,
    "filter_less_equal_column_ignore_case")
  local right_name = string_marker_column(self, right,
    "filter_less_equal_column_ignore_case")
  return self:sql("SELECT * FROM df WHERE LOWER(" ..
    quote_identifier(left_name) .. ") <= LOWER(" ..
    quote_identifier(right_name) .. ")")
end

-- Keeps rows where left > right, ignoring ASCII case.
function DataFrame:filter_greater_column_ignore_case(left, right)
  local left_name = string_marker_column(self, left,
    "filter_greater_column_ignore_case")
  local right_name = string_marker_column(self, right,
    "filter_greater_column_ignore_case")
  return self:sql("SELECT * FROM df WHERE LOWER(" ..
    quote_identifier(left_name) .. ") > LOWER(" ..
    quote_identifier(right_name) .. ")")
end

-- Keeps rows where left >= right, ignoring ASCII case.
function DataFrame:filter_greater_equal_column_ignore_case(left, right)
  local left_name = string_marker_column(self, left,
    "filter_greater_equal_column_ignore_case")
  local right_name = string_marker_column(self, right,
    "filter_greater_equal_column_ignore_case")
  return self:sql("SELECT * FROM df WHERE LOWER(" ..
    quote_identifier(left_name) .. ") >= LOWER(" ..
    quote_identifier(right_name) .. ")")
end

-- Counts rows where left < right, ignoring ASCII case.
function DataFrame:count_less_column_ignore_case(left, right)
  local filtered = self:filter_less_column_ignore_case(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has left < right, ignoring ASCII case.
function DataFrame:has_less_column_ignore_case(left, right)
  local filtered = self:filter_less_column_ignore_case(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Counts rows where left <= right, ignoring ASCII case.
function DataFrame:count_less_equal_column_ignore_case(left, right)
  local filtered = self:filter_less_equal_column_ignore_case(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has left <= right, ignoring ASCII case.
function DataFrame:has_less_equal_column_ignore_case(left, right)
  local filtered = self:filter_less_equal_column_ignore_case(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Counts rows where left > right, ignoring ASCII case.
function DataFrame:count_greater_column_ignore_case(left, right)
  local filtered = self:filter_greater_column_ignore_case(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has left > right, ignoring ASCII case.
function DataFrame:has_greater_column_ignore_case(left, right)
  local filtered = self:filter_greater_column_ignore_case(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Counts rows where left >= right, ignoring ASCII case.
function DataFrame:count_greater_equal_column_ignore_case(left, right)
  local filtered = self:filter_greater_equal_column_ignore_case(left, right)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has left >= right, ignoring ASCII case.
function DataFrame:has_greater_equal_column_ignore_case(left, right)
  local filtered = self:filter_greater_equal_column_ignore_case(left, right)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Keeps rows where a numeric column is between two numeric columns.
function DataFrame:filter_between_columns(column, lower, upper)
  local source = numeric_column_name(self, column, "filter_between_columns")
  local lower_name = numeric_column_name(self, lower, "filter_between_columns")
  local upper_name = numeric_column_name(self, upper, "filter_between_columns")
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    " BETWEEN " .. quote_identifier(lower_name) .. " AND " ..
    quote_identifier(upper_name))
end

-- Counts rows where a numeric column is between two numeric columns.
function DataFrame:count_between_columns(column, lower, upper)
  local filtered = self:filter_between_columns(column, lower, upper)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has a numeric column between two numeric columns.
function DataFrame:has_between_columns(column, lower, upper)
  local filtered = self:filter_between_columns(column, lower, upper)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Keeps rows where a numeric column is outside two numeric columns.
function DataFrame:filter_not_between_columns(column, lower, upper)
  local source = numeric_column_name(self, column,
    "filter_not_between_columns")
  local lower_name = numeric_column_name(self, lower,
    "filter_not_between_columns")
  local upper_name = numeric_column_name(self, upper,
    "filter_not_between_columns")
  return self:sql("SELECT * FROM df WHERE " .. quote_identifier(source) ..
    " NOT BETWEEN " .. quote_identifier(lower_name) .. " AND " ..
    quote_identifier(upper_name))
end

-- Counts rows where a numeric column is outside two numeric columns.
function DataFrame:count_not_between_columns(column, lower, upper)
  local filtered = self:filter_not_between_columns(column, lower, upper)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row has a numeric column outside two numeric columns.
function DataFrame:has_not_between_columns(column, lower, upper)
  local filtered = self:filter_not_between_columns(column, lower, upper)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

local function marker_frame(frame, name, condition, label)
  name = marker_column(frame, name, label)
  return frame:sql("SELECT *, CASE WHEN " .. condition ..
    " THEN true ELSE false END AS " .. quote_identifier(name) .. " FROM df")
end

local function append_expression(frame, name, expression, label)
  name = marker_column(frame, name, label)
  return frame:sql("SELECT *, " .. expression .. " AS " ..
    quote_identifier(name) .. " FROM df")
end

local function window_order(frame, columns, label)
  local selected = subset_columns(frame, columns, label)
  if selected == nil then
    error(label .. " columns must be a column name or a list of names", 2)
  end
  local parts = {}
  for _, name in ipairs(selected) do
    parts[#parts + 1] = quote_identifier(name)
  end
  return table.concat(parts, ", ")
end

local function window_group_order(frame, keys, column, label)
  local selected = subset_columns(frame, keys, label)
  if selected == nil then
    error(label .. " keys must be a column name or a list of names", 2)
  end
  local parts = {}
  for _, name in ipairs(selected) do
    parts[#parts + 1] = quote_identifier(name)
  end
  local order = window_order(frame, column, label)
  return "PARTITION BY " .. table.concat(parts, ", ") .. " ORDER BY " .. order
end

-- Appends a 1-based row number ordered by a column or column list.
function DataFrame:row_number_by(columns, name)
  return append_expression(self, name,
    "ROW_NUMBER() OVER (ORDER BY " .. window_order(self, columns,
      "row_number_by") .. ")", "row_number_by")
end

-- Appends a row number ordered ascending by one column.
function DataFrame:row_number(column, name)
  return self:row_number_by(column, name or "row_number")
end

-- Appends a row number ordered descending by one column.
function DataFrame:row_number_desc(column, name)
  local order = window_order(self, column, "row_number_desc")
  return append_expression(self, name,
    "ROW_NUMBER() OVER (ORDER BY " .. order .. " DESC)", "row_number_desc")
end

-- Appends a row number within key partitions, ascending by a column.
function DataFrame:group_row_number(keys, column, name)
  local window = window_group_order(self, keys, column, "group_row_number")
  return append_expression(self, name,
    "ROW_NUMBER() OVER (" .. window .. ")", "group_row_number")
end

-- Appends a row number within key partitions, descending by a column.
function DataFrame:group_row_number_desc(keys, column, name)
  local window = window_group_order(self, keys, column,
    "group_row_number_desc")
  return append_expression(self, name,
    "ROW_NUMBER() OVER (" .. window .. " DESC)", "group_row_number_desc")
end

-- Appends a 0..1 percent rank ordered ascending by a numeric column.
function DataFrame:percent_rank(column, name)
  local source = numeric_column_name(self, column, "percent_rank")
  return append_expression(self, name,
    "((ROW_NUMBER() OVER (ORDER BY " .. quote_identifier(source) ..
    ") - 1) / NULLIF(COUNT(*) OVER () - 1, 0))", "percent_rank")
end

local function cumulative_share(self, column, multiplier, label, name,
    remaining)
  local source = numeric_column_name(self, column, label)
  local total = self:sum(source)
  if total == nil or total == json.null or total == 0 then
    error(label .. " column total must be non-zero", 2)
  end
  local cumulative = self:cum_sum(source)
  local quoted = quote_identifier(source)
  local literal = sql_scalar_literal(total, label .. " total")
  local expression
  if remaining then
    expression = "(1 - " .. quoted .. " / " .. literal .. ")"
  else
    expression = "(" .. quoted .. " * " .. tostring(multiplier) .. ") / " ..
      literal
  end
  local result = append_expression(cumulative, name, expression, label)
  cumulative:close()
  return result
end

-- Appends the cumulative fraction of the column total.
function DataFrame:cum_fraction(column, name)
  return cumulative_share(self, column, 1, "cum_fraction", name, false)
end

-- Appends the cumulative percentage of the column total.
function DataFrame:cum_percent(column, name)
  return cumulative_share(self, column, 100, "cum_percent", name, false)
end

-- Appends the cumulative permille of the column total.
function DataFrame:cum_permille(column, name)
  return cumulative_share(self, column, 1000, "cum_permille", name, false)
end

-- Appends the cumulative basis points of the column total.
function DataFrame:cum_basis_points(column, name)
  return cumulative_share(self, column, 10000, "cum_basis_points", name, false)
end

-- Appends the remaining fraction after each cumulative row.
function DataFrame:cum_remaining_fraction(column, name)
  return cumulative_share(self, column, nil, "cum_remaining_fraction", name,
    true)
end

local function group_window(self, keys, column, function_name, label, name)
  local selected = subset_columns(self, keys, label)
  if selected == nil then
    error(label .. " keys must be a column name or a list of names", 2)
  end
  local source = numeric_column_name(self, column, label)
  local partitions = {}
  for _, key in ipairs(selected) do
    partitions[#partitions + 1] = quote_identifier(key)
  end
  return append_expression(self, name,
    function_name .. "(" .. quote_identifier(source) ..
    ") OVER (PARTITION BY " .. table.concat(partitions, ", ") .. ")", label)
end

-- Appends the group sum to every row.
function DataFrame:group_sum_over(keys, column, name)
  return group_window(self, keys, column, "SUM", "group_sum_over", name)
end

-- Appends the group mean to every row.
function DataFrame:group_mean_over(keys, column, name)
  return group_window(self, keys, column, "AVG", "group_mean_over", name)
end

-- Appends the group minimum to every row.
function DataFrame:group_min_over(keys, column, name)
  return group_window(self, keys, column, "MIN", "group_min_over", name)
end

-- Appends the group maximum to every row.
function DataFrame:group_max_over(keys, column, name)
  return group_window(self, keys, column, "MAX", "group_max_over", name)
end

-- True when a string column contains a non-empty literal substring.
function DataFrame:contains(column, needle, name)
  local source = string_marker_column(self, column, "contains")
  if type(needle) ~= "string" or needle == "" then
    error("contains needle must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(needle, "contains needle")
  return marker_frame(self, name,
    "STRPOS(" .. quote_identifier(source) .. ", " .. literal .. ") > 0",
    "contains")
end

-- True when a string column starts with a non-empty literal prefix.
function DataFrame:starts_with(column, prefix, name)
  local source = string_marker_column(self, column, "starts_with")
  if type(prefix) ~= "string" or prefix == "" then
    error("starts_with prefix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(prefix, "starts_with prefix")
  return marker_frame(self, name,
    "STARTS_WITH(" .. quote_identifier(source) .. ", " .. literal .. ")",
    "starts_with")
end

-- True when a string column ends with a non-empty literal suffix.
function DataFrame:ends_with(column, suffix, name)
  local source = string_marker_column(self, column, "ends_with")
  if type(suffix) ~= "string" or suffix == "" then
    error("ends_with suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix, "ends_with suffix")
  return marker_frame(self, name,
    "ENDS_WITH(" .. quote_identifier(source) .. ", " .. literal .. ")",
    "ends_with")
end

-- True when a string column contains a literal, ignoring ASCII case.
function DataFrame:contains_ignore_case(column, needle, name)
  local source = string_marker_column(self, column, "contains_ignore_case")
  if type(needle) ~= "string" or needle == "" then
    error("contains_ignore_case needle must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(needle, "contains_ignore_case needle")
  return marker_frame(self, name,
    "STRPOS(LOWER(" .. quote_identifier(source) .. "), LOWER(" .. literal ..
    ")) > 0", "contains_ignore_case")
end

-- True when a string column does not contain a literal, ignoring ASCII case.
function DataFrame:not_contains_ignore_case(column, needle, name)
  local source = string_marker_column(self, column,
    "not_contains_ignore_case")
  if type(needle) ~= "string" or needle == "" then
    error("not_contains_ignore_case needle must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(needle,
    "not_contains_ignore_case needle")
  return marker_frame(self, name,
    "STRPOS(LOWER(" .. quote_identifier(source) .. "), LOWER(" .. literal ..
    ")) = 0", "not_contains_ignore_case")
end

-- True when a string column starts with a literal, ignoring ASCII case.
function DataFrame:starts_with_ignore_case(column, prefix, name)
  local source = string_marker_column(self, column,
    "starts_with_ignore_case")
  if type(prefix) ~= "string" or prefix == "" then
    error("starts_with_ignore_case prefix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(prefix,
    "starts_with_ignore_case prefix")
  return marker_frame(self, name,
    "STARTS_WITH(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
    literal .. "))", "starts_with_ignore_case")
end

-- True when a string column does not start with a literal, ignoring case.
function DataFrame:not_starts_with_ignore_case(column, prefix, name)
  local source = string_marker_column(self, column,
    "not_starts_with_ignore_case")
  if type(prefix) ~= "string" or prefix == "" then
    error("not_starts_with_ignore_case prefix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(prefix,
    "not_starts_with_ignore_case prefix")
  return marker_frame(self, name,
    "NOT STARTS_WITH(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
    literal .. "))", "not_starts_with_ignore_case")
end

-- True when a string column ends with a literal, ignoring ASCII case.
function DataFrame:ends_with_ignore_case(column, suffix, name)
  local source = string_marker_column(self, column, "ends_with_ignore_case")
  if type(suffix) ~= "string" or suffix == "" then
    error("ends_with_ignore_case suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix, "ends_with_ignore_case suffix")
  return marker_frame(self, name,
    "ENDS_WITH(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
    literal .. "))", "ends_with_ignore_case")
end

-- True when a string column does not end with a literal, ignoring case.
function DataFrame:not_ends_with_ignore_case(column, suffix, name)
  local source = string_marker_column(self, column,
    "not_ends_with_ignore_case")
  if type(suffix) ~= "string" or suffix == "" then
    error("not_ends_with_ignore_case suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix,
    "not_ends_with_ignore_case suffix")
  return marker_frame(self, name,
    "NOT ENDS_WITH(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
    literal .. "))", "not_ends_with_ignore_case")
end

-- True when a string equals a literal, ignoring ASCII case.
function DataFrame:equals_ignore_case(column, value, name)
  local source = string_marker_column(self, column, "equals_ignore_case")
  if type(value) ~= "string" then
    error("equals_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "equals_ignore_case value")
  return marker_frame(self, name,
    "LOWER(" .. quote_identifier(source) .. ") = LOWER(" .. literal .. ")",
    "equals_ignore_case")
end

-- True when a string differs from a literal, ignoring ASCII case.
function DataFrame:not_equals_ignore_case(column, value, name)
  local source = string_marker_column(self, column, "not_equals_ignore_case")
  if type(value) ~= "string" then
    error("not_equals_ignore_case value must be a string", 2)
  end
  local literal = sql_scalar_literal(value, "not_equals_ignore_case value")
  return marker_frame(self, name,
    "LOWER(" .. quote_identifier(source) .. ") <> LOWER(" .. literal .. ")",
    "not_equals_ignore_case")
end

local function nonempty_string_list(values, label)
  if type(values) ~= "table" or #values == 0 then
    error(label .. " values must be a non-empty list of strings", 2)
  end
  local keys = {}
  for key in pairs(values) do
    if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
      error(label .. " values must be a contiguous list", 2)
    end
    keys[#keys + 1] = key
  end
  table.sort(keys)
  for index, key in ipairs(keys) do
    if key ~= index then
      error(label .. " values must be a contiguous list", 2)
    end
    local value = values[index]
    if type(value) ~= "string" or value == "" then
      error(label .. " values entries must be non-empty strings", 2)
    end
  end
  return values
end

local function any_string_marker(self, column, values, build, label, name,
    negate)
  local source = string_marker_column(self, column, label)
  local list = nonempty_string_list(values, label)
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    parts[index] = build(quoted, sql_scalar_literal(value,
      label .. " value"))
  end
  local condition = "(" .. table.concat(parts, " OR ") .. ")"
  if negate then
    condition = "NOT " .. condition
  end
  return marker_frame(self, name, condition, label)
end

-- True when a string contains any of the listed literals.
function DataFrame:contains_any(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
  end, "contains_any", name, false)
end

-- True when a string contains none of the listed literals.
function DataFrame:not_contains_any(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
  end, "not_contains_any", name, true)
end

-- True when a string starts with any of the listed prefixes.
function DataFrame:starts_with_any(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "starts_with_any", name, false)
end

-- True when a string ends with any of the listed suffixes.
function DataFrame:ends_with_any(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "ends_with_any", name, false)
end

-- True when a string contains any listed literal, ignoring ASCII case.
function DataFrame:contains_any_ignore_case(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
  end, "contains_any_ignore_case", name, false)
end

-- True when a string starts with any listed prefix, ignoring ASCII case.
function DataFrame:starts_with_any_ignore_case(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "starts_with_any_ignore_case", name, false)
end

-- True when a string ends with any listed suffix, ignoring ASCII case.
function DataFrame:ends_with_any_ignore_case(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "ends_with_any_ignore_case", name, false)
end

-- True when a string contains none of the listed literals, ignoring case.
function DataFrame:not_contains_any_ignore_case(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
  end, "not_contains_any_ignore_case", name, true)
end

-- True when a string starts with none of the listed prefixes, ignoring case.
function DataFrame:not_starts_with_any_ignore_case(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "not_starts_with_any_ignore_case", name, true)
end

-- True when a string ends with none of the listed suffixes, ignoring case.
function DataFrame:not_ends_with_any_ignore_case(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "not_ends_with_any_ignore_case", name, true)
end

-- True when a string matches any listed SQL LIKE pattern, ignoring case.
function DataFrame:like_any_ignore_case(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return quoted .. " ILIKE " .. literal
  end, "like_any_ignore_case", name, false)
end

-- True when a string matches any of the listed SQL LIKE patterns.
function DataFrame:like_any(column, values, name)
  return any_string_marker(self, column, values, function(quoted, literal)
    return quoted .. " LIKE " .. literal
  end, "like_any", name, false)
end

local function filter_any_string(self, column, values, build, label, negate)
  local source = string_marker_column(self, column, label)
  local list = nonempty_string_list(values, label)
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    parts[index] = build(quoted, sql_scalar_literal(value,
      label .. " value"))
  end
  local condition = "(" .. table.concat(parts, " OR ") .. ")"
  if negate then
    condition = "NOT " .. condition
  end
  return self:sql("SELECT * FROM df WHERE " .. condition)
end

-- Keeps rows containing any listed literal.
function DataFrame:filter_contains_any(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
  end, "filter_contains_any", false)
end

-- Keeps rows containing none of the listed literals.
function DataFrame:filter_not_contains_any(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
  end, "filter_not_contains_any", true)
end

-- Keeps rows starting with any listed prefix.
function DataFrame:filter_starts_with_any(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "filter_starts_with_any", false)
end

-- Keeps rows ending with any listed suffix.
function DataFrame:filter_ends_with_any(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "filter_ends_with_any", false)
end

-- Keeps rows starting with none of the listed prefixes.
function DataFrame:filter_not_starts_with_any(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "filter_not_starts_with_any", true)
end

-- Keeps rows ending with none of the listed suffixes.
function DataFrame:filter_not_ends_with_any(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "filter_not_ends_with_any", true)
end

-- Keeps rows matching none of the listed SQL LIKE patterns.
function DataFrame:filter_not_like_any(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return quoted .. " LIKE " .. literal
  end, "filter_not_like_any", true)
end

-- Keeps rows containing any listed literal, ignoring ASCII case.
function DataFrame:filter_contains_any_ignore_case(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
  end, "filter_contains_any_ignore_case", false)
end

-- Keeps rows containing none of the listed literals, ignoring ASCII case.
function DataFrame:filter_not_contains_any_ignore_case(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
  end, "filter_not_contains_any_ignore_case", true)
end

-- Keeps rows starting with any listed prefix, ignoring ASCII case.
function DataFrame:filter_starts_with_any_ignore_case(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "filter_starts_with_any_ignore_case", false)
end

-- Keeps rows ending with any listed suffix, ignoring ASCII case.
function DataFrame:filter_ends_with_any_ignore_case(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "filter_ends_with_any_ignore_case", false)
end

-- Keeps rows matching any listed SQL LIKE pattern, ignoring ASCII case.
function DataFrame:filter_like_any_ignore_case(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return quoted .. " ILIKE " .. literal
  end, "filter_like_any_ignore_case", false)
end

-- Keeps rows starting with none of the listed prefixes, ignoring ASCII case.
function DataFrame:filter_not_starts_with_any_ignore_case(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "filter_not_starts_with_any_ignore_case", true)
end

-- Keeps rows ending with none of the listed suffixes, ignoring ASCII case.
function DataFrame:filter_not_ends_with_any_ignore_case(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "filter_not_ends_with_any_ignore_case", true)
end

-- Keeps rows matching none of the listed SQL LIKE patterns, ignoring case.
function DataFrame:filter_not_like_any_ignore_case(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return quoted .. " ILIKE " .. literal
  end, "filter_not_like_any_ignore_case", true)
end

-- Counts strings containing any listed literal, ignoring ASCII case.
function DataFrame:count_contains_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
    end, "count_contains_any_ignore_case", false)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Counts strings containing none of the listed literals, ignoring ASCII case.
function DataFrame:count_not_contains_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
    end, "count_not_contains_any_ignore_case", true)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Counts strings starting with any listed prefix, ignoring ASCII case.
function DataFrame:count_starts_with_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal ..
        "))"
    end, "count_starts_with_any_ignore_case", false)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Counts strings ending with any listed suffix, ignoring ASCII case.
function DataFrame:count_ends_with_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
    end, "count_ends_with_any_ignore_case", false)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Counts strings matching any listed SQL LIKE pattern, ignoring case.
function DataFrame:count_like_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return quoted .. " ILIKE " .. literal
    end, "count_like_any_ignore_case", false)
  local count = filtered:shape()
  filtered:close()
  return count
end

local function filter_all_contains_ignore_case(self, column, values, negate,
    label)
  local source = string_marker_column(self, column, label)
  local list = nonempty_string_list(values, label)
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    local literal = sql_scalar_literal(value, label .. " value")
    parts[index] = "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal ..
      ")) > 0"
  end
  local condition = "(" .. table.concat(parts, " AND ") .. ")"
  if negate then
    condition = "NOT " .. condition
  end
  return self:sql("SELECT * FROM df WHERE " .. condition)
end

-- Keeps rows containing every listed literal, ignoring ASCII case.
function DataFrame:filter_contains_all_ignore_case(column, values)
  return filter_all_contains_ignore_case(self, column, values, false,
    "filter_contains_all_ignore_case")
end

-- Keeps rows that do not contain every listed literal, ignoring ASCII case.
function DataFrame:filter_not_contains_all_ignore_case(column, values)
  return filter_all_contains_ignore_case(self, column, values, true,
    "filter_not_contains_all_ignore_case")
end

local function filter_all_contains(self, column, values, negate, label)
  local source = string_marker_column(self, column, label)
  local list = nonempty_string_list(values, label)
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    local literal = sql_scalar_literal(value, label .. " value")
    parts[index] = "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
  end
  local condition = "(" .. table.concat(parts, " AND ") .. ")"
  if negate then
    condition = "NOT " .. condition
  end
  return self:sql("SELECT * FROM df WHERE " .. condition)
end

-- Keeps rows containing every listed literal.
function DataFrame:filter_contains_all(column, values)
  return filter_all_contains(self, column, values, false,
    "filter_contains_all")
end

-- Keeps rows that do not contain every listed literal.
function DataFrame:filter_not_contains_all(column, values)
  return filter_all_contains(self, column, values, true,
    "filter_not_contains_all")
end

-- Counts rows containing every listed literal.
function DataFrame:count_contains_all(column, values)
  local filtered = filter_all_contains(self, column, values, false,
    "count_contains_all")
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Counts rows that do not contain every listed literal.
function DataFrame:count_not_contains_all(column, values)
  local filtered = filter_all_contains(self, column, values, true,
    "count_not_contains_all")
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Counts rows containing every listed literal, ignoring ASCII case.
function DataFrame:count_contains_all_ignore_case(column, values)
  local filtered = filter_all_contains_ignore_case(self, column, values,
    false, "count_contains_all_ignore_case")
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Counts rows that do not contain every listed literal, ignoring case.
function DataFrame:count_not_contains_all_ignore_case(column, values)
  local filtered = filter_all_contains_ignore_case(self, column, values,
    true, "count_not_contains_all_ignore_case")
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row contains every listed literal.
function DataFrame:has_contains_all(column, values)
  return self:count_contains_all(column, values) > 0
end

-- Keeps rows matching any listed SQL LIKE pattern.
function DataFrame:filter_like_any(column, values)
  return filter_any_string(self, column, values, function(quoted, literal)
    return quoted .. " LIKE " .. literal
  end, "filter_like_any", false)
end

-- True when a string matches any listed regular expression.
function DataFrame:regex_any(column, patterns, name)
  return any_string_marker(self, column, patterns, function(quoted, literal)
    return "REGEXP_LIKE(" .. quoted .. ", " .. literal .. ")"
  end, "regex_any", name, false)
end

-- Keeps rows matching any listed regular expression.
function DataFrame:filter_regex_any(column, patterns)
  return filter_any_string(self, column, patterns, function(quoted, literal)
    return "REGEXP_LIKE(" .. quoted .. ", " .. literal .. ")"
  end, "filter_regex_any", false)
end

-- Keeps rows matching none of the listed regular expressions.
function DataFrame:filter_not_regex_any(column, patterns)
  return filter_any_string(self, column, patterns, function(quoted, literal)
    return "REGEXP_LIKE(" .. quoted .. ", " .. literal .. ")"
  end, "filter_not_regex_any", true)
end

-- Counts rows matching any listed regular expression.
function DataFrame:count_regex_any(column, patterns)
  local filtered = self:filter_regex_any(column, patterns)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row matches any listed regular expression.
function DataFrame:has_regex_any(column, patterns)
  return self:count_regex_any(column, patterns) > 0
end

-- True when a string matches any listed regex, ignoring ASCII case.
function DataFrame:regex_any_ignore_case(column, patterns, name)
  return any_string_marker(self, column, patterns, function(quoted, literal)
    return "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "regex_any_ignore_case", name, false)
end

-- Keeps rows matching any listed regex, ignoring ASCII case.
function DataFrame:filter_regex_any_ignore_case(column, patterns)
  return filter_any_string(self, column, patterns, function(quoted, literal)
    return "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "filter_regex_any_ignore_case", false)
end

-- Keeps rows matching none of the listed regex, ignoring ASCII case.
function DataFrame:filter_not_regex_any_ignore_case(column, patterns)
  return filter_any_string(self, column, patterns, function(quoted, literal)
    return "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "filter_not_regex_any_ignore_case", true)
end

-- Counts rows matching any listed regex, ignoring ASCII case.
function DataFrame:count_regex_any_ignore_case(column, patterns)
  local filtered = self:filter_regex_any_ignore_case(column, patterns)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row matches any listed regex, ignoring ASCII case.
function DataFrame:has_regex_any_ignore_case(column, patterns)
  return self:count_regex_any_ignore_case(column, patterns) > 0
end

-- Counts rows matching none of the listed regex, ignoring ASCII case.
function DataFrame:count_not_regex_any_ignore_case(column, patterns)
  local filtered = self:filter_not_regex_any_ignore_case(column, patterns)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row matches none of the listed regex, ignoring ASCII
-- case.
function DataFrame:has_not_regex_any_ignore_case(column, patterns)
  local filtered = self:filter_not_regex_any_ignore_case(column, patterns)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- True when a string matches every listed regular expression.
function DataFrame:regex_all(column, patterns, name)
  local source = string_marker_column(self, column, "regex_all")
  local list = nonempty_string_list(patterns, "regex_all")
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
      sql_scalar_literal(value, "regex_all value") .. ")"
  end
  return marker_frame(self, name,
    "(" .. table.concat(parts, " AND ") .. ")", "regex_all")
end

-- Keeps rows matching every listed regular expression.
function DataFrame:filter_regex_all(column, patterns)
  local source = string_marker_column(self, column, "filter_regex_all")
  local list = nonempty_string_list(patterns, "filter_regex_all")
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
      sql_scalar_literal(value, "filter_regex_all value") .. ")"
  end
  return self:sql("SELECT * FROM df WHERE (" ..
    table.concat(parts, " AND ") .. ")")
end

-- Keeps rows missing at least one listed regular expression.
function DataFrame:filter_not_regex_all(column, patterns)
  local source = string_marker_column(self, column, "filter_not_regex_all")
  local list = nonempty_string_list(patterns, "filter_not_regex_all")
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
      sql_scalar_literal(value, "filter_not_regex_all value") .. ")"
  end
  return self:sql("SELECT * FROM df WHERE NOT (" ..
    table.concat(parts, " AND ") .. ")")
end

-- Counts rows matching every listed regular expression.
function DataFrame:count_regex_all(column, patterns)
  local filtered = self:filter_regex_all(column, patterns)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row matches every listed regular expression.
function DataFrame:has_regex_all(column, patterns)
  return self:count_regex_all(column, patterns) > 0
end

-- Reports whether any row matches none of the listed regular expressions.
function DataFrame:has_not_regex_any(column, patterns)
  local filtered = self:filter_not_regex_any(column, patterns)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Counts rows matching none of the listed regular expressions.
function DataFrame:count_not_regex_any(column, patterns)
  local filtered = self:filter_not_regex_any(column, patterns)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row misses at least one listed regular expression.
function DataFrame:has_not_regex_all(column, patterns)
  local filtered = self:filter_not_regex_all(column, patterns)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Counts rows missing at least one listed regular expression.
function DataFrame:count_not_regex_all(column, patterns)
  local filtered = self:filter_not_regex_all(column, patterns)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- True when a string matches every listed regex, ignoring ASCII case.
function DataFrame:regex_all_ignore_case(column, patterns, name)
  local source = string_marker_column(self, column,
    "regex_all_ignore_case")
  local list = nonempty_string_list(patterns, "regex_all_ignore_case")
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
      sql_scalar_literal(value, "regex_all_ignore_case value") .. "))"
  end
  return marker_frame(self, name,
    "(" .. table.concat(parts, " AND ") .. ")", "regex_all_ignore_case")
end

-- Keeps rows matching every listed regex, ignoring ASCII case.
function DataFrame:filter_regex_all_ignore_case(column, patterns)
  local source = string_marker_column(self, column,
    "filter_regex_all_ignore_case")
  local list = nonempty_string_list(patterns,
    "filter_regex_all_ignore_case")
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
      sql_scalar_literal(value, "filter_regex_all_ignore_case value") .. "))"
  end
  return self:sql("SELECT * FROM df WHERE (" ..
    table.concat(parts, " AND ") .. ")")
end

-- Keeps rows missing at least one listed regex, ignoring ASCII case.
function DataFrame:filter_not_regex_all_ignore_case(column, patterns)
  local source = string_marker_column(self, column,
    "filter_not_regex_all_ignore_case")
  local list = nonempty_string_list(patterns,
    "filter_not_regex_all_ignore_case")
  local quoted = quote_identifier(source)
  local parts = {}
  for index, value in ipairs(list) do
    parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
      sql_scalar_literal(value,
        "filter_not_regex_all_ignore_case value") .. "))"
  end
  return self:sql("SELECT * FROM df WHERE NOT (" ..
    table.concat(parts, " AND ") .. ")")
end

-- Counts rows matching every listed regex, ignoring ASCII case.
function DataFrame:count_regex_all_ignore_case(column, patterns)
  local filtered = self:filter_regex_all_ignore_case(column, patterns)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row matches every listed regex, ignoring ASCII case.
function DataFrame:has_regex_all_ignore_case(column, patterns)
  return self:count_regex_all_ignore_case(column, patterns) > 0
end

-- Counts rows missing at least one listed regex, ignoring ASCII case.
function DataFrame:count_not_regex_all_ignore_case(column, patterns)
  local filtered = self:filter_not_regex_all_ignore_case(column, patterns)
  local count = filtered:shape()
  filtered:close()
  return count
end

-- Reports whether any row misses at least one listed regex, ignoring ASCII
-- case.
function DataFrame:has_not_regex_all_ignore_case(column, patterns)
  local filtered = self:filter_not_regex_all_ignore_case(column, patterns)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row contains any listed literal.
function DataFrame:has_contains_any(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
    end, "has_contains_any", false)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row contains none of the listed literals.
function DataFrame:has_not_contains_any(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
    end, "has_not_contains_any", true)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row starts with any listed prefix.
function DataFrame:has_starts_with_any(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
    end, "has_starts_with_any", false)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row ends with any listed suffix.
function DataFrame:has_ends_with_any(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
    end, "has_ends_with_any", false)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row matches any listed SQL LIKE pattern.
function DataFrame:has_like_any(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return quoted .. " LIKE " .. literal
    end, "has_like_any", false)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row contains any listed literal, ignoring ASCII case.
function DataFrame:has_contains_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
    end, "has_contains_any_ignore_case", false)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row contains none of the listed literals, ignoring case.
function DataFrame:has_not_contains_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
    end, "has_not_contains_any_ignore_case", true)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row starts with any listed prefix, ignoring case.
function DataFrame:has_starts_with_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal ..
        "))"
    end, "has_starts_with_any_ignore_case", false)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row ends with any listed suffix, ignoring case.
function DataFrame:has_ends_with_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
    end, "has_ends_with_any_ignore_case", false)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- Reports whether any row matches any listed SQL LIKE pattern, ignoring case.
function DataFrame:has_like_any_ignore_case(column, values)
  local filtered = filter_any_string(self, column, values,
    function(quoted, literal)
      return quoted .. " ILIKE " .. literal
    end, "has_like_any_ignore_case", false)
  local present = filtered:shape() > 0
  filtered:close()
  return present
end

-- True when a column equals one of a non-empty list of scalar values.
function DataFrame:is_in(column, values, name)
  if type(column) ~= "string" or column == "" then
    error("is_in column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "is_in")[1]
  local list = scalar_value_list(values, "is_in")
  local literals = {}
  for index, value in ipairs(list) do
    literals[index] = sql_scalar_literal(value, "is_in value at index " ..
      tostring(index))
  end
  return marker_frame(self, name, quote_identifier(source) .. " IN (" ..
    table.concat(literals, ", ") .. ")", "is_in")
end

-- True when a column is not one of a non-empty list of scalar values.
function DataFrame:is_not_in(column, values, name)
  if type(column) ~= "string" or column == "" then
    error("is_not_in column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "is_not_in")[1]
  local list = scalar_value_list(values, "is_not_in")
  local literals = {}
  for index, value in ipairs(list) do
    literals[index] = sql_scalar_literal(value,
      "is_not_in value at index " .. tostring(index))
  end
  return marker_frame(self, name, "NOT (" .. quote_identifier(source) ..
    " IN (" .. table.concat(literals, ", ") .. "))", "is_not_in")
end

-- Keeps rows whose string equals any listed value, ignoring ASCII case.
function DataFrame:filter_in_ignore_case(column, values)
  local source = string_marker_column(self, column, "filter_in_ignore_case")
  local list = nonempty_string_list(values, "filter_in_ignore_case")
  local lower = {}
  for index, value in ipairs(list) do
    lower[index] = sql_scalar_literal(value:lower(),
      "filter_in_ignore_case value")
  end
  return self:sql("SELECT * FROM df WHERE LOWER(" ..
    quote_identifier(source) .. ") IN (" .. table.concat(lower, ", ") .. ")")
end

-- Keeps rows whose string is none of the listed values, ignoring ASCII case.
function DataFrame:filter_not_in_ignore_case(column, values)
  local source = string_marker_column(self, column,
    "filter_not_in_ignore_case")
  local list = nonempty_string_list(values, "filter_not_in_ignore_case")
  local lower = {}
  for index, value in ipairs(list) do
    lower[index] = sql_scalar_literal(value:lower(),
      "filter_not_in_ignore_case value")
  end
  return self:sql("SELECT * FROM df WHERE NOT (LOWER(" ..
    quote_identifier(source) .. ") IN (" .. table.concat(lower, ", ") .. "))")
end

-- True when a string equals any listed value, ignoring ASCII case.
function DataFrame:is_in_ignore_case(column, values, name)
  local source = string_marker_column(self, column, "is_in_ignore_case")
  local list = nonempty_string_list(values, "is_in_ignore_case")
  local lower = {}
  for index, value in ipairs(list) do
    lower[index] = sql_scalar_literal(value:lower(),
      "is_in_ignore_case value")
  end
  return marker_frame(self, name, "LOWER(" .. quote_identifier(source) ..
    ") IN (" .. table.concat(lower, ", ") .. ")", "is_in_ignore_case")
end

-- True when a string is none of the listed values, ignoring ASCII case.
function DataFrame:is_not_in_ignore_case(column, values, name)
  local source = string_marker_column(self, column, "is_not_in_ignore_case")
  local list = nonempty_string_list(values, "is_not_in_ignore_case")
  local lower = {}
  for index, value in ipairs(list) do
    lower[index] = sql_scalar_literal(value:lower(),
      "is_not_in_ignore_case value")
  end
  return marker_frame(self, name, "NOT (LOWER(" .. quote_identifier(source) ..
    ") IN (" .. table.concat(lower, ", ") .. "))", "is_not_in_ignore_case")
end

-- Counts rows whose string equals any listed value, ignoring ASCII case.
function DataFrame:count_in_ignore_case(column, values)
  local filtered = self:filter_in_ignore_case(column, values)
  local count = filtered:shape()
  filtered:close()
  return count
end

local function scalar_equality_marker(self, column, value, operator, label,
    name)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, label)[1]
  local literal = sql_scalar_literal(value, label .. " value")
  return marker_frame(self, name, quote_identifier(source) .. " " .. operator ..
    " " .. literal, label)
end

-- True when a column equals a scalar value.
function DataFrame:equals(column, value, name)
  return scalar_equality_marker(self, column, value, "=", "equals", name)
end

-- True when a column differs from a scalar value.
function DataFrame:not_equals(column, value, name)
  return scalar_equality_marker(self, column, value, "<>", "not_equals", name)
end

-- True when a bool column is true.
function DataFrame:is_true(column, name)
  local source = boolean_column_name(self, column, "is_true")
  return marker_frame(self, name, quote_identifier(source) .. " = true",
    "is_true")
end

-- True when a bool column is false.
function DataFrame:is_false(column, name)
  local source = boolean_column_name(self, column, "is_false")
  return marker_frame(self, name, quote_identifier(source) .. " = false",
    "is_false")
end

-- True when a numeric column falls within an inclusive range.
function DataFrame:between(column, lower, upper, name)
  if type(column) ~= "string" or column == "" then
    error("between column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "between")[1]
  local dtype = self:schema()[source]
  if type(dtype) ~= "string" or not dtype:match("^[iuf]%d+$") then
    error("between column must be numeric", 2)
  end
  for label, value in pairs({ lower = lower, upper = upper }) do
    if type(value) ~= "number" or value ~= value or value == math.huge or
        value == -math.huge then
      error("between " .. label .. " must be a finite number", 2)
    end
  end
  if lower > upper then
    error("between lower must not be greater than upper", 2)
  end
  local condition = quote_identifier(source) .. " BETWEEN " ..
    string.format("%.17g", lower) .. " AND " .. string.format("%.17g", upper)
  return marker_frame(self, name, condition, "between")
end

-- True when a numeric column falls outside an inclusive range.
function DataFrame:not_between(column, lower, upper, name)
  if type(column) ~= "string" or column == "" then
    error("not_between column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "not_between")[1]
  local dtype = self:schema()[source]
  if type(dtype) ~= "string" or not dtype:match("^[iuf]%d+$") then
    error("not_between column must be numeric", 2)
  end
  for label, value in pairs({ lower = lower, upper = upper }) do
    if type(value) ~= "number" or value ~= value or value == math.huge or
        value == -math.huge then
      error("not_between " .. label .. " must be a finite number", 2)
    end
  end
  if lower > upper then
    error("not_between lower must not be greater than upper", 2)
  end
  local condition = quote_identifier(source) .. " NOT BETWEEN " ..
    string.format("%.17g", lower) .. " AND " .. string.format("%.17g", upper)
  return marker_frame(self, name, condition, "not_between")
end

-- True when a column value is null.
function DataFrame:is_null(column, name)
  if type(column) ~= "string" or column == "" then
    error("is_null column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "is_null")[1]
  return marker_frame(self, name,
    quote_identifier(source) .. " IS NULL", "is_null")
end

-- True when a column value is not null.
function DataFrame:is_not_null(column, name)
  if type(column) ~= "string" or column == "" then
    error("is_not_null column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "is_not_null")[1]
  return marker_frame(self, name,
    quote_identifier(source) .. " IS NOT NULL", "is_not_null")
end

-- True when a string column matches a SQL LIKE pattern.
function DataFrame:like(column, pattern, name)
  local source = string_marker_column(self, column, "like")
  if type(pattern) ~= "string" then
    error("like pattern must be a string", 2)
  end
  local literal = sql_scalar_literal(pattern, "like pattern")
  return marker_frame(self, name,
    quote_identifier(source) .. " LIKE " .. literal, "like")
end

-- True when a string column does not match a SQL LIKE pattern.
function DataFrame:not_like(column, pattern, name)
  local source = string_marker_column(self, column, "not_like")
  if type(pattern) ~= "string" then
    error("not_like pattern must be a string", 2)
  end
  local literal = sql_scalar_literal(pattern, "not_like pattern")
  return marker_frame(self, name,
    quote_identifier(source) .. " NOT LIKE " .. literal, "not_like")
end

-- True when a string column is empty or contains only whitespace.
function DataFrame:is_blank(column, name)
  local source = string_marker_column(self, column, "is_blank")
  return marker_frame(self, name,
    "TRIM(" .. quote_identifier(source) .. ") = ''", "is_blank")
end

-- True when a string column contains at least one non-whitespace character.
function DataFrame:is_not_blank(column, name)
  local source = string_marker_column(self, column, "is_not_blank")
  return marker_frame(self, name,
    "TRIM(" .. quote_identifier(source) .. ") <> ''", "is_not_blank")
end

-- True when a string column is exactly empty.
function DataFrame:is_empty_string(column, name)
  local source = string_marker_column(self, column, "is_empty_string")
  return marker_frame(self, name,
    quote_identifier(source) .. " = ''", "is_empty_string")
end

-- True when a string column is non-empty but whitespace-only.
function DataFrame:is_whitespace(column, name)
  local source = string_marker_column(self, column, "is_whitespace")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    "(TRIM(" .. quoted .. ") = '' AND " .. quoted .. " <> '')",
    "is_whitespace")
end

-- True when a string column matches a regular expression.
function DataFrame:regex_match(column, pattern, name)
  if type(pattern) ~= "string" or pattern == "" then
    error("regex_match pattern must be a non-empty string", 2)
  end
  local source = string_marker_column(self, column, "regex_match")
  return marker_frame(self, name,
    "REGEXP_LIKE(" .. quote_identifier(source) .. ", " ..
    sql_scalar_literal(pattern, "regex_match pattern") .. ")", "regex_match")
end

-- True when a string column does not match a regular expression.
function DataFrame:not_regex_match(column, pattern, name)
  if type(pattern) ~= "string" or pattern == "" then
    error("not_regex_match pattern must be a non-empty string", 2)
  end
  local source = string_marker_column(self, column, "not_regex_match")
  return marker_frame(self, name,
    "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", " ..
    sql_scalar_literal(pattern, "not_regex_match pattern") .. ")",
    "not_regex_match")
end

-- True when a string matches a regex, ignoring ASCII case.
function DataFrame:regex_match_ignore_case(column, pattern, name)
  if type(pattern) ~= "string" or pattern == "" then
    error("regex_match_ignore_case pattern must be a non-empty string", 2)
  end
  local source = string_marker_column(self, column,
    "regex_match_ignore_case")
  local literal = sql_scalar_literal(pattern,
    "regex_match_ignore_case pattern")
  return marker_frame(self, name,
    "REGEXP_LIKE(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
    literal .. "))", "regex_match_ignore_case")
end

-- True when a string does not match a regex, ignoring ASCII case.
function DataFrame:not_regex_match_ignore_case(column, pattern, name)
  if type(pattern) ~= "string" or pattern == "" then
    error("not_regex_match_ignore_case pattern must be a non-empty string", 2)
  end
  local source = string_marker_column(self, column,
    "not_regex_match_ignore_case")
  local literal = sql_scalar_literal(pattern,
    "not_regex_match_ignore_case pattern")
  return marker_frame(self, name,
    "NOT REGEXP_LIKE(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
    literal .. "))", "not_regex_match_ignore_case")
end

-- Keeps rows whose string matches a regex, ignoring ASCII case.
function DataFrame:filter_regex_ignore_case(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("filter_regex_ignore_case pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern,
    "filter_regex_ignore_case pattern")
  return filter_string_condition(self, column, function(source)
    return "REGEXP_LIKE(LOWER(" .. quote_identifier(source) .. "), LOWER(" ..
      literal .. "))"
  end, "filter_regex_ignore_case")
end

-- Keeps rows whose string fails a regex, ignoring ASCII case.
function DataFrame:filter_not_regex_ignore_case(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("filter_not_regex_ignore_case pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern,
    "filter_not_regex_ignore_case pattern")
  return filter_string_condition(self, column, function(source)
    return "NOT REGEXP_LIKE(LOWER(" .. quote_identifier(source) ..
      "), LOWER(" .. literal .. "))"
  end, "filter_not_regex_ignore_case")
end

-- Counts rows whose string matches a regex, ignoring ASCII case.
function DataFrame:count_regex_ignore_case(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("count_regex_ignore_case pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern,
    "count_regex_ignore_case pattern")
  return count_string_condition(self, column, function(quoted)
    return "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "count_regex_ignore_case")
end

-- Counts rows whose string fails a regex, ignoring ASCII case.
function DataFrame:count_not_regex_ignore_case(column, pattern)
  if type(pattern) ~= "string" or pattern == "" then
    error("count_not_regex_ignore_case pattern must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(pattern,
    "count_not_regex_ignore_case pattern")
  return count_string_condition(self, column, function(quoted)
    return "NOT REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" .. literal ..
      "))"
  end, "count_not_regex_ignore_case")
end

-- Reports whether any row matches a regex, ignoring ASCII case.
function DataFrame:has_regex_match_ignore_case(column, pattern)
  return self:count_regex_ignore_case(column, pattern) > 0
end

-- Reports whether any row fails a regex, ignoring ASCII case.
function DataFrame:has_not_regex_ignore_case(column, pattern)
  return self:count_not_regex_ignore_case(column, pattern) > 0
end

local function numeric_marker(self, column, condition, label, name)
  local source = numeric_column_name(self, column, label)
  return marker_frame(self, name, condition(source), label)
end

-- True when a numeric column is positive.
function DataFrame:is_positive(column, name)
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " > 0"
  end, "is_positive", name)
end

-- True when a numeric column is negative.
function DataFrame:is_negative(column, name)
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " < 0"
  end, "is_negative", name)
end

-- True when a numeric column is zero.
function DataFrame:is_zero(column, name)
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " = 0"
  end, "is_zero", name)
end

local function marker_threshold(value, label)
  if type(value) ~= "number" or value ~= value or value == math.huge or
      value == -math.huge then
    error(label .. " threshold must be a finite number", 2)
  end
  return string.format("%.17g", value)
end

-- True when a numeric column is strictly below a finite threshold.
function DataFrame:is_below(column, threshold, name)
  local bound = marker_threshold(threshold, "is_below")
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " < " .. bound
  end, "is_below", name)
end

-- True when a numeric column is at most a finite threshold.
function DataFrame:is_at_most(column, threshold, name)
  local bound = marker_threshold(threshold, "is_at_most")
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " <= " .. bound
  end, "is_at_most", name)
end

-- True when a numeric column is strictly above a finite threshold.
function DataFrame:is_above(column, threshold, name)
  local bound = marker_threshold(threshold, "is_above")
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " > " .. bound
  end, "is_above", name)
end

-- True when a numeric column is at least a finite threshold.
function DataFrame:is_at_least(column, threshold, name)
  local bound = marker_threshold(threshold, "is_at_least")
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " >= " .. bound
  end, "is_at_least", name)
end

-- True when a numeric column equals a finite threshold.
function DataFrame:is_equal(column, threshold, name)
  local bound = marker_threshold(threshold, "is_equal")
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " = " .. bound
  end, "is_equal", name)
end

-- True when a numeric column differs from a finite threshold.
function DataFrame:is_not_equal(column, threshold, name)
  local bound = marker_threshold(threshold, "is_not_equal")
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " <> " .. bound
  end, "is_not_equal", name)
end

-- True when a numeric column is not below a finite threshold.
function DataFrame:is_not_below(column, threshold, name)
  local bound = marker_threshold(threshold, "is_not_below")
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " >= " .. bound
  end, "is_not_below", name)
end

-- True when a numeric column is not above a finite threshold.
function DataFrame:is_not_above(column, threshold, name)
  local bound = marker_threshold(threshold, "is_not_above")
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " <= " .. bound
  end, "is_not_above", name)
end

-- True when a numeric column is outside an inclusive finite range.
function DataFrame:is_not_between(column, lower, upper, name)
  local low = marker_threshold(lower, "is_not_between lower")
  local high = marker_threshold(upper, "is_not_between upper")
  if lower > upper then
    error("is_not_between lower must not exceed upper", 2)
  end
  return numeric_marker(self, column, function(source)
    local quoted = quote_identifier(source)
    return "(" .. quoted .. " < " .. low .. " OR " .. quoted .. " > " ..
      high .. ")"
  end, "is_not_between", name)
end

-- True when a numeric column is within an absolute tolerance.
function DataFrame:is_approx(column, value, tolerance, name)
  local bound = marker_threshold(value, "is_approx value")
  if type(tolerance) ~= "number" or tolerance ~= tolerance or
      tolerance == math.huge or tolerance == -math.huge or tolerance < 0 then
    error("is_approx tolerance must be a finite non-negative number", 2)
  end
  local delta = string.format("%.17g", tolerance)
  return numeric_marker(self, column, function(source)
    return "ABS(" .. quote_identifier(source) .. " - " .. bound .. ") <= " ..
      delta
  end, "is_approx", name)
end

local function integer_column_name(frame, column, label)
  local source = numeric_column_name(frame, column, label)
  if frame:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  return source
end

local function integer_marker(self, column, condition, label, name)
  local source = integer_column_name(self, column, label)
  return marker_frame(self, name, condition(source), label)
end

-- True when an integer column is even.
function DataFrame:is_even(column, name)
  return integer_marker(self, column, function(source)
    return quote_identifier(source) .. " % 2 = 0"
  end, "is_even", name)
end

-- True when an integer column is odd.
function DataFrame:is_odd(column, name)
  return integer_marker(self, column, function(source)
    return quote_identifier(source) .. " % 2 <> 0"
  end, "is_odd", name)
end

-- True when a numeric column is non-positive.
function DataFrame:is_not_positive(column, name)
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " <= 0"
  end, "is_not_positive", name)
end

-- True when a numeric column is non-negative.
function DataFrame:is_not_negative(column, name)
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " >= 0"
  end, "is_not_negative", name)
end

-- True when a numeric column is non-zero.
function DataFrame:is_not_zero(column, name)
  return numeric_marker(self, column, function(source)
    return quote_identifier(source) .. " <> 0"
  end, "is_not_zero", name)
end

-- True when an integer column is not even (odd).
function DataFrame:is_not_even(column, name)
  return integer_marker(self, column, function(source)
    return quote_identifier(source) .. " % 2 <> 0"
  end, "is_not_even", name)
end

-- True when an integer column is not odd (even).
function DataFrame:is_not_odd(column, name)
  return integer_marker(self, column, function(source)
    return quote_identifier(source) .. " % 2 = 0"
  end, "is_not_odd", name)
end

local function numeric_fallback(value, label)
  if type(value) ~= "number" or value ~= value or value == math.huge or
      value == -math.huge then
    error(label .. " fallback must be a finite number", 2)
  end
  return string.format("%.17g", value)
end

-- Appends an if/else choice driven by a bool column.
function DataFrame:if_else(condition, true_column, false_column, name)
  local condition_name = boolean_column_name(self, condition, "if_else")
  if type(true_column) ~= "string" or true_column == "" then
    error("if_else true column must be a non-empty string", 2)
  end
  if type(false_column) ~= "string" or false_column == "" then
    error("if_else false column must be a non-empty string", 2)
  end
  local true_name = subset_columns(self, true_column, "if_else")[1]
  local false_name = subset_columns(self, false_column, "if_else")[1]
  return append_expression(self, name,
    "CASE WHEN " .. quote_identifier(condition_name) .. " THEN " ..
    quote_identifier(true_name) .. " ELSE " .. quote_identifier(false_name) ..
    " END", "if_else")
end

-- Replaces null values with a scalar fallback.
function DataFrame:if_null(column, fallback, name)
  if type(column) ~= "string" or column == "" then
    error("if_null column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "if_null")[1]
  local literal = sql_scalar_literal(fallback, "if_null fallback")
  return append_expression(self, name,
    "COALESCE(" .. quote_identifier(source) .. ", " .. literal .. ")",
    "if_null")
end

local function numeric_if(self, column, fallback, condition, label, name)
  local source = numeric_column_name(self, column, label)
  local literal = numeric_fallback(fallback, label)
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. condition(quoted) .. " THEN " .. literal .. " ELSE " ..
    quoted .. " END", label)
end

-- Replaces zeros with a finite fallback.
function DataFrame:if_zero(column, fallback, name)
  return numeric_if(self, column, fallback, function(quoted)
    return quoted .. " = 0"
  end, "if_zero", name)
end

-- Replaces negative values with a finite fallback.
function DataFrame:if_negative(column, fallback, name)
  return numeric_if(self, column, fallback, function(quoted)
    return quoted .. " < 0"
  end, "if_negative", name)
end

-- Replaces positive values with a finite fallback.
function DataFrame:if_positive(column, fallback, name)
  return numeric_if(self, column, fallback, function(quoted)
    return quoted .. " > 0"
  end, "if_positive", name)
end

local function clip_bound(value, label)
  if type(value) ~= "number" or value ~= value or value == math.huge or
      value == -math.huge then
    error(label .. " bound must be a finite number", 2)
  end
  return string.format("%.17g", value)
end

-- Appends a numeric column clipped below at a finite value.
function DataFrame:clip_min(column, minimum, name)
  local source = numeric_column_name(self, column, "clip_min")
  local bound = clip_bound(minimum, "clip_min")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " < " .. bound .. " THEN " .. bound ..
    " ELSE " .. quoted .. " END", "clip_min")
end

-- Appends a numeric column clipped above at a finite value.
function DataFrame:clip_max(column, maximum, name)
  local source = numeric_column_name(self, column, "clip_max")
  local bound = clip_bound(maximum, "clip_max")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " > " .. bound .. " THEN " .. bound ..
    " ELSE " .. quoted .. " END", "clip_max")
end

-- Appends a numeric column clipped to an inclusive finite range.
function DataFrame:clip_range(column, minimum, maximum, name)
  local source = numeric_column_name(self, column, "clip_range")
  local low = clip_bound(minimum, "clip_range minimum")
  local high = clip_bound(maximum, "clip_range maximum")
  if minimum > maximum then
    error("clip_range minimum must not be greater than maximum", 2)
  end
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " < " .. low .. " THEN " .. low ..
    " WHEN " .. quoted .. " > " .. high .. " THEN " .. high .. " ELSE " ..
    quoted .. " END", "clip_range")
end

-- Appends a numeric column clipped to [-limit, limit].
function DataFrame:clip_symmetric(column, limit, name)
  local source = numeric_column_name(self, column, "clip_symmetric")
  local bound = clip_bound(limit, "clip_symmetric limit")
  if limit < 0 then
    error("clip_symmetric limit must be non-negative", 2)
  end
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " < -" .. bound .. " THEN -" .. bound ..
    " WHEN " .. quoted .. " > " .. bound .. " THEN " .. bound .. " ELSE " ..
    quoted .. " END", "clip_symmetric")
end

-- Appends a numeric column clipped between two numeric columns.
function DataFrame:clip_columns(column, lower, upper, name)
  local source = numeric_column_name(self, column, "clip_columns")
  local lower_name = numeric_column_name(self, lower, "clip_columns")
  local upper_name = numeric_column_name(self, upper, "clip_columns")
  local quoted = quote_identifier(source)
  local low = quote_identifier(lower_name)
  local high = quote_identifier(upper_name)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " < " .. low .. " THEN " .. low ..
    " WHEN " .. quoted .. " > " .. high .. " THEN " .. high .. " ELSE " ..
    quoted .. " END", "clip_columns")
end

-- Appends the first non-null value across the selected columns.
function DataFrame:coalesce(columns, name)
  local selected = subset_columns(self, columns, "coalesce")
  if selected == nil then
    error("coalesce columns must be a column name or a list of names", 2)
  end
  local quoted = {}
  for index, column in ipairs(selected) do
    quoted[index] = quote_identifier(column)
  end
  return append_expression(self, name,
    "COALESCE(" .. table.concat(quoted, ", ") .. ")", "coalesce")
end

-- Appends the concatenation of the selected columns with a literal separator.
function DataFrame:concat_str(columns, separator, name)
  if type(separator) ~= "string" then
    error("concat_str separator must be a string", 2)
  end
  local selected = subset_columns(self, columns, "concat_str")
  if selected == nil then
    error("concat_str columns must be a column name or a list of names", 2)
  end
  local literal = separator == "" and nil or
    sql_scalar_literal(separator, "concat_str separator")
  local parts = {}
  for index, column in ipairs(selected) do
    if index > 1 and literal ~= nil then
      parts[#parts + 1] = literal
    end
    parts[#parts + 1] = quote_identifier(column)
  end
  return append_expression(self, name,
    "CONCAT(" .. table.concat(parts, ", ") .. ")", "concat_str")
end

-- Appends the lowercase form of a string column.
function DataFrame:lower(column, name)
  local source = string_marker_column(self, column, "lower")
  return append_expression(self, name,
    "LOWER(" .. quote_identifier(source) .. ")", "lower")
end

-- Appends the uppercase form of a string column.
function DataFrame:upper(column, name)
  local source = string_marker_column(self, column, "upper")
  return append_expression(self, name,
    "UPPER(" .. quote_identifier(source) .. ")", "upper")
end

-- Appends the character length of a string column.
function DataFrame:length(column, name)
  local source = string_marker_column(self, column, "length")
  return append_expression(self, name,
    "LENGTH(" .. quote_identifier(source) .. ")", "length")
end

-- True when a string has exactly the given character length.
function DataFrame:is_length_eq(column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("is_length_eq length must be a non-negative integer", 2)
  end
  local source = string_marker_column(self, column, "is_length_eq")
  return marker_frame(self, name,
    "LENGTH(" .. quote_identifier(source) .. ") = " .. tostring(length),
    "is_length_eq")
end

-- True when a string is strictly longer than the given length.
function DataFrame:is_length_gt(column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("is_length_gt length must be a non-negative integer", 2)
  end
  local source = string_marker_column(self, column, "is_length_gt")
  return marker_frame(self, name,
    "LENGTH(" .. quote_identifier(source) .. ") > " .. tostring(length),
    "is_length_gt")
end

-- True when a string is strictly shorter than the given length.
function DataFrame:is_length_lt(column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("is_length_lt length must be a non-negative integer", 2)
  end
  local source = string_marker_column(self, column, "is_length_lt")
  return marker_frame(self, name,
    "LENGTH(" .. quote_identifier(source) .. ") < " .. tostring(length),
    "is_length_lt")
end

-- True when a string is at least as long as the given length.
function DataFrame:is_length_gte(column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("is_length_gte length must be a non-negative integer", 2)
  end
  local source = string_marker_column(self, column, "is_length_gte")
  return marker_frame(self, name,
    "LENGTH(" .. quote_identifier(source) .. ") >= " .. tostring(length),
    "is_length_gte")
end

-- True when a string is at most as long as the given length.
function DataFrame:is_length_lte(column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("is_length_lte length must be a non-negative integer", 2)
  end
  local source = string_marker_column(self, column, "is_length_lte")
  return marker_frame(self, name,
    "LENGTH(" .. quote_identifier(source) .. ") <= " .. tostring(length),
    "is_length_lte")
end

-- True when a string length differs from the given length.
function DataFrame:is_length_not_eq(column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("is_length_not_eq length must be a non-negative integer", 2)
  end
  local source = string_marker_column(self, column, "is_length_not_eq")
  return marker_frame(self, name,
    "LENGTH(" .. quote_identifier(source) .. ") <> " .. tostring(length),
    "is_length_not_eq")
end

-- True when a string length is within the inclusive bounds.
function DataFrame:is_length_between(column, min_length, max_length, name)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("is_length_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  if min_length > max_length then
    error("is_length_between minimum must not exceed maximum", 2)
  end
  local source = string_marker_column(self, column, "is_length_between")
  return marker_frame(self, name,
    "LENGTH(" .. quote_identifier(source) .. ") BETWEEN " ..
    tostring(min_length) .. " AND " .. tostring(max_length),
    "is_length_between")
end

-- True when a string length is outside the inclusive bounds.
function DataFrame:is_length_not_between(column, min_length, max_length, name)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("is_length_not_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  if min_length > max_length then
    error("is_length_not_between minimum must not exceed maximum", 2)
  end
  local source = string_marker_column(self, column, "is_length_not_between")
  return marker_frame(self, name,
    "LENGTH(" .. quote_identifier(source) .. ") NOT BETWEEN " ..
    tostring(min_length) .. " AND " .. tostring(max_length),
    "is_length_not_between")
end

-- Reports whether any string has exactly the given length.
function DataFrame:has_length_eq(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("has_length_eq length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") = " .. value
  end, "has_length_eq") > 0
end

-- Reports whether any string is strictly longer than the given length.
function DataFrame:has_length_gt(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("has_length_gt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") > " .. value
  end, "has_length_gt") > 0
end

-- Reports whether any string is strictly shorter than the given length.
function DataFrame:has_length_lt(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("has_length_lt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") < " .. value
  end, "has_length_lt") > 0
end

-- Reports whether any string is at least as long as the given length.
function DataFrame:has_length_gte(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("has_length_gte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") >= " .. value
  end, "has_length_gte") > 0
end

-- Reports whether any string is at most as long as the given length.
function DataFrame:has_length_lte(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("has_length_lte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") <= " .. value
  end, "has_length_lte") > 0
end

-- Reports whether any string length is within the inclusive bounds.
function DataFrame:has_length_between(column, min_length, max_length)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("has_length_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  if min_length > max_length then
    error("has_length_between minimum must not exceed maximum", 2)
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") BETWEEN " .. low .. " AND " .. high
  end, "has_length_between") > 0
end

-- Reports whether any string length is outside the inclusive bounds.
function DataFrame:has_length_not_between(column, min_length, max_length)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("has_length_not_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  if min_length > max_length then
    error("has_length_not_between minimum must not exceed maximum", 2)
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") NOT BETWEEN " .. low .. " AND " .. high
  end, "has_length_not_between") > 0
end

-- Keeps strings with exactly the given character length.
function DataFrame:filter_length_eq(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("filter_length_eq length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return filter_string_condition(self, column, function(source)
    return "LENGTH(" .. quote_identifier(source) .. ") = " .. value
  end, "filter_length_eq")
end

-- Keeps strings strictly longer than the given length.
function DataFrame:filter_length_gt(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("filter_length_gt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return filter_string_condition(self, column, function(source)
    return "LENGTH(" .. quote_identifier(source) .. ") > " .. value
  end, "filter_length_gt")
end

-- Keeps strings strictly shorter than the given length.
function DataFrame:filter_length_lt(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("filter_length_lt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return filter_string_condition(self, column, function(source)
    return "LENGTH(" .. quote_identifier(source) .. ") < " .. value
  end, "filter_length_lt")
end

-- Keeps strings at least as long as the given length.
function DataFrame:filter_length_gte(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("filter_length_gte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return filter_string_condition(self, column, function(source)
    return "LENGTH(" .. quote_identifier(source) .. ") >= " .. value
  end, "filter_length_gte")
end

-- Keeps strings at most as long as the given length.
function DataFrame:filter_length_lte(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("filter_length_lte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return filter_string_condition(self, column, function(source)
    return "LENGTH(" .. quote_identifier(source) .. ") <= " .. value
  end, "filter_length_lte")
end

-- Keeps strings whose length differs from the given length.
function DataFrame:filter_length_not_eq(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("filter_length_not_eq length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return filter_string_condition(self, column, function(source)
    return "LENGTH(" .. quote_identifier(source) .. ") <> " .. value
  end, "filter_length_not_eq")
end

-- Keeps strings whose length is within the inclusive bounds.
function DataFrame:filter_length_between(column, min_length, max_length)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("filter_length_between " .. label .. " must be a non-negative integer", 2)
    end
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  if min_length > max_length then
    error("filter_length_between minimum must not exceed maximum", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "LENGTH(" .. quote_identifier(source) .. ") BETWEEN " .. low ..
      " AND " .. high
  end, "filter_length_between")
end

-- Counts strings with exactly the given character length.
function DataFrame:count_length_eq(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("count_length_eq length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") = " .. value
  end, "count_length_eq")
end

-- Counts strings strictly longer than the given length.
function DataFrame:count_length_gt(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("count_length_gt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") > " .. value
  end, "count_length_gt")
end

-- Counts strings strictly shorter than the given length.
function DataFrame:count_length_lt(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("count_length_lt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") < " .. value
  end, "count_length_lt")
end

-- Keeps strings whose length is outside the inclusive bounds.
function DataFrame:filter_length_not_between(column, min_length, max_length)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("filter_length_not_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  if min_length > max_length then
    error("filter_length_not_between minimum must not exceed maximum", 2)
  end
  return filter_string_condition(self, column, function(source)
    return "LENGTH(" .. quote_identifier(source) .. ") NOT BETWEEN " .. low ..
      " AND " .. high
  end, "filter_length_not_between")
end

-- Counts strings at least as long as the given length.
function DataFrame:count_length_gte(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("count_length_gte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") >= " .. value
  end, "count_length_gte")
end

-- Counts strings at most as long as the given length.
function DataFrame:count_length_lte(column, length)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("count_length_lte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") <= " .. value
  end, "count_length_lte")
end

-- Counts strings whose length is within the inclusive bounds.
function DataFrame:count_length_between(column, min_length, max_length)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("count_length_between " .. label .. " must be a non-negative integer", 2)
    end
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  if min_length > max_length then
    error("count_length_between minimum must not exceed maximum", 2)
  end
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") BETWEEN " .. low .. " AND " .. high
  end, "count_length_between")
end

-- Counts strings whose length is outside the inclusive bounds.
function DataFrame:count_length_not_between(column, min_length, max_length)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("count_length_not_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  if min_length > max_length then
    error("count_length_not_between minimum must not exceed maximum", 2)
  end
  return count_string_condition(self, column, function(quoted)
    return "LENGTH(" .. quoted .. ") NOT BETWEEN " .. low .. " AND " .. high
  end, "count_length_not_between")
end

local function single_string_expression(self, column, function_name, label, name)
  local source = string_marker_column(self, column, label)
  return append_expression(self, name,
    function_name .. "(" .. quote_identifier(source) .. ")", label)
end

-- Appends whitespace-trimmed values from a string column.
function DataFrame:trim(column, name)
  return single_string_expression(self, column, "TRIM", "trim", name)
end

-- Appends left-trimmed values from a string column.
function DataFrame:ltrim(column, name)
  return single_string_expression(self, column, "LTRIM", "ltrim", name)
end

-- Appends right-trimmed values from a string column.
function DataFrame:rtrim(column, name)
  return single_string_expression(self, column, "RTRIM", "rtrim", name)
end

-- True when a string has no surrounding whitespace to trim.
function DataFrame:is_trimmed(column, name)
  local source = string_marker_column(self, column, "is_trimmed")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    quoted .. " = TRIM(" .. quoted .. ")", "is_trimmed")
end

-- True when a string starts with whitespace.
function DataFrame:has_leading_whitespace(column, name)
  local source = string_marker_column(self, column,
    "has_leading_whitespace")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    quoted .. " <> LTRIM(" .. quoted .. ")", "has_leading_whitespace")
end

-- True when a string ends with whitespace.
function DataFrame:has_trailing_whitespace(column, name)
  local source = string_marker_column(self, column,
    "has_trailing_whitespace")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    quoted .. " <> RTRIM(" .. quoted .. ")", "has_trailing_whitespace")
end

-- Counts strings starting with whitespace.
function DataFrame:count_has_leading_whitespace(column)
  return count_string_condition(self, column, function(quoted)
    return quoted .. " <> LTRIM(" .. quoted .. ")"
  end, "count_has_leading_whitespace")
end

-- Counts strings ending with whitespace.
function DataFrame:count_has_trailing_whitespace(column)
  return count_string_condition(self, column, function(quoted)
    return quoted .. " <> RTRIM(" .. quoted .. ")"
  end, "count_has_trailing_whitespace")
end

-- True when a string has no leading whitespace.
function DataFrame:has_not_leading_whitespace(column, name)
  local source = string_marker_column(self, column,
    "has_not_leading_whitespace")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    quoted .. " = LTRIM(" .. quoted .. ")", "has_not_leading_whitespace")
end

-- True when a string has no trailing whitespace.
function DataFrame:has_not_trailing_whitespace(column, name)
  local source = string_marker_column(self, column,
    "has_not_trailing_whitespace")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    quoted .. " = RTRIM(" .. quoted .. ")", "has_not_trailing_whitespace")
end

-- Counts strings without leading whitespace.
function DataFrame:count_not_has_leading_whitespace(column)
  return count_string_condition(self, column, function(quoted)
    return quoted .. " = LTRIM(" .. quoted .. ")"
  end, "count_not_has_leading_whitespace")
end

-- Counts strings without trailing whitespace.
function DataFrame:count_not_has_trailing_whitespace(column)
  return count_string_condition(self, column, function(quoted)
    return quoted .. " = RTRIM(" .. quoted .. ")"
  end, "count_not_has_trailing_whitespace")
end

-- Keeps strings with no surrounding whitespace to trim.
function DataFrame:filter_is_trimmed(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return quoted .. " = TRIM(" .. quoted .. ")"
  end, "filter_is_trimmed")
end

-- Keeps strings starting with whitespace.
function DataFrame:filter_has_leading_whitespace(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return quoted .. " <> LTRIM(" .. quoted .. ")"
  end, "filter_has_leading_whitespace")
end

-- Keeps strings ending with whitespace.
function DataFrame:filter_has_trailing_whitespace(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return quoted .. " <> RTRIM(" .. quoted .. ")"
  end, "filter_has_trailing_whitespace")
end

-- Keeps strings without leading whitespace.
function DataFrame:filter_not_has_leading_whitespace(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return quoted .. " = LTRIM(" .. quoted .. ")"
  end, "filter_not_has_leading_whitespace")
end

-- Keeps strings without trailing whitespace.
function DataFrame:filter_not_has_trailing_whitespace(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return quoted .. " = RTRIM(" .. quoted .. ")"
  end, "filter_not_has_trailing_whitespace")
end

-- True when a string has leading or trailing whitespace.
function DataFrame:has_edge_whitespace(column, name)
  local source = string_marker_column(self, column, "has_edge_whitespace")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    quoted .. " <> TRIM(" .. quoted .. ")", "has_edge_whitespace")
end

-- Counts strings with leading or trailing whitespace.
function DataFrame:count_edge_whitespace(column)
  return count_string_condition(self, column, function(quoted)
    return quoted .. " <> TRIM(" .. quoted .. ")"
  end, "count_edge_whitespace")
end

-- True when a string has no leading or trailing whitespace.
function DataFrame:has_not_edge_whitespace(column, name)
  local source = string_marker_column(self, column,
    "has_not_edge_whitespace")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    quoted .. " = TRIM(" .. quoted .. ")", "has_not_edge_whitespace")
end

-- Counts strings without leading or trailing whitespace.
function DataFrame:count_not_has_edge_whitespace(column)
  return count_string_condition(self, column, function(quoted)
    return quoted .. " = TRIM(" .. quoted .. ")"
  end, "count_not_has_edge_whitespace")
end

-- Keeps strings with leading or trailing whitespace.
function DataFrame:filter_has_edge_whitespace(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return quoted .. " <> TRIM(" .. quoted .. ")"
  end, "filter_has_edge_whitespace")
end

-- Keeps strings without leading or trailing whitespace.
function DataFrame:filter_not_has_edge_whitespace(column)
  return filter_string_condition(self, column, function(source)
    local quoted = quote_identifier(source)
    return quoted .. " = TRIM(" .. quoted .. ")"
  end, "filter_not_has_edge_whitespace")
end

local function remove_character(self, column, character, label, name)
  local source = string_marker_column(self, column, label)
  local literal = sql_scalar_literal(character, label .. " character")
  return append_expression(self, name,
    "REPLACE(" .. quote_identifier(source) .. ", " .. literal .. ", '')",
    label)
end

-- Removes ASCII spaces from a string column.
function DataFrame:remove_spaces(column, name)
  return remove_character(self, column, " ", "remove_spaces", name)
end

-- Removes tab characters from a string column.
function DataFrame:remove_tabs(column, name)
  return remove_character(self, column, "\t", "remove_tabs", name)
end

-- Removes newline characters from a string column.
function DataFrame:remove_newlines(column, name)
  return remove_character(self, column, "\n", "remove_newlines", name)
end

-- Removes carriage-return characters from a string column.
function DataFrame:remove_carriage_returns(column, name)
  return remove_character(self, column, "\r", "remove_carriage_returns", name)
end

-- Removes spaces, tabs, newlines, and carriage returns.
function DataFrame:remove_whitespace(column, name)
  local source = string_marker_column(self, column, "remove_whitespace")
  local expression = quote_identifier(source)
  for _, character in ipairs({ " ", "\t", "\n", "\r" }) do
    expression = "REPLACE(" .. expression .. ", " ..
      sql_scalar_literal(character, "remove_whitespace character") .. ", '')"
  end
  return append_expression(self, name, expression, "remove_whitespace")
end

-- Removes hyphens from a string column.
function DataFrame:remove_hyphens(column, name)
  return remove_character(self, column, "-", "remove_hyphens", name)
end

-- Removes underscores from a string column.
function DataFrame:remove_underscores(column, name)
  return remove_character(self, column, "_", "remove_underscores", name)
end

-- Removes periods from a string column.
function DataFrame:remove_dots(column, name)
  return remove_character(self, column, ".", "remove_dots", name)
end

-- Removes forward slashes from a string column.
function DataFrame:remove_slashes(column, name)
  return remove_character(self, column, "/", "remove_slashes", name)
end

-- Removes backslashes from a string column.
function DataFrame:remove_backslashes(column, name)
  return remove_character(self, column, "\\", "remove_backslashes", name)
end

-- Removes commas from a string column.
function DataFrame:remove_commas(column, name)
  return remove_character(self, column, ",", "remove_commas", name)
end

-- Removes colons from a string column.
function DataFrame:remove_colons(column, name)
  return remove_character(self, column, ":", "remove_colons", name)
end

-- Removes semicolons from a string column.
function DataFrame:remove_semicolons(column, name)
  return remove_character(self, column, ";", "remove_semicolons", name)
end

-- Removes single and double quotes from a string column.
function DataFrame:remove_quotes(column, name)
  local source = string_marker_column(self, column, "remove_quotes")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "'", '"' }) do
    expression = "REPLACE(" .. expression .. ", " ..
      sql_scalar_literal(character, "remove_quotes character") .. ", '')"
  end
  return append_expression(self, name, expression, "remove_quotes")
end

-- Removes opening and closing parentheses from a string column.
function DataFrame:remove_parentheses(column, name)
  local source = string_marker_column(self, column, "remove_parentheses")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "(", ")" }) do
    expression = "REPLACE(" .. expression .. ", " ..
      sql_scalar_literal(character, "remove_parentheses character") .. ", '')"
  end
  return append_expression(self, name, expression, "remove_parentheses")
end

-- Removes pipe characters from a string column.
function DataFrame:remove_pipes(column, name)
  return remove_character(self, column, "|", "remove_pipes", name)
end

-- Removes asterisks from a string column.
function DataFrame:remove_asterisks(column, name)
  return remove_character(self, column, "*", "remove_asterisks", name)
end

-- Removes plus signs from a string column.
function DataFrame:remove_plus_signs(column, name)
  return remove_character(self, column, "+", "remove_plus_signs", name)
end

-- Removes exclamation marks from a string column.
function DataFrame:remove_exclamation_marks(column, name)
  return remove_character(self, column, "!", "remove_exclamation_marks", name)
end

-- Removes question marks from a string column.
function DataFrame:remove_question_marks(column, name)
  return remove_character(self, column, "?", "remove_question_marks", name)
end

-- Removes opening and closing square brackets from a string column.
function DataFrame:remove_square_brackets(column, name)
  local source = string_marker_column(self, column, "remove_square_brackets")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "[", "]" }) do
    expression = "REPLACE(" .. expression .. ", " ..
      sql_scalar_literal(character, "remove_square_brackets character") ..
      ", '')"
  end
  return append_expression(self, name, expression, "remove_square_brackets")
end

-- Removes opening and closing curly braces from a string column.
function DataFrame:remove_curly_braces(column, name)
  local source = string_marker_column(self, column, "remove_curly_braces")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "{", "}" }) do
    expression = "REPLACE(" .. expression .. ", " ..
      sql_scalar_literal(character, "remove_curly_braces character") ..
      ", '')"
  end
  return append_expression(self, name, expression, "remove_curly_braces")
end

-- Removes equals signs from a string column.
function DataFrame:remove_equals_signs(column, name)
  return remove_character(self, column, "=", "remove_equals_signs", name)
end

-- Removes at signs from a string column.
function DataFrame:remove_at_signs(column, name)
  return remove_character(self, column, "@", "remove_at_signs", name)
end

-- Removes hash signs from a string column.
function DataFrame:remove_hash_signs(column, name)
  return remove_character(self, column, "#", "remove_hash_signs", name)
end

-- Removes percent signs from a string column.
function DataFrame:remove_percent_signs(column, name)
  return remove_character(self, column, "%", "remove_percent_signs", name)
end

-- Removes dollar signs from a string column.
function DataFrame:remove_dollar_signs(column, name)
  return remove_character(self, column, "$", "remove_dollar_signs", name)
end

-- Removes caret signs from a string column.
function DataFrame:remove_caret_signs(column, name)
  return remove_character(self, column, "^", "remove_caret_signs", name)
end

-- Removes tildes from a string column.
function DataFrame:remove_tildes(column, name)
  return remove_character(self, column, "~", "remove_tildes", name)
end

-- Removes ampersands from a string column.
function DataFrame:remove_ampersands(column, name)
  return remove_character(self, column, "&", "remove_ampersands", name)
end

-- Removes ASCII digits from a string column.
function DataFrame:remove_digits(column, name)
  local source = string_marker_column(self, column, "remove_digits")
  local expression = quote_identifier(source)
  for digit = 0, 9 do
    expression = "REPLACE(" .. expression .. ", '" .. tostring(digit) ..
      "', '')"
  end
  return append_expression(self, name, expression, "remove_digits")
end

-- Removes binary digits (0 and 1) from a string column.
function DataFrame:remove_binary_digits(column, name)
  local source = string_marker_column(self, column, "remove_binary_digits")
  local expression = quote_identifier(source)
  for _, digit in ipairs({ "0", "1" }) do
    expression = "REPLACE(" .. expression .. ", '" .. digit .. "', '')"
  end
  return append_expression(self, name, expression, "remove_binary_digits")
end

-- Removes apostrophes from a string column.
function DataFrame:remove_apostrophes(column, name)
  return remove_character(self, column, "'", "remove_apostrophes", name)
end

-- Removes backticks from a string column.
function DataFrame:remove_backticks(column, name)
  return remove_character(self, column, "`", "remove_backticks", name)
end

-- Removes opening and closing angle brackets from a string column.
function DataFrame:remove_angle_brackets(column, name)
  local source = string_marker_column(self, column, "remove_angle_brackets")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "<", ">" }) do
    expression = "REPLACE(" .. expression .. ", " ..
      sql_scalar_literal(character, "remove_angle_brackets character") ..
      ", '')"
  end
  return append_expression(self, name, expression, "remove_angle_brackets")
end

-- Removes lowercase ASCII letters from a string column.
function DataFrame:remove_lowercase_letters(column, name)
  local source = string_marker_column(self, column,
    "remove_lowercase_letters")
  local expression = quote_identifier(source)
  for code = 97, 122 do
    expression = "REPLACE(" .. expression .. ", '" .. string.char(code) ..
      "', '')"
  end
  return append_expression(self, name, expression, "remove_lowercase_letters")
end

-- Removes uppercase ASCII letters from a string column.
function DataFrame:remove_uppercase_letters(column, name)
  local source = string_marker_column(self, column,
    "remove_uppercase_letters")
  local expression = quote_identifier(source)
  for code = 65, 90 do
    expression = "REPLACE(" .. expression .. ", '" .. string.char(code) ..
      "', '')"
  end
  return append_expression(self, name, expression, "remove_uppercase_letters")
end

-- Removes ASCII vowels from a string column.
function DataFrame:remove_vowels(column, name)
  local source = string_marker_column(self, column, "remove_vowels")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "a", "e", "i", "o", "u", "A", "E", "I", "O",
      "U" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression, "remove_vowels")
end

-- Removes even ASCII digits from a string column.
function DataFrame:remove_even_digits(column, name)
  local source = string_marker_column(self, column, "remove_even_digits")
  local expression = quote_identifier(source)
  for _, digit in ipairs({ "0", "2", "4", "6", "8" }) do
    expression = "REPLACE(" .. expression .. ", '" .. digit .. "', '')"
  end
  return append_expression(self, name, expression, "remove_even_digits")
end

-- Removes odd ASCII digits from a string column.
function DataFrame:remove_odd_digits(column, name)
  local source = string_marker_column(self, column, "remove_odd_digits")
  local expression = quote_identifier(source)
  for _, digit in ipairs({ "1", "3", "5", "7", "9" }) do
    expression = "REPLACE(" .. expression .. ", '" .. digit .. "', '')"
  end
  return append_expression(self, name, expression, "remove_odd_digits")
end

-- Removes lowercase ASCII vowels from a string column.
function DataFrame:remove_lowercase_vowels(column, name)
  local source = string_marker_column(self, column,
    "remove_lowercase_vowels")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "a", "e", "i", "o", "u" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression, "remove_lowercase_vowels")
end

-- Removes uppercase ASCII vowels from a string column.
function DataFrame:remove_uppercase_vowels(column, name)
  local source = string_marker_column(self, column,
    "remove_uppercase_vowels")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "A", "E", "I", "O", "U" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression, "remove_uppercase_vowels")
end

-- Removes ASCII hexadecimal letters from a string column.
function DataFrame:remove_hex_letters(column, name)
  local source = string_marker_column(self, column, "remove_hex_letters")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "a", "b", "c", "d", "e", "f", "A", "B", "C",
      "D", "E", "F" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression, "remove_hex_letters")
end

-- Removes lowercase ASCII hexadecimal letters from a string column.
function DataFrame:remove_lowercase_hex_letters(column, name)
  local source = string_marker_column(self, column,
    "remove_lowercase_hex_letters")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "a", "b", "c", "d", "e", "f" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression,
    "remove_lowercase_hex_letters")
end

-- Removes uppercase ASCII hexadecimal letters from a string column.
function DataFrame:remove_uppercase_hex_letters(column, name)
  local source = string_marker_column(self, column,
    "remove_uppercase_hex_letters")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "A", "B", "C", "D", "E", "F" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression,
    "remove_uppercase_hex_letters")
end

-- Removes octal ASCII digits from a string column.
function DataFrame:remove_octal_digits(column, name)
  local source = string_marker_column(self, column, "remove_octal_digits")
  local expression = quote_identifier(source)
  for digit = 0, 7 do
    expression = "REPLACE(" .. expression .. ", '" .. tostring(digit) ..
      "', '')"
  end
  return append_expression(self, name, expression, "remove_octal_digits")
end

-- Removes non-zero ASCII digits from a string column.
function DataFrame:remove_nonzero_digits(column, name)
  local source = string_marker_column(self, column, "remove_nonzero_digits")
  local expression = quote_identifier(source)
  for digit = 1, 9 do
    expression = "REPLACE(" .. expression .. ", '" .. tostring(digit) ..
      "', '')"
  end
  return append_expression(self, name, expression, "remove_nonzero_digits")
end

-- Removes digits other than 0 and 1 from a string column.
function DataFrame:remove_nonbinary_digits(column, name)
  local source = string_marker_column(self, column,
    "remove_nonbinary_digits")
  local expression = quote_identifier(source)
  for digit = 2, 9 do
    expression = "REPLACE(" .. expression .. ", '" .. tostring(digit) ..
      "', '')"
  end
  return append_expression(self, name, expression, "remove_nonbinary_digits")
end

-- Removes lowercase ASCII consonants from a string column.
function DataFrame:remove_lowercase_consonants(column, name)
  local source = string_marker_column(self, column,
    "remove_lowercase_consonants")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "b", "c", "d", "f", "g", "h", "j", "k", "l",
      "m", "n", "p", "q", "r", "s", "t", "v", "w", "x", "y", "z" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression,
    "remove_lowercase_consonants")
end

-- Removes uppercase ASCII consonants from a string column.
function DataFrame:remove_uppercase_consonants(column, name)
  local source = string_marker_column(self, column,
    "remove_uppercase_consonants")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "B", "C", "D", "F", "G", "H", "J", "K", "L",
      "M", "N", "P", "Q", "R", "S", "T", "V", "W", "X", "Y", "Z" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression,
    "remove_uppercase_consonants")
end

-- Removes ASCII hexadecimal digits (0-9, a-f, A-F) from a string column.
function DataFrame:remove_hex_digits(column, name)
  local source = string_marker_column(self, column, "remove_hex_digits")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "0", "1", "2", "3", "4", "5", "6", "7", "8",
      "9", "a", "b", "c", "d", "e", "f", "A", "B", "C", "D", "E", "F" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression, "remove_hex_digits")
end

-- Removes lowercase ASCII hexadecimal digits (0-9, a-f) from a string column.
function DataFrame:remove_lowercase_hex_digits(column, name)
  local source = string_marker_column(self, column,
    "remove_lowercase_hex_digits")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "0", "1", "2", "3", "4", "5", "6", "7", "8",
      "9", "a", "b", "c", "d", "e", "f" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression,
    "remove_lowercase_hex_digits")
end

-- Removes uppercase ASCII hexadecimal digits (0-9, A-F) from a string column.
function DataFrame:remove_uppercase_hex_digits(column, name)
  local source = string_marker_column(self, column,
    "remove_uppercase_hex_digits")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "0", "1", "2", "3", "4", "5", "6", "7", "8",
      "9", "A", "B", "C", "D", "E", "F" }) do
    expression = "REPLACE(" .. expression .. ", '" .. character .. "', '')"
  end
  return append_expression(self, name, expression,
    "remove_uppercase_hex_digits")
end

-- Removes round, square, and curly brackets from a string column.
function DataFrame:remove_brackets(column, name)
  local source = string_marker_column(self, column, "remove_brackets")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "(", ")", "[", "]", "{", "}" }) do
    expression = "REPLACE(" .. expression .. ", " ..
      sql_scalar_literal(character, "remove_brackets character") .. ", '')"
  end
  return append_expression(self, name, expression, "remove_brackets")
end

-- Removes ASCII punctuation characters from a string column.
function DataFrame:remove_punctuation(column, name)
  local source = string_marker_column(self, column, "remove_punctuation")
  local expression = quote_identifier(source)
  for _, character in ipairs({ "!", '"', "#", "$", "%", "&", "'", "(", ")",
      "*", "+", ",", "-", ".", "/", ":", ";", "<", "=", ">", "?", "@", "[",
      "\\", "]", "^", "_", "`", "{", "|", "}", "~" }) do
    expression = "REPLACE(" .. expression .. ", " ..
      sql_scalar_literal(character, "remove_punctuation character") .. ", '')"
  end
  return append_expression(self, name, expression, "remove_punctuation")
end

-- Appends a string column with literal substring replacements.
function DataFrame:replace_str(column, old, new, name)
  local source = string_marker_column(self, column, "replace_str")
  if type(old) ~= "string" or old == "" then
    error("replace_str old value must be a non-empty string", 2)
  end
  if type(new) ~= "string" then
    error("replace_str new value must be a string", 2)
  end
  local old_literal = sql_scalar_literal(old, "replace_str old value")
  local new_literal = sql_scalar_literal(new, "replace_str new value")
  return append_expression(self, name,
    "REPLACE(" .. quote_identifier(source) .. ", " .. old_literal .. ", " ..
    new_literal .. ")", "replace_str")
end

-- Appends a 1-based character substring from a string column.
function DataFrame:substr(column, start, length, name)
  local source = string_marker_column(self, column, "substr")
  for label, value in pairs({ start = start, length = length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or
        value > MAX_SAFE_INTEGER then
      error("substr " .. label .. " must be an integer", 2)
    end
  end
  if start < 1 then
    error("substr start must be at least 1", 2)
  end
  if length < 0 then
    error("substr length must be non-negative", 2)
  end
  return append_expression(self, name,
    "SUBSTR(" .. quote_identifier(source) .. ", " .. tostring(start) .. ", " ..
    tostring(length) .. ")", "substr")
end

local function pad_string(self, column, width, fill, left, name, label)
  local source = string_marker_column(self, column, label)
  if type(width) ~= "number" or width % 1 ~= 0 or width < 1 or
      width > MAX_SAFE_INTEGER then
    error(label .. " width must be a positive integer", 2)
  end
  if fill == nil then
    fill = " "
  end
  if type(fill) ~= "string" or fill == "" then
    error(label .. " fill must be a non-empty string", 2)
  end
  local function_name = left and "LPAD" or "RPAD"
  return append_expression(self, name,
    function_name .. "(" .. quote_identifier(source) .. ", " ..
    tostring(width) .. ", " .. sql_scalar_literal(fill, label .. " fill") .. ")",
    label)
end

-- Appends a left-padded string column.
function DataFrame:pad_left(column, width, fill, name)
  return pad_string(self, column, width, fill, true, name, "pad_left")
end

-- Appends a right-padded string column.
function DataFrame:pad_right(column, width, fill, name)
  return pad_string(self, column, width, fill, false, name, "pad_right")
end

-- Left-pads a string column with zeros.
function DataFrame:pad_left_zeros(column, width, name)
  return self:pad_left(column, width, "0", name or "pad_left_zeros")
end

-- Right-pads a string column with zeros.
function DataFrame:pad_right_zeros(column, width, name)
  return self:pad_right(column, width, "0", name or "pad_right_zeros")
end

-- Left-pads a string column with spaces.
function DataFrame:pad_left_spaces(column, width, name)
  return self:pad_left(column, width, " ", name or "pad_left_spaces")
end

-- Right-pads a string column with spaces.
function DataFrame:pad_right_spaces(column, width, name)
  return self:pad_right(column, width, " ", name or "pad_right_spaces")
end

-- Centers a string column within a fixed width.
function DataFrame:pad_center(column, width, fill, name)
  local source = string_marker_column(self, column, "pad_center")
  if type(width) ~= "number" or width % 1 ~= 0 or width < 1 or
      width > MAX_SAFE_INTEGER then
    error("pad_center width must be a positive integer", 2)
  end
  if fill == nil then fill = " " end
  if type(fill) ~= "string" or fill == "" then
    error("pad_center fill must be a non-empty string", 2)
  end
  local quoted = quote_identifier(source)
  local literal = sql_scalar_literal(fill, "pad_center fill")
  local extra = "CAST(FLOOR(GREATEST(CAST(" .. tostring(width) ..
    " AS BIGINT) - CAST(LENGTH(" .. quoted .. ") AS BIGINT), " ..
    "CAST(0 AS BIGINT)) / 2.0) AS BIGINT)"
  local right_length = "LENGTH(" .. quoted .. ") + " .. extra
  local centered = "LPAD(RPAD(" .. quoted .. ", " .. right_length .. ", " ..
    literal .. "), " .. tostring(width) .. ", " .. literal .. ")"
  return append_expression(self, name,
    "CASE WHEN LENGTH(" .. quoted .. ") >= " .. tostring(width) .. " THEN " ..
    quoted .. " ELSE " .. centered .. " END", "pad_center")
end

-- Appends a string column repeated a fixed number of times.
function DataFrame:repeat_str(column, count, name)
  local source = string_marker_column(self, column, "repeat_str")
  if type(count) ~= "number" or count % 1 ~= 0 or count < 0 or
      count > 1000 then
    error("repeat_str count must be an integer between 0 and 1000", 2)
  end
  local quoted = quote_identifier(source)
  local repeated
  if count == 0 then
    repeated = "''"
  else
    local parts = {}
    for index = 1, count do
      parts[index] = quoted
    end
    repeated = "CONCAT(" .. table.concat(parts, ", ") .. ")"
  end
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " IS NULL THEN NULL ELSE " .. repeated .. " END",
    "repeat_str")
end

-- Appends a reversed string column.
function DataFrame:reverse_str(column, name)
  local source = string_marker_column(self, column, "reverse_str")
  return append_expression(self, name,
    "REVERSE(" .. quote_identifier(source) .. ")", "reverse_str")
end

-- Appends a column with the first character uppercased and the rest lowercased.
function DataFrame:capitalize(column, name)
  local source = string_marker_column(self, column, "capitalize")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " IS NULL THEN NULL ELSE CONCAT(" ..
    "UPPER(SUBSTR(" .. quoted .. ", 1, 1)), LOWER(SUBSTR(" .. quoted ..
    ", 2))) END", "capitalize")
end

local function string_edge(self, column, count, function_name, label, name)
  local source = string_marker_column(self, column, label)
  if type(count) ~= "number" or count % 1 ~= 0 or count < 0 or
      count > MAX_SAFE_INTEGER then
    error(label .. " count must be a non-negative integer", 2)
  end
  return append_expression(self, name,
    function_name .. "(" .. quote_identifier(source) .. ", " ..
    tostring(count) .. ")", label)
end

-- Appends the first characters of a string column.
function DataFrame:left(column, count, name)
  return string_edge(self, column, count, "LEFT", "left", name)
end

-- Appends the last characters of a string column.
function DataFrame:right(column, count, name)
  return string_edge(self, column, count, "RIGHT", "right", name)
end

local function string_literal(value, label)
  if type(value) ~= "string" then
    error(label .. " must be a string", 2)
  end
  return sql_scalar_literal(value, label)
end

-- Prepends a literal to every string value.
function DataFrame:prepend_str(column, prefix, name)
  local source = string_marker_column(self, column, "prepend_str")
  local literal = string_literal(prefix, "prepend_str prefix")
  return append_expression(self, name,
    "CONCAT(" .. literal .. ", " .. quote_identifier(source) .. ")",
    "prepend_str")
end

-- Appends a literal to every string value.
function DataFrame:append_str(column, suffix, name)
  local source = string_marker_column(self, column, "append_str")
  local literal = string_literal(suffix, "append_str suffix")
  return append_expression(self, name,
    "CONCAT(" .. quote_identifier(source) .. ", " .. literal .. ")",
    "append_str")
end

-- Surrounds every string value with two literals.
function DataFrame:surround_str(column, left, right, name)
  local source = string_marker_column(self, column, "surround_str")
  local left_literal = string_literal(left, "surround_str left")
  local right_literal = string_literal(right, "surround_str right")
  return append_expression(self, name,
    "CONCAT(" .. left_literal .. ", " .. quote_identifier(source) .. ", " ..
    right_literal .. ")", "surround_str")
end

-- Wraps every string value in single quotes.
function DataFrame:quote_str(column, name)
  local source = string_marker_column(self, column, "quote_str")
  local literal = sql_scalar_literal("'", "quote_str quote")
  return append_expression(self, name,
    "CONCAT(" .. literal .. ", " .. quote_identifier(source) .. ", " ..
    literal .. ")", "quote_str")
end

-- Wraps every string value in parentheses.
function DataFrame:parenthesize(column, name)
  local source = string_marker_column(self, column, "parenthesize")
  return append_expression(self, name,
    "CONCAT('(', " .. quote_identifier(source) .. ", ')')", "parenthesize")
end

-- Wraps every string value in square brackets.
function DataFrame:square_bracket(column, name)
  local source = string_marker_column(self, column, "square_bracket")
  return append_expression(self, name,
    "CONCAT('[', " .. quote_identifier(source) .. ", ']')", "square_bracket")
end

-- Wraps every string value in braces.
function DataFrame:brace_str(column, name)
  local source = string_marker_column(self, column, "brace_str")
  return append_expression(self, name,
    "CONCAT('{', " .. quote_identifier(source) .. ", '}')", "brace_str")
end

-- Wraps every string value in angle brackets.
function DataFrame:angle_bracket(column, name)
  local source = string_marker_column(self, column, "angle_bracket")
  return append_expression(self, name,
    "CONCAT('<', " .. quote_identifier(source) .. ", '>')", "angle_bracket")
end

-- Wraps every string value in double quotes.
function DataFrame:double_quote_str(column, name)
  local source = string_marker_column(self, column, "double_quote_str")
  local literal = sql_scalar_literal('"', "double_quote_str quote")
  return append_expression(self, name,
    "CONCAT(" .. literal .. ", " .. quote_identifier(source) .. ", " ..
    literal .. ")", "double_quote_str")
end

-- Wraps every string value in backticks.
function DataFrame:backtick_str(column, name)
  local source = string_marker_column(self, column, "backtick_str")
  local literal = sql_scalar_literal("`", "backtick_str quote")
  return append_expression(self, name,
    "CONCAT(" .. literal .. ", " .. quote_identifier(source) .. ", " ..
    literal .. ")", "backtick_str")
end

-- Wraps every string value in equals signs.
function DataFrame:equals_signs(column, name)
  return self:surround_str(column, "=", "=", name or "equals_signs")
end

-- Wraps every string value in vertical bars.
function DataFrame:pipe_str(column, name)
  return self:surround_str(column, "|", "|", name or "pipe_str")
end

-- Wraps every string value in slashes.
function DataFrame:slash_str(column, name)
  return self:surround_str(column, "/", "/", name or "slash_str")
end

-- Wraps every string value in tildes.
function DataFrame:tilde_str(column, name)
  return self:surround_str(column, "~", "~", name or "tilde_str")
end

-- Wraps every string value in asterisks.
function DataFrame:asterisk_str(column, name)
  return self:surround_str(column, "*", "*", name or "asterisk_str")
end

local function strip_affix(self, column, affix, side, label, name)
  local source = string_marker_column(self, column, label)
  if type(affix) ~= "string" or affix == "" then
    error(label .. " affix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(affix, label .. " affix")
  local quoted = quote_identifier(source)
  local condition
  local removal
  if side == "prefix" then
    condition = "STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
    removal = "SUBSTR(" .. quoted .. ", LENGTH(" .. literal .. ") + 1)"
  else
    condition = "ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
    removal = "LEFT(" .. quoted .. ", LENGTH(" .. quoted .. ") - LENGTH(" ..
      literal .. "))"
  end
  return append_expression(self, name,
    "CASE WHEN " .. condition .. " THEN " .. removal .. " ELSE " .. quoted ..
    " END", label)
end

-- Removes one leading literal from each string, when present.
function DataFrame:strip_prefix(column, prefix, name)
  return strip_affix(self, column, prefix, "prefix", "strip_prefix", name)
end

-- Removes one trailing literal from each string, when present.
function DataFrame:strip_suffix(column, suffix, name)
  return strip_affix(self, column, suffix, "suffix", "strip_suffix", name)
end

-- Removes one leading literal ignoring ASCII case.
function DataFrame:strip_prefix_ignore_case(column, prefix, name)
  local source = string_marker_column(self, column,
    "strip_prefix_ignore_case")
  if type(prefix) ~= "string" or prefix == "" then
    error("strip_prefix_ignore_case prefix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(prefix, "strip_prefix_ignore_case prefix")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal ..
    ")) THEN SUBSTR(" .. quoted .. ", LENGTH(" .. literal .. ") + 1) " ..
    "ELSE " .. quoted .. " END", "strip_prefix_ignore_case")
end

-- Removes one trailing literal ignoring ASCII case.
function DataFrame:strip_suffix_ignore_case(column, suffix, name)
  local source = string_marker_column(self, column,
    "strip_suffix_ignore_case")
  if type(suffix) ~= "string" or suffix == "" then
    error("strip_suffix_ignore_case suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix, "strip_suffix_ignore_case suffix")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal ..
    ")) THEN LEFT(" .. quoted .. ", LENGTH(" .. quoted .. ") - LENGTH(" ..
    literal .. ")) ELSE " .. quoted .. " END", "strip_suffix_ignore_case")
end

-- Prepends a literal when the string does not already start with it.
function DataFrame:ensure_prefix(column, prefix, name)
  local source = string_marker_column(self, column, "ensure_prefix")
  if type(prefix) ~= "string" or prefix == "" then
    error("ensure_prefix prefix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(prefix, "ensure_prefix prefix")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN STARTS_WITH(" .. quoted .. ", " .. literal .. ") THEN " ..
    quoted .. " ELSE CONCAT(" .. literal .. ", " .. quoted .. ") END",
    "ensure_prefix")
end

-- Appends a literal when the string does not already end with it.
function DataFrame:ensure_suffix(column, suffix, name)
  local source = string_marker_column(self, column, "ensure_suffix")
  if type(suffix) ~= "string" or suffix == "" then
    error("ensure_suffix suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix, "ensure_suffix suffix")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN ENDS_WITH(" .. quoted .. ", " .. literal .. ") THEN " ..
    quoted .. " ELSE CONCAT(" .. quoted .. ", " .. literal .. ") END",
    "ensure_suffix")
end

-- Removes one leading prefix and one trailing suffix when present.
function DataFrame:strip_affixes(column, prefix, suffix, name)
  local source = string_marker_column(self, column, "strip_affixes")
  if type(prefix) ~= "string" or prefix == "" then
    error("strip_affixes prefix must be a non-empty string", 2)
  end
  if type(suffix) ~= "string" or suffix == "" then
    error("strip_affixes suffix must be a non-empty string", 2)
  end
  local p = sql_scalar_literal(prefix, "strip_affixes prefix")
  local s = sql_scalar_literal(suffix, "strip_affixes suffix")
  local quoted = quote_identifier(source)
  local first = "CASE WHEN STARTS_WITH(" .. quoted .. ", " .. p ..
    ") THEN SUBSTR(" .. quoted .. ", LENGTH(" .. p .. ") + 1) ELSE " ..
    quoted .. " END"
  local second = "CASE WHEN ENDS_WITH(" .. first .. ", " .. s ..
    ") THEN LEFT(" .. first .. ", LENGTH(" .. first .. ") - LENGTH(" ..
    s .. ")) ELSE " .. first .. " END"
  return append_expression(self, name, second, "strip_affixes")
end

-- Prepends a literal when the string does not start with it, ignoring case.
function DataFrame:ensure_prefix_ignore_case(column, prefix, name)
  local source = string_marker_column(self, column,
    "ensure_prefix_ignore_case")
  if type(prefix) ~= "string" or prefix == "" then
    error("ensure_prefix_ignore_case prefix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(prefix,
    "ensure_prefix_ignore_case prefix")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal ..
    ")) THEN " .. quoted .. " ELSE CONCAT(" .. literal .. ", " .. quoted ..
    ") END", "ensure_prefix_ignore_case")
end

-- Appends a literal when the string does not end with it, ignoring case.
function DataFrame:ensure_suffix_ignore_case(column, suffix, name)
  local source = string_marker_column(self, column,
    "ensure_suffix_ignore_case")
  if type(suffix) ~= "string" or suffix == "" then
    error("ensure_suffix_ignore_case suffix must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(suffix,
    "ensure_suffix_ignore_case suffix")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal ..
    ")) THEN " .. quoted .. " ELSE CONCAT(" .. quoted .. ", " .. literal ..
    ") END", "ensure_suffix_ignore_case")
end

-- Ensures a leading prefix and trailing suffix around each string.
function DataFrame:ensure_affixes(column, prefix, suffix, name)
  local source = string_marker_column(self, column, "ensure_affixes")
  if type(prefix) ~= "string" or prefix == "" then
    error("ensure_affixes prefix must be a non-empty string", 2)
  end
  if type(suffix) ~= "string" or suffix == "" then
    error("ensure_affixes suffix must be a non-empty string", 2)
  end
  local p = sql_scalar_literal(prefix, "ensure_affixes prefix")
  local s = sql_scalar_literal(suffix, "ensure_affixes suffix")
  local quoted = quote_identifier(source)
  local first = "CASE WHEN STARTS_WITH(" .. quoted .. ", " .. p ..
    ") THEN " .. quoted .. " ELSE CONCAT(" .. p .. ", " .. quoted ..
    ") END"
  local second = "CASE WHEN ENDS_WITH(" .. first .. ", " .. s ..
    ") THEN " .. first .. " ELSE CONCAT(" .. first .. ", " .. s .. ") END"
  return append_expression(self, name, second, "ensure_affixes")
end

-- Ensures leading/trailing affixes around each string, ignoring ASCII case.
function DataFrame:ensure_affixes_ignore_case(column, prefix, suffix, name)
  local source = string_marker_column(self, column,
    "ensure_affixes_ignore_case")
  if type(prefix) ~= "string" or prefix == "" then
    error("ensure_affixes_ignore_case prefix must be a non-empty string", 2)
  end
  if type(suffix) ~= "string" or suffix == "" then
    error("ensure_affixes_ignore_case suffix must be a non-empty string", 2)
  end
  local p = sql_scalar_literal(prefix, "ensure_affixes_ignore_case prefix")
  local s = sql_scalar_literal(suffix, "ensure_affixes_ignore_case suffix")
  local quoted = quote_identifier(source)
  local first = "CASE WHEN STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
    p .. ")) THEN " .. quoted .. " ELSE CONCAT(" .. p .. ", " .. quoted ..
    ") END"
  local second = "CASE WHEN ENDS_WITH(LOWER(" .. first .. "), LOWER(" ..
    s .. ")) THEN " .. first .. " ELSE CONCAT(" .. first .. ", " .. s ..
    ") END"
  return append_expression(self, name, second, "ensure_affixes_ignore_case")
end

-- Removes leading prefix and trailing suffix, ignoring ASCII case.
function DataFrame:strip_affixes_ignore_case(column, prefix, suffix, name)
  local source = string_marker_column(self, column,
    "strip_affixes_ignore_case")
  if type(prefix) ~= "string" or prefix == "" then
    error("strip_affixes_ignore_case prefix must be a non-empty string", 2)
  end
  if type(suffix) ~= "string" or suffix == "" then
    error("strip_affixes_ignore_case suffix must be a non-empty string", 2)
  end
  local p = sql_scalar_literal(prefix, "strip_affixes_ignore_case prefix")
  local s = sql_scalar_literal(suffix, "strip_affixes_ignore_case suffix")
  local quoted = quote_identifier(source)
  local first = "CASE WHEN STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
    p .. ")) THEN SUBSTR(" .. quoted .. ", LENGTH(" .. p .. ") + 1) ELSE " ..
    quoted .. " END"
  local second = "CASE WHEN ENDS_WITH(LOWER(" .. first .. "), LOWER(" ..
    s .. ")) THEN LEFT(" .. first .. ", LENGTH(" .. first .. ") - LENGTH(" ..
    s .. ")) ELSE " .. first .. " END"
  return append_expression(self, name, second, "strip_affixes_ignore_case")
end

-- Counts non-overlapping literal occurrences in each string.
function DataFrame:count_substring(column, needle, name)
  local source = string_marker_column(self, column, "count_substring")
  if type(needle) ~= "string" or needle == "" then
    error("count_substring needle must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(needle, "count_substring needle")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CAST((LENGTH(" .. quoted .. ") - LENGTH(REPLACE(" .. quoted .. ", " ..
    literal .. ", ''))) / LENGTH(" .. literal .. ") AS BIGINT)",
    "count_substring")
end

-- True when a string column contains only ASCII letters.
function DataFrame:is_alpha(column, name)
  local source = string_marker_column(self, column, "is_alpha")
  return marker_frame(self, name,
    "REGEXP_LIKE(" .. quote_identifier(source) .. ", '^[A-Za-z]+$')",
    "is_alpha")
end

-- True when a string column contains only ASCII digits.
function DataFrame:is_digit(column, name)
  local source = string_marker_column(self, column, "is_digit")
  return marker_frame(self, name,
    "REGEXP_LIKE(" .. quote_identifier(source) .. ", '^[0-9]+$')", "is_digit")
end

local function regex_marker(self, column, pattern, label, name)
  local source = string_marker_column(self, column, label)
  return marker_frame(self, name,
    "REGEXP_LIKE(" .. quote_identifier(source) .. ", '" .. pattern .. "')",
    label)
end

local function not_regex_marker(self, column, pattern, label, name)
  local source = string_marker_column(self, column, label)
  return marker_frame(self, name,
    "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", '" .. pattern ..
    "')", label)
end

-- True when a string column is an optionally signed integer.
function DataFrame:is_integer_string(column, name)
  return regex_marker(self, column, '^[+-]?[0-9]+$', "is_integer_string", name)
end

-- True when a string column is an optionally signed decimal.
function DataFrame:is_decimal_string(column, name)
  return regex_marker(self, column,
    '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$', "is_decimal_string", name)
end

-- True when a string column contains only hexadecimal digits.
function DataFrame:is_hex_string(column, name)
  return regex_marker(self, column, '^[0-9A-Fa-f]+$', "is_hex_string", name)
end

-- True when a string column has a canonical UUID shape.
function DataFrame:is_uuid(column, name)
  return regex_marker(self, column,
    '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-' ..
    '[0-9A-Fa-f]{12}$', "is_uuid", name)
end

-- True when a string column has a simple email shape.
function DataFrame:is_email(column, name)
  return regex_marker(self, column,
    '^[^@ ]+@[^@ ]+[.][^@ ]+$', "is_email", name)
end

-- True when a string column is not an optionally signed integer.
function DataFrame:is_not_integer_string(column, name)
  return not_regex_marker(self, column, '^[+-]?[0-9]+$',
    "is_not_integer_string", name)
end

-- True when a string column is not an optionally signed decimal.
function DataFrame:is_not_decimal_string(column, name)
  return not_regex_marker(self, column,
    '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$', "is_not_decimal_string", name)
end

-- True when a string column is not only hexadecimal digits.
function DataFrame:is_not_hex_string(column, name)
  return not_regex_marker(self, column, '^[0-9A-Fa-f]+$',
    "is_not_hex_string", name)
end

-- True when a string column does not have a canonical UUID shape.
function DataFrame:is_not_uuid(column, name)
  return not_regex_marker(self, column,
    '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-' ..
    '[0-9A-Fa-f]{12}$', "is_not_uuid", name)
end

-- True when a string column does not have a simple email shape.
function DataFrame:is_not_email(column, name)
  return not_regex_marker(self, column, '^[^@ ]+@[^@ ]+[.][^@ ]+$',
    "is_not_email", name)
end

-- True when a string column has a dotted-quad IPv4 shape.
function DataFrame:is_ipv4(column, name)
  return regex_marker(self, column,
    '^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])[.]){3}' ..
    '(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$', "is_ipv4", name)
end

-- True when a string column has a scheme-based URL shape.
function DataFrame:is_url(column, name)
  return regex_marker(self, column,
    '^[A-Za-z][A-Za-z0-9+.-]*://[^ ]+$', "is_url", name)
end

-- True when a string column has a YYYY-MM-DD shape.
function DataFrame:is_date_string(column, name)
  return regex_marker(self, column, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$',
    "is_date_string", name)
end

-- True when a string column has an HH:MM or HH:MM:SS shape.
function DataFrame:is_time_string(column, name)
  return regex_marker(self, column,
    '^[0-9]{2}:[0-9]{2}(:[0-9]{2})?$', "is_time_string", name)
end

-- True when a string column has a date and time separated by T or space.
function DataFrame:is_datetime_string(column, name)
  return regex_marker(self, column,
    '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}(:[0-9]{2})?$',
    "is_datetime_string", name)
end

-- True when a string column does not have a dotted-quad IPv4 shape.
function DataFrame:is_not_ipv4(column, name)
  return not_regex_marker(self, column,
    '^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])[.]){3}' ..
    '(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$', "is_not_ipv4", name)
end

-- True when a string column does not have a scheme-based URL shape.
function DataFrame:is_not_url(column, name)
  return not_regex_marker(self, column, '^[A-Za-z][A-Za-z0-9+.-]*://[^ ]+$',
    "is_not_url", name)
end

-- True when a string column does not have a YYYY-MM-DD shape.
function DataFrame:is_not_date_string(column, name)
  return not_regex_marker(self, column, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$',
    "is_not_date_string", name)
end

-- True when a string column does not have an HH:MM or HH:MM:SS shape.
function DataFrame:is_not_time_string(column, name)
  return not_regex_marker(self, column, '^[0-9]{2}:[0-9]{2}(:[0-9]{2})?$',
    "is_not_time_string", name)
end

-- True when a string column does not have a date and time shape.
function DataFrame:is_not_datetime_string(column, name)
  return not_regex_marker(self, column,
    '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}(:[0-9]{2})?$',
    "is_not_datetime_string", name)
end

-- True when a string column is uppercase and contains a cased character.
function DataFrame:is_uppercase(column, name)
  local source = string_marker_column(self, column, "is_uppercase")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    "(" .. quoted .. " = UPPER(" .. quoted .. ") AND " .. quoted ..
    " <> LOWER(" .. quoted .. "))", "is_uppercase")
end

-- True when a string column is lowercase and contains a cased character.
function DataFrame:is_lowercase(column, name)
  local source = string_marker_column(self, column, "is_lowercase")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    "(" .. quoted .. " = LOWER(" .. quoted .. ") AND " .. quoted ..
    " <> UPPER(" .. quoted .. "))", "is_lowercase")
end

-- True when a string column is not only ASCII letters.
function DataFrame:is_not_alpha(column, name)
  local source = string_marker_column(self, column, "is_not_alpha")
  return marker_frame(self, name,
    "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", '^[A-Za-z]+$')",
    "is_not_alpha")
end

-- True when a string column is not only ASCII digits.
function DataFrame:is_not_digit(column, name)
  local source = string_marker_column(self, column, "is_not_digit")
  return marker_frame(self, name,
    "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", '^[0-9]+$')",
    "is_not_digit")
end

-- True when a string column is not only ASCII letters and digits.
function DataFrame:is_not_alnum(column, name)
  local source = string_marker_column(self, column, "is_not_alnum")
  return marker_frame(self, name,
    "NOT REGEXP_LIKE(" .. quote_identifier(source) .. ", '^[A-Za-z0-9]+$')",
    "is_not_alnum")
end

-- True when a string column is not uppercase.
function DataFrame:is_not_uppercase(column, name)
  local source = string_marker_column(self, column, "is_not_uppercase")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    "NOT (" .. quoted .. " = UPPER(" .. quoted .. ") AND " .. quoted ..
    " <> LOWER(" .. quoted .. "))", "is_not_uppercase")
end

-- True when a string column is not lowercase.
function DataFrame:is_not_lowercase(column, name)
  local source = string_marker_column(self, column, "is_not_lowercase")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    "NOT (" .. quoted .. " = LOWER(" .. quoted .. ") AND " .. quoted ..
    " <> UPPER(" .. quoted .. "))", "is_not_lowercase")
end

-- True when a string equals a literal, ignoring ASCII case.
function DataFrame:is_equal_ignore_case(column, value, name)
  if type(value) ~= "string" then
    error("is_equal_ignore_case value must be a string", 2)
  end
  local source = string_marker_column(self, column, "is_equal_ignore_case")
  local literal = sql_scalar_literal(value, "is_equal_ignore_case value")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(source) ..
    ") = LOWER(" .. literal .. ")", "is_equal_ignore_case")
end

-- True when a string differs from a literal, ignoring ASCII case.
function DataFrame:is_not_equal_ignore_case(column, value, name)
  if type(value) ~= "string" then
    error("is_not_equal_ignore_case value must be a string", 2)
  end
  local source = string_marker_column(self, column,
    "is_not_equal_ignore_case")
  local literal = sql_scalar_literal(value, "is_not_equal_ignore_case value")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(source) ..
    ") <> LOWER(" .. literal .. ")", "is_not_equal_ignore_case")
end

-- True when a string is lexicographically less than a literal, ignoring case.
function DataFrame:is_less_ignore_case(column, value, name)
  if type(value) ~= "string" then
    error("is_less_ignore_case value must be a string", 2)
  end
  local source = string_marker_column(self, column, "is_less_ignore_case")
  local literal = sql_scalar_literal(value, "is_less_ignore_case value")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(source) ..
    ") < LOWER(" .. literal .. ")", "is_less_ignore_case")
end

-- True when a string is lexicographically at most a literal, ignoring case.
function DataFrame:is_less_equal_ignore_case(column, value, name)
  if type(value) ~= "string" then
    error("is_less_equal_ignore_case value must be a string", 2)
  end
  local source = string_marker_column(self, column,
    "is_less_equal_ignore_case")
  local literal = sql_scalar_literal(value, "is_less_equal_ignore_case value")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(source) ..
    ") <= LOWER(" .. literal .. ")", "is_less_equal_ignore_case")
end

-- True when a string is lexicographically greater than a literal, ignoring case.
function DataFrame:is_greater_ignore_case(column, value, name)
  if type(value) ~= "string" then
    error("is_greater_ignore_case value must be a string", 2)
  end
  local source = string_marker_column(self, column, "is_greater_ignore_case")
  local literal = sql_scalar_literal(value, "is_greater_ignore_case value")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(source) ..
    ") > LOWER(" .. literal .. ")", "is_greater_ignore_case")
end

-- True when a string column has only ASCII letters and digits.
function DataFrame:is_alnum(column, name)
  return regex_marker(self, column, '^[A-Za-z0-9]+$', "is_alnum", name)
end

-- True when a string column has printable ASCII characters.
function DataFrame:is_printable_ascii(column, name)
  return regex_marker(self, column, '^[ -~]+$', "is_printable_ascii", name)
end

-- True when a string column is lower_snake_case.
function DataFrame:is_snake_case(column, name)
  return regex_marker(self, column, '^[a-z][a-z0-9_]*$', "is_snake_case",
    name)
end

-- True when a string column is lower-kebab-case.
function DataFrame:is_kebab_case(column, name)
  return regex_marker(self, column, '^[a-z][a-z0-9-]*$', "is_kebab_case",
    name)
end

-- True when a string column is lowerCamelCase.
function DataFrame:is_camel_case(column, name)
  return regex_marker(self, column, '^[a-z]+([A-Z][a-z0-9]*)*$',
    "is_camel_case", name)
end

-- True when a string column is PascalCase.
function DataFrame:is_pascal_case(column, name)
  return regex_marker(self, column, '^[A-Z][A-Za-z0-9]*$',
    "is_pascal_case", name)
end

-- True when a string column is UPPER_SNAKE_CASE.
function DataFrame:is_upper_snake_case(column, name)
  return regex_marker(self, column, '^[A-Z][A-Z0-9_]*$',
    "is_upper_snake_case", name)
end

-- True when a string column is UPPER-KEBAB-CASE.
function DataFrame:is_upper_kebab_case(column, name)
  return regex_marker(self, column, '^[A-Z][A-Z0-9-]*$',
    "is_upper_kebab_case", name)
end

-- True when a string column is Title Case words.
function DataFrame:is_title_case(column, name)
  return regex_marker(self, column, '^[A-Z][a-z]+( [A-Z][a-z]+)*$',
    "is_title_case", name)
end

-- True when a string column is Sentence case words.
function DataFrame:is_sentence_case(column, name)
  return regex_marker(self, column, '^[A-Z][a-z]*( [a-z]+)*$',
    "is_sentence_case", name)
end

-- True when a string column has non-printable or non-ASCII characters.
function DataFrame:is_not_printable_ascii(column, name)
  return not_regex_marker(self, column, '^[ -~]+$',
    "is_not_printable_ascii", name)
end

-- True when a string column is not UPPER_SNAKE_CASE.
function DataFrame:is_not_upper_snake_case(column, name)
  return not_regex_marker(self, column, '^[A-Z][A-Z0-9_]*$',
    "is_not_upper_snake_case", name)
end

-- True when a string column is not UPPER-KEBAB-CASE.
function DataFrame:is_not_upper_kebab_case(column, name)
  return not_regex_marker(self, column, '^[A-Z][A-Z0-9-]*$',
    "is_not_upper_kebab_case", name)
end

-- True when a string column is not Title Case words.
function DataFrame:is_not_title_case(column, name)
  return not_regex_marker(self, column, '^[A-Z][a-z]+( [A-Z][a-z]+)*$',
    "is_not_title_case", name)
end

-- True when a string column is not Sentence case words.
function DataFrame:is_not_sentence_case(column, name)
  return not_regex_marker(self, column, '^[A-Z][a-z]*( [a-z]+)*$',
    "is_not_sentence_case", name)
end

-- True when a string column contains at least one uppercase character.
function DataFrame:has_uppercase(column, name)
  local source = string_marker_column(self, column, "has_uppercase")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    "(" .. quoted .. " <> LOWER(" .. quoted .. "))", "has_uppercase")
end

-- True when a string column contains at least one lowercase character.
function DataFrame:has_lowercase(column, name)
  local source = string_marker_column(self, column, "has_lowercase")
  local quoted = quote_identifier(source)
  return marker_frame(self, name,
    "(" .. quoted .. " <> UPPER(" .. quoted .. "))", "has_lowercase")
end

-- True when a string column contains an ASCII digit.
function DataFrame:has_digit(column, name)
  local source = string_marker_column(self, column, "has_digit")
  return marker_frame(self, name,
    "REGEXP_LIKE(" .. quote_identifier(source) .. ", '[0-9]')", "has_digit")
end

-- Appends one field of a string split by a literal separator.
function DataFrame:split_part(column, separator, index, name)
  local source = string_marker_column(self, column, "split_part")
  if type(separator) ~= "string" or separator == "" then
    error("split_part separator must be a non-empty string", 2)
  end
  if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or
      index > MAX_SAFE_INTEGER then
    error("split_part index must be a positive integer", 2)
  end
  return append_expression(self, name,
    "SPLIT_PART(" .. quote_identifier(source) .. ", " ..
    sql_scalar_literal(separator, "split_part separator") .. ", " ..
    tostring(index) .. ")", "split_part")
end

local function split_literal(separator, label)
  if type(separator) ~= "string" or separator == "" then
    error(label .. " separator must be a non-empty string", 2)
  end
  return sql_scalar_literal(separator, label .. " separator")
end

-- Appends the first separator-delimited field.
function DataFrame:split_first(column, separator, name)
  return self:split_part(column, separator, 1, name or "split_first")
end

-- Appends the second separator-delimited field.
function DataFrame:split_second(column, separator, name)
  return self:split_part(column, separator, 2, name or "split_second")
end

-- Appends the third separator-delimited field.
function DataFrame:split_third(column, separator, name)
  return self:split_part(column, separator, 3, name or "split_third")
end

-- Appends the last separator-delimited field.
function DataFrame:split_last(column, separator, name)
  local source = string_marker_column(self, column, "split_last")
  local literal = split_literal(separator, "split_last")
  local quoted = quote_identifier(source)
  local count = "CAST((LENGTH(" .. quoted .. ") - LENGTH(REPLACE(" ..
    quoted .. ", " .. literal .. ", ''))) / LENGTH(" .. literal ..
    ") AS BIGINT) + 1"
  return append_expression(self, name,
    "SPLIT_PART(" .. quoted .. ", " .. literal .. ", " .. count .. ")",
    "split_last")
end

-- Appends the second-to-last separator-delimited field.
function DataFrame:split_penultimate(column, separator, name)
  local source = string_marker_column(self, column, "split_penultimate")
  local literal = split_literal(separator, "split_penultimate")
  local quoted = quote_identifier(source)
  local count = "CAST((LENGTH(" .. quoted .. ") - LENGTH(REPLACE(" ..
    quoted .. ", " .. literal .. ", ''))) / LENGTH(" .. literal ..
    ") AS BIGINT) + 1"
  return append_expression(self, name,
    "CASE WHEN " .. count .. " > 1 THEN SPLIT_PART(" .. quoted .. ", " ..
    literal .. ", " .. count .. " - 1) ELSE '' END", "split_penultimate")
end

-- Appends the text before the first occurrence of a separator.
function DataFrame:before(column, separator, name)
  local source = string_marker_column(self, column, "before")
  local literal = split_literal(separator, "before")
  local quoted = quote_identifier(source)
  local position = "STRPOS(" .. quoted .. ", " .. literal .. ")"
  return append_expression(self, name,
    "CASE WHEN " .. position .. " > 0 THEN LEFT(" .. quoted .. ", " ..
    position .. " - 1) ELSE " .. quoted .. " END", "before")
end

-- Appends the text after the first occurrence of a separator.
function DataFrame:after(column, separator, name)
  local source = string_marker_column(self, column, "after")
  local literal = split_literal(separator, "after")
  local quoted = quote_identifier(source)
  local position = "STRPOS(" .. quoted .. ", " .. literal .. ")"
  return append_expression(self, name,
    "CASE WHEN " .. position .. " > 0 THEN SUBSTR(" .. quoted .. ", " ..
    position .. " + LENGTH(" .. literal .. ")) ELSE " .. quoted .. " END",
    "after")
end

-- Appends the text before the last occurrence of a separator.
function DataFrame:before_last(column, separator, name)
  local source = string_marker_column(self, column, "before_last")
  local literal = split_literal(separator, "before_last")
  local quoted = quote_identifier(source)
  local reversed = "REVERSE(" .. quoted .. ")"
  local position = "STRPOS(" .. reversed .. ", " .. literal .. ")"
  return append_expression(self, name,
    "CASE WHEN " .. position .. " > 0 THEN LEFT(" .. quoted .. ", LENGTH(" ..
    quoted .. ") - " .. position .. ") ELSE " .. quoted .. " END",
    "before_last")
end

-- Appends the text after the last occurrence of a separator.
function DataFrame:after_last(column, separator, name)
  local source = string_marker_column(self, column, "after_last")
  local literal = split_literal(separator, "after_last")
  local quoted = quote_identifier(source)
  local reversed = "REVERSE(" .. quoted .. ")"
  local position = "STRPOS(" .. reversed .. ", " .. literal .. ")"
  return append_expression(self, name,
    "CASE WHEN " .. position .. " > 0 THEN REVERSE(LEFT(" .. reversed ..
    ", " .. position .. " - 1)) ELSE " .. quoted .. " END", "after_last")
end

-- Appends the number of separator-delimited fields.
function DataFrame:split_count(column, separator, name)
  local source = string_marker_column(self, column, "split_count")
  local literal = split_literal(separator, "split_count")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CAST((LENGTH(" .. quoted .. ") - LENGTH(REPLACE(" .. quoted .. ", " ..
    literal .. ", ''))) / LENGTH(" .. literal .. ") AS BIGINT) + 1",
    "split_count")
end

-- Appends the 1-based position of a literal substring, or zero if absent.
function DataFrame:strpos(column, needle, name)
  local source = string_marker_column(self, column, "strpos")
  if type(needle) ~= "string" or needle == "" then
    error("strpos needle must be a non-empty string", 2)
  end
  return append_expression(self, name,
    "STRPOS(" .. quote_identifier(source) .. ", " ..
    sql_scalar_literal(needle, "strpos needle") .. ")", "strpos")
end

-- Appends a single 1-based character from a string column.
function DataFrame:char_at(column, index, name)
  local source = string_marker_column(self, column, "char_at")
  if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or
      index > MAX_SAFE_INTEGER then
    error("char_at index must be a positive integer", 2)
  end
  return append_expression(self, name,
    "SUBSTR(" .. quote_identifier(source) .. ", " .. tostring(index) ..
    ", 1)", "char_at")
end

-- Appends the 1-based position of a literal searched from the right.
function DataFrame:strpos_from_right(column, needle, name)
  local source = string_marker_column(self, column, "strpos_from_right")
  if type(needle) ~= "string" or needle == "" then
    error("strpos_from_right needle must be a non-empty string", 2)
  end
  local quoted = quote_identifier(source)
  local reversed = "REVERSE(" .. quoted .. ")"
  local position = "STRPOS(" .. reversed .. ", " ..
    sql_scalar_literal(string.reverse(needle), "strpos_from_right needle") ..
    ")"
  return append_expression(self, name,
    "CASE WHEN " .. position .. " > 0 THEN LENGTH(" .. quoted .. ") - " ..
    position .. " + 1 ELSE 0 END", "strpos_from_right")
end

-- Appends the first character of each string.
function DataFrame:first_char(column, name)
  local source = string_marker_column(self, column, "first_char")
  return append_expression(self, name,
    "LEFT(" .. quote_identifier(source) .. ", 1)", "first_char")
end

-- Appends the last character of each string.
function DataFrame:last_char(column, name)
  local source = string_marker_column(self, column, "last_char")
  return append_expression(self, name,
    "RIGHT(" .. quote_identifier(source) .. ", 1)", "last_char")
end

-- Appends a single character indexed from the end (1-based).
function DataFrame:char_at_from_end(column, index, name)
  local source = string_marker_column(self, column, "char_at_from_end")
  if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or
      index > MAX_SAFE_INTEGER then
    error("char_at_from_end index must be a positive integer", 2)
  end
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "SUBSTR(" .. quoted .. ", LENGTH(" .. quoted .. ") - " ..
    tostring(index) .. " + 1, 1)", "char_at_from_end")
end

-- Appends the character length after trimming whitespace.
function DataFrame:trimmed_length(column, name)
  local source = string_marker_column(self, column, "trimmed_length")
  return append_expression(self, name,
    "LENGTH(TRIM(" .. quote_identifier(source) .. "))", "trimmed_length")
end

-- Appends the second character of each string.
function DataFrame:second_char(column, name)
  local source = string_marker_column(self, column, "second_char")
  return append_expression(self, name,
    "SUBSTR(" .. quote_identifier(source) .. ", 2, 1)", "second_char")
end

-- Appends the middle character of each string (left-biased for even lengths).
function DataFrame:middle_char(column, name)
  local source = string_marker_column(self, column, "middle_char")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN LENGTH(" .. quoted .. ") > 0 THEN SUBSTR(" .. quoted ..
    ", CAST(FLOOR((LENGTH(" .. quoted .. ") + 1) / 2.0) AS BIGINT), 1) " ..
    "ELSE '' END", "middle_char")
end

-- Appends the penultimate character of each string.
function DataFrame:penultimate_char(column, name)
  local source = string_marker_column(self, column, "penultimate_char")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN LENGTH(" .. quoted .. ") >= 2 THEN SUBSTR(" .. quoted ..
    ", LENGTH(" .. quoted .. ") - 1, 1) ELSE '' END", "penultimate_char")
end

-- Removes the first count characters from each string.
function DataFrame:drop_left(column, count, name)
  local source = string_marker_column(self, column, "drop_left")
  if type(count) ~= "number" or count % 1 ~= 0 or count < 0 or
      count > MAX_SAFE_INTEGER then
    error("drop_left count must be a non-negative integer", 2)
  end
  return append_expression(self, name,
    "SUBSTR(" .. quote_identifier(source) .. ", " .. tostring(count + 1) ..
    ")", "drop_left")
end

-- Removes the last count characters from each string.
function DataFrame:drop_right(column, count, name)
  local source = string_marker_column(self, column, "drop_right")
  if type(count) ~= "number" or count % 1 ~= 0 or count < 0 or
      count > MAX_SAFE_INTEGER then
    error("drop_right count must be a non-negative integer", 2)
  end
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN LENGTH(" .. quoted .. ") > " .. tostring(count) ..
    " THEN LEFT(" .. quoted .. ", GREATEST(CAST(LENGTH(" .. quoted ..
    ") AS BIGINT) - " .. tostring(count) .. ", CAST(0 AS BIGINT))) ELSE '' END",
    "drop_right")
end

local function single_numeric_expression(self, column, function_name, label,
    name)
  local source = numeric_column_name(self, column, label)
  return append_expression(self, name,
    function_name .. "(" .. quote_identifier(source) .. ")", label)
end

-- Appends the absolute value of a numeric column.
function DataFrame:abs(column, name)
  return single_numeric_expression(self, column, "ABS", "abs", name)
end

-- Appends a rounded numeric column with a non-negative decimal count.
function DataFrame:round(column, decimals, name)
  local source = numeric_column_name(self, column, "round")
  if type(decimals) ~= "number" or decimals % 1 ~= 0 or decimals < 0 or
      decimals > MAX_SAFE_INTEGER then
    error("round decimals must be a non-negative integer", 2)
  end
  return append_expression(self, name,
    "ROUND(" .. quote_identifier(source) .. ", " .. tostring(decimals) .. ")",
    "round")
end

-- Appends the floor of a numeric column.
function DataFrame:floor(column, name)
  return single_numeric_expression(self, column, "FLOOR", "floor", name)
end

-- Appends the ceiling of a numeric column.
function DataFrame:ceil(column, name)
  return single_numeric_expression(self, column, "CEIL", "ceil", name)
end

local function decimal_places(value, label)
  if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or value > 15 then
    error(label .. " decimals must be an integer between 0 and 15", 2)
  end
  return value
end

-- Appends the integer part of a numeric column, toward zero.
function DataFrame:trunc(column, name)
  return single_numeric_expression(self, column, "TRUNC", "trunc", name)
end

-- Appends a numeric column truncated to a fixed number of decimals.
function DataFrame:trunc_to(column, decimals, name)
  local source = numeric_column_name(self, column, "trunc_to")
  decimals = decimal_places(decimals, "trunc_to")
  return append_expression(self, name,
    "TRUNC(" .. quote_identifier(source) .. ", " .. tostring(decimals) .. ")",
    "trunc_to")
end

-- Appends the fractional part of a numeric column.
function DataFrame:fract(column, name)
  local source = numeric_column_name(self, column, "fract")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "(" .. quoted .. " - TRUNC(" .. quoted .. "))", "fract")
end

local function scaled_round(self, column, decimals, function_name, label, name)
  local source = numeric_column_name(self, column, label)
  decimals = decimal_places(decimals, label)
  local quoted = quote_identifier(source)
  local scale = "POW(10.0, " .. tostring(decimals) .. ")"
  return append_expression(self, name,
    "(" .. function_name .. "(" .. quoted .. " * " .. scale .. ") / " ..
    scale .. ")", label)
end

-- Appends a numeric column floored to a fixed number of decimals.
function DataFrame:floor_to(column, decimals, name)
  return scaled_round(self, column, decimals, "FLOOR", "floor_to", name)
end

-- Appends a numeric column ceiled to a fixed number of decimals.
function DataFrame:ceil_to(column, decimals, name)
  return scaled_round(self, column, decimals, "CEIL", "ceil_to", name)
end

-- Appends the sign of a numeric column.
function DataFrame:sign(column, name)
  return single_numeric_expression(self, column, "SIGN", "sign", name)
end

-- Appends the z-score of a numeric column.
function DataFrame:standardize(column, name)
  local source = numeric_column_name(self, column, "standardize")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "(" .. quoted .. " - AVG(" .. quoted .. ") OVER ()) / " ..
    "STDDEV(" .. quoted .. ") OVER ()", "standardize")
end

-- Appends the min-max normalized form of a numeric column.
function DataFrame:min_max_scale(column, name)
  local source = numeric_column_name(self, column, "min_max_scale")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "(" .. quoted .. " - MIN(" .. quoted .. ") OVER ()) / " ..
    "(MAX(" .. quoted .. ") OVER () - MIN(" .. quoted .. ") OVER ())",
    "min_max_scale")
end

-- Appends a numeric column centered on its mean.
function DataFrame:center(column, name)
  local source = numeric_column_name(self, column, "center")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "(" .. quoted .. " - AVG(" .. quoted .. ") OVER ())", "center")
end

-- Appends natural-log(1 + x) for a numeric column.
function DataFrame:log1p(column, name)
  local source = numeric_column_name(self, column, "log1p")
  return append_expression(self, name,
    "LN(1 + " .. quote_identifier(source) .. ")", "log1p")
end

-- Appends e raised to a numeric column.
function DataFrame:exp(column, name)
  local source = numeric_column_name(self, column, "exp")
  return append_expression(self, name,
    "EXP(" .. quote_identifier(source) .. ")", "exp")
end

-- Appends the square root of a numeric column.
function DataFrame:sqrt(column, name)
  return single_numeric_expression(self, column, "SQRT", "sqrt", name)
end

-- Appends the cube root of a numeric column.
function DataFrame:cbrt(column, name)
  return single_numeric_expression(self, column, "CBRT", "cbrt", name)
end

-- Appends the natural logarithm of a numeric column.
function DataFrame:ln(column, name)
  return single_numeric_expression(self, column, "LN", "ln", name)
end

-- Appends the base-10 logarithm of a numeric column.
function DataFrame:log10(column, name)
  return single_numeric_expression(self, column, "LOG10", "log10", name)
end

-- Appends the base-2 logarithm of a numeric column.
function DataFrame:log2(column, name)
  return single_numeric_expression(self, column, "LOG2", "log2", name)
end

local function finite_base(value, label)
  if type(value) ~= "number" or value ~= value or value == math.huge or
      value == -math.huge then
    error(label .. " must be a finite number", 2)
  end
  return value
end

-- Appends a logarithm with a finite base greater than zero and not one.
function DataFrame:log(column, base, name)
  local source = numeric_column_name(self, column, "log")
  base = finite_base(base, "log base")
  if base <= 0 or base == 1 then
    error("log base must be greater than zero and not one", 2)
  end
  return append_expression(self, name,
    "LOG(" .. quote_identifier(source) .. ", " ..
    string.format("%.17g", base) .. ")", "log")
end

-- Appends `base` raised to each numeric column value.
function DataFrame:pow_base(base, column, name)
  base = finite_base(base, "pow_base base")
  local source = numeric_column_name(self, column, "pow_base")
  return append_expression(self, name,
    "POW(CAST(" .. string.format("%.17g", base) .. " AS DOUBLE), " ..
    quote_identifier(source) .. ")", "pow_base")
end

-- Appends the nth root of a numeric column.
function DataFrame:root(column, degree, name)
  local source = numeric_column_name(self, column, "root")
  if type(degree) ~= "number" or degree % 1 ~= 0 or degree < 2 then
    error("root degree must be an integer greater than one", 2)
  end
  return append_expression(self, name,
    "POW(" .. quote_identifier(source) .. ", " ..
    string.format("%.17g", 1 / degree) .. ")", "root")
end

-- Appends ten raised to each numeric column value.
function DataFrame:exp10(column, name)
  local source = numeric_column_name(self, column, "exp10")
  return append_expression(self, name,
    "POW(10.0, " .. quote_identifier(source) .. ")", "exp10")
end

-- Appends a square root, using a fallback for negative values.
function DataFrame:sqrt_or(column, fallback, name)
  local source = numeric_column_name(self, column, "sqrt_or")
  local literal = numeric_fallback(fallback, "sqrt_or")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " < 0 THEN " .. literal .. " ELSE SQRT(" ..
    quoted .. ") END", "sqrt_or")
end

-- Appends a natural logarithm, using a fallback for non-positive values.
function DataFrame:ln_or(column, fallback, name)
  local source = numeric_column_name(self, column, "ln_or")
  local literal = numeric_fallback(fallback, "ln_or")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " <= 0 THEN " .. literal .. " ELSE LN(" ..
    quoted .. ") END", "ln_or")
end

-- Appends a base-2 logarithm, using a fallback for non-positive values.
function DataFrame:log2_or(column, fallback, name)
  local source = numeric_column_name(self, column, "log2_or")
  local literal = numeric_fallback(fallback, "log2_or")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " <= 0 THEN " .. literal .. " ELSE LOG2(" ..
    quoted .. ") END", "log2_or")
end

-- Appends a logarithm in a base, using a fallback for non-positive values.
function DataFrame:log_or(column, base, fallback, name)
  local source = numeric_column_name(self, column, "log_or")
  if type(base) ~= "number" or base ~= base or base == math.huge or
      base == -math.huge or base <= 0 or base == 1 then
    error("log_or base must be finite, greater than zero, and not one", 2)
  end
  local literal = numeric_fallback(fallback, "log_or")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " <= 0 THEN " .. literal .. " ELSE LOG(" ..
    quoted .. ", " .. string.format("%.17g", base) .. ") END", "log_or")
end

-- Appends an nth root, using a fallback for invalid negative even roots.
function DataFrame:root_or(column, degree, fallback, name)
  local source = numeric_column_name(self, column, "root_or")
  if type(degree) ~= "number" or degree % 1 ~= 0 or degree < 2 then
    error("root_or degree must be an integer greater than one", 2)
  end
  local literal = numeric_fallback(fallback, "root_or")
  local quoted = quote_identifier(source)
  local exponent = string.format("%.17g", 1 / degree)
  if degree % 2 == 0 then
    return append_expression(self, name,
      "CASE WHEN " .. quoted .. " < 0 THEN " .. literal .. " ELSE POW(" ..
      quoted .. ", " .. exponent .. ") END", "root_or")
  end
  return append_expression(self, name,
    "(SIGN(" .. quoted .. ") * POW(ABS(" .. quoted .. "), " .. exponent ..
    "))", "root_or")
end

-- Appends a numeric column raised to a finite scalar exponent.
function DataFrame:pow(column, exponent, name)
  local source = numeric_column_name(self, column, "pow")
  if type(exponent) ~= "number" or exponent ~= exponent or
      exponent == math.huge or exponent == -math.huge then
    error("pow exponent must be a finite number", 2)
  end
  return append_expression(self, name,
    "POW(" .. quote_identifier(source) .. ", " ..
    string.format("%.17g", exponent) .. ")", "pow")
end

-- Appends the sine of a numeric column.
function DataFrame:sin(column, name)
  return single_numeric_expression(self, column, "SIN", "sin", name)
end

-- Appends the cosine of a numeric column.
function DataFrame:cos(column, name)
  return single_numeric_expression(self, column, "COS", "cos", name)
end

-- Appends the tangent of a numeric column.
function DataFrame:tan(column, name)
  return single_numeric_expression(self, column, "TAN", "tan", name)
end

-- Appends the arcsine of a numeric column.
function DataFrame:asin(column, name)
  return single_numeric_expression(self, column, "ASIN", "asin", name)
end

-- Appends the arccosine of a numeric column.
function DataFrame:acos(column, name)
  return single_numeric_expression(self, column, "ACOS", "acos", name)
end

-- Appends radians converted to degrees.
function DataFrame:degrees(column, name)
  return single_numeric_expression(self, column, "DEGREES", "degrees", name)
end

-- Appends degrees converted to radians.
function DataFrame:radians(column, name)
  return single_numeric_expression(self, column, "RADIANS", "radians", name)
end

-- Appends the cotangent of a numeric column.
function DataFrame:cot(column, name)
  local source = numeric_column_name(self, column, "cot")
  return append_expression(self, name,
    "(1 / TAN(" .. quote_identifier(source) .. "))", "cot")
end

-- Appends the secant of a numeric column.
function DataFrame:sec(column, name)
  local source = numeric_column_name(self, column, "sec")
  return append_expression(self, name,
    "(1 / COS(" .. quote_identifier(source) .. "))", "sec")
end

-- Appends the two-argument arctangent of two numeric columns.
function DataFrame:atan2(left, right, name)
  local left_name = numeric_column_name(self, left, "atan2")
  local right_name = numeric_column_name(self, right, "atan2")
  return append_expression(self, name,
    "ATAN2(" .. quote_identifier(left_name) .. ", " ..
    quote_identifier(right_name) .. ")", "atan2")
end

-- Appends an arcsine, using a fallback outside [-1, 1].
function DataFrame:asin_or(column, fallback, name)
  local source = numeric_column_name(self, column, "asin_or")
  local literal = numeric_fallback(fallback, "asin_or")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " < -1 OR " .. quoted .. " > 1 THEN " ..
    literal .. " ELSE ASIN(" .. quoted .. ") END", "asin_or")
end

-- Appends an arccosine, using a fallback outside [-1, 1].
function DataFrame:acos_or(column, fallback, name)
  local source = numeric_column_name(self, column, "acos_or")
  local literal = numeric_fallback(fallback, "acos_or")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " < -1 OR " .. quoted .. " > 1 THEN " ..
    literal .. " ELSE ACOS(" .. quoted .. ") END", "acos_or")
end

-- Appends a cotangent, using a fallback where TAN is zero.
function DataFrame:cot_or(column, fallback, name)
  local source = numeric_column_name(self, column, "cot_or")
  local literal = numeric_fallback(fallback, "cot_or")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN TAN(" .. quoted .. ") = 0 THEN " .. literal ..
    " ELSE 1 / TAN(" .. quoted .. ") END", "cot_or")
end

-- Appends a secant, using a fallback where COS is zero.
function DataFrame:sec_or(column, fallback, name)
  local source = numeric_column_name(self, column, "sec_or")
  local literal = numeric_fallback(fallback, "sec_or")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN COS(" .. quoted .. ") = 0 THEN " .. literal ..
    " ELSE 1 / COS(" .. quoted .. ") END", "sec_or")
end

-- Appends atan2, using a fallback when both operands are zero.
function DataFrame:atan2_or(left, right, fallback, name)
  local left_name = numeric_column_name(self, left, "atan2_or")
  local right_name = numeric_column_name(self, right, "atan2_or")
  local literal = numeric_fallback(fallback, "atan2_or")
  local quoted_left = quote_identifier(left_name)
  local quoted_right = quote_identifier(right_name)
  return append_expression(self, name,
    "CASE WHEN " .. quoted_left .. " = 0 AND " .. quoted_right .. " = 0 THEN " ..
    literal .. " ELSE ATAN2(" .. quoted_left .. ", " .. quoted_right .. ") END",
    "atan2_or")
end

local function scalar_arithmetic(self, column, value, operator, label, name,
    nonzero)
  local source = numeric_column_name(self, column, label)
  if type(value) ~= "number" or value ~= value or value == math.huge or
      value == -math.huge then
    error(label .. " value must be a finite number", 2)
  end
  if nonzero and value == 0 then
    error(label .. " value must not be zero", 2)
  end
  return append_expression(self, name,
    "(" .. quote_identifier(source) .. " " .. operator .. " " ..
    string.format("%.17g", value) .. ")", label)
end

-- Appends the additive inverse of a numeric column.
function DataFrame:negate(column, name)
  local source = numeric_column_name(self, column, "negate")
  return append_expression(self, name,
    "(-" .. quote_identifier(source) .. ")", "negate")
end

-- Appends the square of a numeric column.
function DataFrame:square(column, name)
  local source = numeric_column_name(self, column, "square")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "(" .. quoted .. " * " .. quoted .. ")", "square")
end

-- Appends the cube of a numeric column.
function DataFrame:cube(column, name)
  local source = numeric_column_name(self, column, "cube")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "(" .. quoted .. " * " .. quoted .. " * " .. quoted .. ")", "cube")
end

-- Appends the reciprocal of a numeric column.
function DataFrame:reciprocal(column, name)
  local source = numeric_column_name(self, column, "reciprocal")
  return append_expression(self, name,
    "(1 / " .. quote_identifier(source) .. ")", "reciprocal")
end

-- Appends `column * factor + offset`.
function DataFrame:linear(column, factor, offset, name)
  local source = numeric_column_name(self, column, "linear")
  if type(factor) ~= "number" or factor ~= factor or factor == math.huge or
      factor == -math.huge then
    error("linear factor must be a finite number", 2)
  end
  if type(offset) ~= "number" or offset ~= offset or offset == math.huge or
      offset == -math.huge then
    error("linear offset must be a finite number", 2)
  end
  return append_expression(self, name,
    "((" .. quote_identifier(source) .. " * " ..
    string.format("%.17g", factor) .. ") + " ..
    string.format("%.17g", offset) .. ")", "linear")
end

-- Appends a numeric column plus a scalar.
function DataFrame:add(column, value, name)
  return scalar_arithmetic(self, column, value, "+", "add", name, false)
end

-- Appends a numeric column minus a scalar.
function DataFrame:subtract(column, value, name)
  return scalar_arithmetic(self, column, value, "-", "subtract", name, false)
end

-- Appends a numeric column multiplied by a scalar.
function DataFrame:multiply(column, value, name)
  return scalar_arithmetic(self, column, value, "*", "multiply", name, false)
end

-- Appends a numeric column divided by a non-zero scalar.
function DataFrame:divide(column, value, name)
  return scalar_arithmetic(self, column, value, "/", "divide", name, true)
end

-- Appends values multiplied by 100 as percentages.
function DataFrame:to_percent(column, name)
  return self:multiply(column, 100, name or "to_percent")
end

-- Appends values multiplied by 1000 as permille.
function DataFrame:to_permille(column, name)
  return self:multiply(column, 1000, name or "to_permille")
end

-- Appends values multiplied by 10000 as basis points.
function DataFrame:to_basis_points(column, name)
  return self:multiply(column, 10000, name or "to_basis_points")
end

-- Appends percentage values divided by 100.
function DataFrame:from_percent(column, name)
  return self:divide(column, 100, name or "from_percent")
end

-- Appends basis-point values divided by 10000.
function DataFrame:from_basis_points(column, name)
  return self:divide(column, 10000, name or "from_basis_points")
end

-- Appends permille values divided by 1000.
function DataFrame:from_permille(column, name)
  return self:divide(column, 1000, name or "from_permille")
end

local function total_share_expression(self, column, multiplier, label, name)
  local source = numeric_column_name(self, column, label)
  local quoted = quote_identifier(source)
  local total = "SUM(" .. quoted .. ") OVER ()"
  local ratio = quoted .. " / " .. total
  if multiplier ~= nil then
    ratio = "(" .. ratio .. ") * " .. tostring(multiplier)
  end
  return append_expression(self, name,
    "CASE WHEN " .. total .. " = 0 THEN NULL ELSE " .. ratio .. " END",
    label)
end

-- Appends each value as a fraction of the column total.
function DataFrame:fraction_of_total(column, name)
  return total_share_expression(self, column, nil, "fraction_of_total", name)
end

-- Appends each value as a percentage of the column total.
function DataFrame:percent_of_total(column, name)
  return total_share_expression(self, column, 100, "percent_of_total", name)
end

-- Appends each value as permille of the column total.
function DataFrame:permille_of_total(column, name)
  return total_share_expression(self, column, 1000, "permille_of_total", name)
end

-- Appends each value as basis points of the column total.
function DataFrame:basis_points_of_total(column, name)
  return total_share_expression(self, column, 10000,
    "basis_points_of_total", name)
end

-- Appends a numeric column modulo a non-zero scalar.
function DataFrame:modulo(column, value, name)
  return scalar_arithmetic(self, column, value, "%", "modulo", name, true)
end

local function binary_arithmetic(self, left, right, operator, label, name)
  local left_name = numeric_column_name(self, left, label)
  local right_name = numeric_column_name(self, right, label)
  return append_expression(self, name,
    "(" .. quote_identifier(left_name) .. " " .. operator .. " " ..
    quote_identifier(right_name) .. ")", label)
end

-- Appends the row-wise sum of two numeric columns.
function DataFrame:add_columns(left, right, name)
  return binary_arithmetic(self, left, right, "+", "add_columns", name)
end

-- Appends the row-wise difference of two numeric columns.
function DataFrame:subtract_columns(left, right, name)
  return binary_arithmetic(self, left, right, "-", "subtract_columns", name)
end

-- Appends the row-wise product of two numeric columns.
function DataFrame:multiply_columns(left, right, name)
  return binary_arithmetic(self, left, right, "*", "multiply_columns", name)
end

-- Appends the row-wise quotient of two numeric columns.
function DataFrame:divide_columns(left, right, name)
  return binary_arithmetic(self, left, right, "/", "divide_columns", name)
end

-- Appends the row-wise remainder of two numeric columns.
function DataFrame:modulo_columns(left, right, name)
  return binary_arithmetic(self, left, right, "%", "modulo_columns", name)
end

local function safe_number(value, label)
  if type(value) ~= "number" or value ~= value or value == math.huge or
      value == -math.huge then
    error(label .. " must be a finite number", 2)
  end
  return string.format("%.17g", value)
end

-- Divides by a scalar, using a fallback when the divisor is zero.
function DataFrame:divide_or(column, divisor, fallback, name)
  local source = numeric_column_name(self, column, "divide_or")
  local divisor_literal = safe_number(divisor, "divide_or divisor")
  local fallback_literal = safe_number(fallback, "divide_or fallback")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. divisor_literal .. " = 0 THEN " .. fallback_literal ..
    " ELSE " .. quoted .. " / " .. divisor_literal .. " END", "divide_or")
end

-- Divides two numeric columns, using a fallback when the divisor is zero.
function DataFrame:divide_columns_or(left, right, fallback, name)
  local left_name = numeric_column_name(self, left, "divide_columns_or")
  local right_name = numeric_column_name(self, right, "divide_columns_or")
  local fallback_literal = safe_number(fallback, "divide_columns_or fallback")
  local quoted_right = quote_identifier(right_name)
  return append_expression(self, name,
    "CASE WHEN " .. quoted_right .. " = 0 THEN " .. fallback_literal ..
    " ELSE " .. quote_identifier(left_name) .. " / " .. quoted_right ..
    " END", "divide_columns_or")
end

-- Appends the reciprocal, using a fallback at zero.
function DataFrame:reciprocal_or(column, fallback, name)
  local source = numeric_column_name(self, column, "reciprocal_or")
  local fallback_literal = safe_number(fallback, "reciprocal_or fallback")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. quoted .. " = 0 THEN " .. fallback_literal ..
    " ELSE 1 / " .. quoted .. " END", "reciprocal_or")
end

-- Takes the modulo by a scalar, using a fallback at zero.
function DataFrame:modulo_or(column, divisor, fallback, name)
  local source = numeric_column_name(self, column, "modulo_or")
  local divisor_literal = safe_number(divisor, "modulo_or divisor")
  local fallback_literal = safe_number(fallback, "modulo_or fallback")
  local quoted = quote_identifier(source)
  return append_expression(self, name,
    "CASE WHEN " .. divisor_literal .. " = 0 THEN " .. fallback_literal ..
    " ELSE " .. quoted .. " % " .. divisor_literal .. " END", "modulo_or")
end

-- Takes the row-wise modulo, using a fallback when the divisor is zero.
function DataFrame:modulo_columns_or(left, right, fallback, name)
  local left_name = numeric_column_name(self, left, "modulo_columns_or")
  local right_name = numeric_column_name(self, right, "modulo_columns_or")
  local fallback_literal = safe_number(fallback, "modulo_columns_or fallback")
  local quoted_right = quote_identifier(right_name)
  return append_expression(self, name,
    "CASE WHEN " .. quoted_right .. " = 0 THEN " .. fallback_literal ..
    " ELSE " .. quote_identifier(left_name) .. " % " .. quoted_right ..
    " END", "modulo_columns_or")
end

local function horizontal_columns(frame, columns, label, numeric)
  local selected = subset_columns(frame, columns, label)
  if selected == nil then
    error(label .. " columns must be a column name or a list of names", 2)
  end
  local names = {}
  for _, name in ipairs(selected) do
    names[#names + 1] = numeric and numeric_column_name(frame, name, label)
      or name
  end
  return names
end

local function horizontal_expression(names, separator)
  local parts = {}
  for _, name in ipairs(names) do
    parts[#parts + 1] = quote_identifier(name)
  end
  return table.concat(parts, separator)
end

-- Appends the row-wise sum of a numeric column list.
function DataFrame:sum_columns(columns, name)
  local names = horizontal_columns(self, columns, "sum_columns", true)
  return append_expression(self, name,
    "(" .. horizontal_expression(names, " + ") .. ")", "sum_columns")
end

-- Appends the row-wise mean of a numeric column list.
function DataFrame:mean_columns(columns, name)
  local names = horizontal_columns(self, columns, "mean_columns", true)
  return append_expression(self, name,
    "((" .. horizontal_expression(names, " + ") .. ") / " ..
    tostring(#names) .. ")", "mean_columns")
end

-- Appends the row-wise minimum of a numeric column list.
function DataFrame:min_columns(columns, name)
  local names = horizontal_columns(self, columns, "min_columns", true)
  return append_expression(self, name,
    "LEAST(" .. horizontal_expression(names, ", ") .. ")", "min_columns")
end

-- Appends the row-wise maximum of a numeric column list.
function DataFrame:max_columns(columns, name)
  local names = horizontal_columns(self, columns, "max_columns", true)
  return append_expression(self, name,
    "GREATEST(" .. horizontal_expression(names, ", ") .. ")", "max_columns")
end

-- Appends the row-wise non-null count of a column list.
function DataFrame:count_columns(columns, name)
  local names = horizontal_columns(self, columns, "count_columns", false)
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = "CASE WHEN " .. quote_identifier(column) ..
      " IS NULL THEN 0 ELSE 1 END"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " + ") .. ")", "count_columns")
end

-- Appends the row-wise null count of a column list.
function DataFrame:null_count_columns(columns, name)
  local names = horizontal_columns(self, columns, "null_count_columns", false)
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = "CASE WHEN " .. quote_identifier(column) ..
      " IS NULL THEN 1 ELSE 0 END"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " + ") .. ")", "null_count_columns")
end

-- True when any selected column is null on the row.
function DataFrame:any_null_columns(columns, name)
  local names = horizontal_columns(self, columns, "any_null_columns", false)
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = quote_identifier(column) .. " IS NULL"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " OR ") .. ")", "any_null_columns")
end

-- True when all selected columns are null on the row.
function DataFrame:all_null_columns(columns, name)
  local names = horizontal_columns(self, columns, "all_null_columns", false)
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = quote_identifier(column) .. " IS NULL"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " AND ") .. ")", "all_null_columns")
end

-- True when any selected column is non-null on the row.
function DataFrame:any_non_null_columns(columns, name)
  local names = horizontal_columns(self, columns, "any_non_null_columns",
    false)
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = quote_identifier(column) .. " IS NOT NULL"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " OR ") .. ")", "any_non_null_columns")
end

-- True when all selected columns are non-null on the row.
function DataFrame:all_non_null_columns(columns, name)
  local names = horizontal_columns(self, columns, "all_non_null_columns",
    false)
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = quote_identifier(column) .. " IS NOT NULL"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " AND ") .. ")", "all_non_null_columns")
end

-- Appends the row-wise product of a numeric column list.
function DataFrame:product_columns(columns, name)
  local names = horizontal_columns(self, columns, "product_columns", true)
  return append_expression(self, name,
    "(" .. horizontal_expression(names, " * ") .. ")", "product_columns")
end

local function horizontal_boolean_columns(frame, columns, label)
  local names = horizontal_columns(frame, columns, label, false)
  for _, name in ipairs(names) do
    boolean_column_name(frame, name, label)
  end
  return names
end

-- Appends the row-wise Boolean OR of a bool column list.
function DataFrame:any_columns(columns, name)
  local names = horizontal_boolean_columns(self, columns, "any_columns")
  return append_expression(self, name,
    "(" .. horizontal_expression(names, " OR ") .. ")", "any_columns")
end

-- Appends the row-wise Boolean AND of a bool column list.
function DataFrame:all_columns(columns, name)
  local names = horizontal_boolean_columns(self, columns, "all_columns")
  return append_expression(self, name,
    "(" .. horizontal_expression(names, " AND ") .. ")", "all_columns")
end

-- Appends the row-wise count of true bool values.
function DataFrame:count_true_columns(columns, name)
  local names = horizontal_boolean_columns(self, columns,
    "count_true_columns")
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = "CASE WHEN " .. quote_identifier(column) ..
      " THEN 1 ELSE 0 END"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " + ") .. ")", "count_true_columns")
end

-- Appends the row-wise Boolean NOR (no input column true).
function DataFrame:none_columns(columns, name)
  local names = horizontal_boolean_columns(self, columns, "none_columns")
  return append_expression(self, name,
    "NOT (" .. horizontal_expression(names, " OR ") .. ")", "none_columns")
end

-- Appends the row-wise Boolean NAND (not all input columns true).
function DataFrame:nand_columns(columns, name)
  local names = horizontal_boolean_columns(self, columns, "nand_columns")
  return append_expression(self, name,
    "NOT (" .. horizontal_expression(names, " AND ") .. ")", "nand_columns")
end

-- Appends the row-wise count of false bool values.
function DataFrame:count_false_columns(columns, name)
  local names = horizontal_boolean_columns(self, columns,
    "count_false_columns")
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = "CASE WHEN " .. quote_identifier(column) ..
      " = false THEN 1 ELSE 0 END"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " + ") .. ")", "count_false_columns")
end

-- Appends the row-wise count of null bool values.
function DataFrame:count_null_columns(columns, name)
  local names = horizontal_boolean_columns(self, columns,
    "count_null_columns")
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = "CASE WHEN " .. quote_identifier(column) ..
      " IS NULL THEN 1 ELSE 0 END"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " + ") .. ")", "count_null_columns")
end

-- Appends the row-wise count of non-null bool values.
function DataFrame:count_non_null_columns(columns, name)
  local names = horizontal_boolean_columns(self, columns,
    "count_non_null_columns")
  local parts = {}
  for _, column in ipairs(names) do
    parts[#parts + 1] = "CASE WHEN " .. quote_identifier(column) ..
      " IS NOT NULL THEN 1 ELSE 0 END"
  end
  return append_expression(self, name,
    "(" .. table.concat(parts, " + ") .. ")", "count_non_null_columns")
end

-- Appends the first non-null value across a compatible column list.
function DataFrame:first_non_null_columns(columns, name)
  local names = horizontal_columns(self, columns,
    "first_non_null_columns", false)
  return append_expression(self, name,
    "COALESCE(" .. horizontal_expression(names, ", ") .. ")",
    "first_non_null_columns")
end

local function column_comparison(self, left, right, operator, label, name)
  if type(left) ~= "string" or left == "" then
    error(label .. " left column must be a non-empty string", 2)
  end
  if type(right) ~= "string" or right == "" then
    error(label .. " right column must be a non-empty string", 2)
  end
  local left_name = subset_columns(self, left, label)[1]
  local right_name = subset_columns(self, right, label)[1]
  return marker_frame(self, name,
    quote_identifier(left_name) .. " " .. operator .. " " ..
    quote_identifier(right_name), label)
end

-- Appends a Boolean marker for row-wise column equality.
function DataFrame:equal_columns(left, right, name)
  return column_comparison(self, left, right, "=", "equal_columns", name)
end

-- Appends a Boolean marker for row-wise column inequality.
function DataFrame:not_equal_columns(left, right, name)
  return column_comparison(self, left, right, "<>", "not_equal_columns", name)
end

-- Appends a Boolean marker for left < right.
function DataFrame:less_columns(left, right, name)
  return column_comparison(self, left, right, "<", "less_columns", name)
end

-- Appends a Boolean marker for left <= right.
function DataFrame:less_equal_columns(left, right, name)
  return column_comparison(self, left, right, "<=", "less_equal_columns", name)
end

-- Appends a Boolean marker for left > right.
function DataFrame:greater_columns(left, right, name)
  return column_comparison(self, left, right, ">", "greater_columns", name)
end

-- Appends a Boolean marker for left >= right.
function DataFrame:greater_equal_columns(left, right, name)
  return column_comparison(self, left, right, ">=", "greater_equal_columns",
    name)
end

-- Appends a Boolean marker for case-insensitive string column equality.
function DataFrame:equal_columns_ignore_case(left, right, name)
  local left_name = string_marker_column(self, left,
    "equal_columns_ignore_case")
  local right_name = string_marker_column(self, right,
    "equal_columns_ignore_case")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(left_name) ..
    ") = LOWER(" .. quote_identifier(right_name) .. ")",
    "equal_columns_ignore_case")
end

-- Appends a Boolean marker for case-insensitive string column inequality.
function DataFrame:not_equal_columns_ignore_case(left, right, name)
  local left_name = string_marker_column(self, left,
    "not_equal_columns_ignore_case")
  local right_name = string_marker_column(self, right,
    "not_equal_columns_ignore_case")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(left_name) ..
    ") <> LOWER(" .. quote_identifier(right_name) .. ")",
    "not_equal_columns_ignore_case")
end

-- Appends a Boolean marker for left < right ignoring ASCII case.
function DataFrame:less_columns_ignore_case(left, right, name)
  local left_name = string_marker_column(self, left,
    "less_columns_ignore_case")
  local right_name = string_marker_column(self, right,
    "less_columns_ignore_case")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(left_name) ..
    ") < LOWER(" .. quote_identifier(right_name) .. ")",
    "less_columns_ignore_case")
end

-- Appends a Boolean marker for left <= right ignoring ASCII case.
function DataFrame:less_equal_columns_ignore_case(left, right, name)
  local left_name = string_marker_column(self, left,
    "less_equal_columns_ignore_case")
  local right_name = string_marker_column(self, right,
    "less_equal_columns_ignore_case")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(left_name) ..
    ") <= LOWER(" .. quote_identifier(right_name) .. ")",
    "less_equal_columns_ignore_case")
end

-- Appends a Boolean marker for left > right ignoring ASCII case.
function DataFrame:greater_columns_ignore_case(left, right, name)
  local left_name = string_marker_column(self, left,
    "greater_columns_ignore_case")
  local right_name = string_marker_column(self, right,
    "greater_columns_ignore_case")
  return marker_frame(self, name, "LOWER(" .. quote_identifier(left_name) ..
    ") > LOWER(" .. quote_identifier(right_name) .. ")",
    "greater_columns_ignore_case")
end

local function boolean_binary(self, left, right, operator, label, name)
  local left_name = boolean_column_name(self, left, label)
  local right_name = boolean_column_name(self, right, label)
  return marker_frame(self, name,
    "(" .. quote_identifier(left_name) .. " " .. operator .. " " ..
    quote_identifier(right_name) .. ")", label)
end

-- Appends the row-wise Boolean AND of two bool columns.
function DataFrame:and_columns(left, right, name)
  return boolean_binary(self, left, right, "AND", "and_columns", name)
end

-- Appends the row-wise Boolean OR of two bool columns.
function DataFrame:or_columns(left, right, name)
  return boolean_binary(self, left, right, "OR", "or_columns", name)
end

-- Appends the row-wise Boolean XOR of two bool columns.
function DataFrame:xor_columns(left, right, name)
  return boolean_binary(self, left, right, "XOR", "xor_columns", name)
end

-- Appends the row-wise Boolean negation of a bool column.
function DataFrame:not_column(column, name)
  local source = boolean_column_name(self, column, "not_column")
  return marker_frame(self, name,
    "NOT " .. quote_identifier(source), "not_column")
end

local function date_part_expression(self, column, part, label, name,
    datetime_only)
  local source = temporal_column_name(self, column, label, datetime_only)
  return append_expression(self, name,
    "DATE_PART('" .. part .. "', " .. quote_identifier(source) .. ")", label)
end

-- Appends the year of a date or datetime column.
function DataFrame:year(column, name)
  return date_part_expression(self, column, "year", "year", name, false)
end

-- Appends the month of a date or datetime column.
function DataFrame:month(column, name)
  return date_part_expression(self, column, "month", "month", name, false)
end

-- Appends the day of a date or datetime column.
function DataFrame:day(column, name)
  return date_part_expression(self, column, "day", "day", name, false)
end

-- Appends the hour of a datetime column.
function DataFrame:hour(column, name)
  return date_part_expression(self, column, "hour", "hour", name, true)
end

-- Appends the minute of a datetime column.
function DataFrame:minute(column, name)
  return date_part_expression(self, column, "minute", "minute", name, true)
end

-- Appends the quarter of a date or datetime column.
function DataFrame:quarter(column, name)
  return date_part_expression(self, column, "quarter", "quarter", name, false)
end

-- Appends the week number of a date or datetime column.
function DataFrame:week(column, name)
  return date_part_expression(self, column, "week", "week", name, false)
end

-- Appends the weekday number of a date or datetime column.
function DataFrame:weekday(column, name)
  return date_part_expression(self, column, "dow", "weekday", name, false)
end

-- Appends the day-of-year number of a date or datetime column.
function DataFrame:day_of_year(column, name)
  return date_part_expression(self, column, "doy", "day_of_year", name, false)
end

-- Appends the second of a datetime column.
function DataFrame:second(column, name)
  return date_part_expression(self, column, "second", "second", name, true)
end

-- Appends the millisecond component of a datetime column.
function DataFrame:millisecond(column, name)
  return date_part_expression(self, column, "millisecond", "millisecond", name,
    true)
end

-- Appends the microsecond component of a datetime column.
function DataFrame:microsecond(column, name)
  return date_part_expression(self, column, "microsecond", "microsecond", name,
    true)
end

-- Appends the nanosecond component of a datetime column.
function DataFrame:nanosecond(column, name)
  return date_part_expression(self, column, "nanosecond", "nanosecond", name,
    true)
end

-- Appends the locale-independent weekday name.
function DataFrame:weekday_name(column, name)
  local source = temporal_column_name(self, column, "weekday_name", false)
  return append_expression(self, name or "weekday_name",
    "STRFTIME(" .. quote_identifier(source) .. ", '%A')", "weekday_name")
end

-- Appends the locale-independent month name.
function DataFrame:month_name(column, name)
  local source = temporal_column_name(self, column, "month_name", false)
  return append_expression(self, name or "month_name",
    "STRFTIME(" .. quote_identifier(source) .. ", '%B')", "month_name")
end

-- Appends the abbreviated weekday name.
function DataFrame:weekday_short_name(column, name)
  local source = temporal_column_name(self, column, "weekday_short_name",
    false)
  return append_expression(self, name or "weekday_short_name",
    "STRFTIME(" .. quote_identifier(source) .. ", '%a')",
    "weekday_short_name")
end

-- Appends the abbreviated month name.
function DataFrame:month_short_name(column, name)
  local source = temporal_column_name(self, column, "month_short_name", false)
  return append_expression(self, name or "month_short_name",
    "STRFTIME(" .. quote_identifier(source) .. ", '%b')",
    "month_short_name")
end

local function epoch_scaled(self, column, multiplier, label, name)
  local source = temporal_column_name(self, column, label, false)
  return append_expression(self, name,
    "(DATE_PART('epoch', " .. quote_identifier(source) .. ") * " ..
    tostring(multiplier) .. ")", label)
end

-- Appends Unix epoch milliseconds.
function DataFrame:epoch_ms(column, name)
  return epoch_scaled(self, column, 1000, "epoch_ms", name)
end

-- Appends Unix epoch microseconds.
function DataFrame:epoch_us(column, name)
  return epoch_scaled(self, column, 1000000, "epoch_us", name)
end

-- Appends Unix epoch nanoseconds.
function DataFrame:epoch_ns(column, name)
  return epoch_scaled(self, column, 1000000000, "epoch_ns", name)
end

local function temporal_flag(self, column, condition, label, name)
  local source = temporal_column_name(self, column, label, false)
  return marker_frame(self, name, condition(quote_identifier(source)), label)
end

-- True when a date or datetime falls on a weekend.
function DataFrame:is_weekend(column, name)
  return temporal_flag(self, column, function(quoted)
    return "(DATE_PART('dow', " .. quoted .. ") IN (0, 6))"
  end, "is_weekend", name)
end

-- True when a date or datetime falls on a weekday.
function DataFrame:is_weekday(column, name)
  return temporal_flag(self, column, function(quoted)
    return "(DATE_PART('dow', " .. quoted .. ") BETWEEN 1 AND 5)"
  end, "is_weekday", name)
end

-- True when a date or datetime is the first day of a month.
function DataFrame:is_month_start(column, name)
  return temporal_flag(self, column, function(quoted)
    return "(DATE_PART('day', " .. quoted .. ") = 1)"
  end, "is_month_start", name)
end

-- True when a date or datetime is the first day of a year.
function DataFrame:is_year_start(column, name)
  return temporal_flag(self, column, function(quoted)
    return "(DATE_PART('month', " .. quoted .. ") = 1 AND " ..
      "DATE_PART('day', " .. quoted .. ") = 1)"
  end, "is_year_start", name)
end

-- True when a date or datetime is the first day of a quarter.
function DataFrame:is_quarter_start(column, name)
  return temporal_flag(self, column, function(quoted)
    return "(DATE_PART('day', " .. quoted .. ") = 1 AND " ..
      "DATE_PART('month', " .. quoted .. ") IN (1, 4, 7, 10))"
  end, "is_quarter_start", name)
end

-- True when a date or datetime is a Monday.
function DataFrame:is_week_start(column, name)
  return temporal_flag(self, column, function(quoted)
    return "(DATE_PART('dow', " .. quoted .. ") = 1)"
  end, "is_week_start", name)
end

-- True when a date or datetime is a Sunday.
function DataFrame:is_week_end(column, name)
  return temporal_flag(self, column, function(quoted)
    return "(DATE_PART('dow', " .. quoted .. ") = 0)"
  end, "is_week_end", name)
end

-- True when a date or datetime is the last day of a month.
function DataFrame:is_month_end(column, name)
  return temporal_flag(self, column, function(quoted)
    local next = "(" .. quoted .. " + INTERVAL '1 day')"
    return "(DATE_PART('day', " .. next .. ") = 1)"
  end, "is_month_end", name)
end

-- True when a date or datetime is the last day of a year.
function DataFrame:is_year_end(column, name)
  return temporal_flag(self, column, function(quoted)
    local next = "(" .. quoted .. " + INTERVAL '1 day')"
    return "(DATE_PART('month', " .. next .. ") = 1 AND " ..
      "DATE_PART('day', " .. next .. ") = 1)"
  end, "is_year_end", name)
end

-- True when a date or datetime is the last day of a quarter.
function DataFrame:is_quarter_end(column, name)
  return temporal_flag(self, column, function(quoted)
    local next = "(" .. quoted .. " + INTERVAL '1 day')"
    return "(DATE_PART('day', " .. next .. ") = 1 AND " ..
      "DATE_PART('month', " .. next .. ") IN (1, 4, 7, 10))"
  end, "is_quarter_end", name)
end

-- Appends the Unix epoch seconds of a date or datetime column.
function DataFrame:epoch(column, name)
  return date_part_expression(self, column, "epoch", "epoch", name, false)
end

-- Appends the date form of a date or datetime column.
function DataFrame:to_date(column, name)
  local source = temporal_column_name(self, column, "to_date", false)
  return append_expression(self, name,
    "CAST(" .. quote_identifier(source) .. " AS DATE)", "to_date")
end

-- Appends the datetime form of a date or datetime column.
function DataFrame:to_datetime(column, name)
  local source = temporal_column_name(self, column, "to_datetime", false)
  return append_expression(self, name,
    "CAST(" .. quote_identifier(source) .. " AS DATETIME)", "to_datetime")
end

-- Appends a signed 64-bit integer cast of a column.
function DataFrame:to_int(column, name)
  local source = subset_columns(self, column, "to_int")[1]
  return append_expression(self, name or "to_int",
    "CAST(" .. quote_identifier(source) .. " AS BIGINT)", "to_int")
end

-- Appends a 64-bit floating-point cast of a column.
function DataFrame:to_float(column, name)
  local source = subset_columns(self, column, "to_float")[1]
  return append_expression(self, name or "to_float",
    "CAST(" .. quote_identifier(source) .. " AS DOUBLE)", "to_float")
end

-- Appends a Boolean cast of a column.
function DataFrame:to_boolean(column, name)
  local source = subset_columns(self, column, "to_boolean")[1]
  return append_expression(self, name or "to_boolean",
    "CAST(" .. quote_identifier(source) .. " AS BOOLEAN)", "to_boolean")
end

-- Appends a string cast of a column.
function DataFrame:to_string(column, name)
  local source = subset_columns(self, column, "to_string")[1]
  return append_expression(self, name or "to_string",
    "CAST(" .. quote_identifier(source) .. " AS VARCHAR)", "to_string")
end

-- Appends an unsigned 64-bit integer cast of a column.
function DataFrame:to_uint(column, name)
  local source = subset_columns(self, column, "to_uint")[1]
  return append_expression(self, name or "to_uint",
    "CAST(" .. quote_identifier(source) .. " AS UBIGINT)", "to_uint")
end

-- Appends a signed 8-bit integer cast of a column.
function DataFrame:to_int8(column, name)
  local source = subset_columns(self, column, "to_int8")[1]
  return append_expression(self, name or "to_int8",
    "CAST(" .. quote_identifier(source) .. " AS TINYINT)", "to_int8")
end

-- Appends a signed 16-bit integer cast of a column.
function DataFrame:to_int16(column, name)
  local source = subset_columns(self, column, "to_int16")[1]
  return append_expression(self, name or "to_int16",
    "CAST(" .. quote_identifier(source) .. " AS SMALLINT)", "to_int16")
end

-- Appends a signed 32-bit integer cast of a column.
function DataFrame:to_int32(column, name)
  local source = subset_columns(self, column, "to_int32")[1]
  return append_expression(self, name or "to_int32",
    "CAST(" .. quote_identifier(source) .. " AS INTEGER)", "to_int32")
end

-- Appends a 32-bit floating-point cast of a column.
function DataFrame:to_float32(column, name)
  local source = subset_columns(self, column, "to_float32")[1]
  return append_expression(self, name or "to_float32",
    "CAST(" .. quote_identifier(source) .. " AS REAL)", "to_float32")
end

-- Appends an unsigned 32-bit integer cast of a column.
function DataFrame:to_uint32(column, name)
  local source = subset_columns(self, column, "to_uint32")[1]
  return append_expression(self, name or "to_uint32",
    "CAST(" .. quote_identifier(source) .. " AS UINTEGER)", "to_uint32")
end

-- Appends a strftime-formatted string for a date or datetime column.
function DataFrame:strftime(column, format, name)
  local source = temporal_column_name(self, column, "strftime", false)
  if type(format) ~= "string" or format == "" then
    error("strftime format must be a non-empty string", 2)
  end
  return append_expression(self, name,
    "STRFTIME(" .. quote_identifier(source) .. ", " ..
    sql_scalar_literal(format, "strftime format") .. ")", "strftime")
end

-- Formats a temporal column as YYYY-MM-DD.
function DataFrame:format_date(column, name)
  return self:strftime(column, "%Y-%m-%d", name or "format_date")
end

-- Formats a datetime column as HH:MM:SS.
function DataFrame:format_time(column, name)
  return self:strftime(column, "%H:%M:%S", name or "format_time")
end

-- Formats a datetime column as YYYY-MM-DD HH:MM:SS.
function DataFrame:format_datetime(column, name)
  return self:strftime(column, "%Y-%m-%d %H:%M:%S",
    name or "format_datetime")
end

-- Formats a temporal column as ISO week `YYYY-Www`.
function DataFrame:format_iso_week(column, name)
  return self:strftime(column, "%G-W%V", name or "format_iso_week")
end

-- Formats a temporal column as compact YYYYMMDD.
function DataFrame:format_compact(column, name)
  return self:strftime(column, "%Y%m%d", name or "format_compact")
end

-- Parses YYYY-MM-DD text into a datetime column.
function DataFrame:parse_date(column, name)
  return self:strptime(column, "%Y-%m-%d", name or "parse_date")
end

-- Parses YYYY-MM-DD HH:MM:SS text into a datetime column.
function DataFrame:parse_datetime(column, name)
  return self:strptime(column, "%Y-%m-%d %H:%M:%S", name or "parse_datetime")
end

-- Parses YYYY-MM-DDTHH:MM:SS text into a datetime column.
function DataFrame:parse_iso_datetime(column, name)
  return self:strptime(column, "%Y-%m-%dT%H:%M:%S",
    name or "parse_iso_datetime")
end

-- Parses compact YYYYMMDD text into a datetime column.
function DataFrame:parse_compact_date(column, name)
  return self:strptime(column, "%Y%m%d", name or "parse_compact_date")
end

-- Parses MM/DD/YYYY text into a datetime column.
function DataFrame:parse_us_date(column, name)
  return self:strptime(column, "%m/%d/%Y", name or "parse_us_date")
end

local function cast_copy(self, column, sql_type, label, name)
  column = column_name_argument(column, label)
  local source = subset_columns(self, column, label)[1]
  return append_expression(self, name,
    "CAST(" .. quote_identifier(source) .. " AS " .. sql_type .. ")", label)
end

-- Appends a 32-bit integer cast of a column.
function DataFrame:to_i32(column, name)
  return cast_copy(self, column, "INT", "to_i32", name)
end

-- Appends a 64-bit integer cast of a column.
function DataFrame:to_i64(column, name)
  return cast_copy(self, column, "BIGINT", "to_i64", name)
end

-- Appends a 64-bit float cast of a column.
function DataFrame:to_f64(column, name)
  return cast_copy(self, column, "DOUBLE", "to_f64", name)
end

-- Appends a string cast of a column.
function DataFrame:to_str(column, name)
  return cast_copy(self, column, "VARCHAR", "to_str", name)
end

-- Appends a Boolean cast of a column.
function DataFrame:to_bool(column, name)
  return cast_copy(self, column, "BOOLEAN", "to_bool", name)
end

-- Appends an 8-bit integer cast of a column.
function DataFrame:to_i8(column, name)
  return cast_copy(self, column, "TINYINT", "to_i8", name)
end

-- Appends a 16-bit integer cast of a column.
function DataFrame:to_i16(column, name)
  return cast_copy(self, column, "SMALLINT", "to_i16", name)
end

-- Appends a 32-bit float cast of a column.
function DataFrame:to_f32(column, name)
  return cast_copy(self, column, "REAL", "to_f32", name)
end

-- Appends an unsigned 32-bit integer cast of a column.
function DataFrame:to_u32(column, name)
  return cast_copy(self, column, "UINTEGER", "to_u32", name)
end

-- Appends an unsigned 64-bit integer cast of a column.
function DataFrame:to_u64(column, name)
  return cast_copy(self, column, "UBIGINT", "to_u64", name)
end

-- Appends a datetime parsed from a string column with strptime.
function DataFrame:strptime(column, format, name)
  local source = string_marker_column(self, column, "strptime")
  if type(format) ~= "string" or format == "" then
    error("strptime format must be a non-empty string", 2)
  end
  return append_expression(self, name,
    "STRPTIME(" .. quote_identifier(source) .. ", " ..
    sql_scalar_literal(format, "strptime format") .. ")", "strptime")
end

local function dtype_matches(dtype, kind)
  if kind == "numeric" then
    return type(dtype) == "string" and dtype:match("^[iuf]%d+$") ~= nil
  elseif kind == "string" then
    return dtype == "str"
  elseif kind == "boolean" then
    return dtype == "bool"
  elseif kind == "temporal" then
    return dtype == "date" or
      (type(dtype) == "string" and dtype:match("^datetime") ~= nil)
  end
  return dtype == kind
end

local function select_dtype(frame, kind, label, invert)
  if type(kind) ~= "string" or kind == "" then
    error(label .. " dtype must be a non-empty string", 2)
  end
  local schema = frame:schema()
  local matched = {}
  local remaining = {}
  for _, name in ipairs(frame:columns()) do
    if dtype_matches(schema[name], kind) then
      matched[#matched + 1] = name
    else
      remaining[#remaining + 1] = name
    end
  end
  if #matched == 0 then
    error(label .. " found no columns with dtype '" .. kind .. "'", 2)
  end
  if invert then
    if #remaining == 0 then
      error(label .. " would drop every column", 2)
    end
    return frame:select(remaining)
  end
  return frame:select(matched)
end

-- Selects only numeric columns.
function DataFrame:select_numeric()
  return select_dtype(self, "numeric", "select_numeric", false)
end

-- Selects only string columns.
function DataFrame:select_strings()
  return select_dtype(self, "string", "select_strings", false)
end

-- Selects only boolean columns.
function DataFrame:select_booleans()
  return select_dtype(self, "boolean", "select_booleans", false)
end

-- Selects only date and datetime columns.
function DataFrame:select_temporal()
  return select_dtype(self, "temporal", "select_temporal", false)
end

-- Drops columns matching a category (numeric/string/boolean/temporal) or dtype.
function DataFrame:drop_by_dtype(kind)
  return select_dtype(self, kind, "drop_by_dtype", true)
end

local function dtype_kind(kind, label)
  if type(kind) ~= "string" or kind == "" then
    error(label .. " dtype must be a non-empty string", 2)
  end
  return kind
end

-- Returns column names matching a dtype category or exact dtype.
function DataFrame:columns_with_dtype(kind)
  dtype_kind(kind, "columns_with_dtype")
  local schema = self:schema()
  local matches = {}
  for _, name in ipairs(self:columns()) do
    if dtype_matches(schema[name], kind) then
      matches[#matches + 1] = name
    end
  end
  return matches
end

-- Returns the number of columns matching a dtype category or exact dtype.
function DataFrame:count_columns_with_dtype(kind)
  return #self:columns_with_dtype(kind)
end

-- Reports whether any column matches a dtype category or exact dtype.
function DataFrame:has_dtype(kind)
  return self:count_columns_with_dtype(kind) > 0
end

-- Keeps only columns matching a dtype category or exact dtype.
function DataFrame:select_columns_with_dtype(kind)
  return select_dtype(self, dtype_kind(kind, "select_columns_with_dtype"),
    "select_columns_with_dtype", false)
end

-- Returns a table mapping each dtype to its column count.
function DataFrame:dtype_counts()
  local counts = {}
  local schema = self:schema()
  for _, name in ipairs(self:columns()) do
    local dtype = schema[name]
    counts[dtype] = (counts[dtype] or 0) + 1
  end
  return counts
end

-- Distinct full rows with no argument, or distinct non-null values in a column.
function DataFrame:n_unique(column)
  if column == nil then
    local unique = self:unique()
    local rows = unique:shape()
    unique:close()
    return rows
  end
  if type(column) ~= "string" or column == "" then
    error("n_unique column must be a non-empty string", 2)
  end
  local selected = subset_columns(self, column, "n_unique")
  return query_value(self, "SELECT COUNT(DISTINCT " ..
    quote_identifier(selected[1]) .. ") AS value FROM df")
end

-- Reports whether a column contains any null.
function DataFrame:has_nulls(column)
  column = column_name_argument(column, "has_nulls")
  local selected = subset_columns(self, column, "has_nulls")[1]
  local count = query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    quote_identifier(selected) .. " IS NULL")
  return count > 0
end

-- Reports whether a column has at most one distinct non-null value.
function DataFrame:is_constant(column)
  column = column_name_argument(column, "is_constant")
  return self:n_unique(column) <= 1
end

-- Returns the fraction of null values in a column; empty frames return 0.
function DataFrame:null_fraction(column)
  column = column_name_argument(column, "null_fraction")
  local selected = subset_columns(self, column, "null_fraction")[1]
  local rows = select(1, self:shape())
  if rows == 0 then
    return 0
  end
  local count = query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    quote_identifier(selected) .. " IS NULL")
  return count / rows
end

-- Returns the fraction of non-null values in a column; empty frames return 0.
function DataFrame:non_null_fraction(column)
  column = column_name_argument(column, "non_null_fraction")
  local selected = subset_columns(self, column, "non_null_fraction")[1]
  local rows = select(1, self:shape())
  if rows == 0 then
    return 0
  end
  local count = query_value(self, "SELECT COUNT(*) AS value FROM df WHERE " ..
    quote_identifier(selected) .. " IS NOT NULL")
  return count / rows
end

-- Returns rows minus distinct full rows.
function DataFrame:duplicate_row_count()
  local rows = select(1, self:shape())
  local unique = self:unique()
  local unique_rows = select(1, unique:shape())
  unique:close()
  return rows - unique_rows
end

-- Reports whether a column has blank strings.
function DataFrame:has_blank(column)
  return self:count_blank(column) > 0
end

-- Reports whether a column has exactly empty strings.
function DataFrame:has_empty_string(column)
  return self:count_empty_string(column) > 0
end

-- Reports whether a column has non-empty strings.
function DataFrame:has_not_empty_string(column)
  return self:count_not_empty_string(column) > 0
end

-- Reports whether a column has non-empty whitespace-only strings.
function DataFrame:has_whitespace(column)
  return self:count_whitespace(column) > 0
end

-- Reports whether the frame has duplicate full rows.
function DataFrame:has_duplicates()
  return self:duplicate_row_count() > 0
end

-- Reports whether any column has at most one distinct non-null value.
function DataFrame:has_constant_columns()
  for _, name in ipairs(self:columns()) do
    if self:n_unique(name) <= 1 then
      return true
    end
  end
  return false
end

-- Reports whether a numeric column has positive values.
function DataFrame:has_positive(column)
  return self:count_positive(column) > 0
end

-- Reports whether a numeric column has negative values.
function DataFrame:has_negative(column)
  return self:count_negative(column) > 0
end

-- Reports whether a numeric column has zero values.
function DataFrame:has_zero(column)
  return self:count_zero(column) > 0
end

-- Reports whether an integer column has even values.
function DataFrame:has_even(column)
  return self:count_even(column) > 0
end

-- Reports whether an integer column has odd values.
function DataFrame:has_odd(column)
  return self:count_odd(column) > 0
end

-- Reports whether a string column has integer-shaped values.
function DataFrame:has_integer_string(column)
  return self:count_integer_string(column) > 0
end

-- Reports whether a string column has decimal-shaped values.
function DataFrame:has_decimal_string(column)
  return self:count_decimal_string(column) > 0
end

-- Reports whether a string column has hexadecimal values.
function DataFrame:has_hex_string(column)
  return self:count_hex_string(column) > 0
end

-- Reports whether a string column has UUID-shaped values.
function DataFrame:has_uuid(column)
  return self:count_uuid(column) > 0
end

-- Reports whether a string column has email-shaped values.
function DataFrame:has_email(column)
  return self:count_email(column) > 0
end

-- Reports whether a string column has IPv4-shaped values.
function DataFrame:has_ipv4(column)
  return self:count_ipv4(column) > 0
end

-- Reports whether a string column has URL-shaped values.
function DataFrame:has_url(column)
  return self:count_url(column) > 0
end

-- Reports whether a string column has YYYY-MM-DD shaped values.
function DataFrame:has_date_string(column)
  return self:count_date_string(column) > 0
end

-- Reports whether a string column has HH:MM or HH:MM:SS shaped values.
function DataFrame:has_time_string(column)
  return self:count_time_string(column) > 0
end

-- Reports whether a string column has date-and-time shaped values.
function DataFrame:has_datetime_string(column)
  return self:count_datetime_string(column) > 0
end

local function drop_columns_where(frame, predicate, label)
  local kept = {}
  for _, name in ipairs(frame:columns()) do
    if not predicate(name) then
      kept[#kept + 1] = name
    end
  end
  if #kept == 0 then
    error(label .. " would drop every column", 2)
  end
  return frame:select(kept)
end

-- Drops columns with at most one distinct non-null value.
function DataFrame:drop_constant_columns()
  return drop_columns_where(self, function(name)
    return self:n_unique(name) <= 1
  end, "drop_constant_columns")
end

-- Drops columns whose values are all null.
function DataFrame:drop_all_null_columns()
  if select(1, self:shape()) == 0 then
    return self:select(self:columns())
  end
  return drop_columns_where(self, function(name)
    return self:count(name) == 0
  end, "drop_all_null_columns")
end

-- Drops columns containing at least one null.
function DataFrame:drop_columns_with_nulls()
  return drop_columns_where(self, function(name)
    return self:has_nulls(name)
  end, "drop_columns_with_nulls")
end

-- Drops columns whose names start with a non-empty prefix.
function DataFrame:drop_columns_by_prefix(prefix)
  if type(prefix) ~= "string" or prefix == "" then
    error("drop_columns_by_prefix prefix must be a non-empty string", 2)
  end
  return drop_columns_where(self, function(name)
    return name:sub(1, #prefix) == prefix
  end, "drop_columns_by_prefix")
end

local function columns_with_prefix(self, prefix, label)
  if type(prefix) ~= "string" or prefix == "" then
    error(label .. " prefix must be a non-empty string", 2)
  end
  local matches = {}
  for _, name in ipairs(self:columns()) do
    if name:sub(1, #prefix) == prefix then
      matches[#matches + 1] = name
    end
  end
  return matches
end

local function columns_with_suffix(self, suffix, label)
  if type(suffix) ~= "string" or suffix == "" then
    error(label .. " suffix must be a non-empty string", 2)
  end
  local matches = {}
  for _, name in ipairs(self:columns()) do
    if #name >= #suffix and name:sub(-#suffix) == suffix then
      matches[#matches + 1] = name
    end
  end
  return matches
end

-- Returns column names with a given prefix.
function DataFrame:columns_with_prefix(prefix)
  return columns_with_prefix(self, prefix, "columns_with_prefix")
end

-- Returns column names with a given suffix.
function DataFrame:columns_with_suffix(suffix)
  return columns_with_suffix(self, suffix, "columns_with_suffix")
end

-- Drops columns whose names end with a suffix.
function DataFrame:drop_columns_by_suffix(suffix)
  if type(suffix) ~= "string" or suffix == "" then
    error("drop_columns_by_suffix suffix must be a non-empty string", 2)
  end
  return drop_columns_where(self, function(name)
    return #name >= #suffix and name:sub(-#suffix) == suffix
  end, "drop_columns_by_suffix")
end

-- Keeps columns whose names start with a prefix.
function DataFrame:keep_columns_by_prefix(prefix)
  return self:keep_columns(columns_with_prefix(self, prefix,
    "keep_columns_by_prefix"))
end

-- Keeps columns whose names end with a suffix.
function DataFrame:keep_columns_by_suffix(suffix)
  return self:keep_columns(columns_with_suffix(self, suffix,
    "keep_columns_by_suffix"))
end

local function columns_with_substring(self, text, label)
  if type(text) ~= "string" or text == "" then
    error(label .. " text must be a non-empty string", 2)
  end
  local matches = {}
  for _, name in ipairs(self:columns()) do
    if name:find(text, 1, true) ~= nil then
      matches[#matches + 1] = name
    end
  end
  return matches
end

-- Returns column names containing a literal substring.
function DataFrame:columns_with_substring(text)
  return columns_with_substring(self, text, "columns_with_substring")
end

-- Drops columns whose names contain a literal substring.
function DataFrame:drop_columns_by_substring(text)
  if type(text) ~= "string" or text == "" then
    error("drop_columns_by_substring text must be a non-empty string", 2)
  end
  return drop_columns_where(self, function(name)
    return name:find(text, 1, true) ~= nil
  end, "drop_columns_by_substring")
end

-- Keeps columns whose names contain a literal substring.
function DataFrame:keep_columns_by_substring(text)
  return self:keep_columns(columns_with_substring(self, text,
    "keep_columns_by_substring"))
end

local function columns_with_regex(self, pattern, label)
  if type(pattern) ~= "string" or pattern == "" then
    error(label .. " pattern must be a non-empty string", 2)
  end
  local matches = {}
  for _, name in ipairs(self:columns()) do
    local ok, found = pcall(string.find, name, pattern)
    if not ok then
      error(label .. " pattern is invalid: " .. tostring(found), 2)
    end
    if found ~= nil then
      matches[#matches + 1] = name
    end
  end
  return matches
end

-- Returns column names matching a Lua pattern.
function DataFrame:columns_with_regex(pattern)
  return columns_with_regex(self, pattern, "columns_with_regex")
end

-- Keeps columns whose names match a Lua pattern.
function DataFrame:keep_columns_by_regex(pattern)
  return self:keep_columns(columns_with_regex(self, pattern,
    "keep_columns_by_regex"))
end

local function name_affix(affix, label)
  if type(affix) ~= "string" or affix == "" then
    error(label .. " affix must be a non-empty string", 2)
  end
  return affix
end

local function name_pattern(pattern, label)
  if type(pattern) ~= "string" or pattern == "" then
    error(label .. " pattern must be a non-empty string", 2)
  end
  local ok = pcall(string.match, "", pattern)
  if not ok then
    error(label .. " pattern is invalid", 2)
  end
  return pattern
end

local function select_columns_where(frame, predicate, label)
  local kept = {}
  for _, name in ipairs(frame:columns()) do
    if predicate(name) then
      kept[#kept + 1] = name
    end
  end
  if #kept == 0 then
    error(label .. " matched no columns", 2)
  end
  return frame:select(kept)
end

-- Selects columns whose names start with a non-empty prefix.
function DataFrame:select_columns_by_prefix(prefix)
  prefix = name_affix(prefix, "select_columns_by_prefix")
  return select_columns_where(self, function(name)
    return name:sub(1, #prefix) == prefix
  end, "select_columns_by_prefix")
end

-- Selects columns whose names end with a non-empty suffix.
function DataFrame:select_columns_by_suffix(suffix)
  suffix = name_affix(suffix, "select_columns_by_suffix")
  return select_columns_where(self, function(name)
    return #name >= #suffix and name:sub(-#suffix) == suffix
  end, "select_columns_by_suffix")
end

-- Selects columns whose names match a Lua pattern.
function DataFrame:select_columns_by_pattern(pattern)
  pattern = name_pattern(pattern, "select_columns_by_pattern")
  return select_columns_where(self, function(name)
    return name:match(pattern) ~= nil
  end, "select_columns_by_pattern")
end

-- Drops columns whose names end with a non-empty suffix.
function DataFrame:drop_columns_by_suffix(suffix)
  suffix = name_affix(suffix, "drop_columns_by_suffix")
  return drop_columns_where(self, function(name)
    return #name >= #suffix and name:sub(-#suffix) == suffix
  end, "drop_columns_by_suffix")
end

-- Drops columns whose names match a Lua pattern.
function DataFrame:drop_columns_by_pattern(pattern)
  pattern = name_pattern(pattern, "drop_columns_by_pattern")
  return drop_columns_where(self, function(name)
    return name:match(pattern) ~= nil
  end, "drop_columns_by_pattern")
end

local function column_values(frame, name)
  local selected = frame:select({ name })
  local rows = selected:to_table()
  selected:close()
  local values = {}
  for index = 1, #rows do
    values[index] = rows[index][name]
  end
  return values
end

local function column_values_equal(frame, left, right)
  if frame:column_dtype(left) ~= frame:column_dtype(right) then
    return false
  end
  local left_values = column_values(frame, left)
  local right_values = column_values(frame, right)
  if #left_values ~= #right_values then
    return false
  end
  for index = 1, #left_values do
    local a = left_values[index]
    local b = right_values[index]
    if a ~= b and not (type(a) == "number" and a ~= a and type(b) == "number"
        and b ~= b) then
      return false
    end
  end
  return true
end

-- Drops later columns whose values duplicate an earlier column.
function DataFrame:drop_duplicate_columns()
  local kept = {}
  for _, name in ipairs(self:columns()) do
    local duplicate = false
    for _, earlier in ipairs(kept) do
      if column_values_equal(self, earlier, name) then
        duplicate = true
        break
      end
    end
    if not duplicate then
      kept[#kept + 1] = name
    end
  end
  return self:select(kept)
end

-- First value in frame order for one column.
function DataFrame:first(column)
  return aggregate_value(self, column, "FIRST", "first")
end

-- Last value in frame order for one column.
function DataFrame:last(column)
  return aggregate_value(self, column, "LAST", "last")
end

-- Returns all values of one column as an array.
function DataFrame:column_values(column)
  local source = column_name_argument(column, "column_values")
  if self:schema()[source] == nil then
    error("column_values column '" .. source ..
      "' is not a column in the DataFrame", 2)
  end
  local selected = self:select({ source })
  local rows = selected:to_table()
  selected:close()
  local values = {}
  for index = 1, #rows do
    values[index] = rows[index][source]
  end
  return values
end

-- Returns distinct values in first-occurrence order.
function DataFrame:distinct_values(column)
  local source = column_name_argument(column, "distinct_values")
  if self:schema()[source] == nil then
    error("distinct_values column '" .. source ..
      "' is not a column in the DataFrame", 2)
  end
  local unique = self:unique({ source }, { maintain_order = true })
  local values = unique:column_values(source)
  unique:close()
  return values
end

-- Returns the first non-null value of a column.
function DataFrame:first_non_null(column)
  local values = self:column_values(column)
  for index = 1, #values do
    if values[index] ~= json.null then
      return values[index]
    end
  end
  return json.null
end

-- Returns the last non-null value of a column.
function DataFrame:last_non_null(column)
  local values = self:column_values(column)
  for index = #values, 1, -1 do
    if values[index] ~= json.null then
      return values[index]
    end
  end
  return json.null
end

-- Returns one value at a 1-based or negative position.
function DataFrame:value_at(column, index)
  local values = self:column_values(column)
  if type(index) ~= "number" or index == 0 or index % 1 ~= 0 then
    error("value_at index must be a non-zero integer", 2)
  end
  local resolved = index > 0 and index or #values + index + 1
  if resolved < 1 or resolved > #values then
    error("value_at index is out of range", 2)
  end
  return values[resolved]
end

-- Pearson correlation between two numeric columns.
function DataFrame:corr(left, right)
  if type(left) ~= "string" or left == "" then
    error("corr left column must be a non-empty string", 2)
  end
  if type(right) ~= "string" or right == "" then
    error("corr right column must be a non-empty string", 2)
  end
  local left_name = subset_columns(self, left, "corr")[1]
  local right_name = subset_columns(self, right, "corr")[1]
  local schema = self:schema()
  local function numeric(name)
    local dtype = schema[name]
    return type(dtype) == "string" and dtype:match("^[iuf]%d+$") ~= nil
  end
  if not numeric(left_name) then
    error("corr left column must be numeric", 2)
  end
  if not numeric(right_name) then
    error("corr right column must be numeric", 2)
  end
  return query_value(self, "SELECT CORR(" .. quote_identifier(left_name) ..
    ", " .. quote_identifier(right_name) .. ") AS value FROM df")
end

function DataFrame:write_csv(path, options)
  if options == nil then
    return write_frame(self, path, "pl_dataframe_write_csv")
  end
  if type(path) ~= "string" or path == "" then
    error("write_csv path must be a string", 2)
  end
  local delimiter, header, null_value, line_terminator, quote_style,
    float_precision, include_bom, decimal_comma = write_csv_options(options)
  local err = ffi.new("char *[1]")
  local status
  if include_bom or decimal_comma then
    status = lib.pl_dataframe_write_csv_complete(self:_require_open(), path,
      delimiter, header and 1 or 0, null_value, line_terminator,
      quote_style or "necessary", float_precision or -1,
      include_bom and 1 or 0, decimal_comma and 1 or 0, err)
  elseif float_precision ~= nil then
    status = lib.pl_dataframe_write_csv_precise(self:_require_open(), path,
      delimiter, header and 1 or 0, null_value, line_terminator,
      quote_style or "necessary", float_precision, err)
  elseif quote_style ~= nil then
    status = lib.pl_dataframe_write_csv_configured(self:_require_open(), path,
      delimiter, header and 1 or 0, null_value, line_terminator, quote_style,
      err)
  else
    status = lib.pl_dataframe_write_csv_full(self:_require_open(), path,
      delimiter, header and 1 or 0, null_value, line_terminator, err)
  end
  if status ~= 0 then
    error(take_error(err), 2)
  end
  return self
end

-- CSV writer options are shared with write_csv; the result is returned as text.
function DataFrame:to_csv(options)
  local delimiter, header, null_value, line_terminator, quote_style,
    float_precision, include_bom, decimal_comma =
    write_csv_options(options == nil and {} or options)
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_to_csv(self:_require_open(), delimiter,
    header and 1 or 0, null_value, line_terminator,
    quote_style or "necessary", float_precision or -1,
    include_bom and 1 or 0, decimal_comma and 1 or 0, err)
  return string_result(pointer, err)
end

function DataFrame:write_parquet(path, options)
  if options == nil then
    return write_frame(self, path, "pl_dataframe_write_parquet")
  end
  if type(path) ~= "string" or path == "" then
    error("write_parquet path must be a string", 2)
  end
  local compression, statistics, row_group_size, data_page_size,
    compression_level, metadata, parallel = write_parquet_options(options)
  local err = ffi.new("char *[1]")
  local status
  if metadata ~= nil or not parallel then
    local keys
    local values
    local count = 0
    if metadata ~= nil then
      for _ in pairs(metadata) do
        count = count + 1
      end
      keys = ffi.new("const char *[?]", count)
      values = ffi.new("const char *[?]", count)
      local index = 0
      for key, value in pairs(metadata) do
        keys[index] = key
        values[index] = value
        index = index + 1
      end
    end
    status = lib.pl_dataframe_write_parquet_metadata(self:_require_open(),
      path, compression, statistics and 1 or 0, row_group_size, data_page_size,
      compression_level or -1, keys, values, count, parallel and 1 or 0, err)
  elseif compression_level ~= nil then
    status = lib.pl_dataframe_write_parquet_leveled(self:_require_open(),
      path, compression, statistics and 1 or 0, row_group_size, data_page_size,
      compression_level, err)
  else
    status = lib.pl_dataframe_write_parquet_options(self:_require_open(),
      path, compression, statistics and 1 or 0, row_group_size, data_page_size,
      err)
  end
  if status ~= 0 then
    error(take_error(err), 2)
  end
  return self
end

local JSON_WRITE_OPTION_KEYS = {
  format = true,
  pretty = true,
}

function DataFrame:write_json(path, options)
  if type(path) ~= "string" or path == "" then
    error("write_json path must be a string", 2)
  end
  local format = "array"
  local pretty = false
  if options ~= nil then
    if type(options) ~= "table" then
      error("write_json options must be a table", 2)
    end
    for key in pairs(options) do
      if not JSON_WRITE_OPTION_KEYS[key] then
        error("write_json options: unknown field '" .. tostring(key) .. "'", 2)
      end
    end
    format = json_format(options.format, "write_json")
    pretty = options.pretty
    if pretty == nil then
      pretty = false
    end
    if type(pretty) ~= "boolean" then
      error("write_json pretty must be a boolean", 2)
    end
  end
  if pretty and format == "lines" then
    error("write_json pretty supports only the array format", 2)
  end
  local err = ffi.new("char *[1]")
  local status
  if pretty then
    status = lib.pl_dataframe_write_json_pretty(self:_require_open(), path, 0,
      err)
  else
    status = lib.pl_dataframe_write_json(self:_require_open(), path,
      format == "lines" and 1 or 0, err)
  end
  if status ~= 0 then
    error(take_error(err), 2)
  end
  return self
end

function DataFrame:to_json(options)
  if options ~= nil then
    if type(options) ~= "table" then
      error("to_json options must be a table", 2)
    end
    for key in pairs(options) do
      if not JSON_WRITE_OPTION_KEYS[key] then
        error("to_json options: unknown field '" .. tostring(key) .. "'", 2)
      end
    end
    local format = json_format(options.format, "to_json")
    local pretty = options.pretty
    if pretty == nil then
      pretty = false
    end
    if type(pretty) ~= "boolean" then
      error("to_json pretty must be a boolean", 2)
    end
    if pretty and format == "lines" then
      error("to_json pretty supports only the array format", 2)
    end
    local err = ffi.new("char *[1]")
    local pointer
    if pretty then
      pointer = lib.pl_dataframe_to_json_pretty(self:_require_open(), err)
    else
      pointer = lib.pl_dataframe_to_json_format(self:_require_open(),
        format == "lines" and 1 or 0, err)
    end
    return string_result(pointer, err)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_to_json(self:_require_open(), err)
  return string_result(pointer, err)
end

function DataFrame:column_names()
  return self:columns()
end

function DataFrame:is_empty()
  local rows = self:shape()
  return rows == 0
end

function DataFrame:iter_rows()
  local rows = self:to_table()
  local index = 0
  return function()
    index = index + 1
    return rows[index]
  end
end

function DataFrame:to_table()
  return json.decode(self:to_json())
end

local function as_list(value, label)
  if type(value) == "table" then
    return value
  end
  if type(value) == "string" and value ~= "" then
    return { value }
  end
  error(label .. " must be a column name or a list of names", 3)
end

local function key_list(value, label)
  local keys = as_list(value, label)
  if #keys == 0 then
    error(label .. " must not be empty", 3)
  end
  local seen = {}
  local result = {}
  for index, key in ipairs(keys) do
    if type(key) ~= "string" or key == "" then
      error(label .. " entries must be non-empty strings", 3)
    end
    if seen[key] then
      error("duplicate " .. label .. " '" .. key .. "'", 3)
    end
    seen[key] = true
    result[index] = key
  end
  return result
end

local function quote_identifier(name)
  if type(name) ~= "string" or name == "" then
    error("column names must be non-empty strings", 3)
  end
  return '"' .. name:gsub('"', '""') .. '"'
end

function DataFrame:select(...)
  local columns = { ... }
  if #columns == 1 and type(columns[1]) == "table" then
    columns = columns[1]
  end
  if #columns == 0 then
    error("select expects at least one column", 2)
  end
  local quoted = {}
  for index, name in ipairs(columns) do
    quoted[index] = quote_identifier(name)
  end
  return self:sql("SELECT " .. table.concat(quoted, ", ") .. " FROM df")
end

function DataFrame:filter(condition)
  if type(condition) ~= "string" or condition == "" then
    error("filter condition must be a non-empty SQL expression", 2)
  end
  return self:sql("SELECT * FROM df WHERE " .. condition)
end

function DataFrame:sort(columns, descending, options)
  columns = as_list(columns, "sort columns")
  local nulls_last
  if options ~= nil then
    if type(options) ~= "table" then
      error("sort options must be a table", 2)
    end
    for key in pairs(options) do
      if key ~= "nulls_last" then
        error("sort options: unknown field '" .. tostring(key) .. "'", 2)
      end
    end
    nulls_last = options.nulls_last
    if nulls_last ~= nil and type(nulls_last) ~= "boolean" and
        type(nulls_last) ~= "table" then
      error("sort nulls_last must be a boolean or a list of booleans", 2)
    end
    if type(nulls_last) == "table" then
      if #nulls_last ~= #columns then
        error("sort nulls_last list must match the column count", 2)
      end
      for index = 1, #columns do
        if type(nulls_last[index]) ~= "boolean" then
          error("sort nulls_last entries must be booleans", 2)
        end
      end
    end
  end
  local quoted = {}
  for index, name in ipairs(columns) do
    local direction = descending
    if type(descending) == "table" then
      direction = descending[index]
    end
    local suffix = ""
    if nulls_last ~= nil then
      local value = nulls_last
      if type(nulls_last) == "table" then
        value = nulls_last[index]
      end
      suffix = value and " NULLS LAST" or " NULLS FIRST"
    end
    quoted[index] = quote_identifier(name) .. (direction and " DESC" or " ASC") ..
      suffix
  end
  return self:sql("SELECT * FROM df ORDER BY " .. table.concat(quoted, ", "))
end

-- Reports whether the frame is already ordered by the requested keys. The
-- optional descending flag may be a boolean or a per-column boolean list.
function DataFrame:is_sorted(columns, descending, nulls_last)
  local keys = subset_columns(self, columns, "is_sorted")
  if keys == nil then
    error("is_sorted columns must be a column name or a list of names", 2)
  end
  local directions = ffi.new("int32_t[?]", #keys)
  if descending == nil then
    descending = false
  end
  if type(descending) == "boolean" then
    for index = 1, #keys do
      directions[index - 1] = descending and 1 or 0
    end
  elseif type(descending) == "table" then
    if #descending ~= #keys then
      error("is_sorted descending list must match the column count", 2)
    end
    for index = 1, #keys do
      local value = descending[index]
      if type(value) ~= "boolean" then
        error("is_sorted descending entries must be booleans", 2)
      end
      directions[index - 1] = value and 1 or 0
    end
  else
    error("is_sorted descending must be a boolean or a list of booleans", 2)
  end
  if nulls_last == nil then
    nulls_last = false
  end
  if type(nulls_last) ~= "boolean" then
    error("is_sorted nulls_last must be a boolean", 2)
  end
  local names = ffi.new("const char *[?]", #keys)
  for index, name in ipairs(keys) do
    names[index - 1] = name
  end
  local out = ffi.new("int32_t[1]")
  local err = ffi.new("char *[1]")
  local status = lib.pl_dataframe_is_sorted(self:_require_open(), names,
    #keys, directions, #keys, nulls_last and 1 or 0, out, err)
  if status ~= 0 then
    error(take_error(err), 2)
  end
  return out[0] ~= 0
end

local function rank_rows(self, k, columns, direction, label)
  if type(k) ~= "number" or k < 0 or k % 1 ~= 0 or k > MAX_SAFE_INTEGER then
    error(label .. " k must be a non-negative integer", 2)
  end
  local keys = subset_columns(self, columns, label)
  if keys == nil then
    error(label .. " columns must be a column name or a list of names", 2)
  end
  local order = {}
  for index, name in ipairs(keys) do
    order[index] = quote_identifier(name) .. " " .. direction .. " NULLS LAST"
  end
  return self:sql("SELECT * FROM df ORDER BY " .. table.concat(order, ", ") ..
    " LIMIT " .. string.format("%d", k))
end

-- Keeps the k largest rows ordered by the requested keys, with null keys last.
function DataFrame:top_k(k, columns)
  return rank_rows(self, k, columns, "DESC", "top_k")
end

-- Keeps the k smallest rows ordered by the requested keys, with null keys last.
function DataFrame:bottom_k(k, columns)
  return rank_rows(self, k, columns, "ASC", "bottom_k")
end

local function group_keys(frame, keys, label)
  keys = as_list(keys, label .. " keys")
  if #keys == 0 then
    error(label .. " keys must not be empty", 2)
  end
  local seen = {}
  for _, key in ipairs(keys) do
    if type(key) ~= "string" or key == "" then
      error(label .. " keys must be non-empty strings", 2)
    end
    if seen[key] then
      error(label .. " keys must not repeat", 2)
    end
    seen[key] = true
    if frame:schema()[key] == nil then
      error(label .. " key '" .. key .. "' is not a column in the DataFrame", 2)
    end
  end
  return keys, seen
end

local function group_output_name(keys, name, default, label)
  name = name == nil and default or name
  if type(name) ~= "string" or name == "" then
    error(label .. " name must be a non-empty string", 2)
  end
  for _, key in ipairs(keys) do
    if key == name then
      error(label .. " name '" .. name .. "' collides with a group key", 2)
    end
  end
  return name
end

-- Groups rows and appends a row count.
function DataFrame:group_count(keys, name)
  keys = group_keys(self, keys, "group_count")
  name = group_output_name(keys, name, "count", "group_count")
  return self:group_by(keys, { "COUNT(*) AS " .. quote_identifier(name) })
end

local function group_numeric(self, keys, column, function_name, default, label,
    name)
  keys = group_keys(self, keys, label)
  local source = numeric_column_name(self, column, label)
  name = group_output_name(keys, name, default, label)
  return self:group_by(keys, {
    function_name .. "(" .. quote_identifier(source) .. ") AS " ..
      quote_identifier(name),
  })
end

-- Groups numeric rows and appends a sum.
function DataFrame:group_sum(keys, column, name)
  return group_numeric(self, keys, column, "SUM", "sum", "group_sum", name)
end

-- Groups numeric rows and appends a mean.
function DataFrame:group_mean(keys, column, name)
  return group_numeric(self, keys, column, "AVG", "mean", "group_mean", name)
end

-- Groups numeric rows and appends a minimum.
function DataFrame:group_min(keys, column, name)
  return group_numeric(self, keys, column, "MIN", "min", "group_min", name)
end

-- Groups numeric rows and appends a maximum.
function DataFrame:group_max(keys, column, name)
  return group_numeric(self, keys, column, "MAX", "max", "group_max", name)
end

-- Groups numeric rows and appends a median.
function DataFrame:group_median(keys, column, name)
  return group_numeric(self, keys, column, "MEDIAN", "median", "group_median",
    name)
end

-- Groups numeric rows and appends a sample standard deviation.
function DataFrame:group_std(keys, column, name)
  return group_numeric(self, keys, column, "STDDEV", "std", "group_std", name)
end

-- Groups numeric rows and appends a sample variance.
function DataFrame:group_var(keys, column, name)
  return group_numeric(self, keys, column, "VARIANCE", "var", "group_var",
    name)
end

local function group_numeric_expression(self, keys, column, expression,
    default, label, name)
  keys = group_keys(self, keys, label)
  local source = numeric_column_name(self, column, label)
  name = group_output_name(keys, name, default, label)
  return self:group_by(keys, {
    expression(source) .. " AS " .. quote_identifier(name),
  })
end

-- Groups numeric rows and appends a continuous quantile.
function DataFrame:group_quantile(keys, column, probability, name)
  if type(probability) ~= "number" or probability ~= probability or
      probability == math.huge or probability == -math.huge or
      probability < 0 or probability > 1 then
    error("group_quantile probability must be a finite number between 0 and 1",
      2)
  end
  return group_numeric_expression(self, keys, column, function(source)
    return "QUANTILE_CONT(" .. quote_identifier(source) .. ", " ..
      string.format("%.17g", probability) .. ")"
  end, "quantile", "group_quantile", name)
end

-- Groups numeric rows and appends the first quartile.
function DataFrame:group_q1(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    return "QUANTILE_CONT(" .. quote_identifier(source) .. ", 0.25)"
  end, "q1", "group_q1", name)
end

-- Groups numeric rows and appends the third quartile.
function DataFrame:group_q3(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    return "QUANTILE_CONT(" .. quote_identifier(source) .. ", 0.75)"
  end, "q3", "group_q3", name)
end

-- Groups numeric rows and appends the interquartile range.
function DataFrame:group_iqr(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "(QUANTILE_CONT(" .. column .. ", 0.75) - QUANTILE_CONT(" ..
      column .. ", 0.25))"
  end, "iqr", "group_iqr", name)
end

-- Groups numeric rows and appends max minus min.
function DataFrame:group_range(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "(MAX(" .. column .. ") - MIN(" .. column .. "))"
  end, "range", "group_range", name)
end

-- Groups numeric rows and appends the sum of positive values.
function DataFrame:group_sum_positive(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "SUM(CASE WHEN " .. column .. " > 0 THEN " .. column ..
      " ELSE 0 END)"
  end, "sum_positive", "group_sum_positive", name)
end

-- Groups numeric rows and appends the sum of negative values.
function DataFrame:group_sum_negative(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "SUM(CASE WHEN " .. column .. " < 0 THEN " .. column ..
      " ELSE 0 END)"
  end, "sum_negative", "group_sum_negative", name)
end

-- Groups numeric rows and appends the sum of absolute values.
function DataFrame:group_sum_abs(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    return "SUM(ABS(" .. quote_identifier(source) .. "))"
  end, "sum_abs", "group_sum_abs", name)
end

local function group_sum_parity(self, keys, column, remainder, default, label,
    name)
  keys = group_keys(self, keys, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  name = group_output_name(keys, name, default, label)
  local quoted = quote_identifier(source)
  return self:group_by(keys, {
    "SUM(CASE WHEN " .. quoted .. " % 2 " .. remainder .. " THEN " ..
      quoted .. " ELSE 0 END) AS " .. quote_identifier(name),
  })
end

-- Groups integer rows and appends the sum of even values.
function DataFrame:group_sum_even(keys, column, name)
  return group_sum_parity(self, keys, column, "= 0", "sum_even",
    "group_sum_even", name)
end

-- Groups integer rows and appends the sum of odd values.
function DataFrame:group_sum_odd(keys, column, name)
  return group_sum_parity(self, keys, column, "<> 0", "sum_odd",
    "group_sum_odd", name)
end

-- Groups numeric rows and appends the mean of positive values.
function DataFrame:group_mean_positive(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "AVG(CASE WHEN " .. column .. " > 0 THEN " .. column .. " END)"
  end, "mean_positive", "group_mean_positive", name)
end

-- Groups numeric rows and appends the mean of negative values.
function DataFrame:group_mean_negative(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "AVG(CASE WHEN " .. column .. " < 0 THEN " .. column .. " END)"
  end, "mean_negative", "group_mean_negative", name)
end

-- Groups numeric rows and appends the mean of absolute values.
function DataFrame:group_mean_abs(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    return "AVG(ABS(" .. quote_identifier(source) .. "))"
  end, "mean_abs", "group_mean_abs", name)
end

local function group_mean_parity(self, keys, column, remainder, default, label,
    name)
  keys = group_keys(self, keys, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  name = group_output_name(keys, name, default, label)
  local quoted = quote_identifier(source)
  return self:group_by(keys, {
    "AVG(CASE WHEN " .. quoted .. " % 2 " .. remainder .. " THEN " ..
      quoted .. " END) AS " .. quote_identifier(name),
  })
end

-- Groups integer rows and appends the mean of even values.
function DataFrame:group_mean_even(keys, column, name)
  return group_mean_parity(self, keys, column, "= 0", "mean_even",
    "group_mean_even", name)
end

-- Groups integer rows and appends the mean of odd values.
function DataFrame:group_mean_odd(keys, column, name)
  return group_mean_parity(self, keys, column, "<> 0", "mean_odd",
    "group_mean_odd", name)
end

-- Groups numeric rows and appends the minimum positive value.
function DataFrame:group_min_positive(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "MIN(CASE WHEN " .. column .. " > 0 THEN " .. column .. " END)"
  end, "min_positive", "group_min_positive", name)
end

-- Groups numeric rows and appends the maximum positive value.
function DataFrame:group_max_positive(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "MAX(CASE WHEN " .. column .. " > 0 THEN " .. column .. " END)"
  end, "max_positive", "group_max_positive", name)
end

-- Groups numeric rows and appends the minimum negative value.
function DataFrame:group_min_negative(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "MIN(CASE WHEN " .. column .. " < 0 THEN " .. column .. " END)"
  end, "min_negative", "group_min_negative", name)
end

-- Groups numeric rows and appends the maximum negative value.
function DataFrame:group_max_negative(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "MAX(CASE WHEN " .. column .. " < 0 THEN " .. column .. " END)"
  end, "max_negative", "group_max_negative", name)
end

-- Groups numeric rows and appends the minimum absolute value.
function DataFrame:group_min_abs(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    return "MIN(ABS(" .. quote_identifier(source) .. "))"
  end, "min_abs", "group_min_abs", name)
end

-- Groups numeric rows and appends the median of positive values.
function DataFrame:group_median_positive(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "MEDIAN(CASE WHEN " .. column .. " > 0 THEN " .. column .. " END)"
  end, "median_positive", "group_median_positive", name)
end

-- Groups numeric rows and appends the median of negative values.
function DataFrame:group_median_negative(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "MEDIAN(CASE WHEN " .. column .. " < 0 THEN " .. column .. " END)"
  end, "median_negative", "group_median_negative", name)
end

-- Groups numeric rows and appends the median of absolute values.
function DataFrame:group_median_abs(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    return "MEDIAN(ABS(" .. quote_identifier(source) .. "))"
  end, "median_abs", "group_median_abs", name)
end

local function group_median_parity(self, keys, column, remainder, default,
    label, name)
  keys = group_keys(self, keys, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  name = group_output_name(keys, name, default, label)
  local quoted = quote_identifier(source)
  return self:group_by(keys, {
    "MEDIAN(CASE WHEN " .. quoted .. " % 2 " .. remainder .. " THEN " ..
      quoted .. " END) AS " .. quote_identifier(name),
  })
end

-- Groups integer rows and appends the median of even values.
function DataFrame:group_median_even(keys, column, name)
  return group_median_parity(self, keys, column, "= 0", "median_even",
    "group_median_even", name)
end

-- Groups integer rows and appends the median of odd values.
function DataFrame:group_median_odd(keys, column, name)
  return group_median_parity(self, keys, column, "<> 0", "median_odd",
    "group_median_odd", name)
end

-- Groups numeric rows and appends the positive sample standard deviation.
function DataFrame:group_std_positive(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "STDDEV(CASE WHEN " .. column .. " > 0 THEN " .. column .. " END)"
  end, "std_positive", "group_std_positive", name)
end

-- Groups numeric rows and appends the positive sample variance.
function DataFrame:group_var_positive(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "VARIANCE(CASE WHEN " .. column .. " > 0 THEN " .. column .. " END)"
  end, "var_positive", "group_var_positive", name)
end

-- Groups numeric rows and appends the negative sample standard deviation.
function DataFrame:group_std_negative(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "STDDEV(CASE WHEN " .. column .. " < 0 THEN " .. column .. " END)"
  end, "std_negative", "group_std_negative", name)
end

-- Groups numeric rows and appends the negative sample variance.
function DataFrame:group_var_negative(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "VARIANCE(CASE WHEN " .. column .. " < 0 THEN " .. column .. " END)"
  end, "var_negative", "group_var_negative", name)
end

-- Groups numeric rows and appends the absolute sample standard deviation.
function DataFrame:group_std_abs(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    return "STDDEV(ABS(" .. quote_identifier(source) .. "))"
  end, "std_abs", "group_std_abs", name)
end

-- Groups numeric rows and appends the count of positive values.
function DataFrame:group_count_positive(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "SUM(CASE WHEN " .. column .. " > 0 THEN 1 ELSE 0 END)"
  end, "count_positive", "group_count_positive", name)
end

-- Groups numeric rows and appends the count of negative values.
function DataFrame:group_count_negative(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "SUM(CASE WHEN " .. column .. " < 0 THEN 1 ELSE 0 END)"
  end, "count_negative", "group_count_negative", name)
end

-- Groups numeric rows and appends the count of zero values.
function DataFrame:group_count_zero(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "SUM(CASE WHEN " .. column .. " = 0 THEN 1 ELSE 0 END)"
  end, "count_zero", "group_count_zero", name)
end

local function group_count_parity(self, keys, column, remainder, default,
    label, name)
  keys = group_keys(self, keys, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  name = group_output_name(keys, name, default, label)
  local quoted = quote_identifier(source)
  return self:group_by(keys, {
    "SUM(CASE WHEN " .. quoted .. " % 2 " .. remainder ..
      " THEN 1 ELSE 0 END) AS " .. quote_identifier(name),
  })
end

-- Groups integer rows and appends the count of even values.
function DataFrame:group_count_even(keys, column, name)
  return group_count_parity(self, keys, column, "= 0", "count_even",
    "group_count_even", name)
end

-- Groups integer rows and appends the count of odd values.
function DataFrame:group_count_odd(keys, column, name)
  return group_count_parity(self, keys, column, "<> 0", "count_odd",
    "group_count_odd", name)
end

local function group_text(self, keys, column, expression, default, label, name)
  keys = group_keys(self, keys, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, label)[1]
  if self:schema()[source] ~= "str" then
    error(label .. " column must have str dtype", 2)
  end
  name = group_output_name(keys, name, default, label)
  return self:group_by(keys, {
    expression(source) .. " AS " .. quote_identifier(name),
  })
end

-- Groups rows and appends the count of null values in any column.
function DataFrame:group_count_null(keys, column, name)
  keys = group_keys(self, keys, "group_count_null")
  if type(column) ~= "string" or column == "" then
    error("group_count_null column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "group_count_null")[1]
  name = group_output_name(keys, name, "count_null", "group_count_null")
  return self:group_by(keys, {
    "SUM(CASE WHEN " .. quote_identifier(source) ..
      " IS NULL THEN 1 ELSE 0 END) AS " .. quote_identifier(name),
  })
end

-- Groups rows and appends the count of non-null values in any column.
function DataFrame:group_count_not_null(keys, column, name)
  keys = group_keys(self, keys, "group_count_not_null")
  if type(column) ~= "string" or column == "" then
    error("group_count_not_null column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "group_count_not_null")[1]
  name = group_output_name(keys, name, "count_not_null",
    "group_count_not_null")
  return self:group_by(keys, {
    "SUM(CASE WHEN " .. quote_identifier(source) ..
      " IS NOT NULL THEN 1 ELSE 0 END) AS " .. quote_identifier(name),
  })
end

-- Groups rows and marks groups with null values in any column.
function DataFrame:group_has_null(keys, column, name)
  keys = group_keys(self, keys, "group_has_null")
  if type(column) ~= "string" or column == "" then
    error("group_has_null column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "group_has_null")[1]
  name = group_output_name(keys, name, "has_null", "group_has_null")
  return self:group_by(keys, {
    "MAX(CASE WHEN " .. quote_identifier(source) ..
      " IS NULL THEN 1 ELSE 0 END) = 1 AS " .. quote_identifier(name),
  })
end

-- Groups rows and marks groups with non-null values in any column.
function DataFrame:group_has_not_null(keys, column, name)
  keys = group_keys(self, keys, "group_has_not_null")
  if type(column) ~= "string" or column == "" then
    error("group_has_not_null column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "group_has_not_null")[1]
  name = group_output_name(keys, name, "has_not_null", "group_has_not_null")
  return self:group_by(keys, {
    "MAX(CASE WHEN " .. quote_identifier(source) ..
      " IS NOT NULL THEN 1 ELSE 0 END) = 1 AS " .. quote_identifier(name),
  })
end

-- Groups text rows and appends the count of null or empty values.
function DataFrame:group_count_null_or_empty_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " IS NULL OR " .. quoted ..
      " = '' THEN 1 ELSE 0 END)"
  end, "count_null_or_empty_string", "group_count_null_or_empty_string",
    name)
end

-- Groups text rows and marks groups with null or empty values.
function DataFrame:group_has_null_or_empty_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " IS NULL OR " .. quoted ..
      " = '' THEN 1 ELSE 0 END) = 1"
  end, "has_null_or_empty_string", "group_has_null_or_empty_string", name)
end

-- Groups text rows and appends the count of non-null, non-empty values.
function DataFrame:group_count_not_null_or_empty_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " IS NOT NULL AND " .. quoted ..
      " <> '' THEN 1 ELSE 0 END)"
  end, "count_not_null_or_empty_string",
    "group_count_not_null_or_empty_string", name)
end

-- Groups text rows and marks groups with non-null, non-empty values.
function DataFrame:group_has_not_null_or_empty_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " IS NOT NULL AND " .. quoted ..
      " <> '' THEN 1 ELSE 0 END) = 1"
  end, "has_not_null_or_empty_string",
    "group_has_not_null_or_empty_string", name)
end

-- Groups text rows and appends the minimum string length.
function DataFrame:group_min_length(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MIN(LENGTH(" .. quote_identifier(source) .. "))"
  end, "min_length", "group_min_length", name)
end

-- Groups text rows and appends the maximum string length.
function DataFrame:group_max_length(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(LENGTH(" .. quote_identifier(source) .. "))"
  end, "max_length", "group_max_length", name)
end

-- Groups text rows and appends the sum of string lengths.
function DataFrame:group_sum_length(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(LENGTH(" .. quote_identifier(source) .. "))"
  end, "sum_length", "group_sum_length", name)
end

-- Groups text rows and appends the average string length.
function DataFrame:group_avg_length(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "AVG(LENGTH(" .. quote_identifier(source) .. "))"
  end, "avg_length", "group_avg_length", name)
end

-- Groups text rows and appends the number of distinct string lengths.
function DataFrame:group_count_distinct_length(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "COUNT(DISTINCT LENGTH(" .. quote_identifier(source) .. "))"
  end, "count_distinct_length", "group_count_distinct_length", name)
end

-- Groups text rows and appends the count with an exact string length.
function DataFrame:group_count_length_eq(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_count_length_eq length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") = " .. value .. " THEN 1 ELSE 0 END)"
  end, "count_length_eq", "group_count_length_eq", name)
end

-- Groups text rows and appends the count strictly longer than a length.
function DataFrame:group_count_length_gt(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_count_length_gt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") > " .. value .. " THEN 1 ELSE 0 END)"
  end, "count_length_gt", "group_count_length_gt", name)
end

-- Groups text rows and appends the count strictly shorter than a length.
function DataFrame:group_count_length_lt(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_count_length_lt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") < " .. value .. " THEN 1 ELSE 0 END)"
  end, "count_length_lt", "group_count_length_lt", name)
end

-- Groups text rows and appends the count at least as long as a length.
function DataFrame:group_count_length_gte(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_count_length_gte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") >= " .. value .. " THEN 1 ELSE 0 END)"
  end, "count_length_gte", "group_count_length_gte", name)
end

-- Groups text rows and appends the count at most as long as a length.
function DataFrame:group_count_length_lte(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_count_length_lte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") <= " .. value .. " THEN 1 ELSE 0 END)"
  end, "count_length_lte", "group_count_length_lte", name)
end

-- Groups text rows and appends the count outside the inclusive length bounds.
function DataFrame:group_count_length_not_between(keys, column, min_length,
    max_length, name)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("group_count_length_not_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  if min_length > max_length then
    error("group_count_length_not_between minimum must not exceed maximum", 2)
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") NOT BETWEEN " .. low .. " AND " .. high .. " THEN 1 ELSE 0 END)"
  end, "count_length_not_between", "group_count_length_not_between", name)
end

-- Groups text rows and appends the count within the inclusive length bounds.
function DataFrame:group_count_length_between(keys, column, min_length,
    max_length, name)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("group_count_length_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  if min_length > max_length then
    error("group_count_length_between minimum must not exceed maximum", 2)
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") BETWEEN " .. low .. " AND " .. high .. " THEN 1 ELSE 0 END)"
  end, "count_length_between", "group_count_length_between", name)
end

-- Groups text rows and marks groups with a string of the exact length.
function DataFrame:group_has_length_eq(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_has_length_eq length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") = " .. value .. " THEN 1 ELSE 0 END) = 1"
  end, "has_length_eq", "group_has_length_eq", name)
end

-- Groups text rows and marks groups with a string at least as long as a
-- length.
function DataFrame:group_has_length_gte(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_has_length_gte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") >= " .. value .. " THEN 1 ELSE 0 END) = 1"
  end, "has_length_gte", "group_has_length_gte", name)
end

-- Groups text rows and marks groups with a string at most as long as a
-- length.
function DataFrame:group_has_length_lte(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_has_length_lte length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") <= " .. value .. " THEN 1 ELSE 0 END) = 1"
  end, "has_length_lte", "group_has_length_lte", name)
end

-- Groups text rows and marks groups with a string strictly longer than a
-- length.
function DataFrame:group_has_length_gt(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_has_length_gt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") > " .. value .. " THEN 1 ELSE 0 END) = 1"
  end, "has_length_gt", "group_has_length_gt", name)
end

-- Groups text rows and marks groups with a string strictly shorter than a
-- length.
function DataFrame:group_has_length_lt(keys, column, length, name)
  if type(length) ~= "number" or length % 1 ~= 0 or length < 0 or
      length > MAX_SAFE_INTEGER then
    error("group_has_length_lt length must be a non-negative integer", 2)
  end
  local value = tostring(length)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") < " .. value .. " THEN 1 ELSE 0 END) = 1"
  end, "has_length_lt", "group_has_length_lt", name)
end

-- Groups text rows and marks groups with a string outside the inclusive length
-- bounds.
function DataFrame:group_has_length_not_between(keys, column, min_length,
    max_length, name)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("group_has_length_not_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  if min_length > max_length then
    error("group_has_length_not_between minimum must not exceed maximum", 2)
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") NOT BETWEEN " .. low .. " AND " .. high .. " THEN 1 ELSE 0 END) = 1"
  end, "has_length_not_between", "group_has_length_not_between", name)
end

-- Groups text rows and marks groups with a string within the inclusive length
-- bounds.
function DataFrame:group_has_length_between(keys, column, min_length,
    max_length, name)
  for label, value in pairs({ min_length = min_length,
      max_length = max_length }) do
    if type(value) ~= "number" or value % 1 ~= 0 or value < 0 or
        value > MAX_SAFE_INTEGER then
      error("group_has_length_between " .. label ..
        " must be a non-negative integer", 2)
    end
  end
  if min_length > max_length then
    error("group_has_length_between minimum must not exceed maximum", 2)
  end
  local low = tostring(min_length)
  local high = tostring(max_length)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN LENGTH(" .. quote_identifier(source) ..
      ") BETWEEN " .. low .. " AND " .. high .. " THEN 1 ELSE 0 END) = 1"
  end, "has_length_between", "group_has_length_between", name)
end

-- Groups text rows and appends the minimum value.
function DataFrame:group_min_text(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MIN(" .. quote_identifier(source) .. ")"
  end, "min_text", "group_min_text", name)
end

-- Groups text rows and appends the maximum value.
function DataFrame:group_max_text(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(" .. quote_identifier(source) .. ")"
  end, "max_text", "group_max_text", name)
end

local function text_separator(separator, label)
  if type(separator) ~= "string" or separator:find("\0", 1, true) then
    error(label .. " separator must be a string without NUL", 2)
  end
  return sql_scalar_literal(separator, label .. " separator")
end

-- Groups text rows and concatenates values.
function DataFrame:group_concat(keys, column, separator, name)
  local literal = text_separator(separator, "group_concat")
  return group_text(self, keys, column, function(source)
    return "STRING_AGG(" .. quote_identifier(source) .. ", " .. literal .. ")"
  end, "concat", "group_concat", name)
end

-- Groups text rows and concatenates distinct values.
function DataFrame:group_concat_distinct(keys, column, separator, name)
  local literal = text_separator(separator, "group_concat_distinct")
  return group_text(self, keys, column, function(source)
    return "STRING_AGG(DISTINCT " .. quote_identifier(source) .. ", " ..
      literal .. ")"
  end, "concat_distinct", "group_concat_distinct", name)
end

-- Groups text rows and counts blank values.
function DataFrame:group_count_blank(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN TRIM(" .. quote_identifier(source) ..
      ") = '' THEN 1 ELSE 0 END)"
  end, "count_blank", "group_count_blank", name)
end

-- Groups text rows and appends the count of non-blank values.
function DataFrame:group_count_not_blank(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN TRIM(" .. quote_identifier(source) ..
      ") <> '' THEN 1 ELSE 0 END)"
  end, "count_not_blank", "group_count_not_blank", name)
end

local function group_count_literal(self, keys, column, value, build, default,
    label, name)
  if type(value) ~= "string" or value == "" then
    error(label .. " value must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(value, label .. " value")
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN " .. build(quote_identifier(source), literal) ..
      " THEN 1 ELSE 0 END)"
  end, default, label, name)
end

-- Groups text rows and appends the count containing a literal.
function DataFrame:group_count_contains(keys, column, needle, name)
  return group_count_literal(self, keys, column, needle, function(quoted,
      literal)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
  end, "count_contains", "group_count_contains", name)
end

-- Groups text rows and appends the count not containing a literal.
function DataFrame:group_count_not_contains(keys, column, needle, name)
  return group_count_literal(self, keys, column, needle, function(quoted,
      literal)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") = 0"
  end, "count_not_contains", "group_count_not_contains", name)
end

-- Groups text rows and appends the count not containing a literal ignoring case.
function DataFrame:group_count_not_contains_ignore_case(keys, column, needle,
    name)
  return group_count_literal(self, keys, column, needle, function(quoted,
      literal)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) = 0"
  end, "count_not_contains_ignore_case",
    "group_count_not_contains_ignore_case", name)
end

-- Groups text rows and appends the count containing a literal ignoring case.
function DataFrame:group_count_contains_ignore_case(keys, column, needle, name)
  return group_count_literal(self, keys, column, needle, function(quoted,
      literal)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
  end, "count_contains_ignore_case", "group_count_contains_ignore_case",
    name)
end

-- Groups text rows and appends the count starting with a prefix ignoring case.
function DataFrame:group_count_starts_with_ignore_case(keys, column, prefix,
    name)
  return group_count_literal(self, keys, column, prefix, function(quoted,
      literal)
    return "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "count_starts_with_ignore_case", "group_count_starts_with_ignore_case",
    name)
end

-- Groups text rows and appends the count ending with a suffix ignoring case.
function DataFrame:group_count_ends_with_ignore_case(keys, column, suffix,
    name)
  return group_count_literal(self, keys, column, suffix, function(quoted,
      literal)
    return "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "count_ends_with_ignore_case", "group_count_ends_with_ignore_case",
    name)
end

-- Groups text rows and appends the count not starting with a prefix.
function DataFrame:group_count_not_starts_with(keys, column, prefix, name)
  return group_count_literal(self, keys, column, prefix, function(quoted,
      literal)
    return "NOT STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "count_not_starts_with", "group_count_not_starts_with", name)
end

-- Groups text rows and appends the count not ending with a suffix.
function DataFrame:group_count_not_ends_with(keys, column, suffix, name)
  return group_count_literal(self, keys, column, suffix, function(quoted,
      literal)
    return "NOT ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "count_not_ends_with", "group_count_not_ends_with", name)
end

-- Groups text rows and appends the count not starting with a prefix ignoring
-- ASCII case.
function DataFrame:group_count_not_starts_with_ignore_case(keys, column,
    prefix, name)
  return group_count_literal(self, keys, column, prefix, function(quoted,
      literal)
    return "NOT STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal ..
      "))"
  end, "count_not_starts_with_ignore_case",
    "group_count_not_starts_with_ignore_case", name)
end

-- Groups text rows and appends the count not ending with a suffix ignoring
-- ASCII case.
function DataFrame:group_count_not_ends_with_ignore_case(keys, column,
    suffix, name)
  return group_count_literal(self, keys, column, suffix, function(quoted,
      literal)
    return "NOT ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "count_not_ends_with_ignore_case",
    "group_count_not_ends_with_ignore_case", name)
end

-- Groups text rows and appends the count containing any listed literal.
function DataFrame:group_count_contains_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_count_contains_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_contains_any value") .. ") > 0"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_contains_any", "group_count_contains_any", name)
end

-- Groups text rows and appends the count containing every listed literal.
function DataFrame:group_count_contains_all(keys, column, values, name)
  local list = nonempty_string_list(values, "group_count_contains_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_contains_all value") .. ") > 0"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_contains_all", "group_count_contains_all", name)
end

-- Groups text rows and appends the count containing none of the listed
-- literals.
function DataFrame:group_count_not_contains_any(keys, column, values, name)
  local list = nonempty_string_list(values,
    "group_count_not_contains_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(" .. quoted .. ", " ..
        sql_scalar_literal(value,
          "group_count_not_contains_any value") .. ") > 0"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_contains_any", "group_count_not_contains_any", name)
end

-- Groups text rows and appends the count missing at least one listed literal.
function DataFrame:group_count_not_contains_all(keys, column, values, name)
  local list = nonempty_string_list(values,
    "group_count_not_contains_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(" .. quoted .. ", " ..
        sql_scalar_literal(value,
          "group_count_not_contains_all value") .. ") > 0"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_contains_all", "group_count_not_contains_all", name)
end

-- Groups text rows and appends the count containing any literal ignoring case.
function DataFrame:group_count_contains_any_ignore_case(keys, column, values,
    name)
  local list = nonempty_string_list(values,
    "group_count_contains_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_contains_any_ignore_case value") .. ")) > 0"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_contains_any_ignore_case",
    "group_count_contains_any_ignore_case", name)
end

-- Groups text rows and appends the count containing every literal ignoring
-- ASCII case.
function DataFrame:group_count_contains_all_ignore_case(keys, column, values,
    name)
  local list = nonempty_string_list(values,
    "group_count_contains_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_contains_all_ignore_case value") .. ")) > 0"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_contains_all_ignore_case",
    "group_count_contains_all_ignore_case", name)
end

-- Groups text rows and appends the count containing no listed literal
-- ignoring ASCII case.
function DataFrame:group_count_not_contains_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_not_contains_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_not_contains_any_ignore_case value") .. ")) > 0"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_contains_any_ignore_case",
    "group_count_not_contains_any_ignore_case", name)
end

-- Groups text rows and appends the count missing at least one literal
-- ignoring ASCII case.
function DataFrame:group_count_not_contains_all_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_not_contains_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_not_contains_all_ignore_case value") .. ")) > 0"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_contains_all_ignore_case",
    "group_count_not_contains_all_ignore_case", name)
end

-- Groups text rows and marks groups with rows missing at least one literal
-- ignoring ASCII case.
function DataFrame:group_has_not_contains_all_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_has_not_contains_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_not_contains_all_ignore_case value") .. ")) > 0"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_contains_all_ignore_case",
    "group_has_not_contains_all_ignore_case", name)
end

-- Groups text rows and appends the count missing at least one listed prefix.
function DataFrame:group_count_not_starts_with_all(keys, column, values, name)
  local list = nonempty_string_list(values,
    "group_count_not_starts_with_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value,
          "group_count_not_starts_with_all value") .. ")"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_starts_with_all", "group_count_not_starts_with_all", name)
end

-- Groups text rows and appends the count missing at least one listed prefix,
-- ignoring ASCII case.
function DataFrame:group_count_not_starts_with_all_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_not_starts_with_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_not_starts_with_all_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_starts_with_all_ignore_case",
    "group_count_not_starts_with_all_ignore_case", name)
end

-- Groups text rows and appends the count starting with every listed prefix,
-- ignoring ASCII case.
function DataFrame:group_count_starts_with_all_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_starts_with_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_starts_with_all_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_starts_with_all_ignore_case",
    "group_count_starts_with_all_ignore_case", name)
end

-- Groups text rows and appends the count starting with every listed prefix.
function DataFrame:group_count_starts_with_all(keys, column, values, name)
  local list = nonempty_string_list(values, "group_count_starts_with_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_starts_with_all value") .. ")"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_starts_with_all", "group_count_starts_with_all", name)
end

-- Groups text rows and appends the count matching a LIKE pattern.
function DataFrame:group_count_like(keys, column, pattern, name)
  return group_count_literal(self, keys, column, pattern, function(quoted,
      literal)
    return quoted .. " LIKE " .. literal
  end, "count_like", "group_count_like", name)
end

-- Groups text rows and appends the count matching a LIKE pattern ignoring
-- ASCII case.
function DataFrame:group_count_like_ignore_case(keys, column, pattern, name)
  return group_count_literal(self, keys, column, pattern, function(quoted,
      literal)
    return quoted .. " ILIKE " .. literal
  end, "count_like_ignore_case", "group_count_like_ignore_case", name)
end

-- Groups text rows and appends the count not matching a LIKE pattern ignoring
-- ASCII case.
function DataFrame:group_count_not_like_ignore_case(keys, column, pattern,
    name)
  return group_count_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "NOT (" .. quoted .. " ILIKE " .. literal .. ")"
  end, "count_not_like_ignore_case", "group_count_not_like_ignore_case",
    name)
end

-- Groups text rows and appends the count not matching a LIKE pattern.
function DataFrame:group_count_not_like(keys, column, pattern, name)
  return group_count_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "NOT (" .. quoted .. " LIKE " .. literal .. ")"
  end, "count_not_like", "group_count_not_like", name)
end

-- Groups text rows and appends the count equal to a non-empty string.
function DataFrame:group_count_equals(keys, column, value, name)
  return group_count_literal(self, keys, column, value, function(quoted,
      literal)
    return quoted .. " = " .. literal
  end, "count_equals", "group_count_equals", name)
end

-- Groups text rows and appends the count different from a non-empty string.
function DataFrame:group_count_not_equals(keys, column, value, name)
  return group_count_literal(self, keys, column, value, function(quoted,
      literal)
    return quoted .. " <> " .. literal
  end, "count_not_equals", "group_count_not_equals", name)
end

-- Groups text rows and appends the count equal to any listed value.
function DataFrame:group_count_equals_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_count_equals_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " = " ..
        sql_scalar_literal(value, "group_count_equals_any value")
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_equals_any", "group_count_equals_any", name)
end

-- Groups text rows and appends the count equal to any listed value ignoring
-- ASCII case.
function DataFrame:group_count_equals_any_ignore_case(keys, column, values,
    name)
  local list = nonempty_string_list(values,
    "group_count_equals_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "LOWER(" .. quoted .. ") = LOWER(" ..
        sql_scalar_literal(value,
          "group_count_equals_any_ignore_case value") .. ")"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_equals_any_ignore_case",
    "group_count_equals_any_ignore_case", name)
end

-- Groups text rows and appends the count different from every listed value.
function DataFrame:group_count_not_equals_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_count_not_equals_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " = " ..
        sql_scalar_literal(value, "group_count_not_equals_any value")
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_equals_any", "group_count_not_equals_any", name)
end

-- Groups text rows and appends the count different from every listed value,
-- ignoring ASCII case.
function DataFrame:group_count_not_equals_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_not_equals_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "LOWER(" .. quoted .. ") = LOWER(" ..
        sql_scalar_literal(value,
          "group_count_not_equals_any_ignore_case value") .. ")"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_equals_any_ignore_case",
    "group_count_not_equals_any_ignore_case", name)
end

-- Groups text rows and appends the count equal to a string ignoring ASCII case.
function DataFrame:group_count_equals_ignore_case(keys, column, value, name)
  return group_count_literal(self, keys, column, value, function(quoted,
      literal)
    return "LOWER(" .. quoted .. ") = LOWER(" .. literal .. ")"
  end, "count_equals_ignore_case", "group_count_equals_ignore_case", name)
end

-- Groups text rows and appends the count different from a string ignoring case.
function DataFrame:group_count_not_equals_ignore_case(keys, column, value,
    name)
  return group_count_literal(self, keys, column, value, function(quoted,
      literal)
    return "LOWER(" .. quoted .. ") <> LOWER(" .. literal .. ")"
  end, "count_not_equals_ignore_case", "group_count_not_equals_ignore_case",
    name)
end

-- Groups text rows and appends the count matching any listed LIKE pattern.
function DataFrame:group_count_like_any(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_count_like_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " LIKE " ..
        sql_scalar_literal(value, "group_count_like_any value")
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_like_any", "group_count_like_any", name)
end

-- Groups text rows and appends the count matching any LIKE pattern ignoring
-- ASCII case.
function DataFrame:group_count_like_any_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_count_like_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " ILIKE " ..
        sql_scalar_literal(value, "group_count_like_any_ignore_case value")
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_like_any_ignore_case", "group_count_like_any_ignore_case",
    name)
end

-- Groups text rows and appends the count matching no listed LIKE pattern.
function DataFrame:group_count_not_like_any(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_count_not_like_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " LIKE " ..
        sql_scalar_literal(value, "group_count_not_like_any value")
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_like_any", "group_count_not_like_any", name)
end

-- Groups text rows and appends the count matching no listed LIKE pattern,
-- ignoring ASCII case.
function DataFrame:group_count_not_like_any_ignore_case(keys, column,
    patterns, name)
  local list = nonempty_string_list(patterns,
    "group_count_not_like_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " ILIKE " ..
        sql_scalar_literal(value,
          "group_count_not_like_any_ignore_case value")
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_like_any_ignore_case",
    "group_count_not_like_any_ignore_case", name)
end

-- Groups text rows and appends the count missing at least one listed LIKE
-- pattern, ignoring ASCII case.
function DataFrame:group_count_not_like_all_ignore_case(keys, column,
    patterns, name)
  local list = nonempty_string_list(patterns,
    "group_count_not_like_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " ILIKE " ..
        sql_scalar_literal(value,
          "group_count_not_like_all_ignore_case value")
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_like_all_ignore_case",
    "group_count_not_like_all_ignore_case", name)
end

-- Groups text rows and appends the count matching every listed LIKE pattern.
function DataFrame:group_count_like_all(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_count_like_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " LIKE " ..
        sql_scalar_literal(value, "group_count_like_all value")
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_like_all", "group_count_like_all", name)
end

-- Groups text rows and appends the count matching every LIKE pattern ignoring
-- ASCII case.
function DataFrame:group_count_like_all_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_count_like_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " ILIKE " ..
        sql_scalar_literal(value, "group_count_like_all_ignore_case value")
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_like_all_ignore_case", "group_count_like_all_ignore_case",
    name)
end

-- Groups text rows and appends the count missing at least one listed LIKE
-- pattern.
function DataFrame:group_count_not_like_all(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_count_not_like_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " LIKE " ..
        sql_scalar_literal(value, "group_count_not_like_all value")
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_like_all", "group_count_not_like_all", name)
end

-- Groups text rows and appends the count starting with any listed prefix.
function DataFrame:group_count_starts_with_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_count_starts_with_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_starts_with_any value") .. ")"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_starts_with_any", "group_count_starts_with_any", name)
end

-- Groups text rows and appends the count missing at least one listed suffix.
function DataFrame:group_count_not_ends_with_all(keys, column, values, name)
  local list = nonempty_string_list(values,
    "group_count_not_ends_with_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value,
          "group_count_not_ends_with_all value") .. ")"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_ends_with_all", "group_count_not_ends_with_all", name)
end

-- Groups text rows and appends the count ending with every listed suffix,
-- ignoring ASCII case.
function DataFrame:group_count_ends_with_all_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_ends_with_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_ends_with_all_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_ends_with_all_ignore_case",
    "group_count_ends_with_all_ignore_case", name)
end

-- Groups text rows and appends the count ending with every listed suffix.
function DataFrame:group_count_ends_with_all(keys, column, values, name)
  local list = nonempty_string_list(values, "group_count_ends_with_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_ends_with_all value") .. ")"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_ends_with_all", "group_count_ends_with_all", name)
end

-- Groups text rows and appends the count ending with any listed suffix.
function DataFrame:group_count_ends_with_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_count_ends_with_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_ends_with_any value") .. ")"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_ends_with_any", "group_count_ends_with_any", name)
end

-- Groups text rows and appends the count starting with no listed prefix,
-- ignoring ASCII case.
function DataFrame:group_count_not_starts_with_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_not_starts_with_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_not_starts_with_any_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_starts_with_any_ignore_case",
    "group_count_not_starts_with_any_ignore_case", name)
end

-- Groups text rows and appends the count starting with no listed prefix.
function DataFrame:group_count_not_starts_with_any(keys, column, values, name)
  local list = nonempty_string_list(values,
    "group_count_not_starts_with_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value,
          "group_count_not_starts_with_any value") .. ")"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_starts_with_any", "group_count_not_starts_with_any", name)
end

-- Groups text rows and appends the count starting with any listed prefix,
-- ignoring ASCII case.
function DataFrame:group_count_starts_with_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_starts_with_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_starts_with_any_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_starts_with_any_ignore_case",
    "group_count_starts_with_any_ignore_case", name)
end

-- Groups text rows and appends the count ending with no listed suffix.
function DataFrame:group_count_not_ends_with_any(keys, column, values, name)
  local list = nonempty_string_list(values,
    "group_count_not_ends_with_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value,
          "group_count_not_ends_with_any value") .. ")"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_ends_with_any", "group_count_not_ends_with_any", name)
end

-- Groups text rows and appends the count missing at least one listed suffix,
-- ignoring ASCII case.
function DataFrame:group_count_not_ends_with_all_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_not_ends_with_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_not_ends_with_all_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_ends_with_all_ignore_case",
    "group_count_not_ends_with_all_ignore_case", name)
end

-- Groups text rows and appends the count ending with any listed suffix,
-- ignoring ASCII case.
function DataFrame:group_count_ends_with_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_ends_with_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_ends_with_any_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_ends_with_any_ignore_case",
    "group_count_ends_with_any_ignore_case", name)
end

-- Groups text rows and appends the count ending with no listed suffix,
-- ignoring ASCII case.
function DataFrame:group_count_not_ends_with_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_count_not_ends_with_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_not_ends_with_any_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_ends_with_any_ignore_case",
    "group_count_not_ends_with_any_ignore_case", name)
end

-- Groups text rows and appends the count starting with a prefix.
function DataFrame:group_count_starts_with(keys, column, prefix, name)
  return group_count_literal(self, keys, column, prefix, function(quoted,
      literal)
    return "STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "count_starts_with", "group_count_starts_with", name)
end

-- Groups text rows and appends the count ending with a suffix.
function DataFrame:group_count_ends_with(keys, column, suffix, name)
  return group_count_literal(self, keys, column, suffix, function(quoted,
      literal)
    return "ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "count_ends_with", "group_count_ends_with", name)
end

-- Groups text rows and appends the count matching a regular expression.
function DataFrame:group_count_regex(keys, column, pattern, name)
  return group_count_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "REGEXP_LIKE(" .. quoted .. ", " .. literal .. ")"
  end, "count_regex", "group_count_regex", name)
end

-- Groups text rows and appends the count matching a regex, ignoring case.
function DataFrame:group_count_regex_ignore_case(keys, column, pattern, name)
  return group_count_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "count_regex_ignore_case", "group_count_regex_ignore_case", name)
end

-- Groups text rows and appends the count not matching a regex.
function DataFrame:group_count_not_regex(keys, column, pattern, name)
  return group_count_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "NOT REGEXP_LIKE(" .. quoted .. ", " .. literal .. ")"
  end, "count_not_regex", "group_count_not_regex", name)
end

-- Groups text rows and appends the count not matching a regex, ignoring case.
function DataFrame:group_count_not_regex_ignore_case(keys, column, pattern,
    name)
  return group_count_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "NOT REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" .. literal ..
      "))"
  end, "count_not_regex_ignore_case",
    "group_count_not_regex_ignore_case", name)
end

-- Groups text rows and appends the count of integer-shaped values.
function DataFrame:group_count_integer_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[+-]?[0-9]+$') THEN 1 ELSE 0 END)"
  end, "count_integer_string", "group_count_integer_string", name)
end

-- Groups text rows and appends the count of decimal-shaped values.
function DataFrame:group_count_decimal_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$') THEN 1 ELSE 0 END)"
  end, "count_decimal_string", "group_count_decimal_string", name)
end

-- Groups text rows and appends the count of hexadecimal values.
function DataFrame:group_count_hex_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9A-Fa-f]+$') THEN 1 ELSE 0 END)"
  end, "count_hex_string", "group_count_hex_string", name)
end

-- Groups text rows and appends the count of UUID-shaped values.
function DataFrame:group_count_uuid(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-" ..
      "[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$') THEN 1 ELSE 0 END)"
  end, "count_uuid", "group_count_uuid", name)
end

-- Groups text rows and appends the count of email-shaped values.
function DataFrame:group_count_email(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[^@ ]+@[^@ ]+[.][^@ ]+$') THEN 1 ELSE 0 END)"
  end, "count_email", "group_count_email", name)
end

-- Groups text rows and appends the count of IPv4-shaped values.
function DataFrame:group_count_ipv4(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])[.]){3}" ..
      "(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$') " ..
      "THEN 1 ELSE 0 END)"
  end, "count_ipv4", "group_count_ipv4", name)
end

-- Groups text rows and appends the count of URL-shaped values.
function DataFrame:group_count_url(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Za-z][A-Za-z0-9+.-]*://[^ ]+$') THEN 1 ELSE 0 END)"
  end, "count_url", "group_count_url", name)
end

-- Groups text rows and appends the count of date-shaped values.
function DataFrame:group_count_date_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') THEN 1 ELSE 0 END)"
  end, "count_date_string", "group_count_date_string", name)
end

-- Groups text rows and appends the count of time-shaped values.
function DataFrame:group_count_time_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9]{2}:[0-9]{2}(:[0-9]{2})?$') THEN 1 ELSE 0 END)"
  end, "count_time_string", "group_count_time_string", name)
end

-- Groups text rows and appends the count of datetime-shaped values.
function DataFrame:group_count_datetime_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}" ..
      "(:[0-9]{2})?$') THEN 1 ELSE 0 END)"
  end, "count_datetime_string", "group_count_datetime_string", name)
end

-- Groups text rows and appends the count of uppercase values.
function DataFrame:group_count_uppercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " = UPPER(" .. quoted .. ") AND " ..
      quoted .. " <> LOWER(" .. quoted .. ") THEN 1 ELSE 0 END)"
  end, "count_uppercase", "group_count_uppercase", name)
end

-- Groups text rows and appends the count of lowercase values.
function DataFrame:group_count_lowercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " = LOWER(" .. quoted .. ") AND " ..
      quoted .. " <> UPPER(" .. quoted .. ") THEN 1 ELSE 0 END)"
  end, "count_lowercase", "group_count_lowercase", name)
end

-- Groups text rows and appends the count containing uppercase characters.
function DataFrame:group_count_has_uppercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " <> LOWER(" .. quoted ..
      ") THEN 1 ELSE 0 END)"
  end, "count_has_uppercase", "group_count_has_uppercase", name)
end

-- Groups text rows and appends the count containing lowercase characters.
function DataFrame:group_count_has_lowercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " <> UPPER(" .. quoted ..
      ") THEN 1 ELSE 0 END)"
  end, "count_has_lowercase", "group_count_has_lowercase", name)
end

-- Groups text rows and appends the count containing ASCII digits.
function DataFrame:group_count_has_digit(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[0-9]') THEN 1 ELSE 0 END)"
  end, "count_has_digit", "group_count_has_digit", name)
end

-- Groups text rows and appends the count containing ASCII letters.
function DataFrame:group_count_has_letter(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Za-z]') THEN 1 ELSE 0 END)"
  end, "count_has_letter", "group_count_has_letter", name)
end

-- Groups text rows and appends the count containing ASCII letters or digits.
function DataFrame:group_count_has_alphanumeric(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Za-z0-9]') THEN 1 ELSE 0 END)"
  end, "count_has_alphanumeric", "group_count_has_alphanumeric", name)
end

-- Groups text rows and appends the count containing ASCII punctuation.
function DataFrame:group_count_has_punctuation(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:punct:]]') THEN 1 ELSE 0 END)"
  end, "count_has_punctuation", "group_count_has_punctuation", name)
end

-- Groups text rows and appends the count containing control characters.
function DataFrame:group_count_has_control(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:cntrl:]]') THEN 1 ELSE 0 END)"
  end, "count_has_control", "group_count_has_control", name)
end

-- Groups text rows and appends the count containing ASCII spaces.
function DataFrame:group_count_has_space(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN STRPOS(" .. quote_identifier(source) ..
      ", ' ') > 0 THEN 1 ELSE 0 END)"
  end, "count_has_space", "group_count_has_space", name)
end

-- Groups text rows and appends the count containing tab characters.
function DataFrame:group_count_has_tab(keys, column, name)
  local literal = sql_scalar_literal("\t",
    "group_count_has_tab character")
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") > 0 THEN 1 ELSE 0 END)"
  end, "count_has_tab", "group_count_has_tab", name)
end

-- Groups text rows and appends the count containing newline characters.
function DataFrame:group_count_has_newline(keys, column, name)
  local literal = sql_scalar_literal("\n",
    "group_count_has_newline character")
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") > 0 THEN 1 ELSE 0 END)"
  end, "count_has_newline", "group_count_has_newline", name)
end

-- Groups numeric rows and marks groups with positive values.
function DataFrame:group_has_positive(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "MAX(CASE WHEN " .. column .. " > 0 THEN 1 ELSE 0 END) = 1"
  end, "has_positive", "group_has_positive", name)
end

-- Groups numeric rows and marks groups with negative values.
function DataFrame:group_has_negative(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "MAX(CASE WHEN " .. column .. " < 0 THEN 1 ELSE 0 END) = 1"
  end, "has_negative", "group_has_negative", name)
end

-- Groups numeric rows and marks groups with zero values.
function DataFrame:group_has_zero(keys, column, name)
  return group_numeric_expression(self, keys, column, function(source)
    local column = quote_identifier(source)
    return "MAX(CASE WHEN " .. column .. " = 0 THEN 1 ELSE 0 END) = 1"
  end, "has_zero", "group_has_zero", name)
end

local function group_has_parity(self, keys, column, remainder, default, label,
    name)
  keys = group_keys(self, keys, label)
  local source = numeric_column_name(self, column, label)
  if self:schema()[source]:match("^[iu]%d+$") == nil then
    error(label .. " column must have integer dtype", 2)
  end
  name = group_output_name(keys, name, default, label)
  local quoted = quote_identifier(source)
  return self:group_by(keys, {
    "MAX(CASE WHEN " .. quoted .. " % 2 " .. remainder ..
      " THEN 1 ELSE 0 END) = 1 AS " .. quote_identifier(name),
  })
end

-- Groups integer rows and marks groups with even values.
function DataFrame:group_has_even(keys, column, name)
  return group_has_parity(self, keys, column, "= 0", "has_even",
    "group_has_even", name)
end

-- Groups integer rows and marks groups with odd values.
function DataFrame:group_has_odd(keys, column, name)
  return group_has_parity(self, keys, column, "<> 0", "has_odd",
    "group_has_odd", name)
end

-- Groups text rows and marks groups with blank values.
function DataFrame:group_has_blank(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN TRIM(" .. quote_identifier(source) ..
      ") = '' THEN 1 ELSE 0 END) = 1"
  end, "has_blank", "group_has_blank", name)
end

-- Groups text rows and marks groups with non-blank values.
function DataFrame:group_has_not_blank(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN TRIM(" .. quote_identifier(source) ..
      ") <> '' THEN 1 ELSE 0 END) = 1"
  end, "has_not_blank", "group_has_not_blank", name)
end

-- Groups text rows and marks groups with an ASCII letter.
function DataFrame:group_has_letter(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Za-z]') THEN 1 ELSE 0 END) = 1"
  end, "has_letter", "group_has_letter", name)
end

-- Groups text rows and marks groups with an ASCII letter or digit.
function DataFrame:group_has_alphanumeric(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Za-z0-9]') THEN 1 ELSE 0 END) = 1"
  end, "has_alphanumeric", "group_has_alphanumeric", name)
end

-- Groups text rows and marks groups with ASCII punctuation.
function DataFrame:group_has_punctuation(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:punct:]]') THEN 1 ELSE 0 END) = 1"
  end, "has_punctuation", "group_has_punctuation", name)
end

-- Groups text rows and marks groups with an ASCII control character.
function DataFrame:group_has_control(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:cntrl:]]') THEN 1 ELSE 0 END) = 1"
  end, "has_control", "group_has_control", name)
end

-- Groups text rows and marks groups with an ASCII space.
function DataFrame:group_has_space(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN STRPOS(" .. quote_identifier(source) ..
      ", ' ') > 0 THEN 1 ELSE 0 END) = 1"
  end, "has_space", "group_has_space", name)
end

-- Groups text rows and appends the count with no ASCII letter.
function DataFrame:group_count_not_letter(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Za-z]') THEN 1 ELSE 0 END)"
  end, "count_not_letter", "group_count_not_letter", name)
end

-- Groups text rows and marks groups with rows having no ASCII letter.
function DataFrame:group_has_not_letter(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Za-z]') THEN 1 ELSE 0 END) = 1"
  end, "has_not_letter", "group_has_not_letter", name)
end

-- Groups text rows and appends the count with no ASCII letter or digit.
function DataFrame:group_count_not_alphanumeric(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Za-z0-9]') THEN 1 ELSE 0 END)"
  end, "count_not_alphanumeric", "group_count_not_alphanumeric", name)
end

-- Groups text rows and marks groups with rows having no ASCII letter or digit.
function DataFrame:group_has_not_alphanumeric(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Za-z0-9]') THEN 1 ELSE 0 END) = 1"
  end, "has_not_alphanumeric", "group_has_not_alphanumeric", name)
end

-- Groups text rows and marks groups with rows having no ASCII punctuation.
function DataFrame:group_has_not_punctuation(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:punct:]]') THEN 1 ELSE 0 END) = 1"
  end, "has_not_punctuation", "group_has_not_punctuation", name)
end

-- Groups text rows and appends the count with no ASCII punctuation.
function DataFrame:group_count_not_punctuation(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:punct:]]') THEN 1 ELSE 0 END)"
  end, "count_not_punctuation", "group_count_not_punctuation", name)
end

-- Groups text rows and appends the count with no ASCII digit.
function DataFrame:group_count_not_digit(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[0-9]') THEN 1 ELSE 0 END)"
  end, "count_not_digit", "group_count_not_digit", name)
end

-- Groups text rows and marks groups with rows having no ASCII digit.
function DataFrame:group_has_not_digit(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[0-9]') THEN 1 ELSE 0 END) = 1"
  end, "has_not_digit", "group_has_not_digit", name)
end

-- Groups text rows and appends the count with no uppercase ASCII letter.
function DataFrame:group_count_not_uppercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Z]') THEN 1 ELSE 0 END)"
  end, "count_not_uppercase", "group_count_not_uppercase", name)
end

-- Groups text rows and marks groups with rows having no uppercase letter.
function DataFrame:group_has_not_uppercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[A-Z]') THEN 1 ELSE 0 END) = 1"
  end, "has_not_uppercase", "group_has_not_uppercase", name)
end

-- Groups text rows and appends the count with no lowercase ASCII letter.
function DataFrame:group_count_not_lowercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[a-z]') THEN 1 ELSE 0 END)"
  end, "count_not_lowercase", "group_count_not_lowercase", name)
end

-- Groups text rows and marks groups with rows having no lowercase letter.
function DataFrame:group_has_not_lowercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[a-z]') THEN 1 ELSE 0 END) = 1"
  end, "has_not_lowercase", "group_has_not_lowercase", name)
end

-- Groups text rows and appends the count with no ASCII control character.
function DataFrame:group_count_not_control(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:cntrl:]]') THEN 1 ELSE 0 END)"
  end, "count_not_control", "group_count_not_control", name)
end

-- Groups text rows and marks groups with rows having no control character.
function DataFrame:group_has_not_control(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN NOT REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[[:cntrl:]]') THEN 1 ELSE 0 END) = 1"
  end, "has_not_control", "group_has_not_control", name)
end

-- Groups text rows and marks groups with rows having no ASCII space.
function DataFrame:group_has_not_space(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN STRPOS(" .. quote_identifier(source) ..
      ", ' ') = 0 THEN 1 ELSE 0 END) = 1"
  end, "has_not_space", "group_has_not_space", name)
end

-- Groups text rows and appends the count with no ASCII space.
function DataFrame:group_count_not_space(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN STRPOS(" .. quote_identifier(source) ..
      ", ' ') = 0 THEN 1 ELSE 0 END)"
  end, "count_not_space", "group_count_not_space", name)
end

-- Groups text rows and appends the count with no tab character.
function DataFrame:group_count_not_tab(keys, column, name)
  local literal = sql_scalar_literal("\t", "group_count_not_tab character")
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") = 0 THEN 1 ELSE 0 END)"
  end, "count_not_tab", "group_count_not_tab", name)
end

-- Groups text rows and marks groups with rows having no tab character.
function DataFrame:group_has_not_tab(keys, column, name)
  local literal = sql_scalar_literal("\t", "group_has_not_tab character")
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") = 0 THEN 1 ELSE 0 END) = 1"
  end, "has_not_tab", "group_has_not_tab", name)
end

-- Groups text rows and appends the count with no newline character.
function DataFrame:group_count_not_newline(keys, column, name)
  local literal = sql_scalar_literal("\n",
    "group_count_not_newline character")
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") = 0 THEN 1 ELSE 0 END)"
  end, "count_not_newline", "group_count_not_newline", name)
end

-- Groups text rows and marks groups with rows having no newline character.
function DataFrame:group_has_not_newline(keys, column, name)
  local literal = sql_scalar_literal("\n", "group_has_not_newline character")
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") = 0 THEN 1 ELSE 0 END) = 1"
  end, "has_not_newline", "group_has_not_newline", name)
end

-- Groups text rows and appends the count with no carriage-return character.
function DataFrame:group_count_not_carriage_return(keys, column, name)
  local literal = sql_scalar_literal("\r",
    "group_count_not_carriage_return character")
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") = 0 THEN 1 ELSE 0 END)"
  end, "count_not_carriage_return", "group_count_not_carriage_return",
    name)
end

-- Groups text rows and marks groups with rows having no carriage return.
function DataFrame:group_has_not_carriage_return(keys, column, name)
  local literal = sql_scalar_literal("\r",
    "group_has_not_carriage_return character")
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") = 0 THEN 1 ELSE 0 END) = 1"
  end, "has_not_carriage_return", "group_has_not_carriage_return", name)
end

-- Groups text rows and marks groups with a tab character.
function DataFrame:group_has_tab(keys, column, name)
  local literal = sql_scalar_literal("\t", "group_has_tab character")
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") > 0 THEN 1 ELSE 0 END) = 1"
  end, "has_tab", "group_has_tab", name)
end

-- Groups text rows and marks groups with a newline character.
function DataFrame:group_has_newline(keys, column, name)
  local literal = sql_scalar_literal("\n", "group_has_newline character")
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") > 0 THEN 1 ELSE 0 END) = 1"
  end, "has_newline", "group_has_newline", name)
end

-- Groups text rows and marks groups with a carriage-return character.
function DataFrame:group_has_carriage_return(keys, column, name)
  local literal = sql_scalar_literal("\r",
    "group_has_carriage_return character")
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN STRPOS(" .. quote_identifier(source) .. ", " ..
      literal .. ") > 0 THEN 1 ELSE 0 END) = 1"
  end, "has_carriage_return", "group_has_carriage_return", name)
end

local function group_has_literal(self, keys, column, value, build, default,
    label, name)
  if type(value) ~= "string" or value == "" then
    error(label .. " value must be a non-empty string", 2)
  end
  local literal = sql_scalar_literal(value, label .. " value")
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN " .. build(quote_identifier(source), literal) ..
      " THEN 1 ELSE 0 END) = 1"
  end, default, label, name)
end

-- Groups text rows and marks groups containing a literal.
function DataFrame:group_has_contains(keys, column, needle, name)
  return group_has_literal(self, keys, column, needle, function(quoted,
      literal)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") > 0"
  end, "has_contains", "group_has_contains", name)
end

-- Groups text rows and marks groups not containing a literal.
function DataFrame:group_has_not_contains(keys, column, needle, name)
  return group_has_literal(self, keys, column, needle, function(quoted,
      literal)
    return "STRPOS(" .. quoted .. ", " .. literal .. ") = 0"
  end, "has_not_contains", "group_has_not_contains", name)
end

-- Groups text rows and marks groups not containing a literal ignoring ASCII
-- case.
function DataFrame:group_has_not_contains_ignore_case(keys, column, needle,
    name)
  return group_has_literal(self, keys, column, needle, function(quoted,
      literal)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) = 0"
  end, "has_not_contains_ignore_case", "group_has_not_contains_ignore_case",
    name)
end

-- Groups text rows and marks groups containing a literal ignoring ASCII case.
function DataFrame:group_has_contains_ignore_case(keys, column, needle, name)
  return group_has_literal(self, keys, column, needle, function(quoted,
      literal)
    return "STRPOS(LOWER(" .. quoted .. "), LOWER(" .. literal .. ")) > 0"
  end, "has_contains_ignore_case", "group_has_contains_ignore_case", name)
end

-- Groups text rows and marks groups starting with a prefix ignoring case.
function DataFrame:group_has_starts_with_ignore_case(keys, column, prefix,
    name)
  return group_has_literal(self, keys, column, prefix, function(quoted,
      literal)
    return "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "has_starts_with_ignore_case", "group_has_starts_with_ignore_case",
    name)
end

-- Groups text rows and marks groups ending with a suffix ignoring case.
function DataFrame:group_has_ends_with_ignore_case(keys, column, suffix, name)
  return group_has_literal(self, keys, column, suffix, function(quoted,
      literal)
    return "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "has_ends_with_ignore_case", "group_has_ends_with_ignore_case", name)
end

-- Groups text rows and marks groups with rows not starting with a prefix.
function DataFrame:group_has_not_starts_with(keys, column, prefix, name)
  return group_has_literal(self, keys, column, prefix, function(quoted,
      literal)
    return "NOT STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "has_not_starts_with", "group_has_not_starts_with", name)
end

-- Groups text rows and marks groups with rows not ending with a suffix.
function DataFrame:group_has_not_ends_with(keys, column, suffix, name)
  return group_has_literal(self, keys, column, suffix, function(quoted,
      literal)
    return "NOT ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "has_not_ends_with", "group_has_not_ends_with", name)
end

-- Groups text rows and marks groups with rows not starting with a prefix,
-- ignoring ASCII case.
function DataFrame:group_has_not_starts_with_ignore_case(keys, column,
    prefix, name)
  return group_has_literal(self, keys, column, prefix, function(quoted,
      literal)
    return "NOT STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal ..
      "))"
  end, "has_not_starts_with_ignore_case",
    "group_has_not_starts_with_ignore_case", name)
end

-- Groups text rows and marks groups with rows not ending with a suffix,
-- ignoring ASCII case.
function DataFrame:group_has_not_ends_with_ignore_case(keys, column, suffix,
    name)
  return group_has_literal(self, keys, column, suffix, function(quoted,
      literal)
    return "NOT ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "has_not_ends_with_ignore_case",
    "group_has_not_ends_with_ignore_case", name)
end

-- Groups text rows and marks groups containing any listed literal.
function DataFrame:group_has_contains_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_contains_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_contains_any value") .. ") > 0"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_contains_any", "group_has_contains_any", name)
end

-- Groups text rows and marks groups containing every listed literal.
function DataFrame:group_has_contains_all(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_contains_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_contains_all value") .. ") > 0"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_contains_all", "group_has_contains_all", name)
end

-- Groups text rows and marks groups containing no listed literal.
function DataFrame:group_has_not_contains_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_not_contains_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(" .. quoted .. ", " ..
        sql_scalar_literal(value,
          "group_has_not_contains_any value") .. ") > 0"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_contains_any", "group_has_not_contains_any", name)
end

-- Groups text rows and marks groups with rows missing at least one literal.
function DataFrame:group_has_not_contains_all(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_not_contains_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(" .. quoted .. ", " ..
        sql_scalar_literal(value,
          "group_has_not_contains_all value") .. ") > 0"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_contains_all", "group_has_not_contains_all", name)
end

-- Groups text rows and marks groups containing any literal ignoring case.
function DataFrame:group_has_contains_any_ignore_case(keys, column, values,
    name)
  local list = nonempty_string_list(values,
    "group_has_contains_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_contains_any_ignore_case value") .. ")) > 0"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_contains_any_ignore_case",
    "group_has_contains_any_ignore_case", name)
end

-- Groups text rows and marks groups containing every literal ignoring ASCII
-- case.
function DataFrame:group_has_contains_all_ignore_case(keys, column, values,
    name)
  local list = nonempty_string_list(values,
    "group_has_contains_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_contains_all_ignore_case value") .. ")) > 0"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_contains_all_ignore_case",
    "group_has_contains_all_ignore_case", name)
end

-- Groups text rows and marks groups containing no listed literal ignoring
-- ASCII case.
function DataFrame:group_has_not_contains_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_has_not_contains_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STRPOS(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_not_contains_any_ignore_case value") .. ")) > 0"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_contains_any_ignore_case",
    "group_has_not_contains_any_ignore_case", name)
end

-- Groups text rows and marks groups with rows missing at least one prefix.
function DataFrame:group_has_not_starts_with_all(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_not_starts_with_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value,
          "group_has_not_starts_with_all value") .. ")"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_starts_with_all", "group_has_not_starts_with_all", name)
end

-- Groups text rows and marks groups with rows missing at least one prefix,
-- ignoring ASCII case.
function DataFrame:group_has_not_starts_with_all_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_has_not_starts_with_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_not_starts_with_all_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_starts_with_all_ignore_case",
    "group_has_not_starts_with_all_ignore_case", name)
end

-- Groups text rows and marks groups starting with every listed prefix,
-- ignoring ASCII case.
function DataFrame:group_has_starts_with_all_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_has_starts_with_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_starts_with_all_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_starts_with_all_ignore_case",
    "group_has_starts_with_all_ignore_case", name)
end

-- Groups text rows and marks groups starting with every listed prefix.
function DataFrame:group_has_starts_with_all(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_starts_with_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_starts_with_all value") .. ")"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_starts_with_all", "group_has_starts_with_all", name)
end

-- Groups text rows and marks groups matching a LIKE pattern.
function DataFrame:group_has_like(keys, column, pattern, name)
  return group_has_literal(self, keys, column, pattern, function(quoted,
      literal)
    return quoted .. " LIKE " .. literal
  end, "has_like", "group_has_like", name)
end

-- Groups text rows and marks groups matching a LIKE pattern ignoring ASCII
-- case.
function DataFrame:group_has_like_ignore_case(keys, column, pattern, name)
  return group_has_literal(self, keys, column, pattern, function(quoted,
      literal)
    return quoted .. " ILIKE " .. literal
  end, "has_like_ignore_case", "group_has_like_ignore_case", name)
end

-- Groups text rows and marks groups with rows not matching a LIKE pattern
-- ignoring ASCII case.
function DataFrame:group_has_not_like_ignore_case(keys, column, pattern, name)
  return group_has_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "NOT (" .. quoted .. " ILIKE " .. literal .. ")"
  end, "has_not_like_ignore_case", "group_has_not_like_ignore_case", name)
end

-- Groups text rows and marks groups with rows not matching a LIKE pattern.
function DataFrame:group_has_not_like(keys, column, pattern, name)
  return group_has_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "NOT (" .. quoted .. " LIKE " .. literal .. ")"
  end, "has_not_like", "group_has_not_like", name)
end

-- Groups text rows and marks groups containing a string equal to a value.
function DataFrame:group_has_equals(keys, column, value, name)
  return group_has_literal(self, keys, column, value, function(quoted,
      literal)
    return quoted .. " = " .. literal
  end, "has_equals", "group_has_equals", name)
end

-- Groups text rows and marks groups with a row different from every listed
-- value.
function DataFrame:group_has_not_equals_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_not_equals_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " = " ..
        sql_scalar_literal(value, "group_has_not_equals_any value")
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_equals_any", "group_has_not_equals_any", name)
end

-- Groups text rows and marks groups with a row different from every listed
-- value ignoring ASCII case.
function DataFrame:group_has_not_equals_any_ignore_case(keys, column, values,
    name)
  local list = nonempty_string_list(values,
    "group_has_not_equals_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "LOWER(" .. quoted .. ") = LOWER(" ..
        sql_scalar_literal(value,
          "group_has_not_equals_any_ignore_case value") .. ")"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_equals_any_ignore_case",
    "group_has_not_equals_any_ignore_case", name)
end

-- Groups text rows and marks groups with a row equal to any listed value.
function DataFrame:group_has_equals_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_equals_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " = " ..
        sql_scalar_literal(value, "group_has_equals_any value")
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_equals_any", "group_has_equals_any", name)
end

-- Groups text rows and marks groups with a row equal to any listed value
-- ignoring ASCII case.
function DataFrame:group_has_equals_any_ignore_case(keys, column, values,
    name)
  local list = nonempty_string_list(values,
    "group_has_equals_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "LOWER(" .. quoted .. ") = LOWER(" ..
        sql_scalar_literal(value,
          "group_has_equals_any_ignore_case value") .. ")"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_equals_any_ignore_case",
    "group_has_equals_any_ignore_case", name)
end

-- Groups text rows and marks groups with rows different from a value.
function DataFrame:group_has_not_equals(keys, column, value, name)
  return group_has_literal(self, keys, column, value, function(quoted,
      literal)
    return quoted .. " <> " .. literal
  end, "has_not_equals", "group_has_not_equals", name)
end

-- Groups text rows and marks groups with a row equal to a value ignoring ASCII
-- case.
function DataFrame:group_has_equals_ignore_case(keys, column, value, name)
  return group_has_literal(self, keys, column, value, function(quoted,
      literal)
    return "LOWER(" .. quoted .. ") = LOWER(" .. literal .. ")"
  end, "has_equals_ignore_case", "group_has_equals_ignore_case", name)
end

-- Groups text rows and marks groups with a row different from a value ignoring
-- ASCII case.
function DataFrame:group_has_not_equals_ignore_case(keys, column, value, name)
  return group_has_literal(self, keys, column, value, function(quoted,
      literal)
    return "LOWER(" .. quoted .. ") <> LOWER(" .. literal .. ")"
  end, "has_not_equals_ignore_case", "group_has_not_equals_ignore_case",
    name)
end

-- Groups text rows and marks groups matching any listed LIKE pattern.
function DataFrame:group_has_like_any(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_has_like_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " LIKE " ..
        sql_scalar_literal(value, "group_has_like_any value")
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_like_any", "group_has_like_any", name)
end

-- Groups text rows and marks groups matching any LIKE pattern ignoring ASCII
-- case.
function DataFrame:group_has_like_any_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_has_like_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " ILIKE " ..
        sql_scalar_literal(value, "group_has_like_any_ignore_case value")
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_like_any_ignore_case", "group_has_like_any_ignore_case", name)
end

-- Groups text rows and marks groups matching no LIKE pattern ignoring ASCII
-- case.
function DataFrame:group_has_not_like_any_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_has_not_like_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " ILIKE " ..
        sql_scalar_literal(value,
          "group_has_not_like_any_ignore_case value")
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_like_any_ignore_case",
    "group_has_not_like_any_ignore_case", name)
end

-- Groups text rows and marks groups matching no listed LIKE pattern.
function DataFrame:group_has_not_like_any(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_has_not_like_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " LIKE " ..
        sql_scalar_literal(value, "group_has_not_like_any value")
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_like_any", "group_has_not_like_any", name)
end

-- Groups text rows and marks groups with rows missing at least one LIKE
-- pattern ignoring ASCII case.
function DataFrame:group_has_not_like_all_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_has_not_like_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " ILIKE " ..
        sql_scalar_literal(value,
          "group_has_not_like_all_ignore_case value")
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_like_all_ignore_case",
    "group_has_not_like_all_ignore_case", name)
end

-- Groups text rows and marks groups matching every listed LIKE pattern.
function DataFrame:group_has_like_all(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_has_like_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " LIKE " ..
        sql_scalar_literal(value, "group_has_like_all value")
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_like_all", "group_has_like_all", name)
end

-- Groups text rows and marks groups matching every LIKE pattern ignoring ASCII
-- case.
function DataFrame:group_has_like_all_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_has_like_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " ILIKE " ..
        sql_scalar_literal(value, "group_has_like_all_ignore_case value")
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_like_all_ignore_case", "group_has_like_all_ignore_case", name)
end

-- Groups text rows and marks groups with rows missing at least one LIKE
-- pattern.
function DataFrame:group_has_not_like_all(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_has_not_like_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = quoted .. " LIKE " ..
        sql_scalar_literal(value, "group_has_not_like_all value")
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_like_all", "group_has_not_like_all", name)
end

-- Groups text rows and marks groups starting with any listed prefix.
function DataFrame:group_has_starts_with_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_starts_with_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_starts_with_any value") .. ")"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_starts_with_any", "group_has_starts_with_any", name)
end

-- Groups text rows and marks groups with rows missing at least one suffix.
function DataFrame:group_has_not_ends_with_all(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_not_ends_with_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_not_ends_with_all value") .. ")"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_ends_with_all", "group_has_not_ends_with_all", name)
end

-- Groups text rows and marks groups with rows missing at least one suffix,
-- ignoring ASCII case.
function DataFrame:group_has_not_ends_with_all_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_has_not_ends_with_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_not_ends_with_all_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_ends_with_all_ignore_case",
    "group_has_not_ends_with_all_ignore_case", name)
end

-- Groups text rows and marks groups ending with every listed suffix,
-- ignoring ASCII case.
function DataFrame:group_has_ends_with_all_ignore_case(keys, column, values,
    name)
  local list = nonempty_string_list(values,
    "group_has_ends_with_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_ends_with_all_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_ends_with_all_ignore_case",
    "group_has_ends_with_all_ignore_case", name)
end

-- Groups text rows and marks groups ending with every listed suffix.
function DataFrame:group_has_ends_with_all(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_ends_with_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_ends_with_all value") .. ")"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_ends_with_all", "group_has_ends_with_all", name)
end

-- Groups text rows and marks groups ending with any listed suffix.
function DataFrame:group_has_ends_with_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_ends_with_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_ends_with_any value") .. ")"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_ends_with_any", "group_has_ends_with_any", name)
end

-- Groups text rows and marks groups with rows ending with no listed suffix.
function DataFrame:group_has_not_ends_with_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_not_ends_with_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_not_ends_with_any value") .. ")"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_ends_with_any", "group_has_not_ends_with_any", name)
end

-- Groups text rows and marks groups starting with any listed prefix ignoring
-- ASCII case.
function DataFrame:group_has_starts_with_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_has_starts_with_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_starts_with_any_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_starts_with_any_ignore_case",
    "group_has_starts_with_any_ignore_case", name)
end

-- Groups text rows and marks groups with rows ending with no listed suffix
-- ignoring ASCII case.
function DataFrame:group_has_not_ends_with_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_has_not_ends_with_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_not_ends_with_any_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_ends_with_any_ignore_case",
    "group_has_not_ends_with_any_ignore_case", name)
end

-- Groups text rows and marks groups ending with any listed suffix ignoring
-- ASCII case.
function DataFrame:group_has_ends_with_any_ignore_case(keys, column, values,
    name)
  local list = nonempty_string_list(values,
    "group_has_ends_with_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "ENDS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_ends_with_any_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_ends_with_any_ignore_case",
    "group_has_ends_with_any_ignore_case", name)
end

-- Groups text rows and marks groups with rows starting with no listed prefix.
function DataFrame:group_has_not_starts_with_any(keys, column, values, name)
  local list = nonempty_string_list(values, "group_has_not_starts_with_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_not_starts_with_any value") ..
        ")"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_starts_with_any", "group_has_not_starts_with_any", name)
end

-- Groups text rows and marks groups with rows starting with no listed prefix,
-- ignoring ASCII case.
function DataFrame:group_has_not_starts_with_any_ignore_case(keys, column,
    values, name)
  local list = nonempty_string_list(values,
    "group_has_not_starts_with_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "STARTS_WITH(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_not_starts_with_any_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_starts_with_any_ignore_case",
    "group_has_not_starts_with_any_ignore_case", name)
end

-- Groups text rows and marks groups starting with a prefix.
function DataFrame:group_has_starts_with(keys, column, prefix, name)
  return group_has_literal(self, keys, column, prefix, function(quoted,
      literal)
    return "STARTS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "has_starts_with", "group_has_starts_with", name)
end

-- Groups text rows and marks groups ending with a suffix.
function DataFrame:group_has_ends_with(keys, column, suffix, name)
  return group_has_literal(self, keys, column, suffix, function(quoted,
      literal)
    return "ENDS_WITH(" .. quoted .. ", " .. literal .. ")"
  end, "has_ends_with", "group_has_ends_with", name)
end

-- Groups text rows and marks groups matching a regular expression.
function DataFrame:group_has_regex(keys, column, pattern, name)
  return group_has_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "REGEXP_LIKE(" .. quoted .. ", " .. literal .. ")"
  end, "has_regex", "group_has_regex", name)
end

-- Groups text rows and marks groups matching a regex, ignoring ASCII case.
function DataFrame:group_has_regex_ignore_case(keys, column, pattern, name)
  return group_has_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" .. literal .. "))"
  end, "has_regex_ignore_case", "group_has_regex_ignore_case", name)
end

-- Groups text rows and marks groups with rows not matching a regex.
function DataFrame:group_has_not_regex(keys, column, pattern, name)
  return group_has_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "NOT REGEXP_LIKE(" .. quoted .. ", " .. literal .. ")"
  end, "has_not_regex", "group_has_not_regex", name)
end

-- Groups text rows and marks groups with rows not matching a regex, ignoring
-- ASCII case.
function DataFrame:group_has_not_regex_ignore_case(keys, column, pattern, name)
  return group_has_literal(self, keys, column, pattern, function(quoted,
      literal)
    return "NOT REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" .. literal ..
      "))"
  end, "has_not_regex_ignore_case",
    "group_has_not_regex_ignore_case", name)
end

-- Groups text rows and appends the count matching any listed regex.
function DataFrame:group_count_regex_any(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_count_regex_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_regex_any value") .. ")"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_regex_any", "group_count_regex_any", name)
end

-- Groups text rows and marks groups matching any listed regex.
function DataFrame:group_has_regex_any(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_has_regex_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_regex_any value") .. ")"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_regex_any", "group_has_regex_any", name)
end

-- Groups text rows and appends the count not matching any listed regex.
function DataFrame:group_count_not_regex_any(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_count_not_regex_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_not_regex_any value") .. ")"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_regex_any", "group_count_not_regex_any", name)
end

-- Groups text rows and marks groups with rows matching no listed regex.
function DataFrame:group_has_not_regex_any(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_has_not_regex_any")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_not_regex_any value") .. ")"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_regex_any", "group_has_not_regex_any", name)
end

-- Groups text rows and appends the count matching any regex ignoring case.
function DataFrame:group_count_regex_any_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_count_regex_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_regex_any_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_regex_any_ignore_case",
    "group_count_regex_any_ignore_case", name)
end

-- Groups text rows and marks groups matching any regex ignoring case.
function DataFrame:group_has_regex_any_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_has_regex_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_regex_any_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_regex_any_ignore_case", "group_has_regex_any_ignore_case", name)
end

-- Groups text rows and appends the count matching no listed regex ignoring
-- ASCII case.
function DataFrame:group_count_not_regex_any_ignore_case(keys, column,
    patterns, name)
  local list = nonempty_string_list(patterns,
    "group_count_not_regex_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_not_regex_any_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_regex_any_ignore_case",
    "group_count_not_regex_any_ignore_case", name)
end

-- Groups text rows and marks groups with rows matching no listed regex,
-- ignoring ASCII case.
function DataFrame:group_has_not_regex_any_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_has_not_regex_any_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_not_regex_any_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " OR ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_regex_any_ignore_case",
    "group_has_not_regex_any_ignore_case", name)
end

-- Groups text rows and appends the count matching every listed regex.
function DataFrame:group_count_regex_all(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_count_regex_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_regex_all value") .. ")"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_regex_all", "group_count_regex_all", name)
end

-- Groups text rows and marks groups matching every listed regex.
function DataFrame:group_has_regex_all(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_has_regex_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_regex_all value") .. ")"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_regex_all", "group_has_regex_all", name)
end

-- Groups text rows and appends the count not matching every listed regex.
function DataFrame:group_count_not_regex_all(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_count_not_regex_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_count_not_regex_all value") .. ")"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_regex_all", "group_count_not_regex_all", name)
end

-- Groups text rows and marks groups with rows missing at least one regex.
function DataFrame:group_has_not_regex_all(keys, column, patterns, name)
  local list = nonempty_string_list(patterns, "group_has_not_regex_all")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(" .. quoted .. ", " ..
        sql_scalar_literal(value, "group_has_not_regex_all value") .. ")"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_regex_all", "group_has_not_regex_all", name)
end

-- Groups text rows and appends the count matching every listed regex
-- ignoring ASCII case.
function DataFrame:group_count_regex_all_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_count_regex_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_regex_all_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_regex_all_ignore_case",
    "group_count_regex_all_ignore_case", name)
end

-- Groups text rows and marks groups matching every listed regex ignoring
-- ASCII case.
function DataFrame:group_has_regex_all_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_has_regex_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_regex_all_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_regex_all_ignore_case", "group_has_regex_all_ignore_case", name)
end

-- Groups text rows and appends the count not matching every listed regex,
-- ignoring ASCII case.
function DataFrame:group_count_not_regex_all_ignore_case(keys, column,
    patterns, name)
  local list = nonempty_string_list(patterns,
    "group_count_not_regex_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_count_not_regex_all_ignore_case value") .. "))"
    end
    return "SUM(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_regex_all_ignore_case",
    "group_count_not_regex_all_ignore_case", name)
end

-- Groups text rows and marks groups with rows missing at least one regex,
-- ignoring ASCII case.
function DataFrame:group_has_not_regex_all_ignore_case(keys, column, patterns,
    name)
  local list = nonempty_string_list(patterns,
    "group_has_not_regex_all_ignore_case")
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    local parts = {}
    for index, value in ipairs(list) do
      parts[index] = "REGEXP_LIKE(LOWER(" .. quoted .. "), LOWER(" ..
        sql_scalar_literal(value,
          "group_has_not_regex_all_ignore_case value") .. "))"
    end
    return "MAX(CASE WHEN NOT (" .. table.concat(parts, " AND ") ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_regex_all_ignore_case",
    "group_has_not_regex_all_ignore_case", name)
end

-- Groups text rows and marks groups with integer-shaped values.
function DataFrame:group_has_integer_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[+-]?[0-9]+$') THEN 1 ELSE 0 END) = 1"
  end, "has_integer_string", "group_has_integer_string", name)
end

-- Groups text rows and marks groups with decimal-shaped values.
function DataFrame:group_has_decimal_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$') THEN 1 ELSE 0 END) = 1"
  end, "has_decimal_string", "group_has_decimal_string", name)
end

-- Groups text rows and marks groups with hexadecimal values.
function DataFrame:group_has_hex_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9A-Fa-f]+$') THEN 1 ELSE 0 END) = 1"
  end, "has_hex_string", "group_has_hex_string", name)
end

-- Groups text rows and marks groups with UUID-shaped values.
function DataFrame:group_has_uuid(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-" ..
      "[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$') THEN 1 ELSE 0 END) = 1"
  end, "has_uuid", "group_has_uuid", name)
end

-- Groups text rows and marks groups with email-shaped values.
function DataFrame:group_has_email(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[^@ ]+@[^@ ]+[.][^@ ]+$') THEN 1 ELSE 0 END) = 1"
  end, "has_email", "group_has_email", name)
end

-- Groups text rows and marks groups with IPv4-shaped values.
function DataFrame:group_has_ipv4(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])[.]){3}" ..
      "(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])$') " ..
      "THEN 1 ELSE 0 END) = 1"
  end, "has_ipv4", "group_has_ipv4", name)
end

-- Groups text rows and marks groups with URL-shaped values.
function DataFrame:group_has_url(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Za-z][A-Za-z0-9+.-]*://[^ ]+$') THEN 1 ELSE 0 END) = 1"
  end, "has_url", "group_has_url", name)
end

-- Groups text rows and marks groups with date-shaped values.
function DataFrame:group_has_date_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') THEN 1 ELSE 0 END) = 1"
  end, "has_date_string", "group_has_date_string", name)
end

-- Groups text rows and marks groups with time-shaped values.
function DataFrame:group_has_time_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9]{2}:[0-9]{2}(:[0-9]{2})?$') THEN 1 ELSE 0 END) = 1"
  end, "has_time_string", "group_has_time_string", name)
end

-- Groups text rows and marks groups with datetime-shaped values.
function DataFrame:group_has_datetime_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}" ..
      "(:[0-9]{2})?$') THEN 1 ELSE 0 END) = 1"
  end, "has_datetime_string", "group_has_datetime_string", name)
end

-- Groups text rows and marks groups with uppercase values.
function DataFrame:group_has_uppercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " = UPPER(" .. quoted .. ") AND " ..
      quoted .. " <> LOWER(" .. quoted .. ") THEN 1 ELSE 0 END) = 1"
  end, "has_uppercase", "group_has_uppercase", name)
end

-- Groups text rows and marks groups with lowercase values.
function DataFrame:group_has_lowercase(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " = LOWER(" .. quoted .. ") AND " ..
      quoted .. " <> UPPER(" .. quoted .. ") THEN 1 ELSE 0 END) = 1"
  end, "has_lowercase", "group_has_lowercase", name)
end

-- Groups text rows and marks groups containing ASCII digits.
function DataFrame:group_has_digit(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '[0-9]') THEN 1 ELSE 0 END) = 1"
  end, "has_digit", "group_has_digit", name)
end

-- Groups text rows and marks groups with only ASCII letters.
function DataFrame:group_has_alpha(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Za-z]+$') THEN 1 ELSE 0 END) = 1"
  end, "has_alpha", "group_has_alpha", name)
end

-- Groups text rows and appends the count of exactly empty values.
function DataFrame:group_count_empty_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN " .. quote_identifier(source) ..
      " = '' THEN 1 ELSE 0 END)"
  end, "count_empty_string", "group_count_empty_string", name)
end

-- Groups text rows and appends the count of non-empty values.
function DataFrame:group_count_not_empty_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN " .. quote_identifier(source) ..
      " <> '' THEN 1 ELSE 0 END)"
  end, "count_not_empty_string", "group_count_not_empty_string", name)
end

-- Groups text rows and appends the count of whitespace-only values.
function DataFrame:group_count_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN TRIM(" .. quoted .. ") = '' AND " .. quoted ..
      " <> '' THEN 1 ELSE 0 END)"
  end, "count_whitespace", "group_count_whitespace", name)
end

-- Groups text rows and appends the count of non-whitespace-only values.
function DataFrame:group_count_not_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN NOT (TRIM(" .. quoted .. ") = '' AND " .. quoted ..
      " <> '') THEN 1 ELSE 0 END)"
  end, "count_not_whitespace", "group_count_not_whitespace", name)
end

-- Groups text rows and appends the count of only-letter values.
function DataFrame:group_count_alpha(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Za-z]+$') THEN 1 ELSE 0 END)"
  end, "count_alpha", "group_count_alpha", name)
end

-- Groups text rows and appends the count of letters and digits.
function DataFrame:group_count_alnum(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Za-z0-9]+$') THEN 1 ELSE 0 END)"
  end, "count_alnum", "group_count_alnum", name)
end

-- Groups text rows and appends the count in lower_snake_case.
function DataFrame:group_count_snake_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[a-z][a-z0-9_]*$') THEN 1 ELSE 0 END)"
  end, "count_snake_case", "group_count_snake_case", name)
end

-- Groups text rows and appends the count in lower-kebab-case.
function DataFrame:group_count_kebab_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[a-z][a-z0-9-]*$') THEN 1 ELSE 0 END)"
  end, "count_kebab_case", "group_count_kebab_case", name)
end

-- Groups text rows and appends the count in lowerCamelCase.
function DataFrame:group_count_camel_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[a-z]+([A-Z][a-z0-9]*)*$') THEN 1 ELSE 0 END)"
  end, "count_camel_case", "group_count_camel_case", name)
end

-- Groups text rows and appends the count in PascalCase.
function DataFrame:group_count_pascal_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][A-Za-z0-9]*$') THEN 1 ELSE 0 END)"
  end, "count_pascal_case", "group_count_pascal_case", name)
end

-- Groups text rows and appends the count of printable ASCII values.
function DataFrame:group_count_printable_ascii(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[ -~]+$') THEN 1 ELSE 0 END)"
  end, "count_printable_ascii", "group_count_printable_ascii", name)
end

-- Groups text rows and appends the count in UPPER_SNAKE_CASE.
function DataFrame:group_count_upper_snake_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][A-Z0-9_]*$') THEN 1 ELSE 0 END)"
  end, "count_upper_snake_case", "group_count_upper_snake_case", name)
end

-- Groups text rows and appends the count in UPPER-KEBAB-CASE.
function DataFrame:group_count_upper_kebab_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][A-Z0-9-]*$') THEN 1 ELSE 0 END)"
  end, "count_upper_kebab_case", "group_count_upper_kebab_case", name)
end

-- Groups text rows and appends the count in Title Case words.
function DataFrame:group_count_title_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][a-z]+( [A-Z][a-z]+)*$') THEN 1 ELSE 0 END)"
  end, "count_title_case", "group_count_title_case", name)
end

-- Groups text rows and appends the count in Sentence case words.
function DataFrame:group_count_sentence_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "SUM(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][a-z]*( [a-z]+)*$') THEN 1 ELSE 0 END)"
  end, "count_sentence_case", "group_count_sentence_case", name)
end

-- Groups text rows and marks groups with letters and digits.
function DataFrame:group_has_alnum(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Za-z0-9]+$') THEN 1 ELSE 0 END) = 1"
  end, "has_alnum", "group_has_alnum", name)
end

-- Groups text rows and marks groups in lower_snake_case.
function DataFrame:group_has_snake_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[a-z][a-z0-9_]*$') THEN 1 ELSE 0 END) = 1"
  end, "has_snake_case", "group_has_snake_case", name)
end

-- Groups text rows and marks groups in lower-kebab-case.
function DataFrame:group_has_kebab_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[a-z][a-z0-9-]*$') THEN 1 ELSE 0 END) = 1"
  end, "has_kebab_case", "group_has_kebab_case", name)
end

-- Groups text rows and marks groups in lowerCamelCase.
function DataFrame:group_has_camel_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[a-z]+([A-Z][a-z0-9]*)*$') THEN 1 ELSE 0 END) = 1"
  end, "has_camel_case", "group_has_camel_case", name)
end

-- Groups text rows and marks groups in PascalCase.
function DataFrame:group_has_pascal_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][A-Za-z0-9]*$') THEN 1 ELSE 0 END) = 1"
  end, "has_pascal_case", "group_has_pascal_case", name)
end

-- Groups text rows and marks groups with printable ASCII values.
function DataFrame:group_has_printable_ascii(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[ -~]+$') THEN 1 ELSE 0 END) = 1"
  end, "has_printable_ascii", "group_has_printable_ascii", name)
end

-- Groups text rows and marks groups in UPPER_SNAKE_CASE.
function DataFrame:group_has_upper_snake_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][A-Z0-9_]*$') THEN 1 ELSE 0 END) = 1"
  end, "has_upper_snake_case", "group_has_upper_snake_case", name)
end

-- Groups text rows and marks groups in UPPER-KEBAB-CASE.
function DataFrame:group_has_upper_kebab_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][A-Z0-9-]*$') THEN 1 ELSE 0 END) = 1"
  end, "has_upper_kebab_case", "group_has_upper_kebab_case", name)
end

-- Groups text rows and marks groups in Title Case words.
function DataFrame:group_has_title_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][a-z]+( [A-Z][a-z]+)*$') THEN 1 ELSE 0 END) = 1"
  end, "has_title_case", "group_has_title_case", name)
end

-- Groups text rows and marks groups in Sentence case words.
function DataFrame:group_has_sentence_case(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN REGEXP_LIKE(" .. quote_identifier(source) ..
      ", '^[A-Z][a-z]*( [a-z]+)*$') THEN 1 ELSE 0 END) = 1"
  end, "has_sentence_case", "group_has_sentence_case", name)
end

-- Groups text rows and marks groups with exactly empty values.
function DataFrame:group_has_empty_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN " .. quote_identifier(source) ..
      " = '' THEN 1 ELSE 0 END) = 1"
  end, "has_empty_string", "group_has_empty_string", name)
end

-- Groups text rows and marks groups with non-empty values.
function DataFrame:group_has_not_empty_string(keys, column, name)
  return group_text(self, keys, column, function(source)
    return "MAX(CASE WHEN " .. quote_identifier(source) ..
      " <> '' THEN 1 ELSE 0 END) = 1"
  end, "has_not_empty_string", "group_has_not_empty_string", name)
end

-- Groups text rows and marks groups with whitespace-only values.
function DataFrame:group_has_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN TRIM(" .. quoted .. ") = '' AND " .. quoted ..
      " <> '' THEN 1 ELSE 0 END) = 1"
  end, "has_whitespace", "group_has_whitespace", name)
end

-- Groups text rows and marks groups with non-whitespace-only values.
function DataFrame:group_has_not_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN NOT (TRIM(" .. quoted .. ") = '' AND " .. quoted ..
      " <> '') THEN 1 ELSE 0 END) = 1"
  end, "has_not_whitespace", "group_has_not_whitespace", name)
end

-- Groups text rows and appends the count with leading/trailing whitespace.
function DataFrame:group_count_edge_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " <> TRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END)"
  end, "count_edge_whitespace", "group_count_edge_whitespace", name)
end

-- Groups text rows and marks groups with leading/trailing whitespace.
function DataFrame:group_has_edge_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " <> TRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_edge_whitespace", "group_has_edge_whitespace", name)
end

-- Groups text rows and appends the count without edge whitespace.
function DataFrame:group_count_not_edge_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " = TRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_edge_whitespace", "group_count_not_edge_whitespace", name)
end

-- Groups text rows and marks groups without edge whitespace.
function DataFrame:group_has_not_edge_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " = TRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_edge_whitespace", "group_has_not_edge_whitespace", name)
end

-- Groups text rows and marks groups with leading whitespace.
function DataFrame:group_has_leading_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " <> LTRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_leading_whitespace", "group_has_leading_whitespace", name)
end

-- Groups text rows and marks groups without leading whitespace.
function DataFrame:group_has_not_leading_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " = LTRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_leading_whitespace", "group_has_not_leading_whitespace",
    name)
end

-- Groups text rows and appends the count with leading whitespace.
function DataFrame:group_count_has_leading_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " <> LTRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END)"
  end, "count_has_leading_whitespace", "group_count_has_leading_whitespace",
    name)
end

-- Groups text rows and appends the count without leading whitespace.
function DataFrame:group_count_not_has_leading_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " = LTRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_has_leading_whitespace",
    "group_count_not_has_leading_whitespace", name)
end

-- Groups text rows and marks groups with trailing whitespace.
function DataFrame:group_has_trailing_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " <> RTRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_trailing_whitespace", "group_has_trailing_whitespace", name)
end

-- Groups text rows and appends the count with trailing whitespace.
function DataFrame:group_count_has_trailing_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " <> RTRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END)"
  end, "count_has_trailing_whitespace", "group_count_has_trailing_whitespace",
    name)
end

-- Groups text rows and marks groups without trailing whitespace.
function DataFrame:group_has_not_trailing_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "MAX(CASE WHEN " .. quoted .. " = RTRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END) = 1"
  end, "has_not_trailing_whitespace", "group_has_not_trailing_whitespace",
    name)
end

-- Groups text rows and appends the count without trailing whitespace.
function DataFrame:group_count_not_has_trailing_whitespace(keys, column, name)
  return group_text(self, keys, column, function(source)
    local quoted = quote_identifier(source)
    return "SUM(CASE WHEN " .. quoted .. " = RTRIM(" .. quoted ..
      ") THEN 1 ELSE 0 END)"
  end, "count_not_has_trailing_whitespace",
    "group_count_not_has_trailing_whitespace", name)
end

local function group_value(self, keys, column, function_name, default, label,
    name)
  keys = group_keys(self, keys, label)
  if type(column) ~= "string" or column == "" then
    error(label .. " column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, label)[1]
  name = group_output_name(keys, name, default, label)
  return self:group_by(keys, {
    function_name .. "(" .. quote_identifier(source) .. ") AS " ..
      quote_identifier(name),
  })
end

-- Groups rows and appends the distinct count of one column.
function DataFrame:group_n_unique(keys, column, name)
  keys = group_keys(self, keys, "group_n_unique")
  if type(column) ~= "string" or column == "" then
    error("group_n_unique column must be a non-empty string", 2)
  end
  local source = subset_columns(self, column, "group_n_unique")[1]
  name = group_output_name(keys, name, "n_unique", "group_n_unique")
  return self:group_by(keys, {
    "COUNT(DISTINCT " .. quote_identifier(source) .. ") AS " ..
      quote_identifier(name),
  })
end

-- Groups rows and appends the first value of one column.
function DataFrame:group_first(keys, column, name)
  return group_value(self, keys, column, "FIRST", "first", "group_first",
    name)
end

-- Groups rows and appends the last value of one column.
function DataFrame:group_last(keys, column, name)
  return group_value(self, keys, column, "LAST", "last", "group_last", name)
end

local function group_boolean(self, keys, column, expression, default, label,
    name)
  keys = group_keys(self, keys, label)
  local source = boolean_column_name(self, column, label)
  name = group_output_name(keys, name, default, label)
  return self:group_by(keys, {
    expression(source) .. " AS " .. quote_identifier(name),
  })
end

-- Groups rows and reports whether any bool value is true.
function DataFrame:group_any(keys, column, name)
  return group_boolean(self, keys, column, function(source)
    return "MAX(CASE WHEN " .. quote_identifier(source) ..
      " THEN true ELSE false END)"
  end, "any", "group_any", name)
end

-- Groups rows and reports whether every bool value is true.
function DataFrame:group_all(keys, column, name)
  return group_boolean(self, keys, column, function(source)
    return "MIN(CASE WHEN " .. quote_identifier(source) ..
      " THEN true ELSE false END)"
  end, "all", "group_all", name)
end

-- Groups rows and counts true bool values.
function DataFrame:group_count_true(keys, column, name)
  return group_boolean(self, keys, column, function(source)
    return "SUM(CASE WHEN " .. quote_identifier(source) ..
      " THEN 1 ELSE 0 END)"
  end, "count_true", "group_count_true", name)
end

-- Groups rows and counts false bool values; nulls are not counted.
function DataFrame:group_count_false(keys, column, name)
  return group_boolean(self, keys, column, function(source)
    return "SUM(CASE WHEN " .. quote_identifier(source) ..
      " = false THEN 1 ELSE 0 END)"
  end, "count_false", "group_count_false", name)
end

function DataFrame:group_by(keys, aggregates)
  keys = as_list(keys, "group keys")
  if type(aggregates) ~= "table" or #aggregates == 0 then
    error("group_by aggregates must be a non-empty list of SQL expressions", 2)
  end
  local select = {}
  for _, key in ipairs(keys) do
    select[#select + 1] = quote_identifier(key)
  end
  for _, expression in ipairs(aggregates) do
    if type(expression) ~= "string" or expression == "" then
      error("group_by aggregates must be non-empty SQL expressions", 2)
    end
    select[#select + 1] = expression
  end
  local group = {}
  for index, key in ipairs(keys) do
    group[index] = quote_identifier(key)
  end
  return self:sql("SELECT " .. table.concat(select, ", ") ..
    " FROM df GROUP BY " .. table.concat(group, ", "))
end

function DataFrame:join(other, options)
  local self_ptr = self:_require_open()
  if getmetatable(other) ~= DataFrame then
    error("join expects another DataFrame", 2)
  end
  local other_ptr = other:_require_open()
  if type(options) ~= "table" then
    error("join options must be a table", 2)
  end

  local how = options.how
  if how == nil then
    how = "inner"
  end
  if type(how) ~= "string" or how == "" then
    error("join type is required", 2)
  end
  how = how:lower()
  local valid = { inner=true, left=true, full=true, outer=true, semi=true,
    anti=true, cross=true }
  if not valid[how] then
    error("invalid join type '" .. tostring(options.how) ..
      "'; expected inner, left, full, semi, anti, or cross", 2)
  end

  if how == "cross" then
    if options.on ~= nil or options.left_on ~= nil or
        options.right_on ~= nil then
      error("cross join does not accept keys", 2)
    end
    local nulls_equal = options.nulls_equal
    if nulls_equal == nil then nulls_equal = false end
    if type(nulls_equal) ~= "boolean" then
      error("join nulls_equal must be a boolean", 2)
    end
    local err = ffi.new("char *[1]")
    local pointer = lib.pl_dataframe_join(self_ptr, other_ptr, how, nil, 0,
      nil, 0, nulls_equal and 1 or 0, err)
    return new_frame(pointer, err)
  end

  local left_keys, right_keys
  if options.on ~= nil then
    if options.left_on ~= nil or options.right_on ~= nil then
      error("join accepts either on or left_on/right_on, not both", 2)
    end
    left_keys = key_list(options.on, "join keys")
    right_keys = left_keys
  else
    if options.left_on == nil or options.right_on == nil then
      error("join requires on or both left_on and right_on", 2)
    end
    left_keys = key_list(options.left_on, "left join keys")
    right_keys = key_list(options.right_on, "right join keys")
  end
  if #left_keys ~= #right_keys then
    error(string.format("join key count mismatch: left has %d, right has %d",
      #left_keys, #right_keys), 2)
  end

  local nulls_equal = options.nulls_equal
  if nulls_equal == nil then
    nulls_equal = false
  end
  if type(nulls_equal) ~= "boolean" then
    error("join nulls_equal must be a boolean", 2)
  end

  local left_on = ffi.new("const char *[?]", #left_keys)
  local right_on = ffi.new("const char *[?]", #right_keys)
  for index, key in ipairs(left_keys) do
    left_on[index - 1] = key
  end
  for index, key in ipairs(right_keys) do
    right_on[index - 1] = key
  end

  local err = ffi.new("char *[1]")
  local pointer = lib.pl_dataframe_join(self_ptr, other_ptr, how,
    left_on, #left_keys, right_on, #right_keys,
    nulls_equal and 1 or 0, err)
  return new_frame(pointer, err)
end

local function stack_frames(self, other, method, label)
  if getmetatable(other) ~= DataFrame then
    error(label .. " expects another DataFrame", 2)
  end
  local left = self:_require_open()
  local right = other:_require_open()
  local err = ffi.new("char *[1]")
  local pointer = lib[method](left, right, err)
  return new_frame(pointer, err)
end

-- Appends the rows of another frame below this one.
function DataFrame:concat(other)
  return stack_frames(self, other, "pl_dataframe_vstack", "concat")
end

-- Appends the columns of another frame beside this one.
function DataFrame:hstack(other)
  return stack_frames(self, other, "pl_dataframe_hstack", "hstack")
end

local polars = {
  _VERSION = "0.29.0",
  null = json.null,
  DataFrame = DataFrame,
}

function polars.version()
  return ffi.string(lib.pl_version())
end

local CSV_OPTION_KEYS = {
  delimiter = true,
  header = true,
  quote = true,
  comment = true,
  columns = true,
  rename_columns = true,
  dtypes = true,
  null_values = true,
  skip_rows = true,
  skip_rows_after_header = true,
  n_rows = true,
  encoding = true,
  try_parse_dates = true,
  decimal_comma = true,
  truncate_ragged_lines = true,
  ignore_errors = true,
  raise_if_empty = true,
  infer_schema_length = true,
  low_memory = true,
  rechunk = true,
}

local function csv_byte_option(options, key, default)
  local value = options[key]
  if value == nil then
    return default
  end
  if value == false then
    return ""
  end
  if type(value) ~= "string" then
    error("read_csv " .. key ..
      " must be a one-byte string or false", 3)
  end
  if value == "" then
    return ""
  end
  if #value ~= 1 then
    error("read_csv " .. key .. " must be exactly one byte", 3)
  end
  if value == "\n" or value == "\r" or value == "\0" then
    error("read_csv " .. key .. " byte is not allowed", 3)
  end
  return value
end

local function column_projection(value, label)
  label = label or "read_csv"
  if value == nil then
    return nil
  end
  local columns
  if type(value) == "string" then
    columns = { value }
  elseif type(value) == "table" then
    columns = value
  else
    error(label .. " columns must be a column name or a list of names", 3)
  end
  if #columns == 0 then
    error(label .. " columns must not be empty", 3)
  end
  local seen = {}
  local result = {}
  for index, name in ipairs(columns) do
    if type(name) ~= "string" or name == "" then
      error(label .. " columns entries must be non-empty strings", 3)
    end
    if seen[name] then
      error("duplicate " .. label .. " column '" .. name .. "'", 3)
    end
    seen[name] = true
    result[index] = name
  end
  if #result == 0 then
    error(label .. " columns must not be empty", 3)
  end
  return result
end

local function csv_columns(value)
  return column_projection(value, "read_csv")
end

-- Flattens the `dtypes` map into the ABI's column/dtype string pairs.
-- Sorting by column name keeps error reporting deterministic even though Lua
-- table iteration order is not. Dtype names are validated by the bridge so
-- there is a single alias table.
local function csv_dtypes(value)
  if value == nil then
    return nil, 0
  end
  if type(value) ~= "table" then
    error("read_csv dtypes must be a table of column = dtype pairs", 3)
  end
  local entries = {}
  for column, dtype in pairs(value) do
    if type(column) ~= "string" or column == "" then
      error("read_csv dtypes keys must be non-empty column names", 3)
    end
    if type(dtype) ~= "string" or dtype == "" then
      error("read_csv dtypes values must be non-empty dtype names", 3)
    end
    entries[#entries + 1] = { column, dtype }
  end
  if #entries == 0 then
    error("read_csv dtypes must not be empty", 3)
  end
  table.sort(entries, function(left, right)
    return left[1] < right[1]
  end)
  local flat = {}
  for index, entry in ipairs(entries) do
    flat[index * 2 - 1] = entry[1]
    flat[index * 2] = entry[2]
  end
  return flat, #entries
end

-- Accepts one literal marker shared by every column, a non-empty list of
-- markers for every column, or a table mapping column names to one marker
-- each. Named markers apply only to their column; empty fields remain null in
-- every column. Table shape is strict: a map is never silently treated as
-- an empty list, and list indices cannot be mixed with column keys.
local function csv_null_values(value)
  if value == nil then
    return nil, 0, nil, nil
  end
  if type(value) == "string" then
    if value == "" then
      error("read_csv null_values must not be empty", 3)
    end
    return { value }, 1, nil, nil
  end
  if type(value) ~= "table" then
    error("read_csv null_values must be a non-empty string or a list, " ..
      "or a table of column = marker pairs", 3)
  end
  local array_keys = {}
  local named_keys = {}
  for key in pairs(value) do
    if type(key) == "number" then
      if key < 1 or key % 1 ~= 0 then
        error("read_csv null_values list indices must be positive integers", 3)
      end
      array_keys[#array_keys + 1] = key
    elseif type(key) == "string" then
      named_keys[#named_keys + 1] = key
    else
      error("read_csv null_values keys must be column names or list indices", 3)
    end
  end
  if #array_keys > 0 and #named_keys > 0 then
    error("read_csv null_values must be either a list of markers or a " ..
      "table of column = marker pairs", 3)
  end
  if #named_keys > 0 then
    table.sort(named_keys)
    local columns = {}
    local markers = {}
    for index, column in ipairs(named_keys) do
      if column == "" then
        error("read_csv null_values column names must be non-empty strings", 3)
      end
      local marker = value[column]
      if type(marker) ~= "string" or marker == "" then
        error("read_csv null_values markers must be non-empty strings", 3)
      end
      columns[index] = column
      markers[index] = marker
    end
    return nil, 0, columns, markers
  end
  if #array_keys == 0 then
    error("read_csv null_values must not be empty", 3)
  end
  table.sort(array_keys)
  for index, key in ipairs(array_keys) do
    if key ~= index then
      error("read_csv null_values must be a contiguous list of strings", 3)
    end
  end
  local seen = {}
  local result = {}
  for index = 1, #array_keys do
    local marker = value[index]
    if type(marker) ~= "string" or marker == "" then
      error("read_csv null_values entries must be non-empty strings", 3)
    end
    if seen[marker] then
      error("duplicate read_csv null value '" .. marker .. "'", 3)
    end
    seen[marker] = true
    result[index] = marker
  end
  return result, #result, nil, nil
end

-- Replacement names are positional and replace the leading columns of the
-- frame that would otherwise be returned. Like columns/null_values, the table
-- must be a contiguous list; it is applied after projection and dtype
-- overrides, so it renames the columns the caller actually receives.
local function csv_rename_columns(value)
  if value == nil then
    return nil
  end
  if type(value) ~= "table" then
    error("read_csv rename_columns must be a non-empty list of column names", 3)
  end
  local keys = {}
  for key in pairs(value) do
    if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
      error("read_csv rename_columns must be a non-empty list of column names", 3)
    end
    keys[#keys + 1] = key
  end
  if #keys == 0 then
    error("read_csv rename_columns must not be empty", 3)
  end
  table.sort(keys)
  for index, key in ipairs(keys) do
    if key ~= index then
      error("read_csv rename_columns must be a contiguous list of strings", 3)
    end
  end
  local seen = {}
  local result = {}
  for index = 1, #keys do
    local name = value[index]
    if type(name) ~= "string" or name == "" then
      error("read_csv rename_columns entries must be non-empty strings", 3)
    end
    if seen[name] then
      error("duplicate read_csv column name '" .. name .. "'", 3)
    end
    seen[name] = true
    result[index] = name
  end
  return result
end

-- Strict UTF-8 is the default and matches the pre-encoding behavior. The lossy
-- mode is opt-in because it changes invalid bytes to U+FFFD instead of failing
-- the read; names are matched case-insensitively like dtype aliases.
local function csv_encoding(value)
  if value == nil then
    return nil
  end
  if type(value) ~= "string" then
    error("read_csv encoding must be 'utf8' or 'utf8-lossy'", 3)
  end
  local normalized = value:lower()
  if normalized == "utf8" then
    return "utf8"
  end
  if normalized == "utf8-lossy" then
    return "utf8-lossy"
  end
  error("read_csv encoding must be 'utf8' or 'utf8-lossy'", 3)
end

-- Polars' row window counts are rows, not Lua table indices. For CSV,
-- skip_rows drops rows before the header is parsed; for Parquet it drops
-- leading data rows. In both cases n_rows limits the data rows after the
-- offset. Both are non-negative safe integers, and an absent n_rows becomes
-- the ABI's -1 sentinel for "read every remaining row".
local function row_window(options, label)
  label = label or "read_csv"
  if options == nil then
    return 0, -1, false
  end
  local requested = options.skip_rows ~= nil or options.n_rows ~= nil
  local skip_rows = options.skip_rows
  if skip_rows == nil then skip_rows = 0 end
  if type(skip_rows) ~= "number" or skip_rows < 0 or skip_rows % 1 ~= 0 or
      skip_rows > MAX_SAFE_INTEGER then
    error(label .. " skip_rows must be a non-negative integer", 3)
  end
  local n_rows = options.n_rows
  if n_rows == nil then
    return skip_rows, -1, requested
  end
  if type(n_rows) ~= "number" or n_rows < 0 or n_rows % 1 ~= 0 or
      n_rows > MAX_SAFE_INTEGER then
    error(label .. " n_rows must be a non-negative integer", 3)
  end
  return skip_rows, n_rows, requested
end

local function csv_row_window(options)
  return row_window(options, "read_csv")
end

-- Date inference is opt-in because it changes an ISO-looking string column
-- into a Date/Datetime column and therefore its schema and sorting behavior.
local function csv_try_parse_dates(value)
  if value == nil then
    return false
  end
  if type(value) ~= "boolean" then
    error("read_csv try_parse_dates must be a boolean", 3)
  end
  return value
end

-- Rows after the header are skipped by Polars before n_rows limits the read,
-- so the offset and limit compose without touching the header schema.
local function csv_skip_rows_after_header(options)
  local value = options.skip_rows_after_header
  if value == nil then
    return 0
  end
  if type(value) ~= "number" or value < 0 or value % 1 ~= 0 or
      value > MAX_SAFE_INTEGER then
    error("read_csv skip_rows_after_header must be a non-negative integer", 3)
  end
  return value
end

-- Lenient parsing is opt-in because it changes which rows and values survive
-- a read: ragged rows may be truncated and unparsable values may become null.
local function csv_boolean_option(options, key)
  local value = options[key]
  if value == nil then
    return false
  end
  if type(value) ~= "boolean" then
    error("read_csv " .. key .. " must be a boolean", 3)
  end
  return value
end

-- Polars raises on an empty file with no header by default. The opt-out is
-- explicit because silently returning an empty frame can hide a bad path.
local function csv_raise_if_empty(options)
  local value = options.raise_if_empty
  if value == nil then
    return true
  end
  if type(value) ~= "boolean" then
    error("read_csv raise_if_empty must be a boolean", 3)
  end
  return value
end

-- Polars infers dtypes from the first 100 data rows by default. A non-negative
-- count narrows or widens that window; zero means every column is read as a
-- string. An absent option keeps the default and uses the earlier reader path.
local function csv_infer_schema_length(options)
  local value = options.infer_schema_length
  if value == nil then
    return nil
  end
  if type(value) ~= "number" or value < 0 or value % 1 ~= 0 or
      value > MAX_SAFE_INTEGER then
    error("read_csv infer_schema_length must be a non-negative integer", 3)
  end
  return value
end

local function csv_options(options)
  if options == nil then
    return ",", true, '"', "", nil, nil, 0, nil, 0, 0, -1, false, nil, nil,
      nil, nil, false, false, false, 0, false, true, nil, false, false
  end
  if type(options) ~= "table" then
    error("read_csv options must be a table", 3)
  end
  for key in pairs(options) do
    if not CSV_OPTION_KEYS[key] then
      error("read_csv options: unknown field '" .. tostring(key) .. "'", 3)
    end
  end
  local delimiter = options.delimiter
  if delimiter == nil then delimiter = "," end
  if type(delimiter) ~= "string" then
    error("read_csv delimiter must be a string", 3)
  end
  local header = options.header
  if header == nil then header = true end
  if type(header) ~= "boolean" then
    error("read_csv header must be a boolean", 3)
  end
  local quote = csv_byte_option(options, "quote", '"')
  local comment = csv_byte_option(options, "comment", "")
  local columns = csv_columns(options.columns)
  local rename_columns = csv_rename_columns(options.rename_columns)
  local dtypes, dtype_count = csv_dtypes(options.dtypes)
  local null_values, null_value_count, named_null_columns, named_null_values =
    csv_null_values(options.null_values)
  local skip_rows, n_rows, window_requested = csv_row_window(options)
  local encoding = csv_encoding(options.encoding)
  local try_parse_dates = csv_try_parse_dates(options.try_parse_dates)
  local truncate_ragged_lines =
    csv_boolean_option(options, "truncate_ragged_lines")
  local ignore_errors = csv_boolean_option(options, "ignore_errors")
  local skip_rows_after_header = csv_skip_rows_after_header(options)
  local decimal_comma = csv_boolean_option(options, "decimal_comma")
  local raise_if_empty = csv_raise_if_empty(options)
  local infer_schema_length = csv_infer_schema_length(options)
  local low_memory = csv_boolean_option(options, "low_memory")
  local rechunk = csv_boolean_option(options, "rechunk")
  return delimiter, header, quote, comment, columns, dtypes, dtype_count,
    null_values, null_value_count, skip_rows, n_rows, window_requested,
    rename_columns, encoding, named_null_columns, named_null_values,
    try_parse_dates, truncate_ragged_lines, ignore_errors,
    skip_rows_after_header, decimal_comma, raise_if_empty, infer_schema_length,
    low_memory, rechunk
end

function polars.read_csv(path, options)
  if type(path) ~= "string" or path == "" then
    error("read_csv path must be a non-empty string", 2)
  end
  local delimiter, header, quote, comment, columns, dtypes, dtype_count,
    null_values, null_value_count, skip_rows, n_rows, window_requested,
    rename_columns, encoding, named_null_columns, named_null_values,
    try_parse_dates, truncate_ragged_lines, ignore_errors,
    skip_rows_after_header, decimal_comma, raise_if_empty,
    infer_schema_length, low_memory, rechunk = csv_options(options)
  local err = ffi.new("char *[1]")
  local names
  if columns ~= nil then
    names = ffi.new("const char *[?]", #columns)
    for index, name in ipairs(columns) do
      names[index - 1] = name
    end
  end
  local dtype_pairs
  if dtypes ~= nil then
    dtype_pairs = ffi.new("const char *[?]", #dtypes)
    for index, value in ipairs(dtypes) do
      dtype_pairs[index - 1] = value
    end
  end
  local markers
  if null_values ~= nil then
    markers = ffi.new("const char *[?]", #null_values)
    for index, value in ipairs(null_values) do
      markers[index - 1] = value
    end
  end
  local renames
  if rename_columns ~= nil then
    renames = ffi.new("const char *[?]", #rename_columns)
    for index, value in ipairs(rename_columns) do
      renames[index - 1] = value
    end
  end
  local named_columns
  local named_markers
  if named_null_columns ~= nil then
    named_columns = ffi.new("const char *[?]", #named_null_columns)
    named_markers = ffi.new("const char *[?]", #named_null_values)
    for index, value in ipairs(named_null_columns) do
      named_columns[index - 1] = value
      named_markers[index - 1] = named_null_values[index]
    end
  end
  local pointer
  if low_memory then
    pointer = lib.pl_dataframe_read_csv_low_memory(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, named_columns,
      named_markers, named_null_columns and #named_null_columns or 0,
      skip_rows, skip_rows_after_header, n_rows, renames,
      rename_columns and #rename_columns or 0, encoding,
      try_parse_dates and 1 or 0, decimal_comma and 1 or 0,
      truncate_ragged_lines and 1 or 0, ignore_errors and 1 or 0,
      raise_if_empty and 1 or 0, infer_schema_length or -1, 1, err)
  elseif infer_schema_length ~= nil then
    pointer = lib.pl_dataframe_read_csv_inferred(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, named_columns,
      named_markers, named_null_columns and #named_null_columns or 0,
      skip_rows, skip_rows_after_header, n_rows, renames,
      rename_columns and #rename_columns or 0, encoding,
      try_parse_dates and 1 or 0, decimal_comma and 1 or 0,
      truncate_ragged_lines and 1 or 0, ignore_errors and 1 or 0,
      raise_if_empty and 1 or 0, infer_schema_length, err)
  elseif not raise_if_empty then
    pointer = lib.pl_dataframe_read_csv_empty_policy(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, named_columns,
      named_markers, named_null_columns and #named_null_columns or 0,
      skip_rows, skip_rows_after_header, n_rows, renames,
      rename_columns and #rename_columns or 0, encoding,
      try_parse_dates and 1 or 0, decimal_comma and 1 or 0,
      truncate_ragged_lines and 1 or 0, ignore_errors and 1 or 0,
      0, err)
  elseif skip_rows_after_header > 0 or decimal_comma then
    pointer = lib.pl_dataframe_read_csv_extended(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, named_columns,
      named_markers, named_null_columns and #named_null_columns or 0,
      skip_rows, skip_rows_after_header, n_rows, renames,
      rename_columns and #rename_columns or 0, encoding,
      try_parse_dates and 1 or 0, decimal_comma and 1 or 0,
      truncate_ragged_lines and 1 or 0, ignore_errors and 1 or 0, err)
  elseif truncate_ragged_lines or ignore_errors then
    pointer = lib.pl_dataframe_read_csv_lenient(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, named_columns,
      named_markers, named_null_columns and #named_null_columns or 0,
      skip_rows, n_rows, renames, rename_columns and #rename_columns or 0,
      encoding, try_parse_dates and 1 or 0, truncate_ragged_lines and 1 or 0,
      ignore_errors and 1 or 0, err)
  elseif try_parse_dates then
    pointer = lib.pl_dataframe_read_csv_parsed(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, named_columns,
      named_markers, named_null_columns and #named_null_columns or 0,
      skip_rows, n_rows, renames, rename_columns and #rename_columns or 0,
      encoding, 1, err)
  elseif named_null_columns ~= nil then
    pointer = lib.pl_dataframe_read_csv_named_nulls(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, named_columns, named_markers,
      #named_null_columns, skip_rows, n_rows, renames,
      rename_columns and #rename_columns or 0, encoding, err)
  elseif rename_columns ~= nil then
    pointer = lib.pl_dataframe_read_csv_renamed(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, skip_rows, n_rows,
      renames, #rename_columns, encoding, err)
  elseif encoding ~= nil then
    pointer = lib.pl_dataframe_read_csv_encoded(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, skip_rows, n_rows,
      encoding, err)
  elseif window_requested then
    pointer = lib.pl_dataframe_read_csv_row_window(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, skip_rows, n_rows,
      err)
  elseif null_values ~= nil then
    pointer = lib.pl_dataframe_read_csv_null_values(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, markers, null_value_count, err)
  elseif dtypes ~= nil then
    pointer = lib.pl_dataframe_read_csv_typed(path, delimiter,
      header and 1 or 0, quote, comment, names, names and #columns or 0,
      dtype_pairs, dtype_count, err)
  elseif columns == nil then
    pointer = lib.pl_dataframe_read_csv_ex(path, delimiter,
      header and 1 or 0, quote, comment, err)
  else
    pointer = lib.pl_dataframe_read_csv_projected(path, delimiter,
      header and 1 or 0, quote, comment, names, #columns, err)
  end
  local frame = new_frame(pointer, err)
  if rechunk then
    local compact = frame:rechunk()
    frame:close()
    return compact
  end
  return frame
end

local PARQUET_READ_OPTION_KEYS = {
  columns = true,
  skip_rows = true,
  n_rows = true,
  low_memory = true,
  rechunk = true,
}

local function parquet_read_options(options)
  if options == nil then
    return nil, 0, -1, false, nil, nil
  end
  if type(options) ~= "table" then
    error("read_parquet options must be a table", 3)
  end
  for key in pairs(options) do
    if not PARQUET_READ_OPTION_KEYS[key] then
      error("read_parquet options: unknown field '" .. tostring(key) .. "'", 3)
    end
  end
  local columns = column_projection(options.columns, "read_parquet")
  local skip_rows, n_rows, requested = row_window(options, "read_parquet")
  local low_memory = options.low_memory
  local rechunk = options.rechunk
  if low_memory ~= nil and type(low_memory) ~= "boolean" then
    error("read_parquet low_memory must be a boolean", 3)
  end
  if rechunk ~= nil and type(rechunk) ~= "boolean" then
    error("read_parquet rechunk must be a boolean", 3)
  end
  return columns, skip_rows, n_rows,
    requested or columns ~= nil or low_memory ~= nil or rechunk ~= nil,
    low_memory, rechunk
end

function polars.read_parquet(path, options)
  if type(path) ~= "string" or path == "" then
    error("read_parquet path must be a non-empty string", 2)
  end
  local columns, skip_rows, n_rows, requested, low_memory, rechunk =
    parquet_read_options(options)
  local err = ffi.new("char *[1]")
  local pointer
  if not requested then
    pointer = lib.pl_dataframe_read_parquet(path, err)
  else
    local names
    if columns ~= nil then
      names = ffi.new("const char *[?]", #columns)
      for index, name in ipairs(columns) do
        names[index - 1] = name
      end
    end
    if low_memory ~= nil or rechunk ~= nil then
      pointer = lib.pl_dataframe_read_parquet_full(path, names,
        names and #columns or 0, skip_rows, n_rows,
        low_memory and 1 or 0, rechunk and 1 or 0, err)
    else
      pointer = lib.pl_dataframe_read_parquet_options(path, names,
        names and #columns or 0, skip_rows, n_rows, err)
    end
  end
  return new_frame(pointer, err)
end

local function parquet_metadata_table(path)
  if type(path) ~= "string" or path == "" then
    error("parquet metadata path must be a non-empty string", 3)
  end
  local err = ffi.new("char *[1]")
  local pointer = lib.pl_parquet_metadata_json(path, err)
  local metadata = json.decode(string_result(pointer, err))
  if type(metadata) ~= "table" then
    error("Parquet metadata is not an object", 3)
  end
  return metadata
end

-- Returns Parquet footer metadata as a table.
function polars.parquet_metadata(path)
  return parquet_metadata_table(path)
end

-- Returns the number of rows recorded in a Parquet footer.
function polars.parquet_num_rows(path)
  return parquet_metadata_table(path).num_rows
end

-- Returns the number of row groups recorded in a Parquet footer.
function polars.parquet_num_row_groups(path)
  return parquet_metadata_table(path).num_row_groups
end

-- Returns the writer string recorded in a Parquet footer, or nil.
function polars.parquet_created_by(path)
  local value = parquet_metadata_table(path).created_by
  if value == json.null then
    return nil
  end
  return value
end

-- Returns the file-level key/value metadata table from a Parquet footer.
function polars.parquet_key_value_metadata(path)
  return parquet_metadata_table(path).key_value_metadata
end

-- Returns the top-level column names recorded by Parquet.
function polars.parquet_column_names(path)
  return parquet_metadata_table(path).column_names
end

-- Returns the number of top-level Parquet columns.
function polars.parquet_num_columns(path)
  return parquet_metadata_table(path).num_columns
end

-- Returns the number of physical leaf columns.
function polars.parquet_num_physical_columns(path)
  return parquet_metadata_table(path).num_physical_columns
end

-- Returns physical leaf column names.
function polars.parquet_physical_column_names(path)
  local columns = parquet_metadata_table(path).physical_columns
  local names = {}
  for index, column in ipairs(columns) do
    names[index] = column.name
  end
  return names
end

local function physical_column(path, index, label)
  if type(index) ~= "number" or index % 1 ~= 0 or index < 1 then
    error(label .. " index must be a positive integer", 3)
  end
  local columns = parquet_metadata_table(path).physical_columns
  if index > #columns then
    error(label .. " index is out of range", 3)
  end
  return columns[index]
end

-- Returns the physical type of a 1-based leaf column.
function polars.parquet_physical_column_type(path, index)
  return physical_column(path, index,
    "parquet_physical_column_type").physical_type
end

-- Returns the max definition level of a 1-based leaf column.
function polars.parquet_physical_column_max_definition_level(path, index)
  return physical_column(path, index,
    "parquet_physical_column_max_definition_level").max_definition_level
end

-- Returns the max repetition level of a 1-based leaf column.
function polars.parquet_physical_column_max_repetition_level(path, index)
  return physical_column(path, index,
    "parquet_physical_column_max_repetition_level").max_repetition_level
end

-- Returns per-row-group footer information.
function polars.parquet_row_groups(path)
  return parquet_metadata_table(path).row_groups
end

local function parquet_row_group(path, index, label)
  if type(index) ~= "number" or index % 1 ~= 0 or index < 1 then
    error(label .. " index must be a positive integer", 3)
  end
  local groups = parquet_metadata_table(path).row_groups
  if index > #groups then
    error(label .. " index is out of range", 3)
  end
  return groups[index]
end

-- Returns the row count of a 1-based Parquet row group.
function polars.parquet_row_group_num_rows(path, index)
  return parquet_row_group(path, index, "parquet_row_group_num_rows").num_rows
end

-- Returns the uncompressed byte size of a 1-based Parquet row group.
function polars.parquet_row_group_bytes(path, index)
  return parquet_row_group(path, index, "parquet_row_group_bytes").total_byte_size
end

-- Returns the column count of a 1-based row group.
function polars.parquet_row_group_num_columns(path, index)
  return parquet_row_group(path, index,
    "parquet_row_group_num_columns").num_columns
end

-- Returns the compressed byte size of a 1-based row group.
function polars.parquet_row_group_compressed_bytes(path, index)
  return parquet_row_group(path, index,
    "parquet_row_group_compressed_bytes").compressed_size
end

-- Returns the first byte offset of a 1-based row group.
function polars.parquet_row_group_byte_range_start(path, index)
  return parquet_row_group(path, index,
    "parquet_row_group_byte_range_start").byte_range_start
end

-- Returns the exclusive end byte offset of a 1-based row group.
function polars.parquet_row_group_byte_range_end(path, index)
  return parquet_row_group(path, index,
    "parquet_row_group_byte_range_end").byte_range_end
end

-- Reports whether a 1-based row group records sorting columns.
function polars.parquet_row_group_has_sorting_columns(path, index)
  return parquet_row_group(path, index,
    "parquet_row_group_has_sorting_columns").has_sorting_columns
end

-- Returns per-column chunk footer information for a 1-based row group.
function polars.parquet_column_chunks(path, index)
  return parquet_row_group(path, index, "parquet_column_chunks").column_chunks
end

local function parquet_column_chunk(path, row_group, column, label)
  local group = parquet_row_group(path, row_group, label)
  if type(column) ~= "number" or column % 1 ~= 0 or column < 1 then
    error(label .. " column must be a positive integer", 3)
  end
  local chunks = group.column_chunks
  if column > #chunks then
    error(label .. " column is out of range", 3)
  end
  return chunks[column]
end

-- Returns the value count of a 1-based column chunk.
function polars.parquet_column_chunk_num_values(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_num_values").num_values
end

-- Returns the compressed byte size of a 1-based column chunk.
function polars.parquet_column_chunk_compressed_bytes(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_compressed_bytes").total_compressed_size
end

-- Returns the uncompressed byte size of a 1-based column chunk.
function polars.parquet_column_chunk_uncompressed_bytes(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_uncompressed_bytes").total_uncompressed_size
end

-- Returns the data page offset of a 1-based column chunk.
function polars.parquet_column_chunk_offset(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_offset").data_page_offset
end

-- Reports whether a 1-based column chunk has an index page.
function polars.parquet_column_chunk_has_index_page(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_has_index_page").has_index_page
end

-- Returns the index page offset or null.
function polars.parquet_column_chunk_index_offset(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_index_offset").index_page_offset
end

-- Returns the dictionary page offset or null.
function polars.parquet_column_chunk_dictionary_offset(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_dictionary_offset").dictionary_page_offset
end

-- Reports whether a 1-based column chunk has a dictionary page.
function polars.parquet_column_chunk_has_dictionary_page(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_has_dictionary_page").dictionary_page_offset ~=
    json.null
end

-- Returns the bloom filter offset or null.
function polars.parquet_column_chunk_bloom_filter_offset(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_bloom_filter_offset").bloom_filter_offset
end

-- Returns the compression codec of a 1-based column chunk.
function polars.parquet_column_chunk_compression(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_compression").compression
end

-- Reports whether a 1-based column chunk has a bloom filter.
function polars.parquet_column_chunk_has_bloom_filter(path, row_group, column)
  local chunk = parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_has_bloom_filter")
  return chunk.bloom_filter_offset ~= json.null or
    chunk.bloom_filter_length ~= json.null
end

-- Returns the bloom filter length or null.
function polars.parquet_column_chunk_bloom_filter_length(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_bloom_filter_length").bloom_filter_length
end

-- Returns the offset index offset or null.
function polars.parquet_column_chunk_offset_index_offset(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_offset_index_offset").offset_index_offset
end

-- Returns the column index offset or null.
function polars.parquet_column_chunk_column_index_offset(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_column_index_offset").column_index_offset
end

-- Reports whether a 1-based column chunk has an offset index.
function polars.parquet_column_chunk_has_offset_index(path, row_group, column)
  local chunk = parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_has_offset_index")
  return chunk.offset_index_offset ~= json.null or
    chunk.offset_index_length ~= json.null
end

-- Returns the offset-index length or null.
function polars.parquet_column_chunk_offset_index_length(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_offset_index_length").offset_index_length
end

-- Returns the column-index length or null.
function polars.parquet_column_chunk_column_index_length(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_column_index_length").column_index_length
end

-- Returns the first file offset of a 1-based column chunk.
function polars.parquet_column_chunk_byte_range_start(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_byte_range_start").byte_range_start
end

-- Returns the exclusive end file offset of a 1-based column chunk.
function polars.parquet_column_chunk_byte_range_end(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_byte_range_end").byte_range_end
end

-- Returns a statistics summary for a 1-based column chunk.
function polars.parquet_column_chunk_statistics(path, row_group, column)
  local chunk = parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_statistics")
  return {
    has_statistics = chunk.has_statistics,
    null_count = chunk.null_count,
    distinct_count = chunk.distinct_count,
    has_min_max = chunk.has_min_max,
    min_max_exact = chunk.min_max_exact,
  }
end

-- Reports whether a 1-based column chunk has footer statistics.
function polars.parquet_column_chunk_has_statistics(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_has_statistics").has_statistics
end

-- Returns the statistics null count or null.
function polars.parquet_column_chunk_null_count(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_null_count").null_count
end

-- Returns the statistics distinct count or null.
function polars.parquet_column_chunk_distinct_count(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_distinct_count").distinct_count
end

-- Reports whether a 1-based column chunk records min/max bounds.
function polars.parquet_column_chunk_has_min_max(path, row_group, column)
  return parquet_column_chunk(path, row_group, column,
    "parquet_column_chunk_has_min_max").has_min_max
end

local JSON_READ_OPTION_KEYS = {
  format = true,
  columns = true,
  infer_schema_length = true,
  ignore_errors = true,
}

local function read_json_options(options)
  if options == nil then
    return "array", nil, nil, false
  end
  if type(options) ~= "table" then
    error("read_json options must be a table", 3)
  end
  for key in pairs(options) do
    if not JSON_READ_OPTION_KEYS[key] then
      error("read_json options: unknown field '" .. tostring(key) .. "'", 3)
    end
  end
  local infer_schema_length = options.infer_schema_length
  if infer_schema_length ~= nil and
      (type(infer_schema_length) ~= "number" or infer_schema_length < 0 or
        infer_schema_length % 1 ~= 0 or
        infer_schema_length > MAX_SAFE_INTEGER) then
    error("read_json infer_schema_length must be a non-negative integer", 3)
  end
  local ignore_errors = options.ignore_errors
  if ignore_errors ~= nil and type(ignore_errors) ~= "boolean" then
    error("read_json ignore_errors must be a boolean", 3)
  end
  return json_format(options.format, "read_json"),
    column_projection(options.columns, "read_json"),
    infer_schema_length,
    ignore_errors == true
end

function polars.read_json(path, options)
  if type(path) ~= "string" or path == "" then
    error("read_json path must be a non-empty string", 2)
  end
  local format, columns, infer_schema_length, ignore_errors =
    read_json_options(options)
  local err = ffi.new("char *[1]")
  local names
  if columns ~= nil then
    names = ffi.new("const char *[?]", #columns)
    for index, name in ipairs(columns) do
      names[index - 1] = name
    end
  end
  local pointer
  if ignore_errors then
    pointer = lib.pl_dataframe_read_json_full(path,
      format == "lines" and 1 or 0, names, names and #columns or 0,
      infer_schema_length or -1, 1, err)
  elseif infer_schema_length ~= nil then
    pointer = lib.pl_dataframe_read_json_inferred(path,
      format == "lines" and 1 or 0, names, names and #columns or 0,
      infer_schema_length, err)
  else
    pointer = lib.pl_dataframe_read_json(path,
      format == "lines" and 1 or 0, names, names and #columns or 0, err)
  end
  return new_frame(pointer, err)
end

return polars
