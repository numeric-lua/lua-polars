--
-- Dependency-free lua-polars test suite.
--
local script = arg and arg[0] or "tests/run.lua"
local root = script:match("^(.*)[/\\]tests[/\\][^/\\]+$") or "."
if root == "" then root = "." end
package.path = root .. "/?.lua;" .. root .. "/?/init.lua;" .. package.path

local polars = require("polars")
local fixture = root .. "/tests/fixtures/sample.csv"

local passed, failed = 0, 0
local failures = {}
local current = "?"

local function test(name, fn)
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
    io.write(".")
  else
    failed = failed + 1
    failures[#failures + 1] = string.format("[%s] %s\n  %s", current, name,
      tostring(err))
    io.write("F")
  end
  io.flush()
end

local function eq(actual, expected, label)
  if actual ~= expected then
    error(string.format("%s: expected %s, got %s", label or "value",
      tostring(expected), tostring(actual)), 2)
  end
end

local function truthy(value, label)
  if not value then
    error((label or "value") .. " should be truthy", 2)
  end
end

local function find_row(rows, fields)
  for _, row in ipairs(rows) do
    local matches = true
    for field, value in pairs(fields) do
      if row[field] ~= value then
        matches = false
        break
      end
    end
    if matches then
      return row
    end
  end
  error("no row matched the requested fields", 2)
end

local function temp_path(suffix)
  local path = os.tmpname()
  os.remove(path)
  return path .. (suffix or "")
end

local temp_files = {}
local function new_temp_path(suffix)
  local path = temp_path(suffix)
  temp_files[#temp_files + 1] = path
  return path
end

local function cleanup_temp_files()
  for _, path in ipairs(temp_files) do
    os.remove(path)
  end
  temp_files = {}
end

local function read_file(path)
  local file = assert(io.open(path, "rb"))
  local data = file:read("*a")
  file:close()
  return data
end

current = "module"
test("version is exposed", function()
  eq(polars.version(), "0.29.0")
end)
test("package version", function()
  eq(polars._VERSION, "0.29.0")
end)

current = "csv"
test("reads a CSV file", function()
  local df = polars.read_csv(fixture)
  local rows, cols = df:shape()
  eq(rows, 5)
  eq(cols, 4)
  df:close()
end)
test("schema lists columns and dtypes", function()
  local df = polars.read_csv(fixture)
  local schema = df:schema()
  eq(schema.name, "str")
  eq(schema.score, "i64")
  eq(schema.active, "bool")
  df:close()
end)
test("head limits rows", function()
  local df = polars.read_csv(fixture):head(2)
  local rows = df:shape()
  eq(rows, 2)
  df:close()
end)
test("tail limits rows from the end", function()
  local df = polars.read_csv(fixture)
  local tail = df:tail(2)
  eq(tail:shape(), 2)
  eq(table.concat(tail:columns(), ","), table.concat(df:columns(), ","))
  local rows = tail:to_table()
  eq(rows[1].name, "duda")
  eq(rows[1].score, 5)
  eq(rows[2].name, "eva")
  eq(rows[2].score, 9)
  tail:close()

  local default = df:tail()
  eq(default:shape(), 5)
  default:close()
  local empty = df:tail(0)
  eq(empty:shape(), 0)
  eq(#empty:columns(), 4)
  empty:close()
  local over = df:tail(100)
  eq(over:shape(), 5)
  over:close()
  df:close()
end)
test("slice returns a row window and supports negative offsets", function()
  local df = polars.read_csv(fixture)
  local window = df:slice(1, 2)
  eq(window:shape(), 2)
  local rows = window:to_table()
  eq(rows[1].name, "bia")
  eq(rows[1].score, 7)
  eq(rows[2].name, "caio")
  eq(rows[2].score, 12)
  window:close()

  local from_end = df:slice(-2, 2)
  eq(from_end:shape(), 2)
  rows = from_end:to_table()
  eq(rows[1].name, "duda")
  eq(rows[2].name, "eva")
  from_end:close()

  local empty = df:slice(0, 0)
  eq(empty:shape(), 0)
  eq(#empty:columns(), 4)
  empty:close()
  local past = df:slice(100, 2)
  eq(past:shape(), 0)
  eq(#past:columns(), 4)
  past:close()
  df:close()
end)
test("tail and slice reject invalid counts", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { "tail", -1, "tail count" },
    { "tail", 1.5, "tail count" },
    { "tail", "2", "tail count" },
    { "tail", true, "tail count" },
    { "tail", math.huge, "tail count" },
    { "tail", 2 ^ 53, "tail count" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df[case[1]](df, case[2]) end)
    eq(ok, false, "invalid " .. case[1] .. " count accepted")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  local offset_cases = {
    { 1.5, 1, "offset" },
    { "0", 1, "offset" },
    { 0, -1, "length" },
    { 0, 1.5, "length" },
    { 0, "1", "length" },
    { 0, math.huge, "length" },
    { 0, 2 ^ 53, "length" },
  }
  for _, case in ipairs(offset_cases) do
    local ok, err = pcall(function()
      df:slice(case[1], case[2])
    end)
    eq(ok, false, "invalid slice arguments accepted")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:tail(1) end)
  eq(ok, false, "closed tail accepted")
  truthy(tostring(err):find("closed", 1, true), "closed tail error")
end)
test("with_row_index prepends a zero-based index column", function()
  local df = polars.read_csv(fixture)
  local indexed = df:with_row_index("row")
  eq(indexed:shape(), 5)
  eq(table.concat(indexed:columns(), ","),
    "row,name,team,score,active")
  local rows = indexed:to_table()
  eq(rows[1].row, 0)
  eq(rows[1].name, "ana")
  eq(rows[5].row, 4)
  eq(rows[5].name, "eva")
  indexed:close()

  local default = df:with_row_index()
  eq(default:columns()[1], "index")
  eq(default:to_table()[1].index, 0)
  default:close()
  df:close()
end)
test("with_row_index honors an offset and composes with a row window", function()
  local df = polars.read_csv(fixture)
  local indexed = df:with_row_index("row", 10)
  local rows = indexed:to_table()
  eq(rows[1].row, 10)
  eq(rows[5].row, 14)
  local windowed = indexed:slice(2, 2)
  eq(windowed:shape(), 2)
  rows = windowed:to_table()
  eq(rows[1].row, 12)
  eq(rows[1].name, "caio")
  eq(rows[2].row, 13)
  windowed:close()
  indexed:close()
  df:close()
end)
test("with_row_index rejects invalid names, offsets, and collisions", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { "", 0, "name" },
    { 42, 0, "name" },
    { "row", -1, "offset" },
    { "row", 1.5, "offset" },
    { "row", "1", "offset" },
    { "row", true, "offset" },
    { "row", math.huge, "offset" },
    { "row", 2 ^ 53, "offset" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function()
      df:with_row_index(case[1], case[2])
    end)
    eq(ok, false, "invalid with_row_index arguments accepted")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  local ok, err = pcall(function() df:with_row_index("name") end)
  eq(ok, false, "colliding row-index name accepted")
  truthy(tostring(err):lower():find("name", 1, true),
    "row-index collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:with_row_index("row") end)
  eq(ok, false, "closed with_row_index accepted")
  truthy(tostring(err):find("closed", 1, true), "closed with_row_index error")
end)
local semicolon_fixture = root .. "/tests/fixtures/semicolon.csv"
local pipe_fixture = root .. "/tests/fixtures/pipe_no_header.csv"
local null_fixture = root .. "/tests/fixtures/null_values.csv"
test("reads a CSV with a custom delimiter", function()
  local df = polars.read_csv(semicolon_fixture, { delimiter = ";" })
  eq(df:shape(), 5)
  eq(table.concat(df:columns(), ","), "name,team,score,active")
  local rows = df:to_table()
  eq(rows[1].name, "ana")
  eq(rows[1].score, 10)
  eq(rows[5].team, "red")
  df:close()
end)
test("reads a headerless CSV with generated column names", function()
  local df = polars.read_csv(fixture, { header = false })
  local rows, cols = df:shape()
  eq(rows, 6)
  eq(cols, 4)
  eq(table.concat(df:columns(), ","), "column_1,column_2,column_3,column_4")
  local table_rows = df:to_table()
  eq(table_rows[1].column_1, "name")
  eq(table_rows[1].column_2, "team")
  eq(table_rows[2].column_1, "ana")
  eq(table_rows[2].column_2, "red")
  df:close()
  local headed = polars.read_csv(fixture, { header = true })
  eq(headed:shape(), 5)
  headed:close()
end)
test("custom delimiter and header options combine", function()
  local df = polars.read_csv(pipe_fixture, { delimiter = "|", header = false })
  local rows, cols = df:shape()
  eq(rows, 3)
  eq(cols, 3)
  local schema = df:schema()
  eq(schema.column_1, "i64")
  eq(schema.column_2, "str")
  eq(schema.column_3, "i64")
  local table_rows = df:to_table()
  eq(table_rows[1].column_1, 1)
  eq(table_rows[1].column_2, "ana")
  eq(table_rows[1].column_3, 10)
  eq(table_rows[3].column_2, "caio")
  df:close()
end)
local single_quote_fixture = root .. "/tests/fixtures/single_quote.csv"
local commented_fixture = root .. "/tests/fixtures/commented.csv"
local quoted_literal_fixture = root .. "/tests/fixtures/quoted_literal.csv"
local quoted_comments_fixture = root .. "/tests/fixtures/quoted_comments.txt"
local comment_rows_fixture = root .. "/tests/fixtures/comment_rows.csv"
local ragged_quoted_fixture = root .. "/tests/fixtures/ragged_quoted.csv"

test("reads a CSV with a custom quote character", function()
  local df = polars.read_csv(single_quote_fixture, { quote = "'" })
  local rows, cols = df:shape()
  eq(rows, 3)
  eq(cols, 3)
  local table_rows = df:to_table()
  eq(table_rows[1].note, "hello, world")
  eq(table_rows[2].note, "say 'hi'")
  eq(table_rows[3].note, polars.null)
  eq(table_rows[2].score, 20)
  df:close()
end)
test("disables quote parsing with quote = false", function()
  local quoted = polars.read_csv(quoted_literal_fixture)
  eq(quoted:to_table()[1].note, "hello")
  quoted:close()
  local literal = polars.read_csv(quoted_literal_fixture, { quote = false })
  local table_rows = literal:to_table()
  eq(table_rows[1].note, '"hello"')
  eq(table_rows[2].note, '"hi"')
  literal:close()
end)
test("skips comment lines with a custom comment prefix", function()
  local df = polars.read_csv(commented_fixture, { comment = "#" })
  local rows, cols = df:shape()
  eq(rows, 2)
  eq(cols, 3)
  eq(table.concat(df:columns(), ","), "name,team,score")
  local table_rows = df:to_table()
  eq(table_rows[1].name, "ana")
  eq(table_rows[2].team, "blue")
  df:close()
end)
test("combines quote, comment, delimiter, and header options", function()
  local df = polars.read_csv(quoted_comments_fixture, {
    delimiter = "|",
    header = false,
    quote = "'",
    comment = "#",
  })
  local rows, cols = df:shape()
  eq(rows, 2)
  eq(cols, 3)
  eq(table.concat(df:columns(), ","), "column_1,column_2,column_3")
  local table_rows = df:to_table()
  eq(table_rows[1].column_2, "ana, a")
  eq(table_rows[2].column_2, "bia")
  eq(table_rows[2].column_3, 20)
  df:close()
end)
test("comment = false keeps comment-looking rows as data", function()
  local data = polars.read_csv(comment_rows_fixture, { comment = false })
  local rows, cols = data:shape()
  eq(rows, 2)
  eq(cols, 3)
  eq(data:to_table()[1].name, "#skip")
  data:close()
  local skipped = polars.read_csv(comment_rows_fixture, { comment = "#" })
  eq(skipped:shape(), 1)
  eq(skipped:to_table()[1].name, "ana")
  skipped:close()
end)
test("malformed CSV still errors with quote and comment options", function()
  local ok, err = pcall(polars.read_csv, ragged_quoted_fixture, {
    quote = "'",
    comment = "#",
  })
  eq(ok, false, "ragged CSV with options accepted")
  truthy(tostring(err):find("fields", 1, true) or
    tostring(err):find("CSV", 1, true), "CSV parse error: " .. tostring(err))
end)
test("projects selected CSV columns in requested order", function()
  local df = polars.read_csv(fixture, { columns = { "score", "name" } })
  local rows, cols = df:shape()
  eq(rows, 5)
  eq(cols, 2)
  eq(table.concat(df:columns(), ","), "score,name")
  local table_rows = df:to_table()
  eq(table_rows[1].score, 10)
  eq(table_rows[1].name, "ana")
  eq(table_rows[1].team, nil)
  eq(table_rows[5].score, 9)
  df:close()
end)
test("accepts a single projected column name", function()
  local df = polars.read_csv(fixture, { columns = "name" })
  eq(df:shape(), 5)
  eq(table.concat(df:columns(), ","), "name")
  eq(df:to_table()[5].name, "eva")
  df:close()
end)
test("projection combines with headerless and delimiter options", function()
  local df = polars.read_csv(pipe_fixture, {
    delimiter = "|",
    header = false,
    columns = { "column_3", "column_1" },
  })
  eq(df:shape(), 3)
  eq(table.concat(df:columns(), ","), "column_3,column_1")
  local table_rows = df:to_table()
  eq(table_rows[1].column_1, 1)
  eq(table_rows[1].column_3, 10)
  eq(table_rows[3].column_3, 30)
  df:close()
end)
test("projection combines with quote and comment options", function()
  local df = polars.read_csv(quoted_comments_fixture, {
    delimiter = "|",
    header = false,
    quote = "'",
    comment = "#",
    columns = { "column_3", "column_2" },
  })
  eq(df:shape(), 2)
  eq(table.concat(df:columns(), ","), "column_3,column_2")
  local table_rows = df:to_table()
  eq(table_rows[1].column_2, "ana, a")
  eq(table_rows[2].column_3, 20)
  df:close()
end)
test("projecting every column matches the full frame", function()
  local full = polars.read_csv(fixture)
  local projected = polars.read_csv(fixture, { columns = full:columns() })
  eq(projected:shape(), full:shape())
  eq(table.concat(projected:columns(), ","),
    table.concat(full:columns(), ","))
  eq(projected:to_table()[1].name, full:to_table()[1].name)
  projected:close()
  full:close()
end)
test("projection rejects unknown and duplicate columns", function()
  local ok, err = pcall(polars.read_csv, fixture, { columns = { "nope" } })
  eq(ok, false, "unknown projected column accepted")
  truthy(tostring(err):find("nope", 1, true),
    "unknown projected column error: " .. tostring(err))
  ok, err = pcall(polars.read_csv, fixture, { columns = { "name", "name" } })
  eq(ok, false, "duplicate projected column accepted")
  truthy(tostring(err):find("duplicate", 1, true),
    "duplicate projected column error: " .. tostring(err))
end)
test("dtype override changes the inferred schema and values", function()
  local numeric = polars.read_csv(fixture, { dtypes = { score = "f64" } })
  local schema = numeric:schema()
  eq(schema.score, "f64")
  eq(schema.name, "str")
  eq(schema.active, "bool")
  eq(numeric:to_table()[1].score, 10)
  numeric:close()
  local text = polars.read_csv(fixture, { dtypes = { score = "str" } })
  eq(text:schema().score, "str")
  eq(text:to_table()[1].score, "10")
  eq(text:to_table()[5].score, "9")
  text:close()
end)
test("dtype override accepts aliases and integer widths", function()
  local df = polars.read_csv(fixture, {
    dtypes = { score = "UINT32", active = "Boolean" },
  })
  local schema = df:schema()
  eq(schema.score, "u32")
  eq(schema.active, "bool")
  eq(df:to_table()[1].active, true)
  df:close()
end)
test("dtype override combines with projection and headerless input", function()
  local projected = polars.read_csv(fixture, {
    columns = { "score", "name" },
    dtypes = { score = "f32" },
  })
  eq(table.concat(projected:columns(), ","), "score,name")
  eq(projected:schema().score, "f32")
  eq(projected:schema().name, "str")
  eq(projected:to_table()[1].score, 10)
  projected:close()

  local headerless = polars.read_csv(pipe_fixture, {
    delimiter = "|",
    header = false,
    dtypes = { column_1 = "str", column_3 = "f32" },
  })
  local schema = headerless:schema()
  eq(schema.column_1, "str")
  eq(schema.column_2, "str")
  eq(schema.column_3, "f32")
  local rows = headerless:to_table()
  eq(rows[1].column_1, "1")
  eq(rows[1].column_3, 10)
  eq(rows[3].column_3, 30)
  headerless:close()
end)
test("dtype override combines with quote and comment options", function()
  local df = polars.read_csv(quoted_comments_fixture, {
    delimiter = "|",
    header = false,
    quote = "'",
    comment = "#",
    dtypes = { column_3 = "f64" },
  })
  eq(df:shape(), 2)
  eq(df:schema().column_3, "f64")
  local rows = df:to_table()
  eq(rows[1].column_2, "ana, a")
  eq(rows[2].column_3, 20)
  df:close()
end)
test("dtype override rejects invalid values", function()
  local cases = {
    { { dtypes = 42 }, "dtypes must be" },
    { { dtypes = {} }, "must not be empty" },
    { { dtypes = { [1] = "f64" } }, "keys must be" },
    { { dtypes = { score = 42 } }, "values must be" },
    { { dtypes = { score = "" } }, "values must be" },
    { { dtypes = { score = "decimal" } }, "unsupported CSV dtype" },
    { { dtypes = { score = "date" } }, "unsupported CSV dtype" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(polars.read_csv, fixture, case[1])
    eq(ok, false, "invalid dtype options accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
end)
test("dtype override rejects unknown columns and unparsable values", function()
  local ok, err = pcall(polars.read_csv, fixture, { dtypes = { missing = "f64" } })
  eq(ok, false, "dtype override for a missing column accepted")
  truthy(tostring(err):find("not a column in the file", 1, true),
    "missing dtype column error: " .. tostring(err))

  ok, err = pcall(polars.read_csv, fixture, {
    columns = { "name" },
    dtypes = { score = "f64" },
  })
  eq(ok, false, "dtype override outside the projection accepted")
  truthy(tostring(err):find("not in the projection", 1, true),
    "unprojected dtype column error: " .. tostring(err))

  ok, err = pcall(polars.read_csv, fixture, { dtypes = { name = "i64" } })
  eq(ok, false, "unparsable dtype override accepted")
  truthy(tostring(err):find("parse", 1, true) or
    tostring(err):find("conversion", 1, true),
    "dtype parse error: " .. tostring(err))
end)
test("null_values marks matching fields null", function()
  local default = polars.read_csv(null_fixture)
  local default_rows = default:to_table()
  eq(default_rows[1].note, "NA")
  eq(default_rows[3].note, polars.null)
  default:close()

  local df = polars.read_csv(null_fixture, { null_values = "NA" })
  eq(df:schema().note, "str")
  local rows = df:to_table()
  eq(rows[1].note, polars.null)
  eq(rows[2].note, "missing")
  eq(rows[3].note, polars.null)
  eq(rows[4].note, "N/A")
  eq(rows[5].note, "ok")
  df:close()
end)
test("null_values accepts multiple markers", function()
  local df = polars.read_csv(null_fixture, {
    null_values = { "NA", "missing", "N/A" },
  })
  local rows = df:to_table()
  eq(rows[1].note, polars.null)
  eq(rows[2].note, polars.null)
  eq(rows[3].note, polars.null)
  eq(rows[4].note, polars.null)
  eq(rows[5].note, "ok")
  df:close()

  local single = polars.read_csv(null_fixture, { null_values = { "NA" } })
  eq(single:to_table()[1].note, polars.null)
  eq(single:to_table()[2].note, "missing")
  single:close()
end)
test("per-column null_values mark only their column", function()
  local df = polars.read_csv(null_fixture, {
    null_values = { note = "NA" },
  })
  eq(df:schema().note, "str")
  local rows = df:to_table()
  eq(rows[1].note, polars.null)
  eq(rows[1].name, "ana")
  eq(rows[2].note, "missing")
  eq(rows[3].note, polars.null)
  eq(rows[4].note, "N/A")
  eq(rows[5].note, "ok")
  df:close()

  local scoped = polars.read_csv(null_fixture, {
    null_values = { name = "NA" },
  })
  rows = scoped:to_table()
  eq(rows[1].name, "ana")
  eq(rows[1].note, "NA")
  eq(scoped:schema().note, "str")
  scoped:close()
end)
test("per-column null_values combine with projection, dtypes, renames, and row windows", function()
  local df = polars.read_csv(null_fixture, {
    columns = { "score", "note" },
    dtypes = { score = "f64" },
    null_values = { score = "9", note = "NA" },
    n_rows = 5,
    rename_columns = { "points", "label" },
  })
  eq(df:shape(), 5)
  eq(table.concat(df:columns(), ","), "points,label")
  eq(df:schema().points, "f64")
  local rows = df:to_table()
  eq(rows[1].label, polars.null)
  eq(rows[1].points, 10)
  eq(rows[2].label, "missing")
  eq(rows[3].label, polars.null)
  eq(rows[4].label, "N/A")
  eq(rows[5].label, "ok")
  eq(rows[5].points, polars.null)
  df:close()
end)
test("per-column null_values combine with lossy decoding", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "wb"))
  file:write("id,note,score\n1,caf\233,10\n2,NA,20\n3,ok,NA\n")
  file:close()
  local df = polars.read_csv(path, {
    encoding = "utf8-lossy",
    null_values = { note = "NA" },
  })
  eq(df:shape(), 3)
  local rows = df:to_table()
  eq(rows[1].note, "caf\239\191\189")
  eq(rows[2].note, polars.null)
  eq(rows[3].note, "ok")
  eq(rows[3].score, "NA")
  df:close()
end)
test("per-column null_values reject malformed maps and unknown columns", function()
  local cases = {
    { { [1] = "NA", note = "NA" }, "either a list of markers or a table" },
    { { [0] = "NA" }, "positive integers" },
    { { [1.5] = "NA" }, "positive integers" },
    { { [true] = "NA" }, "keys must be column names or list indices" },
    { { [""] = "NA" }, "column names must be non-empty strings" },
    { { note = 42 }, "markers must be non-empty strings" },
    { { note = "" }, "markers must be non-empty strings" },
    { { note = { "NA" } }, "markers must be non-empty strings" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(polars.read_csv, null_fixture, { null_values = case[1] })
    eq(ok, false, "invalid named null_values accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end

  local ok, err = pcall(polars.read_csv, null_fixture, {
    columns = { "score" },
    null_values = { note = "NA" },
  })
  eq(ok, false, "null marker outside the projection accepted")
  truthy(tostring(err):find("not in the projection", 1, true),
    "projected null marker error: " .. tostring(err))

  ok, err = pcall(polars.read_csv, null_fixture, {
    null_values = { nope = "NA" },
  })
  eq(ok, false, "null marker for an unknown column accepted")
  truthy(tostring(err):find("unable to find column", 1, true),
    "unknown null marker error: " .. tostring(err))
end)
test("null_values combines with projection and dtype overrides", function()
  local df = polars.read_csv(null_fixture, {
    columns = { "score", "note" },
    dtypes = { score = "f64" },
    null_values = { "NA", "9" },
  })
  eq(table.concat(df:columns(), ","), "score,note")
  eq(df:schema().score, "f64")
  local rows = df:to_table()
  eq(rows[1].score, 10)
  eq(rows[1].note, polars.null)
  eq(rows[5].score, polars.null)
  eq(rows[5].note, "ok")
  df:close()
end)
test("null_values combines with quote, comment, delimiter, and headerless input", function()
  local path = new_temp_path(".txt")
  local file = assert(io.open(path, "w"))
  file:write("# comment\n1|'NA'|10\n# skip\n2|'bia'|20\n3|'say | hi'|30\n")
  file:close()
  local df = polars.read_csv(path, {
    delimiter = "|",
    header = false,
    quote = "'",
    comment = "#",
    null_values = "NA",
  })
  eq(df:shape(), 3)
  local rows = df:to_table()
  eq(rows[1].column_1, 1)
  eq(rows[1].column_2, polars.null)
  eq(rows[2].column_2, "bia")
  eq(rows[3].column_2, "say | hi")
  df:close()
end)
test("null_values rejects invalid values", function()
  local cases = {
    { 42, "null_values must be a non-empty string or a list" },
    { true, "null_values must be a non-empty string or a list" },
    { "", "null_values must not be empty" },
    { {}, "null_values must not be empty" },
    { { [1] = "NA", [3] = "missing" }, "contiguous list" },
    { { 42 }, "entries must be non-empty strings" },
    { { "" }, "entries must be non-empty strings" },
    { { "NA", "" }, "entries must be non-empty strings" },
    { { "NA", "NA" }, "duplicate read_csv null value 'NA'" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(polars.read_csv, null_fixture, { null_values = case[1] })
    eq(ok, false, "invalid null_values accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
end)
test("skip_rows skips leading rows before the header", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("preamble row\nname,team,score\nana,red,10\nbia,blue,20\n" ..
    "caio,red,30\n")
  file:close()
  local df = polars.read_csv(path, { skip_rows = 1 })
  eq(df:shape(), 3)
  eq(table.concat(df:columns(), ","), "name,team,score")
  local rows = df:to_table()
  eq(rows[1].name, "ana")
  eq(rows[1].score, 10)
  eq(rows[2].team, "blue")
  eq(rows[3].score, 30)
  df:close()
end)
test("n_rows limits rows and preserves the inferred schema", function()
  local full = polars.read_csv(fixture)
  local df = polars.read_csv(fixture, { n_rows = 2 })
  eq(df:shape(), 2)
  eq(table.concat(df:columns(), ","), table.concat(full:columns(), ","))
  local schema = df:schema()
  for name, dtype in pairs(full:schema()) do
    eq(schema[name], dtype, "schema." .. name)
  end
  local rows = df:to_table()
  eq(rows[1].name, "ana")
  eq(rows[1].score, 10)
  eq(rows[2].name, "bia")
  eq(rows[2].score, 7)
  full:close()
  df:close()
end)
test("row window handles empty and past-end ranges", function()
  local empty = polars.read_csv(fixture, { n_rows = 0 })
  eq(empty:shape(), 0)
  eq(table.concat(empty:columns(), ","), "name,team,score,active")
  eq(empty:schema().score, "i64")
  empty:close()

  local over = polars.read_csv(fixture, { skip_rows = 0, n_rows = 100 })
  eq(over:shape(), 5)
  over:close()

  -- The last row becomes the header, so no data rows remain.
  local past = polars.read_csv(fixture, { skip_rows = 5 })
  eq(past:shape(), 0)
  eq(table.concat(past:columns(), ","), "eva,red,9,false")
  past:close()
end)
test("row window combines with headerless input", function()
  local df = polars.read_csv(fixture, {
    header = false,
    skip_rows = 2,
    n_rows = 2,
  })
  eq(df:shape(), 2)
  eq(table.concat(df:columns(), ","), "column_1,column_2,column_3,column_4")
  local rows = df:to_table()
  eq(rows[1].column_1, "bia")
  eq(rows[1].column_3, 7)
  eq(rows[2].column_1, "caio")
  eq(rows[2].column_3, 12)
  df:close()
end)
test("row window combines with projection, dtype overrides, and null markers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("metadata\nid,name,note,score\n1,ana,NA,10\n2,bia,missing,20\n" ..
    "3,caio,,30\n4,duda,N/A,40\n")
  file:close()
  local df = polars.read_csv(path, {
    skip_rows = 1,
    n_rows = 3,
    columns = { "score", "note", "name" },
    dtypes = { score = "f64" },
    null_values = { "NA", "missing" },
  })
  eq(df:shape(), 3)
  eq(table.concat(df:columns(), ","), "score,note,name")
  eq(df:schema().score, "f64")
  local rows = df:to_table()
  eq(rows[1].name, "ana")
  eq(rows[1].note, polars.null)
  eq(rows[1].score, 10)
  eq(rows[2].name, "bia")
  eq(rows[2].note, polars.null)
  eq(rows[2].score, 20)
  eq(rows[3].name, "caio")
  eq(rows[3].note, polars.null)
  df:close()
end)
test("row window rejects invalid values", function()
  local cases = {
    { { skip_rows = -1 }, "skip_rows" },
    { { skip_rows = 1.5 }, "skip_rows" },
    { { skip_rows = "1" }, "skip_rows" },
    { { skip_rows = true }, "skip_rows" },
    { { skip_rows = math.huge }, "skip_rows" },
    { { skip_rows = 2 ^ 53 }, "skip_rows" },
    { { n_rows = -2 }, "n_rows" },
    { { n_rows = 0.5 }, "n_rows" },
    { { n_rows = "2" }, "n_rows" },
    { { n_rows = false }, "n_rows" },
    { { n_rows = math.huge }, "n_rows" },
    { { n_rows = 2 ^ 53 }, "n_rows" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(polars.read_csv, fixture, case[1])
    eq(ok, false, "invalid row window options accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
    truthy(tostring(err):find("non-negative integer", 1, true),
      "expected integer guidance in: " .. tostring(err))
  end
end)
test("rename_columns replaces leading column names positionally", function()
  local df = polars.read_csv(fixture, {
    rename_columns = { "who", "squad", "points", "enabled" },
  })
  eq(df:shape(), 5)
  eq(table.concat(df:columns(), ","), "who,squad,points,enabled")
  local schema = df:schema()
  eq(schema.who, "str")
  eq(schema.points, "i64")
  eq(schema.enabled, "bool")
  local rows = df:to_table()
  eq(rows[1].who, "ana")
  eq(rows[1].points, 10)
  eq(rows[5].squad, "red")
  df:close()
end)
test("rename_columns renames a prefix and works with headerless input", function()
  local df = polars.read_csv(pipe_fixture, {
    delimiter = "|",
    header = false,
    rename_columns = { "id", "who" },
  })
  eq(df:shape(), 3)
  eq(table.concat(df:columns(), ","), "id,who,column_3")
  local rows = df:to_table()
  eq(rows[1].id, 1)
  eq(rows[1].who, "ana")
  eq(rows[1].column_3, 10)
  eq(rows[3].who, "caio")
  df:close()
end)
test("rename_columns combines with projection, dtype overrides, null markers, and a row window", function()
  local df = polars.read_csv(null_fixture, {
    columns = { "score", "note" },
    dtypes = { score = "f64" },
    null_values = { "NA", "9" },
    skip_rows = 0,
    n_rows = 3,
    rename_columns = { "points", "label" },
  })
  eq(df:shape(), 3)
  eq(table.concat(df:columns(), ","), "points,label")
  eq(df:schema().points, "f64")
  local rows = df:to_table()
  eq(rows[1].points, 10)
  eq(rows[1].label, polars.null)
  eq(rows[2].label, "missing")
  eq(rows[3].points, 30)
  eq(rows[3].label, polars.null)
  df:close()
end)
test("rename_columns rejects invalid values", function()
  local cases = {
    { "who", "non-empty list" },
    { 42, "non-empty list" },
    { true, "non-empty list" },
    { {}, "must not be empty" },
    { { who = "x" }, "non-empty list" },
    { { [1] = "a", [3] = "c" }, "contiguous" },
    { { 42 }, "entries must be non-empty strings" },
    { { "" }, "entries must be non-empty strings" },
    { { "a", "a" }, "duplicate read_csv column name 'a'" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(polars.read_csv, fixture, { rename_columns = case[1] })
    eq(ok, false, "invalid rename_columns accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  local ok, err = pcall(polars.read_csv, fixture, {
    rename_columns = { "a", "b", "c", "d", "e" },
  })
  eq(ok, false, "too many rename_columns accepted")
  truthy(tostring(err):find("frame has 4 columns", 1, true),
    "rename width error: " .. tostring(err))
  ok, err = pcall(polars.read_csv, fixture, { rename_columns = { "team" } })
  eq(ok, false, "rename collision accepted")
  truthy(tostring(err):find("duplicate CSV column name 'team'", 1, true),
    "rename collision error: " .. tostring(err))
end)
test("encoding stays strict UTF-8 by default", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "wb"))
  file:write("name,note\nana,caf\233\n")
  file:close()
  local ok, err = pcall(polars.read_csv, path)
  eq(ok, false, "invalid UTF-8 accepted by default")
  truthy(tostring(err):lower():find("utf", 1, true),
    "strict encoding error: " .. tostring(err))
  ok, err = pcall(polars.read_csv, path, { encoding = "utf8" })
  eq(ok, false, "explicit strict encoding accepted invalid bytes")
  truthy(tostring(err):lower():find("utf", 1, true),
    "explicit strict encoding error: " .. tostring(err))
end)
test("encoding utf8-lossy replaces invalid bytes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "wb"))
  file:write("name,note\nana,caf\233\n")
  file:close()
  local df = polars.read_csv(path, { encoding = "utf8-lossy" })
  eq(df:shape(), 1)
  eq(df:schema().note, "str")
  eq(df:to_table()[1].note, "caf\239\191\189")
  df:close()
  local upper = polars.read_csv(path, { encoding = "UTF8-LOSSY" })
  eq(upper:to_table()[1].note, "caf\239\191\189")
  upper:close()
end)
test("encoding combines with projection, null markers, rename_columns, and row limits", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "wb"))
  file:write("id,note,score\n1,caf\233,10\n2,ok,20\n3,na\255,30\n")
  file:close()
  local df = polars.read_csv(path, {
    encoding = "utf8-lossy",
    columns = { "note", "score" },
    dtypes = { score = "f64" },
    null_values = "ok",
    n_rows = 2,
    rename_columns = { "label", "points" },
  })
  eq(df:shape(), 2)
  eq(table.concat(df:columns(), ","), "label,points")
  eq(df:schema().points, "f64")
  local rows = df:to_table()
  eq(rows[1].label, "caf\239\191\189")
  eq(rows[1].points, 10)
  eq(rows[2].label, polars.null)
  eq(rows[2].points, 20)
  df:close()
end)
test("encoding rejects unsupported values", function()
  local cases = { 42, true, "", "latin1", "utf-16", "lossy", {} }
  for _, value in ipairs(cases) do
    local ok, err = pcall(polars.read_csv, fixture, { encoding = value })
    eq(ok, false, "invalid encoding accepted")
    truthy(tostring(err):find("encoding", 1, true),
      "encoding error: " .. tostring(err))
    truthy(tostring(err):find("utf8", 1, true),
      "encoding guidance: " .. tostring(err))
  end
end)
local date_fixture = root .. "/tests/fixtures/dates.csv"
test("try_parse_dates infers date and datetime columns", function()
  local plain = polars.read_csv(date_fixture)
  eq(plain:schema().day, "str")
  eq(plain:schema().stamp, "str")
  eq(plain:to_table()[1].day, "2024-01-02")
  plain:close()

  local dated = polars.read_csv(date_fixture, { try_parse_dates = true })
  eq(dated:shape(), 3)
  eq(dated:schema().day, "date")
  truthy(dated:schema().stamp:find("datetime", 1, true),
    "datetime dtype: " .. tostring(dated:schema().stamp))
  local rows = dated:to_table()
  eq(rows[1].day, "2024-01-02")
  eq(rows[3].day, "2025-06-15")
  eq(rows[1].note, "ok")
  truthy(rows[1].stamp ~= nil, "parsed datetime value")
  dated:close()

  local explicit = polars.read_csv(date_fixture, {
    try_parse_dates = false,
  })
  eq(explicit:schema().day, "str")
  explicit:close()
end)
test("try_parse_dates combines with projection, dtypes, nulls, renames, and windows", function()
  local df = polars.read_csv(date_fixture, {
    try_parse_dates = true,
    columns = { "day", "id", "note" },
    dtypes = { id = "f64" },
    null_values = { note = "NA" },
    n_rows = 2,
    rename_columns = { "when", "id", "label" },
  })
  eq(df:shape(), 2)
  eq(table.concat(df:columns(), ","), "when,id,label")
  eq(df:schema().when, "date")
  eq(df:schema().id, "f64")
  local rows = df:to_table()
  eq(rows[1].when, "2024-01-02")
  eq(rows[1].id, 1)
  eq(rows[1].label, "ok")
  eq(rows[2].label, polars.null)
  df:close()
end)
test("try_parse_dates rejects non-boolean values", function()
  local cases = { 1, 0, "true", {}, function() end }
  for _, value in ipairs(cases) do
    local ok, err = pcall(polars.read_csv, date_fixture, {
      try_parse_dates = value,
    })
    eq(ok, false, "invalid try_parse_dates accepted")
    truthy(tostring(err):find("try_parse_dates", 1, true),
      "try_parse_dates error: " .. tostring(err))
    truthy(tostring(err):find("boolean", 1, true),
      "try_parse_dates guidance: " .. tostring(err))
  end
end)
test("truncate_ragged_lines keeps rows with extra fields", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("name,team,score\nana,red,10\nbia,blue,20,extra\n" ..
    "caio,red,30\n")
  file:close()

  local ok, err = pcall(polars.read_csv, path)
  eq(ok, false, "ragged CSV accepted by default")
  truthy(tostring(err):find("fields", 1, true) or
    tostring(err):find("Schema", 1, true), "ragged CSV error: " .. tostring(err))

  local df = polars.read_csv(path, { truncate_ragged_lines = true })
  eq(df:shape(), 3)
  eq(table.concat(df:columns(), ","), "name,team,score")
  eq(df:schema().score, "i64")
  local rows = df:to_table()
  eq(rows[1].name, "ana")
  eq(rows[2].name, "bia")
  eq(rows[2].score, 20)
  eq(rows[3].team, "red")
  df:close()

  local combined = polars.read_csv(path, {
    truncate_ragged_lines = true,
    columns = { "score", "name" },
    dtypes = { score = "f64" },
    n_rows = 2,
    rename_columns = { "points", "who" },
  })
  eq(combined:shape(), 2)
  eq(table.concat(combined:columns(), ","), "points,who")
  eq(combined:schema().points, "f64")
  rows = combined:to_table()
  eq(rows[1].who, "ana")
  eq(rows[1].points, 10)
  eq(rows[2].points, 20)
  combined:close()
end)
test("ignore_errors keeps parsable rows and nulls failures", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,score,note\n1,10,ok\n2,oops,NA\n3,30,keep\n")
  file:close()

  local ok, err = pcall(polars.read_csv, path, {
    dtypes = { score = "i64" },
  })
  eq(ok, false, "unparsable value accepted by default")
  truthy(tostring(err):find("parse", 1, true),
    "unparsable value error: " .. tostring(err))

  local df = polars.read_csv(path, {
    dtypes = { score = "i64" },
    null_values = { note = "NA" },
    ignore_errors = true,
  })
  eq(df:shape(), 3)
  local rows = df:to_table()
  eq(rows[1].score, 10)
  eq(rows[2].id, 2)
  eq(rows[2].score, polars.null)
  eq(rows[2].note, polars.null)
  eq(rows[3].score, 30)
  df:close()

  local combined = polars.read_csv(path, {
    ignore_errors = true,
    columns = { "score", "id" },
    dtypes = { score = "i64" },
    n_rows = 3,
    rename_columns = { "points", "row_id" },
  })
  eq(table.concat(combined:columns(), ","), "points,row_id")
  rows = combined:to_table()
  eq(rows[2].row_id, 2)
  eq(rows[2].points, polars.null)
  eq(rows[3].points, 30)
  combined:close()
end)
test("lenient CSV options reject non-boolean values", function()
  for _, key in ipairs({ "truncate_ragged_lines", "ignore_errors" }) do
    for _, value in ipairs({ 1, 0, "true", {}, function() end }) do
      local ok, err = pcall(polars.read_csv, fixture, { [key] = value })
      eq(ok, false, key .. " accepted a non-boolean value")
      truthy(tostring(err):find(key, 1, true),
        "expected option name in: " .. tostring(err))
      truthy(tostring(err):find("boolean", 1, true),
        "expected boolean guidance in: " .. tostring(err))
    end
  end
  local df = polars.read_csv(fixture, {
    truncate_ragged_lines = false,
    ignore_errors = false,
  })
  eq(df:shape(), 5)
  df:close()
end)

test("select returns chosen columns in order", function()
  local df = polars.read_csv(fixture):select("name", "score")
  local rows, cols = df:shape()
  eq(rows, 5)
  eq(cols, 2)
  local table_rows = df:to_table()
  eq(table_rows[1].name, "ana")
  eq(table_rows[1].score, 10)
  df:close()
end)
test("SQL filter and projection", function()
  local df = polars.read_csv(fixture)
  local result = df:sql([[
    SELECT "name", "score" FROM df WHERE "score" >= 9 ORDER BY "score" DESC
  ]])
  local rows = result:to_table()
  eq(#rows, 3)
  eq(rows[1].name, "caio")
  eq(rows[2].name, "ana")
  eq(rows[3].name, "eva")
  df:close()
  result:close()
end)
test("SQL group by aggregation", function()
  local df = polars.read_csv(fixture)
  local result = df:sql([[
    SELECT "team", sum("score") AS total FROM df
    GROUP BY "team" ORDER BY "team"
  ]])
  local rows = result:to_table()
  eq(#rows, 2)
  eq(rows[1].team, "blue")
  eq(rows[1].total, 17)
  eq(rows[2].team, "red")
  eq(rows[2].total, 26)
  df:close()
  result:close()
end)
test("filter helper builds a WHERE clause", function()
  local df = polars.read_csv(fixture)
  local result = df:filter('"active" = true')
  eq(result:shape(), 3)
  df:close()
  result:close()
end)
test("sort helper orders rows", function()
  local df = polars.read_csv(fixture)
  local result = df:sort("score", true)
  local rows = result:to_table()
  eq(rows[1].score, 12)
  eq(rows[5].score, 5)
  df:close()
  result:close()
end)
test("group_by helper", function()
  local df = polars.read_csv(fixture)
  local result = df:group_by("team", { 'sum("score") AS total' })
  local rows = result:to_table()
  eq(#rows, 2)
  df:close()
  result:close()
end)

test("value_counts counts keys and sorts by count", function()
  local df = polars.read_csv(fixture)
  local counts = df:value_counts("team")
  eq(counts:shape(), 2)
  eq(table.concat(counts:columns(), ","), "team,count")
  local rows = counts:to_table()
  eq(rows[1].team, "red")
  eq(rows[1].count, 3)
  eq(rows[2].team, "blue")
  eq(rows[2].count, 2)
  counts:close()

  local pair = df:value_counts({ "team", "active" })
  eq(pair:shape(), 4)
  eq(table.concat(pair:columns(), ","), "team,active,count")
  rows = pair:to_table()
  local red_true = find_row(rows, { team = "red", active = true })
  eq(red_true.count, 2)
  eq(find_row(rows, { team = "red", active = false }).count, 1)
  eq(find_row(rows, { team = "blue", active = false }).count, 1)
  eq(find_row(rows, { team = "blue", active = true }).count, 1)
  pair:close()

  local renamed = df:value_counts("active", { name = "n" })
  eq(table.concat(renamed:columns(), ","), "active,n")
  rows = renamed:to_table()
  eq(rows[1].active, true)
  eq(rows[1].n, 3)
  renamed:close()
  df:close()
end)
test("value_counts supports unsorted output", function()
  local df = polars.read_csv(fixture)
  local counts = df:value_counts("team", { sort = false })
  eq(counts:shape(), 2)
  local rows = counts:to_table()
  eq(find_row(rows, { team = "red" }).count, 3)
  eq(find_row(rows, { team = "blue" }).count, 2)
  counts:close()
  df:close()
end)
test("value_counts rejects invalid columns and options", function()
  local df = polars.read_csv(fixture)
  local column_cases = {
    { nil, "columns must be a column name or a list of names" },
    { 42, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { [1] = "team", [3] = "active" }, "contiguous list" },
    { { "team", "team" }, "duplicate value_counts column 'team'" },
    { { "missing" }, "is not a column in the DataFrame" },
  }
  for _, case in ipairs(column_cases) do
    local ok, err = pcall(function() df:value_counts(case[1]) end)
    eq(ok, false, "invalid value_counts columns accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  local option_cases = {
    { 42, "options must be a table" },
    { { sorted = true }, "unknown field 'sorted'" },
    { { sort = 1 }, "sort must be a boolean" },
    { { name = 42 }, "name must be a non-empty string" },
    { { name = "" }, "name must be a non-empty string" },
    { { name = "team" }, "collides with a grouping column" },
  }
  for _, case in ipairs(option_cases) do
    local ok, err = pcall(function()
      df:value_counts("team", case[1])
    end)
    eq(ok, false, "invalid value_counts options accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:value_counts("team") end)
  eq(ok, false, "closed value_counts accepted")
  truthy(tostring(err):find("closed", 1, true), "closed value_counts error")
end)

current = "columns"
test("columns returns the frame's column order", function()
  local df = polars.read_csv(fixture)
  local columns = df:columns()
  eq(#columns, 4)
  eq(columns[1], "name")
  eq(columns[2], "team")
  eq(columns[3], "score")
  eq(columns[4], "active")
  df:close()
end)
test("drop preserves the remaining column order", function()
  local df = polars.read_csv(fixture)
  local dropped = df:drop("team")
  eq(table.concat(dropped:columns(), ","), "name,score,active")
  eq(find_row(dropped:to_table(), { name = "ana" }).score, 10)
  dropped:close()
  df:close()
end)
test("rename preserves column order", function()
  local df = polars.read_csv(fixture)
  local renamed = df:rename({ name = "person" })
  eq(table.concat(renamed:columns(), ","), "person,team,score,active")
  eq(find_row(renamed:to_table(), { person = "ana" }).score, 10)
  renamed:close()
  df:close()
end)
test("with_columns appends expressions in order", function()
  local df = polars.read_csv(fixture)
  local extended = df:with_columns('"score" * 2 AS double_score')
  eq(table.concat(extended:columns(), ","),
    "name,team,score,active,double_score")
  eq(find_row(extended:to_table(), { name = "ana" }).double_score, 20)
  extended:close()
  df:close()
end)
test("drop rejects dropping every column", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function()
    df:drop("name", "team", "score", "active")
  end)
  eq(ok, false)
  truthy(tostring(err):find("at least one column"), "drop-all error")
  df:close()
end)
test("columns rejects a closed frame", function()
  local df = polars.read_csv(fixture)
  df:close()
  local ok, err = pcall(function()
    return df:columns()
  end)
  eq(ok, false)
  truthy(tostring(err):find("closed"), "closed-frame error")
end)

current = "joins"
local join_left = root .. "/tests/fixtures/join_left.csv"
local join_right = root .. "/tests/fixtures/join_right.csv"

test("inner join on one key", function()
  local left = polars.read_csv(join_left)
  local right = polars.read_csv(join_right)
  local joined = left:join(right, { on = "id", how = "inner" })
  local rows, cols = joined:shape()
  eq(rows, 3)
  eq(cols, 5)
  local bia = find_row(joined:to_table(), { id = 2 })
  eq(bia.name, "bia")
  eq(bia.score, 20)
  eq(bia.active, true)
  eq(left:shape(), 5)
  eq(right:shape(), 4)
  left:close()
  right:close()
  joined:close()
end)
test("left join keeps unmatched rows and nulls right columns", function()
  local left = polars.read_csv(join_left)
  local right = polars.read_csv(join_right)
  local joined = left:join(right, { on = "id", how = "left" })
  local rows, cols = joined:shape()
  eq(rows, 5)
  eq(cols, 5)
  local table_rows = joined:to_table()
  local duda = find_row(table_rows, { id = 4 })
  eq(duda.name, "duda")
  eq(duda.team, polars.null)
  eq(duda.score, polars.null)
  eq(duda.active, polars.null)
  local eva = find_row(table_rows, { id = 6 })
  eq(eva.name, "eva")
  eq(eva.score, polars.null)
  left:close()
  right:close()
  joined:close()
end)
test("inner join on multiple keys", function()
  local left = polars.read_csv(root .. "/tests/fixtures/join_left_multi.csv")
  local right = polars.read_csv(root .. "/tests/fixtures/join_right_multi.csv")
  local joined = left:join(right, {
    on = { "region", "id" },
    how = "inner",
  })
  local rows, cols = joined:shape()
  eq(rows, 3)
  eq(cols, 4)
  local table_rows = joined:to_table()
  eq(find_row(table_rows, { region = "north", id = 2 }).price, 250)
  eq(find_row(table_rows, { region = "south", id = 1 }).price, 75)
  eq(find_row(table_rows, { region = "north", id = 1 }).qty, 5)
  left:close()
  right:close()
  joined:close()
end)
test("left join on multiple keys", function()
  local left = polars.read_csv(root .. "/tests/fixtures/join_left_multi.csv")
  local right = polars.read_csv(root .. "/tests/fixtures/join_right_multi.csv")
  local joined = left:join(right, {
    left_on = { "region", "id" },
    right_on = { "region", "id" },
    how = "left",
  })
  local rows, cols = joined:shape()
  eq(rows, 5)
  eq(cols, 4)
  local table_rows = joined:to_table()
  eq(find_row(table_rows, { region = "west", id = 1 }).price, polars.null)
  eq(find_row(table_rows, { region = "south", id = 3 }).price, polars.null)
  left:close()
  right:close()
  joined:close()
end)
test("join supports selecting columns afterwards", function()
  local left = polars.read_csv(join_left)
  local right = polars.read_csv(join_right)
  local joined = left:join(right, { on = "id", how = "inner" })
  local selected = joined:select("name", "score", "active")
  local rows, cols = selected:shape()
  eq(rows, 3)
  eq(cols, 3)
  local caio = find_row(selected:to_table(), { name = "caio" })
  eq(caio.score, 30)
  eq(caio.active, false)
  left:close()
  right:close()
  joined:close()
  selected:close()
end)
test("inner join excludes null keys by default", function()
  local left = polars.read_csv(root .. "/tests/fixtures/join_left_nulls.csv")
  local right = polars.read_csv(root .. "/tests/fixtures/join_right_nulls.csv")
  local joined = left:join(right, { on = "id", how = "inner" })
  eq(select(1, joined:shape()), 3)
  local matching = left:join(right, {
    on = "id",
    how = "inner",
    nulls_equal = true,
  })
  eq(select(1, matching:shape()), 4)
  eq(find_row(matching:to_table(), { label = "unknown" }).value, 99)
  left:close()
  right:close()
  joined:close()
  matching:close()
end)
test("left join preserves null-key rows and can match null keys", function()
  local left = polars.read_csv(root .. "/tests/fixtures/join_left_nulls.csv")
  local right = polars.read_csv(root .. "/tests/fixtures/join_right_nulls.csv")
  local joined = left:join(right, { on = "id", how = "left" })
  eq(select(1, joined:shape()), 4)
  eq(find_row(joined:to_table(), { label = "unknown" }).value, polars.null)
  local matching = left:join(right, {
    on = "id",
    how = "left",
    nulls_equal = true,
  })
  eq(select(1, matching:shape()), 4)
  eq(find_row(matching:to_table(), { label = "unknown" }).value, 99)
  left:close()
  right:close()
  joined:close()
  matching:close()
end)
test("join rejects an invalid join type", function()
  local left = polars.read_csv(join_left)
  local right = polars.read_csv(join_right)
  local ok, err = pcall(function()
    left:join(right, { on = "id", how = "bad" })
  end)
  eq(ok, false)
  truthy(tostring(err):find("invalid join type"), "invalid join type error")
  left:close()
  right:close()
end)
test("full, semi, anti, and cross joins execute", function()
  local left = polars.read_csv(join_left)
  local right = polars.read_csv(join_right)
  local lrows = select(1, left:shape())
  local rrows = select(1, right:shape())
  local full = left:join(right, { on = "id", how = "full" })
  eq(select(1, full:shape()), 6)
  local semi = left:join(right, { on = "id", how = "semi" })
  eq(select(1, semi:shape()), 3)
  local anti = left:join(right, { on = "id", how = "anti" })
  eq(select(1, anti:shape()), 2)
  local cross = left:join(right, { how = "cross" })
  eq(select(1, cross:shape()), lrows * rrows)
  cross:close(); anti:close(); semi:close(); full:close()
  left:close(); right:close()
end)
test("join reports missing key columns", function()
  local left = polars.read_csv(join_left)
  local right = polars.read_csv(join_right)
  local ok, err = pcall(function()
    left:join(right, { left_on = "missing", right_on = "id" })
  end)
  eq(ok, false)
  truthy(tostring(err):find("missing"), "missing left key error")
  ok, err = pcall(function()
    left:join(right, { left_on = "id", right_on = "missing" })
  end)
  eq(ok, false)
  truthy(tostring(err):find("missing"), "missing right key error")
  left:close()
  right:close()
end)
test("join rejects duplicate key names", function()
  local left = polars.read_csv(join_left)
  local right = polars.read_csv(join_right)
  local ok, err = pcall(function()
    left:join(right, { on = { "id", "id" } })
  end)
  eq(ok, false)
  truthy(tostring(err):find("duplicate"), "duplicate key error")
  left:close()
  right:close()
end)
test("join rejects mismatched key counts", function()
  local left = polars.read_csv(join_left)
  local right = polars.read_csv(join_right)
  local ok, err = pcall(function()
    left:join(right, { left_on = { "id" }, right_on = { "id", "score" } })
  end)
  eq(ok, false)
  truthy(tostring(err):find("key count mismatch"), "key count error")
  left:close()
  right:close()
end)
test("join requires an open DataFrame and valid options", function()
  local left = polars.read_csv(join_left)
  local right = polars.read_csv(join_right)
  local ok = pcall(function()
    left:join(right)
  end)
  eq(ok, false)
  right:close()
  ok = pcall(function()
    left:join(right, { on = "id" })
  end)
  eq(ok, false)
  left:close()
end)

current = "parquet"
local sample_parquet = root .. "/tests/fixtures/sample.parquet"
test("reads a Parquet file", function()
  local parquet = sample_parquet
  local f = io.open(parquet, "rb")
  if f == nil then
    error("sample.parquet is missing; run examples/make_parquet.rs")
  end
  f:close()
  local df = polars.read_parquet(parquet)
  eq(df:shape(), 5)
  df:close()
end)
test("Parquet reader projects columns in the requested order", function()
  local df = polars.read_parquet(sample_parquet, {
    columns = { "score", "name" },
  })
  eq(df:shape(), 5)
  eq(table.concat(df:columns(), ","), "score,name")
  eq(df:schema().score, "i64")
  eq(df:schema().name, "str")
  local rows = df:to_table()
  eq(rows[1].name, "ana")
  eq(rows[1].score, 10)
  df:close()

  local single = polars.read_parquet(sample_parquet, { columns = "team" })
  eq(table.concat(single:columns(), ","), "team")
  eq(select(2, single:shape()), 1)
  single:close()
end)
test("Parquet reader applies a row window", function()
  local df = polars.read_parquet(sample_parquet, { skip_rows = 1, n_rows = 2 })
  eq(df:shape(), 2)
  local rows = df:to_table()
  eq(rows[1].name, "bia")
  eq(rows[1].score, 7)
  eq(rows[2].name, "caio")
  eq(rows[2].score, 12)
  df:close()

  local limited = polars.read_parquet(sample_parquet, {
    columns = { "name", "score" },
    skip_rows = 2,
    n_rows = 2,
  })
  eq(limited:shape(), 2)
  eq(table.concat(limited:columns(), ","), "name,score")
  eq(limited:to_table()[2].name, "duda")
  limited:close()

  local empty = polars.read_parquet(sample_parquet, { n_rows = 0 })
  eq(empty:shape(), 0)
  eq(#empty:columns(), 4)
  empty:close()

  local past = polars.read_parquet(sample_parquet, {
    skip_rows = 99,
    n_rows = 2,
  })
  eq(past:shape(), 0)
  eq(#past:columns(), 4)
  past:close()
end)
test("Parquet reader rejects malformed options", function()
  local cases = {
    { 42, "options must be a table" },
    { { rows = 1 }, "unknown field 'rows'" },
    { { columns = {} }, "must not be empty" },
    { { columns = 42 }, "columns must be" },
    { { columns = { 42 } }, "entries must be" },
    { { columns = { "" } }, "entries must be" },
    { { columns = { "name", "name" } }, "duplicate" },
    { { columns = { "missing" } }, "missing" },
    { { skip_rows = -1 }, "skip_rows must be" },
    { { skip_rows = 1.5 }, "skip_rows must be" },
    { { skip_rows = "1" }, "skip_rows must be" },
    { { n_rows = -1 }, "n_rows must be" },
    { { n_rows = 1.5 }, "n_rows must be" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(polars.read_parquet, sample_parquet, case[1])
    eq(ok, false, "invalid Parquet reader options accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
end)
test("missing Parquet file is an error", function()
  local ok, err = pcall(polars.read_parquet,
    root .. "/tests/fixtures/missing.parquet")
  eq(ok, false)
  truthy(tostring(err):find("No such file") or tostring(err):find("os error"),
    "missing Parquet file error")
end)

current = "writers"
local roundtrip_fixture = root .. "/tests/fixtures/roundtrip.csv"

local function check_roundtrip_frame(df)
  eq(select(1, df:shape()), 3)
  eq(select(2, df:shape()), 3)
  local schema = df:schema()
  eq(schema.id, "i64")
  eq(schema.name, "str")
  eq(schema.note, "str")
  local rows = df:to_table()
  eq(find_row(rows, { id = 1 }).note, "hello, world")
  eq(find_row(rows, { id = 2 }).note, 'say "hi"')
  eq(find_row(rows, { id = 3 }).name, "caio")
  eq(find_row(rows, { id = 3 }).note, polars.null)
end

test("CSV writer round-trips quoted strings, nulls, and schema", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  eq(df:write_csv(out), df, "write_csv return value")
  local loaded = polars.read_csv(out)
  check_roundtrip_frame(loaded)
  loaded:close()
  df:close()
end)
test("Parquet writer round-trips quoted strings, nulls, and schema", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".parquet")
  eq(df:write_parquet(out), df, "write_parquet return value")
  local loaded = polars.read_parquet(out)
  check_roundtrip_frame(loaded)
  loaded:close()
  df:close()
end)
test("Parquet writer accepts every compression codec", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".parquet")
  for _, codec in ipairs({
    "zstd", "snappy", "gzip", "brotli", "lz4", "uncompressed",
  }) do
    eq(df:write_parquet(out, { compression = codec }), df,
      codec .. " return value")
    local loaded = polars.read_parquet(out)
    check_roundtrip_frame(loaded)
    loaded:close()
  end
  for _, alias in ipairs({ "ZSTD", "lz4-raw", "None" }) do
    df:write_parquet(out, { compression = alias })
    local loaded = polars.read_parquet(out)
    check_roundtrip_frame(loaded)
    loaded:close()
  end
  df:close()
end)
test("Parquet writer options control statistics and chunk sizes", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".parquet")
  eq(df:write_parquet(out, {
    compression = "snappy",
    statistics = false,
    row_group_size = 1,
    data_page_size = 64,
  }), df, "write_parquet options return value")
  local loaded = polars.read_parquet(out)
  check_roundtrip_frame(loaded)
  loaded:close()

  df:write_parquet(out, {
    statistics = true,
    row_group_size = 3,
    data_page_size = 4096,
  })
  loaded = polars.read_parquet(out)
  check_roundtrip_frame(loaded)
  loaded:close()
  df:close()
end)
test("Parquet writer rejects malformed options", function()
  local df = polars.read_csv(roundtrip_fixture)
  local cases = {
    { 42, "options must be a table" },
    { { level = 3 }, "unknown field 'level'" },
    { { compression = 42 }, "compression must be" },
    { { compression = "" }, "compression must be" },
    { { compression = "lzo" }, "compression must be one of" },
    { { statistics = 0 }, "statistics must be a boolean" },
    { { row_group_size = 0 }, "row_group_size must be a positive integer" },
    { { row_group_size = -1 }, "row_group_size must be a positive integer" },
    { { row_group_size = 1.5 }, "row_group_size must be a positive integer" },
    { { row_group_size = "2" }, "row_group_size must be a positive integer" },
    { { data_page_size = 0 }, "data_page_size must be a positive integer" },
    { { data_page_size = 1.5 }, "data_page_size must be a positive integer" },
  }
  for _, case in ipairs(cases) do
    local out = new_temp_path(".parquet")
    local ok, err = pcall(function() df:write_parquet(out, case[1]) end)
    eq(ok, false, "invalid Parquet writer options accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
end)
test("Parquet writer options reject closed frames and bad paths", function()
  local df = polars.read_csv(roundtrip_fixture)
  df:close()
  local ok, err = pcall(function()
    df:write_parquet(new_temp_path(".parquet"), { compression = "snappy" })
  end)
  eq(ok, false)
  truthy(tostring(err):find("closed"), "closed-frame error")

  local live = polars.read_csv(roundtrip_fixture)
  ok, err = pcall(function()
    live:write_parquet(root .. "/tests/fixtures/missing-dir/out.parquet",
      { compression = "snappy" })
  end)
  eq(ok, false)
  truthy(tostring(err):find("No such file") or tostring(err):find("os error"),
    "filesystem error")
  live:close()
end)
test("CSV writer options round-trip delimiter and null value", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  eq(df:write_csv(out, { delimiter = ";", null_value = "NA" }), df,
    "write_csv options return value")
  local raw = read_file(out)
  truthy(raw:find("id;name;note\n", 1, true), "semicolon header")
  truthy(raw:find("3;caio;NA\n", 1, true), "null placeholder")
  local loaded = polars.read_csv(out, { delimiter = ";" })
  eq(select(1, loaded:shape()), 3)
  eq(select(2, loaded:shape()), 3)
  local rows = loaded:to_table()
  eq(find_row(rows, { id = 1 }).note, "hello, world")
  eq(find_row(rows, { id = 2 }).note, 'say "hi"')
  eq(find_row(rows, { id = 3 }).note, "NA")
  loaded:close()
  df:close()
end)
test("CSV writer null placeholder reads back as null with null_values", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  df:write_csv(out, { null_value = "NA" })

  local literal = polars.read_csv(out)
  eq(find_row(literal:to_table(), { id = 3 }).note, "NA")
  literal:close()

  local nulled = polars.read_csv(out, { null_values = "NA" })
  eq(find_row(nulled:to_table(), { id = 3 }).note, polars.null)
  eq(find_row(nulled:to_table(), { id = 1 }).note, "hello, world")
  nulled:close()
  df:close()
end)
test("CSV writer header option writes headerless output", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  df:write_csv(out, { header = false })
  local raw = read_file(out)
  truthy(not raw:find("id,name,note", 1, true), "header row omitted")
  truthy(raw:find('1,ana,"hello, world"\n', 1, true), "headerless first row")
  local loaded = polars.read_csv(out, { header = false })
  eq(select(1, loaded:shape()), 3)
  eq(select(2, loaded:shape()), 3)
  local rows = loaded:to_table()
  eq(rows[1].column_2, "ana")
  eq(rows[3].column_3, polars.null)
  loaded:close()
  df:close()
end)
test("CSV writer line_terminator writes CRLF records", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  eq(df:write_csv(out, { line_terminator = "\r\n" }), df,
    "write_csv CRLF return value")
  local raw = read_file(out)
  truthy(raw:find("id,name,note\r\n", 1, true), "CRLF header")
  truthy(raw:find("3,caio,\r\n", 1, true), "CRLF null record")
  local bare = raw:gsub("\r\n", "")
  truthy(not bare:find("\r", 1, true) and not bare:find("\n", 1, true),
    "lone record separator in CRLF output")
  local loaded = polars.read_csv(out)
  check_roundtrip_frame(loaded)
  loaded:close()
  df:close()
end)
test("CSV writer line_terminator combines with delimiter, header, and null_value", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  df:write_csv(out, {
    delimiter = ";",
    header = false,
    null_value = "NA",
    line_terminator = "\r\n",
  })
  local raw = read_file(out)
  truthy(raw:find("1;ana;hello, world\r\n", 1, true),
    "CRLF quoted record")
  truthy(raw:find("3;caio;NA\r\n", 1, true), "CRLF null placeholder")
  truthy(not raw:gsub("\r\n", ""):find("[\r\n]"),
    "lone record separator in combined CRLF output")
  local loaded = polars.read_csv(out, { delimiter = ";", header = false })
  eq(loaded:shape(), 3)
  local rows = loaded:to_table()
  eq(rows[1].column_2, "ana")
  eq(rows[3].column_3, "NA")
  loaded:close()
  df:close()
end)
test("CSV writer quote_style controls quoting", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  eq(df:write_csv(out, { quote_style = "always" }), df,
    "always quote_style return value")
  local raw = read_file(out)
  truthy(raw:find('"id","name","note"\n', 1, true), "always header")
  truthy(raw:find('"1","ana","hello, world"\n', 1, true),
    "always quoted string record")
  local loaded = polars.read_csv(out)
  eq(loaded:shape(), 3)
  local always_rows = loaded:to_table()
  eq(find_row(always_rows, { id = 1 }).note, "hello, world")
  -- QuoteStyle.Always writes the empty null as `""`, which Polars reads back as
  -- an empty string rather than null; use a null_value to preserve nulls.
  eq(find_row(always_rows, { id = 3 }).note, "")
  loaded:close()

  df:write_csv(out, { quote_style = "non_numeric" })
  raw = read_file(out)
  truthy(raw:find('"id","name","note"\n', 1, true),
    "non_numeric quoted header")
  truthy(raw:find('1,"ana","hello, world"\n', 1, true),
    "non_numeric quoted strings")
  truthy(raw:find('3,"caio",\n', 1, true), "non_numeric empty null")
  loaded = polars.read_csv(out)
  check_roundtrip_frame(loaded)
  loaded:close()

  df:write_csv(out, { quote_style = "never" })
  raw = read_file(out)
  truthy(raw:find("id,name,note\n", 1, true), "never unquoted header")
  truthy(raw:find('1,ana,hello, world\n', 1, true),
    "never unquoted comma field")
  truthy(raw:find('2,bia,say "hi"\n', 1, true),
    "never preserves literal quotes in data")
  df:write_csv(out, { quote_style = "NECESSARY" })
  raw = read_file(out)
  truthy(raw:find("id,name,note\n", 1, true), "necessary header")
  truthy(raw:find('1,ana,"hello, world"\n', 1, true),
    "necessary quoted string record")
  df:close()
end)
test("CSV writer quote_style combines with other writer options", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  df:write_csv(out, {
    delimiter = ";",
    header = false,
    null_value = "NA",
    line_terminator = "\r\n",
    quote_style = "always",
  })
  local raw = read_file(out)
  truthy(raw:find('"1";"ana";"hello, world"\r\n', 1, true),
    "always combined string record")
  truthy(raw:find('"3";"caio";"NA"\r\n', 1, true),
    "always combined null record")
  local loaded = polars.read_csv(out, { delimiter = ";", header = false })
  eq(loaded:shape(), 3)
  local rows = loaded:to_table()
  eq(rows[1].column_2, "ana")
  eq(rows[3].column_3, "NA")
  loaded:close()
  df:close()
end)
test("CSV writer float_precision controls float digits", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,ratio\n1,1.23456\n2,2.5\n3,3.14159\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:schema().ratio, "f64")
  local out = new_temp_path(".csv")

  eq(df:write_csv(out, { float_precision = 2 }), df,
    "float_precision return value")
  local raw = read_file(out)
  truthy(raw:find("1,1.23\n", 1, true), "two-digit first row")
  truthy(raw:find("2,2.50\n", 1, true), "two-digit padding")
  truthy(raw:find("3,3.14\n", 1, true), "two-digit rounding")
  local loaded = polars.read_csv(out)
  eq(loaded:schema().ratio, "f64")
  eq(loaded:to_table()[2].ratio, 2.5)
  loaded:close()

  df:write_csv(out, { float_precision = 0 })
  raw = read_file(out)
  truthy(raw:find("1,1\n", 1, true), "zero-digit first row")
  truthy(raw:find("2,2\n", 1, true), "zero-digit rounding")
  truthy(raw:find("3,3\n", 1, true), "zero-digit third row")

  df:write_csv(out, { float_precision = 6 })
  raw = read_file(out)
  truthy(raw:find("1,1.234560\n", 1, true), "six-digit padding")

  df:write_csv(out, {
    delimiter = ";",
    header = false,
    line_terminator = "\r\n",
    quote_style = "always",
    float_precision = 1,
  })
  raw = read_file(out)
  truthy(raw:find('"1";"1.2"\r\n', 1, true),
    "precision combined with writer options")
  truthy(raw:find('"3";"3.1"\r\n', 1, true),
    "precision combined rounding")
  loaded = polars.read_csv(out, {
    delimiter = ";",
    header = false,
    rename_columns = { "id", "ratio" },
  })
  eq(loaded:shape(), 3)
  eq(loaded:to_table()[1].ratio, 1.2)
  loaded:close()
  df:close()
end)
test("CSV writer defaults stay comma, header, and empty null", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  df:write_csv(out, {})
  local raw = read_file(out)
  truthy(raw:find("id,name,note\n", 1, true), "comma header")
  truthy(raw:find("3,caio,\n", 1, true), "empty null field")
  df:close()
end)
test("CSV writer rejects invalid options", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".csv")
  local cases = {
    { 42, "options must be a table" },
    { { separator = ";" }, "unknown field 'separator'" },
    { { quote_style = 42 }, "quote_style must be a non-empty string" },
    { { quote_style = "" }, "quote_style must be a non-empty string" },
    { { quote_style = "sometimes" }, "quote_style must be one of" },
    { { float_precision = -1 }, "float_precision must be a non-negative integer" },
    { { float_precision = 1.5 }, "float_precision must be a non-negative integer" },
    { { float_precision = "2" }, "float_precision must be a non-negative integer" },
    { { float_precision = true }, "float_precision must be a non-negative integer" },
    { { float_precision = math.huge }, "float_precision must be a non-negative integer" },
    { { float_precision = 2 ^ 53 }, "float_precision must be a non-negative integer" },
    { { delimiter = 59 }, "delimiter must be a one-byte string" },
    { { delimiter = "" }, "delimiter" },
    { { delimiter = ";;" }, "delimiter" },
    { { delimiter = "\n" }, "delimiter" },
    { { delimiter = '"' }, "delimiter" },
    { { header = 0 }, "header must be a boolean" },
    { { null_value = 1 }, "null_value must be a string" },
    { { null_value = "a\nb" }, "null_value" },
    { { null_value = "a\0b" }, "null_value" },
    { { delimiter = ";", null_value = "a;b" }, "null_value" },
    { { null_value = '"' }, "null_value" },
    { { line_terminator = 42 }, "line_terminator must be a string" },
    { { line_terminator = "" }, "line_terminator" },
    { { line_terminator = "\r" }, "line_terminator" },
    { { line_terminator = "\n\n" }, "line_terminator" },
    { { line_terminator = "x" }, "line_terminator" },
    { { line_terminator = "\0" }, "line_terminator" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function()
      df:write_csv(path, case[1])
    end)
    eq(ok, false, "invalid write_csv options accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
end)
test("CSV writer options report invalid paths, closed frames, and IO errors", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function()
    df:write_csv("", { delimiter = ";" })
  end)
  eq(ok, false, "empty options path accepted")
  truthy(tostring(err):find("path must be a string"), "options path error")
  local base = temp_path()
  ok, err = pcall(function()
    df:write_csv(base .. "/missing/out.csv", { header = false })
  end)
  eq(ok, false, "missing directory accepted")
  truthy(tostring(err):find("No such file") or tostring(err):find("os error"),
    "options filesystem error")
  df:close()
  ok, err = pcall(function()
    df:write_csv(new_temp_path(".csv"), { delimiter = ";" })
  end)
  eq(ok, false, "closed frame with options accepted")
  truthy(tostring(err):find("closed"), "options closed-frame error")
end)
test("writers reject empty and non-string paths", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "write_csv", "write_parquet" }) do
    for _, value in ipairs({ "", 42 }) do
      local ok, err = pcall(function()
        df[method](df, value)
      end)
      eq(ok, false, method .. " invalid path")
      truthy(tostring(err):find("path must be a string"),
        method .. " path error")
    end
  end
  df:close()
end)
test("writers report filesystem errors", function()
  local df = polars.read_csv(fixture)
  local base = temp_path()
  for _, suffix in ipairs({ ".csv", ".parquet" }) do
    local method = suffix == ".csv" and "write_csv" or "write_parquet"
    local ok, err = pcall(function()
      df[method](df, base .. "/missing/out" .. suffix)
    end)
    eq(ok, false, method .. " missing directory")
    local message = tostring(err)
    truthy(message:find("No such file") or message:find("os error"),
      method .. " filesystem error")
  end
  df:close()
end)
test("writers reject a closed frame", function()
  local df = polars.read_csv(fixture)
  df:close()
  for _, method in ipairs({ "write_csv", "write_parquet" }) do
    local ok, err = pcall(function()
      df[method](df, new_temp_path(".out"))
    end)
    eq(ok, false, method .. " closed frame")
    truthy(tostring(err):find("closed"), method .. " closed-frame error")
  end
end)

current = "errors"
test("missing file is an error", function()
  local ok, err = pcall(polars.read_csv, root .. "/tests/fixtures/missing.csv")
  eq(ok, false)
  truthy(tostring(err):find("No such file") or tostring(err):find("os error"),
    "missing-file error")
end)
test("read_csv rejects invalid options", function()
  local cases = {
    { 42, "options must be a table" },
    { { separator = ";" }, "unknown field 'separator'" },
    { { delimiter = 59 }, "delimiter must be a string" },
    { { header = 0 }, "header must be a boolean" },
    { { delimiter = "" }, "delimiter" },
    { { delimiter = ";;" }, "delimiter" },
    { { delimiter = "\n" }, "delimiter" },
    { { delimiter = '"' }, "delimiter" },
    { { quote = 39 }, "quote must be" },
    { { quote = true }, "quote must be" },
    { { quote = "''" }, "quote" },
    { { quote = "\n" }, "quote" },
    { { quote = "\r" }, "quote" },
    { { quote = "\0" }, "quote" },
    { { comment = 35 }, "comment must be" },
    { { comment = "##" }, "comment" },
    { { comment = "\r" }, "comment" },
    { { columns = 42 }, "columns must be" },
    { { columns = {} }, "must not be empty" },
    { { columns = { 1 } }, "entries must be" },
    { { columns = { "" } }, "entries must be" },
    { { columns = { "name", 42 } }, "entries must be" },
    { { columns = { "name", "name" } }, "duplicate" },
    { { delimiter = "'", quote = "'" }, "quote" },
    { { delimiter = "#", comment = "#" }, "comment" },
    { { quote = "'", comment = "'" }, "quote" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(polars.read_csv, fixture, case[1])
    eq(ok, false, "invalid options accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
end)
test("read_csv reports a CSV parse error", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\n1,2\n3,4,5\n")
  file:close()
  local ok, err = pcall(polars.read_csv, path)
  eq(ok, false, "ragged CSV accepted")
  truthy(tostring(err):find("fields", 1, true) or
    tostring(err):find("CSV", 1, true), "CSV parse error: " .. tostring(err))
end)
test("invalid SQL is an error", function()
  local df = polars.read_csv(fixture)
  local ok = pcall(function()
    df:sql("SELECT nope FROM df")
  end)
  eq(ok, false)
  df:close()
end)
test("closed handle cannot be used", function()
  local df = polars.read_csv(fixture)
  df:close()
  df:close()
  local ok = pcall(function()
    return df:shape()
  end)
  eq(ok, false)
end)
test("head rejects negative counts", function()
  local df = polars.read_csv(fixture)
  local ok = pcall(function()
    df:head(-1)
  end)
  eq(ok, false)
  df:close()
end)

current = "json io"
local json_array_fixture = root .. "/tests/fixtures/sample.json"
local json_lines_fixture = root .. "/tests/fixtures/sample.jsonl"
test("read_json reads a JSON array and infers the schema", function()
  local df = polars.read_json(json_array_fixture)
  eq(df:shape(), 3)
  eq(table.concat(df:columns(), ","), "id,name,score,active")
  local schema = df:schema()
  eq(schema.id, "i64")
  eq(schema.name, "str")
  eq(schema.score, "i64")
  eq(schema.active, "bool")
  local rows = df:to_table()
  eq(rows[1].id, 1)
  eq(rows[1].name, "ana")
  eq(rows[1].active, true)
  eq(rows[3].name, "caio")
  eq(rows[3].score, 12)
  df:close()
end)
test("read_json reads JSON Lines with aliases", function()
  local df = polars.read_json(json_lines_fixture, { format = "lines" })
  eq(df:shape(), 3)
  eq(df:to_table()[2].name, "bia")
  df:close()
  local alias = polars.read_json(json_lines_fixture, { format = "NDJSON" })
  eq(alias:shape(), 3)
  eq(alias:to_table()[3].score, 12)
  alias:close()
  local json_alias = polars.read_json(json_array_fixture, { format = "json" })
  eq(json_alias:shape(), 3)
  json_alias:close()
end)
test("read_json projects columns in the requested order", function()
  local df = polars.read_json(json_array_fixture, {
    columns = { "score", "name" },
  })
  eq(df:shape(), 3)
  eq(table.concat(df:columns(), ","), "score,name")
  local rows = df:to_table()
  eq(rows[1].score, 10)
  eq(rows[1].name, "ana")
  eq(rows[1].id, nil)
  eq(rows[3].score, 12)
  df:close()

  local single = polars.read_json(json_lines_fixture, {
    format = "lines",
    columns = "name",
  })
  eq(table.concat(single:columns(), ","), "name")
  eq(single:to_table()[1].name, "ana")
  single:close()
end)
test("read_json rejects malformed options, missing files, and invalid JSON", function()
  local cases = {
    { { format = 42 }, "format must be a non-empty string" },
    { { format = "" }, "format must be a non-empty string" },
    { { format = "xml" }, "format must be 'array' or 'lines'" },
    { { columns = {} }, "columns must not be empty" },
    { { columns = 42 }, "columns must be a column name or a list" },
    { { columns = { 42 } }, "entries must be non-empty strings" },
    { { columns = { "name", "name" } }, "duplicate" },
    { { columns = { "missing" } }, "missing" },
    { { rows = 1 }, "unknown field 'rows'" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(polars.read_json, json_array_fixture, case[1])
    eq(ok, false, "invalid read_json options accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  local ok, err = pcall(polars.read_json, 42)
  eq(ok, false, "non-string read_json path accepted")
  truthy(tostring(err):find("path", 1, true), "read_json path error")

  ok, err = pcall(polars.read_json, root .. "/tests/fixtures/missing.json")
  eq(ok, false, "missing JSON file accepted")
  truthy(tostring(err):find("No such file") or tostring(err):find("os error"),
    "missing JSON file error")

  local malformed = new_temp_path(".json")
  local file = assert(io.open(malformed, "w"))
  file:write('{"id": 1')
  file:close()
  ok, err = pcall(polars.read_json, malformed)
  eq(ok, false, "malformed JSON accepted")
  truthy(tostring(err):find("JSON", 1, true) or
    tostring(err):find("json", 1, true) or
    tostring(err):find("Syntax", 1, true) or
    tostring(err):find("EOF", 1, true), "malformed JSON error: " .. tostring(err))
end)
test("write_json writes an array that read_json round-trips", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".json")
  eq(df:write_json(out), df, "write_json return value")
  local raw = read_file(out)
  truthy(raw:find("^%s*%["), "JSON array output")
  truthy(raw:find('"id"', 1, true), "JSON column name")
  local loaded = polars.read_json(out)
  eq(loaded:shape(), 3)
  eq(table.concat(loaded:columns(), ","), "id,name,note")
  local rows = loaded:to_table()
  eq(find_row(rows, { id = 1 }).note, "hello, world")
  eq(find_row(rows, { id = 2 }).note, 'say "hi"')
  eq(find_row(rows, { id = 3 }).note, polars.null)
  loaded:close()
  df:close()
end)
test("write_json writes JSON Lines with aliases", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".jsonl")
  df:write_json(out, { format = "lines" })
  local raw = read_file(out)
  truthy(raw:find("^%s*%{"), "JSON Lines output starts with an object")
  truthy(not raw:find("%[", 1), "JSON Lines output has an array bracket")
  local loaded = polars.read_json(out, { format = "lines" })
  eq(loaded:shape(), 3)
  eq(find_row(loaded:to_table(), { id = 3 }).note, polars.null)
  loaded:close()
  df:write_json(out, { format = "ndjson" })
  loaded = polars.read_json(out, { format = "jsonl" })
  eq(loaded:shape(), 3)
  loaded:close()
  df:close()
end)
test("write_json rejects malformed options and failures", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".json")
  local cases = {
    { 42, "options must be a table" },
    { { rows = 1 }, "unknown field 'rows'" },
    { { format = 42 }, "format must be a non-empty string" },
    { { format = "" }, "format must be a non-empty string" },
    { { format = "xml" }, "format must be 'array' or 'lines'" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:write_json(out, case[1]) end)
    eq(ok, false, "invalid write_json options accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  local ok, err = pcall(function() df:write_json("") end)
  eq(ok, false, "empty write_json path accepted")
  truthy(tostring(err):find("path must be a string", 1, true),
    "write_json path error")
  ok, err = pcall(function()
    df:write_json(temp_path() .. "/missing/out.json")
  end)
  eq(ok, false, "missing JSON directory accepted")
  truthy(tostring(err):find("No such file") or tostring(err):find("os error"),
    "write_json filesystem error")
  df:close()
  ok, err = pcall(function() df:write_json(out) end)
  eq(ok, false, "closed write_json accepted")
  truthy(tostring(err):find("closed", 1, true), "write_json closed-frame error")
end)

current = "json"
test("to_json returns a JSON array", function()
  local df = polars.read_csv(fixture):head(1)
  local encoded = df:to_json()
  truthy(encoded:find('^%['), "JSON array start")
  truthy(encoded:find('"name"'), "column name")
  df:close()
end)
test("null sentinel is available", function()
  truthy(polars.null ~= nil, "null sentinel")
  eq(tostring(polars.null), "null")
end)

current = "dataframe transforms"
test("reverse returns rows in reverse order", function()
  local df = polars.read_csv(fixture)
  local reversed = df:reverse()
  eq(reversed:shape(), 5)
  eq(table.concat(reversed:columns(), ","), "name,team,score,active")
  local rows = reversed:to_table()
  eq(rows[1].name, "eva")
  eq(rows[1].score, 9)
  eq(rows[5].name, "ana")
  eq(rows[5].score, 10)
  eq(df:to_table()[1].name, "ana", "reverse must not change the input")
  reversed:close()

  local empty = df:head(0):reverse()
  eq(empty:shape(), 0)
  eq(#empty:columns(), 4)
  empty:close()
  df:close()
  local ok, err = pcall(function() df:reverse() end)
  eq(ok, false, "closed reverse accepted")
  truthy(tostring(err):find("closed", 1, true), "reverse closed-frame error")
end)

test("cast changes selected dtypes and preserves column order", function()
  local df = polars.read_csv(fixture)
  local casted = df:cast({ score = "f64", active = "str" })
  local schema = casted:schema()
  eq(schema.score, "f64")
  eq(schema.active, "str")
  eq(schema.name, "str")
  eq(table.concat(casted:columns(), ","), table.concat(df:columns(), ","))
  local rows = casted:to_table()
  eq(rows[1].score, 10)
  eq(rows[1].active, "true")
  eq(rows[3].active, "false")
  casted:close()

  local text = df:cast({ score = "str" })
  eq(text:schema().score, "str")
  eq(text:to_table()[1].score, "10")
  text:close()

  local narrow = df:cast({ score = "i32" })
  eq(narrow:schema().score, "i32")
  eq(narrow:to_table()[1].score, 10)
  narrow:close()
  eq(df:schema().score, "i64", "cast must not change the input")
  df:close()
end)

test("cast rejects invalid mappings and conversions", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { 42, "cast expects a table" },
    { {}, "cast requires at least one column" },
    { { [1] = "f64" }, "keys must be non-empty column names" },
    { { score = 42 }, "cast dtypes must be non-empty dtype names" },
    { { score = "" }, "cast dtypes must be non-empty dtype names" },
    { { score = "blob" }, "unsupported cast dtype" },
    { { missing = "f64" }, "not a column in the DataFrame" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:cast(case[1]) end)
    eq(ok, false, "invalid cast mapping accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  local ok, err = pcall(function() df:cast({ name = "i64" }) end)
  eq(ok, false, "unparsable cast accepted")
  truthy(tostring(err):find("could not cast", 1, true),
    "cast conversion error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:cast({ score = "f64" }) end)
  eq(ok, false, "closed cast accepted")
  truthy(tostring(err):find("closed", 1, true), "cast closed-frame error")
end)

test("unique supports a column subset and keep strategies", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,name\n1,ana\n2,bia\n1,ana\n1,last\n2,bia\n3,caio\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:shape(), 6)

  local all = df:unique()
  eq(all:shape(), 4)
  all:close()

  local by_id = df:unique("id")
  eq(by_id:shape(), 3)
  local rows = by_id:to_table()
  eq(rows[1].id, 1)
  eq(rows[1].name, "ana")
  eq(rows[2].id, 2)
  eq(rows[3].id, 3)
  by_id:close()

  local last = df:unique("id", { keep = "LAST" })
  eq(last:shape(), 3)
  eq(find_row(last:to_table(), { id = 1 }).name, "last")
  eq(find_row(last:to_table(), { id = 2 }).name, "bia")
  last:close()

  local none = df:unique("id", { keep = "none" })
  eq(none:shape(), 1)
  eq(none:to_table()[1].id, 3)
  none:close()

  local unordered = df:unique("id", {
    keep = "any",
    maintain_order = false,
  })
  eq(unordered:shape(), 3)
  unordered:close()

  local pair = df:unique({ "id", "name" })
  eq(pair:shape(), 4)
  pair:close()
  df:close()
end)

test("unique rejects invalid columns, keep strategies, and options", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { 42, nil, "columns must be a column name or a list of names" },
    { {}, nil, "columns must not be empty" },
    { { [1] = "name", [3] = "score" }, nil, "contiguous list" },
    { { "name", "name" }, nil, "duplicate unique column 'name'" },
    { "missing", nil, "is not a column in the DataFrame" },
    { "name", "first", "unique options must be a table" },
    { "name", { keep = 42 }, "unique keep must be a non-empty string" },
    { "name", { keep = "" }, "unique keep must be a non-empty string" },
    { "name", { keep = "middle" }, "unique keep must be one of" },
    { "name", { maintain_order = 1 }, "unique maintain_order must be a boolean" },
    { "name", { sort = true }, "unknown field 'sort'" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:unique(case[1], case[2]) end)
    eq(ok, false, "invalid unique arguments accepted")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:unique() end)
  eq(ok, false, "closed unique accepted")
  truthy(tostring(err):find("closed", 1, true), "unique closed-frame error")
end)

test("explode flattens list columns and handles nulls", function()
  local path = new_temp_path(".json")
  local file = assert(io.open(path, "w"))
  file:write('[{"id":1,"tag":["a","b"]},' ..
    '{"id":2,"tag":[]},{"id":3,"tag":null},' ..
    '{"id":4,"tag":["c"]}]')
  file:close()
  local df = polars.read_json(path)
  eq(df:schema().tag, "list[str]")

  local exploded = df:explode("tag")
  eq(exploded:shape(), 5)
  eq(table.concat(exploded:columns(), ","), "id,tag")
  local rows = exploded:to_table()
  eq(rows[1].id, 1)
  eq(rows[1].tag, "a")
  eq(rows[2].id, 1)
  eq(rows[2].tag, "b")
  eq(find_row(rows, { id = 2 }).tag, polars.null)
  eq(find_row(rows, { id = 3 }).tag, polars.null)
  eq(find_row(rows, { id = 4 }).tag, "c")
  exploded:close()

  local empty_dropped = df:explode("tag", { empty_as_null = false })
  eq(empty_dropped:shape(), 4)
  for _, row in ipairs(empty_dropped:to_table()) do
    truthy(row.id ~= 2, "empty list should be dropped")
  end
  empty_dropped:close()

  local null_dropped = df:explode("tag", { keep_nulls = false })
  eq(null_dropped:shape(), 4)
  for _, row in ipairs(null_dropped:to_table()) do
    truthy(row.id ~= 3, "null list should be dropped")
  end
  null_dropped:close()

  local listed = df:explode({ "tag" })
  eq(listed:shape(), 5)
  listed:close()
  df:close()
end)

test("explode rejects non-list columns and malformed options", function()
  local path = new_temp_path(".json")
  local file = assert(io.open(path, "w"))
  file:write('[{"id":1,"tag":["a"]},{"id":2,"tag":["b"]}]')
  file:close()
  local df = polars.read_json(path)
  local cases = {
    { nil, nil, "columns must be a column name or a list of names" },
    { {}, nil, "columns must not be empty" },
    { { "tag", "tag" }, nil, "duplicate explode column 'tag'" },
    { "missing", nil, "is not a column in the DataFrame" },
    { "id", nil, "expected a list" },
    { "tag", "yes", "explode options must be a table" },
    { "tag", { keep_nulls = 1 }, "keep_nulls must be a boolean" },
    { "tag", { empty_as_null = "yes" }, "empty_as_null must be a boolean" },
    { "tag", { flatten = true }, "unknown field 'flatten'" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:explode(case[1], case[2]) end)
    eq(ok, false, "invalid explode arguments accepted")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:explode("tag") end)
  eq(ok, false, "closed explode accepted")
  truthy(tostring(err):find("closed", 1, true), "explode closed-frame error")
end)

test("read_csv skips rows after the header and composes with n_rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("metadata\nid,value\n1,10\n2,20\n3,30\n4,40\n")
  file:close()

  local window = polars.read_csv(path, {
    skip_rows = 1,
    skip_rows_after_header = 1,
    n_rows = 2,
  })
  eq(window:shape(), 2)
  eq(window:schema().id, "i64")
  local rows = window:to_table()
  eq(rows[1].id, 2)
  eq(rows[1].value, 20)
  eq(rows[2].id, 3)
  eq(rows[2].value, 30)
  window:close()

  local tail = polars.read_csv(path, {
    skip_rows = 1,
    skip_rows_after_header = 3,
  })
  eq(tail:shape(), 1)
  eq(tail:to_table()[1].id, 4)
  tail:close()

  local unchanged = polars.read_csv(path, {
    skip_rows = 1,
    skip_rows_after_header = 0,
  })
  eq(unchanged:shape(), 4)
  unchanged:close()

  local headerless_path = new_temp_path(".csv")
  local headerless_file = assert(io.open(headerless_path, "w"))
  headerless_file:write("1,10\n2,20\n3,30\n")
  headerless_file:close()
  local headerless = polars.read_csv(headerless_path, {
    header = false,
    skip_rows_after_header = 1,
  })
  eq(headerless:shape(), 2)
  eq(headerless:to_table()[1].column_1, 2)
  headerless:close()
end)

test("read_csv decimal_comma parses comma decimals", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id;price\n1;1,5\n2;2,25\n3;3,75\n")
  file:close()

  local df = polars.read_csv(path, {
    delimiter = ";",
    decimal_comma = true,
  })
  eq(df:schema().price, "f64")
  local rows = df:to_table()
  eq(rows[1].price, 1.5)
  eq(rows[2].price, 2.25)
  eq(rows[3].price, 3.75)
  df:close()

  local combined = polars.read_csv(path, {
    delimiter = ";",
    decimal_comma = true,
    columns = { "price" },
    skip_rows_after_header = 1,
    n_rows = 1,
  })
  eq(combined:shape(), 1)
  eq(table.concat(combined:columns(), ","), "price")
  eq(combined:to_table()[1].price, 2.25)
  combined:close()

  local plain = polars.read_csv(path, { delimiter = ";" })
  eq(plain:schema().price, "str")
  eq(plain:to_table()[1].price, "1,5")
  plain:close()
end)

test("read_csv rejects invalid extended dialect options", function()
  local cases = {
    { { skip_rows_after_header = -1 },
      "skip_rows_after_header must be a non-negative integer" },
    { { skip_rows_after_header = 1.5 },
      "skip_rows_after_header must be a non-negative integer" },
    { { skip_rows_after_header = "2" },
      "skip_rows_after_header must be a non-negative integer" },
    { { skip_rows_after_header = true },
      "skip_rows_after_header must be a non-negative integer" },
    { { skip_rows_after_header = math.huge },
      "skip_rows_after_header must be a non-negative integer" },
    { { skip_rows_after_header = 2 ^ 53 },
      "skip_rows_after_header must be a non-negative integer" },
    { { decimal_comma = 1 }, "decimal_comma must be a boolean" },
    { { decimal_comma = "yes" }, "decimal_comma must be a boolean" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(polars.read_csv, fixture, case[1])
    eq(ok, false, "invalid extended CSV option accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
end)

test("fill_nan replaces NaN values and preserves nulls", function()
  local source = polars.read_csv(fixture)
  local df = source:sql([[
    SELECT "score",
           CASE WHEN "score" = 7 THEN NULL
                WHEN "score" = 10 THEN 0.0 / 0.0
                ELSE CAST("score" AS DOUBLE) END AS "x"
    FROM df
  ]])
  local filled = df:fill_nan(2.5)
  eq(filled:schema().x, "f64")
  eq(table.concat(filled:columns(), ","), "score,x")
  local rows = filled:to_table()
  eq(rows[1].score, 10)
  eq(rows[1].x, 2.5)
  eq(rows[2].score, 7)
  eq(rows[2].x, polars.null)
  eq(rows[3].x, 12)
  local out = new_temp_path(".csv")
  df:write_csv(out)
  truthy(read_file(out):find(",NaN\n", 1, true),
    "fill_nan changed the input frame")
  filled:close()
  df:close()
  source:close()
end)

test("fill_nan scopes columns and rejects invalid values", function()
  local source = polars.read_csv(fixture)
  local df = source:sql([[
    SELECT "score",
           CASE WHEN "score" = 10 THEN 0.0 / 0.0
                ELSE CAST("score" AS DOUBLE) END AS "x",
           CASE WHEN "score" = 10 THEN 0.0 / 0.0
                ELSE CAST("score" AS DOUBLE) END AS "y"
    FROM df
  ]])
  local filled = df:fill_nan(3, "x")
  local out = new_temp_path(".csv")
  filled:write_csv(out)
  local raw = read_file(out)
  local x_value, y_value = raw:match("\n10,([^,\n]+),([^\n]+)")
  truthy(x_value ~= nil, "missing first data row in fill_nan output")
  eq(tonumber(x_value), 3)
  eq(y_value, "NaN", "unselected column changed")

  local untouched = df:fill_nan(1, "score")
  eq(untouched:to_table()[1].score, 10, "non-float column changed")
  untouched:close()

  local text_only = source:sql('SELECT "name", "team" FROM df')
  local unchanged = text_only:fill_nan(1)
  eq(unchanged:shape(), text_only:shape())
  eq(table.concat(unchanged:columns(), ","), "name,team")
  unchanged:close()
  text_only:close()

  local value_cases = {
    { "2", "finite number" },
    { 0 / 0, "finite number" },
    { math.huge, "finite number" },
    { -math.huge, "finite number" },
    { true, "finite number" },
    { {}, "finite number" },
  }
  for _, case in ipairs(value_cases) do
    local ok, err = pcall(function() df:fill_nan(case[1]) end)
    eq(ok, false, "invalid fill_nan value accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  local subset_cases = {
    { 42, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { [1] = "score", [3] = "x" }, "contiguous list" },
    { { "score", "score" }, "duplicate fill_nan column 'score'" },
    { { "missing" }, "is not a column in the DataFrame" },
  }
  for _, case in ipairs(subset_cases) do
    local ok, err = pcall(function() df:fill_nan(0, case[1]) end)
    eq(ok, false, "invalid fill_nan subset accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  filled:close()
  df:close()
  source:close()
  local ok, err = pcall(function() df:fill_nan(0) end)
  eq(ok, false, "closed fill_nan accepted")
  truthy(tostring(err):find("closed", 1, true), "closed fill_nan error")
end)

test("drop_nans removes NaN rows and keeps nulls", function()
  local source = polars.read_csv(fixture)
  local df = source:sql([[
    SELECT "score",
           CASE WHEN "score" = 7 THEN NULL
                WHEN "score" = 10 THEN 0.0 / 0.0
                ELSE CAST("score" AS DOUBLE) END AS "x"
    FROM df
  ]])
  local dropped = df:drop_nans()
  eq(dropped:shape(), 4)
  eq(dropped:schema().x, "f64")
  local rows = dropped:to_table()
  eq(rows[1].score, 7)
  eq(rows[1].x, polars.null, "null row was dropped")
  eq(rows[2].score, 12)
  dropped:close()

  local pair = source:sql([[
    SELECT "score",
           CASE WHEN "score" = 10 THEN 0.0 / 0.0
                ELSE CAST("score" AS DOUBLE) END AS "x",
           CASE WHEN "score" = 7 THEN 0.0 / 0.0
                ELSE CAST("score" AS DOUBLE) END AS "y"
    FROM df
  ]])
  local by_x = pair:drop_nans("x")
  eq(by_x:shape(), 4)
  eq(by_x:to_table()[1].score, 7,
    "subset should ignore NaN in an unselected column")
  by_x:close()

  local both = pair:drop_nans({ "x", "y" })
  eq(both:shape(), 3)
  eq(both:to_table()[1].score, 12)
  both:close()

  local by_score = pair:drop_nans("score")
  eq(by_score:shape(), 5, "non-float subset should keep every row")
  by_score:close()

  local text_only = source:sql('SELECT "name", "team" FROM df')
  local unchanged = text_only:drop_nans()
  eq(unchanged:shape(), text_only:shape())
  unchanged:close()
  text_only:close()
  pair:close()
  df:close()
  source:close()
end)

test("drop_nans rejects invalid subsets", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { 42, "columns must be a column name or a list of names" },
    { true, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { [1] = "name", [3] = "score" }, "contiguous list" },
    { { "" }, "entries must be non-empty strings" },
    { { 42 }, "entries must be non-empty strings" },
    { { "name", "name" }, "duplicate drop_nans column 'name'" },
    { { "missing" }, "is not a column in the DataFrame" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:drop_nans(case[1]) end)
    eq(ok, false, "invalid drop_nans subset accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:drop_nans() end)
  eq(ok, false, "closed drop_nans accepted")
  truthy(tostring(err):find("closed", 1, true), "closed drop_nans error")
end)

test("read_csv raise_if_empty allows an empty file", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:close()

  local ok, err = pcall(polars.read_csv, path)
  eq(ok, false, "empty CSV accepted by default")
  truthy(tostring(err):lower():find("empty", 1, true),
    "empty CSV error: " .. tostring(err))

  local df = polars.read_csv(path, { raise_if_empty = false })
  eq(df:shape(), 0)
  eq(#df:columns(), 0)
  df:close()

  local custom = polars.read_csv(path, {
    raise_if_empty = false,
    delimiter = ";",
  })
  eq(custom:shape(), 0)
  custom:close()

  local header_path = new_temp_path(".csv")
  local header_file = assert(io.open(header_path, "w"))
  header_file:write("id,name\n")
  header_file:close()
  local headed = polars.read_csv(header_path, { raise_if_empty = false })
  eq(headed:shape(), 0)
  eq(table.concat(headed:columns(), ","), "id,name")
  headed:close()

  ok, err = pcall(polars.read_csv, path, { raise_if_empty = true })
  eq(ok, false, "explicit raise_if_empty = true accepted an empty file")
  truthy(tostring(err):lower():find("empty", 1, true),
    "explicit empty CSV error: " .. tostring(err))
end)

test("read_csv raise_if_empty rejects non-booleans and keeps parse errors", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\n1,2\n3,4,5\n")
  file:close()
  for _, value in ipairs({ 1, 0, "false", {}, function() end }) do
    local ok, err = pcall(polars.read_csv, path, { raise_if_empty = value })
    eq(ok, false, "invalid raise_if_empty accepted")
    truthy(tostring(err):find("raise_if_empty", 1, true),
      "raise_if_empty option name: " .. tostring(err))
    truthy(tostring(err):find("boolean", 1, true),
      "raise_if_empty boolean guidance: " .. tostring(err))
  end
  local ok, err = pcall(polars.read_csv, path, { raise_if_empty = false })
  eq(ok, false, "malformed CSV accepted with raise_if_empty = false")
  truthy(tostring(err):find("fields", 1, true) or
    tostring(err):find("CSV", 1, true), "malformed CSV error: " .. tostring(err))
end)

test("CSV writer include_bom writes and reads a UTF-8 BOM", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  eq(df:write_csv(out, { include_bom = true }), df,
    "include_bom return value")
  local raw = read_file(out)
  eq(raw:sub(1, 3), "\239\187\191", "UTF-8 BOM")
  truthy(raw:find("\239\187\191id,name,note\n", 1, true), "BOM header")
  local loaded = polars.read_csv(out)
  check_roundtrip_frame(loaded)
  loaded:close()

  df:write_csv(out, {
    include_bom = true,
    delimiter = ";",
    header = false,
    null_value = "NA",
  })
  raw = read_file(out)
  eq(raw:sub(1, 3), "\239\187\191", "combined UTF-8 BOM")
  truthy(raw:find("1;ana;hello, world\n", 1, true),
    "BOM headerless record")
  truthy(raw:find("3;caio;NA\n", 1, true), "BOM combined null placeholder")
  loaded = polars.read_csv(out, { delimiter = ";", header = false })
  eq(loaded:shape(), 3)
  eq(loaded:to_table()[1].column_2, "ana")
  loaded:close()

  df:write_csv(out, {})
  truthy(read_file(out):sub(1, 3) ~= "\239\187\191",
    "default CSV output should not have a BOM")
  df:close()
end)

test("CSV writer decimal_comma writes comma decimals and round-trips", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id;price\n1;1.5\n2;2.25\n3;3\n")
  file:close()
  local df = polars.read_csv(path, { delimiter = ";" })
  eq(df:schema().price, "f64")
  local out = new_temp_path(".csv")

  eq(df:write_csv(out, {
    delimiter = ";",
    decimal_comma = true,
  }), df, "decimal_comma return value")
  local raw = read_file(out)
  truthy(raw:find("id;price\n", 1, true), "decimal_comma header")
  truthy(raw:find("1;1,5\n", 1, true), "comma decimal first row")
  truthy(raw:find("2;2,25\n", 1, true), "comma decimal second row")
  local loaded = polars.read_csv(out, {
    delimiter = ";",
    decimal_comma = true,
  })
  eq(loaded:schema().price, "f64")
  local rows = loaded:to_table()
  eq(rows[1].price, 1.5)
  eq(rows[2].price, 2.25)
  eq(rows[3].price, 3)
  loaded:close()

  df:write_csv(out, { delimiter = ";" })
  raw = read_file(out)
  truthy(raw:find("1;1.5\n", 1, true), "default decimal separator")
  truthy(not raw:find("1;1,5\n", 1, true),
    "decimal_comma leaked into the default writer")

  df:write_csv(out, {
    delimiter = ";",
    header = false,
    decimal_comma = true,
    float_precision = 1,
  })
  raw = read_file(out)
  truthy(raw:find("1;1,5\n", 1, true),
    "decimal_comma combined with header and precision")
  loaded = polars.read_csv(out, {
    delimiter = ";",
    header = false,
    decimal_comma = true,
    rename_columns = { "id", "price" },
  })
  eq(loaded:to_table()[1].price, 1.5)
  loaded:close()
  df:close()
end)

test("CSV writer BOM and decimal options reject non-booleans", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".csv")
  for _, key in ipairs({ "include_bom", "decimal_comma" }) do
    for _, value in ipairs({ 1, 0, "true", {}, function() end }) do
      local ok, err = pcall(function()
        df:write_csv(out, { [key] = value })
      end)
      eq(ok, false, key .. " accepted a non-boolean value")
      truthy(tostring(err):find(key, 1, true),
        "expected option name in: " .. tostring(err))
      truthy(tostring(err):find("boolean", 1, true),
        "expected boolean guidance in: " .. tostring(err))
    end
  end
  df:close()
  local ok, err = pcall(function()
    df:write_csv(out, { include_bom = true })
  end)
  eq(ok, false, "closed include_bom accepted")
  truthy(tostring(err):find("closed", 1, true), "closed include_bom error")
end)

test("shift moves values and preserves the schema", function()
  local df = polars.read_csv(fixture)
  local shifted = df:shift(1)
  eq(shifted:shape(), df:shape())
  eq(table.concat(shifted:columns(), ","), "name,team,score,active")
  eq(shifted:schema().score, "i64")
  local rows = shifted:to_table()
  eq(rows[1].name, polars.null)
  eq(rows[1].team, polars.null)
  eq(rows[1].score, polars.null)
  eq(rows[1].active, polars.null)
  eq(rows[2].name, "ana")
  eq(rows[2].score, 10)
  eq(rows[5].name, "duda")
  shifted:close()

  local subset = df:shift(-1, { "score" })
  eq(table.concat(subset:columns(), ","), "name,team,score,active")
  rows = subset:to_table()
  eq(rows[1].name, "ana")
  eq(rows[1].score, 7)
  eq(rows[2].score, 12)
  eq(rows[4].score, 9)
  eq(rows[5].score, polars.null)
  subset:close()

  local unchanged = df:shift(0)
  eq(unchanged:to_table()[1].name, "ana")
  eq(unchanged:to_table()[5].score, 9)
  unchanged:close()
  eq(df:to_table()[1].name, "ana", "shift changed the input frame")
  df:close()
end)

test("shift rejects invalid periods and subsets", function()
  local df = polars.read_csv(fixture)
  for _, period in ipairs({ 1.5, "1", true, {}, math.huge,
      9007199254740992 }) do
    local ok, err = pcall(function() df:shift(period) end)
    eq(ok, false, "invalid shift period accepted")
    truthy(tostring(err):find("integer", 1, true),
      "shift period error: " .. tostring(err))
  end
  local cases = {
    { 42, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { [1] = "score", [3] = "active" }, "contiguous list" },
    { { "score", "score" }, "duplicate shift column 'score'" },
    { { "missing" }, "is not a column in the DataFrame" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:shift(1, case[1]) end)
    eq(ok, false, "invalid shift subset accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:shift(1) end)
  eq(ok, false, "closed shift accepted")
  truthy(tostring(err):find("closed", 1, true), "closed shift error")
end)

test("clip clamps numeric columns and preserves nulls", function()
  local df = polars.read_csv(fixture)
  local clipped = df:clip(7, 10)
  eq(clipped:shape(), df:shape())
  eq(table.concat(clipped:columns(), ","), "name,team,score,active")
  eq(clipped:schema().score, "i64")
  local rows = clipped:to_table()
  eq(rows[1].score, 10)
  eq(rows[2].score, 7)
  eq(rows[3].score, 10)
  eq(rows[4].score, 7)
  eq(rows[5].score, 9)
  eq(rows[1].name, "ana")
  eq(rows[4].active, true)
  clipped:close()

  local floated = df:sql([[
    SELECT "score",
           CASE WHEN "score" = 5 THEN NULL
                ELSE CAST("score" AS DOUBLE) END AS "f"
    FROM df
  ]])
  local finite = floated:clip(8, 10, "f")
  eq(finite:schema().f, "f64")
  rows = finite:to_table()
  eq(rows[1].f, 10)
  eq(rows[2].f, 8)
  eq(rows[3].f, 10)
  eq(rows[4].f, polars.null, "clip replaced a null")
  eq(rows[5].f, 9)
  finite:close()

  local only_numbers = df:sql('SELECT "name", "score" FROM df')
  local unchanged = only_numbers:clip(0, 100)
  eq(unchanged:to_table()[1].name, "ana")
  eq(unchanged:to_table()[3].score, 12)
  unchanged:close()
  only_numbers:close()
  floated:close()
  eq(df:to_table()[3].score, 12, "clip changed the input frame")
  df:close()
end)

test("clip rejects invalid bounds and subsets", function()
  local df = polars.read_csv(fixture)
  local value_cases = {
    { "7", 10, "finite number" },
    { 0 / 0, 10, "finite number" },
    { math.huge, 10, "finite number" },
    { 0, -math.huge, "finite number" },
    { 10, 7, "must not be greater than maximum" },
    { 2.5, 8, "must be an integer" },
  }
  for _, case in ipairs(value_cases) do
    local ok, err = pcall(function() df:clip(case[1], case[2]) end)
    eq(ok, false, "invalid clip bound accepted")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  local subset_cases = {
    { 42, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { [1] = "score", [3] = "active" }, "contiguous list" },
    { { "score", "score" }, "duplicate clip column 'score'" },
    { { "missing" }, "is not a column in the DataFrame" },
    { { "name" }, "expected a numeric column" },
  }
  for _, case in ipairs(subset_cases) do
    local ok, err = pcall(function() df:clip(0, 10, case[1]) end)
    eq(ok, false, "invalid clip subset accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:clip(0, 10) end)
  eq(ok, false, "closed clip accepted")
  truthy(tostring(err):find("closed", 1, true), "closed clip error")
end)

test("is_duplicated and is_unique append Boolean markers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,team\n1,red\n1,red\n2,blue\n3,green\n2,blue\n")
  file:close()
  local df = polars.read_csv(path)

  local duplicated = df:is_duplicated()
  eq(table.concat(duplicated:columns(), ","), "id,team,duplicated")
  local rows = duplicated:to_table()
  eq(rows[1].duplicated, true)
  eq(rows[2].duplicated, true)
  eq(rows[3].duplicated, true)
  eq(rows[4].duplicated, false)
  eq(rows[5].duplicated, true)
  duplicated:close()

  local unique = df:is_unique("only")
  eq(table.concat(unique:columns(), ","), "id,team,only")
  rows = unique:to_table()
  eq(rows[1].only, false)
  eq(rows[3].only, false)
  eq(rows[4].only, true)
  unique:close()

  local renamed = df:is_duplicated("repeat")
  eq(renamed:columns()[3], "repeat")
  renamed:close()
  eq(table.concat(df:columns(), ","), "id,team",
    "duplicate marker changed the input frame")
  df:close()

  local single = polars.read_csv(path):head(1)
  eq(single:is_unique():to_table()[1].unique, true)
  single:close()
end)

test("is_duplicated and is_unique reject names and closed frames", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:is_duplicated("score") end)
  eq(ok, false, "colliding duplicate marker name accepted")
  truthy(tostring(err):find("already exists", 1, true),
    "duplicate marker collision error: " .. tostring(err))
  ok, err = pcall(function() df:is_unique("team") end)
  eq(ok, false, "colliding unique marker name accepted")
  truthy(tostring(err):find("already exists", 1, true),
    "unique marker collision error: " .. tostring(err))
  for _, value in ipairs({ "", 42, true, {} }) do
    ok, err = pcall(function() df:is_duplicated(value) end)
    eq(ok, false, "invalid duplicate marker name accepted")
    truthy(tostring(err):find("non-empty string", 1, true),
      "duplicate marker name error: " .. tostring(err))
    ok, err = pcall(function() df:is_unique(value) end)
    eq(ok, false, "invalid unique marker name accepted")
    truthy(tostring(err):find("non-empty string", 1, true),
      "unique marker name error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:is_duplicated() end)
  eq(ok, false, "closed is_duplicated accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_duplicated error")
  ok, err = pcall(function() df:is_unique() end)
  eq(ok, false, "closed is_unique accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_unique error")
end)

test("read_csv infer_schema_length controls dtype inference", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,score\n1,10\n2,20\n3,30\n")
  file:close()

  local default = polars.read_csv(path)
  eq(default:schema().score, "i64")
  eq(default:to_table()[1].score, 10)
  default:close()

  local strings = polars.read_csv(path, { infer_schema_length = 0 })
  eq(strings:schema().id, "str")
  eq(strings:schema().score, "str")
  eq(strings:to_table()[1].score, "10")
  strings:close()

  local first_row = polars.read_csv(path, { infer_schema_length = 1 })
  eq(first_row:schema().score, "i64")
  eq(first_row:to_table()[3].score, 30)
  first_row:close()

  local typed = polars.read_csv(path, {
    infer_schema_length = 0,
    dtypes = { score = "i64" },
  })
  eq(typed:schema().score, "i64")
  eq(typed:to_table()[1].score, 10)
  typed:close()

  local combined = polars.read_csv(path, {
    infer_schema_length = 0,
    columns = { "score", "id" },
    rename_columns = { "points", "key" },
    n_rows = 2,
  })
  eq(table.concat(combined:columns(), ","), "points,key")
  eq(combined:schema().points, "str")
  eq(combined:shape(), 2)
  eq(combined:to_table()[1].points, "10")
  combined:close()

  local headerless_path = new_temp_path(".csv")
  local headerless_file = assert(io.open(headerless_path, "w"))
  headerless_file:write("1;10\n2;20\n")
  headerless_file:close()
  local headerless = polars.read_csv(headerless_path, {
    delimiter = ";",
    header = false,
    infer_schema_length = 0,
    n_rows = 1,
  })
  eq(headerless:schema().column_1, "str")
  eq(headerless:schema().column_2, "str")
  eq(headerless:shape(), 1)
  headerless:close()

  local empty_path = new_temp_path(".csv")
  local empty_file = assert(io.open(empty_path, "w"))
  empty_file:close()
  local relaxed = polars.read_csv(empty_path, {
    infer_schema_length = 0,
    raise_if_empty = false,
  })
  eq(relaxed:shape(), 0)
  relaxed:close()
end)

test("read_csv infer_schema_length rejects invalid values", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,score\n1,10\n")
  file:close()
  for _, value in ipairs({ -1, 1.5, "1", true, {}, math.huge, 0 / 0,
      9007199254740992 }) do
    local ok, err = pcall(polars.read_csv, path, {
      infer_schema_length = value,
    })
    eq(ok, false, "invalid infer_schema_length accepted")
    truthy(tostring(err):find("infer_schema_length", 1, true),
      "infer_schema_length option name: " .. tostring(err))
    truthy(tostring(err):find("non-negative integer", 1, true),
      "infer_schema_length guidance: " .. tostring(err))
  end
end)

test("fill_null_forward and fill_null_backward carry values", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,note\n1,one\n2,\n3,\n4,four\n5,\n")
  file:close()
  local df = polars.read_csv(path)

  local forward = df:fill_null_forward()
  eq(forward:shape(), df:shape())
  eq(table.concat(forward:columns(), ","), "id,note")
  eq(forward:schema().note, "str")
  local rows = forward:to_table()
  eq(rows[1].note, "one")
  eq(rows[2].note, "one")
  eq(rows[3].note, "one")
  eq(rows[4].note, "four")
  eq(rows[5].note, "four")
  forward:close()

  local backward = df:fill_null_backward()
  rows = backward:to_table()
  eq(rows[1].note, "one")
  eq(rows[2].note, "four")
  eq(rows[3].note, "four")
  eq(rows[4].note, "four")
  eq(rows[5].note, polars.null)
  backward:close()

  local scoped = df:fill_null_forward("id")
  eq(scoped:to_table()[2].note, polars.null,
    "forward fill touched an unselected column")
  scoped:close()
  local scoped_back = df:fill_null_backward({ "id" })
  eq(scoped_back:to_table()[3].note, polars.null,
    "backward fill touched an unselected column")
  scoped_back:close()
  eq(df:to_table()[2].note, polars.null, "fill direction changed the input")
  df:close()
end)

test("fill_null direction rejects invalid subsets and closed frames", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { 42, "columns must be a column name or a list of names" },
    { true, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { [1] = "score", [3] = "active" }, "contiguous list" },
    { { "score", "score" }, "duplicate fill_null_" },
    { { "missing" }, "is not a column in the DataFrame" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:fill_null_forward(case[1]) end)
    eq(ok, false, "invalid fill_null_forward subset accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
    ok, err = pcall(function() df:fill_null_backward(case[1]) end)
    eq(ok, false, "invalid fill_null_backward subset accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:fill_null_forward() end)
  eq(ok, false, "closed fill_null_forward accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed fill_null_forward error")
  ok, err = pcall(function() df:fill_null_backward() end)
  eq(ok, false, "closed fill_null_backward accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed fill_null_backward error")
end)

test("gather_every returns a strided row window", function()
  local df = polars.read_csv(fixture)
  local even = df:gather_every(2)
  eq(even:shape(), 3)
  eq(table.concat(even:columns(), ","), "name,team,score,active")
  eq(even:schema().score, "i64")
  local rows = even:to_table()
  eq(rows[1].name, "ana")
  eq(rows[2].name, "caio")
  eq(rows[3].name, "eva")
  even:close()

  local odd = df:gather_every(2, 1)
  eq(odd:shape(), 2)
  rows = odd:to_table()
  eq(rows[1].name, "bia")
  eq(rows[2].name, "duda")
  odd:close()

  local all = df:gather_every(1)
  eq(all:shape(), df:shape())
  eq(all:to_table()[1].name, "ana")
  all:close()

  local past = df:gather_every(2, 6)
  eq(past:shape(), 0)
  eq(table.concat(past:columns(), ","), "name,team,score,active")
  past:close()

  local sparse = df:gather_every(10)
  eq(sparse:shape(), 1)
  eq(sparse:to_table()[1].name, "ana")
  sparse:close()
  eq(df:to_table()[1].name, "ana", "gather_every changed the input frame")
  df:close()
end)

test("gather_every rejects invalid counts and offsets", function()
  local df = polars.read_csv(fixture)
  for _, value in ipairs({ 0, -1, 1.5, "2", true, {}, math.huge,
      9007199254740992 }) do
    local ok, err = pcall(function() df:gather_every(value) end)
    eq(ok, false, "invalid gather_every n accepted")
    truthy(tostring(err):find("positive integer", 1, true),
      "gather_every n error: " .. tostring(err))
  end
  for _, value in ipairs({ -1, 1.5, "0", true, {}, math.huge,
      9007199254740992 }) do
    local ok, err = pcall(function() df:gather_every(2, value) end)
    eq(ok, false, "invalid gather_every offset accepted")
    truthy(tostring(err):find("non-negative integer", 1, true),
      "gather_every offset error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:gather_every(2) end)
  eq(ok, false, "closed gather_every accepted")
  truthy(tostring(err):find("closed", 1, true), "closed gather_every error")
end)

test("null_mask marks rows with any null", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,note,score\n1,one,10\n2,,20\n3,three,\n,four,40\n")
  file:close()
  local df = polars.read_csv(path)
  local masked = df:null_mask()
  eq(table.concat(masked:columns(), ","), "id,note,score,has_nulls")
  eq(masked:shape(), df:shape())
  local rows = masked:to_table()
  eq(rows[1].has_nulls, false)
  eq(rows[2].has_nulls, true)
  eq(rows[3].has_nulls, true)
  eq(rows[4].has_nulls, true)
  masked:close()

  local custom = df:null_mask("missing")
  eq(custom:columns()[4], "missing")
  eq(custom:to_table()[2].missing, true)
  custom:close()

  local clean = polars.read_csv(fixture):null_mask()
  for _, row in ipairs(clean:to_table()) do
    eq(row.has_nulls, false)
  end
  clean:close()
  eq(table.concat(df:columns(), ","), "id,note,score",
    "null_mask changed the input frame")
  df:close()
end)

test("null_mask rejects names, empty frames, and closed handles", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:null_mask("score") end)
  eq(ok, false, "colliding null mask name accepted")
  truthy(tostring(err):find("already exists", 1, true),
    "null mask collision error: " .. tostring(err))
  for _, value in ipairs({ "", 42, true, {} }) do
    ok, err = pcall(function() df:null_mask(value) end)
    eq(ok, false, "invalid null mask name accepted")
    truthy(tostring(err):find("non-empty string", 1, true),
      "null mask name error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:null_mask() end)
  eq(ok, false, "closed null_mask accepted")
  truthy(tostring(err):find("closed", 1, true), "closed null_mask error")

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:close()
  local empty = polars.read_csv(path, { raise_if_empty = false })
  ok, err = pcall(function() empty:null_mask() end)
  eq(ok, false, "null_mask accepted a zero-column frame")
  truthy(tostring(err):find("at least one column", 1, true),
    "zero-column null_mask error: " .. tostring(err))
  empty:close()
end)

test("read_json infer_schema_length controls JSON Lines inference", function()
  local path = new_temp_path(".jsonl")
  local file = assert(io.open(path, "w"))
  file:write('{"x":1}\n{"x":2}\n{"x":3}\n')
  file:close()
  local positive = polars.read_json(path, {
    format = "lines",
    infer_schema_length = 2,
  })
  eq(positive:schema().x, "i64")
  eq(positive:shape(), 3)
  eq(positive:to_table()[3].x, 3)
  positive:close()

  local mixed = new_temp_path(".jsonl")
  local mixed_file = assert(io.open(mixed, "w"))
  mixed_file:write('{"x":1}\n{"x":2.5}\n{"x":3}\n')
  mixed_file:close()
  local full = polars.read_json(mixed, {
    format = "lines",
    infer_schema_length = 0,
  })
  eq(full:schema().x, "f64")
  local rows = full:to_table()
  eq(rows[1].x, 1)
  eq(rows[2].x, 2.5)
  eq(rows[3].x, 3)
  full:close()

  local projected = polars.read_json(path, {
    format = "lines",
    infer_schema_length = 0,
    columns = { "x" },
  })
  eq(table.concat(projected:columns(), ","), "x")
  eq(projected:to_table()[1].x, 1)
  projected:close()

  local array_path = new_temp_path(".json")
  local array_file = assert(io.open(array_path, "w"))
  array_file:write('[{"x":1},{"x":2}]')
  array_file:close()
  local array = polars.read_json(array_path, { infer_schema_length = 1 })
  eq(array:shape(), 2)
  eq(array:schema().x, "i64")
  array:close()
end)

test("read_json infer_schema_length rejects invalid values and mismatches", function()
  local path = new_temp_path(".jsonl")
  local file = assert(io.open(path, "w"))
  file:write('{"x":1}\n{"x":2.5}\n')
  file:close()
  for _, value in ipairs({ -1, 1.5, "1", true, {}, math.huge, 0 / 0,
      9007199254740992 }) do
    local ok, err = pcall(polars.read_json, path, {
      format = "lines",
      infer_schema_length = value,
    })
    eq(ok, false, "invalid JSON infer_schema_length accepted")
    truthy(tostring(err):find("infer_schema_length", 1, true),
      "JSON infer_schema_length option name: " .. tostring(err))
    truthy(tostring(err):find("non-negative integer", 1, true),
      "JSON infer_schema_length guidance: " .. tostring(err))
  end

  local ok, err = pcall(polars.read_json, path, {
    format = "lines",
    infer_schema_length = 1,
  })
  eq(ok, false, "inference window too small did not fail the read")
  truthy(tostring(err):find("parse", 1, true) or
    tostring(err):find("Int64", 1, true),
    "inference mismatch error: " .. tostring(err))
end)

test("take selects rows in the requested order", function()
  local df = polars.read_csv(fixture)
  local picked = df:take({ 2, 4 })
  eq(picked:shape(), 2)
  eq(table.concat(picked:columns(), ","), "name,team,score,active")
  eq(picked:schema().score, "i64")
  local rows = picked:to_table()
  eq(rows[1].name, "bia")
  eq(rows[1].score, 7)
  eq(rows[2].name, "duda")
  picked:close()

  local negative = df:take({ -1, -2 })
  eq(negative:shape(), 2)
  rows = negative:to_table()
  eq(rows[1].name, "eva")
  eq(rows[2].name, "duda")
  negative:close()

  local repeated = df:take({ 5, 1, 5 })
  eq(repeated:shape(), 3)
  rows = repeated:to_table()
  eq(rows[1].name, "eva")
  eq(rows[2].name, "ana")
  eq(rows[3].name, "eva")
  repeated:close()
  eq(df:to_table()[1].name, "ana", "take changed the input frame")
  df:close()
end)

test("take rejects invalid index lists", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { 42, "non-empty contiguous list" },
    { "1", "non-empty contiguous list" },
    { {}, "must not be empty" },
    { { [1] = 1, [3] = 3 }, "contiguous list" },
    { { 1, 1.5 }, "non-zero integers" },
    { { "1" }, "non-zero integers" },
    { { 0 }, "non-zero integers" },
    { { 6 }, "out of bounds" },
    { { -6 }, "out of bounds" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:take(case[1]) end)
    eq(ok, false, "invalid take index list accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:take({ 1 }) end)
  eq(ok, false, "closed take accepted")
  truthy(tostring(err):find("closed", 1, true), "closed take error")
end)

test("top_k and bottom_k keep ordered extremes", function()
  local df = polars.read_csv(fixture)
  local top = df:top_k(3, "score")
  eq(top:shape(), 3)
  eq(table.concat(top:columns(), ","), "name,team,score,active")
  local rows = top:to_table()
  eq(rows[1].name, "caio")
  eq(rows[2].name, "ana")
  eq(rows[3].name, "eva")
  top:close()

  local bottom = df:bottom_k(3, { "score" })
  eq(bottom:shape(), 3)
  rows = bottom:to_table()
  eq(rows[1].name, "duda")
  eq(rows[2].name, "bia")
  eq(rows[3].name, "eva")
  bottom:close()

  local empty = df:top_k(0, "score")
  eq(empty:shape(), 0)
  eq(table.concat(empty:columns(), ","), "name,team,score,active")
  empty:close()

  local all = df:bottom_k(100, "score")
  eq(all:shape(), df:shape())
  all:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,score\n1,\n2,5\n3,9\n")
  file:close()
  local nullable = polars.read_csv(path)
  local high = nullable:top_k(3, "score")
  rows = high:to_table()
  eq(rows[1].score, 9)
  eq(rows[2].score, 5)
  eq(rows[3].score, polars.null)
  high:close()
  local low = nullable:bottom_k(3, "score")
  rows = low:to_table()
  eq(rows[1].score, 5)
  eq(rows[2].score, 9)
  eq(rows[3].score, polars.null)
  low:close()
  nullable:close()
  eq(df:to_table()[1].name, "ana", "rank helper changed the input frame")
  df:close()
end)

test("top_k and bottom_k reject invalid counts and keys", function()
  local df = polars.read_csv(fixture)
  for _, value in ipairs({ -1, 1.5, "1", true, {}, math.huge,
      9007199254740992 }) do
    local ok, err = pcall(function() df:top_k(value, "score") end)
    eq(ok, false, "invalid top_k count accepted")
    truthy(tostring(err):find("non-negative integer", 1, true),
      "top_k count error: " .. tostring(err))
    ok, err = pcall(function() df:bottom_k(value, "score") end)
    eq(ok, false, "invalid bottom_k count accepted")
    truthy(tostring(err):find("non-negative integer", 1, true),
      "bottom_k count error: " .. tostring(err))
  end
  local key_cases = {
    { 42, "columns must be a column name" },
    { {}, "columns must not be empty" },
    { { [1] = "score", [3] = "active" }, "contiguous list" },
    { { "score", "score" }, "duplicate" },
    { { "missing" }, "is not a column in the DataFrame" },
  }
  for _, case in ipairs(key_cases) do
    local ok, err = pcall(function() df:top_k(1, case[1]) end)
    eq(ok, false, "invalid top_k keys accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
    ok, err = pcall(function() df:bottom_k(1, case[1]) end)
    eq(ok, false, "invalid bottom_k keys accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  local ok, err = pcall(function() df:top_k(1) end)
  eq(ok, false, "top_k accepted missing keys")
  truthy(tostring(err):find("columns must be a column name", 1, true),
    "top_k missing keys error: " .. tostring(err))
  ok, err = pcall(function() df:bottom_k(1) end)
  eq(ok, false, "bottom_k accepted missing keys")
  truthy(tostring(err):find("columns must be a column name", 1, true),
    "bottom_k missing keys error: " .. tostring(err))
  df:close()
  local ok, err = pcall(function() df:top_k(1, "score") end)
  eq(ok, false, "closed top_k accepted")
  truthy(tostring(err):find("closed", 1, true), "closed top_k error")
  ok, err = pcall(function() df:bottom_k(1, "score") end)
  eq(ok, false, "closed bottom_k accepted")
  truthy(tostring(err):find("closed", 1, true), "closed bottom_k error")
end)

test("to_json supports JSON Lines output", function()
  local df = polars.read_csv(fixture)
  local array = df:to_json()
  truthy(array:sub(1, 1) == "[", "default to_json is not an array")
  truthy(array:find('"name":"ana"', 1, true), "default to_json row")

  local lines = df:to_json({ format = "lines" })
  truthy(lines:sub(1, 1) == "{", "JSON Lines output starts with an object")
  truthy(not lines:find("[", 1, true), "JSON Lines output has an array bracket")
  local count = 0
  for line in lines:gmatch("[^\n]+") do
    count = count + 1
    truthy(line:sub(1, 1) == "{", "JSON Lines record is not an object")
  end
  eq(count, 5)

  local alias = df:to_json({ format = "ndjson" })
  eq(alias, lines, "ndjson alias differs from lines output")
  local empty_options = df:to_json({})
  eq(empty_options, array, "empty to_json options changed the format")

  local path = new_temp_path(".jsonl")
  local file = assert(io.open(path, "w"))
  file:write(lines)
  file:close()
  local loaded = polars.read_json(path, { format = "lines" })
  eq(loaded:shape(), df:shape())
  eq(loaded:to_table()[1].name, "ana")
  loaded:close()

  local ok, err = pcall(function() df:to_json({ format = 42 }) end)
  eq(ok, false, "non-string to_json format accepted")
  truthy(tostring(err):find("format", 1, true), "to_json format error")
  ok, err = pcall(function() df:to_json({ rows = 1 }) end)
  eq(ok, false, "unknown to_json option accepted")
  truthy(tostring(err):find("unknown field", 1, true), "to_json option error")
  df:close()
  ok, err = pcall(function() df:to_json() end)
  eq(ok, false, "closed to_json accepted")
  truthy(tostring(err):find("closed", 1, true), "closed to_json error")
end)

test("read_parquet low_memory preserves results", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { compression = "snappy" })
  local default = polars.read_parquet(path)
  local low = polars.read_parquet(path, { low_memory = true })
  eq(low:shape(), default:shape())
  eq(table.concat(low:columns(), ","), table.concat(default:columns(), ","))
  eq(low:schema().score, default:schema().score)
  eq(low:to_table()[1].name, default:to_table()[1].name)
  eq(low:to_table()[3].score, default:to_table()[3].score)
  low:close()
  default:close()

  local windowed = polars.read_parquet(path, {
    low_memory = false,
    columns = { "score", "name" },
    skip_rows = 1,
    n_rows = 2,
  })
  eq(windowed:shape(), 2)
  eq(table.concat(windowed:columns(), ","), "score,name")
  eq(windowed:to_table()[1].name, "bia")
  windowed:close()

  local ok, err = pcall(polars.read_parquet, path, { low_memory = "true" })
  eq(ok, false, "non-boolean low_memory accepted")
  truthy(tostring(err):find("low_memory", 1, true),
    "low_memory option error: " .. tostring(err))
  df:close()
end)

test("estimated_size reports frame bytes", function()
  local df = polars.read_csv(fixture)
  local bytes = df:estimated_size()
  eq(type(bytes), "number")
  truthy(bytes > 0, "estimated_size should be positive for a non-empty frame")
  df:close()
  local ok, err = pcall(function() df:estimated_size() end)
  eq(ok, false, "closed estimated_size accepted")
  truthy(tostring(err):find("closed", 1, true), "closed estimated_size error")
end)

test("transpose turns columns into rows", function()
  local df = polars.read_csv(fixture)
  local numeric = df:sql([[
    SELECT "score", CAST("score" AS DOUBLE) AS "f" FROM df
  ]])
  local transposed = numeric:transpose()
  local rows, cols = transposed:shape()
  eq(rows, 2)
  eq(cols, 5)
  eq(table.concat(transposed:columns(), ","),
    "column_0,column_1,column_2,column_3,column_4")
  eq(transposed:schema().column_0, "f64")
  local table_rows = transposed:to_table()
  eq(table_rows[1].column_0, 10)
  eq(table_rows[1].column_4, 9)
  eq(table_rows[2].column_0, 10)
  transposed:close()

  local named = numeric:transpose({ keep_names_as = "field" })
  local named_rows_count, named_cols = named:shape()
  eq(named_rows_count, 2)
  eq(named_cols, 6)
  eq(named:columns()[1], "field")
  local named_rows = named:to_table()
  eq(named_rows[1].field, "score")
  eq(named_rows[2].field, "f")
  named:close()

  eq(select(1, numeric:shape()), 5)
  numeric:close()
  df:close()
end)

test("transpose rejects invalid options and empty frames", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function()
    df:transpose({ keep_names_as = "" })
  end)
  eq(ok, false, "empty transpose name accepted")
  truthy(tostring(err):find("non-empty string", 1, true),
    "transpose name error: " .. tostring(err))
  ok, err = pcall(function() df:transpose({ names = true }) end)
  eq(ok, false, "unknown transpose option accepted")
  truthy(tostring(err):find("unknown field", 1, true),
    "transpose option error: " .. tostring(err))
  ok, err = pcall(function() df:transpose(42) end)
  eq(ok, false, "non-table transpose options accepted")
  truthy(tostring(err):find("options must be a table", 1, true),
    "transpose table error: " .. tostring(err))
  local empty = df:head(0)
  ok, err = pcall(function() empty:transpose() end)
  eq(ok, false, "empty transpose accepted")
  truthy(tostring(err):find("empty", 1, true),
    "empty transpose error: " .. tostring(err))
  empty:close()
  df:close()
  ok, err = pcall(function() df:transpose() end)
  eq(ok, false, "closed transpose accepted")
  truthy(tostring(err):find("closed", 1, true), "closed transpose error")
end)

test("is_sorted checks keys and directions", function()
  local df = polars.read_csv(fixture)
  eq(df:is_sorted("name"), true)
  eq(df:is_sorted("score"), false)
  local ascending = df:sort("score", false)
  eq(ascending:is_sorted("score"), true)
  ascending:close()
  local descending = df:sort("score", true)
  eq(descending:is_sorted("score", true), true)
  eq(descending:is_sorted("score", false), false)
  descending:close()
  local paired = df:sort({ "team", "score" }, { false, false })
  eq(paired:is_sorted({ "team", "score" }, { false, false }), true)
  paired:close()
  eq(df:is_sorted("score", true, true), false)
  df:close()
end)

test("is_sorted rejects invalid arguments", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { false, "columns must be a column name" },
    { 42, "columns must be a column name" },
    { {}, "columns must not be empty" },
    { { "missing" }, "is not a column in the DataFrame" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:is_sorted(case[1]) end)
    eq(ok, false, "invalid is_sorted columns accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  local ok, err = pcall(function() df:is_sorted() end)
  eq(ok, false, "is_sorted accepted missing columns")
  truthy(tostring(err):find("columns must be a column name", 1, true),
    "missing is_sorted columns error: " .. tostring(err))
  ok, err = pcall(function()
    df:is_sorted({ "team", "score" }, { true })
  end)
  eq(ok, false, "short descending list accepted")
  truthy(tostring(err):find("match the column count", 1, true),
    "descending count error: " .. tostring(err))
  ok, err = pcall(function() df:is_sorted({ "team", "score" }, { false }) end)
  eq(ok, false, "mismatched descending list accepted")
  truthy(tostring(err):find("match the column count", 1, true),
    "mismatched descending error: " .. tostring(err))
  ok, err = pcall(function()
    df:is_sorted({ "team", "score" }, { false, 1 })
  end)
  eq(ok, false, "non-boolean descending entry accepted")
  truthy(tostring(err):find("entries must be booleans", 1, true),
    "descending entry error: " .. tostring(err))
  ok, err = pcall(function() df:is_sorted("score", "desc") end)
  eq(ok, false, "non-boolean descending accepted")
  truthy(tostring(err):find("descending must be", 1, true),
    "descending type error: " .. tostring(err))
  ok, err = pcall(function() df:is_sorted("score", false, "last") end)
  eq(ok, false, "non-boolean nulls_last accepted")
  truthy(tostring(err):find("nulls_last must be a boolean", 1, true),
    "nulls_last error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:is_sorted("score") end)
  eq(ok, false, "closed is_sorted accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_sorted error")
end)

test("read_json ignore_errors keeps unparsable lines", function()
  local path = new_temp_path(".jsonl")
  local file = assert(io.open(path, "w"))
  file:write('{"x":1}\n{"x":2}\n{"x":"oops"}\n')
  file:close()
  local strict_ok, strict_err = pcall(polars.read_json, path, {
    format = "lines",
    infer_schema_length = 2,
  })
  eq(strict_ok, false, "strict JSON parse error was ignored")
  truthy(tostring(strict_err):find("parse", 1, true) or
    tostring(strict_err):find("Int64", 1, true),
    "strict JSON error: " .. tostring(strict_err))

  local lenient = polars.read_json(path, {
    format = "lines",
    infer_schema_length = 2,
    ignore_errors = true,
  })
  eq(lenient:shape(), 3)
  eq(lenient:schema().x, "i64")
  local rows = lenient:to_table()
  eq(rows[1].x, 1)
  eq(rows[2].x, 2)
  eq(rows[3].x, polars.null)
  lenient:close()

  local projected = polars.read_json(path, {
    format = "lines",
    infer_schema_length = 2,
    ignore_errors = true,
    columns = { "x" },
  })
  eq(table.concat(projected:columns(), ","), "x")
  eq(projected:to_table()[3].x, polars.null)
  projected:close()

  local ok, err = pcall(polars.read_json, path, {
    format = "lines",
    ignore_errors = "true",
  })
  eq(ok, false, "non-boolean ignore_errors accepted")
  truthy(tostring(err):find("ignore_errors", 1, true),
    "ignore_errors option error: " .. tostring(err))

  local array_path = new_temp_path(".json")
  local array_file = assert(io.open(array_path, "w"))
  array_file:write('[{"x":1}]')
  array_file:close()
  ok, err = pcall(polars.read_json, array_path, { ignore_errors = true })
  eq(ok, false, "JSON array accepted ignore_errors")
  truthy(tostring(err):find("ndjson", 1, true) or
    tostring(err):find("ignore_errors", 1, true),
    "array ignore_errors error: " .. tostring(err))
end)

test("read_parquet rechunk preserves results", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { compression = "snappy" })
  local default = polars.read_parquet(path)
  local rechunked = polars.read_parquet(path, { rechunk = true })
  eq(rechunked:shape(), default:shape())
  eq(table.concat(rechunked:columns(), ","),
    table.concat(default:columns(), ","))
  eq(rechunked:schema().score, default:schema().score)
  eq(rechunked:to_table()[1].name, default:to_table()[1].name)
  rechunked:close()
  default:close()

  local combined = polars.read_parquet(path, {
    low_memory = true,
    rechunk = true,
    columns = { "score", "name" },
    skip_rows = 1,
    n_rows = 2,
  })
  eq(combined:shape(), 2)
  eq(table.concat(combined:columns(), ","), "score,name")
  eq(combined:to_table()[1].name, "bia")
  combined:close()

  local ok, err = pcall(polars.read_parquet, path, { rechunk = "true" })
  eq(ok, false, "non-boolean rechunk accepted")
  truthy(tostring(err):find("rechunk", 1, true),
    "rechunk option error: " .. tostring(err))
  df:close()
end)

test("diff computes first and wider differences", function()
  local df = polars.read_csv(fixture)
  local first = df:diff(1, "score")
  eq(first:shape(), df:shape())
  eq(table.concat(first:columns(), ","), "name,team,score,active")
  eq(first:schema().score, "i64")
  local rows = first:to_table()
  eq(rows[1].score, polars.null)
  eq(rows[2].score, -3)
  eq(rows[3].score, 5)
  eq(rows[4].score, -7)
  eq(rows[5].score, 4)
  first:close()

  local wider = df:diff(2)
  rows = wider:to_table()
  eq(rows[1].name, "ana")
  eq(rows[1].score, polars.null)
  eq(rows[2].score, polars.null)
  eq(rows[3].score, 2)
  eq(rows[4].score, -2)
  eq(rows[5].score, -3)
  wider:close()

  local floats = df:sql([[
    SELECT "score", CAST("score" AS DOUBLE) AS "f" FROM df
  ]])
  local float_diff = floats:diff(1, "f")
  eq(float_diff:schema().f, "f64")
  eq(float_diff:to_table()[1].f, polars.null)
  eq(float_diff:to_table()[2].f, -3)
  float_diff:close()
  floats:close()
  eq(df:to_table()[1].score, 10, "diff changed the input frame")
  df:close()
end)

test("diff rejects invalid periods and subsets", function()
  local df = polars.read_csv(fixture)
  for _, value in ipairs({ 0, -1, 1.5, "1", true, {}, math.huge,
      9007199254740992 }) do
    local ok, err = pcall(function() df:diff(value, "score") end)
    eq(ok, false, "invalid diff period accepted")
    truthy(tostring(err):find("positive integer", 1, true),
      "diff period error: " .. tostring(err))
  end
  local subset_cases = {
    { 42, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { [1] = "score", [3] = "active" }, "contiguous list" },
    { { "score", "score" }, "duplicate diff column 'score'" },
    { { "missing" }, "is not a column in the DataFrame" },
    { { "name" }, "expected a numeric column" },
  }
  for _, case in ipairs(subset_cases) do
    local ok, err = pcall(function() df:diff(1, case[1]) end)
    eq(ok, false, "invalid diff subset accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:diff(1) end)
  eq(ok, false, "closed diff accepted")
  truthy(tostring(err):find("closed", 1, true), "closed diff error")
end)

test("sort controls null placement", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,team,score\n1,a,\n2,a,5\n3,b,9\n4,b,\n")
  file:close()
  local df = polars.read_csv(path)
  local last = df:sort("score", false, { nulls_last = true })
  local rows = last:to_table()
  eq(rows[1].id, 2)
  eq(rows[2].id, 3)
  eq(rows[3].id, 1)
  eq(rows[4].id, 4)
  last:close()

  local first = df:sort("score", false, { nulls_last = false })
  rows = first:to_table()
  eq(rows[1].score, polars.null)
  eq(rows[2].score, polars.null)
  eq(rows[3].score, 5)
  eq(rows[4].score, 9)
  first:close()

  local keyed = df:sort({ "team", "score" }, { false, false },
    { nulls_last = { true, true } })
  rows = keyed:to_table()
  eq(rows[1].id, 2)
  eq(rows[2].id, 1)
  eq(rows[3].id, 3)
  eq(rows[4].id, 4)
  keyed:close()
  df:close()
end)

test("sort rejects invalid null options", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:sort("score", false, 42) end)
  eq(ok, false, "non-table sort options accepted")
  truthy(tostring(err):find("options must be a table", 1, true),
    "sort options error: " .. tostring(err))
  ok, err = pcall(function()
    df:sort("score", false, { nulls = true })
  end)
  eq(ok, false, "unknown sort option accepted")
  truthy(tostring(err):find("unknown field", 1, true),
    "sort unknown option error: " .. tostring(err))
  ok, err = pcall(function()
    df:sort("score", false, { nulls_last = "last" })
  end)
  eq(ok, false, "non-boolean nulls_last accepted")
  truthy(tostring(err):find("nulls_last must be", 1, true),
    "nulls_last type error: " .. tostring(err))
  ok, err = pcall(function()
    df:sort({ "team", "score" }, { false, false }, { nulls_last = { true } })
  end)
  eq(ok, false, "short nulls_last list accepted")
  truthy(tostring(err):find("match the column count", 1, true),
    "nulls_last count error: " .. tostring(err))
  ok, err = pcall(function()
    df:sort({ "team", "score" }, { false, false },
      { nulls_last = { true, 1 } })
  end)
  eq(ok, false, "non-boolean nulls_last entry accepted")
  truthy(tostring(err):find("entries must be booleans", 1, true),
    "nulls_last entry error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:sort("score", false) end)
  eq(ok, false, "closed sort accepted")
  truthy(tostring(err):find("closed", 1, true), "closed sort error")
end)

test("rechunk preserves data and returns a new frame", function()
  local df = polars.read_csv(fixture)
  local rechunked = df:rechunk()
  eq(rechunked:shape(), df:shape())
  eq(table.concat(rechunked:columns(), ","),
    table.concat(df:columns(), ","))
  eq(rechunked:schema().score, df:schema().score)
  eq(rechunked:to_table()[1].name, "ana")
  eq(rechunked:to_table()[5].score, 9)
  eq(df:to_table()[1].name, "ana", "rechunk changed the input frame")
  rechunked:close()
  df:close()
  local ok, err = pcall(function() df:rechunk() end)
  eq(ok, false, "closed rechunk accepted")
  truthy(tostring(err):find("closed", 1, true), "closed rechunk error")
end)

test("read_csv low_memory preserves results", function()
  local df = polars.read_csv(fixture)
  local low = polars.read_csv(fixture, { low_memory = true })
  eq(low:shape(), df:shape())
  eq(table.concat(low:columns(), ","), table.concat(df:columns(), ","))
  eq(low:schema().score, df:schema().score)
  eq(low:to_table()[1].name, df:to_table()[1].name)
  low:close()

  local combined = polars.read_csv(fixture, {
    low_memory = true,
    columns = { "score", "name" },
    n_rows = 2,
  })
  eq(combined:shape(), 2)
  eq(table.concat(combined:columns(), ","), "score,name")
  eq(combined:to_table()[1].score, 10)
  combined:close()
  df:close()

  local ok, err = pcall(polars.read_csv, fixture, { low_memory = "true" })
  eq(ok, false, "non-boolean read_csv low_memory accepted")
  truthy(tostring(err):find("low_memory", 1, true),
    "read_csv low_memory error: " .. tostring(err))
end)

test("write_json pretty writes an indented array", function()
  local df = polars.read_csv(roundtrip_fixture)
  local out = new_temp_path(".json")
  eq(df:write_json(out, { pretty = true }), df, "pretty write_json return")
  local raw = read_file(out)
  eq(raw:sub(1, 1), "[")
  truthy(raw:find("\n", 1, true), "pretty JSON has no newlines")
  truthy(raw:find('"id": 1', 1, true) or raw:find('"id":1', 1, true),
    "pretty JSON is missing an indented id")
  local loaded = polars.read_json(out)
  eq(loaded:shape(), 3)
  eq(loaded:to_table()[1].name, "ana")
  loaded:close()

  local ok, err = pcall(function()
    df:write_json(out, { pretty = true, format = "lines" })
  end)
  eq(ok, false, "pretty JSON Lines accepted")
  truthy(tostring(err):find("array format", 1, true),
    "pretty lines error: " .. tostring(err))
  ok, err = pcall(function() df:write_json(out, { pretty = "yes" }) end)
  eq(ok, false, "non-boolean pretty accepted")
  truthy(tostring(err):find("pretty must be a boolean", 1, true),
    "pretty type error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:write_json(out, { pretty = true }) end)
  eq(ok, false, "closed pretty write_json accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed pretty write_json error")
end)

test("cumulative sum, min, and max run in row order", function()
  local df = polars.read_csv(fixture)
  local sum = df:cum_sum("score")
  eq(sum:shape(), df:shape())
  eq(sum:schema().score, "i64")
  local rows = sum:to_table()
  eq(rows[1].score, 10)
  eq(rows[2].score, 17)
  eq(rows[3].score, 29)
  eq(rows[4].score, 34)
  eq(rows[5].score, 43)
  sum:close()

  local minimum = df:cum_min("score")
  rows = minimum:to_table()
  eq(rows[1].score, 10)
  eq(rows[2].score, 7)
  eq(rows[3].score, 7)
  eq(rows[4].score, 5)
  eq(rows[5].score, 5)
  minimum:close()

  local maximum = df:cum_max("score")
  rows = maximum:to_table()
  eq(rows[1].score, 10)
  eq(rows[2].score, 10)
  eq(rows[3].score, 12)
  eq(rows[4].score, 12)
  eq(rows[5].score, 12)
  maximum:close()

  local all = df:cum_sum()
  rows = all:to_table()
  eq(rows[1].name, "ana")
  eq(rows[1].active, true)
  eq(rows[5].score, 43)
  all:close()
  eq(df:to_table()[1].score, 10, "cumulative op changed the input frame")
  df:close()
end)

test("cum_count counts non-nulls and honors subsets", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,x\n1,1\n2,\n3,3\n4,4\n")
  file:close()
  local df = polars.read_csv(path)
  local counted = df:cum_count("x")
  eq(counted:schema().x, "u32")
  local rows = counted:to_table()
  eq(rows[1].x, 1)
  eq(rows[2].x, 1)
  eq(rows[3].x, 2)
  eq(rows[4].x, 3)
  counted:close()

  local scoped = df:cum_count("id")
  eq(scoped:to_table()[1].x, 1)
  eq(scoped:to_table()[2].x, polars.null,
    "cum_count touched an unselected column")
  scoped:close()
  eq(df:to_table()[2].x, polars.null, "cum_count changed the input frame")
  df:close()
end)

test("cumulative operations reject invalid subsets", function()
  local df = polars.read_csv(fixture)
  local methods = { "cum_sum", "cum_min", "cum_max", "cum_count", "cum_prod" }
  local cases = {
    { 42, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { [1] = "score", [3] = "active" }, "contiguous list" },
    { { "score", "score" }, "duplicate" },
    { { "missing" }, "is not a column in the DataFrame" },
    { { "name" }, "expected a numeric column" },
  }
  for _, method in ipairs(methods) do
    for _, case in ipairs(cases) do
      local ok, err = pcall(function() df[method](df, case[1]) end)
      eq(ok, false, method .. " accepted an invalid subset")
      truthy(tostring(err):find(case[2], 1, true),
        "expected '" .. case[2] .. "' in: " .. tostring(err))
    end
  end
  df:close()
  for _, method in ipairs(methods) do
    local ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error")
  end
end)

test("to_json pretty writes an indented string", function()
  local df = polars.read_csv(fixture)
  local array = df:to_json()
  local pretty = df:to_json({ pretty = true })
  eq(pretty:sub(1, 1), "[")
  truthy(pretty:find("\n", 1, true), "pretty to_json has no newlines")
  truthy(pretty:find('"name": "ana"', 1, true) or
    pretty:find('"name":"ana"', 1, true), "pretty to_json row missing")
  eq(df:to_json({ pretty = false }), array,
    "pretty=false changed the compact output")

  local path = new_temp_path(".json")
  local file = assert(io.open(path, "w"))
  file:write(pretty)
  file:close()
  local loaded = polars.read_json(path)
  eq(loaded:shape(), df:shape())
  eq(loaded:to_table()[1].name, "ana")
  loaded:close()

  local ok, err = pcall(function()
    df:to_json({ pretty = true, format = "lines" })
  end)
  eq(ok, false, "pretty JSON Lines string accepted")
  truthy(tostring(err):find("array format", 1, true),
    "pretty lines error: " .. tostring(err))
  ok, err = pcall(function() df:to_json({ pretty = "yes" }) end)
  eq(ok, false, "non-boolean to_json pretty accepted")
  truthy(tostring(err):find("pretty must be a boolean", 1, true),
    "pretty type error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:to_json({ pretty = true }) end)
  eq(ok, false, "closed pretty to_json accepted")
  truthy(tostring(err):find("closed", 1, true), "closed pretty to_json error")
end)

test("cum_prod computes a running product", function()
  local df = polars.read_csv(fixture)
  local product = df:cum_prod("score")
  eq(product:shape(), df:shape())
  eq(product:schema().score, "i64")
  local rows = product:to_table()
  eq(rows[1].score, 10)
  eq(rows[2].score, 70)
  eq(rows[3].score, 840)
  eq(rows[4].score, 4200)
  eq(rows[5].score, 37800)
  product:close()
  local all = df:cum_prod()
  eq(all:to_table()[1].name, "ana")
  eq(all:to_table()[5].score, 37800)
  all:close()
  df:close()
end)

test("to_csv returns text matching write_csv", function()
  local df = polars.read_csv(roundtrip_fixture)
  local path = new_temp_path(".csv")
  df:write_csv(path)
  local expected = read_file(path)
  eq(df:to_csv(), expected, "default to_csv differs from write_csv")
  eq(df:to_csv({}), expected, "empty to_csv options changed the output")

  df:write_csv(path, {
    delimiter = ";",
    header = false,
    null_value = "NA",
    line_terminator = "\r\n",
  })
  expected = read_file(path)
  eq(df:to_csv({
    delimiter = ";",
    header = false,
    null_value = "NA",
    line_terminator = "\r\n",
  }), expected, "configured to_csv differs from write_csv")

  local ok, err = pcall(function() df:to_csv({ rows = 1 }) end)
  eq(ok, false, "unknown to_csv option accepted")
  truthy(tostring(err):find("unknown field", 1, true),
    "to_csv option error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:to_csv() end)
  eq(ok, false, "closed to_csv accepted")
  truthy(tostring(err):find("closed", 1, true), "closed to_csv error")
end)

test("max_chunks reports and rechunk reduces chunk count", function()
  local df = polars.read_csv(fixture)
  truthy(df:max_chunks() >= 1, "max_chunks should be positive")
  local rechunked = df:rechunk()
  eq(rechunked:max_chunks(), 1, "rechunk did not produce one chunk")
  rechunked:close()
  df:close()
  local ok, err = pcall(function() df:max_chunks() end)
  eq(ok, false, "closed max_chunks accepted")
  truthy(tostring(err):find("closed", 1, true), "closed max_chunks error")
end)

test("shrink_to_fit preserves the frame", function()
  local df = polars.read_csv(fixture)
  local shrunk = df:shrink_to_fit()
  eq(shrunk:shape(), df:shape())
  eq(table.concat(shrunk:columns(), ","), table.concat(df:columns(), ","))
  eq(shrunk:schema().score, df:schema().score)
  eq(shrunk:to_table()[5].name, "eva")
  eq(df:to_table()[1].name, "ana", "shrink_to_fit changed the input frame")
  shrunk:close()
  df:close()
  local ok, err = pcall(function() df:shrink_to_fit() end)
  eq(ok, false, "closed shrink_to_fit accepted")
  truthy(tostring(err):find("closed", 1, true), "closed shrink_to_fit error")
end)

test("unnest expands struct columns", function()
  local path = new_temp_path(".json")
  local file = assert(io.open(path, "w"))
  file:write('[{"id":1,"meta":{"a":1,"b":"x"}},' ..
    '{"id":2,"meta":{"a":2,"b":"y"}}]')
  file:close()
  local nested = polars.read_json(path)
  eq(nested:schema().meta, "struct[2]")
  local expanded = nested:unnest()
  eq(table.concat(expanded:columns(), ","), "id,a,b")
  eq(expanded:shape(), 2)
  local rows = expanded:to_table()
  eq(rows[1].id, 1)
  eq(rows[1].a, 1)
  eq(rows[1].b, "x")
  eq(rows[2].b, "y")
  expanded:close()

  local prefixed = nested:unnest("meta", "_")
  eq(table.concat(prefixed:columns(), ","), "id,meta_a,meta_b")
  eq(prefixed:to_table()[2].meta_a, 2)
  prefixed:close()
  eq(nested:schema().meta, "struct[2]", "unnest changed the input frame")

  local ok, err = pcall(function() nested:unnest("id") end)
  eq(ok, false, "unnest accepted a non-struct column")
  truthy(tostring(err):find("expected a struct", 1, true),
    "non-struct unnest error: " .. tostring(err))
  ok, err = pcall(function() nested:unnest("missing") end)
  eq(ok, false, "unnest accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "unknown unnest error: " .. tostring(err))
  nested:close()

  local flat = polars.read_csv(fixture)
  ok, err = pcall(function() flat:unnest() end)
  eq(ok, false, "unnest accepted a frame without structs")
  truthy(tostring(err):find("at least one struct", 1, true),
    "no-struct unnest error: " .. tostring(err))
  ok, err = pcall(function() flat:unnest(nil, 42) end)
  eq(ok, false, "non-string unnest separator accepted")
  truthy(tostring(err):find("separator must be a string", 1, true),
    "unnest separator error: " .. tostring(err))
  flat:close()
  ok, err = pcall(function() flat:unnest() end)
  eq(ok, false, "closed unnest accepted")
  truthy(tostring(err):find("closed", 1, true), "closed unnest error")
end)

test("scalar aggregates summarize one column", function()
  local df = polars.read_csv(fixture)
  eq(df:sum("score"), 43)
  eq(df:mean("score"), 8.6)
  eq(df:min("score"), 5)
  eq(df:max("score"), 12)
  eq(df:min("name"), "ana")
  eq(df:max("name"), "eva")

  local empty = df:head(0)
  eq(empty:sum("score"), polars.null)
  eq(empty:mean("score"), polars.null)
  eq(empty:min("score"), polars.null)
  eq(empty:max("score"), polars.null)
  empty:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("score\n1\n\n3\n")
  file:close()
  local nullable = polars.read_csv(path)
  eq(nullable:sum("score"), 4)
  eq(nullable:mean("score"), 2)
  eq(nullable:min("score"), 1)
  eq(nullable:max("score"), 3)
  nullable:close()
  df:close()
end)

test("scalar aggregates reject invalid columns and closed frames", function()
  local df = polars.read_csv(fixture)
  local methods = { "sum", "mean", "min", "max" }
  for _, method in ipairs(methods) do
    local ok, err = pcall(function() df[method](df, 42) end)
    eq(ok, false, method .. " accepted a non-string column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " type error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:sum("name") end)
  eq(ok, false, "sum accepted a string column")
  truthy(tostring(err):find("not supported", 1, true),
    "string sum error: " .. tostring(err))
  df:close()
  for _, method in ipairs(methods) do
    local closed_ok, closed_err = pcall(function() df[method](df, "score") end)
    eq(closed_ok, false, method .. " accepted a closed frame")
    truthy(tostring(closed_err):find("closed", 1, true),
      method .. " closed error")
  end
end)

test("read_csv rechunk returns single-chunk columns", function()
  local df = polars.read_csv(fixture)
  local compact = polars.read_csv(fixture, { rechunk = true })
  eq(compact:max_chunks(), 1, "read_csv rechunk did not consolidate chunks")
  eq(compact:shape(), df:shape())
  eq(table.concat(compact:columns(), ","), table.concat(df:columns(), ","))
  eq(compact:schema().score, df:schema().score)
  eq(compact:to_table()[1].name, "ana")
  compact:close()

  local combined = polars.read_csv(fixture, {
    rechunk = true,
    low_memory = true,
    columns = { "score", "name" },
    n_rows = 2,
  })
  eq(combined:shape(), 2)
  eq(combined:max_chunks(), 1)
  eq(table.concat(combined:columns(), ","), "score,name")
  eq(combined:to_table()[1].score, 10)
  combined:close()
  df:close()

  local ok, err = pcall(polars.read_csv, fixture, { rechunk = "true" })
  eq(ok, false, "non-boolean read_csv rechunk accepted")
  truthy(tostring(err):find("rechunk", 1, true),
    "read_csv rechunk error: " .. tostring(err))
end)

test("count reports rows and non-null column values", function()
  local df = polars.read_csv(fixture)
  eq(df:count(), 5)
  eq(df:count("score"), 5)
  local empty = df:head(0)
  eq(empty:count(), 0)
  eq(empty:count("score"), 0)
  empty:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("score\n1\n\n3\n")
  file:close()
  local nullable = polars.read_csv(path)
  eq(nullable:count("score"), 2)
  nullable:close()
  df:close()
end)

test("std, var, median, and quantile summarize columns", function()
  local df = polars.read_csv(fixture)
  truthy(math.abs(df:std("score") - 2.7018512172213) < 1e-9,
    "unexpected sample standard deviation")
  truthy(math.abs(df:var("score") - 7.3) < 1e-9,
    "unexpected sample variance")
  eq(df:median("score"), 9)
  eq(df:quantile("score", 0), 5)
  eq(df:quantile("score", 0.5), 9)
  eq(df:quantile("score", 1), 12)

  local empty = df:head(0)
  eq(empty:std("score"), polars.null)
  eq(empty:var("score"), polars.null)
  eq(empty:median("score"), polars.null)
  eq(empty:quantile("score", 0.5), polars.null)
  empty:close()
  df:close()
end)

test("statistical aggregates reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local methods = { "count", "std", "var", "median" }
  for _, method in ipairs(methods) do
    local ok, err = pcall(function() df[method](df, 42) end)
    eq(ok, false, method .. " accepted a non-string column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " type error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  local probability_cases = { -0.1, 1.1, "0.5", 0 / 0, math.huge,
    -math.huge }
  for _, value in ipairs(probability_cases) do
    local ok, err = pcall(function() df:quantile("score", value) end)
    eq(ok, false, "invalid quantile probability accepted")
    truthy(tostring(err):find("between 0 and 1", 1, true),
      "quantile probability error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:quantile(42, 0.5) end)
  eq(ok, false, "quantile accepted a non-string column")
  truthy(tostring(err):find("non-empty string", 1, true),
    "quantile column error: " .. tostring(err))
  ok, err = pcall(function() df:quantile("missing", 0.5) end)
  eq(ok, false, "quantile accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "quantile unknown error: " .. tostring(err))
  df:close()
  for _, method in ipairs(methods) do
    local closed_ok, closed_err = pcall(function()
      df[method](df, "score")
    end)
    eq(closed_ok, false, method .. " accepted a closed frame")
    truthy(tostring(closed_err):find("closed", 1, true),
      method .. " closed error")
  end
  local closed_ok, closed_err = pcall(function() df:quantile("score", 0.5) end)
  eq(closed_ok, false, "quantile accepted a closed frame")
  truthy(tostring(closed_err):find("closed", 1, true),
    "quantile closed error")
end)

test("n_unique, first, last, and corr summarize columns", function()
  local df = polars.read_csv(fixture)
  eq(df:n_unique(), 5)
  eq(df:n_unique("team"), 2)
  eq(df:n_unique("active"), 2)
  eq(df:n_unique("score"), 5)
  eq(df:first("name"), "ana")
  eq(df:last("name"), "eva")
  eq(df:first("score"), 10)
  eq(df:last("score"), 9)
  eq(df:corr("score", "score"), 1)

  local empty = df:head(0)
  eq(empty:n_unique(), 0)
  eq(empty:n_unique("score"), 0)
  eq(empty:first("name"), polars.null)
  eq(empty:last("name"), polars.null)
  empty:close()
  df:close()
end)

test("n_unique, first, last, and corr reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "n_unique", "first", "last" }) do
    local ok, err = pcall(function() df[method](df, 42) end)
    eq(ok, false, method .. " accepted a non-string column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " type error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:corr(42, "score") end)
  eq(ok, false, "corr accepted a non-string left column")
  truthy(tostring(err):find("non-empty string", 1, true),
    "corr left type error: " .. tostring(err))
  ok, err = pcall(function() df:corr("score", 42) end)
  eq(ok, false, "corr accepted a non-string right column")
  truthy(tostring(err):find("non-empty string", 1, true),
    "corr right type error: " .. tostring(err))
  ok, err = pcall(function() df:corr("score", "name") end)
  eq(ok, false, "corr accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "corr numeric error: " .. tostring(err))
  df:close()
  for _, method in ipairs({ "n_unique", "first", "last" }) do
    local closed_ok, closed_err = pcall(function() df[method](df, "score") end)
    eq(closed_ok, false, method .. " accepted a closed frame")
    truthy(tostring(closed_err):find("closed", 1, true),
      method .. " closed error")
  end
  local closed_ok, closed_err = pcall(function() df:corr("score", "score") end)
  eq(closed_ok, false, "corr accepted a closed frame")
  truthy(tostring(closed_err):find("closed", 1, true), "corr closed error")
end)

test("write_parquet compression levels round-trip and validate", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { compression = "zstd", compression_level = 5 })
  local loaded = polars.read_parquet(path)
  eq(loaded:shape(), df:shape())
  eq(loaded:to_table()[1].name, "ana")
  loaded:close()

  df:write_parquet(path, { compression = "gzip", compression_level = 9 })
  loaded = polars.read_parquet(path)
  eq(loaded:shape(), df:shape())
  loaded:close()

  df:write_parquet(path, { compression = "brotli", compression_level = 11 })
  loaded = polars.read_parquet(path)
  eq(loaded:shape(), df:shape())
  loaded:close()

  local ok, err = pcall(function()
    df:write_parquet(path, { compression = "snappy", compression_level = 5 })
  end)
  eq(ok, false, "snappy accepted a compression level")
  truthy(tostring(err):find("not supported", 1, true),
    "snappy level error: " .. tostring(err))
  ok, err = pcall(function()
    df:write_parquet(path, { compression = "zstd", compression_level = 99 })
  end)
  eq(ok, false, "out-of-range zstd level accepted")
  truthy(tostring(err):find("range", 1, true),
    "zstd range error: " .. tostring(err))
  for _, value in ipairs({ -1, 1.5, "5", true, {} }) do
    ok, err = pcall(function()
      df:write_parquet(path, { compression = "zstd", compression_level = value })
    end)
    eq(ok, false, "invalid compression_level accepted")
    truthy(tostring(err):find("compression_level", 1, true),
      "compression_level option error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function()
    df:write_parquet(path, { compression_level = 3 })
  end)
  eq(ok, false, "closed write_parquet accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed write_parquet error")
end)

test("covar and product summarize numeric columns", function()
  local df = polars.read_csv(fixture)
  truthy(math.abs(df:covar("score", "score") - 7.3) < 1e-9,
    "unexpected sample covariance")
  truthy(math.abs(df:covar_pop("score", "score") - 5.84) < 1e-9,
    "unexpected population covariance")
  eq(df:product("score"), 37800)
  local empty = df:head(0)
  eq(empty:product("score"), polars.null)
  empty:close()

  local ok, err = pcall(function() df:covar("score", "name") end)
  eq(ok, false, "covar accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "covar numeric error: " .. tostring(err))
  ok, err = pcall(function() df:product("name") end)
  eq(ok, false, "product accepted a string column")
  truthy(tostring(err):find("expected a numeric column", 1, true),
    "product numeric error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:covar("score", "score") end)
  eq(ok, false, "closed covar accepted")
  truthy(tostring(err):find("closed", 1, true), "closed covar error")
  ok, err = pcall(function() df:product("score") end)
  eq(ok, false, "closed product accepted")
  truthy(tostring(err):find("closed", 1, true), "closed product error")
end)

test("concat appends rows and hstack appends columns", function()
  local left = polars.read_csv(fixture)
  local stacked = left:concat(left)
  eq(stacked:shape(), 10)
  eq(table.concat(stacked:columns(), ","), "name,team,score,active")
  eq(stacked:to_table()[1].name, "ana")
  eq(stacked:to_table()[6].name, "ana")
  eq(stacked:to_table()[10].score, 9)
  eq(left:to_table()[1].name, "ana", "concat changed the input frame")
  stacked:close()

  local right = left:sql('SELECT "score" AS "score2" FROM df')
  local combined = left:hstack(right)
  eq(combined:shape(), 5)
  eq(table.concat(combined:columns(), ","), "name,team,score,active,score2")
  eq(combined:to_table()[1].score2, 10)
  eq(combined:to_table()[5].score2, 9)
  combined:close()
  right:close()

  local ok, err = pcall(function() left:concat(42) end)
  eq(ok, false, "concat accepted a non-DataFrame")
  truthy(tostring(err):find("expects another DataFrame", 1, true),
    "concat type error: " .. tostring(err))
  ok, err = pcall(function() left:concat(left:select("score")) end)
  eq(ok, false, "concat accepted a mismatched schema")
  ok, err = pcall(function() left:hstack(left:head(2)) end)
  eq(ok, false, "hstack accepted a height mismatch")
  truthy(tostring(err):find("lengths don't match", 1, true),
    "hstack height error: " .. tostring(err))
  ok, err = pcall(function() left:hstack(left:select("score")) end)
  eq(ok, false, "hstack accepted duplicate column names")
  truthy(tostring(err):find("more than one occurrence", 1, true),
    "hstack duplicate error: " .. tostring(err))
  left:close()
  ok, err = pcall(function() left:concat(left) end)
  eq(ok, false, "closed concat accepted")
  truthy(tostring(err):find("closed", 1, true), "closed concat error")
  ok, err = pcall(function() left:hstack(left) end)
  eq(ok, false, "closed hstack accepted")
  truthy(tostring(err):find("closed", 1, true), "closed hstack error")
end)

test("any and all inspect boolean columns", function()
  local df = polars.read_csv(fixture)
  eq(df:any("active"), true)
  eq(df:all("active"), false)

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("active\ntrue\ntrue\n\n")
  file:close()
  local mostly = polars.read_csv(path)
  eq(mostly:any("active"), true)
  eq(mostly:all("active"), true, "all should ignore null values")
  mostly:close()

  local empty = df:head(0)
  eq(empty:any("active"), false)
  eq(empty:all("active"), true)
  empty:close()

  local ok, err = pcall(function() df:any("score") end)
  eq(ok, false, "any accepted a non-boolean column")
  truthy(tostring(err):find("bool dtype", 1, true),
    "any dtype error: " .. tostring(err))
  ok, err = pcall(function() df:all(42) end)
  eq(ok, false, "all accepted a non-string column")
  truthy(tostring(err):find("non-empty string", 1, true),
    "all type error: " .. tostring(err))
  ok, err = pcall(function() df:any("missing") end)
  eq(ok, false, "any accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "any unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:any("active") end)
  eq(ok, false, "closed any accepted")
  truthy(tostring(err):find("closed", 1, true), "closed any error")
  ok, err = pcall(function() df:all("active") end)
  eq(ok, false, "closed all accepted")
  truthy(tostring(err):find("closed", 1, true), "closed all error")
end)

test("replace swaps scalar values in selected columns", function()
  local df = polars.read_csv(fixture)
  local teams = df:replace("red", "RED", "team")
  local rows = teams:to_table()
  eq(rows[1].team, "RED")
  eq(rows[2].team, "RED")
  eq(rows[3].team, "blue")
  eq(rows[5].team, "RED")
  eq(rows[1].score, 10, "replace touched an unselected column")
  teams:close()

  local scores = df:replace(10, 0, { "score" })
  eq(scores:schema().score, "i64")
  eq(scores:to_table()[1].score, 0)
  eq(scores:to_table()[2].score, 7)
  scores:close()

  local active = df:replace(true, false, "active")
  eq(active:to_table()[1].active, false)
  eq(active:to_table()[3].active, false)
  active:close()
  eq(df:to_table()[1].team, "red", "replace changed the input frame")
  eq(df:to_table()[1].score, 10, "replace changed the input score")

  local ok, err = pcall(function() df:replace("red", "RED") end)
  eq(ok, false, "replace accepted missing columns")
  truthy(tostring(err):find("columns must be", 1, true),
    "replace columns error: " .. tostring(err))
  ok, err = pcall(function() df:replace(nil, "x", "team") end)
  eq(ok, false, "replace accepted a nil old value")
  truthy(tostring(err):find("finite number, string, or boolean", 1, true),
    "replace value error: " .. tostring(err))
  ok, err = pcall(function() df:replace(0 / 0, 1, "score") end)
  eq(ok, false, "replace accepted a NaN value")
  truthy(tostring(err):find("finite number", 1, true),
    "replace NaN error: " .. tostring(err))
  ok, err = pcall(function() df:replace("x\0y", "z", "team") end)
  eq(ok, false, "replace accepted a NUL string")
  truthy(tostring(err):find("must not contain NUL", 1, true),
    "replace NUL error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:replace("red", "RED", "team") end)
  eq(ok, false, "closed replace accepted")
  truthy(tostring(err):find("closed", 1, true), "closed replace error")
end)

test("filter_in and filter_not_in select scalar matches", function()
  local df = polars.read_csv(fixture)
  local red = df:filter_in("team", { "red" })
  eq(red:shape(), 3)
  eq(table.concat(red:columns(), ","), "name,team,score,active")
  red:close()

  local not_red = df:filter_not_in("team", { "red" })
  eq(not_red:shape(), 2)
  eq(not_red:to_table()[1].team, "blue")
  not_red:close()

  local middle = df:filter_in("score", { 7, 9 })
  eq(middle:shape(), 2)
  eq(middle:to_table()[1].score, 7)
  eq(middle:to_table()[2].score, 9)
  middle:close()

  local not_middle = df:filter_not_in("score", { 7, 9 })
  eq(not_middle:shape(), 3)
  not_middle:close()
  eq(select(1, df:shape()), 5, "filter in changed the input frame")

  local cases = {
    { "team", {}, "must not be empty" },
    { "team", "red", "must be a non-empty list" },
    { "team", { [1] = "red", [3] = "blue" }, "contiguous list" },
    { "team", { "red", {} }, "finite number, string, or boolean" },
    { 42, { "red" }, "non-empty string" },
    { "missing", { "red" }, "is not a column" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:filter_in(case[1], case[2]) end)
    eq(ok, false, "invalid filter_in arguments accepted")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  local ok, err = pcall(function() df:filter_not_in("team", {}) end)
  eq(ok, false, "filter_not_in accepted empty values")
  truthy(tostring(err):find("must not be empty", 1, true),
    "filter_not_in empty error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:filter_in("team", { "red" }) end)
  eq(ok, false, "closed filter_in accepted")
  truthy(tostring(err):find("closed", 1, true), "closed filter_in error")
  ok, err = pcall(function() df:filter_not_in("team", { "red" }) end)
  eq(ok, false, "closed filter_not_in accepted")
  truthy(tostring(err):find("closed", 1, true), "closed filter_not_in error")
end)

test("string and membership predicates append markers", function()
  local df = polars.read_csv(fixture)
  local contains = df:contains("name", "n")
  eq(contains:columns()[5], "contains")
  eq(contains:to_table()[1].contains, true)
  eq(contains:to_table()[2].contains, false)
  contains:close()

  local starts = df:starts_with("name", "a")
  eq(starts:to_table()[1].starts_with, true)
  eq(starts:to_table()[2].starts_with, false)
  starts:close()
  local ends = df:ends_with("name", "o")
  eq(ends:to_table()[1].ends_with, false)
  eq(ends:to_table()[3].ends_with, true)
  ends:close()

  local member = df:is_in("score", { 7, 9 }, "selected")
  eq(member:columns()[5], "selected")
  eq(member:to_table()[1].selected, false)
  eq(member:to_table()[2].selected, true)
  eq(member:to_table()[5].selected, true)
  member:close()

  local bounded = df:between("score", 7, 10, "band")
  eq(bounded:columns()[5], "band")
  eq(bounded:to_table()[1].band, true)
  eq(bounded:to_table()[3].band, false)
  eq(bounded:to_table()[4].band, false)
  bounded:close()
  eq(select(1, df:shape()), 5, "predicate changed the input frame")
  df:close()
end)

test("predicate markers reject invalid inputs", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { "contains", { "score", "1" }, "str dtype" },
    { "contains", { "name", "" }, "non-empty string" },
    { "starts_with", { "name", 42 }, "non-empty string" },
    { "ends_with", { "name", "" }, "non-empty string" },
    { "is_in", { "team", {} }, "must not be empty" },
    { "is_in", { "team", "red" }, "non-empty list" },
    { "is_in", { "team", { "red", {} } }, "finite number, string, or boolean" },
    { "between", { "name", 0, 1 }, "must be numeric" },
    { "between", { "score", 0 / 0, 1 }, "finite number" },
    { "between", { "score", 10, 0 }, "not be greater than" },
    { "is_in", { "missing", { 1 } }, "is not a column" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df[case[1]](df, unpack(case[2])) end)
    eq(ok, false, case[1] .. " accepted invalid input")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  local ok, err = pcall(function() df:contains("name", "a", "name") end)
  eq(ok, false, "predicate accepted a colliding marker name")
  truthy(tostring(err):find("already exists", 1, true),
    "marker collision error: " .. tostring(err))
  ok, err = pcall(function() df:contains("name", "a", "") end)
  eq(ok, false, "predicate accepted an empty marker name")
  truthy(tostring(err):find("non-empty string", 1, true),
    "marker name error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:between("score", 0, 1) end)
  eq(ok, false, "closed predicate accepted")
  truthy(tostring(err):find("closed", 1, true), "closed predicate error")
end)

test("column expression helpers append derived columns", function()
  local df = polars.read_csv(fixture)
  local combined = df:concat_str({ "name", "team" }, "-")
  eq(combined:columns()[5], "concat_str")
  eq(combined:to_table()[1].concat_str, "ana-red")
  eq(combined:to_table()[2].concat_str, "bia-red")
  combined:close()

  local lower = df:lower("name")
  eq(lower:columns()[5], "lower")
  eq(lower:to_table()[1].lower, "ana")
  lower:close()
  local upper = df:upper("name", "shout")
  eq(upper:columns()[5], "shout")
  eq(upper:to_table()[1].shout, "ANA")
  upper:close()
  local lengths = df:length("name")
  eq(lengths:columns()[5], "length")
  eq(lengths:to_table()[1].length, 3)
  lengths:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\nx,\n,y\n,\n")
  file:close()
  local nullable = polars.read_csv(path)
  local coalesced = nullable:coalesce({ "a", "b" }, "value")
  eq(coalesced:columns()[3], "value")
  eq(coalesced:to_table()[1].value, "x")
  eq(coalesced:to_table()[2].value, "y")
  eq(coalesced:to_table()[3].value, polars.null)
  coalesced:close()
  local joined_nullable = nullable:concat_str({ "a", "b" }, "-", "joined")
  eq(joined_nullable:to_table()[1].joined, "x-")
  eq(joined_nullable:to_table()[2].joined, "-y")
  joined_nullable:close()
  nullable:close()
  df:close()
end)

test("column expression helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:coalesce() end)
  eq(ok, false, "coalesce accepted missing columns")
  truthy(tostring(err):find("columns must be", 1, true),
    "coalesce columns error: " .. tostring(err))
  ok, err = pcall(function() df:coalesce("missing") end)
  eq(ok, false, "coalesce accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "coalesce unknown error: " .. tostring(err))
  ok, err = pcall(function() df:concat_str({ "name" }) end)
  eq(ok, false, "concat_str accepted a missing separator")
  truthy(tostring(err):find("separator must be a string", 1, true),
    "concat_str separator error: " .. tostring(err))
  ok, err = pcall(function() df:concat_str({ "name" }, "\0") end)
  eq(ok, false, "concat_str accepted a NUL separator")
  truthy(tostring(err):find("must not contain NUL", 1, true),
    "concat_str NUL error: " .. tostring(err))
  for _, method in ipairs({ "lower", "upper", "length" }) do
    ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding marker name")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:lower("name") end)
  eq(ok, false, "closed lower accepted")
  truthy(tostring(err):find("closed", 1, true), "closed lower error")
  ok, err = pcall(function() df:coalesce({ "name" }) end)
  eq(ok, false, "closed coalesce accepted")
  truthy(tostring(err):find("closed", 1, true), "closed coalesce error")
end)

test("trim, replace_str, and substr append string columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("value\n  ana  \nxxanaxx\nana\n")
  file:close()
  local df = polars.read_csv(path)
  local trimmed = df:trim("value")
  eq(trimmed:columns()[2], "trim")
  eq(trimmed:to_table()[1].trim, "ana")
  trimmed:close()
  local left = df:ltrim("value", "left")
  eq(left:to_table()[1].left, "ana  ")
  left:close()
  local right = df:rtrim("value")
  eq(right:to_table()[1].rtrim, "  ana")
  right:close()

  local replaced = df:replace_str("value", "ana", "ANA")
  eq(replaced:to_table()[1].replace_str, "  ANA  ")
  eq(replaced:to_table()[2].replace_str, "xxANAxx")
  replaced:close()
  local middle = df:substr("value", 2, 2)
  eq(middle:to_table()[1].substr, " a")
  eq(middle:to_table()[3].substr, "na")
  middle:close()
  local empty = df:substr("value", 2, 0)
  eq(empty:to_table()[1].substr, "")
  empty:close()
  df:close()
end)

test("string transform helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "trim", "ltrim", "rtrim", "replace_str",
      "substr" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "trim", "ltrim", "rtrim" }) do
    local ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:replace_str("name", "a", "A", "name")
  end)
  eq(ok, false, "replace_str accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "replace_str collision error: " .. tostring(err))
  ok, err = pcall(function() df:substr("name", 1, 1, "name") end)
  eq(ok, false, "substr accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "substr collision error: " .. tostring(err))
  local ok, err = pcall(function() df:replace_str("name", "", "x") end)
  eq(ok, false, "replace_str accepted an empty old value")
  truthy(tostring(err):find("non-empty string", 1, true),
    "replace_str old error: " .. tostring(err))
  ok, err = pcall(function() df:replace_str("name", "a", 42) end)
  eq(ok, false, "replace_str accepted a non-string new value")
  truthy(tostring(err):find("must be a string", 1, true),
    "replace_str new error: " .. tostring(err))
  ok, err = pcall(function() df:substr("name", 0, 1) end)
  eq(ok, false, "substr accepted a zero start")
  truthy(tostring(err):find("at least 1", 1, true),
    "substr start error: " .. tostring(err))
  ok, err = pcall(function() df:substr("name", 1, -1) end)
  eq(ok, false, "substr accepted a negative length")
  truthy(tostring(err):find("non-negative", 1, true),
    "substr length error: " .. tostring(err))
  ok, err = pcall(function() df:substr("name", 1.5, 1) end)
  eq(ok, false, "substr accepted a fractional start")
  truthy(tostring(err):find("must be an integer", 1, true),
    "substr fractional error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:trim("name") end)
  eq(ok, false, "closed trim accepted")
  truthy(tostring(err):find("closed", 1, true), "closed trim error")
end)

test("numeric transform helpers append derived columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("value\n1.234\n-2.345\n")
  file:close()
  local df = polars.read_csv(path)
  local absolute = df:abs("value")
  truthy(math.abs(absolute:to_table()[1].abs - 1.234) < 1e-12,
    "unexpected abs value")
  truthy(math.abs(absolute:to_table()[2].abs - 2.345) < 1e-12,
    "unexpected negative abs value")
  absolute:close()

  local rounded = df:round("value", 2, "short")
  truthy(math.abs(rounded:to_table()[1].short - 1.23) < 1e-12,
    "unexpected round value")
  truthy(math.abs(rounded:to_table()[2].short + 2.35) < 1e-12,
    "unexpected negative round value")
  rounded:close()

  local floored = df:floor("value")
  eq(floored:to_table()[1].floor, 1)
  eq(floored:to_table()[2].floor, -3)
  floored:close()
  local ceiled = df:ceil("value")
  eq(ceiled:to_table()[1].ceil, 2)
  eq(ceiled:to_table()[2].ceil, -2)
  ceiled:close()
  local signed = df:sign("value")
  eq(signed:to_table()[1].sign, 1)
  eq(signed:to_table()[2].sign, -1)
  signed:close()
  df:close()
end)

test("numeric transform helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "abs", "round", "floor", "ceil", "sign" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "abs", "floor", "ceil", "sign" }) do
    local ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:round("score", 1, "score") end)
  eq(ok, false, "round accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "round collision error: " .. tostring(err))
  local cases = { -1, 1.5, "2" }
  for _, value in ipairs(cases) do
    local ok, err = pcall(function() df:round("score", value) end)
    eq(ok, false, "round accepted invalid decimals")
    truthy(tostring(err):find("non-negative integer", 1, true),
      "round decimals error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:abs("missing") end)
  eq(ok, false, "abs accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "abs unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:abs("score") end)
  eq(ok, false, "closed abs accepted")
  truthy(tostring(err):find("closed", 1, true), "closed abs error")
  ok, err = pcall(function() df:round("score", 1) end)
  eq(ok, false, "closed round accepted")
  truthy(tostring(err):find("closed", 1, true), "closed round error")
end)

test("date part helpers append calendar and clock columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,dt\n2024-01-02,2024-01-02 03:04:05\n" ..
    "2025-12-31,2025-12-31 23:59:59\n")
  file:close()
  local df = polars.read_csv(path, { try_parse_dates = true })
  local years = df:year("d")
  eq(years:columns()[3], "year")
  eq(years:to_table()[1].year, 2024)
  eq(years:to_table()[2].year, 2025)
  years:close()
  local months = df:month("dt", "month_value")
  eq(months:to_table()[1].month_value, 1)
  eq(months:to_table()[2].month_value, 12)
  months:close()
  local days = df:day("d")
  eq(days:to_table()[1].day, 2)
  eq(days:to_table()[2].day, 31)
  days:close()
  local hours = df:hour("dt")
  eq(hours:to_table()[1].hour, 3)
  eq(hours:to_table()[2].hour, 23)
  hours:close()
  local minutes = df:minute("dt")
  eq(minutes:to_table()[1].minute, 4)
  eq(minutes:to_table()[2].minute, 59)
  minutes:close()
  df:close()
end)

test("date part helpers reject invalid arguments", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,dt,n\n2024-01-02,2024-01-02 03:04:05,1\n")
  file:close()
  local df = polars.read_csv(path, { try_parse_dates = true })
  for _, method in ipairs({ "year", "month", "day", "hour", "minute" }) do
    local ok, err = pcall(function() df[method](df, "n") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:hour("d") end)
  eq(ok, false, "hour accepted a date column")
  truthy(tostring(err):find("datetime dtype", 1, true),
    "hour date error: " .. tostring(err))
  ok, err = pcall(function() df:minute("d") end)
  eq(ok, false, "minute accepted a date column")
  truthy(tostring(err):find("datetime dtype", 1, true),
    "minute date error: " .. tostring(err))
  for _, method in ipairs({ "year", "month", "day", "hour", "minute" }) do
    local collided, collision = pcall(function() df[method](df, "dt", "dt") end)
    eq(collided, false, method .. " accepted a colliding output")
    truthy(tostring(collision):find("already exists", 1, true),
      method .. " collision error: " .. tostring(collision))
  end
  ok, err = pcall(function() df:year("missing") end)
  eq(ok, false, "year accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "year unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:year("d") end)
  eq(ok, false, "closed year accepted")
  truthy(tostring(err):find("closed", 1, true), "closed year error")
end)

test("extended date part helpers append calendar columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,dt\n2024-01-02,2024-01-02 03:04:05\n" ..
    "2025-12-31,2025-12-31 23:59:59\n")
  file:close()
  local df = polars.read_csv(path, { try_parse_dates = true })
  local quarters = df:quarter("d")
  eq(quarters:to_table()[1].quarter, 1)
  eq(quarters:to_table()[2].quarter, 4)
  quarters:close()
  local weeks = df:week("d")
  eq(weeks:to_table()[1].week, 1)
  weeks:close()
  local weekdays = df:weekday("d")
  eq(weekdays:to_table()[1].weekday, 2)
  eq(weekdays:to_table()[2].weekday, 3)
  weekdays:close()
  local ordinals = df:day_of_year("dt", "ordinal")
  eq(ordinals:to_table()[1].ordinal, 2)
  eq(ordinals:to_table()[2].ordinal, 365)
  ordinals:close()
  local seconds = df:second("dt")
  eq(seconds:to_table()[1].second, 5)
  eq(seconds:to_table()[2].second, 59)
  seconds:close()
  df:close()
end)

test("extended date part helpers reject invalid arguments", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,dt,n\n2024-01-02,2024-01-02 03:04:05,1\n")
  file:close()
  local df = polars.read_csv(path, { try_parse_dates = true })
  for _, method in ipairs({ "quarter", "week", "weekday", "day_of_year",
      "second" }) do
    local ok, err = pcall(function() df[method](df, "n") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    local collided, collision = pcall(function() df[method](df, "dt", "dt") end)
    eq(collided, false, method .. " accepted a colliding output")
    truthy(tostring(collision):find("already exists", 1, true),
      method .. " collision error: " .. tostring(collision))
  end
  local ok, err = pcall(function() df:second("d") end)
  eq(ok, false, "second accepted a date column")
  truthy(tostring(err):find("datetime dtype", 1, true),
    "second date error: " .. tostring(err))
  ok, err = pcall(function() df:quarter("missing") end)
  eq(ok, false, "quarter accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "quarter unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:week("d") end)
  eq(ok, false, "closed week accepted")
  truthy(tostring(err):find("closed", 1, true), "closed week error")
end)

test("null, LIKE, and blank predicates append markers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s,v\nabc,1\n,2\n  ,3\nxyz,\n")
  file:close()
  local df = polars.read_csv(path)
  local nulls = df:is_null("v")
  eq(nulls:columns()[3], "is_null")
  eq(nulls:to_table()[1].is_null, false)
  eq(nulls:to_table()[4].is_null, true)
  nulls:close()
  local present = df:is_not_null("v", "present")
  eq(present:to_table()[1].present, true)
  eq(present:to_table()[4].present, false)
  present:close()
  local matching = df:like("s", "a%")
  eq(matching:to_table()[1].like, true)
  eq(matching:to_table()[2].like, false)
  matching:close()
  local other = df:not_like("s", "a%", "other")
  eq(other:to_table()[1].other, false)
  eq(other:to_table()[3].other, true)
  other:close()
  local blanks = df:is_blank("s")
  eq(blanks:to_table()[1].is_blank, false)
  eq(blanks:to_table()[3].is_blank, true)
  blanks:close()
  df:close()
end)

test("null, LIKE, and blank predicates reject invalid inputs", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { "is_null", { 42 }, "non-empty string" },
    { "is_null", { "missing" }, "is not a column" },
    { "is_not_null", { "" }, "non-empty string" },
    { "like", { "score", "1" }, "str dtype" },
    { "like", { "name", 42 }, "pattern must be a string" },
    { "like", { "name", "a\0b" }, "must not contain NUL" },
    { "not_like", { "name", false }, "pattern must be a string" },
    { "is_blank", { "score" }, "str dtype" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df[case[1]](df, unpack(case[2])) end)
    eq(ok, false, case[1] .. " accepted invalid input")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  for _, method in ipairs({ "is_null", "is_not_null", "like", "not_like",
      "is_blank" }) do
    local ok, err
    if method == "like" or method == "not_like" then
      ok, err = pcall(function() df[method](df, "name", "%", "name") end)
    else
      ok, err = pcall(function() df[method](df, "name", "name") end)
    end
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:is_null("name") end)
  eq(ok, false, "closed is_null accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_null error")
end)

test("scalar arithmetic helpers append numeric columns", function()
  local df = polars.read_csv(fixture)
  local added = df:add("score", 5)
  eq(added:columns()[5], "add")
  eq(added:to_table()[1].add, 15)
  eq(added:to_table()[5].add, 14)
  added:close()
  local subtracted = df:subtract("score", 5, "minus")
  eq(subtracted:to_table()[1].minus, 5)
  subtracted:close()
  local multiplied = df:multiply("score", 3)
  eq(multiplied:to_table()[1].multiply, 30)
  multiplied:close()
  local divided = df:divide("score", 2)
  eq(divided:to_table()[1].divide, 5)
  truthy(math.abs(divided:to_table()[2].divide - 3.5) < 1e-12,
    "unexpected division result")
  divided:close()
  local modulo = df:modulo("score", 4)
  eq(modulo:to_table()[1].modulo, 2)
  eq(modulo:to_table()[2].modulo, 3)
  modulo:close()
  df:close()
end)

test("scalar arithmetic helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "add", "subtract", "multiply", "divide",
      "modulo" }) do
    local ok, err = pcall(function() df[method](df, "name", 1) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 1, "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  for _, method in ipairs({ "add", "divide" }) do
    for _, value in ipairs({ "1", 0 / 0, math.huge }) do
      local ok, err = pcall(function() df[method](df, "score", value) end)
      eq(ok, false, method .. " accepted an invalid scalar")
      truthy(tostring(err):find("finite number", 1, true),
        method .. " scalar error: " .. tostring(err))
    end
  end
  for _, method in ipairs({ "divide", "modulo" }) do
    local ok, err = pcall(function() df[method](df, "score", 0) end)
    eq(ok, false, method .. " accepted zero")
    truthy(tostring(err):find("must not be zero", 1, true),
      method .. " zero error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:add("missing", 1) end)
  eq(ok, false, "add accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "add unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:add("score", 1) end)
  eq(ok, false, "closed add accepted")
  truthy(tostring(err):find("closed", 1, true), "closed add error")
end)

test("padding, repeat, reverse, and capitalize append strings", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nana\nANA\n\n x\n")
  file:close()
  local df = polars.read_csv(path)
  local left = df:pad_left("s", 5, "x")
  eq(left:columns()[2], "pad_left")
  eq(left:to_table()[1].pad_left, "xxana")
  left:close()
  local right = df:pad_right("s", 5)
  eq(right:to_table()[1].pad_right, "ana  ")
  right:close()
  local repeated = df:repeat_str("s", 2, "twice")
  eq(repeated:to_table()[1].twice, "anaana")
  eq(repeated:to_table()[2].twice, "ANAANA")
  repeated:close()
  local empty = df:repeat_str("s", 0)
  eq(empty:to_table()[1].repeat_str, "")
  empty:close()
  local reversed = df:reverse_str("s")
  eq(reversed:to_table()[1].reverse_str, "ana")
  eq(reversed:to_table()[2].reverse_str, "ANA")
  reversed:close()
  local capitalized = df:capitalize("s")
  eq(capitalized:to_table()[1].capitalize, "Ana")
  eq(capitalized:to_table()[2].capitalize, "Ana")
  eq(capitalized:to_table()[3].capitalize, polars.null)
  capitalized:close()
  df:close()
end)

test("string formatting helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "pad_left", "pad_right", "repeat_str",
      "reverse_str", "capitalize" }) do
    local ok, err = pcall(function() df[method](df, "score", 2) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, value in ipairs({ 0, 1.5, "5" }) do
    local ok, err = pcall(function() df:pad_left("name", value) end)
    eq(ok, false, "pad_left accepted invalid width")
    truthy(tostring(err):find("positive integer", 1, true),
      "pad width error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:pad_left("name", 5, "") end)
  eq(ok, false, "pad_left accepted an empty fill")
  truthy(tostring(err):find("non-empty string", 1, true),
    "pad fill error: " .. tostring(err))
  for _, value in ipairs({ -1, 1.5, 1001, "2" }) do
    ok, err = pcall(function() df:repeat_str("name", value) end)
    eq(ok, false, "repeat_str accepted invalid count")
    truthy(tostring(err):find("between 0 and 1000", 1, true),
      "repeat count error: " .. tostring(err))
  end
  for _, method in ipairs({ "pad_left", "pad_right" }) do
    ok, err = pcall(function() df[method](df, "name", 5, "x", "name") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  ok, err = pcall(function() df:repeat_str("name", 2, "name") end)
  eq(ok, false, "repeat_str accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "repeat_str collision error: " .. tostring(err))
  ok, err = pcall(function() df:reverse_str("name", "name") end)
  eq(ok, false, "reverse_str accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "reverse_str collision error: " .. tostring(err))
  ok, err = pcall(function() df:capitalize("name", "name") end)
  eq(ok, false, "capitalize accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "capitalize collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:reverse_str("name") end)
  eq(ok, false, "closed reverse_str accepted")
  truthy(tostring(err):find("closed", 1, true), "closed reverse_str error")
end)

test("left, right, split_part, strpos, and char_at append strings", function()
  local df = polars.read_csv(fixture)
  local left = df:left("name", 2)
  eq(left:columns()[5], "left")
  eq(left:to_table()[1].left, "an")
  eq(left:to_table()[2].left, "bi")
  left:close()
  local right = df:right("name", 2, "suffix")
  eq(right:to_table()[1].suffix, "na")
  eq(right:to_table()[2].suffix, "ia")
  right:close()
  local split = df:split_part("name", "a", 2)
  eq(split:to_table()[1].split_part, "n")
  eq(split:to_table()[2].split_part, "")
  split:close()
  local position = df:strpos("name", "a")
  eq(position:to_table()[1].strpos, 1)
  eq(position:to_table()[2].strpos, 3)
  position:close()
  local character = df:char_at("name", 2)
  eq(character:to_table()[1].char_at, "n")
  eq(character:to_table()[2].char_at, "i")
  character:close()
  df:close()
end)

test("string indexing helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "left", "right", "split_part", "strpos",
      "char_at" }) do
    local ok, err = pcall(function() df[method](df, "score", 1) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, value in ipairs({ -1, 1.5, "2" }) do
    local ok, err = pcall(function() df:left("name", value) end)
    eq(ok, false, "left accepted invalid count")
    truthy(tostring(err):find("non-negative integer", 1, true),
      "left count error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:split_part("name", "", 1) end)
  eq(ok, false, "split_part accepted an empty separator")
  truthy(tostring(err):find("non-empty string", 1, true),
    "split_part separator error: " .. tostring(err))
  ok, err = pcall(function() df:split_part("name", "a", 0) end)
  eq(ok, false, "split_part accepted zero index")
  truthy(tostring(err):find("positive integer", 1, true),
    "split_part index error: " .. tostring(err))
  ok, err = pcall(function() df:strpos("name", "") end)
  eq(ok, false, "strpos accepted an empty needle")
  truthy(tostring(err):find("non-empty string", 1, true),
    "strpos needle error: " .. tostring(err))
  ok, err = pcall(function() df:char_at("name", 1.5) end)
  eq(ok, false, "char_at accepted a fractional index")
  truthy(tostring(err):find("positive integer", 1, true),
    "char_at index error: " .. tostring(err))
  for _, method in ipairs({ "left", "right", "split_part", "strpos",
      "char_at" }) do
    local collided, collision
    if method == "left" or method == "right" then
      collided, collision = pcall(function()
        df[method](df, "name", 1, "name")
      end)
    elseif method == "split_part" then
      collided, collision = pcall(function()
        df:split_part("name", "a", 1, "name")
      end)
    elseif method == "strpos" then
      collided, collision = pcall(function()
        df:strpos("name", "a", "name")
      end)
    else
      collided, collision = pcall(function()
        df:char_at("name", 1, "name")
      end)
    end
    eq(collided, false, method .. " accepted a colliding output")
    truthy(tostring(collision):find("already exists", 1, true),
      method .. " collision error: " .. tostring(collision))
  end
  df:close()
  ok, err = pcall(function() df:left("name", 1) end)
  eq(ok, false, "closed left accepted")
  truthy(tostring(err):find("closed", 1, true), "closed left error")
end)

test("shuffle, sample, bootstrap, and split return seeded rows", function()
  local df = polars.read_csv(fixture)
  local function names(frame)
    local result = {}
    for index, row in ipairs(frame:to_table()) do
      result[index] = row.name
    end
    return table.concat(result, ",")
  end
  local first = df:shuffle(42)
  local second = df:shuffle(42)
  eq(first:shape(), 5)
  eq(names(first), names(second))
  first:close()
  second:close()

  local sampled = df:sample(2, 7)
  eq(sampled:shape(), 2)
  local sampled_names = names(sampled)
  local seen = {}
  for name in sampled_names:gmatch("[^,]+") do
    eq(seen[name], nil, "sample returned a duplicate row")
    seen[name] = true
  end
  sampled:close()
  local fraction = df:sample_frac(0.4, 7)
  eq(fraction:shape(), 2)
  fraction:close()
  local none = df:sample(0, 7)
  eq(none:shape(), 0)
  none:close()

  local boot = df:bootstrap(7, 3)
  eq(boot:shape(), 7)
  boot:close()
  local boot_empty = df:bootstrap(0, 3)
  eq(boot_empty:shape(), 0)
  boot_empty:close()

  local train, test = df:train_test_split(0.6, 5)
  eq(train:shape(), 3)
  eq(test:shape(), 2)
  train:close()
  test:close()
  local all_train, no_test = df:train_test_split(1, 5)
  eq(all_train:shape(), 5)
  eq(no_test:shape(), 0)
  all_train:close()
  no_test:close()
  local no_train, all_test = df:train_test_split(0, 5)
  eq(no_train:shape(), 0)
  eq(all_test:shape(), 5)
  no_train:close()
  all_test:close()

  local empty = df:head(0)
  local empty_train, empty_test = empty:train_test_split(0.5, 5)
  eq(empty_train:shape(), 0)
  eq(empty_test:shape(), 0)
  empty_train:close()
  empty_test:close()
  empty:close()
  df:close()
end)

test("sampling helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, value in ipairs({ -1, 1.5, 6, "2" }) do
    local ok, err = pcall(function() df:sample(value, 1) end)
    eq(ok, false, "sample accepted invalid n")
    truthy(tostring(err):find("between 0 and the row count", 1, true),
      "sample n error: " .. tostring(err))
  end
  for _, value in ipairs({ -0.1, 1.1, 0 / 0, "0.5" }) do
    local ok, err = pcall(function() df:sample_frac(value, 1) end)
    eq(ok, false, "sample_frac accepted invalid fraction")
    truthy(tostring(err):find("between 0 and 1", 1, true),
      "sample_frac error: " .. tostring(err))
  end
  for _, value in ipairs({ -1, 1.5, "2" }) do
    local ok, err = pcall(function() df:bootstrap(value, 1) end)
    eq(ok, false, "bootstrap accepted invalid n")
    truthy(tostring(err):find("non-negative integer", 1, true),
      "bootstrap error: " .. tostring(err))
  end
  for _, method in ipairs({ "shuffle", "sample", "sample_frac", "bootstrap",
      "train_test_split" }) do
    local ok, err
    if method == "shuffle" then
      ok, err = pcall(function() df:shuffle(-1) end)
    elseif method == "sample" then
      ok, err = pcall(function() df:sample(1, -1) end)
    elseif method == "sample_frac" then
      ok, err = pcall(function() df:sample_frac(0.5, 1.5) end)
    elseif method == "bootstrap" then
      ok, err = pcall(function() df:bootstrap(1, "x") end)
    else
      ok, err = pcall(function() df:train_test_split(0.5, {}) end)
    end
    eq(ok, false, method .. " accepted an invalid seed")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " seed error: " .. tostring(err))
  end
  for _, value in ipairs({ -0.1, 1.1, 0 / 0, "0.5" }) do
    local ok, err = pcall(function() df:train_test_split(value, 1) end)
    eq(ok, false, "train_test_split accepted invalid ratio")
    truthy(tostring(err):find("between 0 and 1", 1, true),
      "split ratio error: " .. tostring(err))
  end
  local empty = df:head(0)
  local ok, err = pcall(function() empty:bootstrap(1) end)
  eq(ok, false, "bootstrap accepted a non-empty n on an empty frame")
  truthy(tostring(err):find("non-empty frame", 1, true),
    "empty bootstrap error: " .. tostring(err))
  empty:close()
  df:close()
  ok, err = pcall(function() df:shuffle(1) end)
  eq(ok, false, "closed shuffle accepted")
  truthy(tostring(err):find("closed", 1, true), "closed shuffle error")
end)

test("aggregate and mode fills replace nulls", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,s\n1,,x\n,4,\n3,6,x\n")
  file:close()
  local df = polars.read_csv(path)
  local mean = df:fill_null_mean({ "a", "b" })
  eq(mean:to_table()[1].a, 1)
  eq(mean:to_table()[1].b, 5)
  eq(mean:to_table()[2].a, 2)
  mean:close()
  local median = df:fill_null_median("a")
  eq(median:to_table()[2].a, 2)
  median:close()
  local minimum = df:fill_null_min({ "a", "b" })
  eq(minimum:to_table()[1].b, 4)
  minimum:close()
  local maximum = df:fill_null_max({ "a", "b" })
  eq(maximum:to_table()[1].b, 6)
  maximum:close()
  local mode = df:fill_null_mode("s")
  eq(mode:to_table()[1].s, "x")
  eq(mode:to_table()[2].s, "x")
  eq(mode:to_table()[3].s, "x")
  mode:close()
  df:close()
end)

test("aggregate and mode fills reject invalid columns", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "fill_null_mean", "fill_null_median",
      "fill_null_min", "fill_null_max" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted missing columns")
    truthy(tostring(err):find("columns must be", 1, true),
      method .. " columns error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:fill_null_mode() end)
  eq(ok, false, "fill_null_mode accepted missing columns")
  truthy(tostring(err):find("columns must be", 1, true),
    "fill_null_mode columns error: " .. tostring(err))
  ok, err = pcall(function() df:fill_null_mode("missing") end)
  eq(ok, false, "fill_null_mode accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "fill_null_mode unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:fill_null_mean("score") end)
  eq(ok, false, "closed fill_null_mean accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed fill_null_mean error")
  ok, err = pcall(function() df:fill_null_mode("team") end)
  eq(ok, false, "closed fill_null_mode accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed fill_null_mode error")
end)

test("temporal conversion and formatting helpers append columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,dt,s\n2024-01-02,2024-01-02 03:04:05,2024-01-02\n")
  file:close()
  local df = polars.read_csv(path, {
    try_parse_dates = true,
    dtypes = { s = "str" },
  })
  local date = df:to_date("dt")
  eq(date:schema().to_date, "date")
  eq(date:to_table()[1].to_date, "2024-01-02")
  date:close()
  local datetime = df:to_datetime("d", "stamp")
  truthy(datetime:schema().stamp:match("^datetime") ~= nil,
    "to_datetime did not produce a datetime")
  eq(datetime:to_table()[1].stamp, "2024-01-02 00:00:00")
  datetime:close()
  local formatted = df:strftime("dt", "%Y-%m-%d %H:%M")
  eq(formatted:to_table()[1].strftime, "2024-01-02 03:04")
  formatted:close()
  local parsed = df:strptime("s", "%Y-%m-%d")
  truthy(parsed:schema().strptime:match("^datetime") ~= nil,
    "strptime did not produce a datetime")
  eq(parsed:to_table()[1].strptime, "2024-01-02 00:00:00")
  parsed:close()
  local epoch = df:epoch("dt")
  eq(epoch:to_table()[1].epoch, 1704164645)
  epoch:close()
  df:close()
end)

test("temporal conversion and formatting reject invalid inputs", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,dt,s\n2024-01-02,2024-01-02 03:04:05,2024-01-02\n")
  file:close()
  local df = polars.read_csv(path, {
    try_parse_dates = true,
    dtypes = { s = "str" },
  })
  local ok, err = pcall(function() df:to_date("s") end)
  eq(ok, false, "to_date accepted a string column")
  truthy(tostring(err):find("date or datetime", 1, true),
    "to_date dtype error: " .. tostring(err))
  ok, err = pcall(function() df:strptime("d", "%Y-%m-%d") end)
  eq(ok, false, "strptime accepted a date column")
  truthy(tostring(err):find("str dtype", 1, true),
    "strptime dtype error: " .. tostring(err))
  for _, method in ipairs({ "strftime", "strptime" }) do
    local column = method == "strftime" and "dt" or "s"
    ok, err = pcall(function() df[method](df, column, "") end)
    eq(ok, false, method .. " accepted an empty format")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " format error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, column, 42) end)
    eq(ok, false, method .. " accepted a non-string format")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " format type error: " .. tostring(err))
  end
  ok, err = pcall(function() df:to_date("dt", "dt") end)
  eq(ok, false, "to_date accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "to_date collision error: " .. tostring(err))
  ok, err = pcall(function() df:strftime("dt", "%Y", "dt") end)
  eq(ok, false, "strftime accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "strftime collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:epoch("dt") end)
  eq(ok, false, "closed epoch accepted")
  truthy(tostring(err):find("closed", 1, true), "closed epoch error")
end)

test("Parquet metadata and parallel writes round-trip", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, {
    compression = "zstd",
    compression_level = 3,
    metadata = { owner = "lua-polars", build = "test" },
    parallel = false,
  })
  local loaded = polars.read_parquet(path)
  eq(loaded:shape(), df:shape())
  eq(loaded:to_table()[1].name, "ana")
  loaded:close()
  df:write_parquet(path, {
    compression = "gzip",
    compression_level = 1,
    metadata = { owner = "lua-polars" },
    parallel = true,
  })
  loaded = polars.read_parquet(path)
  eq(loaded:shape(), df:shape())
  loaded:close()
  df:close()
end)

test("Parquet metadata and parallel options reject invalid values", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  local cases = {
    { { metadata = 42 }, "metadata must be a table" },
    { { metadata = {} }, "metadata must not be empty" },
    { { metadata = { [1] = "x" } }, "metadata keys" },
    { { metadata = { key = 42 } }, "metadata values" },
    { { metadata = { key = "a\0b" } }, "without NUL" },
    { { parallel = "yes" }, "parallel must be a boolean" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:write_parquet(path, case[1]) end)
    eq(ok, false, "invalid Parquet option accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:write_parquet(path, { metadata = { owner = "x" } })
  end)
  eq(ok, false, "closed write_parquet accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed metadata write error")
end)

test("split_at, chunks, and random_split partition rows", function()
  local df = polars.read_csv(fixture)
  local before, after = df:split_at(2)
  eq(before:shape(), 2)
  eq(after:shape(), 3)
  eq(before:to_table()[2].name, "bia")
  eq(after:to_table()[1].name, "caio")
  before:close()
  after:close()
  local empty_head, all_tail = df:split_at(0)
  eq(empty_head:shape(), 0)
  eq(all_tail:shape(), 5)
  empty_head:close()
  all_tail:close()
  local all_head, empty_tail = df:split_at(5)
  eq(all_head:shape(), 5)
  eq(empty_tail:shape(), 0)
  all_head:close()
  empty_tail:close()

  local chunks = df:chunks(2)
  eq(#chunks, 3)
  eq(chunks[1]:shape(), 2)
  eq(chunks[2]:shape(), 2)
  eq(chunks[3]:shape(), 1)
  eq(chunks[1]:to_table()[1].name, "ana")
  eq(chunks[3]:to_table()[1].name, "eva")
  for _, chunk in ipairs(chunks) do
    chunk:close()
  end
  local empty = df:head(0)
  local empty_chunks = empty:chunks(2)
  eq(#empty_chunks, 0)
  empty:close()

  local parts = df:random_split({ 0.6, 0.4 }, 5)
  eq(#parts, 2)
  eq(parts[1]:shape(), 3)
  eq(parts[2]:shape(), 2)
  for _, part in ipairs(parts) do
    part:close()
  end
  local single = df:random_split({ 1 }, 5)
  eq(single[1]:shape(), 5)
  single[1]:close()
  local with_zero = df:random_split({ 0.5, 0.5, 0 }, 5)
  eq(with_zero[1]:shape(), 2)
  eq(with_zero[2]:shape(), 3)
  eq(with_zero[3]:shape(), 0)
  for _, part in ipairs(with_zero) do
    part:close()
  end
  df:close()
end)

test("split and chunk helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { "split_at", { -1 }, "between 0 and the row count" },
    { "split_at", { 6 }, "between 0 and the row count" },
    { "split_at", { 1.5 }, "between 0 and the row count" },
    { "chunks", { 0 }, "positive integer" },
    { "chunks", { 1.5 }, "positive integer" },
    { "random_split", { {} }, "must not be empty" },
    { "random_split", { "x" }, "non-empty list" },
    { "random_split", { { [1] = 0.5, [3] = 0.5 } }, "contiguous list" },
    { "random_split", { { -0.1, 1.1 } }, "between 0 and 1" },
    { "random_split", { { 0.2, 0.2 } }, "sum to 1" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df[case[1]](df, unpack(case[2])) end)
    eq(ok, false, case[1] .. " accepted invalid input")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  local valid_seed, seed_err = pcall(function()
    df:random_split({ 1 }, -1)
  end)
  eq(valid_seed, false, "random_split accepted an invalid seed")
  truthy(tostring(seed_err):find("seed", 1, true),
    "random_split seed error: " .. tostring(seed_err))
  df:close()
  local ok, err = pcall(function() df:split_at(1) end)
  eq(ok, false, "closed split_at accepted")
  truthy(tostring(err):find("closed", 1, true), "closed split_at error")
end)

test("select helpers filter columns by dtype", function()
  local df = polars.read_csv(fixture)
  local numeric = df:select_numeric()
  eq(table.concat(numeric:columns(), ","), "score")
  numeric:close()
  local strings = df:select_strings()
  eq(table.concat(strings:columns(), ","), "name,team")
  strings:close()
  local booleans = df:select_booleans()
  eq(table.concat(booleans:columns(), ","), "active")
  booleans:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,dt,n\n2024-01-02,2024-01-02 03:04:05,1\n")
  file:close()
  local temporal = polars.read_csv(path, { try_parse_dates = true })
  local dates = temporal:select_temporal()
  eq(table.concat(dates:columns(), ","), "d,dt")
  dates:close()
  temporal:close()
  df:close()
end)

test("select and drop by dtype reject invalid requests", function()
  local df = polars.read_csv(fixture)
  local dropped = df:drop_by_dtype("string")
  eq(table.concat(dropped:columns(), ","), "score,active")
  dropped:close()
  dropped = df:drop_by_dtype("i64")
  eq(table.concat(dropped:columns(), ","), "name,team,active")
  dropped:close()
  local ok, err = pcall(function() df:drop_by_dtype("") end)
  eq(ok, false, "drop_by_dtype accepted an empty dtype")
  truthy(tostring(err):find("non-empty string", 1, true),
    "drop dtype error: " .. tostring(err))
  ok, err = pcall(function() df:drop_by_dtype("missing") end)
  eq(ok, false, "drop_by_dtype accepted an unknown dtype")
  truthy(tostring(err):find("found no columns", 1, true),
    "drop unknown error: " .. tostring(err))
  local numeric = df:select_numeric()
  ok, err = pcall(function() numeric:drop_by_dtype("numeric") end)
  eq(ok, false, "drop_by_dtype dropped every column")
  truthy(tostring(err):find("drop every column", 1, true),
    "drop all error: " .. tostring(err))
  numeric:close()
  local strings = df:select_strings()
  ok, err = pcall(function() strings:select_temporal() end)
  eq(ok, false, "select_temporal accepted a frame without temporal columns")
  truthy(tostring(err):find("found no columns", 1, true),
    "select temporal error: " .. tostring(err))
  strings:close()
  df:close()
  ok, err = pcall(function() df:select_numeric() end)
  eq(ok, false, "closed select_numeric accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed select_numeric error")
end)

test("normalization and math helpers append numeric columns", function()
  local df = polars.read_csv(fixture)
  local standardized = df:standardize("score")
  truthy(math.abs(standardized:to_table()[1].standardize -
    0.51816324713832) < 1e-12, "unexpected standardized value")
  standardized:close()
  local scaled = df:min_max_scale("score")
  truthy(math.abs(scaled:to_table()[1].min_max_scale -
    0.71428571428571) < 1e-12, "unexpected min-max value")
  scaled:close()
  local centered = df:center("score")
  truthy(math.abs(centered:to_table()[1].center - 1.4) < 1e-12,
    "unexpected center value")
  centered:close()
  local logged = df:log1p("score")
  truthy(math.abs(logged:to_table()[1].log1p - 2.3978952727984) < 1e-12,
    "unexpected log1p value")
  logged:close()
  local exponentiated = df:exp("score")
  truthy(math.abs(exponentiated:to_table()[1].exp -
    22026.465794807) < 1e-9, "unexpected exp value")
  exponentiated:close()
  df:close()
end)

test("normalization and math helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "standardize", "min_max_scale", "center", "log1p",
      "exp" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:exp("missing") end)
  eq(ok, false, "exp accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "exp unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:center("score") end)
  eq(ok, false, "closed center accepted")
  truthy(tostring(err):find("closed", 1, true), "closed center error")
end)

test("column arithmetic helpers append row-wise results", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\n6,3\n10,4\n")
  file:close()
  local df = polars.read_csv(path)
  local added = df:add_columns("a", "b")
  eq(added:to_table()[1].add_columns, 9)
  eq(added:to_table()[2].add_columns, 14)
  added:close()
  local subtracted = df:subtract_columns("a", "b", "diff")
  eq(subtracted:to_table()[1].diff, 3)
  eq(subtracted:to_table()[2].diff, 6)
  subtracted:close()
  local multiplied = df:multiply_columns("a", "b")
  eq(multiplied:to_table()[1].multiply_columns, 18)
  eq(multiplied:to_table()[2].multiply_columns, 40)
  multiplied:close()
  local divided = df:divide_columns("a", "b")
  eq(divided:to_table()[1].divide_columns, 2)
  truthy(math.abs(divided:to_table()[2].divide_columns - 2.5) < 1e-12,
    "unexpected column division")
  divided:close()
  local modulo = df:modulo_columns("a", "b")
  eq(modulo:to_table()[1].modulo_columns, 0)
  eq(modulo:to_table()[2].modulo_columns, 2)
  modulo:close()
  df:close()
end)

test("column arithmetic helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "add_columns", "subtract_columns",
      "multiply_columns", "divide_columns", "modulo_columns" }) do
    local ok, err = pcall(function() df[method](df, "name", "score") end)
    eq(ok, false, method .. " accepted a string left column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " left dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "name") end)
    eq(ok, false, method .. " accepted a string right column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " right dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:add_columns("score", "missing") end)
  eq(ok, false, "add_columns accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "add_columns unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:multiply_columns("score", "score") end)
  eq(ok, false, "closed multiply_columns accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed multiply_columns error")
end)

test("Parquet footer metadata can be inspected", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, {
    metadata = { owner = "lua-polars", build = "test" },
    row_group_size = 2,
    parallel = false,
  })
  local metadata = polars.parquet_metadata(path)
  truthy(metadata.version >= 1, "unexpected Parquet version")
  eq(metadata.num_rows, 5)
  truthy(metadata.num_row_groups >= 1, "unexpected row-group count")
  truthy(type(metadata.created_by) == "string" and metadata.created_by ~= "",
    "unexpected Parquet created_by")
  eq(metadata.key_value_metadata.owner, "lua-polars")
  eq(metadata.key_value_metadata.build, "test")
  eq(polars.parquet_num_rows(path), 5)
  eq(polars.parquet_num_row_groups(path), metadata.num_row_groups)
  eq(polars.parquet_created_by(path), metadata.created_by)
  eq(polars.parquet_key_value_metadata(path).owner, "lua-polars")
  eq(metadata.num_columns, 4)
  eq(table.concat(metadata.column_names, ","), "name,team,score,active")
  eq(table.concat(polars.parquet_column_names(path), ","),
    "name,team,score,active")
  eq(polars.parquet_num_columns(path), 4)
  eq(metadata.num_physical_columns, 4)
  eq(table.concat(polars.parquet_physical_column_names(path), ","),
    "name,team,score,active")
  eq(polars.parquet_num_physical_columns(path), 4)
  eq(polars.parquet_physical_column_type(path, 3), "int64")
  eq(polars.parquet_physical_column_max_definition_level(path, 1), 1)
  eq(polars.parquet_physical_column_max_repetition_level(path, 1), 0)
  eq(#metadata.row_groups, metadata.num_row_groups)
  local grouped_rows = 0
  for index, group in ipairs(metadata.row_groups) do
    grouped_rows = grouped_rows + group.num_rows
    eq(polars.parquet_row_group_num_rows(path, index), group.num_rows)
    eq(polars.parquet_row_group_bytes(path, index), group.total_byte_size)
    eq(polars.parquet_row_group_num_columns(path, index), group.num_columns)
    eq(polars.parquet_row_group_compressed_bytes(path, index),
      group.compressed_size)
    eq(polars.parquet_row_group_byte_range_start(path, index),
      group.byte_range_start)
    eq(polars.parquet_row_group_byte_range_end(path, index),
      group.byte_range_end)
    eq(polars.parquet_row_group_has_sorting_columns(path, index),
      group.has_sorting_columns)
    truthy(group.total_byte_size >= 0, "unexpected row-group byte size")
    truthy(group.byte_range_start < group.byte_range_end,
      "unexpected row-group byte range")
    local chunks = polars.parquet_column_chunks(path, index)
    eq(#chunks, group.num_columns)
    for column, chunk in ipairs(chunks) do
      eq(polars.parquet_column_chunk_num_values(path, index, column),
        chunk.num_values)
      eq(polars.parquet_column_chunk_compressed_bytes(path, index, column),
        chunk.total_compressed_size)
      eq(polars.parquet_column_chunk_uncompressed_bytes(path, index, column),
        chunk.total_uncompressed_size)
      eq(polars.parquet_column_chunk_offset(path, index, column),
        chunk.data_page_offset)
      eq(polars.parquet_column_chunk_has_index_page(path, index, column),
        chunk.has_index_page)
      eq(polars.parquet_column_chunk_index_offset(path, index, column),
        chunk.index_page_offset)
      eq(polars.parquet_column_chunk_has_dictionary_page(path, index, column),
        chunk.dictionary_page_offset ~= polars.null)
      eq(polars.parquet_column_chunk_dictionary_offset(path, index, column),
        chunk.dictionary_page_offset)
      eq(polars.parquet_column_chunk_bloom_filter_offset(path, index, column),
        chunk.bloom_filter_offset)
      eq(polars.parquet_column_chunk_compression(path, index, column),
        chunk.compression)
      eq(polars.parquet_column_chunk_has_bloom_filter(path, index, column),
        chunk.bloom_filter_offset ~= polars.null or
          chunk.bloom_filter_length ~= polars.null)
      eq(polars.parquet_column_chunk_bloom_filter_length(path, index, column),
        chunk.bloom_filter_length)
      eq(polars.parquet_column_chunk_offset_index_offset(path, index, column),
        chunk.offset_index_offset)
      eq(polars.parquet_column_chunk_column_index_offset(path, index, column),
        chunk.column_index_offset)
      eq(polars.parquet_column_chunk_has_offset_index(path, index, column),
        chunk.offset_index_offset ~= polars.null or
          chunk.offset_index_length ~= polars.null)
      eq(polars.parquet_column_chunk_offset_index_length(path, index, column),
        chunk.offset_index_length)
      eq(polars.parquet_column_chunk_column_index_length(path, index, column),
        chunk.column_index_length)
      eq(polars.parquet_column_chunk_byte_range_start(path, index, column),
        chunk.byte_range_start)
      eq(polars.parquet_column_chunk_byte_range_end(path, index, column),
        chunk.byte_range_end)
      truthy(chunk.byte_range_start < chunk.byte_range_end,
        "unexpected column-chunk byte range")
      local statistics = polars.parquet_column_chunk_statistics(path, index,
        column)
      eq(statistics.has_statistics, chunk.has_statistics)
      eq(statistics.null_count, chunk.null_count)
      eq(statistics.distinct_count, chunk.distinct_count)
      eq(statistics.has_min_max, chunk.has_min_max)
      eq(statistics.min_max_exact, chunk.min_max_exact)
      eq(polars.parquet_column_chunk_has_statistics(path, index, column),
        chunk.has_statistics)
      eq(polars.parquet_column_chunk_null_count(path, index, column),
        chunk.null_count)
      eq(polars.parquet_column_chunk_distinct_count(path, index, column),
        chunk.distinct_count)
      eq(polars.parquet_column_chunk_has_min_max(path, index, column),
        chunk.has_min_max)
      truthy(chunk.num_values >= 0, "unexpected column-chunk value count")
      truthy(chunk.data_page_offset > 0, "unexpected data page offset")
    end
  end
  eq(grouped_rows, 5)
  df:close()

  local plain_path = new_temp_path(".parquet")
  local plain = polars.read_csv(fixture)
  plain:write_parquet(plain_path)
  local plain_metadata = polars.parquet_metadata(plain_path)
  eq(plain_metadata.key_value_metadata.owner, nil)
  plain:close()
end)

test("Parquet row-group helpers reject invalid indexes", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { row_group_size = 2 })
  local count = polars.parquet_num_row_groups(path)
  for _, index in ipairs({ 0, 1.5, count + 1 }) do
    local ok, err = pcall(function()
      polars.parquet_row_group_num_rows(path, index)
    end)
    eq(ok, false, "invalid row-group index accepted")
    truthy(tostring(err):find("index", 1, true),
      "row-group index error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    polars.parquet_row_group_bytes("/definitely/missing.parquet", 1)
  end)
  eq(ok, false, "missing row-group file accepted")
  truthy(tostring(err):find("No such file", 1, true),
    "missing row-group file error: " .. tostring(err))
  df:close()
end)

test("Parquet column-chunk helpers reject invalid indexes", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { row_group_size = 2 })
  local columns = polars.parquet_num_columns(path)
  for _, column in ipairs({ 0, 1.5, columns + 1 }) do
    local ok, err = pcall(function()
      polars.parquet_column_chunk_num_values(path, 1, column)
    end)
    eq(ok, false, "invalid column-chunk index accepted")
    truthy(tostring(err):find("column", 1, true),
      "column-chunk index error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    polars.parquet_column_chunks(path, 99)
  end)
  eq(ok, false, "invalid row-group index accepted")
  truthy(tostring(err):find("out of range", 1, true),
    "row-group index error: " .. tostring(err))
  ok, err = pcall(function()
    polars.parquet_column_chunk_offset("/definitely/missing.parquet", 1, 1)
  end)
  eq(ok, false, "missing column-chunk file accepted")
  truthy(tostring(err):find("No such file", 1, true),
    "missing column-chunk file error: " .. tostring(err))
  df:close()
end)

test("Parquet page metadata helpers validate chunks", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { row_group_size = 2 })
  eq(polars.parquet_column_chunk_has_index_page(path, 1, 1), false)
  eq(polars.parquet_column_chunk_index_offset(path, 1, 1), polars.null)
  eq(polars.parquet_column_chunk_has_dictionary_page(path, 1, 1), true)
  truthy(polars.parquet_column_chunk_dictionary_offset(path, 1, 1) > 0,
    "unexpected dictionary page offset")
  eq(polars.parquet_column_chunk_bloom_filter_offset(path, 1, 1),
    polars.null)
  local ok, err = pcall(function()
    polars.parquet_column_chunk_has_index_page(path, 1, 0)
  end)
  eq(ok, false, "invalid page column accepted")
  truthy(tostring(err):find("column", 1, true),
    "page column error: " .. tostring(err))
  ok, err = pcall(function()
    polars.parquet_column_chunk_dictionary_offset(path, 1, 0)
  end)
  eq(ok, false, "invalid dictionary column accepted")
  truthy(tostring(err):find("column", 1, true),
    "dictionary column error: " .. tostring(err))
  df:close()
end)

test("Parquet row-group summary helpers validate indexes", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { row_group_size = 2 })
  eq(polars.parquet_row_group_num_columns(path, 1), 4)
  truthy(polars.parquet_row_group_compressed_bytes(path, 1) > 0,
    "unexpected compressed row-group size")
  truthy(polars.parquet_row_group_byte_range_start(path, 1) <
    polars.parquet_row_group_byte_range_end(path, 1),
    "unexpected row-group byte range")
  eq(type(polars.parquet_row_group_has_sorting_columns(path, 1)), "boolean")
  local ok, err = pcall(function()
    polars.parquet_row_group_num_columns(path, 0)
  end)
  eq(ok, false, "invalid row-group summary index accepted")
  truthy(tostring(err):find("index", 1, true),
    "row-group summary error: " .. tostring(err))
  ok, err = pcall(function()
    polars.parquet_row_group_compressed_bytes(path, 99)
  end)
  eq(ok, false, "out-of-range summary index accepted")
  truthy(tostring(err):find("out of range", 1, true),
    "row-group summary range error: " .. tostring(err))
  df:close()
end)

test("Parquet chunk compression and index helpers validate chunks", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { compression = "snappy", row_group_size = 2 })
  eq(polars.parquet_column_chunk_compression(path, 1, 1), "snappy")
  eq(polars.parquet_column_chunk_has_bloom_filter(path, 1, 1), false)
  eq(polars.parquet_column_chunk_bloom_filter_length(path, 1, 1), polars.null)
  truthy(polars.parquet_column_chunk_offset_index_offset(path, 1, 1) > 0,
    "unexpected offset index")
  truthy(polars.parquet_column_chunk_column_index_offset(path, 1, 1) > 0,
    "unexpected column index")
  local ok, err = pcall(function()
    polars.parquet_column_chunk_compression(path, 1, 0)
  end)
  eq(ok, false, "invalid compression column accepted")
  truthy(tostring(err):find("column", 1, true),
    "compression column error: " .. tostring(err))
  ok, err = pcall(function()
    polars.parquet_column_chunk_offset_index_offset(path, 99, 1)
  end)
  eq(ok, false, "invalid offset-index row group accepted")
  truthy(tostring(err):find("out of range", 1, true),
    "offset-index row-group error: " .. tostring(err))
  df:close()
end)

test("Parquet chunk index-length and byte-range helpers validate", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { row_group_size = 2 })
  eq(polars.parquet_column_chunk_has_offset_index(path, 1, 1), true)
  truthy(polars.parquet_column_chunk_offset_index_length(path, 1, 1) > 0,
    "unexpected offset-index length")
  truthy(polars.parquet_column_chunk_column_index_length(path, 1, 1) > 0,
    "unexpected column-index length")
  truthy(polars.parquet_column_chunk_byte_range_start(path, 1, 1) <
    polars.parquet_column_chunk_byte_range_end(path, 1, 1),
    "unexpected column-chunk byte range")
  local ok, err = pcall(function()
    polars.parquet_column_chunk_has_offset_index(path, 1, 0)
  end)
  eq(ok, false, "invalid offset-index column accepted")
  truthy(tostring(err):find("column", 1, true),
    "offset-index column error: " .. tostring(err))
  ok, err = pcall(function()
    polars.parquet_column_chunk_byte_range_start(path, 1, 99)
  end)
  eq(ok, false, "out-of-range byte-range column accepted")
  truthy(tostring(err):find("out of range", 1, true),
    "byte-range column error: " .. tostring(err))
  df:close()
end)

test("Parquet statistics helpers validate chunks", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { row_group_size = 2 })
  eq(polars.parquet_column_chunk_has_statistics(path, 1, 1), true)
  eq(polars.parquet_column_chunk_null_count(path, 1, 1), 0)
  eq(polars.parquet_column_chunk_has_min_max(path, 1, 1), true)
  local statistics = polars.parquet_column_chunk_statistics(path, 1, 1)
  eq(statistics.has_statistics, true)
  eq(statistics.null_count, 0)
  eq(type(statistics.has_min_max), "boolean")
  local ok, err = pcall(function()
    polars.parquet_column_chunk_has_statistics(path, 1, 0)
  end)
  eq(ok, false, "invalid statistics column accepted")
  truthy(tostring(err):find("column", 1, true),
    "statistics column error: " .. tostring(err))
  ok, err = pcall(function()
    polars.parquet_column_chunk_null_count(path, 99, 1)
  end)
  eq(ok, false, "invalid statistics row group accepted")
  truthy(tostring(err):find("out of range", 1, true),
    "statistics row-group error: " .. tostring(err))
  df:close()
end)

test("Parquet physical-column helpers validate indexes", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".parquet")
  df:write_parquet(path, { row_group_size = 2 })
  eq(polars.parquet_num_physical_columns(path), 4)
  eq(polars.parquet_physical_column_type(path, 1), "bytearray")
  local ok, err = pcall(function()
    polars.parquet_physical_column_type(path, 0)
  end)
  eq(ok, false, "invalid physical column accepted")
  truthy(tostring(err):find("index", 1, true),
    "physical column error: " .. tostring(err))
  ok, err = pcall(function()
    polars.parquet_physical_column_max_definition_level(path, 99)
  end)
  eq(ok, false, "out-of-range physical column accepted")
  truthy(tostring(err):find("out of range", 1, true),
    "physical column range error: " .. tostring(err))
  ok, err = pcall(function()
    polars.parquet_physical_column_names("/definitely/missing.parquet")
  end)
  eq(ok, false, "missing physical-column file accepted")
  truthy(tostring(err):find("No such file", 1, true),
    "physical-column path error: " .. tostring(err))
  df:close()
end)

test("Parquet metadata helpers reject invalid paths and files", function()
  local df = polars.read_csv(fixture)
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a\n1\n")
  file:close()
  local cases = {
    { "", "non-empty string" },
    { 42, "non-empty string" },
    { "/definitely/missing.parquet", "No such file" },
    { path, "arquet" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() polars.parquet_metadata(case[1]) end)
    eq(ok, false, "invalid Parquet metadata path accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
end)

test("column comparison helpers append Boolean markers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\n1,2\n3,2\n2,2\n")
  file:close()
  local df = polars.read_csv(path)
  local equal = df:equal_columns("a", "b")
  eq(equal:to_table()[1].equal_columns, false)
  eq(equal:to_table()[3].equal_columns, true)
  equal:close()
  local different = df:not_equal_columns("a", "b", "diff")
  eq(different:to_table()[1].diff, true)
  eq(different:to_table()[3].diff, false)
  different:close()
  local less = df:less_columns("a", "b")
  eq(less:to_table()[1].less_columns, true)
  eq(less:to_table()[2].less_columns, false)
  less:close()
  local less_equal = df:less_equal_columns("a", "b")
  eq(less_equal:to_table()[1].less_equal_columns, true)
  eq(less_equal:to_table()[3].less_equal_columns, true)
  less_equal:close()
  local greater = df:greater_columns("a", "b")
  eq(greater:to_table()[2].greater_columns, true)
  eq(greater:to_table()[3].greater_columns, false)
  greater:close()
  local same = df:equal_columns("a", "a")
  eq(same:to_table()[1].equal_columns, true)
  same:close()
  df:close()
end)

test("column comparison helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "equal_columns", "not_equal_columns",
      "less_columns", "less_equal_columns", "greater_columns" }) do
    local ok, err = pcall(function() df[method](df, 42, "score") end)
    eq(ok, false, method .. " accepted a non-string left column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " left type error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 42) end)
    eq(ok, false, method .. " accepted a non-string right column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " right type error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:equal_columns("missing", "score") end)
  eq(ok, false, "equal_columns accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "equal_columns unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:less_columns("score", "score") end)
  eq(ok, false, "closed less_columns accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed less_columns error")
end)

test("Boolean column helpers append logic markers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\ntrue,true\ntrue,false\nfalse,true\nfalse,false\n")
  file:close()
  local df = polars.read_csv(path)
  local anded = df:and_columns("a", "b")
  eq(anded:to_table()[1].and_columns, true)
  eq(anded:to_table()[2].and_columns, false)
  anded:close()
  local ored = df:or_columns("a", "b", "either")
  eq(ored:to_table()[2].either, true)
  eq(ored:to_table()[4].either, false)
  ored:close()
  local xored = df:xor_columns("a", "b")
  eq(xored:to_table()[1].xor_columns, false)
  eq(xored:to_table()[2].xor_columns, true)
  eq(xored:to_table()[3].xor_columns, true)
  eq(xored:to_table()[4].xor_columns, false)
  xored:close()
  local negated = df:not_column("a")
  eq(negated:to_table()[1].not_column, false)
  eq(negated:to_table()[3].not_column, true)
  negated:close()
  local ge = df:greater_equal_columns("a", "b")
  eq(ge:to_table()[1].greater_equal_columns, true)
  eq(ge:to_table()[4].greater_equal_columns, true)
  ge:close()
  df:close()
end)

test("Boolean column helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "and_columns", "or_columns", "xor_columns" }) do
    local ok, err = pcall(function() df[method](df, "score", "active") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("bool dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "active", "active", "active") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:not_column("score") end)
  eq(ok, false, "not_column accepted a numeric column")
  truthy(tostring(err):find("bool dtype", 1, true),
    "not_column dtype error: " .. tostring(err))
  ok, err = pcall(function() df:not_column("active", "active") end)
  eq(ok, false, "not_column accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "not_column collision error: " .. tostring(err))
  ok, err = pcall(function() df:greater_equal_columns("score", "missing") end)
  eq(ok, false, "greater_equal_columns accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "greater_equal_columns unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:and_columns("active", "active") end)
  eq(ok, false, "closed and_columns accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed and_columns error")
end)

test("math helpers append roots, logarithms, and powers", function()
  local df = polars.read_csv(fixture)
  local square = df:sqrt("score")
  truthy(math.abs(square:to_table()[1].sqrt - 3.1622776601684) < 1e-12,
    "unexpected square root")
  square:close()
  local cube = df:cbrt("score")
  truthy(math.abs(cube:to_table()[1].cbrt - 2.1544346900319) < 1e-12,
    "unexpected cube root")
  cube:close()
  local natural = df:ln("score")
  truthy(math.abs(natural:to_table()[1].ln - 2.302585092994) < 1e-12,
    "unexpected natural log")
  natural:close()
  local base10 = df:log10("score")
  truthy(math.abs(base10:to_table()[1].log10 - 1) < 1e-12,
    "unexpected base-10 log")
  base10:close()
  local powered = df:pow("score", 2)
  eq(powered:to_table()[1].pow, 100)
  powered:close()
  df:close()
end)

test("math helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "sqrt", "cbrt", "ln", "log10" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  for _, value in ipairs({ 0 / 0, math.huge, -math.huge, "2" }) do
    local ok, err = pcall(function() df:pow("score", value) end)
    eq(ok, false, "pow accepted an invalid exponent")
    truthy(tostring(err):find("finite number", 1, true),
      "pow exponent error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:pow("name", 2) end)
  eq(ok, false, "pow accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "pow dtype error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:sqrt("score") end)
  eq(ok, false, "closed sqrt accepted")
  truthy(tostring(err):find("closed", 1, true), "closed sqrt error")
end)

test("trigonometric helpers append numeric columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-1\n0\n1\n")
  file:close()
  local df = polars.read_csv(path)
  local sine = df:sin("v")
  truthy(math.abs(sine:to_table()[1].sin + 0.8414709848079) < 1e-12,
    "unexpected sine")
  sine:close()
  local cosine = df:cos("v")
  truthy(math.abs(cosine:to_table()[2].cos - 1) < 1e-12,
    "unexpected cosine")
  cosine:close()
  local tangent = df:tan("v")
  truthy(math.abs(tangent:to_table()[3].tan - 1.5574077246549) < 1e-12,
    "unexpected tangent")
  tangent:close()
  local arcsine = df:asin("v", "angle")
  truthy(math.abs(arcsine:to_table()[1].angle + 1.5707963267949) < 1e-12,
    "unexpected arcsine")
  arcsine:close()
  local arccosine = df:acos("v")
  truthy(math.abs(arccosine:to_table()[3].acos) < 1e-12,
    "unexpected arccosine")
  arccosine:close()
  df:close()
end)

test("trigonometric helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "sin", "cos", "tan", "asin", "acos" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:sin("missing") end)
  eq(ok, false, "sin accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "sin unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:cos("score") end)
  eq(ok, false, "closed cos accepted")
  truthy(tostring(err):find("closed", 1, true), "closed cos error")
end)

test("schema helpers inspect columns and dtypes", function()
  local df = polars.read_csv(fixture)
  eq(df:has_column("score"), true)
  eq(df:has_column("missing"), false)
  eq(df:column_dtype("score"), "i64")
  eq(df:column_dtype("name"), "str")
  eq(df:column_index("name"), 1)
  eq(df:column_index("score"), 3)
  eq(df:is_numeric_column("score"), true)
  eq(df:is_numeric_column("name"), false)
  eq(df:is_temporal_column("score"), false)
  df:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,dt\n2024-01-02,2024-01-02 03:04:05\n")
  file:close()
  local temporal = polars.read_csv(path, { try_parse_dates = true })
  eq(temporal:is_temporal_column("d"), true)
  eq(temporal:is_temporal_column("dt"), true)
  temporal:close()
end)

test("schema helpers reject invalid column names", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_column", "column_dtype", "column_index",
      "is_numeric_column", "is_temporal_column" }) do
    local ok, err = pcall(function() df[method](df, 42) end)
    eq(ok, false, method .. " accepted a non-string column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " type error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  for _, method in ipairs({ "column_dtype", "column_index",
      "is_numeric_column", "is_temporal_column" }) do
    local ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:has_column("score") end)
  eq(ok, false, "closed has_column accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_column error")
end)

test("column layout helpers reorder, move, swap, and affix names", function()
  local df = polars.read_csv(fixture)
  local reordered = df:reorder({ "score", "name" })
  eq(table.concat(reordered:columns(), ","), "score,name,team,active")
  eq(reordered:to_table()[1].score, 10)
  reordered:close()
  local moved = df:move_column("active", 1)
  eq(table.concat(moved:columns(), ","), "active,name,team,score")
  moved:close()
  moved = df:move_column("name", 4)
  eq(table.concat(moved:columns(), ","), "team,score,active,name")
  moved:close()
  local swapped = df:swap_columns("name", "score")
  eq(table.concat(swapped:columns(), ","), "score,team,name,active")
  swapped:close()
  local prefixed = df:prefix_columns("p_")
  eq(table.concat(prefixed:columns(), ","), "p_name,p_team,p_score,p_active")
  prefixed:close()
  local suffixed = df:suffix_columns("_s")
  eq(table.concat(suffixed:columns(), ","), "name_s,team_s,score_s,active_s")
  suffixed:close()
  eq(table.concat(df:columns(), ","), "name,team,score,active")
  df:close()
end)

test("column layout helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { "reorder", { {} }, "must not be empty" },
    { "reorder", { "missing" }, "is not a column" },
    { "reorder", { { "name", "name" } }, "duplicate" },
    { "move_column", { "missing", 1 }, "is not a column" },
    { "move_column", { "name", 0 }, "between 1 and the column count" },
    { "move_column", { "name", 5 }, "between 1 and the column count" },
    { "move_column", { "name", 1.5 }, "between 1 and the column count" },
    { "swap_columns", { "missing", "name" }, "is not a column" },
    { "swap_columns", { "name", "missing" }, "is not a column" },
    { "prefix_columns", { "" }, "non-empty string" },
    { "prefix_columns", { 42 }, "non-empty string" },
    { "suffix_columns", { "" }, "non-empty string" },
    { "suffix_columns", { "x\0" }, "without NUL" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df[case[1]](df, unpack(case[2])) end)
    eq(ok, false, case[1] .. " accepted invalid input")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:reorder({ "name" }) end)
  eq(ok, false, "closed reorder accepted")
  truthy(tostring(err):find("closed", 1, true), "closed reorder error")
end)

test("positional column helpers select head, tail, slices, and takes", function()
  local df = polars.read_csv(fixture)
  local head = df:head_columns(2)
  eq(table.concat(head:columns(), ","), "name,team")
  head:close()
  local tail = df:tail_columns(2)
  eq(table.concat(tail:columns(), ","), "score,active")
  tail:close()
  local head_all = df:head_columns(10)
  eq(table.concat(head_all:columns(), ","), "name,team,score,active")
  head_all:close()
  local slice = df:slice_columns(1, 2)
  eq(table.concat(slice:columns(), ","), "team,score")
  slice:close()
  slice = df:slice_columns(2, 10)
  eq(table.concat(slice:columns(), ","), "score,active")
  slice:close()
  local taken = df:take_columns({ 1, -1 })
  eq(table.concat(taken:columns(), ","), "name,active")
  taken:close()
  local dropped = df:drop_columns({ 2, 3 })
  eq(table.concat(dropped:columns(), ","), "name,active")
  dropped:close()
  eq(table.concat(df:columns(), ","), "name,team,score,active")
  df:close()
end)

test("positional column helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { "head_columns", { 0 }, "positive integer" },
    { "head_columns", { 1.5 }, "positive integer" },
    { "tail_columns", { 0 }, "positive integer" },
    { "slice_columns", { -1, 1 }, "non-negative integer" },
    { "slice_columns", { 0, 0 }, "positive integer" },
    { "slice_columns", { 4, 1 }, "out of range" },
    { "take_columns", { {} }, "must not be empty" },
    { "take_columns", { "x" }, "non-empty list" },
    { "take_columns", { { 1, 5 } }, "out of range" },
    { "take_columns", { { 0 } }, "non-zero integers" },
    { "take_columns", { { 1, 1 } }, "must not repeat" },
    { "take_columns", { { [1] = 1, [3] = 2 } }, "contiguous list" },
    { "drop_columns", { { 1, 2, 3, 4 } }, "drop every column" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df[case[1]](df, unpack(case[2])) end)
    eq(ok, false, case[1] .. " accepted invalid input")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:head_columns(1) end)
  eq(ok, false, "closed head_columns accepted")
  truthy(tostring(err):find("closed", 1, true), "closed head_columns error")
end)

test("null, constancy, and duplicate profiling helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\n1,\n1,x\n1,\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:has_nulls("b"), true)
  eq(df:has_nulls("a"), false)
  eq(df:is_constant("a"), true)
  eq(df:is_constant("b"), true)
  truthy(math.abs(df:null_fraction("b") - 2 / 3) < 1e-12,
    "unexpected null fraction")
  truthy(math.abs(df:non_null_fraction("b") - 1 / 3) < 1e-12,
    "unexpected non-null fraction")
  eq(df:duplicate_row_count(), 1)
  local empty = df:head(0)
  eq(empty:null_fraction("b"), 0)
  eq(empty:non_null_fraction("b"), 0)
  empty:close()
  local doubled = df:concat(df)
  eq(doubled:duplicate_row_count(), 4)
  doubled:close()
  df:close()
end)

test("profiling helpers reject invalid columns and frames", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_nulls", "is_constant", "null_fraction",
      "non_null_fraction" }) do
    local ok, err = pcall(function() df[method](df, 42) end)
    eq(ok, false, method .. " accepted a non-string column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " type error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:duplicate_row_count() end)
  eq(ok, false, "closed duplicate_row_count accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed duplicate_row_count error")
end)

test("cast copy helpers append converted columns", function()
  local df = polars.read_csv(fixture)
  local i32 = df:to_i32("score")
  eq(i32:schema().to_i32, "i32")
  eq(i32:to_table()[1].to_i32, 10)
  i32:close()
  local i64 = df:to_i64("score", "wide")
  eq(i64:schema().wide, "i64")
  eq(i64:to_table()[1].wide, 10)
  i64:close()
  local f64 = df:to_f64("score")
  eq(f64:schema().to_f64, "f64")
  eq(f64:to_table()[1].to_f64, 10)
  f64:close()
  local text = df:to_str("score")
  eq(text:schema().to_str, "str")
  eq(text:to_table()[1].to_str, "10")
  text:close()
  local boolean = df:to_bool("active")
  eq(boolean:schema().to_bool, "bool")
  eq(boolean:to_table()[1].to_bool, true)
  boolean:close()
  df:close()
end)

test("cast copy helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "to_i32", "to_i64", "to_f64", "to_str",
      "to_bool" }) do
    local ok, err = pcall(function() df[method](df, 42) end)
    eq(ok, false, method .. " accepted a non-string column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " type error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:to_bool("name") end)
  eq(ok, false, "to_bool accepted an unsupported cast")
  truthy(tostring(err):find("not supported", 1, true),
    "to_bool cast error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:to_i64("score") end)
  eq(ok, false, "closed to_i64 accepted")
  truthy(tostring(err):find("closed", 1, true), "closed to_i64 error")
end)

test("conditional filters select true, false, null, and ranges", function()
  local df = polars.read_csv(fixture)
  local truthy_rows = df:filter_true("active")
  eq(truthy_rows:shape(), 3)
  eq(truthy_rows:to_table()[1].active, true)
  truthy_rows:close()
  local falsy_rows = df:filter_false("active")
  eq(falsy_rows:shape(), 2)
  eq(falsy_rows:to_table()[1].active, false)
  falsy_rows:close()
  local band = df:filter_between("score", 7, 10)
  eq(band:shape(), 3)
  eq(band:to_table()[1].score, 10)
  band:close()
  df:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1\n\n3\n")
  file:close()
  local nullable = polars.read_csv(path)
  local present = nullable:filter_not_null("v")
  eq(present:shape(), 2)
  present:close()
  local missing = nullable:filter_null("v")
  eq(missing:shape(), 1)
  missing:close()
  nullable:close()
end)

test("conditional filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:filter_true("score") end)
  eq(ok, false, "filter_true accepted a non-bool column")
  truthy(tostring(err):find("bool dtype", 1, true),
    "filter_true dtype error: " .. tostring(err))
  ok, err = pcall(function() df:filter_false("name") end)
  eq(ok, false, "filter_false accepted a string column")
  truthy(tostring(err):find("bool dtype", 1, true),
    "filter_false dtype error: " .. tostring(err))
  ok, err = pcall(function() df:filter_between("name", 1, 2) end)
  eq(ok, false, "filter_between accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "filter_between dtype error: " .. tostring(err))
  ok, err = pcall(function() df:filter_between("score", 2, 1) end)
  eq(ok, false, "filter_between accepted inverted bounds")
  truthy(tostring(err):find("not be greater", 1, true),
    "filter_between bounds error: " .. tostring(err))
  for _, method in ipairs({ "filter_null", "filter_not_null" }) do
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:filter_true("active") end)
  eq(ok, false, "closed filter_true accepted")
  truthy(tostring(err):find("closed", 1, true), "closed filter_true error")
end)

test("scalar filters select equal, ordered, and string values", function()
  local df = polars.read_csv(fixture)
  local equal = df:filter_eq("score", 10)
  eq(equal:shape(), 1)
  equal:close()
  local different = df:filter_ne("score", 10)
  eq(different:shape(), 4)
  different:close()
  local less = df:filter_less("score", 10)
  eq(less:shape(), 3)
  less:close()
  local less_equal = df:filter_less_equal("score", 9)
  eq(less_equal:shape(), 3)
  less_equal:close()
  local greater = df:filter_greater("score", 7)
  eq(greater:shape(), 3)
  greater:close()
  local red = df:filter_eq("team", "red")
  eq(red:shape(), 3)
  eq(red:to_table()[1].team, "red")
  red:close()
  df:close()
end)

test("scalar filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_eq", "filter_ne", "filter_less",
      "filter_less_equal", "filter_greater" }) do
    local ok, err = pcall(function() df[method](df, 42, 1) end)
    eq(ok, false, method .. " accepted a non-string column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " column error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing", 1) end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", {}) end)
    eq(ok, false, method .. " accepted a non-scalar value")
    truthy(tostring(err):find("finite number, string, or boolean", 1, true),
      method .. " value error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:filter_eq("team", "x\0y") end)
  eq(ok, false, "filter_eq accepted a NUL value")
  truthy(tostring(err):find("must not contain NUL", 1, true),
    "filter_eq NUL error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:filter_greater("score", 1) end)
  eq(ok, false, "closed filter_greater accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_greater error")
end)

test("string and greater-equal filters select matching rows", function()
  local df = polars.read_csv(fixture)
  local ge = df:filter_greater_equal("score", 9)
  eq(ge:shape(), 3)
  eq(ge:to_table()[1].score, 10)
  ge:close()
  local contains = df:filter_contains("name", "n")
  eq(contains:shape(), 1)
  eq(contains:to_table()[1].name, "ana")
  contains:close()
  local starts = df:filter_starts_with("name", "a")
  eq(starts:shape(), 1)
  eq(starts:to_table()[1].name, "ana")
  starts:close()
  local ends = df:filter_ends_with("name", "o")
  eq(ends:shape(), 1)
  eq(ends:to_table()[1].name, "caio")
  ends:close()
  local like = df:filter_like("name", "a%")
  eq(like:shape(), 1)
  eq(like:to_table()[1].name, "ana")
  like:close()
  df:close()
end)

test("string filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local numeric_cases = {
    { "filter_contains", { "score", "1" }, "str dtype" },
    { "filter_starts_with", { "score", "1" }, "str dtype" },
    { "filter_ends_with", { "score", "1" }, "str dtype" },
    { "filter_like", { "score", "1%" }, "str dtype" },
  }
  for _, case in ipairs(numeric_cases) do
    local ok, err = pcall(function() df[case[1]](df, unpack(case[2])) end)
    eq(ok, false, case[1] .. " accepted a numeric column")
    truthy(tostring(err):find(case[3], 1, true),
      "expected '" .. case[3] .. "' in: " .. tostring(err))
  end
  for _, method in ipairs({ "filter_contains", "filter_starts_with",
      "filter_ends_with" }) do
    local ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " literal error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", 42) end)
    eq(ok, false, method .. " accepted a non-string literal")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " type error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:filter_like("name", 42) end)
  eq(ok, false, "filter_like accepted a non-string pattern")
  truthy(tostring(err):find("must be a string", 1, true),
    "filter_like pattern error: " .. tostring(err))
  ok, err = pcall(function() df:filter_contains("name", "a\0b") end)
  eq(ok, false, "filter_contains accepted a NUL literal")
  truthy(tostring(err):find("must not contain NUL", 1, true),
    "filter_contains NUL error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:filter_like("name", "a%") end)
  eq(ok, false, "closed filter_like accepted")
  truthy(tostring(err):find("closed", 1, true), "closed filter_like error")
end)

test("negative string filters and blank filters select rows", function()
  local df = polars.read_csv(fixture)
  local not_contains = df:filter_not_contains("name", "n")
  eq(not_contains:shape(), 4)
  not_contains:close()
  local not_starts = df:filter_not_starts_with("name", "a")
  eq(not_starts:shape(), 4)
  not_starts:close()
  local not_ends = df:filter_not_ends_with("name", "o")
  eq(not_ends:shape(), 4)
  not_ends:close()
  local not_like = df:filter_not_like("name", "a%")
  eq(not_like:shape(), 4)
  not_like:close()
  df:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nx\n  \n\n")
  file:close()
  local blanks = polars.read_csv(path)
  local blank = blanks:filter_blank("s")
  eq(blank:shape(), 1)
  blank:close()
  blanks:close()
end)

test("negative string filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_contains", "filter_not_starts_with",
      "filter_not_ends_with" }) do
    local ok, err = pcall(function() df[method](df, "score", "1") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " literal error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:filter_not_like("name", 42) end)
  eq(ok, false, "filter_not_like accepted a non-string pattern")
  truthy(tostring(err):find("must be a string", 1, true),
    "filter_not_like pattern error: " .. tostring(err))
  ok, err = pcall(function() df:filter_blank("score") end)
  eq(ok, false, "filter_blank accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "filter_blank dtype error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:filter_blank("name") end)
  eq(ok, false, "closed filter_blank accepted")
  truthy(tostring(err):find("closed", 1, true), "closed filter_blank error")
end)

test("regex, non-blank, and column filters select rows", function()
  local df = polars.read_csv(fixture)
  local regex = df:filter_regex("name", "^a")
  eq(regex:shape(), 1)
  eq(regex:to_table()[1].name, "ana")
  regex:close()
  local not_regex = df:filter_not_regex("name", "^a")
  eq(not_regex:shape(), 4)
  not_regex:close()
  local not_blank = df:filter_not_blank("name")
  eq(not_blank:shape(), 5)
  not_blank:close()
  local equal = df:filter_eq_column("score", "score")
  eq(equal:shape(), 5)
  equal:close()
  local different = df:filter_ne_column("score", "score")
  eq(different:shape(), 0)
  different:close()
  df:close()
end)

test("regex and column filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_regex", "filter_not_regex" }) do
    local ok, err = pcall(function() df[method](df, "score", "^1") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty pattern")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " pattern error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:filter_regex("name", "[") end)
  eq(ok, false, "filter_regex accepted an invalid pattern")
  truthy(tostring(err):find("regex", 1, true),
    "filter_regex invalid pattern error: " .. tostring(err))
  ok, err = pcall(function() df:filter_eq_column(42, "score") end)
  eq(ok, false, "filter_eq_column accepted a non-string left column")
  truthy(tostring(err):find("non-empty string", 1, true),
    "filter_eq_column type error: " .. tostring(err))
  ok, err = pcall(function() df:filter_ne_column("score", "missing") end)
  eq(ok, false, "filter_ne_column accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "filter_ne_column unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:filter_not_blank("name") end)
  eq(ok, false, "closed filter_not_blank accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_not_blank error")
end)

test("ordered and range column filters select rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,2,3\n2,2,2\n3,2,1\n")
  file:close()
  local df = polars.read_csv(path)
  local less = df:filter_less_column("a", "b")
  eq(less:shape(), 1)
  eq(less:to_table()[1].a, 1)
  less:close()
  local less_equal = df:filter_less_equal_column("a", "b")
  eq(less_equal:shape(), 2)
  less_equal:close()
  local greater = df:filter_greater_column("a", "b")
  eq(greater:shape(), 1)
  greater:close()
  local greater_equal = df:filter_greater_equal_column("a", "b")
  eq(greater_equal:shape(), 2)
  greater_equal:close()
  local between = df:filter_between_columns("b", "c", "a")
  eq(between:shape(), 2)
  between:close()
  df:close()
end)

test("ordered and range column filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_less_column", "filter_less_equal_column",
      "filter_greater_column", "filter_greater_equal_column" }) do
    local ok, err = pcall(function() df[method](df, 42, "score") end)
    eq(ok, false, method .. " accepted a non-string left column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " left error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "missing") end)
    eq(ok, false, method .. " accepted an unknown right column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " right error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:filter_between_columns("score", "name",
    "score") end)
  eq(ok, false, "filter_between_columns accepted a string bound")
  truthy(tostring(err):find("must be numeric", 1, true),
    "filter_between_columns dtype error: " .. tostring(err))
  ok, err = pcall(function() df:filter_between_columns("score", "missing",
    "score") end)
  eq(ok, false, "filter_between_columns accepted an unknown bound")
  truthy(tostring(err):find("is not a column", 1, true),
    "filter_between_columns unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:filter_less_column("score", "score") end)
  eq(ok, false, "closed filter_less_column accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_less_column error")
end)

test("row position helpers fetch, drop, and duplicate rows", function()
  local df = polars.read_csv(fixture)
  local row = df:row(2)
  eq(row:shape(), 1)
  eq(row:to_table()[1].name, "bia")
  row:close()
  row = df:row(-1)
  eq(row:to_table()[1].name, "eva")
  row:close()
  local dropped = df:drop_row(2)
  eq(dropped:shape(), 4)
  eq(dropped:to_table()[2].name, "caio")
  dropped:close()
  dropped = df:drop_row(-1)
  eq(dropped:shape(), 4)
  eq(dropped:to_table()[4].name, "duda")
  dropped:close()
  local duplicated = df:duplicate_row(1)
  eq(duplicated:shape(), 6)
  eq(duplicated:to_table()[1].name, "ana")
  eq(duplicated:to_table()[2].name, "ana")
  duplicated:close()
  local headless = df:drop_first(2)
  eq(headless:shape(), 3)
  eq(headless:to_table()[1].name, "caio")
  headless:close()
  local tailless = df:drop_last(2)
  eq(tailless:shape(), 3)
  eq(tailless:to_table()[3].name, "caio")
  tailless:close()
  local all = df:drop_first(5)
  eq(all:shape(), 0)
  all:close()
  all = df:drop_last(5)
  eq(all:shape(), 0)
  all:close()
  df:close()
end)

test("row position helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "row", "drop_row", "duplicate_row" }) do
    local ok, err = pcall(function() df[method](df, 0) end)
    eq(ok, false, method .. " accepted zero")
    truthy(tostring(err):find("non-zero integer", 1, true),
      method .. " zero error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, 1.5) end)
    eq(ok, false, method .. " accepted a fractional index")
    truthy(tostring(err):find("non-zero integer", 1, true),
      method .. " fractional error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, 6) end)
    eq(ok, false, method .. " accepted an out-of-range index")
    truthy(tostring(err):find("out of range", 1, true),
      method .. " range error: " .. tostring(err))
  end
  for _, method in ipairs({ "drop_first", "drop_last" }) do
    local ok, err = pcall(function() df[method](df, -1) end)
    eq(ok, false, method .. " accepted a negative count")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " count error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, 1.5) end)
    eq(ok, false, method .. " accepted a fractional count")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " fractional count error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:row(1) end)
  eq(ok, false, "closed row accepted")
  truthy(tostring(err):find("closed", 1, true), "closed row error")
end)

test("horizontal helpers aggregate numeric and mixed columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\n1,10\n2,20\n3,\n")
  file:close()
  local df = polars.read_csv(path)
  local sum = df:sum_columns({ "a", "b" })
  eq(sum:to_table()[1].sum_columns, 11)
  eq(sum:to_table()[2].sum_columns, 22)
  eq(sum:to_table()[3].sum_columns, polars.null)
  sum:close()
  local mean = df:mean_columns({ "a", "b" })
  eq(mean:to_table()[1].mean_columns, 5.5)
  eq(mean:to_table()[2].mean_columns, 11)
  mean:close()
  local minimum = df:min_columns({ "a", "b" }, "low")
  eq(minimum:to_table()[1].low, 1)
  eq(minimum:to_table()[3].low, 3)
  minimum:close()
  local maximum = df:max_columns({ "a", "b" })
  eq(maximum:to_table()[1].max_columns, 10)
  eq(maximum:to_table()[3].max_columns, 3)
  maximum:close()
  local count = df:count_columns({ "a", "b" })
  eq(count:to_table()[1].count_columns, 2)
  eq(count:to_table()[3].count_columns, 1)
  count:close()
  local mixed = df:count_columns({ "a", "b" }, "present")
  eq(mixed:to_table()[1].present, 2)
  mixed:close()
  df:close()
end)

test("horizontal helpers reject invalid columns", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "sum_columns", "mean_columns", "min_columns",
      "max_columns", "count_columns" }) do
    local ok, err = pcall(function() df[method](df, {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("must not be empty", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, { "score", "missing" }) end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, { "score", "score" }) end)
    eq(ok, false, method .. " accepted a duplicate column")
    truthy(tostring(err):find("duplicate", 1, true),
      method .. " duplicate error: " .. tostring(err))
  end
  for _, method in ipairs({ "sum_columns", "mean_columns", "min_columns",
      "max_columns" }) do
    local ok, err = pcall(function() df[method](df, { "score", "name" }) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:count_columns({ "name", "team" }, "score")
  end)
  eq(ok, false, "count_columns accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "count_columns collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:sum_columns({ "score" }) end)
  eq(ok, false, "closed sum_columns accepted")
  truthy(tostring(err):find("closed", 1, true), "closed sum_columns error")
end)

test("horizontal product, boolean, and first-non-null helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,x,y\n2,3,true,false\n4,5,true,true\n6,,false,\n")
  file:close()
  local df = polars.read_csv(path)
  local product = df:product_columns({ "a", "b" })
  eq(product:to_table()[1].product_columns, 6)
  eq(product:to_table()[2].product_columns, 20)
  eq(product:to_table()[3].product_columns, polars.null)
  product:close()
  local any = df:any_columns({ "x", "y" })
  eq(any:to_table()[1].any_columns, true)
  eq(any:to_table()[2].any_columns, true)
  eq(any:to_table()[3].any_columns, polars.null)
  any:close()
  local all = df:all_columns({ "x", "y" })
  eq(all:to_table()[1].all_columns, false)
  eq(all:to_table()[2].all_columns, true)
  eq(all:to_table()[3].all_columns, false)
  all:close()
  local count = df:count_true_columns({ "x", "y" })
  eq(count:to_table()[1].count_true_columns, 1)
  eq(count:to_table()[2].count_true_columns, 2)
  eq(count:to_table()[3].count_true_columns, 0)
  count:close()
  local first = df:first_non_null_columns({ "b", "a" })
  eq(first:to_table()[1].first_non_null_columns, 3)
  eq(first:to_table()[2].first_non_null_columns, 5)
  eq(first:to_table()[3].first_non_null_columns, 6)
  first:close()
  df:close()
end)

test("horizontal product and boolean helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function()
    df:product_columns({ "score", "name" })
  end)
  eq(ok, false, "product_columns accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "product_columns dtype error: " .. tostring(err))
  for _, method in ipairs({ "any_columns", "all_columns",
      "count_true_columns" }) do
    ok, err = pcall(function() df[method](df, { "score", "active" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("bool dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "product_columns", "any_columns", "all_columns",
      "count_true_columns", "first_non_null_columns" }) do
    ok, err = pcall(function() df[method](df, {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("must not be empty", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, { "score", "missing" }) end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  ok, err = pcall(function()
    df:first_non_null_columns({ "name", "team" }, "name")
  end)
  eq(ok, false, "first_non_null_columns accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "first_non_null_columns collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:product_columns({ "score" }) end)
  eq(ok, false, "closed product_columns accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed product_columns error")
end)

test("group convenience helpers aggregate by key", function()
  local df = polars.read_csv(fixture)
  local count = df:group_count("team"):sort("team")
  local count_rows = count:to_table()
  eq(count_rows[1].team, "blue")
  eq(count_rows[1].count, 2)
  eq(count_rows[2].team, "red")
  eq(count_rows[2].count, 3)
  count:close()
  local sum = df:group_sum("team", "score"):sort("team")
  eq(sum:to_table()[1].sum, 17)
  eq(sum:to_table()[2].sum, 26)
  sum:close()
  local mean = df:group_mean("team", "score"):sort("team")
  eq(mean:to_table()[1].mean, 8.5)
  mean:close()
  local minimum = df:group_min("team", "score"):sort("team")
  eq(minimum:to_table()[1].min, 5)
  eq(minimum:to_table()[2].min, 7)
  minimum:close()
  local maximum = df:group_max("team", "score"):sort("team")
  eq(maximum:to_table()[1].max, 12)
  eq(maximum:to_table()[2].max, 10)
  maximum:close()
  local named = df:group_count({ "team" }, "teams")
  eq(named:schema().teams ~= nil, true)
  named:close()
  df:close()
end)

test("group convenience helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:group_count({}) end)
  eq(ok, false, "group_count accepted empty keys")
  truthy(tostring(err):find("must not be empty", 1, true),
    "group_count empty error: " .. tostring(err))
  ok, err = pcall(function() df:group_count({ "team", "team" }) end)
  eq(ok, false, "group_count accepted duplicate keys")
  truthy(tostring(err):find("must not repeat", 1, true),
    "group_count duplicate error: " .. tostring(err))
  ok, err = pcall(function() df:group_count({ "missing" }) end)
  eq(ok, false, "group_count accepted an unknown key")
  truthy(tostring(err):find("is not a column", 1, true),
    "group_count unknown key error: " .. tostring(err))
  ok, err = pcall(function() df:group_count({ 42 }) end)
  eq(ok, false, "group_count accepted a non-string key")
  truthy(tostring(err):find("non-empty strings", 1, true),
    "group_count key type error: " .. tostring(err))
  ok, err = pcall(function() df:group_sum("team", "name") end)
  eq(ok, false, "group_sum accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "group_sum dtype error: " .. tostring(err))
  ok, err = pcall(function() df:group_sum("team", "missing") end)
  eq(ok, false, "group_sum accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "group_sum unknown error: " .. tostring(err))
  ok, err = pcall(function() df:group_count("team", "team") end)
  eq(ok, false, "group_count accepted a colliding name")
  truthy(tostring(err):find("collides with a group key", 1, true),
    "group_count collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:group_count("team") end)
  eq(ok, false, "closed group_count accepted")
  truthy(tostring(err):find("closed", 1, true), "closed group_count error")
end)

test("grouped median, spread, distinct, and first helpers", function()
  local df = polars.read_csv(fixture)
  local median = df:group_median("team", "score"):sort("team")
  eq(median:to_table()[1].median, 8.5)
  eq(median:to_table()[2].median, 9)
  median:close()
  local std = df:group_std("team", "score"):sort("team")
  truthy(math.abs(std:to_table()[1].std - 4.9497474683058) < 1e-12,
    "unexpected grouped std")
  truthy(math.abs(std:to_table()[2].std - 1.5275252316519) < 1e-12,
    "unexpected grouped std")
  std:close()
  local variance = df:group_var("team", "score"):sort("team")
  eq(variance:to_table()[1].var, 24.5)
  truthy(math.abs(variance:to_table()[2].var - 2.3333333333333) < 1e-12,
    "unexpected grouped variance")
  variance:close()
  local distinct = df:group_n_unique("team", "score"):sort("team")
  eq(distinct:to_table()[1].n_unique, 2)
  eq(distinct:to_table()[2].n_unique, 3)
  distinct:close()
  local first = df:group_first("team", "score"):sort("team")
  truthy(first:to_table()[1].first == 5 or first:to_table()[1].first == 12,
    "unexpected grouped first blue value")
  local red_first = first:to_table()[2].first
  truthy(red_first == 7 or red_first == 9 or red_first == 10,
    "unexpected grouped first red value")
  first:close()
  df:close()
end)

test("grouped median, spread, distinct, and first reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_median", "group_std", "group_var" }) do
    local ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "group_median", "group_std", "group_var",
      "group_n_unique", "group_first" }) do
    local ok, err = pcall(function() df[method](df, "team", "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, {}, "score") end)
    eq(ok, false, method .. " accepted empty keys")
    truthy(tostring(err):find("must not be empty", 1, true),
      method .. " empty key error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:group_n_unique("team", "score", "team") end)
  eq(ok, false, "group_n_unique accepted a colliding name")
  truthy(tostring(err):find("collides with a group key", 1, true),
    "group_n_unique collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:group_median("team", "score") end)
  eq(ok, false, "closed group_median accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_median error")
end)

test("grouped last and Boolean helpers aggregate groups", function()
  local df = polars.read_csv(fixture)
  local last = df:group_last("team", "active"):sort("team")
  eq(last:to_table()[1].last, true)
  eq(last:to_table()[2].last, false)
  last:close()
  local any = df:group_any("team", "active"):sort("team")
  eq(any:to_table()[1].any, true)
  eq(any:to_table()[2].any, true)
  any:close()
  local all = df:group_all("team", "active"):sort("team")
  eq(all:to_table()[1].all, false)
  eq(all:to_table()[2].all, false)
  all:close()
  local count_true = df:group_count_true("team", "active"):sort("team")
  eq(count_true:to_table()[1].count_true, 1)
  eq(count_true:to_table()[2].count_true, 2)
  count_true:close()
  local count_false = df:group_count_false("team", "active"):sort("team")
  eq(count_false:to_table()[1].count_false, 1)
  eq(count_false:to_table()[2].count_false, 1)
  count_false:close()
  local last_name = df:group_last("team", "name"):sort("team")
  eq(last_name:to_table()[1].last, "duda")
  eq(last_name:to_table()[2].last, "eva")
  last_name:close()
  df:close()
end)

test("grouped last and Boolean helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_any", "group_all", "group_count_true",
      "group_count_false" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("bool dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:group_last("team", "missing") end)
  eq(ok, false, "group_last accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "group_last unknown error: " .. tostring(err))
  ok, err = pcall(function() df:group_any("team", "active", "team") end)
  eq(ok, false, "group_any accepted a colliding name")
  truthy(tostring(err):find("collides with a group key", 1, true),
    "group_any collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:group_all("team", "active") end)
  eq(ok, false, "closed group_all accepted")
  truthy(tostring(err):find("closed", 1, true), "closed group_all error")
end)

test("summary statistics return ranges and five-number summaries", function()
  local df = polars.read_csv(fixture)
  local bounds = df:min_max("score")
  eq(bounds.min, 5)
  eq(bounds.max, 12)
  eq(df:range("score"), 7)
  eq(df:midrange("score"), 8.5)
  eq(df:iqr("score"), 3)
  local summary = df:five_number_summary("score")
  eq(summary.min, 5)
  eq(summary.q1, 7)
  eq(summary.median, 9)
  eq(summary.q3, 10)
  eq(summary.max, 12)
  local empty = df:head(0)
  local empty_bounds = empty:min_max("score")
  eq(empty_bounds.min, polars.null)
  eq(empty_bounds.max, polars.null)
  eq(empty:range("score"), polars.null)
  eq(empty:midrange("score"), polars.null)
  eq(empty:iqr("score"), polars.null)
  empty:close()
  df:close()
end)

test("summary statistics reject invalid columns", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "min_max", "range", "midrange", "iqr",
      "five_number_summary" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty name")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:range("score") end)
  eq(ok, false, "closed range accepted")
  truthy(tostring(err):find("closed", 1, true), "closed range error")
end)

test("grouped quantile and spread helpers aggregate groups", function()
  local df = polars.read_csv(fixture)
  local median = df:group_quantile("team", "score", 0.5):sort("team")
  eq(median:to_table()[1].quantile, 8.5)
  eq(median:to_table()[2].quantile, 9)
  median:close()
  local q1 = df:group_q1("team", "score"):sort("team")
  eq(q1:to_table()[1].q1, 6.75)
  eq(q1:to_table()[2].q1, 8)
  q1:close()
  local q3 = df:group_q3("team", "score"):sort("team")
  eq(q3:to_table()[1].q3, 10.25)
  eq(q3:to_table()[2].q3, 9.5)
  q3:close()
  local iqr = df:group_iqr("team", "score"):sort("team")
  eq(iqr:to_table()[1].iqr, 3.5)
  eq(iqr:to_table()[2].iqr, 1.5)
  iqr:close()
  local spread = df:group_range("team", "score"):sort("team")
  eq(spread:to_table()[1].range, 7)
  eq(spread:to_table()[2].range, 3)
  spread:close()
  local named = df:group_q1("team", "score", "lower")
  eq(named:schema().lower ~= nil, true)
  named:close()
  df:close()
end)

test("grouped quantile and spread helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_q1", "group_q3", "group_iqr",
      "group_range" }) do
    local ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  for _, probability in ipairs({ -0.1, 1.1, 0 / 0, math.huge }) do
    local ok, err = pcall(function()
      df:group_quantile("team", "score", probability)
    end)
    eq(ok, false, "group_quantile accepted an invalid probability")
    truthy(tostring(err):find("between 0 and 1", 1, true),
      "group_quantile probability error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_q1("team", "score", "team")
  end)
  eq(ok, false, "group_q1 accepted a colliding name")
  truthy(tostring(err):find("collides with a group key", 1, true),
    "group_q1 collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:group_iqr("team", "score") end)
  eq(ok, false, "closed group_iqr accepted")
  truthy(tostring(err):find("closed", 1, true), "closed group_iqr error")
end)

test("grouped text helpers aggregate names and blanks", function()
  local df = polars.read_csv(fixture)
  local minimum = df:group_min_text("team", "name"):sort("team")
  eq(minimum:to_table()[1].min_text, "caio")
  eq(minimum:to_table()[2].min_text, "ana")
  minimum:close()
  local maximum = df:group_max_text("team", "name"):sort("team")
  eq(maximum:to_table()[1].max_text, "duda")
  eq(maximum:to_table()[2].max_text, "eva")
  maximum:close()
  local concat = df:group_concat("team", "name", "-"):sort("team")
  truthy(concat:to_table()[1].concat:find("caio", 1, true) ~= nil,
    "missing blue concat value")
  truthy(concat:to_table()[1].concat:find("duda", 1, true) ~= nil,
    "missing blue concat value")
  truthy(concat:to_table()[2].concat:find("ana", 1, true) ~= nil,
    "missing red concat value")
  concat:close()
  local distinct = df:group_concat_distinct("team", "name", ","):sort("team")
  truthy(distinct:to_table()[1].concat_distinct:find("caio", 1, true) ~= nil,
    "missing distinct concat value")
  distinct:close()
  df:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\nx,\nx, \nx,a\n")
  file:close()
  local blanks = polars.read_csv(path)
  local blank = blanks:group_count_blank("g", "s")
  eq(blank:to_table()[1].count_blank, 1)
  blank:close()
  blanks:close()
end)

test("grouped text helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_min_text", "group_max_text",
      "group_concat", "group_concat_distinct", "group_count_blank" }) do
    local ok, err = pcall(function()
      if method == "group_concat" or method == "group_concat_distinct" then
        df[method](df, "team", "name", ",")
      else
        df[method](df, "team", "name")
      end
    end)
    eq(ok, true, method .. " rejected a valid text column")
  end
  for _, method in ipairs({ "group_min_text", "group_max_text",
      "group_count_blank" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  for _, method in ipairs({ "group_concat", "group_concat_distinct" }) do
    local ok, err = pcall(function() df[method](df, "team", "name", 42) end)
    eq(ok, false, method .. " accepted a non-string separator")
    truthy(tostring(err):find("separator must be a string", 1, true),
      method .. " separator error: " .. tostring(err))
    ok, err = pcall(function()
      df[method](df, "team", "name", ",", "team")
    end)
    eq(ok, false, method .. " accepted a colliding name")
    truthy(tostring(err):find("collides with a group key", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:group_min_text("team", "score") end)
  eq(ok, false, "group_min_text accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "group_min_text dtype error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:group_concat("team", "name", ",") end)
  eq(ok, false, "closed group_concat accepted")
  truthy(tostring(err):find("closed", 1, true), "closed group_concat error")
end)

test("numeric predicate markers classify signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n2\n")
  file:close()
  local df = polars.read_csv(path)
  local positive = df:is_positive("v")
  eq(positive:to_table()[1].is_positive, false)
  eq(positive:to_table()[3].is_positive, true)
  positive:close()
  local negative = df:is_negative("v")
  eq(negative:to_table()[1].is_negative, true)
  eq(negative:to_table()[2].is_negative, false)
  negative:close()
  local zero = df:is_zero("v")
  eq(zero:to_table()[1].is_zero, false)
  eq(zero:to_table()[2].is_zero, true)
  zero:close()
  local even = df:is_even("v")
  eq(even:to_table()[1].is_even, true)
  eq(even:to_table()[3].is_even, true)
  even:close()
  local odd = df:is_odd("v")
  eq(odd:to_table()[1].is_odd, false)
  eq(odd:to_table()[3].is_odd, false)
  odd:close()
  local named = df:is_positive("v", "sign")
  eq(named:schema().sign, "bool")
  named:close()
  df:close()
end)

test("numeric predicate markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_positive", "is_negative", "is_zero",
      "is_even", "is_odd" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "is_even", "is_odd" }) do
    local ok, err = pcall(function() float[method](float, "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:is_zero("score") end)
  eq(ok, false, "closed is_zero accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_zero error")
end)

test("string regex and emptiness markers classify text", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n\"\"\n \nabc\na1\n")
  file:close()
  local df = polars.read_csv(path)
  local regex = df:regex_match("s", "^a")
  eq(regex:to_table()[1].regex_match, false)
  eq(regex:to_table()[3].regex_match, true)
  eq(regex:to_table()[4].regex_match, true)
  regex:close()
  local not_regex = df:not_regex_match("s", "^a")
  eq(not_regex:to_table()[1].not_regex_match, true)
  eq(not_regex:to_table()[3].not_regex_match, false)
  not_regex:close()
  local not_blank = df:is_not_blank("s")
  eq(not_blank:to_table()[1].is_not_blank, false)
  eq(not_blank:to_table()[2].is_not_blank, false)
  eq(not_blank:to_table()[3].is_not_blank, true)
  not_blank:close()
  local empty = df:is_empty_string("s")
  eq(empty:to_table()[1].is_empty_string, true)
  eq(empty:to_table()[2].is_empty_string, false)
  empty:close()
  local whitespace = df:is_whitespace("s")
  eq(whitespace:to_table()[1].is_whitespace, false)
  eq(whitespace:to_table()[2].is_whitespace, true)
  whitespace:close()
  df:close()
end)

test("string regex and emptiness markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "regex_match", "not_regex_match" }) do
    local ok, err = pcall(function() df[method](df, "score", "^1") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty pattern")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " pattern error: " .. tostring(err))
  end
  for _, method in ipairs({ "is_not_blank", "is_empty_string",
      "is_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:regex_match("name", "[") end)
  eq(ok, false, "regex_match accepted an invalid pattern")
  truthy(tostring(err):find("regex", 1, true),
    "regex_match invalid pattern error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:is_not_blank("name") end)
  eq(ok, false, "closed is_not_blank accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed is_not_blank error")
end)

test("string strip, count, and character-class helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\npre-ab-pre\nabc123\n123\nabc\n")
  file:close()
  local df = polars.read_csv(path)
  local prefix = df:strip_prefix("s", "pre-")
  eq(prefix:to_table()[1].strip_prefix, "ab-pre")
  eq(prefix:to_table()[2].strip_prefix, "abc123")
  prefix:close()
  local suffix = df:strip_suffix("s", "-pre")
  eq(suffix:to_table()[1].strip_suffix, "pre-ab")
  eq(suffix:to_table()[2].strip_suffix, "abc123")
  suffix:close()
  local count = df:count_substring("s", "pre")
  eq(count:to_table()[1].count_substring, 2)
  eq(count:to_table()[2].count_substring, 0)
  count:close()
  local alpha = df:is_alpha("s")
  eq(alpha:to_table()[2].is_alpha, false)
  eq(alpha:to_table()[4].is_alpha, true)
  alpha:close()
  local digit = df:is_digit("s")
  eq(digit:to_table()[2].is_digit, false)
  eq(digit:to_table()[3].is_digit, true)
  digit:close()
  df:close()
end)

test("string strip, count, and character-class helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "strip_prefix", "strip_suffix" }) do
    local ok, err = pcall(function() df[method](df, "score", "x") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty affix")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " affix error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:count_substring("name", "") end)
  eq(ok, false, "count_substring accepted an empty needle")
  truthy(tostring(err):find("non-empty string", 1, true),
    "count_substring needle error: " .. tostring(err))
  for _, method in ipairs({ "is_alpha", "is_digit" }) do
    ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:strip_prefix("name", "a") end)
  eq(ok, false, "closed strip_prefix accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed strip_prefix error")
end)

test("angle and reciprocal trigonometric helpers", function()
  local df = polars.read_csv(fixture)
  local degrees = df:degrees("score")
  truthy(math.abs(degrees:to_table()[1].degrees - 572.95779513082) < 1e-9,
    "unexpected degrees")
  degrees:close()
  local radians = df:radians("score")
  truthy(math.abs(radians:to_table()[1].radians - 0.17453292519943) < 1e-12,
    "unexpected radians")
  radians:close()
  local cotangent = df:cot("score")
  truthy(math.abs(cotangent:to_table()[1].cot - 1.5423510453569) < 1e-12,
    "unexpected cotangent")
  cotangent:close()
  local secant = df:sec("score")
  truthy(math.abs(secant:to_table()[1].sec + 1.1917935066879) < 1e-12,
    "unexpected secant")
  secant:close()
  local atan2 = df:atan2("score", "score")
  truthy(math.abs(atan2:to_table()[1].atan2 - math.pi / 4) < 1e-12,
    "unexpected atan2")
  atan2:close()
  df:close()
end)

test("angle and reciprocal trigonometric helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "degrees", "radians", "cot", "sec" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:atan2("score", "name") end)
  eq(ok, false, "atan2 accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "atan2 dtype error: " .. tostring(err))
  ok, err = pcall(function() df:atan2("missing", "score") end)
  eq(ok, false, "atan2 accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "atan2 unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:degrees("score") end)
  eq(ok, false, "closed degrees accepted")
  truthy(tostring(err):find("closed", 1, true), "closed degrees error")
end)

test("column cleaning helpers drop constant, null, duplicate, and prefixed", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("const,blank,var,dup,pre_x\n1,,5,5,9\n1,,6,6,9\n")
  file:close()
  local df = polars.read_csv(path)
  local constant = df:drop_constant_columns()
  eq(table.concat(constant:columns(), ","), "var,dup")
  constant:close()
  local all_null = df:drop_all_null_columns()
  eq(table.concat(all_null:columns(), ","), "const,var,dup,pre_x")
  all_null:close()
  local with_nulls = df:drop_columns_with_nulls()
  eq(table.concat(with_nulls:columns(), ","), "const,var,dup,pre_x")
  with_nulls:close()
  local duplicates = df:drop_duplicate_columns()
  eq(table.concat(duplicates:columns(), ","), "const,blank,var,pre_x")
  duplicates:close()
  local prefixed = df:drop_columns_by_prefix("pre_")
  eq(table.concat(prefixed:columns(), ","), "const,blank,var,dup")
  prefixed:close()
  df:close()
end)

test("column cleaning helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local single = df:head(1)
  local ok, err = pcall(function() single:drop_constant_columns() end)
  eq(ok, false, "drop_constant_columns dropped every column")
  truthy(tostring(err):find("drop every column", 1, true),
    "drop_constant_columns error: " .. tostring(err))
  single:close()
  local ok_prefix, err_prefix = pcall(function()
    df:drop_columns_by_prefix("")
  end)
  eq(ok_prefix, false, "drop_columns_by_prefix accepted an empty prefix")
  truthy(tostring(err_prefix):find("non-empty string", 1, true),
    "drop_columns_by_prefix error: " .. tostring(err_prefix))
  ok_prefix, err_prefix = pcall(function()
    df:drop_columns_by_prefix(42)
  end)
  eq(ok_prefix, false, "drop_columns_by_prefix accepted a non-string prefix")
  truthy(tostring(err_prefix):find("non-empty string", 1, true),
    "drop_columns_by_prefix type error: " .. tostring(err_prefix))
  df:close()
  local ok_closed, err_closed = pcall(function() df:drop_duplicate_columns() end)
  eq(ok_closed, false, "closed drop_duplicate_columns accepted")
  truthy(tostring(err_closed):find("closed", 1, true),
    "closed drop_duplicate_columns error")
end)

test("column selectors match prefixes, suffixes, and patterns", function()
  local df = polars.read_csv(fixture)
  local prefix = df:select_columns_by_prefix("na")
  eq(table.concat(prefix:columns(), ","), "name")
  prefix:close()
  local suffix = df:select_columns_by_suffix("e")
  eq(table.concat(suffix:columns(), ","), "name,score,active")
  suffix:close()
  local pattern = df:select_columns_by_pattern("^s")
  eq(table.concat(pattern:columns(), ","), "score")
  pattern:close()
  local dropped_suffix = df:drop_columns_by_suffix("e")
  eq(table.concat(dropped_suffix:columns(), ","), "team")
  dropped_suffix:close()
  local dropped_pattern = df:drop_columns_by_pattern("^s")
  eq(table.concat(dropped_pattern:columns(), ","), "name,team,active")
  dropped_pattern:close()
  df:close()
end)

test("column selectors reject invalid arguments and empty matches", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "select_columns_by_prefix",
      "select_columns_by_suffix" }) do
    local ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty affix")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " affix error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "zzz") end)
    eq(ok, false, method .. " accepted an unmatched affix")
    truthy(tostring(err):find("matched no columns", 1, true),
      method .. " match error: " .. tostring(err))
  end
  for _, method in ipairs({ "select_columns_by_pattern",
      "drop_columns_by_pattern" }) do
    local ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty pattern")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty pattern error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "[") end)
    eq(ok, false, method .. " accepted an invalid pattern")
    truthy(tostring(err):find("pattern is invalid", 1, true),
      method .. " invalid pattern error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:select_columns_by_pattern("zzz") end)
  eq(ok, false, "select_columns_by_pattern accepted an unmatched pattern")
  truthy(tostring(err):find("matched no columns", 1, true),
    "select_columns_by_pattern match error: " .. tostring(err))
  ok, err = pcall(function() df:drop_columns_by_pattern(".*") end)
  eq(ok, false, "drop_columns_by_pattern dropped every column")
  truthy(tostring(err):find("drop every column", 1, true),
    "drop_columns_by_pattern all error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:select_columns_by_prefix("na") end)
  eq(ok, false, "closed select_columns_by_prefix accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed select_columns_by_prefix error")
end)

test("column renaming helpers change case, affixes, and whitespace", function()
  local df = polars.read_csv(fixture)
  local upper = df:uppercase_columns()
  eq(table.concat(upper:columns(), ","), "NAME,TEAM,SCORE,ACTIVE")
  upper:close()
  local lower = df:lowercase_columns()
  eq(table.concat(lower:columns(), ","), "name,team,score,active")
  lower:close()
  local prefixed = df:rename({
    name = "pre_name",
    team = "pre_team",
  })
  local replaced = prefixed:replace_column_prefix("pre_", "x_")
  eq(table.concat(replaced:columns(), ","), "x_name,x_team,score,active")
  replaced:close()
  prefixed:close()
  local suffixed = df:rename({
    name = "name_v",
    team = "team_v",
  })
  local replaced_suffix = suffixed:replace_column_suffix("_v", "_x")
  eq(table.concat(replaced_suffix:columns(), ","), "name_x,team_x,score,active")
  replaced_suffix:close()
  suffixed:close()
  local spaced = df:rename({
    name = " name ",
    team = "team ",
  })
  local trimmed = spaced:trim_column_names()
  eq(table.concat(trimmed:columns(), ","), "name,team,score,active")
  trimmed:close()
  spaced:close()
  df:close()
end)

test("column renaming helpers reject invalid arguments and collisions", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:replace_column_prefix("", "x_") end)
  eq(ok, false, "replace_column_prefix accepted an empty prefix")
  truthy(tostring(err):find("non-empty string", 1, true),
    "replace_column_prefix empty error: " .. tostring(err))
  ok, err = pcall(function() df:replace_column_suffix("_x", "y\0") end)
  eq(ok, false, "replace_column_suffix accepted a NUL replacement")
  truthy(tostring(err):find("without NUL", 1, true),
    "replace_column_suffix NUL error: " .. tostring(err))
  ok, err = pcall(function() df:replace_column_prefix("zzz", "x_") end)
  eq(ok, false, "replace_column_prefix accepted an unmatched prefix")
  truthy(tostring(err):find("matched no columns", 1, true),
    "replace_column_prefix match error: " .. tostring(err))
  ok, err = pcall(function() df:replace_column_suffix("zzz", "_x") end)
  eq(ok, false, "replace_column_suffix accepted an unmatched suffix")
  truthy(tostring(err):find("matched no columns", 1, true),
    "replace_column_suffix match error: " .. tostring(err))
  local colliding = df:rename({
    name = "x",
    team = "X",
  })
  ok = pcall(function() colliding:uppercase_columns() end)
  eq(ok, false, "uppercase_columns accepted a name collision")
  colliding:close()
  df:close()
  ok, err = pcall(function() df:trim_column_names() end)
  eq(ok, false, "closed trim_column_names accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed trim_column_names error")
end)

test("logarithm, root, and base power helpers", function()
  local df = polars.read_csv(fixture)
  local log2 = df:log2("score")
  truthy(math.abs(log2:to_table()[1].log2 - 3.3219280948874) < 1e-12,
    "unexpected log2")
  log2:close()
  local logged = df:log("score", 2)
  truthy(math.abs(logged:to_table()[1].log - 3.3219280948874) < 1e-12,
    "unexpected log")
  logged:close()
  local powered = df:pow_base(2, "score")
  eq(powered:to_table()[1].pow_base, 1024)
  powered:close()
  local root = df:root("score", 2)
  truthy(math.abs(root:to_table()[1].root - 3.1622776601684) < 1e-12,
    "unexpected root")
  root:close()
  local exponential = df:exp10("score")
  eq(exponential:to_table()[1].exp10, 10000000000)
  exponential:close()
  df:close()
end)

test("logarithm, root, and base power helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, base in ipairs({ 0, 1, -2, 0 / 0, math.huge }) do
    local ok, err = pcall(function() df:log("score", base) end)
    eq(ok, false, "log accepted an invalid base")
    truthy(tostring(err):find("base", 1, true),
      "log base error: " .. tostring(err))
  end
  for _, degree in ipairs({ 1, 0, 1.5, -2 }) do
    local ok, err = pcall(function() df:root("score", degree) end)
    eq(ok, false, "root accepted an invalid degree")
    truthy(tostring(err):find("degree", 1, true),
      "root degree error: " .. tostring(err))
  end
  for _, method in ipairs({ "log2", "exp10" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:pow_base(math.huge, "score") end)
  eq(ok, false, "pow_base accepted an infinite base")
  truthy(tostring(err):find("finite number", 1, true),
    "pow_base base error: " .. tostring(err))
  ok, err = pcall(function() df:pow_base(2, "name") end)
  eq(ok, false, "pow_base accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "pow_base dtype error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:log2("score") end)
  eq(ok, false, "closed log2 accepted")
  truthy(tostring(err):find("closed", 1, true), "closed log2 error")
end)

test("column summary helpers report dtype-aware statistics", function()
  local df = polars.read_csv(fixture)
  local numeric = df:numeric_summary("score")
  eq(numeric.name, "score")
  eq(numeric.dtype, "i64")
  eq(numeric.count, 5)
  eq(numeric.null_count, 0)
  eq(numeric.n_unique, 5)
  eq(numeric.min, 5)
  eq(numeric.max, 12)
  eq(numeric.mean, 8.6)
  truthy(math.abs(numeric.std - 2.7018512172213) < 1e-12,
    "unexpected summary std")
  eq(numeric.median, 9)
  local text = df:string_summary("name")
  eq(text.dtype, "str")
  eq(text.count, 5)
  eq(text.min, "ana")
  eq(text.max, "eva")
  eq(text.mean, nil)
  local boolean = df:column_summary("active")
  eq(boolean.dtype, "bool")
  eq(boolean.n_unique, 2)
  eq(boolean.mean, nil)
  local described = df:describe({ "team", "score" })
  eq(#described, 2)
  eq(described[1].name, "team")
  eq(described[2].name, "score")
  eq(#df:describe(), 4)
  df:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d\n2024-01-02\n2024-01-05\n")
  file:close()
  local temporal = polars.read_csv(path, { try_parse_dates = true })
  local summary = temporal:temporal_summary("d")
  eq(summary.dtype, "date")
  eq(summary.count, 2)
  eq(summary.min, "2024-01-02")
  eq(summary.max, "2024-01-05")
  temporal:close()
end)

test("column summary helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:numeric_summary("name") end)
  eq(ok, false, "numeric_summary accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "numeric_summary dtype error: " .. tostring(err))
  ok, err = pcall(function() df:string_summary("score") end)
  eq(ok, false, "string_summary accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "string_summary dtype error: " .. tostring(err))
  ok, err = pcall(function() df:temporal_summary("score") end)
  eq(ok, false, "temporal_summary accepted a numeric column")
  truthy(tostring(err):find("date or datetime dtype", 1, true),
    "temporal_summary dtype error: " .. tostring(err))
  for _, method in ipairs({ "numeric_summary", "string_summary",
      "temporal_summary", "column_summary" }) do
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty name")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  ok, err = pcall(function() df:describe({ "score", "missing" }) end)
  eq(ok, false, "describe accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "describe unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:describe() end)
  eq(ok, false, "closed describe accepted")
  truthy(tostring(err):find("closed", 1, true), "closed describe error")
end)

test("conditional column helpers choose and replace values", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,flag\n-2,10,true\n0,20,false\n3,,true\n")
  file:close()
  local df = polars.read_csv(path)
  local chosen = df:if_else("flag", "a", "b")
  eq(chosen:to_table()[1].if_else, -2)
  eq(chosen:to_table()[2].if_else, 20)
  eq(chosen:to_table()[3].if_else, 3)
  chosen:close()
  local filled = df:if_null("b", 99)
  eq(filled:to_table()[1].if_null, 10)
  eq(filled:to_table()[3].if_null, 99)
  filled:close()
  local zero = df:if_zero("a", 7)
  eq(zero:to_table()[1].if_zero, -2)
  eq(zero:to_table()[2].if_zero, 7)
  zero:close()
  local negative = df:if_negative("a", 7)
  eq(negative:to_table()[1].if_negative, 7)
  eq(negative:to_table()[3].if_negative, 3)
  negative:close()
  local positive = df:if_positive("a", 7)
  eq(positive:to_table()[1].if_positive, -2)
  eq(positive:to_table()[3].if_positive, 7)
  positive:close()
  df:close()
end)

test("conditional column helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:if_else("score", "name", "team") end)
  eq(ok, false, "if_else accepted a non-bool condition")
  truthy(tostring(err):find("bool dtype", 1, true),
    "if_else condition error: " .. tostring(err))
  ok, err = pcall(function() df:if_else("active", "name", "missing") end)
  eq(ok, false, "if_else accepted an unknown false column")
  truthy(tostring(err):find("is not a column", 1, true),
    "if_else column error: " .. tostring(err))
  ok, err = pcall(function() df:if_null("name", {}) end)
  eq(ok, false, "if_null accepted a table fallback")
  truthy(tostring(err):find("finite number, string, or boolean", 1, true),
    "if_null fallback error: " .. tostring(err))
  for _, method in ipairs({ "if_zero", "if_negative", "if_positive" }) do
    ok, err = pcall(function() df[method](df, "name", 0) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "x") end)
    eq(ok, false, method .. " accepted a non-numeric fallback")
    truthy(tostring(err):find("finite number", 1, true),
      method .. " fallback error: " .. tostring(err))
  end
  ok, err = pcall(function() df:if_zero("score", 0, "score") end)
  eq(ok, false, "if_zero accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "if_zero collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:if_null("score", 0) end)
  eq(ok, false, "closed if_null accepted")
  truthy(tostring(err):find("closed", 1, true), "closed if_null error")
end)

test("string decoration helpers prepend, append, and wrap", function()
  local df = polars.read_csv(fixture)
  local prepended = df:prepend_str("name", "<")
  eq(prepended:to_table()[1].prepend_str, "<ana")
  prepended:close()
  local appended = df:append_str("name", ">")
  eq(appended:to_table()[1].append_str, "ana>")
  appended:close()
  local surrounded = df:surround_str("name", "[", "]")
  eq(surrounded:to_table()[1].surround_str, "[ana]")
  surrounded:close()
  local quoted = df:quote_str("name")
  eq(quoted:to_table()[1].quote_str, "'ana'")
  quoted:close()
  local parenthesized = df:parenthesize("name")
  eq(parenthesized:to_table()[1].parenthesize, "(ana)")
  parenthesized:close()
  df:close()
end)

test("string decoration helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "prepend_str", "append_str" }) do
    local ok, err = pcall(function() df[method](df, "score", "x") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", 42) end)
    eq(ok, false, method .. " accepted a non-string affix")
    truthy(tostring(err):find("must be a string", 1, true),
      method .. " affix error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:surround_str("name", "[", 42)
  end)
  eq(ok, false, "surround_str accepted a non-string right affix")
  truthy(tostring(err):find("must be a string", 1, true),
    "surround_str affix error: " .. tostring(err))
  for _, method in ipairs({ "quote_str", "parenthesize" }) do
    ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:parenthesize("name") end)
  eq(ok, false, "closed parenthesize accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed parenthesize error")
end)

test("numeric unary and linear helpers transform columns", function()
  local df = polars.read_csv(fixture)
  local negated = df:negate("score")
  eq(negated:to_table()[1].negate, -10)
  negated:close()
  local squared = df:square("score")
  eq(squared:to_table()[1].square, 100)
  squared:close()
  local cubed = df:cube("score")
  eq(cubed:to_table()[1].cube, 1000)
  cubed:close()
  local reciprocal = df:reciprocal("score")
  eq(reciprocal:to_table()[1].reciprocal, 0.1)
  reciprocal:close()
  local linear = df:linear("score", 2, 3)
  eq(linear:to_table()[1].linear, 23)
  linear:close()
  local named = df:negate("score", "inverse")
  eq(named:schema().inverse ~= nil, true)
  named:close()
  df:close()
end)

test("numeric unary and linear helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "negate", "square", "cube", "reciprocal" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:linear("score", math.huge, 0) end)
  eq(ok, false, "linear accepted an infinite factor")
  truthy(tostring(err):find("factor must be a finite number", 1, true),
    "linear factor error: " .. tostring(err))
  ok, err = pcall(function() df:linear("score", 2, 0 / 0) end)
  eq(ok, false, "linear accepted a NaN offset")
  truthy(tostring(err):find("offset must be a finite number", 1, true),
    "linear offset error: " .. tostring(err))
  ok, err = pcall(function() df:linear("name", 2, 0) end)
  eq(ok, false, "linear accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "linear dtype error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:square("score") end)
  eq(ok, false, "closed square accepted")
  truthy(tostring(err):find("closed", 1, true), "closed square error")
end)

test("truncation and decimal rounding helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n12.3456\n-12.3456\n")
  file:close()
  local df = polars.read_csv(path)
  local truncated = df:trunc("v")
  eq(truncated:to_table()[1].trunc, 12)
  eq(truncated:to_table()[2].trunc, -12)
  truncated:close()
  local precise = df:trunc_to("v", 1)
  eq(precise:to_table()[1].trunc_to, 12.3)
  eq(precise:to_table()[2].trunc_to, -12.3)
  precise:close()
  local fraction = df:fract("v")
  truthy(math.abs(fraction:to_table()[1].fract - 0.3456) < 1e-12,
    "unexpected positive fraction")
  truthy(math.abs(fraction:to_table()[2].fract + 0.3456) < 1e-12,
    "unexpected negative fraction")
  fraction:close()
  local floored = df:floor_to("v", 1)
  eq(floored:to_table()[1].floor_to, 12.3)
  eq(floored:to_table()[2].floor_to, -12.4)
  floored:close()
  local ceiled = df:ceil_to("v", 1)
  eq(ceiled:to_table()[1].ceil_to, 12.4)
  eq(ceiled:to_table()[2].ceil_to, -12.3)
  ceiled:close()
  df:close()
end)

test("truncation and decimal rounding helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "trunc", "fract" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  for _, method in ipairs({ "trunc_to", "floor_to", "ceil_to" }) do
    for _, decimals in ipairs({ -1, 1.5, 16 }) do
      local ok, err = pcall(function() df[method](df, "score", decimals) end)
      eq(ok, false, method .. " accepted invalid decimals")
      truthy(tostring(err):find("between 0 and 15", 1, true),
        method .. " decimals error: " .. tostring(err))
    end
    local ok, err = pcall(function() df[method](df, "name", 1) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:trunc("score") end)
  eq(ok, false, "closed trunc accepted")
  truthy(tostring(err):find("closed", 1, true), "closed trunc error")
end)

test("clip helpers bound values by scalars and columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v,lo,hi\n-5,-1,1\n0,-1,1\n5,-1,1\n")
  file:close()
  local df = polars.read_csv(path)
  local minimum = df:clip_min("v", 0)
  eq(minimum:to_table()[1].clip_min, 0)
  eq(minimum:to_table()[3].clip_min, 5)
  minimum:close()
  local maximum = df:clip_max("v", 0)
  eq(maximum:to_table()[1].clip_max, -5)
  eq(maximum:to_table()[3].clip_max, 0)
  maximum:close()
  local range = df:clip_range("v", -1, 1)
  eq(range:to_table()[1].clip_range, -1)
  eq(range:to_table()[2].clip_range, 0)
  eq(range:to_table()[3].clip_range, 1)
  range:close()
  local symmetric = df:clip_symmetric("v", 2)
  eq(symmetric:to_table()[1].clip_symmetric, -2)
  eq(symmetric:to_table()[3].clip_symmetric, 2)
  symmetric:close()
  local columns = df:clip_columns("v", "lo", "hi")
  eq(columns:to_table()[1].clip_columns, -1)
  eq(columns:to_table()[3].clip_columns, 1)
  columns:close()
  df:close()
end)

test("clip helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:clip_min("name", 0) end)
  eq(ok, false, "clip_min accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "clip_min dtype error: " .. tostring(err))
  ok, err = pcall(function() df:clip_range("score", 2, 1) end)
  eq(ok, false, "clip_range accepted inverted bounds")
  truthy(tostring(err):find("not be greater", 1, true),
    "clip_range bounds error: " .. tostring(err))
  ok, err = pcall(function() df:clip_symmetric("score", -1) end)
  eq(ok, false, "clip_symmetric accepted a negative limit")
  truthy(tostring(err):find("non-negative", 1, true),
    "clip_symmetric limit error: " .. tostring(err))
  ok, err = pcall(function() df:clip_range("score", math.huge, 1) end)
  eq(ok, false, "clip_range accepted an infinite bound")
  truthy(tostring(err):find("finite number", 1, true),
    "clip_range finite error: " .. tostring(err))
  ok, err = pcall(function() df:clip_columns("score", "name", "score") end)
  eq(ok, false, "clip_columns accepted a string bound")
  truthy(tostring(err):find("must be numeric", 1, true),
    "clip_columns dtype error: " .. tostring(err))
  ok, err = pcall(function() df:clip_columns("score", "missing", "score") end)
  eq(ok, false, "clip_columns accepted an unknown bound")
  truthy(tostring(err):find("is not a column", 1, true),
    "clip_columns unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:clip_min("score", 0) end)
  eq(ok, false, "closed clip_min accepted")
  truthy(tostring(err):find("closed", 1, true), "closed clip_min error")
end)

test("numeric threshold markers classify comparisons", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1\n5\n10\n")
  file:close()
  local df = polars.read_csv(path)
  local below = df:is_below("v", 5)
  eq(below:to_table()[1].is_below, true)
  eq(below:to_table()[2].is_below, false)
  below:close()
  local at_most = df:is_at_most("v", 5)
  eq(at_most:to_table()[1].is_at_most, true)
  eq(at_most:to_table()[2].is_at_most, true)
  eq(at_most:to_table()[3].is_at_most, false)
  at_most:close()
  local above = df:is_above("v", 5)
  eq(above:to_table()[1].is_above, false)
  eq(above:to_table()[3].is_above, true)
  above:close()
  local at_least = df:is_at_least("v", 5)
  eq(at_least:to_table()[1].is_at_least, false)
  eq(at_least:to_table()[2].is_at_least, true)
  at_least:close()
  local approx = df:is_approx("v", 5, 0.1)
  eq(approx:to_table()[1].is_approx, false)
  eq(approx:to_table()[2].is_approx, true)
  approx:close()
  df:close()
end)

test("numeric threshold markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_below", "is_at_most", "is_above",
      "is_at_least" }) do
    local ok, err = pcall(function() df[method](df, "name", 1) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", math.huge) end)
    eq(ok, false, method .. " accepted an infinite threshold")
    truthy(tostring(err):find("finite number", 1, true),
      method .. " threshold error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 1, "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:is_approx("score", 1, -1) end)
  eq(ok, false, "is_approx accepted a negative tolerance")
  truthy(tostring(err):find("non-negative", 1, true),
    "is_approx tolerance error: " .. tostring(err))
  ok, err = pcall(function() df:is_approx("score", 1, math.huge) end)
  eq(ok, false, "is_approx accepted an infinite tolerance")
  truthy(tostring(err):find("finite non-negative", 1, true),
    "is_approx infinite tolerance error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:is_below("score", 1) end)
  eq(ok, false, "closed is_below accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_below error")
end)

test("quartile, percentile, and Boolean count helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:q1("score"), 7)
  eq(df:q3("score"), 10)
  eq(df:percentile("score", 0.5), 9)
  eq(df:count_true("active"), 3)
  eq(df:count_false("active"), 2)
  local empty = df:head(0)
  eq(empty:count_true("active"), 0)
  eq(empty:count_false("active"), 0)
  empty:close()
  df:close()
end)

test("quartile, percentile, and Boolean count helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:q1("name") end)
  eq(ok, false, "q1 accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "q1 dtype error: " .. tostring(err))
  ok, err = pcall(function() df:q3("name") end)
  eq(ok, false, "q3 accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "q3 dtype error: " .. tostring(err))
  ok, err = pcall(function() df:percentile("score", 1.5) end)
  eq(ok, false, "percentile accepted an out-of-range probability")
  truthy(tostring(err):find("between 0 and 1", 1, true),
    "percentile probability error: " .. tostring(err))
  for _, method in ipairs({ "count_true", "count_false" }) do
    ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("bool dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:q1("score") end)
  eq(ok, false, "closed q1 accepted")
  truthy(tostring(err):find("closed", 1, true), "closed q1 error")
end)

test("column value helpers return arrays and scalar positions", function()
  local df = polars.read_csv(fixture)
  local values = df:column_values("name")
  eq(#values, 5)
  eq(values[1], "ana")
  eq(values[5], "eva")
  local distinct = df:distinct_values("team")
  eq(#distinct, 2)
  eq(distinct[1], "red")
  eq(distinct[2], "blue")
  eq(df:first_non_null("name"), "ana")
  eq(df:last_non_null("name"), "eva")
  eq(df:value_at("name", 2), "bia")
  eq(df:value_at("name", -1), "eva")
  df:close()

  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n\n3\n\n")
  file:close()
  local nullable = polars.read_csv(path)
  eq(nullable:first_non_null("v"), 3)
  eq(nullable:last_non_null("v"), 3)
  eq(nullable:value_at("v", 1), polars.null)
  nullable:close()
end)

test("column value helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "column_values", "distinct_values",
      "first_non_null", "last_non_null" }) do
    local ok, err = pcall(function() df[method](df, 42) end)
    eq(ok, false, method .. " accepted a non-string column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " type error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:value_at("name", 0) end)
  eq(ok, false, "value_at accepted zero")
  truthy(tostring(err):find("non-zero integer", 1, true),
    "value_at zero error: " .. tostring(err))
  ok, err = pcall(function() df:value_at("name", 9) end)
  eq(ok, false, "value_at accepted an out-of-range index")
  truthy(tostring(err):find("out of range", 1, true),
    "value_at range error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:column_values("name") end)
  eq(ok, false, "closed column_values accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed column_values error")
end)

test("row value helpers expose keyed, ordered, and cell access", function()
  local df = polars.read_csv(fixture)
  local row = df:row_values(1)
  eq(row.name, "ana")
  eq(row.team, "red")
  eq(row.score, 10)
  eq(row.active, true)
  local array = df:row_array(2)
  eq(#array, 4)
  eq(array[1], "bia")
  eq(array[3], 7)
  eq(df:first_row_values().name, "ana")
  eq(df:last_row_values().name, "eva")
  eq(df:cell(2, "name"), "bia")
  eq(df:cell(-1, "score"), 9)
  local empty = df:head(0)
  eq(empty:first_row_values(), nil)
  eq(empty:last_row_values(), nil)
  empty:close()
  df:close()
end)

test("row value helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:row_values(0) end)
  eq(ok, false, "row_values accepted zero")
  truthy(tostring(err):find("non-zero integer", 1, true),
    "row_values zero error: " .. tostring(err))
  ok, err = pcall(function() df:row_array(6) end)
  eq(ok, false, "row_array accepted an out-of-range index")
  truthy(tostring(err):find("out of range", 1, true),
    "row_array range error: " .. tostring(err))
  ok, err = pcall(function() df:cell(1, "missing") end)
  eq(ok, false, "cell accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "cell unknown error: " .. tostring(err))
  ok, err = pcall(function() df:cell(1, 42) end)
  eq(ok, false, "cell accepted a non-string column")
  truthy(tostring(err):find("non-empty string", 1, true),
    "cell type error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:row_values(1) end)
  eq(ok, false, "closed row_values accepted")
  truthy(tostring(err):find("closed", 1, true), "closed row_values error")
end)

test("row-number helpers assign global and grouped positions", function()
  local df = polars.read_csv(fixture)
  local global = df:row_number("score")
  eq(global:to_table()[1].row_number, 4)
  eq(global:to_table()[3].row_number, 5)
  eq(global:to_table()[4].row_number, 1)
  global:close()
  local descending = df:row_number_desc("score")
  eq(descending:to_table()[1].row_number_desc, 2)
  eq(descending:to_table()[3].row_number_desc, 1)
  descending:close()
  local grouped = df:group_row_number("team", "score")
  eq(grouped:to_table()[1].group_row_number, 3)
  eq(grouped:to_table()[2].group_row_number, 1)
  eq(grouped:to_table()[3].group_row_number, 2)
  grouped:close()
  local grouped_desc = df:group_row_number_desc("team", "score")
  eq(grouped_desc:to_table()[1].group_row_number_desc, 1)
  eq(grouped_desc:to_table()[2].group_row_number_desc, 3)
  eq(grouped_desc:to_table()[3].group_row_number_desc, 1)
  grouped_desc:close()
  local by_columns = df:row_number_by({ "team", "score" })
  eq(by_columns:to_table()[1].row_number_by, 5)
  eq(by_columns:to_table()[3].row_number_by, 2)
  by_columns:close()
  df:close()
end)

test("row-number helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { "row_number", { "missing" }, "is not a column" },
    { "row_number_desc", { "missing" }, "is not a column" },
    { "row_number_by", { {} }, "must not be empty" },
    { "group_row_number", { "team", "missing" }, "is not a column" },
    { "group_row_number_desc", { "missing", "score" }, "is not a column" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function()
      df[case[1]](df, unpack(case[2]))
    end)
    eq(ok, false, case[1] .. " accepted invalid columns")
    truthy(tostring(err):find(case[3], 1, true),
      case[1] .. " error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:row_number("score", "score") end)
  eq(ok, false, "row_number accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "row_number collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:row_number("score") end)
  eq(ok, false, "closed row_number accepted")
  truthy(tostring(err):find("closed", 1, true), "closed row_number error")
end)

test("percent rank and grouped window aggregates append to rows", function()
  local df = polars.read_csv(fixture)
  local rank = df:percent_rank("score")
  eq(rank:to_table()[1].percent_rank, 0.75)
  eq(rank:to_table()[2].percent_rank, 0.25)
  eq(rank:to_table()[3].percent_rank, 1)
  eq(rank:to_table()[4].percent_rank, 0)
  rank:close()
  local sum = df:group_sum_over("team", "score")
  eq(sum:to_table()[1].group_sum_over, 26)
  eq(sum:to_table()[3].group_sum_over, 17)
  sum:close()
  local mean = df:group_mean_over("team", "score")
  truthy(math.abs(mean:to_table()[1].group_mean_over - 26 / 3) < 1e-12,
    "unexpected grouped window mean")
  eq(mean:to_table()[3].group_mean_over, 8.5)
  mean:close()
  local minimum = df:group_min_over("team", "score")
  eq(minimum:to_table()[1].group_min_over, 7)
  eq(minimum:to_table()[3].group_min_over, 5)
  minimum:close()
  local maximum = df:group_max_over("team", "score")
  eq(maximum:to_table()[1].group_max_over, 10)
  eq(maximum:to_table()[3].group_max_over, 12)
  maximum:close()
  df:close()
end)

test("percent rank and grouped window aggregates reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:percent_rank("name") end)
  eq(ok, false, "percent_rank accepted a string column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "percent_rank dtype error: " .. tostring(err))
  for _, method in ipairs({ "group_sum_over", "group_mean_over",
      "group_min_over", "group_max_over" }) do
    ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing", "score") end)
    eq(ok, false, method .. " accepted an unknown key")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " key error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, {}, "score") end)
    eq(ok, false, method .. " accepted empty keys")
    truthy(tostring(err):find("must not be empty", 1, true),
      method .. " empty key error: " .. tostring(err))
  end
  ok, err = pcall(function() df:group_sum_over("team", "score", "score") end)
  eq(ok, false, "group_sum_over accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "group_sum_over collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:percent_rank("score") end)
  eq(ok, false, "closed percent_rank accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed percent_rank error")
end)

test("split before/after helpers extract delimiter-relative text", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\na-b-c\nabc\nx\n")
  file:close()
  local df = polars.read_csv(path)
  local before = df:before("s", "-")
  eq(before:to_table()[1].before, "a")
  eq(before:to_table()[2].before, "abc")
  before:close()
  local after = df:after("s", "-")
  eq(after:to_table()[1].after, "b-c")
  eq(after:to_table()[3].after, "x")
  after:close()
  local before_last = df:before_last("s", "-")
  eq(before_last:to_table()[1].before_last, "a-b")
  before_last:close()
  local after_last = df:after_last("s", "-")
  eq(after_last:to_table()[1].after_last, "c")
  after_last:close()
  local count = df:split_count("s", "-")
  eq(count:to_table()[1].split_count, 3)
  eq(count:to_table()[2].split_count, 1)
  count:close()
  df:close()
end)

test("split before/after helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "before", "after", "before_last", "after_last",
      "split_count" }) do
    local ok, err = pcall(function() df[method](df, "score", "-") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty separator")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " separator error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "-", "name") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:split_count("name", "-") end)
  eq(ok, false, "closed split_count accepted")
  truthy(tostring(err):find("closed", 1, true), "closed split_count error")
end)

test("string format markers validate numeric, UUID, and email shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n-123\n1.5\nabc\ndeadBEEF\n" ..
    "123e4567-e89b-12d3-a456-426614174000\na@b.com\n")
  file:close()
  local df = polars.read_csv(path)
  local integer = df:is_integer_string("s")
  eq(integer:to_table()[1].is_integer_string, true)
  eq(integer:to_table()[2].is_integer_string, false)
  integer:close()
  local decimal = df:is_decimal_string("s")
  eq(decimal:to_table()[1].is_decimal_string, true)
  eq(decimal:to_table()[2].is_decimal_string, true)
  decimal:close()
  local hex = df:is_hex_string("s")
  eq(hex:to_table()[3].is_hex_string, true)
  eq(hex:to_table()[4].is_hex_string, true)
  hex:close()
  local uuid = df:is_uuid("s")
  eq(uuid:to_table()[5].is_uuid, true)
  eq(uuid:to_table()[1].is_uuid, false)
  uuid:close()
  local email = df:is_email("s")
  eq(email:to_table()[6].is_email, true)
  eq(email:to_table()[1].is_email, false)
  email:close()
  df:close()
end)

test("string format markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_integer_string", "is_decimal_string",
      "is_hex_string", "is_uuid", "is_email" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:is_email("name") end)
  eq(ok, false, "closed is_email accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_email error")
end)

test("string shape markers validate IPv4, URL, and date/time shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n192.168.0.1\nhttps://example.com/x\n2024-01-02\n" ..
    "03:04\n2024-01-02 03:04:05\nnope\n")
  file:close()
  local df = polars.read_csv(path)
  local ipv4 = df:is_ipv4("s")
  eq(ipv4:to_table()[1].is_ipv4, true)
  eq(ipv4:to_table()[6].is_ipv4, false)
  ipv4:close()
  local url = df:is_url("s")
  eq(url:to_table()[2].is_url, true)
  eq(url:to_table()[1].is_url, false)
  url:close()
  local date = df:is_date_string("s")
  eq(date:to_table()[3].is_date_string, true)
  eq(date:to_table()[4].is_date_string, false)
  date:close()
  local time = df:is_time_string("s")
  eq(time:to_table()[4].is_time_string, true)
  eq(time:to_table()[3].is_time_string, false)
  time:close()
  local datetime = df:is_datetime_string("s")
  eq(datetime:to_table()[5].is_datetime_string, true)
  eq(datetime:to_table()[4].is_datetime_string, false)
  datetime:close()
  df:close()
end)

test("string shape markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_ipv4", "is_url", "is_date_string",
      "is_time_string", "is_datetime_string" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:is_ipv4("name") end)
  eq(ok, false, "closed is_ipv4 accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_ipv4 error")
end)

test("case and digit markers classify string content", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nABC\nabc\nA1\n123\naBc\n\n")
  file:close()
  local df = polars.read_csv(path)
  local upper = df:is_uppercase("s")
  eq(upper:to_table()[1].is_uppercase, true)
  eq(upper:to_table()[2].is_uppercase, false)
  eq(upper:to_table()[4].is_uppercase, false)
  upper:close()
  local lower = df:is_lowercase("s")
  eq(lower:to_table()[1].is_lowercase, false)
  eq(lower:to_table()[2].is_lowercase, true)
  lower:close()
  local has_upper = df:has_uppercase("s")
  eq(has_upper:to_table()[3].has_uppercase, true)
  eq(has_upper:to_table()[5].has_uppercase, true)
  has_upper:close()
  local has_lower = df:has_lowercase("s")
  eq(has_lower:to_table()[3].has_lowercase, false)
  eq(has_lower:to_table()[5].has_lowercase, true)
  has_lower:close()
  local has_digit = df:has_digit("s")
  eq(has_digit:to_table()[3].has_digit, true)
  eq(has_digit:to_table()[4].has_digit, true)
  has_digit:close()
  df:close()
end)

test("case and digit markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_uppercase", "is_lowercase", "has_uppercase",
      "has_lowercase", "has_digit" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:has_digit("name") end)
  eq(ok, false, "closed has_digit accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_digit error")
end)

test("safe division and modulo helpers use fallbacks", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\n10,2\n10,0\n0,2\n")
  file:close()
  local df = polars.read_csv(path)
  local divided = df:divide_or("a", 2, 99)
  eq(divided:to_table()[1].divide_or, 5)
  eq(divided:to_table()[3].divide_or, 0)
  divided:close()
  divided = df:divide_or("a", 0, 99)
  eq(divided:to_table()[1].divide_or, 99)
  divided:close()
  local columns = df:divide_columns_or("a", "b", 99)
  eq(columns:to_table()[1].divide_columns_or, 5)
  eq(columns:to_table()[2].divide_columns_or, 99)
  columns:close()
  local reciprocal = df:reciprocal_or("a", 99)
  eq(reciprocal:to_table()[1].reciprocal_or, 0.1)
  eq(reciprocal:to_table()[3].reciprocal_or, 99)
  reciprocal:close()
  local modulo = df:modulo_or("a", 0, 99)
  eq(modulo:to_table()[1].modulo_or, 99)
  modulo:close()
  local modulo_columns = df:modulo_columns_or("a", "b", 99)
  eq(modulo_columns:to_table()[1].modulo_columns_or, 0)
  eq(modulo_columns:to_table()[2].modulo_columns_or, 99)
  modulo_columns:close()
  df:close()
end)

test("safe division and modulo helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { "divide_or", { "score", 2, math.huge }, "fallback" },
    { "divide_or", { "score", math.huge, 0 }, "divisor" },
    { "reciprocal_or", { "score", 0 / 0 }, "fallback" },
    { "modulo_or", { "score", 0, math.huge }, "fallback" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df[case[1]](df, unpack(case[2])) end)
    eq(ok, false, case[1] .. " accepted a non-finite value")
    truthy(tostring(err):find(case[3], 1, true),
      case[1] .. " numeric error: " .. tostring(err))
  end
  for _, method in ipairs({ "divide_or", "divide_columns_or",
      "reciprocal_or", "modulo_or", "modulo_columns_or" }) do
    local ok, err = pcall(function()
      if method == "divide_or" or method == "modulo_or" then
        df[method](df, "name", 2, 0)
      elseif method == "reciprocal_or" then
        df[method](df, "name", 0)
      else
        df[method](df, "name", "score", 0)
      end
    end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:divide_or("score", 2, 0) end)
  eq(ok, false, "closed divide_or accepted")
  truthy(tostring(err):find("closed", 1, true), "closed divide_or error")
end)

test("math fallback helpers protect invalid domains", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-4\n0\n4\n")
  file:close()
  local df = polars.read_csv(path)
  local root = df:sqrt_or("v", 99)
  eq(root:to_table()[1].sqrt_or, 99)
  eq(root:to_table()[2].sqrt_or, 0)
  eq(root:to_table()[3].sqrt_or, 2)
  root:close()
  local natural = df:ln_or("v", 99)
  eq(natural:to_table()[1].ln_or, 99)
  eq(natural:to_table()[2].ln_or, 99)
  truthy(math.abs(natural:to_table()[3].ln_or - math.log(4)) < 1e-12,
    "unexpected ln_or")
  natural:close()
  local binary = df:log2_or("v", 99)
  eq(binary:to_table()[1].log2_or, 99)
  eq(binary:to_table()[3].log2_or, 2)
  binary:close()
  local logged = df:log_or("v", 2, 99)
  eq(logged:to_table()[1].log_or, 99)
  eq(logged:to_table()[3].log_or, 2)
  logged:close()
  local even_root = df:root_or("v", 2, 99)
  eq(even_root:to_table()[1].root_or, 99)
  eq(even_root:to_table()[3].root_or, 2)
  even_root:close()
  local odd_root = df:root_or("v", 3, 99)
  truthy(math.abs(odd_root:to_table()[1].root_or + math.abs(-4) ^ (1 / 3)) <
    1e-12, "unexpected odd root_or")
  odd_root:close()
  df:close()
end)

test("math fallback helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "sqrt_or", "ln_or", "log2_or" }) do
    local ok, err = pcall(function() df[method](df, "name", 0) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", math.huge) end)
    eq(ok, false, method .. " accepted an infinite fallback")
    truthy(tostring(err):find("fallback must be a finite number", 1, true),
      method .. " fallback error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:log_or("score", 1, 0) end)
  eq(ok, false, "log_or accepted base one")
  truthy(tostring(err):find("not one", 1, true),
    "log_or base error: " .. tostring(err))
  ok, err = pcall(function() df:root_or("score", 1, 0) end)
  eq(ok, false, "root_or accepted degree one")
  truthy(tostring(err):find("greater than one", 1, true),
    "root_or degree error: " .. tostring(err))
  ok, err = pcall(function() df:sqrt_or("score", 0, "score") end)
  eq(ok, false, "sqrt_or accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "sqrt_or collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:ln_or("score", 0) end)
  eq(ok, false, "closed ln_or accepted")
  truthy(tostring(err):find("closed", 1, true), "closed ln_or error")
end)

test("trigonometric fallback helpers protect domains and poles", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v,w\n-2,0\n0,0\n2,1\n")
  file:close()
  local df = polars.read_csv(path)
  local asin = df:asin_or("v", 99)
  eq(asin:to_table()[1].asin_or, 99)
  eq(asin:to_table()[2].asin_or, 0)
  eq(asin:to_table()[3].asin_or, 99)
  asin:close()
  local acos = df:acos_or("v", 99)
  eq(acos:to_table()[1].acos_or, 99)
  truthy(math.abs(acos:to_table()[2].acos_or - math.pi / 2) < 1e-12,
    "unexpected acos_or")
  acos:close()
  local cot = df:cot_or("v", 99)
  truthy(math.abs(cot:to_table()[1].cot_or - 1 / math.tan(-2)) < 1e-12,
    "unexpected cot_or")
  eq(cot:to_table()[2].cot_or, 99)
  cot:close()
  local sec = df:sec_or("v", 99)
  truthy(math.abs(sec:to_table()[1].sec_or - 1 / math.cos(-2)) < 1e-12,
    "unexpected sec_or")
  sec:close()
  local atan2 = df:atan2_or("v", "w", 99)
  truthy(math.abs(atan2:to_table()[1].atan2_or + math.pi / 2) < 1e-12,
    "unexpected atan2_or")
  eq(atan2:to_table()[2].atan2_or, 99)
  atan2:close()
  df:close()
end)

test("trigonometric fallback helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "asin_or", "acos_or", "cot_or", "sec_or" }) do
    local ok, err = pcall(function() df[method](df, "name", 0) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", math.huge) end)
    eq(ok, false, method .. " accepted an infinite fallback")
    truthy(tostring(err):find("fallback must be a finite number", 1, true),
      method .. " fallback error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:atan2_or("score", "name", 0) end)
  eq(ok, false, "atan2_or accepted a string right column")
  truthy(tostring(err):find("must be numeric", 1, true),
    "atan2_or dtype error: " .. tostring(err))
  ok, err = pcall(function() df:sec_or("score", 0, "score") end)
  eq(ok, false, "sec_or accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "sec_or collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:asin_or("score", 0) end)
  eq(ok, false, "closed asin_or accepted")
  truthy(tostring(err):find("closed", 1, true), "closed asin_or error")
end)

test("temporal format helpers write common representations", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,t\n2024-05-17,2024-05-17 03:04:05\n")
  file:close()
  local df = polars.read_csv(path, { try_parse_dates = true })
  local date = df:format_date("d")
  eq(date:to_table()[1].format_date, "2024-05-17")
  date:close()
  local week = df:format_iso_week("d")
  eq(week:to_table()[1].format_iso_week, "2024-W20")
  week:close()
  local compact = df:format_compact("d")
  eq(compact:to_table()[1].format_compact, "20240517")
  compact:close()
  local time = df:format_time("t")
  eq(time:to_table()[1].format_time, "03:04:05")
  time:close()
  local datetime = df:format_datetime("t")
  eq(datetime:to_table()[1].format_datetime, "2024-05-17 03:04:05")
  datetime:close()
  df:close()
end)

test("temporal format helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "format_date", "format_time", "format_datetime",
      "format_iso_week", "format_compact" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("datetime", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d\n2024-05-17\n")
  file:close()
  local date_only = polars.read_csv(path, { try_parse_dates = true })
  for _, method in ipairs({ "format_date", "format_iso_week",
      "format_compact" }) do
    local ok, err = pcall(function()
      date_only[method](date_only, "d", "d")
    end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  for _, method in ipairs({ "format_time", "format_datetime" }) do
    local ok, err = pcall(function() date_only[method](date_only, "d") end)
    eq(ok, false, method .. " accepted a date column")
    truthy(tostring(err):find("cannot format Date", 1, true),
      method .. " date error: " .. tostring(err))
  end
  date_only:close()
  df:close()
  local ok, err = pcall(function() df:format_date("name") end)
  eq(ok, false, "closed format_date accepted")
  truthy(tostring(err):find("closed", 1, true), "closed format_date error")
end)

test("parse presets convert common date text formats", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("d,dt,iso,c,us\n" ..
    "2024-05-17,2024-05-17 03:04:05,2024-05-17T03:04:05," ..
    "20240517,05/17/2024\n")
  file:close()
  local df = polars.read_csv(path)
  local date = df:parse_date("d")
  eq(date:to_table()[1].parse_date, "2024-05-17 00:00:00")
  date:close()
  local datetime = df:parse_datetime("dt")
  eq(datetime:to_table()[1].parse_datetime, "2024-05-17 03:04:05")
  datetime:close()
  local iso = df:parse_iso_datetime("iso")
  eq(iso:to_table()[1].parse_iso_datetime, "2024-05-17 03:04:05")
  iso:close()
  local us = df:parse_us_date("us")
  eq(us:to_table()[1].parse_us_date, "2024-05-17 00:00:00")
  us:close()
  local text = df:to_str("c")
  local compact = text:parse_compact_date("to_str")
  eq(compact:to_table()[1].parse_compact_date, "2024-05-17 00:00:00")
  compact:close()
  text:close()
  df:close()
end)

test("parse presets reject invalid arguments and data", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "parse_date", "parse_datetime",
      "parse_iso_datetime", "parse_compact_date", "parse_us_date" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:parse_date("name") end)
  eq(ok, false, "parse_date accepted invalid date data")
  truthy(tostring(err):find("conversion", 1, true),
    "parse_date data error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:parse_us_date("name") end)
  eq(ok, false, "closed parse_us_date accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed parse_us_date error")
end)

test("numeric row filters select signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  local positive = df:filter_positive("v")
  eq(positive:shape(), 2)
  eq(positive:to_table()[1].v, 3)
  positive:close()
  local negative = df:filter_negative("v")
  eq(negative:shape(), 1)
  eq(negative:to_table()[1].v, -2)
  negative:close()
  local zero = df:filter_zero("v")
  eq(zero:shape(), 1)
  eq(zero:to_table()[1].v, 0)
  zero:close()
  local even = df:filter_even("v")
  eq(even:shape(), 3)
  eq(even:to_table()[1].v, -2)
  even:close()
  local odd = df:filter_odd("v")
  eq(odd:shape(), 1)
  eq(odd:to_table()[1].v, 3)
  odd:close()
  df:close()
end)

test("numeric row filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_positive", "filter_negative",
      "filter_zero", "filter_even", "filter_odd" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "filter_even", "filter_odd" }) do
    local ok, err = pcall(function() float[method](float, "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:filter_positive("score") end)
  eq(ok, false, "closed filter_positive accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_positive error")
end)

test("text and sign count helpers report row counts", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s,v\n\"\",-2\n ,0\nabc,3\n,\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_blank("s"), 2)
  eq(df:count_empty_string("s"), 1)
  eq(df:count_whitespace("s"), 1)
  eq(df:count_positive("v"), 1)
  eq(df:count_negative("v"), 1)
  df:close()
end)

test("text and sign count helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_blank", "count_empty_string",
      "count_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  for _, method in ipairs({ "count_positive", "count_negative" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:count_blank("name") end)
  eq(ok, false, "closed count_blank accepted")
  truthy(tostring(err):find("closed", 1, true), "closed count_blank error")
end)

test("additional count helpers report zero, parity, and blanks", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s,v\n\"\",-2\n ,0\nabc,3\n,\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_not_blank("s"), 1)
  eq(df:count_non_negative("v"), 2)
  eq(df:count_zero("v"), 1)
  eq(df:count_even("v"), 2)
  eq(df:count_odd("v"), 1)
  df:close()
end)

test("additional count helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:count_not_blank("score") end)
  eq(ok, false, "count_not_blank accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "count_not_blank dtype error: " .. tostring(err))
  for _, method in ipairs({ "count_non_negative", "count_zero" }) do
    ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "count_even", "count_odd" }) do
    ok, err = pcall(function() float[method](float, "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  ok, err = pcall(function() df:count_zero("score") end)
  eq(ok, false, "closed count_zero accepted")
  truthy(tostring(err):find("closed", 1, true), "closed count_zero error")
end)

test("string count helpers count literals, prefixes, and regexes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nana\nbia\ncaio\na1\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_contains("s", "a"), 4)
  eq(df:count_starts_with("s", "a"), 2)
  eq(df:count_ends_with("s", "a"), 2)
  eq(df:count_regex("s", "^a"), 2)
  eq(df:count_alpha("s"), 3)
  df:close()
end)

test("string count helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_contains", "count_starts_with",
      "count_ends_with" }) do
    local ok, err = pcall(function() df[method](df, "score", "a") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " literal error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:count_regex("name", "") end)
  eq(ok, false, "count_regex accepted an empty pattern")
  truthy(tostring(err):find("non-empty string", 1, true),
    "count_regex pattern error: " .. tostring(err))
  ok, err = pcall(function() df:count_regex("name", "[") end)
  eq(ok, false, "count_regex accepted an invalid pattern")
  truthy(tostring(err):find("regex", 1, true),
    "count_regex invalid pattern error: " .. tostring(err))
  ok, err = pcall(function() df:count_alpha("score") end)
  eq(ok, false, "count_alpha accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "count_alpha dtype error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:count_alpha("name") end)
  eq(ok, false, "closed count_alpha accepted")
  truthy(tostring(err):find("closed", 1, true), "closed count_alpha error")
end)

test("case and digit count helpers count string classes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nABC\nabc\nA1\n123\naBc\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_uppercase("s"), 2)
  eq(df:count_lowercase("s"), 1)
  eq(df:count_has_uppercase("s"), 3)
  eq(df:count_has_lowercase("s"), 2)
  eq(df:count_has_digit("s"), 2)
  df:close()
end)

test("case and digit count helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_uppercase", "count_lowercase",
      "count_has_uppercase", "count_has_lowercase", "count_has_digit" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:count_uppercase("name") end)
  eq(ok, false, "closed count_uppercase accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed count_uppercase error")
end)

test("format count helpers count numeric and identifier shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n-123\n1.5\nabc\ndeadBEEF\n" ..
    "123e4567-e89b-12d3-a456-426614174000\na@b.com\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_integer_string("s"), 1)
  eq(df:count_decimal_string("s"), 2)
  eq(df:count_hex_string("s"), 2)
  eq(df:count_uuid("s"), 1)
  eq(df:count_email("s"), 1)
  df:close()
end)

test("format count helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_integer_string", "count_decimal_string",
      "count_hex_string", "count_uuid", "count_email" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:count_email("name") end)
  eq(ok, false, "closed count_email accepted")
  truthy(tostring(err):find("closed", 1, true), "closed count_email error")
end)

test("shape count helpers count network and temporal shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n192.168.0.1\nhttps://example.com/x\n2024-01-02\n" ..
    "03:04\n2024-01-02 03:04:05\nnope\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_ipv4("s"), 1)
  eq(df:count_url("s"), 1)
  eq(df:count_date_string("s"), 1)
  eq(df:count_time_string("s"), 1)
  eq(df:count_datetime_string("s"), 1)
  df:close()
end)

test("shape count helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_ipv4", "count_url", "count_date_string",
      "count_time_string", "count_datetime_string" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:count_ipv4("name") end)
  eq(ok, false, "closed count_ipv4 accepted")
  truthy(tostring(err):find("closed", 1, true), "closed count_ipv4 error")
end)

test("has helpers report blanks, duplicates, and constant columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s,c\n\"\",1\n ,1\nabc,2\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:has_blank("s"), true)
  eq(df:has_empty_string("s"), true)
  eq(df:has_whitespace("s"), true)
  eq(df:has_duplicates(), false)
  eq(df:has_constant_columns(), false)
  local doubled = df:concat(df)
  eq(doubled:has_duplicates(), true)
  doubled:close()
  local constant = df:select({ "c" }):head(2)
  eq(constant:has_constant_columns(), true)
  constant:close()
  df:close()
end)

test("has helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_blank", "has_empty_string",
      "has_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:has_duplicates() end)
  eq(ok, false, "closed has_duplicates accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed has_duplicates error")
end)

test("numeric has helpers report signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:has_positive("v"), true)
  eq(df:has_negative("v"), true)
  eq(df:has_zero("v"), true)
  eq(df:has_even("v"), true)
  eq(df:has_odd("v"), true)
  df:close()
end)

test("numeric has helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_positive", "has_negative", "has_zero",
      "has_even", "has_odd" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "has_even", "has_odd" }) do
    local ok, err = pcall(function() float[method](float, "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:has_zero("score") end)
  eq(ok, false, "closed has_zero accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_zero error")
end)

test("has format helpers report numeric and identifier shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n-123\n1.5\ndeadBEEF\n" ..
    "123e4567-e89b-12d3-a456-426614174000\na@b.com\nabc\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:has_integer_string("s"), true)
  eq(df:has_decimal_string("s"), true)
  eq(df:has_hex_string("s"), true)
  eq(df:has_uuid("s"), true)
  eq(df:has_email("s"), true)
  df:close()
end)

test("has format helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_integer_string", "has_decimal_string",
      "has_hex_string", "has_uuid", "has_email" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:has_uuid("name") end)
  eq(ok, false, "closed has_uuid accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_uuid error")
end)

test("has shape helpers report network and temporal shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n192.168.0.1\nhttps://example.com/x\n2024-01-02\n" ..
    "03:04\n2024-01-02 03:04:05\nabc\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:has_ipv4("s"), true)
  eq(df:has_url("s"), true)
  eq(df:has_date_string("s"), true)
  eq(df:has_time_string("s"), true)
  eq(df:has_datetime_string("s"), true)
  df:close()
end)

test("has shape helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_ipv4", "has_url", "has_date_string",
      "has_time_string", "has_datetime_string" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:has_ipv4("name") end)
  eq(ok, false, "closed has_ipv4 accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_ipv4 error")
end)

test("whitespace removal helpers strip individual character classes", function()
  local tab = string.char(9)
  local newline = string.char(10)
  local carriage = string.char(13)
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n\"a b\"\n\"a" .. tab .. "b\"\n\"a" .. newline ..
    "b\"\n\"a" .. carriage .. "b\"\n")
  file:close()
  local df = polars.read_csv(path)
  local spaces = df:remove_spaces("s")
  eq(spaces:to_table()[1].remove_spaces, "ab")
  eq(spaces:to_table()[2].remove_spaces, "a" .. tab .. "b")
  spaces:close()
  local tabs = df:remove_tabs("s")
  eq(tabs:to_table()[1].remove_tabs, "a b")
  eq(tabs:to_table()[2].remove_tabs, "ab")
  tabs:close()
  local lines = df:remove_newlines("s")
  eq(lines:to_table()[3].remove_newlines, "ab")
  lines:close()
  local returns = df:remove_carriage_returns("s")
  eq(returns:to_table()[4].remove_carriage_returns, "ab")
  returns:close()
  local all = df:remove_whitespace("s")
  for index = 1, 4 do
    eq(all:to_table()[index].remove_whitespace, "ab")
  end
  all:close()
  df:close()
end)

test("whitespace removal helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_spaces", "remove_tabs",
      "remove_newlines", "remove_carriage_returns", "remove_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:remove_spaces("name") end)
  eq(ok, false, "closed remove_spaces accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed remove_spaces error")
end)

test("any-value string markers combine literals and patterns", function()
  local df = polars.read_csv(fixture)
  local contains = df:contains_any("name", { "an", "io" })
  eq(contains:to_table()[1].contains_any, true)
  eq(contains:to_table()[2].contains_any, false)
  eq(contains:to_table()[3].contains_any, true)
  contains:close()
  local not_contains = df:not_contains_any("name", { "an", "io" })
  eq(not_contains:to_table()[1].not_contains_any, false)
  eq(not_contains:to_table()[2].not_contains_any, true)
  not_contains:close()
  local starts = df:starts_with_any("name", { "a", "e" })
  eq(starts:to_table()[1].starts_with_any, true)
  eq(starts:to_table()[5].starts_with_any, true)
  eq(starts:to_table()[2].starts_with_any, false)
  starts:close()
  local ends = df:ends_with_any("name", { "a", "o" })
  eq(ends:to_table()[1].ends_with_any, true)
  eq(ends:to_table()[3].ends_with_any, true)
  ends:close()
  local like = df:like_any("name", { "a%", "c%" })
  eq(like:to_table()[1].like_any, true)
  eq(like:to_table()[3].like_any, true)
  eq(like:to_table()[2].like_any, false)
  like:close()
  df:close()
end)

test("any-value string markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "contains_any", "not_contains_any",
      "starts_with_any", "ends_with_any", "like_any" }) do
    local ok, err = pcall(function() df[method](df, "score", { "a" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty list of strings", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", { "" }) end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty strings", 1, true),
      method .. " literal error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", { "a", 1 }) end)
    eq(ok, false, method .. " accepted a non-string entry")
    truthy(tostring(err):find("non-empty strings", 1, true),
      method .. " entry error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:contains_any("name", { "a" }, "name")
  end)
  eq(ok, false, "contains_any accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "contains_any collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:like_any("name", { "a%" }) end)
  eq(ok, false, "closed like_any accepted")
  truthy(tostring(err):find("closed", 1, true), "closed like_any error")
end)

test("multi-value string filters keep matching rows", function()
  local df = polars.read_csv(fixture)
  local contains = df:filter_contains_any("name", { "an", "io" })
  eq(contains:shape(), 2)
  contains:close()
  local not_contains = df:filter_not_contains_any("name", { "an", "io" })
  eq(not_contains:shape(), 3)
  not_contains:close()
  local starts = df:filter_starts_with_any("name", { "a", "e" })
  eq(starts:shape(), 2)
  eq(starts:to_table()[1].name, "ana")
  starts:close()
  local ends = df:filter_ends_with_any("name", { "a", "o" })
  eq(ends:shape(), 5)
  ends:close()
  local like = df:filter_like_any("name", { "a%", "c%" })
  eq(like:shape(), 2)
  eq(like:to_table()[2].name, "caio")
  like:close()
  df:close()
end)

test("multi-value string filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_contains_any", "filter_not_contains_any",
      "filter_starts_with_any", "filter_ends_with_any", "filter_like_any" }) do
    local ok, err = pcall(function() df[method](df, "score", { "a" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty list of strings", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", { "" }) end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty strings", 1, true),
      method .. " literal error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_like_any("name", { "a%" }) end)
  eq(ok, false, "closed filter_like_any accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_like_any error")
end)

test("punctuation removal helpers strip individual characters", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\na-b_c.d/e\\f\n")
  file:close()
  local df = polars.read_csv(path)
  local hyphens = df:remove_hyphens("s")
  eq(hyphens:to_table()[1].remove_hyphens, "ab_c.d/e\\f")
  hyphens:close()
  local underscores = df:remove_underscores("s")
  eq(underscores:to_table()[1].remove_underscores, "a-bc.d/e\\f")
  underscores:close()
  local dots = df:remove_dots("s")
  eq(dots:to_table()[1].remove_dots, "a-b_cd/e\\f")
  dots:close()
  local slashes = df:remove_slashes("s")
  eq(slashes:to_table()[1].remove_slashes, "a-b_c.de\\f")
  slashes:close()
  local backslashes = df:remove_backslashes("s")
  eq(backslashes:to_table()[1].remove_backslashes, "a-b_c.d/ef")
  backslashes:close()
  df:close()
end)

test("punctuation removal helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_hyphens", "remove_underscores",
      "remove_dots", "remove_slashes", "remove_backslashes" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:remove_dots("name") end)
  eq(ok, false, "closed remove_dots accepted")
  truthy(tostring(err):find("closed", 1, true), "closed remove_dots error")
end)

test("punctuation removal helpers strip separators and delimiters", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n\"a,b:c;d'e\"\"f(g)h\"\n")
  file:close()
  local df = polars.read_csv(path)
  local commas = df:remove_commas("s")
  eq(commas:to_table()[1].remove_commas, "ab:c;d'e\"f(g)h")
  commas:close()
  local colons = df:remove_colons("s")
  eq(colons:to_table()[1].remove_colons, "a,bc;d'e\"f(g)h")
  colons:close()
  local semicolons = df:remove_semicolons("s")
  eq(semicolons:to_table()[1].remove_semicolons, "a,b:cd'e\"f(g)h")
  semicolons:close()
  local quotes = df:remove_quotes("s")
  eq(quotes:to_table()[1].remove_quotes, "a,b:c;def(g)h")
  quotes:close()
  local parentheses = df:remove_parentheses("s")
  eq(parentheses:to_table()[1].remove_parentheses, "a,b:c;d'e\"fgh")
  parentheses:close()
  df:close()
end)

test("punctuation removal helpers strip delimiters safely", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_commas", "remove_colons",
      "remove_semicolons", "remove_quotes", "remove_parentheses" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:remove_quotes("name") end)
  eq(ok, false, "closed remove_quotes accepted")
  truthy(tostring(err):find("closed", 1, true), "closed remove_quotes error")
end)

test("conditional sum helpers aggregate signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:sum_positive("v"), 7)
  eq(df:sum_negative("v"), -2)
  eq(df:sum_abs("v"), 9)
  eq(df:sum_even("v"), 2)
  eq(df:sum_odd("v"), 3)
  df:close()
end)

test("conditional sum helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "sum_positive", "sum_negative", "sum_abs",
      "sum_even", "sum_odd" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "sum_even", "sum_odd" }) do
    local ok, err = pcall(function() float[method](float, "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:sum_abs("score") end)
  eq(ok, false, "closed sum_abs accepted")
  truthy(tostring(err):find("closed", 1, true), "closed sum_abs error")
end)

test("conditional mean helpers average signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:mean_positive("v"), 3.5)
  eq(df:mean_negative("v"), -2)
  eq(df:mean_abs("v"), 2.25)
  truthy(math.abs(df:mean_even("v") - 2 / 3) < 1e-12,
    "unexpected mean_even")
  eq(df:mean_odd("v"), 3)
  df:close()
end)

test("conditional mean helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "mean_positive", "mean_negative", "mean_abs",
      "mean_even", "mean_odd" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "mean_even", "mean_odd" }) do
    local ok, err = pcall(function() float[method](float, "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:mean_abs("score") end)
  eq(ok, false, "closed mean_abs accepted")
  truthy(tostring(err):find("closed", 1, true), "closed mean_abs error")
end)

test("conditional extrema helpers select signs and absolute values", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:min_positive("v"), 3)
  eq(df:max_positive("v"), 4)
  eq(df:min_negative("v"), -2)
  eq(df:max_negative("v"), -2)
  eq(df:min_abs("v"), 0)
  df:close()
end)

test("conditional extrema helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "min_positive", "max_positive", "min_negative",
      "max_negative", "min_abs" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:min_abs("score") end)
  eq(ok, false, "closed min_abs accepted")
  truthy(tostring(err):find("closed", 1, true), "closed min_abs error")
end)

test("conditional deviation helpers measure signs and magnitudes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n-4\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  local std_positive = df:std_positive("v")
  local var_positive = df:var_positive("v")
  truthy(math.abs(std_positive * std_positive - var_positive) < 1e-12,
    "unexpected positive deviation")
  local std_negative = df:std_negative("v")
  local var_negative = df:var_negative("v")
  truthy(math.abs(std_negative * std_negative - var_negative) < 1e-12,
    "unexpected negative deviation")
  truthy(df:std_abs("v") > 0, "unexpected absolute deviation")
  df:close()
end)

test("conditional deviation helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "std_positive", "var_positive", "std_negative",
      "var_negative", "std_abs" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:std_abs("score") end)
  eq(ok, false, "closed std_abs accepted")
  truthy(tostring(err):find("closed", 1, true), "closed std_abs error")
end)

test("conditional median helpers select signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:median_positive("v"), 3.5)
  eq(df:median_negative("v"), -2)
  eq(df:median_abs("v"), 2.5)
  eq(df:median_even("v"), 0)
  eq(df:median_odd("v"), 3)
  df:close()
end)

test("conditional median helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "median_positive", "median_negative",
      "median_abs", "median_even", "median_odd" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "median_even", "median_odd" }) do
    local ok, err = pcall(function() float[method](float, "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:median_abs("score") end)
  eq(ok, false, "closed median_abs accepted")
  truthy(tostring(err):find("closed", 1, true), "closed median_abs error")
end)

test("grouped conditional sums aggregate signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,-2\na,3\nb,4\nb,5\n")
  file:close()
  local df = polars.read_csv(path)
  local methods = {
    group_sum_positive = "sum_positive",
    group_sum_negative = "sum_negative",
    group_sum_abs = "sum_abs",
    group_sum_even = "sum_even",
    group_sum_odd = "sum_odd",
  }
  local expected = {
    sum_positive = { a = 3, b = 9 },
    sum_negative = { a = -2, b = 0 },
    sum_abs = { a = 5, b = 9 },
    sum_even = { a = -2, b = 4 },
    sum_odd = { a = 3, b = 5 },
  }
  for method, output in pairs(methods) do
    local grouped = df[method](df, "g", "v")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], expected[output][row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped conditional sums reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_sum_positive", "group_sum_negative",
      "group_sum_abs", "group_sum_even", "group_sum_odd" }) do
    local ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "group_sum_even", "group_sum_odd" }) do
    local ok, err = pcall(function() float[method](float, "g", "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:group_sum_abs("team", "score") end)
  eq(ok, false, "closed group_sum_abs accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_sum_abs error")
end)

test("grouped conditional means average signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,-2\na,3\nb,4\nb,5\n")
  file:close()
  local df = polars.read_csv(path)
  local methods = {
    group_mean_positive = "mean_positive",
    group_mean_negative = "mean_negative",
    group_mean_abs = "mean_abs",
    group_mean_even = "mean_even",
    group_mean_odd = "mean_odd",
  }
  local expected = {
    mean_positive = { a = 3, b = 4.5 },
    mean_negative = { a = -2 },
    mean_abs = { a = 2.5, b = 4.5 },
    mean_even = { a = -2, b = 4 },
    mean_odd = { a = 3, b = 5 },
  }
  for method, output in pairs(methods) do
    local grouped = df[method](df, "g", "v")
    for _, row in ipairs(grouped:to_table()) do
      local want = expected[output][row.g]
      if want == nil then
        eq(row[output], polars.null, method .. " for " .. row.g)
      else
        eq(row[output], want, method .. " for " .. row.g)
      end
    end
    grouped:close()
  end
  df:close()
end)

test("grouped conditional means reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_mean_positive", "group_mean_negative",
      "group_mean_abs", "group_mean_even", "group_mean_odd" }) do
    local ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "group_mean_even", "group_mean_odd" }) do
    local ok, err = pcall(function() float[method](float, "g", "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:group_mean_abs("team", "score") end)
  eq(ok, false, "closed group_mean_abs accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_mean_abs error")
end)

test("grouped conditional extrema select signs and magnitudes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,-2\na,3\nb,4\nb,5\n")
  file:close()
  local df = polars.read_csv(path)
  local methods = {
    group_min_positive = "min_positive",
    group_max_positive = "max_positive",
    group_min_negative = "min_negative",
    group_max_negative = "max_negative",
    group_min_abs = "min_abs",
  }
  local expected = {
    min_positive = { a = 3, b = 4 },
    max_positive = { a = 3, b = 5 },
    min_negative = { a = -2 },
    max_negative = { a = -2 },
    min_abs = { a = 2, b = 4 },
  }
  for method, output in pairs(methods) do
    local grouped = df[method](df, "g", "v")
    for _, row in ipairs(grouped:to_table()) do
      local want = expected[output][row.g]
      if want == nil then
        eq(row[output], polars.null, method .. " for " .. row.g)
      else
        eq(row[output], want, method .. " for " .. row.g)
      end
    end
    grouped:close()
  end
  df:close()
end)

test("grouped conditional extrema reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_min_positive", "group_max_positive",
      "group_min_negative", "group_max_negative", "group_min_abs" }) do
    local ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "score", "team") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("collides", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_min_abs("team", "score") end)
  eq(ok, false, "closed group_min_abs accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_min_abs error")
end)

test("grouped conditional medians select signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,-2\na,3\nb,4\nb,5\n")
  file:close()
  local df = polars.read_csv(path)
  local methods = {
    group_median_positive = "median_positive",
    group_median_negative = "median_negative",
    group_median_abs = "median_abs",
    group_median_even = "median_even",
    group_median_odd = "median_odd",
  }
  local expected = {
    median_positive = { a = 3, b = 4.5 },
    median_negative = { a = -2 },
    median_abs = { a = 2.5, b = 4.5 },
    median_even = { a = -2, b = 4 },
    median_odd = { a = 3, b = 5 },
  }
  for method, output in pairs(methods) do
    local grouped = df[method](df, "g", "v")
    for _, row in ipairs(grouped:to_table()) do
      local want = expected[output][row.g]
      if want == nil then
        eq(row[output], polars.null, method .. " for " .. row.g)
      else
        eq(row[output], want, method .. " for " .. row.g)
      end
    end
    grouped:close()
  end
  df:close()
end)

test("grouped conditional medians reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_median_positive", "group_median_negative",
      "group_median_abs", "group_median_even", "group_median_odd" }) do
    local ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "group_median_even", "group_median_odd" }) do
    local ok, err = pcall(function() float[method](float, "g", "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:group_median_abs("team", "score") end)
  eq(ok, false, "closed group_median_abs accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_median_abs error")
end)

test("grouped conditional deviations measure signs and magnitudes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,3\na,5\nb,-2\nb,-4\n")
  file:close()
  local df = polars.read_csv(path)
  local methods = {
    group_std_positive = "std_positive",
    group_var_positive = "var_positive",
    group_std_negative = "std_negative",
    group_var_negative = "var_negative",
    group_std_abs = "std_abs",
  }
  local expected = {
    std_positive = { a = math.sqrt(2) },
    var_positive = { a = 2 },
    std_negative = { b = math.sqrt(2) },
    var_negative = { b = 2 },
    std_abs = { a = math.sqrt(2), b = math.sqrt(2) },
  }
  for method, output in pairs(methods) do
    local grouped = df[method](df, "g", "v")
    for _, row in ipairs(grouped:to_table()) do
      local want = expected[output][row.g]
      if want == nil then
        eq(row[output], polars.null, method .. " for " .. row.g)
      else
        truthy(math.abs(row[output] - want) < 1e-12,
          method .. " for " .. row.g)
      end
    end
    grouped:close()
  end
  df:close()
end)

test("grouped conditional deviations reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_std_positive", "group_var_positive",
      "group_std_negative", "group_var_negative", "group_std_abs" }) do
    local ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_std_abs("team", "score") end)
  eq(ok, false, "closed group_std_abs accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_std_abs error")
end)

test("grouped conditional counts report signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,-2\na,3\nb,0\nb,4\n")
  file:close()
  local df = polars.read_csv(path)
  local methods = {
    group_count_positive = "count_positive",
    group_count_negative = "count_negative",
    group_count_zero = "count_zero",
    group_count_even = "count_even",
    group_count_odd = "count_odd",
  }
  local expected = {
    count_positive = { a = 1, b = 1 },
    count_negative = { a = 1, b = 0 },
    count_zero = { a = 0, b = 1 },
    count_even = { a = 1, b = 2 },
    count_odd = { a = 1, b = 0 },
  }
  for method, output in pairs(methods) do
    local grouped = df[method](df, "g", "v")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], expected[output][row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped conditional counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_positive", "group_count_negative",
      "group_count_zero", "group_count_even", "group_count_odd" }) do
    local ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "group_count_even", "group_count_odd" }) do
    local ok, err = pcall(function() float[method](float, "g", "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:group_count_zero("team", "score") end)
  eq(ok, false, "closed group_count_zero accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_count_zero error")
end)

test("grouped text count helpers count blanks and patterns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,ana\na,\"\"\nb,bia\nb,caio\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "group_count_not_blank", output = "count_not_blank",
      expected = { a = 1, b = 2 } },
    { method = "group_count_contains", output = "count_contains",
      argument = "a", expected = { a = 1, b = 2 } },
    { method = "group_count_starts_with", output = "count_starts_with",
      argument = "a", expected = { a = 1, b = 0 } },
    { method = "group_count_ends_with", output = "count_ends_with",
      argument = "o", expected = { a = 0, b = 1 } },
    { method = "group_count_regex", output = "count_regex",
      argument = "^a", expected = { a = 1, b = 0 } },
  }
  for _, case in ipairs(cases) do
    local grouped
    if case.argument == nil then
      grouped = df[case.method](df, "g", "s")
    else
      grouped = df[case.method](df, "g", "s", case.argument)
    end
    for _, row in ipairs(grouped:to_table()) do
      eq(row[case.output], case.expected[row.g],
        case.method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped text count helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:group_count_not_blank("team", "score") end)
  eq(ok, false, "group_count_not_blank accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "group_count_not_blank dtype error: " .. tostring(err))
  for _, method in ipairs({ "group_count_contains",
      "group_count_starts_with", "group_count_ends_with",
      "group_count_regex" }) do
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " literal error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "score", "a") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:group_count_regex("team", "name", "^a") end)
  eq(ok, false, "closed group_count_regex accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_count_regex error")
end)

test("grouped format counts count numeric and identifier shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,-123\na,1.5\nb,deadBEEF\n" ..
    "b,123e4567-e89b-12d3-a456-426614174000\nc,a@b.com\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_count_integer_string = {
      output = "count_integer_string", a = 1, b = 0, c = 0 },
    group_count_decimal_string = {
      output = "count_decimal_string", a = 2, b = 0, c = 0 },
    group_count_hex_string = {
      output = "count_hex_string", a = 0, b = 1, c = 0 },
    group_count_uuid = {
      output = "count_uuid", a = 0, b = 1, c = 0 },
    group_count_email = {
      output = "count_email", a = 0, b = 0, c = 1 },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped format counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_integer_string",
      "group_count_decimal_string", "group_count_hex_string",
      "group_count_uuid", "group_count_email" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "team") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("collides", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_count_email("team", "name") end)
  eq(ok, false, "closed group_count_email accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_count_email error")
end)

test("grouped shape counts count network and temporal shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,192.168.0.1\na,https://example.com/x\n" ..
    "b,2024-01-02\nb,03:04\nc,2024-01-02 03:04:05\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_count_ipv4 = {
      output = "count_ipv4", a = 1, b = 0, c = 0 },
    group_count_url = {
      output = "count_url", a = 1, b = 0, c = 0 },
    group_count_date_string = {
      output = "count_date_string", a = 0, b = 1, c = 0 },
    group_count_time_string = {
      output = "count_time_string", a = 0, b = 1, c = 0 },
    group_count_datetime_string = {
      output = "count_datetime_string", a = 0, b = 0, c = 1 },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped shape counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_ipv4", "group_count_url",
      "group_count_date_string", "group_count_time_string",
      "group_count_datetime_string" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "team") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("collides", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_count_ipv4("team", "name") end)
  eq(ok, false, "closed group_count_ipv4 accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_count_ipv4 error")
end)

test("grouped case and digit counts classify strings", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,ABC\na,abc\nb,A1\nb,123\nc,aBc\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_count_uppercase = {
      output = "count_uppercase", a = 1, b = 1, c = 0 },
    group_count_lowercase = {
      output = "count_lowercase", a = 1, b = 0, c = 0 },
    group_count_has_uppercase = {
      output = "count_has_uppercase", a = 1, b = 1, c = 1 },
    group_count_has_lowercase = {
      output = "count_has_lowercase", a = 1, b = 0, c = 1 },
    group_count_has_digit = {
      output = "count_has_digit", a = 0, b = 2, c = 0 },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped case and digit counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_uppercase",
      "group_count_lowercase", "group_count_has_uppercase",
      "group_count_has_lowercase", "group_count_has_digit" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "team") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("collides", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_count_uppercase("team", "name") end)
  eq(ok, false, "closed group_count_uppercase accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_count_uppercase error")
end)

test("grouped presence helpers mark signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,-2\na,3\nb,0\nb,4\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_has_positive = {
      output = "has_positive", a = true, b = true },
    group_has_negative = {
      output = "has_negative", a = true, b = false },
    group_has_zero = {
      output = "has_zero", a = false, b = true },
    group_has_even = {
      output = "has_even", a = true, b = true },
    group_has_odd = {
      output = "has_odd", a = true, b = false },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "v")
    eq(grouped:schema()[wants.output], "bool", method .. " dtype")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped presence helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_positive", "group_has_negative",
      "group_has_zero", "group_has_even", "group_has_odd" }) do
    local ok, err = pcall(function() df[method](df, "team", "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,v\na,1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "group_has_even", "group_has_odd" }) do
    local ok, err = pcall(function() float[method](float, "g", "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:group_has_zero("team", "score") end)
  eq(ok, false, "closed group_has_zero accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_has_zero error")
end)

test("grouped text presence marks blanks and patterns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,ana\na,\"\"\nb,bia\nb,caio\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_has_blank = {
      output = "has_blank", a = true, b = false },
    group_has_not_blank = {
      output = "has_not_blank", a = true, b = true },
    group_has_contains = {
      output = "has_contains", argument = "a", a = true, b = true },
    group_has_starts_with = {
      output = "has_starts_with", argument = "a", a = true, b = false },
    group_has_ends_with = {
      output = "has_ends_with", argument = "o", a = false, b = true },
  }
  for method, wants in pairs(expected) do
    local grouped
    if wants.argument == nil then
      grouped = df[method](df, "g", "s")
    else
      grouped = df[method](df, "g", "s", wants.argument)
    end
    eq(grouped:schema()[wants.output], "bool", method .. " dtype")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped text presence rejects invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_blank", "group_has_not_blank" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "group_has_contains",
      "group_has_starts_with", "group_has_ends_with" }) do
    local ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " literal error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "score", "a") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_has_blank("team", "name") end)
  eq(ok, false, "closed group_has_blank accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_has_blank error")
end)

test("grouped format presence marks shapes per group", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,-123\na,1.5\nb,deadBEEF\n" ..
    "b,123e4567-e89b-12d3-a456-426614174000\nc,abc\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_has_regex = {
      output = "has_regex", argument = "^a",
      a = false, b = false, c = true },
    group_has_integer_string = {
      output = "has_integer_string", a = true, b = false, c = false },
    group_has_decimal_string = {
      output = "has_decimal_string", a = true, b = false, c = false },
    group_has_hex_string = {
      output = "has_hex_string", a = false, b = true, c = true },
    group_has_uuid = {
      output = "has_uuid", a = false, b = true, c = false },
  }
  for method, wants in pairs(expected) do
    local grouped
    if wants.argument == nil then
      grouped = df[method](df, "g", "s")
    else
      grouped = df[method](df, "g", "s", wants.argument)
    end
    eq(grouped:schema()[wants.output], "bool", method .. " dtype")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped format presence rejects invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_integer_string",
      "group_has_decimal_string", "group_has_hex_string",
      "group_has_uuid" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:group_has_regex("team", "name", "") end)
  eq(ok, false, "group_has_regex accepted an empty pattern")
  truthy(tostring(err):find("non-empty string", 1, true),
    "group_has_regex pattern error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:group_has_uuid("team", "name") end)
  eq(ok, false, "closed group_has_uuid accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_has_uuid error")
end)

test("grouped network and temporal presence marks shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,192.168.0.1\na,https://example.com/x\n" ..
    "b,2024-01-02\nb,03:04\nc,a@b.com\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_has_email = {
      output = "has_email", a = false, b = false, c = true },
    group_has_ipv4 = {
      output = "has_ipv4", a = true, b = false, c = false },
    group_has_url = {
      output = "has_url", a = true, b = false, c = false },
    group_has_date_string = {
      output = "has_date_string", a = false, b = true, c = false },
    group_has_time_string = {
      output = "has_time_string", a = false, b = true, c = false },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    eq(grouped:schema()[wants.output], "bool", method .. " dtype")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped network and temporal presence reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_email", "group_has_ipv4",
      "group_has_url", "group_has_date_string", "group_has_time_string" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "team") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("collides", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_has_ipv4("team", "name") end)
  eq(ok, false, "closed group_has_ipv4 accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_has_ipv4 error")
end)

test("grouped datetime and case presence marks classes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,ABC\na,abc\nb,A1\nb,123\nc,aBc\n" ..
    "c,2024-01-02 03:04:05\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_has_datetime_string = {
      output = "has_datetime_string", a = false, b = false, c = true },
    group_has_uppercase = {
      output = "has_uppercase", a = true, b = true, c = false },
    group_has_lowercase = {
      output = "has_lowercase", a = true, b = false, c = false },
    group_has_digit = {
      output = "has_digit", a = false, b = true, c = true },
    group_has_alpha = {
      output = "has_alpha", a = true, b = false, c = true },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    eq(grouped:schema()[wants.output], "bool", method .. " dtype")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped datetime and case presence reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_datetime_string",
      "group_has_uppercase", "group_has_lowercase", "group_has_digit",
      "group_has_alpha" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_has_alpha("team", "name") end)
  eq(ok, false, "closed group_has_alpha accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_has_alpha error")
end)

test("grouped empty and alpha counts classify text", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,\"\"\na, \nb,abc\nb,a1\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_count_empty_string = {
      output = "count_empty_string", a = 1, b = 0 },
    group_count_whitespace = {
      output = "count_whitespace", a = 1, b = 0 },
    group_count_alpha = {
      output = "count_alpha", a = 0, b = 1 },
    group_has_empty_string = {
      output = "has_empty_string", a = true, b = false },
    group_has_whitespace = {
      output = "has_whitespace", a = true, b = false },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped empty and alpha counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_empty_string",
      "group_count_whitespace", "group_count_alpha",
      "group_has_empty_string", "group_has_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "team") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("collides", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_count_alpha("team", "name") end)
  eq(ok, false, "closed group_count_alpha accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_count_alpha error")
end)

test("string naming and ASCII markers classify text", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nabc123\nabc_1\nabc-1\nabcDef\nabc def\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "is_alnum", expected = { true, false, false, true, false } },
    { method = "is_printable_ascii",
      expected = { true, true, true, true, true } },
    { method = "is_snake_case",
      expected = { true, true, false, false, false } },
    { method = "is_kebab_case",
      expected = { true, false, true, false, false } },
    { method = "is_camel_case",
      expected = { false, false, false, true, false } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "s")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("string naming and ASCII markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_alnum", "is_printable_ascii",
      "is_snake_case", "is_kebab_case", "is_camel_case" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:is_alnum("name") end)
  eq(ok, false, "closed is_alnum accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_alnum error")
end)

test("string naming markers classify case conventions", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nPascalCase\nUPPER_SNAKE\nUPPER-KEBAB\nTitle Case\n" ..
    "Sentence case\nlower\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "is_pascal_case",
      expected = { true, false, false, false, false, false } },
    { method = "is_upper_snake_case",
      expected = { false, true, false, false, false, false } },
    { method = "is_upper_kebab_case",
      expected = { false, false, true, false, false, false } },
    { method = "is_title_case",
      expected = { false, false, false, true, false, false } },
    { method = "is_sentence_case",
      expected = { false, false, false, false, true, false } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "s")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("string naming markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_pascal_case", "is_upper_snake_case",
      "is_upper_kebab_case", "is_title_case", "is_sentence_case" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "name") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:is_pascal_case("name") end)
  eq(ok, false, "closed is_pascal_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed is_pascal_case error")
end)

test("string naming filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nabc123\nabc_1\nabc-1\nabcDef\nPascalCase\nabc def\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_alnum", rows = 3 },
    { method = "filter_snake_case", rows = 2 },
    { method = "filter_kebab_case", rows = 2 },
    { method = "filter_camel_case", rows = 1 },
    { method = "filter_pascal_case", rows = 1 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("string naming filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_alnum", "filter_snake_case",
      "filter_kebab_case", "filter_camel_case", "filter_pascal_case" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_alnum("name") end)
  eq(ok, false, "closed filter_alnum accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_alnum error")
end)

test("additional naming filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nUPPER_SNAKE\nUPPER-KEBAB\nTitle Case\nSentence case\n" ..
    "abc\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_printable_ascii", rows = 5 },
    { method = "filter_upper_snake_case", rows = 1 },
    { method = "filter_upper_kebab_case", rows = 1 },
    { method = "filter_title_case", rows = 1 },
    { method = "filter_sentence_case", rows = 1 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("additional naming filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_printable_ascii",
      "filter_upper_snake_case", "filter_upper_kebab_case",
      "filter_title_case", "filter_sentence_case" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_title_case("name") end)
  eq(ok, false, "closed filter_title_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_title_case error")
end)

test("grouped naming counts classify conventions", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,abc123\na,abc_1\nb,abc-1\nb,abcDef\n" ..
    "c,PascalCase\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_count_alnum = {
      output = "count_alnum", a = 1, b = 1, c = 1 },
    group_count_snake_case = {
      output = "count_snake_case", a = 2, b = 0, c = 0 },
    group_count_kebab_case = {
      output = "count_kebab_case", a = 1, b = 1, c = 0 },
    group_count_camel_case = {
      output = "count_camel_case", a = 0, b = 1, c = 0 },
    group_count_pascal_case = {
      output = "count_pascal_case", a = 0, b = 0, c = 1 },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped naming counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_alnum", "group_count_snake_case",
      "group_count_kebab_case", "group_count_camel_case",
      "group_count_pascal_case" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "team") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("collides", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_count_alnum("team", "name") end)
  eq(ok, false, "closed group_count_alnum accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_count_alnum error")
end)

test("grouped naming counts classify remaining conventions", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,UPPER_SNAKE\na,UPPER-KEBAB\nb,Title Case\n" ..
    "b,Sentence case\nc,abc\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_count_printable_ascii = {
      output = "count_printable_ascii", a = 2, b = 2, c = 1 },
    group_count_upper_snake_case = {
      output = "count_upper_snake_case", a = 1, b = 0, c = 0 },
    group_count_upper_kebab_case = {
      output = "count_upper_kebab_case", a = 1, b = 0, c = 0 },
    group_count_title_case = {
      output = "count_title_case", a = 0, b = 1, c = 0 },
    group_count_sentence_case = {
      output = "count_sentence_case", a = 0, b = 1, c = 0 },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped naming counts reject invalid remaining arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_printable_ascii",
      "group_count_upper_snake_case", "group_count_upper_kebab_case",
      "group_count_title_case", "group_count_sentence_case" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_count_title_case("team", "name") end)
  eq(ok, false, "closed group_count_title_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_count_title_case error")
end)

test("grouped naming presence marks conventions", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,abc123\na,abc_1\nb,abc-1\nb,abcDef\n" ..
    "c,PascalCase\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_has_alnum = {
      output = "has_alnum", a = true, b = true, c = true },
    group_has_snake_case = {
      output = "has_snake_case", a = true, b = false, c = false },
    group_has_kebab_case = {
      output = "has_kebab_case", a = true, b = true, c = false },
    group_has_camel_case = {
      output = "has_camel_case", a = false, b = true, c = false },
    group_has_pascal_case = {
      output = "has_pascal_case", a = false, b = false, c = true },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    eq(grouped:schema()[wants.output], "bool", method .. " dtype")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped naming presence rejects invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_alnum", "group_has_snake_case",
      "group_has_kebab_case", "group_has_camel_case",
      "group_has_pascal_case" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_has_pascal_case("team", "name") end)
  eq(ok, false, "closed group_has_pascal_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_has_pascal_case error")
end)

test("grouped naming presence marks remaining conventions", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("g,s\na,UPPER_SNAKE\na,UPPER-KEBAB\nb,Title Case\n" ..
    "b,Sentence case\nc,abc\n")
  file:close()
  local df = polars.read_csv(path)
  local expected = {
    group_has_printable_ascii = {
      output = "has_printable_ascii", a = true, b = true, c = true },
    group_has_upper_snake_case = {
      output = "has_upper_snake_case", a = true, b = false, c = false },
    group_has_upper_kebab_case = {
      output = "has_upper_kebab_case", a = true, b = false, c = false },
    group_has_title_case = {
      output = "has_title_case", a = false, b = true, c = false },
    group_has_sentence_case = {
      output = "has_sentence_case", a = false, b = true, c = false },
  }
  for method, wants in pairs(expected) do
    local grouped = df[method](df, "g", "s")
    eq(grouped:schema()[wants.output], "bool", method .. " dtype")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[wants.output], wants[row.g], method .. " for " .. row.g)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped naming presence rejects invalid remaining arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_printable_ascii",
      "group_has_upper_snake_case", "group_has_upper_kebab_case",
      "group_has_title_case", "group_has_sentence_case" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:group_has_title_case("team", "name") end)
  eq(ok, false, "closed group_has_title_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed group_has_title_case error")
end)

test("column name transforms prefix, suffix, strip, and replace", function()
  local df = polars.read_csv(fixture)
  local prefixed = df:prefix_columns("x_")
  eq(table.concat(prefixed:columns(), ","), "x_name,x_team,x_score,x_active")
  local restored = prefixed:strip_column_prefix("x_")
  eq(table.concat(restored:columns(), ","), "name,team,score,active")
  restored:close()
  prefixed:close()
  local suffixed = df:suffix_columns("_x")
  eq(table.concat(suffixed:columns(), ","),
    "name_x,team_x,score_x,active_x")
  local trimmed = suffixed:strip_column_suffix("_x")
  eq(table.concat(trimmed:columns(), ","), "name,team,score,active")
  trimmed:close()
  suffixed:close()
  local replaced = df:replace_column_names("a", "A")
  eq(table.concat(replaced:columns(), ","), "nAme,teAm,score,Active")
  replaced:close()
  df:close()
end)

test("column name transforms reject invalid arguments and collisions", function()
  local df = polars.read_csv(fixture)
  local calls = {
    { "prefix_columns", "" },
    { "suffix_columns", "" },
    { "strip_column_prefix", "" },
    { "strip_column_suffix", "" },
    { "replace_column_names", "" },
  }
  for _, call in ipairs(calls) do
    local ok, err = pcall(function() df[call[1]](df, call[2]) end)
    eq(ok, false, call[1] .. " accepted an empty value")
    truthy(tostring(err):find("non-empty string", 1, true),
      call[1] .. " value error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:replace_column_names("name", "team") end)
  eq(ok, false, "replace_column_names accepted a collision")
  truthy(tostring(err):find("duplicate column name", 1, true),
    "replace_column_names collision error: " .. tostring(err))
  ok, err = pcall(function() df:strip_column_prefix("name") end)
  eq(ok, false, "strip_column_prefix accepted an empty result")
  truthy(tostring(err):find("empty column name", 1, true),
    "strip_column_prefix empty error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:prefix_columns("x_") end)
  eq(ok, false, "closed prefix_columns accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed prefix_columns error")
end)

test("column position helpers query, rename, and reorder columns", function()
  local df = polars.read_csv(fixture)
  eq(df:has_column("score"), true)
  eq(df:has_column("missing"), false)
  eq(df:column_index("name"), 1)
  eq(df:column_index("score"), 3)
  local renamed = df:rename_column("score", "points")
  eq(table.concat(renamed:columns(), ","), "name,team,points,active")
  renamed:close()
  local front = df:move_column_to_front("active")
  eq(table.concat(front:columns(), ","), "active,name,team,score")
  front:close()
  local back = df:move_column_to_back("name")
  eq(table.concat(back:columns(), ","), "team,score,active,name")
  back:close()
  df:close()
end)

test("column position helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_column", "column_index" }) do
    local ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty name")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:column_index("missing") end)
  eq(ok, false, "column_index accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "column_index unknown error: " .. tostring(err))
  ok, err = pcall(function() df:rename_column("score", "team") end)
  eq(ok, false, "rename_column accepted a collision")
  truthy(tostring(err):find("already exists", 1, true),
    "rename_column collision error: " .. tostring(err))
  ok, err = pcall(function() df:move_column_to_back("missing") end)
  eq(ok, false, "move_column_to_back accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "move_column_to_back unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:move_column_to_front("name") end)
  eq(ok, false, "closed move_column_to_front accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed move_column_to_front error")
end)

test("column ordering helpers move, swap, keep, and reorder", function()
  local df = polars.read_csv(fixture)
  local before = df:move_column_before("active", "team")
  eq(table.concat(before:columns(), ","), "name,active,team,score")
  before:close()
  local after = df:move_column_after("name", "score")
  eq(table.concat(after:columns(), ","), "team,score,name,active")
  after:close()
  local swapped = df:swap_columns("name", "score")
  eq(table.concat(swapped:columns(), ","), "score,team,name,active")
  swapped:close()
  local kept = df:keep_columns({ "score", "name" })
  eq(table.concat(kept:columns(), ","), "score,name")
  kept:close()
  local reordered = df:reorder_columns({ "active", "score", "team", "name" })
  eq(table.concat(reordered:columns(), ","), "active,score,team,name")
  reordered:close()
  df:close()
end)

test("column ordering helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local calls = {
    function() df:move_column_before("missing", "name") end,
    function() df:move_column_after("name", "missing") end,
    function() df:swap_columns("missing", "name") end,
    function() df:keep_columns({ "score", "score" }) end,
    function() df:keep_columns({}) end,
    function() df:reorder_columns({ "name", "score" }) end,
  }
  for index, call in ipairs(calls) do
    local ok = pcall(call)
    eq(ok, false, "ordering call " .. index .. " accepted invalid input")
  end
  local ok, err = pcall(function() df:keep_columns({ "score", "missing" }) end)
  eq(ok, false, "keep_columns accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "keep_columns unknown error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:swap_columns("name", "score") end)
  eq(ok, false, "closed swap_columns accepted")
  truthy(tostring(err):find("closed", 1, true), "closed swap_columns error")
end)

test("column affix helpers list and select matching names", function()
  local df = polars.read_csv(fixture)
  local named = df:rename({
    name = "x_name",
    team = "x_team",
    score = "s_score",
  })
  eq(table.concat(named:columns_with_prefix("x_"), ","), "x_name,x_team")
  eq(table.concat(named:columns_with_suffix("score"), ","), "s_score")
  local keep_prefix = named:keep_columns_by_prefix("x_")
  eq(table.concat(keep_prefix:columns(), ","), "x_name,x_team")
  keep_prefix:close()
  local keep_suffix = named:keep_columns_by_suffix("score")
  eq(table.concat(keep_suffix:columns(), ","), "s_score")
  keep_suffix:close()
  local drop_suffix = named:drop_columns_by_suffix("score")
  eq(table.concat(drop_suffix:columns(), ","), "x_name,x_team,active")
  drop_suffix:close()
  named:close()
  df:close()
end)

test("column affix helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "columns_with_prefix", "columns_with_suffix",
      "drop_columns_by_suffix", "keep_columns_by_prefix",
      "keep_columns_by_suffix" }) do
    local ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty affix")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " affix error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:keep_columns_by_prefix("zz_") end)
  eq(ok, false, "keep_columns_by_prefix accepted no matches")
  truthy(tostring(err):find("non-empty list", 1, true),
    "keep_columns_by_prefix empty error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:columns_with_prefix("x_") end)
  eq(ok, false, "closed columns_with_prefix accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed columns_with_prefix error")
end)

test("column substring and regex helpers select names", function()
  local df = polars.read_csv(fixture)
  eq(table.concat(df:columns_with_substring("am"), ","), "name,team")
  eq(table.concat(df:columns_with_regex("^s"), ","), "score")
  local kept = df:keep_columns_by_substring("am")
  eq(table.concat(kept:columns(), ","), "name,team")
  kept:close()
  local dropped = df:drop_columns_by_substring("am")
  eq(table.concat(dropped:columns(), ","), "score,active")
  dropped:close()
  local matched = df:keep_columns_by_regex("^[ns]")
  eq(table.concat(matched:columns(), ","), "name,score")
  matched:close()
  df:close()
end)

test("column substring and regex helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "columns_with_substring",
      "drop_columns_by_substring", "keep_columns_by_substring",
      "columns_with_regex", "keep_columns_by_regex" }) do
    local ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty value")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:columns_with_regex("[") end)
  eq(ok, false, "columns_with_regex accepted an invalid pattern")
  truthy(tostring(err):find("pattern is invalid", 1, true),
    "columns_with_regex pattern error: " .. tostring(err))
  ok, err = pcall(function() df:keep_columns_by_substring("zz") end)
  eq(ok, false, "keep_columns_by_substring accepted no matches")
  truthy(tostring(err):find("non-empty list", 1, true),
    "keep_columns_by_substring empty error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:columns_with_substring("name") end)
  eq(ok, false, "closed columns_with_substring accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed columns_with_substring error")
end)

test("dtype metadata helpers report and select columns", function()
  local df = polars.read_csv(fixture)
  eq(table.concat(df:columns_with_dtype("numeric"), ","), "score")
  eq(table.concat(df:columns_with_dtype("string"), ","), "name,team")
  eq(df:count_columns_with_dtype("string"), 2)
  eq(df:has_dtype("boolean"), true)
  eq(df:has_dtype("temporal"), false)
  local selected = df:select_columns_with_dtype("numeric")
  eq(table.concat(selected:columns(), ","), "score")
  selected:close()
  local counts = df:dtype_counts()
  eq(counts.str, 2)
  eq(counts.bool, 1)
  eq(counts.i64, 1)
  df:close()
end)

test("dtype metadata helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "columns_with_dtype",
      "count_columns_with_dtype", "has_dtype",
      "select_columns_with_dtype" }) do
    local ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty dtype")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  eq(#df:columns_with_dtype("missing"), 0)
  df:close()
  local ok, err = pcall(function() df:dtype_counts() end)
  eq(ok, false, "closed dtype_counts accepted")
  truthy(tostring(err):find("closed", 1, true), "closed dtype_counts error")
end)

test("null summary helpers count and list columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,\n2,,3\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:total_null_count(), 2)
  eq(df:has_any_nulls(), true)
  eq(df:has_no_nulls(), false)
  eq(table.concat(df:columns_with_nulls(), ","), "b,c")
  eq(table.concat(df:columns_without_nulls(), ","), "a")
  local clean = df:drop_nulls()
  eq(clean:total_null_count(), 0)
  eq(clean:has_any_nulls(), false)
  eq(clean:has_no_nulls(), true)
  eq(#clean:columns_with_nulls(), 0)
  eq(table.concat(clean:columns_without_nulls(), ","), "a,b,c")
  clean:close()
  df:close()
end)

test("null summary helpers reject closed frames", function()
  local df = polars.read_csv(fixture)
  df:close()
  for _, method in ipairs({ "total_null_count", "has_any_nulls",
      "has_no_nulls", "columns_with_nulls", "columns_without_nulls" }) do
    local ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("row null helpers count and filter rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,9\n2,,3\n4,,4\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_rows_with_nulls(), 2)
  eq(df:count_complete_rows(), 1)
  local with_nulls = df:filter_rows_with_nulls()
  eq(with_nulls:shape(), 2)
  with_nulls:close()
  local complete = df:filter_complete_rows()
  eq(complete:shape(), 1)
  eq(complete:to_table()[1].b, "x")
  complete:close()
  local counts = df:row_null_counts()
  eq(counts[1], 0)
  eq(counts[2], 1)
  eq(counts[3], 1)
  df:close()
end)

test("row null helpers reject closed frames", function()
  local df = polars.read_csv(fixture)
  df:close()
  for _, method in ipairs({ "count_rows_with_nulls",
      "count_complete_rows", "filter_rows_with_nulls",
      "filter_complete_rows", "row_null_counts" }) do
    local ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("row null index helpers inspect individual rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,9\n2,,3\n4,,4\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:row_null_count(1), 0)
  eq(df:row_null_count(2), 1)
  eq(df:row_has_null(2), true)
  eq(df:row_has_null(1), false)
  eq(df:row_is_complete(1), true)
  eq(df:row_is_complete(3), false)
  eq(df:first_null_row(), 2)
  eq(df:last_null_row(), 3)
  local clean = df:filter_complete_rows()
  eq(clean:first_null_row(), polars.null)
  eq(clean:last_null_row(), polars.null)
  clean:close()
  df:close()
end)

test("row null index helpers reject invalid indexes", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "row_null_count", "row_has_null",
      "row_is_complete" }) do
    for _, index in ipairs({ 0, 6, 1.5 }) do
      local ok, err = pcall(function() df[method](df, index) end)
      eq(ok, false, method .. " accepted index " .. index)
      truthy(tostring(err):find("between 1 and 5", 1, true),
        method .. " range error: " .. tostring(err))
    end
  end
  df:close()
  for _, method in ipairs({ "first_null_row", "last_null_row" }) do
    local ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("row completeness helpers list complete and null rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,9\n2,,3\n4,5,6\n7,,8\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:first_complete_row(), 1)
  eq(df:last_complete_row(), 3)
  eq(table.concat(df:null_row_indices(), ","), "2,4")
  eq(table.concat(df:complete_row_indices(), ","), "1,3")
  eq(df:has_complete_rows(), true)
  local with_nulls = df:filter_rows_with_nulls()
  eq(with_nulls:first_complete_row(), polars.null)
  eq(with_nulls:last_complete_row(), polars.null)
  eq(with_nulls:has_complete_rows(), false)
  eq(#with_nulls:complete_row_indices(), 0)
  with_nulls:close()
  df:close()
end)

test("row completeness helpers reject closed frames", function()
  local df = polars.read_csv(fixture)
  df:close()
  for _, method in ipairs({ "first_complete_row", "last_complete_row",
      "null_row_indices", "complete_row_indices", "has_complete_rows" }) do
    local ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("null cell helpers locate nulls by row and column", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,9\n2,,3\n4,5,6\n7,,8\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:null_cell_at("b", 1), false)
  eq(df:null_cell_at("b", 2), true)
  eq(table.concat(df:null_columns_in_row(2), ","), "b")
  eq(table.concat(df:null_columns_in_row(1), ","), "")
  local cells = df:null_cell_indices()
  eq(#cells, 2)
  eq(cells[1].row, 2)
  eq(cells[1].column, "b")
  eq(cells[2].row, 4)
  eq(cells[2].column, "b")
  local first = df:first_null_cell()
  eq(first.row, 2)
  eq(first.column, "b")
  local last = df:last_null_cell()
  eq(last.row, 4)
  eq(last.column, "b")
  local clean = df:filter_complete_rows()
  eq(clean:first_null_cell(), polars.null)
  eq(clean:last_null_cell(), polars.null)
  eq(#clean:null_cell_indices(), 0)
  clean:close()
  df:close()
end)

test("null cell helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:null_cell_at("missing", 1) end)
  eq(ok, false, "null_cell_at accepted an unknown column")
  truthy(tostring(err):find("is not a column", 1, true),
    "null_cell_at column error: " .. tostring(err))
  for _, method in ipairs({ "null_cell_at", "null_columns_in_row" }) do
    local args = method == "null_cell_at" and { "name", 0 } or { 0 }
    ok, err = pcall(function() df[method](df, unpack(args)) end)
    eq(ok, false, method .. " accepted an invalid row")
    truthy(tostring(err):find("between 1 and 5", 1, true),
      method .. " row error: " .. tostring(err))
  end
  df:close()
  for _, method in ipairs({ "null_cell_indices", "first_null_cell",
      "last_null_cell" }) do
    ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("cell completeness helpers measure fractions and positions", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,9\n2,,3\n4,5,6\n7,,8\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:complete_cell_count(), 10)
  truthy(math.abs(df:null_cell_fraction() - 2 / 12) < 1e-12,
    "unexpected null_cell_fraction")
  truthy(math.abs(df:complete_cell_fraction() - 10 / 12) < 1e-12,
    "unexpected complete_cell_fraction")
  eq(table.concat(df:null_positions_in_column("b"), ","), "2,4")
  eq(table.concat(df:complete_positions_in_column("b"), ","), "1,3")
  local with_nulls = df:filter_rows_with_nulls()
  local empty = with_nulls:filter_complete_rows()
  with_nulls:close()
  eq(empty:complete_cell_count(), 0)
  eq(empty:null_cell_fraction(), 0)
  eq(empty:complete_cell_fraction(), 0)
  empty:close()
  df:close()
end)

test("cell completeness helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "null_positions_in_column",
      "complete_positions_in_column" }) do
    local ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  for _, method in ipairs({ "complete_cell_count", "null_cell_fraction",
      "complete_cell_fraction" }) do
    local ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("column null helpers count and locate positions", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,9\n2,,3\n4,5,6\n7,,8\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:column_null_count("b"), 2)
  eq(df:column_complete_count("b"), 2)
  eq(df:first_null_position("b"), 2)
  eq(df:last_null_position("b"), 4)
  eq(df:first_complete_position("b"), 1)
  eq(df:column_null_count("a"), 0)
  eq(df:column_complete_count("a"), 4)
  eq(df:first_null_position("a"), polars.null)
  eq(df:last_null_position("a"), polars.null)
  eq(df:first_complete_position("a"), 1)
  df:close()
end)

test("column null helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "column_null_count",
      "column_complete_count", "first_null_position",
      "last_null_position", "first_complete_position" }) do
    local ok, err = pcall(function() df[method](df, "") end)
    eq(ok, false, method .. " accepted an empty column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  for _, method in ipairs({ "column_null_count", "first_null_position" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("column completeness helpers classify null columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,,x\n2,,y\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:last_complete_position("a"), 2)
  eq(df:last_complete_position("b"), polars.null)
  eq(df:is_column_complete("a"), true)
  eq(df:is_column_complete("b"), false)
  eq(df:is_column_all_null("b"), true)
  eq(df:is_column_all_null("a"), false)
  eq(df:first_all_null_column(), "b")
  eq(df:last_all_null_column(), "b")
  local clean = df:drop_all_null_columns()
  eq(clean:is_column_all_null("a"), false)
  eq(clean:first_all_null_column(), polars.null)
  eq(clean:last_all_null_column(), polars.null)
  clean:close()
  df:close()
end)

test("column completeness helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "last_complete_position",
      "is_column_complete", "is_column_all_null" }) do
    local ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  for _, method in ipairs({ "first_all_null_column",
      "last_all_null_column" }) do
    local ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("selected-column null helpers count and filter rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,9\n2,,3\n4,,6\n7,5,8\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_rows_with_nulls_in({ "b" }), 2)
  eq(df:count_complete_rows_in({ "b" }), 2)
  local partial = df:filter_rows_with_nulls_in({ "b" })
  eq(partial:shape(), 2)
  partial:close()
  local complete = df:filter_complete_rows_in({ "b" })
  eq(complete:shape(), 2)
  complete:close()
  local counts = df:row_null_counts_in({ "b", "c" })
  eq(table.concat(counts, ","), "0,1,1,0")
  eq(df:count_rows_with_nulls_in("b"), 2)
  df:close()
end)

test("selected-column null helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_rows_with_nulls_in",
      "filter_complete_rows_in", "count_rows_with_nulls_in",
      "count_complete_rows_in", "row_null_counts_in" }) do
    local ok, err = pcall(function() df[method](df, {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("must not be empty", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, { "score", "missing" }) end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:filter_rows_with_nulls_in({ "score" })
  end)
  eq(ok, false, "closed filter_rows_with_nulls_in accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_rows_with_nulls_in error")
end)

test("selected-column row index helpers inspect nulls", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,9\n2,,3\n4,,6\n7,5,8\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:row_null_count_in({ "b" }, 2), 1)
  eq(df:row_has_null_in({ "b" }, 2), true)
  eq(df:row_is_complete_in({ "b" }, 1), true)
  eq(df:first_null_row_in({ "b" }), 2)
  eq(df:last_null_row_in({ "b" }), 3)
  eq(df:first_null_row_in({ "a" }), polars.null)
  eq(df:last_null_row_in({ "c" }), polars.null)
  df:close()
end)

test("selected-column row index helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "row_null_count_in", "row_has_null_in",
      "row_is_complete_in" }) do
    local ok, err = pcall(function() df[method](df, { "score" }, 0) end)
    eq(ok, false, method .. " accepted an invalid row")
    truthy(tostring(err):find("between 1 and 5", 1, true),
      method .. " row error: " .. tostring(err))
  end
  df:close()
  for _, method in ipairs({ "row_null_count_in", "row_has_null_in",
      "row_is_complete_in" }) do
    local ok, err = pcall(function() df[method](df, { "score" }, 1) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:first_null_row_in({ "score" })
  end)
  eq(ok, false, "closed first_null_row_in accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed first_null_row_in error")
end)

test("selected-column completeness helpers list complete rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c\n1,x,9\n2,,3\n4,,6\n7,5,8\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:first_complete_row_in({ "b" }), 1)
  eq(df:last_complete_row_in({ "b" }), 4)
  eq(table.concat(df:null_row_indices_in({ "b" }), ","), "2,3")
  eq(table.concat(df:complete_row_indices_in({ "b" }), ","), "1,4")
  eq(df:has_complete_rows_in({ "b" }), true)
  local partial = df:filter_rows_with_nulls_in({ "b" })
  eq(partial:first_complete_row_in({ "b" }), polars.null)
  eq(partial:last_complete_row_in({ "b" }), polars.null)
  eq(partial:has_complete_rows_in({ "b" }), false)
  eq(#partial:complete_row_indices_in({ "b" }), 0)
  partial:close()
  df:close()
end)

test("selected-column completeness helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "first_complete_row_in",
      "last_complete_row_in", "null_row_indices_in",
      "complete_row_indices_in", "has_complete_rows_in" }) do
    local ok, err = pcall(function() df[method](df, {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("must not be empty", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  df:close()
  for _, method in ipairs({ "first_complete_row_in",
      "last_complete_row_in", "null_row_indices_in",
      "complete_row_indices_in", "has_complete_rows_in" }) do
    local ok, err = pcall(function()
      df[method](df, { "score" })
    end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("string position and character helpers inspect boundaries", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n\"abca\"\n\"  hi  \"\n")
  file:close()
  local df = polars.read_csv(path)
  local first = df:first_char("s")
  eq(first:to_table()[1].first_char, "a")
  eq(first:to_table()[2].first_char, " ")
  first:close()
  local last = df:last_char("s")
  eq(last:to_table()[1].last_char, "a")
  eq(last:to_table()[2].last_char, " ")
  last:close()
  local from_end = df:char_at_from_end("s", 3)
  eq(from_end:to_table()[1].char_at_from_end, "b")
  eq(from_end:to_table()[2].char_at_from_end, "i")
  from_end:close()
  local right = df:strpos_from_right("s", "a")
  eq(right:to_table()[1].strpos_from_right, 4)
  eq(right:to_table()[2].strpos_from_right, 0)
  right:close()
  local trimmed = df:trimmed_length("s")
  eq(trimmed:to_table()[1].trimmed_length, 4)
  eq(trimmed:to_table()[2].trimmed_length, 2)
  trimmed:close()
  df:close()
end)

test("string position and character helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:strpos_from_right("name", "") end)
  eq(ok, false, "strpos_from_right accepted an empty needle")
  truthy(tostring(err):find("non-empty string", 1, true),
    "strpos_from_right needle error: " .. tostring(err))
  for _, method in ipairs({ "first_char", "last_char", "trimmed_length" }) do
    ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, index in ipairs({ 0, -1, 1.5 }) do
    ok, err = pcall(function() df:char_at_from_end("name", index) end)
    eq(ok, false, "char_at_from_end accepted index " .. index)
    truthy(tostring(err):find("positive integer", 1, true),
      "char_at_from_end index error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:first_char("name") end)
  eq(ok, false, "closed first_char accepted")
  truthy(tostring(err):find("closed", 1, true), "closed first_char error")
end)

test("numeric scale helpers convert percentages and basis points", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "to_percent", value = 1000 },
    { method = "to_permille", value = 10000 },
    { method = "to_basis_points", value = 100000 },
    { method = "from_percent", value = 0.1 },
    { method = "from_basis_points", value = 0.001 },
  }
  for _, case in ipairs(cases) do
    local scaled = df[case.method](df, "score")
    eq(scaled:to_table()[1][case.method], case.value, case.method)
    scaled:close()
  end
  local named = df:to_percent("score", "pct")
  eq(named:to_table()[1].pct, 1000)
  named:close()
  df:close()
end)

test("numeric scale helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "to_percent", "to_permille",
      "to_basis_points", "from_percent", "from_basis_points" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:to_percent("score") end)
  eq(ok, false, "closed to_percent accepted")
  truthy(tostring(err):find("closed", 1, true), "closed to_percent error")
end)

test("share helpers express values relative to the column total", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "fraction_of_total", factor = 1 },
    { method = "percent_of_total", factor = 100 },
    { method = "permille_of_total", factor = 1000 },
    { method = "basis_points_of_total", factor = 10000 },
  }
  for _, case in ipairs(cases) do
    local shared = df[case.method](df, "score")
    local value = shared:to_table()[1][case.method]
    truthy(math.abs(value - 10 * case.factor / 43) < 1e-12,
      case.method .. " value")
    shared:close()
  end
  local millis = df:from_permille("score")
  eq(millis:to_table()[1].from_permille, 0.01)
  millis:close()
  local zeros = df:multiply("score", 0)
  local fractions = zeros:fraction_of_total("multiply")
  eq(fractions:to_table()[1].fraction_of_total, polars.null)
  fractions:close()
  zeros:close()
  df:close()
end)

test("share helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "from_permille", "fraction_of_total",
      "percent_of_total", "permille_of_total",
      "basis_points_of_total" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:fraction_of_total("score") end)
  eq(ok, false, "closed fraction_of_total accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed fraction_of_total error")
end)

test("cumulative share helpers track running totals", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "cum_fraction", factor = 1 },
    { method = "cum_percent", factor = 100 },
    { method = "cum_permille", factor = 1000 },
    { method = "cum_basis_points", factor = 10000 },
  }
  for _, case in ipairs(cases) do
    local shared = df[case.method](df, "score")
    local rows = shared:to_table()
    truthy(math.abs(rows[1][case.method] - 10 * case.factor / 43) < 1e-9,
      case.method .. " first row")
    truthy(math.abs(rows[2][case.method] - 17 * case.factor / 43) < 1e-9,
      case.method .. " second row")
    truthy(math.abs(rows[5][case.method] - case.factor) < 1e-9,
      case.method .. " final row")
    shared:close()
  end
  local remaining = df:cum_remaining_fraction("score")
  local rows = remaining:to_table()
  truthy(math.abs(rows[1].cum_remaining_fraction - 33 / 43) < 1e-12,
    "unexpected first remaining fraction")
  eq(rows[5].cum_remaining_fraction, 0)
  remaining:close()
  df:close()
end)

test("cumulative share helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "cum_fraction", "cum_percent", "cum_permille",
      "cum_basis_points", "cum_remaining_fraction" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local zeros = df:multiply("score", 0)
  for _, method in ipairs({ "cum_fraction", "cum_percent", "cum_permille",
      "cum_basis_points", "cum_remaining_fraction" }) do
    local ok, err = pcall(function() zeros[method](zeros, "multiply") end)
    eq(ok, false, method .. " accepted a zero total")
    truthy(tostring(err):find("non-zero", 1, true),
      method .. " zero error: " .. tostring(err))
  end
  zeros:close()
  df:close()
  local ok, err = pcall(function() df:cum_fraction("score") end)
  eq(ok, false, "closed cum_fraction accepted")
  truthy(tostring(err):find("closed", 1, true), "closed cum_fraction error")
end)

test("complementary numeric filters select non-signs and parity", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  local not_positive = df:filter_not_positive("v")
  eq(not_positive:shape(), 2)
  eq(not_positive:to_table()[1].v, -2)
  not_positive:close()
  local not_negative = df:filter_not_negative("v")
  eq(not_negative:shape(), 3)
  eq(not_negative:to_table()[1].v, 0)
  not_negative:close()
  local not_zero = df:filter_not_zero("v")
  eq(not_zero:shape(), 3)
  eq(not_zero:to_table()[1].v, -2)
  not_zero:close()
  local not_even = df:filter_not_even("v")
  eq(not_even:shape(), 1)
  eq(not_even:to_table()[1].v, 3)
  not_even:close()
  local not_odd = df:filter_not_odd("v")
  eq(not_odd:shape(), 3)
  eq(not_odd:to_table()[1].v, -2)
  not_odd:close()
  df:close()
end)

test("complementary numeric filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_positive", "filter_not_negative",
      "filter_not_zero", "filter_not_even", "filter_not_odd" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "filter_not_even", "filter_not_odd" }) do
    local ok, err = pcall(function() float[method](float, "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:filter_not_zero("score") end)
  eq(ok, false, "closed filter_not_zero accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_not_zero error")
end)

test("complementary numeric markers classify values", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "is_not_positive", expected = { true, true, false, false } },
    { method = "is_not_negative",
      expected = { false, true, true, true } },
    { method = "is_not_zero", expected = { true, false, true, true } },
    { method = "is_not_even", expected = { false, false, true, false } },
    { method = "is_not_odd", expected = { true, true, false, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "v")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("complementary numeric markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_not_positive", "is_not_negative",
      "is_not_zero", "is_not_even", "is_not_odd" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n1.5\n")
  file:close()
  local float = polars.read_csv(path)
  for _, method in ipairs({ "is_not_even", "is_not_odd" }) do
    local ok, err = pcall(function() float[method](float, "v") end)
    eq(ok, false, method .. " accepted a float column")
    truthy(tostring(err):find("integer dtype", 1, true),
      method .. " integer error: " .. tostring(err))
  end
  float:close()
  df:close()
  local ok, err = pcall(function() df:is_not_zero("score") end)
  eq(ok, false, "closed is_not_zero accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_not_zero error")
end)

test("numeric equality and range markers classify values", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "is_equal", args = { 3 },
      expected = { false, false, true, false } },
    { method = "is_not_equal", args = { 3 },
      expected = { true, true, false, true } },
    { method = "is_not_below", args = { 3 },
      expected = { false, false, true, true } },
    { method = "is_not_above", args = { 3 },
      expected = { true, true, true, false } },
    { method = "is_not_between", args = { 0, 3 },
      expected = { true, false, false, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "v", unpack(case.args))
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("numeric equality and range markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_equal", "is_not_equal", "is_not_below",
      "is_not_above", "is_not_between" }) do
    local args = method == "is_not_between" and { 0, 10 } or { 3 }
    local ok, err = pcall(function()
      df[method](df, "name", unpack(args))
    end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:is_not_between("score", 10, 0)
  end)
  eq(ok, false, "is_not_between accepted inverted bounds")
  truthy(tostring(err):find("must not exceed", 1, true),
    "is_not_between range error: " .. tostring(err))
  ok, err = pcall(function() df:is_equal("score", 0 / 0) end)
  eq(ok, false, "is_equal accepted NaN")
  truthy(tostring(err):find("finite number", 1, true),
    "is_equal threshold error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:is_not_zero("score") end)
  eq(ok, false, "closed is_not_zero accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_not_zero error")
end)

test("generic equality and boolean markers classify values", function()
  local df = polars.read_csv(fixture)
  local excluded = df:is_not_in("name", { "ana", "bia" })
  eq(excluded:to_table()[1].is_not_in, false)
  eq(excluded:to_table()[2].is_not_in, false)
  eq(excluded:to_table()[3].is_not_in, true)
  excluded:close()
  local equal = df:equals("name", "ana")
  eq(equal:to_table()[1].equals, true)
  eq(equal:to_table()[2].equals, false)
  equal:close()
  local different = df:not_equals("name", "ana")
  eq(different:to_table()[1].not_equals, false)
  eq(different:to_table()[2].not_equals, true)
  different:close()
  local truths = df:is_true("active")
  local falses = df:is_false("active")
  local truth_rows = truths:to_table()
  local false_rows = falses:to_table()
  for index = 1, 5 do
    eq(truth_rows[index].is_true, not false_rows[index].is_false,
      "boolean marker row " .. index)
  end
  truths:close()
  falses:close()
  df:close()
end)

test("generic equality and boolean markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:is_not_in("name", {}) end)
  eq(ok, false, "is_not_in accepted an empty list")
  truthy(tostring(err):find("must not be empty", 1, true),
    "is_not_in empty error: " .. tostring(err))
  for _, method in ipairs({ "equals", "not_equals" }) do
    ok, err = pcall(function() df[method](df, "missing", "x") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", 0 / 0) end)
    eq(ok, false, method .. " accepted NaN")
    truthy(tostring(err):find("finite number", 1, true),
      method .. " value error: " .. tostring(err))
  end
  for _, method in ipairs({ "is_true", "is_false" }) do
    ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("bool", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  ok, err = pcall(function() df:equals("name", "ana", "name") end)
  eq(ok, false, "equals accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "equals collision error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:is_true("active") end)
  eq(ok, false, "closed is_true accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_true error")
end)

test("string class filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nABC\nabc\n123\na1\nA B\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_alpha", rows = 2 },
    { method = "filter_digit", rows = 1 },
    { method = "filter_ascii", rows = 5 },
    { method = "filter_uppercase", rows = 2 },
    { method = "filter_lowercase", rows = 2 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("string class filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_alpha", "filter_digit",
      "filter_ascii", "filter_uppercase", "filter_lowercase" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_alpha("name") end)
  eq(ok, false, "closed filter_alpha accepted")
  truthy(tostring(err):find("closed", 1, true), "closed filter_alpha error")
end)

test("complementary string class filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nABC\nabc\n123\na1\nA B\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_not_alpha", rows = 3 },
    { method = "filter_not_digit", rows = 4 },
    { method = "filter_not_ascii", rows = 0 },
    { method = "filter_not_uppercase", rows = 3 },
    { method = "filter_not_lowercase", rows = 3 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("complementary string class filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_alpha", "filter_not_digit",
      "filter_not_ascii", "filter_not_uppercase",
      "filter_not_lowercase" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_not_alpha("name") end)
  eq(ok, false, "closed filter_not_alpha accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_not_alpha error")
end)

test("complementary naming filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nabc123\nabc_1\nabc-1\nabcDef\nPascalCase\nabc def\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_not_alnum", rows = 3 },
    { method = "filter_not_snake_case", rows = 4 },
    { method = "filter_not_kebab_case", rows = 4 },
    { method = "filter_not_camel_case", rows = 5 },
    { method = "filter_not_pascal_case", rows = 5 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("complementary naming filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_alnum", "filter_not_snake_case",
      "filter_not_kebab_case", "filter_not_camel_case",
      "filter_not_pascal_case" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_not_alnum("name") end)
  eq(ok, false, "closed filter_not_alnum accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_not_alnum error")
end)

test("boolean filter helpers handle values and nulls", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("b\ntrue\nfalse\n\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:shape(), 3)
  local truth = df:filter_bool("b", true)
  eq(truth:shape(), 1)
  truth:close()
  local falsity = df:filter_bool("b", false)
  eq(falsity:shape(), 1)
  falsity:close()
  local not_true = df:filter_not_true("b")
  eq(not_true:shape(), 1)
  not_true:close()
  local not_false = df:filter_not_false("b")
  eq(not_false:shape(), 1)
  not_false:close()
  local true_or_null = df:filter_true_or_null("b")
  eq(true_or_null:shape(), 2)
  true_or_null:close()
  local false_or_null = df:filter_false_or_null("b")
  eq(false_or_null:shape(), 2)
  false_or_null:close()
  df:close()
end)

test("boolean filter helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function() df:filter_bool("active", "yes") end)
  eq(ok, false, "filter_bool accepted a non-boolean value")
  truthy(tostring(err):find("must be a boolean", 1, true),
    "filter_bool value error: " .. tostring(err))
  for _, method in ipairs({ "filter_bool", "filter_not_true",
      "filter_not_false", "filter_true_or_null",
      "filter_false_or_null" }) do
    local args = method == "filter_bool" and { "name", true } or { "name" }
    ok, err = pcall(function() df[method](df, unpack(args)) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("bool", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  ok, err = pcall(function() df:filter_true_or_null("active") end)
  eq(ok, false, "closed filter_true_or_null accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_true_or_null error")
end)

test("additional fill_null helpers fill columns by type", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b,c,d\n1,x,true,10\n,,,\n3,z,false,30\n")
  file:close()
  local df = polars.read_csv(path)
  local first = df:fill_null_first({ "a", "b" })
  local rows = first:to_table()
  eq(rows[2].a, 1)
  eq(rows[2].b, "x")
  first:close()
  local last = df:fill_null_last({ "a", "b" })
  rows = last:to_table()
  eq(rows[2].a, 3)
  eq(rows[2].b, "z")
  last:close()
  local zero = df:fill_null_zero({ "a", "d" })
  rows = zero:to_table()
  eq(rows[2].a, 0)
  eq(rows[2].d, 0)
  zero:close()
  local empty = df:fill_null_empty_string({ "b" })
  eq(empty:to_table()[2].b, "")
  empty:close()
  local falsy = df:fill_null_false({ "c" })
  eq(falsy:to_table()[2].c, false)
  falsy:close()
  df:close()
end)

test("additional fill_null helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "fill_null_first", "fill_null_last" }) do
    local ok, err = pcall(function() df[method](df, {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("must not be empty", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  local incompatible = {
    { method = "fill_null_zero", column = "name" },
    { method = "fill_null_empty_string", column = "score" },
    { method = "fill_null_false", column = "name" },
  }
  for _, case in ipairs(incompatible) do
    local ok, err = pcall(function()
      df[case.method](df, case.column)
    end)
    eq(ok, false, case.method .. " accepted an incompatible dtype")
    truthy(tostring(err):find("dtype", 1, true),
      case.method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:fill_null_zero("score") end)
  eq(ok, false, "closed fill_null_zero accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed fill_null_zero error")
end)

test("boolean profile helpers report true and false columns", function()
  local df = polars.read_csv(fixture)
  eq(df:has_true("active"), true)
  eq(df:has_false("active"), true)
  eq(table.concat(df:columns_with_true(), ","), "active")
  eq(table.concat(df:columns_with_false(), ","), "active")
  eq(df:count_boolean_columns(), 1)
  local all_true = df:filter_true("active")
  eq(all_true:has_false("active"), false)
  eq(all_true:has_true("active"), true)
  eq(#all_true:columns_with_false(), 0)
  all_true:close()
  df:close()
end)

test("boolean profile helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_true", "has_false" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("bool", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  for _, method in ipairs({ "columns_with_true", "columns_with_false",
      "count_boolean_columns" }) do
    local ok, err = pcall(function() df[method](df) end)
    eq(ok, false, method .. " accepted a closed frame")
    truthy(tostring(err):find("closed", 1, true),
      method .. " closed error: " .. tostring(err))
  end
end)

test("horizontal boolean helpers combine and count columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\ntrue,true\ntrue,false\nfalse,false\nfalse,true\n")
  file:close()
  local df = polars.read_csv(path)
  local none = df:none_columns({ "a", "b" })
  local rows = none:to_table()
  eq(rows[1].none_columns, false)
  eq(rows[2].none_columns, false)
  eq(rows[3].none_columns, true)
  eq(rows[4].none_columns, false)
  none:close()
  local nand = df:nand_columns({ "a", "b" })
  rows = nand:to_table()
  eq(rows[1].nand_columns, false)
  eq(rows[2].nand_columns, true)
  eq(rows[3].nand_columns, true)
  eq(rows[4].nand_columns, true)
  nand:close()
  local false_count = df:count_false_columns({ "a", "b" })
  eq(false_count:to_table()[1].count_false_columns, 0)
  eq(false_count:to_table()[2].count_false_columns, 1)
  eq(false_count:to_table()[3].count_false_columns, 2)
  false_count:close()
  local null_count = df:count_null_columns({ "a", "b" })
  eq(null_count:to_table()[1].count_null_columns, 0)
  null_count:close()
  local non_null = df:count_non_null_columns({ "a", "b" })
  eq(non_null:to_table()[1].count_non_null_columns, 2)
  non_null:close()
  df:close()
end)

test("horizontal boolean helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "none_columns", "nand_columns",
      "count_false_columns", "count_null_columns",
      "count_non_null_columns" }) do
    local ok, err = pcall(function() df[method](df, { "name" }) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("bool", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, { "active" }, "active") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:none_columns({ "active" }) end)
  eq(ok, false, "closed none_columns accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed none_columns error")
end)

test("horizontal null helpers count and mark selected columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\n1,x\n, y\n,\n")
  file:close()
  local df = polars.read_csv(path)
  local counts = df:null_count_columns({ "a", "b" })
  local rows = counts:to_table()
  eq(rows[1].null_count_columns, 0)
  eq(rows[2].null_count_columns, 1)
  eq(rows[3].null_count_columns, 2)
  counts:close()
  local any_null = df:any_null_columns({ "a", "b" })
  rows = any_null:to_table()
  eq(rows[1].any_null_columns, false)
  eq(rows[2].any_null_columns, true)
  eq(rows[3].any_null_columns, true)
  any_null:close()
  local all_null = df:all_null_columns({ "a", "b" })
  rows = all_null:to_table()
  eq(rows[1].all_null_columns, false)
  eq(rows[2].all_null_columns, false)
  eq(rows[3].all_null_columns, true)
  all_null:close()
  local any_present = df:any_non_null_columns({ "a", "b" })
  rows = any_present:to_table()
  eq(rows[3].any_non_null_columns, false)
  any_present:close()
  local all_present = df:all_non_null_columns({ "a", "b" })
  rows = all_present:to_table()
  eq(rows[1].all_non_null_columns, true)
  eq(rows[2].all_non_null_columns, false)
  all_present:close()
  df:close()
end)

test("horizontal null helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "null_count_columns", "any_null_columns",
      "all_null_columns", "any_non_null_columns",
      "all_non_null_columns" }) do
    local ok, err = pcall(function() df[method](df, {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("must not be empty", 1, true),
      method .. " empty error: " .. tostring(err))
    ok, err = pcall(function()
      df[method](df, { "score" }, "score")
    end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:any_null_columns({ "score" })
  end)
  eq(ok, false, "closed any_null_columns accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed any_null_columns error")
end)

test("temporal component helpers expose subseconds and names", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("t\n2024-01-02 03:04:05.123456\n")
  file:close()
  local df = polars.read_csv(path, { try_parse_dates = true })
  local expected = {
    millisecond = 5123.456,
    microsecond = 5123456,
    nanosecond = 5123456000,
    weekday_name = "Tuesday",
    month_name = "January",
  }
  for method, want in pairs(expected) do
    local extracted = df[method](df, "t")
    if type(want) == "number" then
      truthy(math.abs(extracted:to_table()[1][method] - want) < 1e-6,
        method .. " value")
    else
      eq(extracted:to_table()[1][method], want, method .. " value")
    end
    extracted:close()
  end
  df:close()
end)

test("temporal component helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "millisecond", "microsecond", "nanosecond",
      "weekday_name", "month_name" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("datetime", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("t\n2024-01-02 03:04:05\n")
  file:close()
  local temporal = polars.read_csv(path, { try_parse_dates = true })
  for _, method in ipairs({ "millisecond", "microsecond", "nanosecond",
      "weekday_name", "month_name" }) do
    local ok, err = pcall(function() temporal[method](temporal, "t", "t") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  temporal:close()
  df:close()
  local ok, err = pcall(function() df:month_name("name") end)
  eq(ok, false, "closed month_name accepted")
  truthy(tostring(err):find("closed", 1, true), "closed month_name error")
end)

test("temporal short names and scaled epochs", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("t\n2024-01-02 03:04:05\n")
  file:close()
  local df = polars.read_csv(path, { try_parse_dates = true })
  local expected = {
    weekday_short_name = "Tue",
    month_short_name = "Jan",
    epoch_ms = 1704164645000,
    epoch_us = 1704164645000000,
    epoch_ns = 1704164645000000000,
  }
  for method, want in pairs(expected) do
    local extracted = df[method](df, "t")
    eq(extracted:to_table()[1][method], want, method)
    extracted:close()
  end
  df:close()
end)

test("temporal short names and scaled epochs reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "weekday_short_name", "month_short_name",
      "epoch_ms", "epoch_us", "epoch_ns" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("datetime", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("t\n2024-01-02 03:04:05\n")
  file:close()
  local temporal = polars.read_csv(path, { try_parse_dates = true })
  for _, method in ipairs({ "weekday_short_name", "month_short_name",
      "epoch_ms", "epoch_us", "epoch_ns" }) do
    local ok, err = pcall(function() temporal[method](temporal, "t", "t") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  temporal:close()
  df:close()
  local ok, err = pcall(function() df:epoch_ms("name") end)
  eq(ok, false, "closed epoch_ms accepted")
  truthy(tostring(err):find("closed", 1, true), "closed epoch_ms error")
end)

test("temporal calendar markers classify dates", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("t\n2024-01-02\n2024-01-01\n2024-03-31\n2024-04-01\n")
  file:close()
  local df = polars.read_csv(path, { try_parse_dates = true })
  local cases = {
    { method = "is_weekend", expected = { false, false, true, false } },
    { method = "is_weekday", expected = { true, true, false, true } },
    { method = "is_month_start", expected = { false, true, false, true } },
    { method = "is_year_start", expected = { false, true, false, false } },
    { method = "is_quarter_start",
      expected = { false, true, false, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "t")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("temporal calendar markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_weekend", "is_weekday", "is_month_start",
      "is_year_start", "is_quarter_start" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("datetime", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("t\n2024-01-02\n")
  file:close()
  local temporal = polars.read_csv(path, { try_parse_dates = true })
  for _, method in ipairs({ "is_weekend", "is_weekday", "is_month_start",
      "is_year_start", "is_quarter_start" }) do
    local ok, err = pcall(function() temporal[method](temporal, "t", "t") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  temporal:close()
  df:close()
  local ok, err = pcall(function() df:is_weekend("name") end)
  eq(ok, false, "closed is_weekend accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_weekend error")
end)

test("temporal period-end markers classify dates", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("t\n2024-01-01\n2024-01-31\n2024-03-31\n2024-06-30\n" ..
    "2024-12-31\n")
  file:close()
  local df = polars.read_csv(path, { try_parse_dates = true })
  local cases = {
    { method = "is_week_start",
      expected = { true, false, false, false, false } },
    { method = "is_week_end",
      expected = { false, false, true, true, false } },
    { method = "is_month_end",
      expected = { false, true, true, true, true } },
    { method = "is_year_end",
      expected = { false, false, false, false, true } },
    { method = "is_quarter_end",
      expected = { false, false, true, true, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "t")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("temporal period-end markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_week_start", "is_week_end", "is_month_end",
      "is_year_end", "is_quarter_end" }) do
    local ok, err = pcall(function() df[method](df, "name") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("datetime", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("t\n2024-01-31\n")
  file:close()
  local temporal = polars.read_csv(path, { try_parse_dates = true })
  for _, method in ipairs({ "is_week_start", "is_week_end", "is_month_end",
      "is_year_end", "is_quarter_end" }) do
    local ok, err = pcall(function() temporal[method](temporal, "t", "t") end)
    eq(ok, false, method .. " accepted a colliding marker")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  temporal:close()
  df:close()
  local ok, err = pcall(function() df:is_month_end("name") end)
  eq(ok, false, "closed is_month_end accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed is_month_end error")
end)

test("threshold aggregates sum and average ranges", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:sum_above("v", 2), 7)
  eq(df:sum_below("v", 2), -2)
  eq(df:sum_between("v", 0, 3), 3)
  eq(df:mean_above("v", 2), 3.5)
  eq(df:mean_between("v", 0, 3), 1.5)
  eq(df:sum_above("v", 100), polars.null)
  eq(df:mean_between("v", 100, 200), polars.null)
  df:close()
end)

test("threshold aggregates reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "sum_above", "sum_below", "mean_above" }) do
    local ok, err = pcall(function() df[method](df, "name", 2) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 0 / 0) end)
    eq(ok, false, method .. " accepted NaN")
    truthy(tostring(err):find("finite number", 1, true),
      method .. " threshold error: " .. tostring(err))
  end
  for _, method in ipairs({ "sum_between", "mean_between" }) do
    local ok, err = pcall(function() df[method](df, "name", 0, 3) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 3, 0) end)
    eq(ok, false, method .. " accepted inverted bounds")
    truthy(tostring(err):find("must not exceed", 1, true),
      method .. " range error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:sum_above("score", 2) end)
  eq(ok, false, "closed sum_above accepted")
  truthy(tostring(err):find("closed", 1, true), "closed sum_above error")
end)

test("range count, minimum, and maximum aggregates", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_above("v", 2), 2)
  eq(df:count_below("v", 2), 2)
  eq(df:count_between("v", 0, 3), 2)
  eq(df:min_above("v", 2), 3)
  eq(df:max_between("v", 0, 3), 3)
  eq(df:count_above("v", 100), 0)
  eq(df:count_between("v", 100, 200), 0)
  eq(df:min_above("v", 100), polars.null)
  eq(df:max_between("v", 100, 200), polars.null)
  df:close()
end)

test("range count, minimum, and maximum reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_above", "count_below", "min_above" }) do
    local ok, err = pcall(function() df[method](df, "name", 2) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 0 / 0) end)
    eq(ok, false, method .. " accepted NaN")
    truthy(tostring(err):find("finite number", 1, true),
      method .. " threshold error: " .. tostring(err))
  end
  for _, method in ipairs({ "count_between", "max_between" }) do
    local ok, err = pcall(function() df[method](df, "name", 0, 3) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 3, 0) end)
    eq(ok, false, method .. " accepted inverted bounds")
    truthy(tostring(err):find("must not exceed", 1, true),
      method .. " range error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:count_above("score", 2) end)
  eq(ok, false, "closed count_above accepted")
  truthy(tostring(err):find("closed", 1, true), "closed count_above error")
end)

test("range deviation and median aggregates", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("v\n-2\n0\n3\n4\n")
  file:close()
  local df = polars.read_csv(path)
  truthy(math.abs(df:std_above("v", 2) - math.sqrt(0.5)) < 1e-12)
  truthy(math.abs(df:std_between("v", 0, 3) - math.sqrt(4.5)) < 1e-12)
  truthy(math.abs(df:var_above("v", 2) - 0.5) < 1e-12)
  truthy(math.abs(df:var_between("v", 0, 3) - 4.5) < 1e-12)
  eq(df:median_between("v", 0, 3), 1.5)
  eq(df:std_above("v", 100), polars.null)
  eq(df:var_between("v", 100, 200), polars.null)
  eq(df:median_between("v", 100, 200), polars.null)
  df:close()
end)

test("range deviation and median reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "std_above", "var_above" }) do
    local ok, err = pcall(function() df[method](df, "name", 2) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 0 / 0) end)
    eq(ok, false, method .. " accepted NaN")
    truthy(tostring(err):find("finite number", 1, true),
      method .. " threshold error: " .. tostring(err))
  end
  for _, method in ipairs({ "std_between", "var_between",
      "median_between" }) do
    local ok, err = pcall(function() df[method](df, "name", 0, 3) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("must be numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 3, 0) end)
    eq(ok, false, method .. " accepted inverted bounds")
    truthy(tostring(err):find("must not exceed", 1, true),
      method .. " range error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:std_above("score", 2) end)
  eq(ok, false, "closed std_above accepted")
  truthy(tostring(err):find("closed", 1, true), "closed std_above error")
end)

test("string presence helpers report matching rows", function()
  local df = polars.read_csv(fixture)
  eq(df:has_contains("name", "a"), true)
  eq(df:has_contains("name", "zz"), false)
  eq(df:has_starts_with("name", "a"), true)
  eq(df:has_starts_with("name", "zz"), false)
  eq(df:has_ends_with("name", "a"), true)
  eq(df:has_ends_with("name", "zz"), false)
  eq(df:has_regex_match("name", "^c"), true)
  eq(df:has_regex_match("name", "^zz"), false)
  eq(df:has_like("name", "d%"), true)
  eq(df:has_like("name", "zz%"), false)
  df:close()
end)

test("string presence helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_contains", "has_starts_with",
      "has_ends_with", "has_regex_match", "has_like" }) do
    local ok, err = pcall(function() df[method](df, "score", "a") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty needle")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " needle error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:has_like("name", "a%") end)
  eq(ok, false, "closed has_like accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_like error")
end)

test("complementary string counts report non-matches", function()
  local df = polars.read_csv(fixture)
  eq(df:count_not_contains("name", "zz"), 5)
  eq(df:count_not_contains("name", "a"), 0)
  eq(df:count_not_starts_with("name", "a"), 4)
  eq(df:count_not_ends_with("name", "a"), 1)
  eq(df:count_not_regex("name", "^a"), 4)
  eq(df:count_not_like("name", "a%"), 4)
  df:close()
end)

test("complementary string counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_not_contains", "count_not_starts_with",
      "count_not_ends_with", "count_not_regex", "count_not_like" }) do
    local ok, err = pcall(function() df[method](df, "score", "a") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty needle")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " needle error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:count_not_like("name", "a%") end)
  eq(ok, false, "closed count_not_like accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed count_not_like error")
end)

test("complementary class counts classify string values", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nABC\nabc\n123\na1\nA B\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_not_alpha("s"), 3)
  eq(df:count_not_uppercase("s"), 3)
  eq(df:count_not_lowercase("s"), 3)
  eq(df:count_not_has_uppercase("s"), 3)
  eq(df:count_not_has_digit("s"), 3)
  df:close()
end)

test("complementary class counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_not_alpha", "count_not_uppercase",
      "count_not_lowercase", "count_not_has_uppercase",
      "count_not_has_digit" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:count_not_alpha("name") end)
  eq(ok, false, "closed count_not_alpha accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed count_not_alpha error")
end)

test("complementary class markers classify string values", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nABC\nabc\n123\na1\nA B\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "is_not_alpha", expected = { false, false, true, true, true } },
    { method = "is_not_digit", expected = { true, true, false, true, true } },
    { method = "is_not_alnum", expected = { false, false, false, false, true } },
    { method = "is_not_uppercase",
      expected = { false, true, true, true, false } },
    { method = "is_not_lowercase",
      expected = { true, false, true, false, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "s")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("complementary class markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_not_alpha", "is_not_digit", "is_not_alnum",
      "is_not_uppercase", "is_not_lowercase" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:is_not_alnum("name") end)
  eq(ok, false, "closed is_not_alnum accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed is_not_alnum error")
end)

test("negative format markers classify string shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n123\n1.5\nff\nana@x.com\nabc\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "is_not_integer_string",
      expected = { false, true, true, true, true } },
    { method = "is_not_decimal_string",
      expected = { false, false, true, true, true } },
    { method = "is_not_hex_string",
      expected = { false, true, false, true, false } },
    { method = "is_not_uuid",
      expected = { true, true, true, true, true } },
    { method = "is_not_email",
      expected = { true, true, true, false, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "s")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("negative format markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_not_integer_string",
      "is_not_decimal_string", "is_not_hex_string", "is_not_uuid",
      "is_not_email" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:is_not_uuid("name") end)
  eq(ok, false, "closed is_not_uuid accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_not_uuid error")
end)

test("negative URL/network/time markers classify shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n127.0.0.1\nhttps://x.y\n2024-01-02\n12:30\n" ..
    "2024-01-02 12:30\nabc\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "is_not_ipv4",
      expected = { false, true, true, true, true, true } },
    { method = "is_not_url",
      expected = { true, false, true, true, true, true } },
    { method = "is_not_date_string",
      expected = { true, true, false, true, true, true } },
    { method = "is_not_time_string",
      expected = { true, true, true, false, true, true } },
    { method = "is_not_datetime_string",
      expected = { true, true, true, true, false, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "s")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("negative URL/network/time markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_not_ipv4", "is_not_url",
      "is_not_date_string", "is_not_time_string",
      "is_not_datetime_string" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:is_not_url("name") end)
  eq(ok, false, "closed is_not_url accepted")
  truthy(tostring(err):find("closed", 1, true), "closed is_not_url error")
end)

test("negative naming markers classify string shapes", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nabc_1\nabc-1\nTitle Case\nSentence case\n" ..
    "UPPER_SNAKE\nbad\tvalue\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "is_not_printable_ascii",
      expected = { false, false, false, false, false, true } },
    { method = "is_not_upper_snake_case",
      expected = { true, true, true, true, false, true } },
    { method = "is_not_upper_kebab_case",
      expected = { true, true, true, true, true, true } },
    { method = "is_not_title_case",
      expected = { true, true, false, true, true, true } },
    { method = "is_not_sentence_case",
      expected = { true, true, true, false, true, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "s")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("negative naming markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_not_printable_ascii",
      "is_not_upper_snake_case", "is_not_upper_kebab_case",
      "is_not_title_case", "is_not_sentence_case" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:is_not_title_case("name") end)
  eq(ok, false, "closed is_not_title_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed is_not_title_case error")
end)

test("string format presence helpers report matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n123\n1.5\nff\n123e4567-e89b-12d3-a456-426614174000\n" ..
    "ana@x.com\nabc\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:has_integer_string("s"), true)
  eq(df:has_decimal_string("s"), true)
  eq(df:has_hex_string("s"), true)
  eq(df:has_uuid("s"), true)
  eq(df:has_email("s"), true)
  local path2 = new_temp_path(".csv")
  file = assert(io.open(path2, "w"))
  file:write("s\nxyz\n")
  file:close()
  local plain = polars.read_csv(path2)
  eq(plain:has_integer_string("s"), false)
  eq(plain:has_decimal_string("s"), false)
  eq(plain:has_hex_string("s"), false)
  eq(plain:has_uuid("s"), false)
  eq(plain:has_email("s"), false)
  plain:close()
  df:close()
end)

test("string format presence helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_integer_string", "has_decimal_string",
      "has_hex_string", "has_uuid", "has_email" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:has_email("name") end)
  eq(ok, false, "closed has_email accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_email error")
end)

test("URL/network/time presence helpers report matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n127.0.0.1\nhttps://x.y\n2024-01-02\n12:30\n" ..
    "2024-01-02 12:30\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:has_ipv4("s"), true)
  eq(df:has_url("s"), true)
  eq(df:has_date_string("s"), true)
  eq(df:has_time_string("s"), true)
  eq(df:has_datetime_string("s"), true)
  local path2 = new_temp_path(".csv")
  file = assert(io.open(path2, "w"))
  file:write("s\nxyz\n")
  file:close()
  local plain = polars.read_csv(path2)
  eq(plain:has_ipv4("s"), false)
  eq(plain:has_url("s"), false)
  eq(plain:has_date_string("s"), false)
  eq(plain:has_time_string("s"), false)
  eq(plain:has_datetime_string("s"), false)
  plain:close()
  df:close()
end)

test("URL/network/time presence helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_ipv4", "has_url", "has_date_string",
      "has_time_string", "has_datetime_string" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:has_url("name") end)
  eq(ok, false, "closed has_url accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_url error")
end)

test("string format filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n123\n1.5\nff\n123e4567-e89b-12d3-a456-426614174000\n" ..
    "ana@x.com\nabc\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_integer_string", rows = 1 },
    { method = "filter_decimal_string", rows = 2 },
    { method = "filter_hex_string", rows = 3 },
    { method = "filter_uuid", rows = 1 },
    { method = "filter_email", rows = 1 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("string format filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_integer_string",
      "filter_decimal_string", "filter_hex_string", "filter_uuid",
      "filter_email" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_email("name") end)
  eq(ok, false, "closed filter_email accepted")
  truthy(tostring(err):find("closed", 1, true), "closed filter_email error")
end)

test("URL/network/time filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n127.0.0.1\nhttps://x.y\n2024-01-02\n12:30\n" ..
    "2024-01-02 12:30\nxyz\n")
  file:close()
  local df = polars.read_csv(path)
  for _, method in ipairs({ "filter_ipv4", "filter_url",
      "filter_date_string", "filter_time_string",
      "filter_datetime_string" }) do
    local filtered = df[method](df, "s")
    eq(filtered:shape(), 1, method)
    filtered:close()
  end
  df:close()
end)

test("URL/network/time filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_ipv4", "filter_url",
      "filter_date_string", "filter_time_string",
      "filter_datetime_string" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_ipv4("name") end)
  eq(ok, false, "closed filter_ipv4 accepted")
  truthy(tostring(err):find("closed", 1, true), "closed filter_ipv4 error")
end)

test("negative string format filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n123\n1.5\nff\n123e4567-e89b-12d3-a456-426614174000\n" ..
    "ana@x.com\nxyz\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_not_integer_string", rows = 5 },
    { method = "filter_not_decimal_string", rows = 4 },
    { method = "filter_not_hex_string", rows = 4 },
    { method = "filter_not_uuid", rows = 5 },
    { method = "filter_not_email", rows = 5 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("negative string format filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_integer_string",
      "filter_not_decimal_string", "filter_not_hex_string",
      "filter_not_uuid", "filter_not_email" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_not_email("name") end)
  eq(ok, false, "closed filter_not_email accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_not_email error")
end)

test("negative URL/network/time filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\n127.0.0.1\nhttps://x.y\n2024-01-02\n12:30\n" ..
    "2024-01-02 12:30\nxyz\n")
  file:close()
  local df = polars.read_csv(path)
  for _, method in ipairs({ "filter_not_ipv4", "filter_not_url",
      "filter_not_date_string", "filter_not_time_string",
      "filter_not_datetime_string" }) do
    local filtered = df[method](df, "s")
    eq(filtered:shape(), 5, method)
    filtered:close()
  end
  df:close()
end)

test("negative URL/network/time filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_ipv4", "filter_not_url",
      "filter_not_date_string", "filter_not_time_string",
      "filter_not_datetime_string" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_not_ipv4("name") end)
  eq(ok, false, "closed filter_not_ipv4 accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_not_ipv4 error")
end)

test("negative naming and ASCII filters keep matching rows", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nabc_1\nabc-1\nTitle Case\nSentence case\n" ..
    "UPPER_SNAKE\nbad\tvalue\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_not_printable_ascii", rows = 1 },
    { method = "filter_not_upper_snake_case", rows = 5 },
    { method = "filter_not_upper_kebab_case", rows = 6 },
    { method = "filter_not_title_case", rows = 5 },
    { method = "filter_not_sentence_case", rows = 5 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("negative naming and ASCII filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_printable_ascii",
      "filter_not_upper_snake_case", "filter_not_upper_kebab_case",
      "filter_not_title_case", "filter_not_sentence_case" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_not_title_case("name") end)
  eq(ok, false, "closed filter_not_title_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_not_title_case error")
end)

test("string any/all filters keep matching rows", function()
  local df = polars.read_csv(fixture)
  local not_start = df:filter_not_starts_with_any("name", { "a", "b" })
  eq(not_start:shape(), 3)
  not_start:close()
  local not_end = df:filter_not_ends_with_any("name", { "a" })
  eq(not_end:shape(), 1)
  not_end:close()
  local not_like = df:filter_not_like_any("name", { "a%", "b%" })
  eq(not_like:shape(), 3)
  not_like:close()
  local all = df:filter_contains_all("name", { "a", "i" })
  eq(all:shape(), 2)
  all:close()
  local not_all = df:filter_not_contains_all("name", { "a", "i" })
  eq(not_all:shape(), 3)
  not_all:close()
  df:close()
end)

test("string any/all filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_starts_with_any",
      "filter_not_ends_with_any", "filter_not_like_any",
      "filter_contains_all", "filter_not_contains_all" }) do
    local ok, err = pcall(function() df[method](df, "score", { "a" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty list", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:filter_contains_all("name", { "a" })
  end)
  eq(ok, false, "closed filter_contains_all accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_contains_all error")
end)

test("case-insensitive string filters keep matching rows", function()
  local df = polars.read_csv(fixture)
  local equal = df:filter_eq_ignore_case("name", "ANA")
  eq(equal:shape(), 1)
  eq(equal:to_table()[1].name, "ana")
  equal:close()
  local different = df:filter_ne_ignore_case("name", "ANA")
  eq(different:shape(), 4)
  different:close()
  local contains = df:filter_contains_ignore_case("name", "A")
  eq(contains:shape(), 5)
  contains:close()
  local starts = df:filter_starts_with_ignore_case("name", "A")
  eq(starts:shape(), 1)
  starts:close()
  local ends = df:filter_ends_with_ignore_case("name", "A")
  eq(ends:shape(), 4)
  ends:close()
  df:close()
end)

test("case-insensitive string filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_eq_ignore_case",
      "filter_ne_ignore_case", "filter_contains_ignore_case",
      "filter_starts_with_ignore_case", "filter_ends_with_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "A") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "filter_contains_ignore_case",
      "filter_starts_with_ignore_case", "filter_ends_with_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:filter_eq_ignore_case("name", 1) end)
  eq(ok, false, "filter_eq_ignore_case accepted a number")
  truthy(tostring(err):find("must be a string", 1, true),
    "filter_eq_ignore_case value error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:filter_eq_ignore_case("name", "ana") end)
  eq(ok, false, "closed filter_eq_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_eq_ignore_case error")
end)

test("case-insensitive string counts classify values", function()
  local df = polars.read_csv(fixture)
  eq(df:count_eq_ignore_case("name", "ANA"), 1)
  eq(df:count_ne_ignore_case("name", "ANA"), 4)
  eq(df:count_contains_ignore_case("name", "A"), 5)
  eq(df:count_starts_with_ignore_case("name", "A"), 1)
  eq(df:count_ends_with_ignore_case("name", "A"), 4)
  eq(df:count_eq_ignore_case("name", "ZZZ"), 0)
  df:close()
end)

test("case-insensitive string counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_eq_ignore_case",
      "count_ne_ignore_case", "count_contains_ignore_case",
      "count_starts_with_ignore_case", "count_ends_with_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "A") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "count_contains_ignore_case",
      "count_starts_with_ignore_case", "count_ends_with_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:count_eq_ignore_case("name", 1) end)
  eq(ok, false, "count_eq_ignore_case accepted a number")
  truthy(tostring(err):find("must be a string", 1, true),
    "count_eq_ignore_case value error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:count_eq_ignore_case("name", "ana") end)
  eq(ok, false, "closed count_eq_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed count_eq_ignore_case error")
end)

test("case-insensitive any filters keep matching rows", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "filter_contains_any_ignore_case", values = { "A", "O" },
      rows = 5 },
    { method = "filter_not_contains_any_ignore_case", values = { "A" },
      rows = 0 },
    { method = "filter_starts_with_any_ignore_case", values = { "A", "B" },
      rows = 2 },
    { method = "filter_ends_with_any_ignore_case", values = { "A", "O" },
      rows = 5 },
    { method = "filter_like_any_ignore_case", values = { "C%", "D%" },
      rows = 2 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "name", case.values)
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("case-insensitive any filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_contains_any_ignore_case",
      "filter_not_contains_any_ignore_case",
      "filter_starts_with_any_ignore_case",
      "filter_ends_with_any_ignore_case",
      "filter_like_any_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", { "A" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:filter_contains_any_ignore_case("name", { "A" })
  end)
  eq(ok, false, "closed filter_contains_any_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_contains_any_ignore_case error")
end)

test("case-insensitive all and none filters keep matching rows", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "filter_not_starts_with_any_ignore_case",
      values = { "A", "B" }, rows = 3 },
    { method = "filter_not_ends_with_any_ignore_case",
      values = { "A" }, rows = 1 },
    { method = "filter_not_like_any_ignore_case",
      values = { "C%", "D%" }, rows = 3 },
    { method = "filter_contains_all_ignore_case",
      values = { "A", "I" }, rows = 2 },
    { method = "filter_not_contains_all_ignore_case",
      values = { "A", "I" }, rows = 3 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "name", case.values)
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("case-insensitive all and none filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_starts_with_any_ignore_case",
      "filter_not_ends_with_any_ignore_case",
      "filter_not_like_any_ignore_case",
      "filter_contains_all_ignore_case",
      "filter_not_contains_all_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", { "A" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:filter_contains_all_ignore_case("name", { "A" })
  end)
  eq(ok, false, "closed filter_contains_all_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_contains_all_ignore_case error")
end)

test("case-insensitive string presence helpers report matches", function()
  local df = polars.read_csv(fixture)
  eq(df:has_eq_ignore_case("name", "ANA"), true)
  eq(df:has_eq_ignore_case("name", "ZZZ"), false)
  eq(df:has_ne_ignore_case("name", "ANA"), true)
  eq(df:has_ne_ignore_case("name", "ana"), true)
  eq(df:has_contains_ignore_case("name", "A"), true)
  eq(df:has_contains_ignore_case("name", "ZZ"), false)
  eq(df:has_starts_with_ignore_case("name", "A"), true)
  eq(df:has_starts_with_ignore_case("name", "ZZ"), false)
  eq(df:has_ends_with_ignore_case("name", "A"), true)
  eq(df:has_ends_with_ignore_case("name", "ZZ"), false)
  df:close()
end)

test("case-insensitive string presence helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_eq_ignore_case", "has_ne_ignore_case",
      "has_contains_ignore_case", "has_starts_with_ignore_case",
      "has_ends_with_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "A") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function() df:has_eq_ignore_case("name", 1) end)
  eq(ok, false, "has_eq_ignore_case accepted a number")
  truthy(tostring(err):find("must be a string", 1, true),
    "has_eq_ignore_case value error: " .. tostring(err))
  df:close()
  ok, err = pcall(function() df:has_eq_ignore_case("name", "ana") end)
  eq(ok, false, "closed has_eq_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed has_eq_ignore_case error")
end)

test("case-insensitive negative string counts reported", function()
  local df = polars.read_csv(fixture)
  eq(df:count_not_contains_ignore_case("name", "A"), 0)
  eq(df:count_not_starts_with_ignore_case("name", "A"), 4)
  eq(df:count_not_ends_with_ignore_case("name", "A"), 1)
  eq(df:count_like_ignore_case("name", "A%"), 1)
  eq(df:count_not_like_ignore_case("name", "A%"), 4)
  df:close()
end)

test("case-insensitive negative string counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_not_contains_ignore_case",
      "count_not_starts_with_ignore_case",
      "count_not_ends_with_ignore_case", "count_like_ignore_case",
      "count_not_like_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "A") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:count_like_ignore_case("name", "A%")
  end)
  eq(ok, false, "closed count_like_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed count_like_ignore_case error")
end)

test("case-insensitive negative string presence helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:has_not_contains_ignore_case("name", "A"), false)
  eq(df:has_not_contains_ignore_case("name", "ZZ"), true)
  eq(df:has_not_starts_with_ignore_case("name", "A"), true)
  eq(df:has_not_starts_with_ignore_case("name", "C"), true)
  eq(df:has_not_ends_with_ignore_case("name", "A"), true)
  eq(df:has_not_ends_with_ignore_case("name", "O"), true)
  eq(df:has_like_ignore_case("name", "A%"), true)
  eq(df:has_like_ignore_case("name", "ZZ%"), false)
  eq(df:has_not_like_ignore_case("name", "A%"), true)
  eq(df:has_not_like_ignore_case("name", "%"), false)
  df:close()
end)

test("case-insensitive negative string presence helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_not_contains_ignore_case",
      "has_not_starts_with_ignore_case",
      "has_not_ends_with_ignore_case", "has_like_ignore_case",
      "has_not_like_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "A") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " empty error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:has_like_ignore_case("name", "A%")
  end)
  eq(ok, false, "closed has_like_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed has_like_ignore_case error")
end)

test("case-insensitive any counts report matching rows", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "count_contains_any_ignore_case", values = { "A", "O" },
      rows = 5 },
    { method = "count_not_contains_any_ignore_case", values = { "A" },
      rows = 0 },
    { method = "count_starts_with_any_ignore_case",
      values = { "A", "B" }, rows = 2 },
    { method = "count_ends_with_any_ignore_case", values = { "A", "O" },
      rows = 5 },
    { method = "count_like_any_ignore_case", values = { "C%", "D%" },
      rows = 2 },
  }
  for _, case in ipairs(cases) do
    eq(df[case.method](df, "name", case.values), case.rows, case.method)
  end
  df:close()
end)

test("case-insensitive any counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_contains_any_ignore_case",
      "count_not_contains_any_ignore_case",
      "count_starts_with_any_ignore_case",
      "count_ends_with_any_ignore_case", "count_like_any_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", { "A" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:count_like_any_ignore_case("name", { "A%" })
  end)
  eq(ok, false, "closed count_like_any_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed count_like_any_ignore_case error")
end)

test("string all counts report matching rows", function()
  local df = polars.read_csv(fixture)
  eq(df:count_contains_all("name", { "a", "i" }), 2)
  eq(df:count_not_contains_all("name", { "a", "i" }), 3)
  eq(df:count_contains_all_ignore_case("name", { "A", "I" }), 2)
  eq(df:count_not_contains_all_ignore_case("name", { "A", "I" }), 3)
  eq(df:has_contains_all("name", { "a", "i" }), true)
  eq(df:has_contains_all("name", { "z", "i" }), false)
  df:close()
end)

test("string all counts reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_contains_all",
      "count_not_contains_all", "count_contains_all_ignore_case",
      "count_not_contains_all_ignore_case", "has_contains_all" }) do
    local ok, err = pcall(function() df[method](df, "score", { "a" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:count_contains_all("name", { "a" })
  end)
  eq(ok, false, "closed count_contains_all accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed count_contains_all error")
end)

test("string any-list presence helpers report matching rows", function()
  local df = polars.read_csv(fixture)
  eq(df:has_contains_any("name", { "an", "io" }), true)
  eq(df:has_contains_any("name", { "zz" }), false)
  eq(df:has_not_contains_any("name", { "zz" }), true)
  eq(df:has_not_contains_any("name", { "a" }), false)
  eq(df:has_starts_with_any("name", { "a", "e" }), true)
  eq(df:has_starts_with_any("name", { "zz" }), false)
  eq(df:has_ends_with_any("name", { "a", "o" }), true)
  eq(df:has_ends_with_any("name", { "zz" }), false)
  eq(df:has_like_any("name", { "a%", "c%" }), true)
  eq(df:has_like_any("name", { "zz%" }), false)
  df:close()
end)

test("string any-list presence helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_contains_any", "has_not_contains_any",
      "has_starts_with_any", "has_ends_with_any", "has_like_any" }) do
    local ok, err = pcall(function() df[method](df, "score", { "a" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:has_like_any("name", { "a%" })
  end)
  eq(ok, false, "closed has_like_any accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_like_any error")
end)

test("case-insensitive any-list presence helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:has_contains_any_ignore_case("name", { "A", "O" }), true)
  eq(df:has_contains_any_ignore_case("name", { "ZZ" }), false)
  eq(df:has_not_contains_any_ignore_case("name", { "A" }), false)
  eq(df:has_not_contains_any_ignore_case("name", { "ZZ" }), true)
  eq(df:has_starts_with_any_ignore_case("name", { "A", "B" }), true)
  eq(df:has_starts_with_any_ignore_case("name", { "ZZ" }), false)
  eq(df:has_ends_with_any_ignore_case("name", { "A", "O" }), true)
  eq(df:has_ends_with_any_ignore_case("name", { "ZZ" }), false)
  eq(df:has_like_any_ignore_case("name", { "C%", "D%" }), true)
  eq(df:has_like_any_ignore_case("name", { "ZZ%" }), false)
  df:close()
end)

test("case-insensitive any-list presence reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_contains_any_ignore_case",
      "has_not_contains_any_ignore_case",
      "has_starts_with_any_ignore_case",
      "has_ends_with_any_ignore_case", "has_like_any_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", { "A" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:has_like_any_ignore_case("name", { "A%" })
  end)
  eq(ok, false, "closed has_like_any_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed has_like_any_ignore_case error")
end)

test("case-insensitive column comparison filters", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\nAna,ana\nBia,ana\nana,Bia\nZed,zed\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_eq_column_ignore_case", rows = 2 },
    { method = "filter_ne_column_ignore_case", rows = 2 },
    { method = "filter_less_column_ignore_case", rows = 1 },
    { method = "filter_less_equal_column_ignore_case", rows = 3 },
    { method = "filter_greater_column_ignore_case", rows = 1 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "a", "b")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("case-insensitive column comparison filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_eq_column_ignore_case",
      "filter_ne_column_ignore_case",
      "filter_less_column_ignore_case",
      "filter_less_equal_column_ignore_case",
      "filter_greater_column_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "name") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:filter_eq_column_ignore_case("name", "team")
  end)
  eq(ok, false, "closed filter_eq_column_ignore_case accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_eq_column_ignore_case error")
end)

test("case-insensitive column comparison markers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("a,b\nAna,ana\nBia,ana\nana,Bia\nZed,zed\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "equal_columns_ignore_case",
      expected = { true, false, false, true } },
    { method = "not_equal_columns_ignore_case",
      expected = { false, true, true, false } },
    { method = "less_columns_ignore_case",
      expected = { false, false, true, false } },
    { method = "less_equal_columns_ignore_case",
      expected = { true, false, true, true } },
    { method = "greater_columns_ignore_case",
      expected = { false, true, false, false } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "a", "b")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("case-insensitive column comparison markers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "equal_columns_ignore_case",
      "not_equal_columns_ignore_case",
      "less_columns_ignore_case",
      "less_equal_columns_ignore_case",
      "greater_columns_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "name") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:equal_columns_ignore_case("name", "team", "name")
  end)
  eq(ok, false, "equal_columns_ignore_case accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "equal_columns_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("case-insensitive scalar comparison markers", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "is_equal_ignore_case",
      expected = { true, false, false, false, false } },
    { method = "is_not_equal_ignore_case",
      expected = { false, true, true, true, true } },
    { method = "is_less_ignore_case",
      expected = { false, false, false, false, false } },
    { method = "is_less_equal_ignore_case",
      expected = { true, false, false, false, false } },
    { method = "is_greater_ignore_case",
      expected = { false, true, true, true, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "name", "ANA")
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("case-insensitive scalar comparison markers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_equal_ignore_case",
      "is_not_equal_ignore_case", "is_less_ignore_case",
      "is_less_equal_ignore_case", "is_greater_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "ANA") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", 1) end)
    eq(ok, false, method .. " accepted a number")
    truthy(tostring(err):find("must be a string", 1, true),
      method .. " value error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:is_equal_ignore_case("name", "ANA", "name")
  end)
  eq(ok, false, "is_equal_ignore_case accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "is_equal_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("case-insensitive membership helpers", function()
  local df = polars.read_csv(fixture)
  local included = df:filter_in_ignore_case("name", { "ANA", "BIA" })
  eq(included:shape(), 2)
  included:close()
  local excluded = df:filter_not_in_ignore_case("name", { "ANA", "BIA" })
  eq(excluded:shape(), 3)
  excluded:close()
  local in_marker = df:is_in_ignore_case("name", { "ANA", "BIA" })
  eq(in_marker:to_table()[1].is_in_ignore_case, true)
  eq(in_marker:to_table()[3].is_in_ignore_case, false)
  in_marker:close()
  local not_in_marker = df:is_not_in_ignore_case("name", { "ANA", "BIA" })
  eq(not_in_marker:to_table()[1].is_not_in_ignore_case, false)
  eq(not_in_marker:to_table()[3].is_not_in_ignore_case, true)
  not_in_marker:close()
  eq(df:count_in_ignore_case("name", { "ANA", "BIA" }), 2)
  df:close()
end)

test("case-insensitive membership helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_in_ignore_case",
      "filter_not_in_ignore_case", "is_in_ignore_case",
      "is_not_in_ignore_case", "count_in_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "score", { "A" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", { 1 }) end)
    eq(ok, false, method .. " accepted a non-string value")
    truthy(tostring(err):find("strings", 1, true),
      method .. " value error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:is_in_ignore_case("name", { "ANA" }, "name")
  end)
  eq(ok, false, "is_in_ignore_case accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "is_in_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("extra punctuation removal helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\na|b\nc*d\ne+f\ng!h\ni?j\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "remove_pipes", row = 1, expected = "ab" },
    { method = "remove_asterisks", row = 2, expected = "cd" },
    { method = "remove_plus_signs", row = 3, expected = "ef" },
    { method = "remove_exclamation_marks", row = 4, expected = "gh" },
    { method = "remove_question_marks", row = 5, expected = "ij" },
  }
  for _, case in ipairs(cases) do
    local cleaned = df[case.method](df, "s")
    eq(cleaned:to_table()[case.row][case.method], case.expected,
      case.method)
    cleaned:close()
  end
  df:close()
end)

test("extra punctuation removal helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_pipes", "remove_asterisks",
      "remove_plus_signs", "remove_exclamation_marks",
      "remove_question_marks" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:remove_pipes("name", "name")
  end)
  eq(ok, false, "remove_pipes accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "remove_pipes collision error: " .. tostring(err))
  df:close()
end)

test("bracket and symbol removal helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\na[b]\nc{d}\ne=f\ng@h\ni#j\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "remove_square_brackets", row = 1, expected = "ab" },
    { method = "remove_curly_braces", row = 2, expected = "cd" },
    { method = "remove_equals_signs", row = 3, expected = "ef" },
    { method = "remove_at_signs", row = 4, expected = "gh" },
    { method = "remove_hash_signs", row = 5, expected = "ij" },
  }
  for _, case in ipairs(cases) do
    local cleaned = df[case.method](df, "s")
    eq(cleaned:to_table()[case.row][case.method], case.expected,
      case.method)
    cleaned:close()
  end
  df:close()
end)

test("bracket and symbol removal helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_square_brackets",
      "remove_curly_braces", "remove_equals_signs", "remove_at_signs",
      "remove_hash_signs" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:remove_hash_signs("name", "name")
  end)
  eq(ok, false, "remove_hash_signs accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "remove_hash_signs collision error: " .. tostring(err))
  df:close()
end)

test("more symbol removal helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\na%b\nc$d\ne^f\ng~h\ni&j\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "remove_percent_signs", row = 1, expected = "ab" },
    { method = "remove_dollar_signs", row = 2, expected = "cd" },
    { method = "remove_caret_signs", row = 3, expected = "ef" },
    { method = "remove_tildes", row = 4, expected = "gh" },
    { method = "remove_ampersands", row = 5, expected = "ij" },
  }
  for _, case in ipairs(cases) do
    local cleaned = df[case.method](df, "s")
    eq(cleaned:to_table()[case.row][case.method], case.expected,
      case.method)
    cleaned:close()
  end
  df:close()
end)

test("more symbol removal helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_percent_signs",
      "remove_dollar_signs", "remove_caret_signs", "remove_tildes",
      "remove_ampersands" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:remove_tildes("name", "name")
  end)
  eq(ok, false, "remove_tildes accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "remove_tildes collision error: " .. tostring(err))
  df:close()
end)

test("digit and quote removal helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\na1b9\nc0d1\ne'f\n`g`\n<h>\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "remove_digits", row = 1, expected = "ab" },
    { method = "remove_binary_digits", row = 2, expected = "cd" },
    { method = "remove_apostrophes", row = 3, expected = "ef" },
    { method = "remove_backticks", row = 4, expected = "g" },
    { method = "remove_angle_brackets", row = 5, expected = "h" },
  }
  for _, case in ipairs(cases) do
    local cleaned = df[case.method](df, "s")
    eq(cleaned:to_table()[case.row][case.method], case.expected,
      case.method)
    cleaned:close()
  end
  df:close()
end)

test("digit and quote removal helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_digits", "remove_binary_digits",
      "remove_apostrophes", "remove_backticks",
      "remove_angle_brackets" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:remove_digits("name", "name")
  end)
  eq(ok, false, "remove_digits accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "remove_digits collision error: " .. tostring(err))
  df:close()
end)

test("letter, vowel, and parity-digit removal helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nAbC123\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "remove_lowercase_letters", expected = "AC123" },
    { method = "remove_uppercase_letters", expected = "b123" },
    { method = "remove_vowels", expected = "bC123" },
    { method = "remove_even_digits", expected = "AbC13" },
    { method = "remove_odd_digits", expected = "AbC2" },
  }
  for _, case in ipairs(cases) do
    local cleaned = df[case.method](df, "s")
    eq(cleaned:to_table()[1][case.method], case.expected, case.method)
    cleaned:close()
  end
  df:close()
end)

test("letter, vowel, and parity-digit removal reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_lowercase_letters",
      "remove_uppercase_letters", "remove_vowels",
      "remove_even_digits", "remove_odd_digits" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:remove_vowels("name", "name")
  end)
  eq(ok, false, "remove_vowels accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "remove_vowels collision error: " .. tostring(err))
  df:close()
end)

test("vowel and hex-letter removal helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nAbEfI\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "remove_lowercase_vowels", expected = "AbEfI" },
    { method = "remove_uppercase_vowels", expected = "bf" },
    { method = "remove_hex_letters", expected = "I" },
    { method = "remove_lowercase_hex_letters", expected = "AEI" },
    { method = "remove_uppercase_hex_letters", expected = "bfI" },
  }
  for _, case in ipairs(cases) do
    local cleaned = df[case.method](df, "s")
    eq(cleaned:to_table()[1][case.method], case.expected, case.method)
    cleaned:close()
  end
  df:close()
end)

test("vowel and hex-letter removal reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_lowercase_vowels",
      "remove_uppercase_vowels", "remove_hex_letters",
      "remove_lowercase_hex_letters", "remove_uppercase_hex_letters" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:remove_hex_letters("name", "name")
  end)
  eq(ok, false, "remove_hex_letters accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "remove_hex_letters collision error: " .. tostring(err))
  df:close()
end)

test("octal and consonant removal helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nAbC1239\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "remove_octal_digits", expected = "AbC9" },
    { method = "remove_nonzero_digits", expected = "AbC" },
    { method = "remove_nonbinary_digits", expected = "AbC1" },
    { method = "remove_lowercase_consonants", expected = "AC1239" },
    { method = "remove_uppercase_consonants", expected = "Ab1239" },
  }
  for _, case in ipairs(cases) do
    local cleaned = df[case.method](df, "s")
    eq(cleaned:to_table()[1][case.method], case.expected, case.method)
    cleaned:close()
  end
  df:close()
end)

test("octal and consonant removal reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_octal_digits",
      "remove_nonzero_digits", "remove_nonbinary_digits",
      "remove_lowercase_consonants",
      "remove_uppercase_consonants" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:remove_octal_digits("name", "name")
  end)
  eq(ok, false, "remove_octal_digits accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "remove_octal_digits collision error: " .. tostring(err))
  df:close()
end)

test("hex digit, bracket, and punctuation removal helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write('s\nAbC12\n(ab)[cd]{ef}\n"a,b!c?"\n')
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "remove_hex_digits", row = 1, expected = "" },
    { method = "remove_lowercase_hex_digits", row = 1, expected = "AC" },
    { method = "remove_uppercase_hex_digits", row = 1, expected = "b" },
    { method = "remove_brackets", row = 2, expected = "abcdef" },
    { method = "remove_punctuation", row = 3, expected = "abc" },
  }
  for _, case in ipairs(cases) do
    local cleaned = df[case.method](df, "s")
    eq(cleaned:to_table()[case.row][case.method], case.expected,
      case.method)
    cleaned:close()
  end
  df:close()
end)

test("hex digit, bracket, and punctuation removal reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "remove_hex_digits",
      "remove_lowercase_hex_digits", "remove_uppercase_hex_digits",
      "remove_brackets", "remove_punctuation" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:remove_punctuation("name", "name")
  end)
  eq(ok, false, "remove_punctuation accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "remove_punctuation collision error: " .. tostring(err))
  df:close()
end)

test("contains whitespace and punctuation helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write('s\n"a b"\n"a\tb"\n"a\nb"\n"a\rb"\n"a,b!"\n')
  file:close()
  local df = polars.read_csv(path)
  for _, method in ipairs({ "contains_space", "contains_tab",
      "contains_newline", "contains_carriage_return",
      "contains_punctuation" }) do
    eq(df[method](df, "s"), true, method)
  end
  df:close()
  local path2 = new_temp_path(".csv")
  file = assert(io.open(path2, "w"))
  file:write("s\nabc\n")
  file:close()
  local plain = polars.read_csv(path2)
  for _, method in ipairs({ "contains_space", "contains_tab",
      "contains_newline", "contains_carriage_return",
      "contains_punctuation" }) do
    eq(plain[method](plain, "s"), false, method)
  end
  plain:close()
end)

test("contains whitespace and punctuation reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "contains_space", "contains_tab",
      "contains_newline", "contains_carriage_return",
      "contains_punctuation" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:contains_space("name") end)
  eq(ok, false, "closed contains_space accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed contains_space error")
end)

test("contains character class helpers", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nAb9\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:contains_digit("s"), true)
  eq(df:contains_letter("s"), true)
  eq(df:contains_uppercase("s"), true)
  eq(df:contains_lowercase("s"), true)
  eq(df:contains_alphanumeric("s"), true)
  df:close()
  local path2 = new_temp_path(".csv")
  file = assert(io.open(path2, "w"))
  file:write("s\n!123\n")
  file:close()
  local digits = polars.read_csv(path2)
  eq(digits:contains_digit("s"), true)
  eq(digits:contains_letter("s"), false)
  eq(digits:contains_uppercase("s"), false)
  eq(digits:contains_lowercase("s"), false)
  eq(digits:contains_alphanumeric("s"), true)
  digits:close()
end)

test("contains character class helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "contains_digit", "contains_letter",
      "contains_uppercase", "contains_lowercase",
      "contains_alphanumeric" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:contains_digit("name") end)
  eq(ok, false, "closed contains_digit accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed contains_digit error")
end)

test("character-class and punctuation counts", function()
  local df = polars.read_csv(fixture)
  eq(df:count_has_letter("name"), 5)
  eq(df:count_has_alphanumeric("name"), 5)
  eq(df:count_has_space("name"), 0)
  eq(df:count_has_tab("name"), 0)
  eq(df:count_has_punctuation("name"), 0)
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write('s\n"a b"\n"a\tb"\n"a,b!"\n')
  file:close()
  local mixed = polars.read_csv(path)
  eq(mixed:count_has_letter("s"), 3)
  eq(mixed:count_has_alphanumeric("s"), 3)
  eq(mixed:count_has_space("s"), 1)
  eq(mixed:count_has_tab("s"), 1)
  eq(mixed:count_has_punctuation("s"), 1)
  mixed:close()
end)

test("character-class and punctuation counts reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_has_letter", "count_has_alphanumeric",
      "count_has_space", "count_has_tab", "count_has_punctuation" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:count_has_space("name") end)
  eq(ok, false, "closed count_has_space accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed count_has_space error")
end)

test("whitespace, control, and printable ASCII counts", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write('s\n"a\nb"\n"a\rb"\n"a b"\n"a,b"\n"a\tb"\nabc\n')
  file:close()
  local df = polars.read_csv(path)
  eq(df:count_has_newline("s"), 1)
  eq(df:count_has_carriage_return("s"), 1)
  eq(df:count_has_whitespace("s"), 4)
  eq(df:count_has_control("s"), 3)
  eq(df:count_printable_ascii("s"), 3)
  df:close()
end)

test("whitespace, control, and printable ASCII reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_has_newline",
      "count_has_carriage_return", "count_has_whitespace",
      "count_has_control", "count_printable_ascii" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:count_has_control("name") end)
  eq(ok, false, "closed count_has_control accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed count_has_control error")
end)

test("scalar character-class presence helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:has_letter("name"), true)
  eq(df:has_alphanumeric("name"), true)
  eq(df:has_punctuation("name"), false)
  eq(df:has_control("name"), false)
  eq(df:has_printable_ascii("name"), true)
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write('s\n"a,b!"\n"a\tb"\n')
  file:close()
  local mixed = polars.read_csv(path)
  eq(mixed:has_punctuation("s"), true)
  eq(mixed:has_control("s"), true)
  mixed:close()
end)

test("scalar character-class presence helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_letter", "has_alphanumeric",
      "has_punctuation", "has_control", "has_printable_ascii" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:has_letter("name") end)
  eq(ok, false, "closed has_letter accepted")
  truthy(tostring(err):find("closed", 1, true), "closed has_letter error")
end)

test("whitespace, control, and punctuation filters", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write('s\n"a b"\n"a\tb"\n"a\nb"\n"a,b"\nabc\n')
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_has_space", rows = 1 },
    { method = "filter_has_tab", rows = 1 },
    { method = "filter_has_newline", rows = 1 },
    { method = "filter_has_control", rows = 2 },
    { method = "filter_has_punctuation", rows = 1 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("whitespace, control, and punctuation filters reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_has_space", "filter_has_tab",
      "filter_has_newline", "filter_has_control",
      "filter_has_punctuation" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_has_space("name") end)
  eq(ok, false, "closed filter_has_space accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_has_space error")
end)

test("negative whitespace, control, and punctuation filters", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write('s\n"a b"\n"a\tb"\n"a\nb"\n"a,b"\nabc\n')
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_not_has_space", rows = 4 },
    { method = "filter_not_has_tab", rows = 4 },
    { method = "filter_not_has_newline", rows = 4 },
    { method = "filter_not_has_control", rows = 3 },
    { method = "filter_not_has_punctuation", rows = 4 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("negative whitespace, control, and punctuation reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_has_space", "filter_not_has_tab",
      "filter_not_has_newline", "filter_not_has_control",
      "filter_not_has_punctuation" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_not_has_space("name") end)
  eq(ok, false, "closed filter_not_has_space accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_not_has_space error")
end)

test("contains character-class filters", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nAb9\nxyz\n!@#\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_contains_digit", rows = 1 },
    { method = "filter_contains_letter", rows = 2 },
    { method = "filter_contains_uppercase", rows = 1 },
    { method = "filter_contains_lowercase", rows = 2 },
    { method = "filter_contains_alphanumeric", rows = 2 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("contains character-class filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_contains_digit",
      "filter_contains_letter", "filter_contains_uppercase",
      "filter_contains_lowercase", "filter_contains_alphanumeric" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:filter_contains_digit("name") end)
  eq(ok, false, "closed filter_contains_digit accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_contains_digit error")
end)

test("negative character-class filters", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\nAb9\nxyz\n!@#\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "filter_not_contains_digit", rows = 2 },
    { method = "filter_not_contains_letter", rows = 1 },
    { method = "filter_not_contains_uppercase", rows = 2 },
    { method = "filter_not_contains_lowercase", rows = 1 },
    { method = "filter_not_contains_alphanumeric", rows = 1 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "s")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  df:close()
end)

test("negative character-class filters reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_contains_digit",
      "filter_not_contains_letter", "filter_not_contains_uppercase",
      "filter_not_contains_lowercase",
      "filter_not_contains_alphanumeric" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function()
    df:filter_not_contains_digit("name")
  end)
  eq(ok, false, "closed filter_not_contains_digit accepted")
  truthy(tostring(err):find("closed", 1, true),
    "closed filter_not_contains_digit error")
end)

test("typed cast helpers append converted columns", function()
  local df = polars.read_csv(fixture)
  local integer = df:to_int("score")
  eq(integer:to_table()[1].to_int, 10)
  eq(integer:schema().to_int, "i64")
  integer:close()
  local number = df:to_float("score")
  eq(number:to_table()[1].to_float, 10)
  eq(number:schema().to_float, "f64")
  number:close()
  local boolean = df:to_boolean("score")
  eq(boolean:to_table()[1].to_boolean, true)
  eq(boolean:schema().to_boolean, "bool")
  boolean:close()
  local text = df:to_string("score")
  eq(text:to_table()[1].to_string, "10")
  eq(text:schema().to_string, "str")
  text:close()
  local unsigned = df:to_uint("score")
  eq(unsigned:to_table()[1].to_uint, 10)
  eq(unsigned:schema().to_uint, "u64")
  unsigned:close()
  df:close()
end)

test("typed cast helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "to_int", "to_float", "to_boolean",
      "to_string", "to_uint" }) do
    local ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:to_int("score") end)
  eq(ok, false, "closed to_int accepted")
  truthy(tostring(err):find("closed", 1, true), "closed to_int error")
end)

test("narrow numeric cast helpers", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "to_int8", dtype = "i8" },
    { method = "to_int16", dtype = "i16" },
    { method = "to_int32", dtype = "i32" },
    { method = "to_float32", dtype = "f32" },
    { method = "to_uint32", dtype = "u32" },
  }
  for _, case in ipairs(cases) do
    local casted = df[case.method](df, "score")
    eq(casted:to_table()[1][case.method], 10, case.method)
    eq(casted:schema()[case.method], case.dtype, case.method)
    casted:close()
  end
  df:close()
end)

test("narrow numeric cast helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "to_int8", "to_int16", "to_int32",
      "to_float32", "to_uint32" }) do
    local ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:to_int8("score") end)
  eq(ok, false, "closed to_int8 accepted")
  truthy(tostring(err):find("closed", 1, true), "closed to_int8 error")
end)

test("narrow cast alias helpers", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "to_i8", dtype = "i8" },
    { method = "to_i16", dtype = "i16" },
    { method = "to_f32", dtype = "f32" },
    { method = "to_u32", dtype = "u32" },
    { method = "to_u64", dtype = "u64" },
  }
  for _, case in ipairs(cases) do
    local casted = df[case.method](df, "score")
    eq(casted:to_table()[1][case.method], 10, case.method)
    eq(casted:schema()[case.method], case.dtype, case.method)
    casted:close()
  end
  df:close()
end)

test("narrow cast alias helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "to_i8", "to_i16", "to_f32", "to_u32",
      "to_u64" }) do
    local ok, err = pcall(function() df[method](df, "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " unknown error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", "score") end)
    eq(ok, false, method .. " accepted a colliding output")
    truthy(tostring(err):find("already exists", 1, true),
      method .. " collision error: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:to_i8("score") end)
  eq(ok, false, "closed to_i8 accepted")
  truthy(tostring(err):find("closed", 1, true), "closed to_i8 error")
end)

test("grouped character-class presence helpers", function()
  local df = polars.read_csv(fixture)
  local expected = {
    group_has_letter = true,
    group_has_alphanumeric = true,
    group_has_punctuation = false,
    group_has_control = false,
    group_has_space = false,
  }
  for method, want in pairs(expected) do
    local output = method:gsub("^group_", "")
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], want, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped character-class presence helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_letter",
      "group_has_alphanumeric", "group_has_punctuation",
      "group_has_control", "group_has_space" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score")
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_letter("team", "name", "team")
  end)
  eq(ok, false, "group_has_letter accepted a colliding output")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_letter collision error: " .. tostring(err))
  df:close()
end)

test("grouped character-class counts", function()
  local df = polars.read_csv(fixture)
  local nonzero = {
    group_count_has_letter = "count_has_letter",
    group_count_has_alphanumeric = "count_has_alphanumeric",
  }
  for method, output in pairs(nonzero) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local expected = row.team == "red" and 3 or 2
      eq(row[output], expected, method)
    end
    grouped:close()
  end
  local zero = {
    group_count_has_punctuation = "count_has_punctuation",
    group_count_has_control = "count_has_control",
    group_count_has_space = "count_has_space",
  }
  for method, output in pairs(zero) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], 0, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped character-class counts reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_has_letter",
      "group_count_has_alphanumeric", "group_count_has_punctuation",
      "group_count_has_control", "group_count_has_space" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score")
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_count_has_space("team", "name", "team")
  end)
  eq(ok, false, "group_count_has_space accepted a colliding output")
  truthy(tostring(err):find("collides", 1, true),
    "group_count_has_space collision error: " .. tostring(err))
  df:close()
end)

test("grouped tab and newline helpers", function()
  local df = polars.read_csv(fixture)
  local markers = {
    group_has_tab = "has_tab",
    group_has_newline = "has_newline",
    group_has_carriage_return = "has_carriage_return",
  }
  for method, output in pairs(markers) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], false, method)
    end
    grouped:close()
  end
  local counts = {
    group_count_has_tab = "count_has_tab",
    group_count_has_newline = "count_has_newline",
  }
  for method, output in pairs(counts) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], 0, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped tab and newline helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_tab", "group_has_newline",
      "group_has_carriage_return", "group_count_has_tab",
      "group_count_has_newline" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score")
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_tab("team", "name", "team")
  end)
  eq(ok, false, "group_has_tab accepted a colliding output")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_tab collision error: " .. tostring(err))
  df:close()
end)

test("split convenience helpers select positional fields", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("s\na-b-c\nx\n")
  file:close()
  local df = polars.read_csv(path)
  local cases = {
    { method = "split_first", first = "a", second = "x" },
    { method = "split_second", first = "b", second = "" },
    { method = "split_third", first = "c", second = "" },
    { method = "split_last", first = "c", second = "x" },
    { method = "split_penultimate", first = "b", second = "" },
  }
  for _, case in ipairs(cases) do
    local split = df[case.method](df, "s", "-")
    eq(split:to_table()[1][case.method], case.first, case.method)
    eq(split:to_table()[2][case.method], case.second, case.method)
    split:close()
  end
  df:close()
end)

test("split convenience helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "split_first", "split_second", "split_third",
      "split_last", "split_penultimate" }) do
    local ok, err = pcall(function() df[method](df, "score", "-") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty separator")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " separator error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:split_first("name", "-", "name")
  end)
  eq(ok, false, "split_first accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "split_first collision error: " .. tostring(err))
  df:close()
end)

test("affix strip and ensure helpers", function()
  local df = polars.read_csv(fixture)
  local prefix = df:strip_prefix_ignore_case("name", "A")
  eq(prefix:to_table()[1].strip_prefix_ignore_case, "na")
  prefix:close()
  local suffix = df:strip_suffix_ignore_case("name", "A")
  eq(suffix:to_table()[1].strip_suffix_ignore_case, "an")
  suffix:close()
  local ensured_prefix = df:ensure_prefix("name", "pre-")
  eq(ensured_prefix:to_table()[1].ensure_prefix, "pre-ana")
  ensured_prefix:close()
  local ensured_suffix = df:ensure_suffix("name", "-end")
  eq(ensured_suffix:to_table()[1].ensure_suffix, "ana-end")
  ensured_suffix:close()
  local paired = df:strip_affixes("name", "a", "a")
  eq(paired:to_table()[1].strip_affixes, "n")
  paired:close()
  df:close()
end)

test("affix strip and ensure helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  local calls = {
    { "strip_prefix_ignore_case", "name", "A" },
    { "strip_suffix_ignore_case", "name", "A" },
    { "ensure_prefix", "name", "pre-" },
    { "ensure_suffix", "name", "-end" },
  }
  for _, call in ipairs(calls) do
    local method = call[1]
    local ok, err = pcall(function() df[method](df, "score", "x") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty affix")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " affix error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:strip_affixes("name", "", "x")
  end)
  eq(ok, false, "strip_affixes accepted an empty prefix")
  truthy(tostring(err):find("non-empty", 1, true),
    "strip_affixes prefix error: " .. tostring(err))
  ok, err = pcall(function()
    df:strip_affixes("name", "x", "")
  end)
  eq(ok, false, "strip_affixes accepted an empty suffix")
  truthy(tostring(err):find("non-empty", 1, true),
    "strip_affixes suffix error: " .. tostring(err))
  ok, err = pcall(function()
    df:ensure_suffix("name", "-end", "name")
  end)
  eq(ok, false, "ensure_suffix accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "ensure_suffix collision error: " .. tostring(err))
  df:close()
end)

test("ignore-case and paired affix helpers", function()
  local df = polars.read_csv(fixture)
  local prefix = df:ensure_prefix_ignore_case("name", "A-")
  eq(prefix:to_table()[1].ensure_prefix_ignore_case, "A-ana")
  prefix:close()
  local suffix = df:ensure_suffix_ignore_case("name", "-A")
  eq(suffix:to_table()[1].ensure_suffix_ignore_case, "ana-A")
  suffix:close()
  local ensured = df:ensure_affixes("name", "pre-", "-end")
  eq(ensured:to_table()[1].ensure_affixes, "pre-ana-end")
  ensured:close()
  local ensured_ci = df:ensure_affixes_ignore_case("name", "PRE-", "-END")
  eq(ensured_ci:to_table()[1].ensure_affixes_ignore_case, "PRE-ana-END")
  ensured_ci:close()
  local stripped = df:strip_affixes_ignore_case("name", "A", "A")
  eq(stripped:to_table()[1].strip_affixes_ignore_case, "n")
  stripped:close()
  df:close()
end)

test("ignore-case and paired affix helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "ensure_prefix_ignore_case",
      "ensure_suffix_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "x") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty affix")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " affix error: " .. tostring(err))
  end
  for _, method in ipairs({ "ensure_affixes",
      "ensure_affixes_ignore_case", "strip_affixes_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "name", "", "x") end)
    eq(ok, false, method .. " accepted an empty prefix")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " prefix error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "x", "") end)
    eq(ok, false, method .. " accepted an empty suffix")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " suffix error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:ensure_affixes("name", "pre-", "-end", "name")
  end)
  eq(ok, false, "ensure_affixes accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "ensure_affixes collision error: " .. tostring(err))
  df:close()
end)

test("case-insensitive string markers", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "contains_ignore_case", arg = "A",
      expected = { true, true, true, true, true } },
    { method = "not_contains_ignore_case", arg = "ZZ",
      expected = { true, true, true, true, true } },
    { method = "starts_with_ignore_case", arg = "A",
      expected = { true, false, false, false, false } },
    { method = "not_starts_with_ignore_case", arg = "B",
      expected = { true, false, true, true, true } },
    { method = "ends_with_ignore_case", arg = "A",
      expected = { true, true, false, true, true } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "name", case.arg)
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("case-insensitive string markers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "contains_ignore_case",
      "not_contains_ignore_case", "starts_with_ignore_case",
      "not_starts_with_ignore_case", "ends_with_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "A") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " literal error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:starts_with_ignore_case("name", "A", "name")
  end)
  eq(ok, false, "starts_with_ignore_case accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "starts_with_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("more case-insensitive string markers", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "not_ends_with_ignore_case", arg = "B",
      expected = { true, true, true, true, true } },
    { method = "equals_ignore_case", arg = "ANA",
      expected = { true, false, false, false, false } },
    { method = "not_equals_ignore_case", arg = "ANA",
      expected = { false, true, true, true, true } },
    { method = "contains_any_ignore_case", arg = { "A", "O" },
      expected = { true, true, true, true, true } },
    { method = "starts_with_any_ignore_case", arg = { "A", "B" },
      expected = { true, true, false, false, false } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "name", case.arg)
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("more case-insensitive string markers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "not_ends_with_ignore_case",
      "equals_ignore_case", "not_equals_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "A") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "contains_any_ignore_case",
      "starts_with_any_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", { "A" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:equals_ignore_case("name", 1)
  end)
  eq(ok, false, "equals_ignore_case accepted a number")
  truthy(tostring(err):find("must be a string", 1, true),
    "equals_ignore_case value error: " .. tostring(err))
  ok, err = pcall(function()
    df:contains_any_ignore_case("name", { "A" }, "name")
  end)
  eq(ok, false, "contains_any_ignore_case accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "contains_any_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("case-insensitive any-list markers", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "ends_with_any_ignore_case", arg = { "A", "O" },
      expected = { true, true, true, true, true } },
    { method = "not_contains_any_ignore_case", arg = { "A" },
      expected = { false, false, false, false, false } },
    { method = "not_starts_with_any_ignore_case", arg = { "Z" },
      expected = { true, true, true, true, true } },
    { method = "not_ends_with_any_ignore_case", arg = { "B" },
      expected = { true, true, true, true, true } },
    { method = "like_any_ignore_case", arg = { "A%" },
      expected = { true, false, false, false, false } },
  }
  for _, case in ipairs(cases) do
    local marked = df[case.method](df, "name", case.arg)
    for index, want in ipairs(case.expected) do
      eq(marked:to_table()[index][case.method], want,
        case.method .. " row " .. index)
    end
    marked:close()
  end
  df:close()
end)

test("case-insensitive any-list markers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "ends_with_any_ignore_case",
      "not_contains_any_ignore_case",
      "not_starts_with_any_ignore_case",
      "not_ends_with_any_ignore_case", "like_any_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "score", { "A" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:like_any_ignore_case("name", { "A%" }, "name")
  end)
  eq(ok, false, "like_any_ignore_case accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "like_any_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("padding convenience helpers", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "pad_left_zeros", args = { 5 }, expected = "00ana" },
    { method = "pad_right_zeros", args = { 5 }, expected = "ana00" },
    { method = "pad_left_spaces", args = { 5 }, expected = "  ana" },
    { method = "pad_right_spaces", args = { 5 }, expected = "ana  " },
    { method = "pad_center", args = { 5, "." }, expected = ".ana." },
  }
  for _, case in ipairs(cases) do
    local padded = df[case.method](df, "name", unpack(case.args))
    eq(padded:to_table()[1][case.method], case.expected, case.method)
    padded:close()
  end
  local already = df:pad_center("name", 2, ".")
  eq(already:to_table()[1].pad_center, "ana")
  already:close()
  df:close()
end)

test("padding convenience helpers reject invalid arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "pad_left_zeros", "pad_right_zeros",
      "pad_left_spaces", "pad_right_spaces" }) do
    local ok, err = pcall(function() df[method](df, "name", 0) end)
    eq(ok, false, method .. " accepted width zero")
    truthy(tostring(err):find("positive integer", 1, true),
      method .. " width error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 5) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:pad_center("name", 5, "")
  end)
  eq(ok, false, "pad_center accepted an empty fill")
  truthy(tostring(err):find("non-empty", 1, true),
    "pad_center fill error: " .. tostring(err))
  ok, err = pcall(function()
    df:pad_center("name", 5, ".", "name")
  end)
  eq(ok, false, "pad_center accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "pad_center collision error: " .. tostring(err))
  df:close()
end)

test("regex any-list helpers", function()
  local df = polars.read_csv(fixture)
  local marked = df:regex_any("name", { "^a", "^c" })
  eq(marked:to_table()[1].regex_any, true)
  eq(marked:to_table()[2].regex_any, false)
  marked:close()
  local included = df:filter_regex_any("name", { "^a", "^c" })
  eq(included:shape(), 2)
  included:close()
  local excluded = df:filter_not_regex_any("name", { "^a" })
  eq(excluded:shape(), 4)
  excluded:close()
  eq(df:count_regex_any("name", { "^a", "^b" }), 2)
  eq(df:has_regex_any("name", { "^a" }), true)
  eq(df:has_regex_any("name", { "^z" }), false)
  df:close()
end)

test("regex any-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "regex_any", "filter_regex_any",
      "filter_not_regex_any", "count_regex_any", "has_regex_any" }) do
    local ok, err = pcall(function() df[method](df, "score", { "^a" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:regex_any("name", { "^a" }, "name")
  end)
  eq(ok, false, "regex_any accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "regex_any collision error: " .. tostring(err))
  df:close()
end)

test("regex all-list helpers", function()
  local df = polars.read_csv(fixture)
  local marked = df:regex_all("name", { "^a", "a$" })
  eq(marked:to_table()[1].regex_all, true)
  eq(marked:to_table()[2].regex_all, false)
  marked:close()
  local included = df:filter_regex_all("name", { "^a", "a$" })
  eq(included:shape(), 1)
  included:close()
  local excluded = df:filter_not_regex_all("name", { "^a", "a$" })
  eq(excluded:shape(), 4)
  excluded:close()
  eq(df:count_regex_all("name", { "^a", "a$" }), 1)
  eq(df:has_regex_all("name", { "^a", "a$" }), true)
  eq(df:has_regex_all("name", { "^a", "z$" }), false)
  df:close()
end)

test("regex all-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "regex_all", "filter_regex_all",
      "filter_not_regex_all", "count_regex_all", "has_regex_all" }) do
    local ok, err = pcall(function() df[method](df, "score", { "^a" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:regex_all("name", { "^a" }, "name")
  end)
  eq(ok, false, "regex_all accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "regex_all collision error: " .. tostring(err))
  df:close()
end)

test("case-insensitive regex any-list helpers", function()
  local df = polars.read_csv(fixture)
  local marked = df:regex_any_ignore_case("name", { "^A" })
  eq(marked:to_table()[1].regex_any_ignore_case, true)
  eq(marked:to_table()[2].regex_any_ignore_case, false)
  marked:close()
  local included = df:filter_regex_any_ignore_case("name", { "^A" })
  eq(included:shape(), 1)
  included:close()
  local excluded = df:filter_not_regex_any_ignore_case("name", { "^A" })
  eq(excluded:shape(), 4)
  excluded:close()
  eq(df:count_regex_any_ignore_case("name", { "^A" }), 1)
  eq(df:has_regex_any_ignore_case("name", { "^A" }), true)
  eq(df:has_regex_any_ignore_case("name", { "^Z" }), false)
  df:close()
end)

test("case-insensitive regex any-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "regex_any_ignore_case",
      "filter_regex_any_ignore_case",
      "filter_not_regex_any_ignore_case",
      "count_regex_any_ignore_case",
      "has_regex_any_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", { "^A" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:regex_any_ignore_case("name", { "^A" }, "name")
  end)
  eq(ok, false, "regex_any_ignore_case accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "regex_any_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("case-insensitive regex all-list helpers", function()
  local df = polars.read_csv(fixture)
  local marked = df:regex_all_ignore_case("name", { "^A", "A$" })
  eq(marked:to_table()[1].regex_all_ignore_case, true)
  eq(marked:to_table()[2].regex_all_ignore_case, false)
  marked:close()
  local included = df:filter_regex_all_ignore_case("name", { "^A", "A$" })
  eq(included:shape(), 1)
  included:close()
  local excluded = df:filter_not_regex_all_ignore_case("name",
    { "^A", "A$" })
  eq(excluded:shape(), 4)
  excluded:close()
  eq(df:count_regex_all_ignore_case("name", { "^A", "A$" }), 1)
  eq(df:has_regex_all_ignore_case("name", { "^A", "A$" }), true)
  eq(df:has_regex_all_ignore_case("name", { "^A", "Z$" }), false)
  df:close()
end)

test("case-insensitive regex all-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "regex_all_ignore_case",
      "filter_regex_all_ignore_case",
      "filter_not_regex_all_ignore_case",
      "count_regex_all_ignore_case",
      "has_regex_all_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", { "^A" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:regex_all_ignore_case("name", { "^A" }, "name")
  end)
  eq(ok, false, "regex_all_ignore_case accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "regex_all_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("case-insensitive scalar regex helpers", function()
  local df = polars.read_csv(fixture)
  local marked = df:regex_match_ignore_case("name", "A")
  eq(marked:to_table()[1].regex_match_ignore_case, true)
  marked:close()
  local negated = df:not_regex_match_ignore_case("name", "Z")
  eq(negated:to_table()[1].not_regex_match_ignore_case, true)
  negated:close()
  local included = df:filter_regex_ignore_case("name", "^A")
  eq(included:shape(), 1)
  included:close()
  local excluded = df:filter_not_regex_ignore_case("name", "^A")
  eq(excluded:shape(), 4)
  excluded:close()
  eq(df:count_regex_ignore_case("name", "^A"), 1)
  df:close()
end)

test("case-insensitive scalar regex helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "regex_match_ignore_case",
      "not_regex_match_ignore_case", "filter_regex_ignore_case",
      "filter_not_regex_ignore_case", "count_regex_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "^A") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty pattern")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " pattern error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:regex_match_ignore_case("name", "^A", "name")
  end)
  eq(ok, false, "regex_match_ignore_case accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "regex_match_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("grouped regex and ignore-case helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_regex_ignore_case = "count_regex_ignore_case",
    group_count_not_regex = "count_not_regex",
    group_count_not_regex_ignore_case = "count_not_regex_ignore_case",
  }
  for method, output in pairs(counts) do
    local grouped = df[method](df, "team", "name", "^A")
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_regex_ignore_case" then
        want = row.team == "red" and 1 or 0
      elseif method == "group_count_not_regex" then
        want = row.team == "red" and 3 or 2
      else
        want = row.team == "red" and 2 or 2
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_regex_ignore_case = "has_regex_ignore_case",
    group_has_not_regex = "has_not_regex",
  }
  for method, output in pairs(flags) do
    local grouped = df[method](df, "team", "name", "^A")
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_has_not_regex" and true or
        row.team == "red"
      eq(row[output], want, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped regex and ignore-case helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_regex_ignore_case",
      "group_count_not_regex", "group_count_not_regex_ignore_case",
      "group_has_regex_ignore_case", "group_has_not_regex" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", "^A")
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty pattern")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " pattern error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_regex_ignore_case("team", "name", "^A", "team")
  end)
  eq(ok, false, "group_has_regex_ignore_case accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_regex_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("grouped regex any-list helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_regex_any = "count_regex_any",
    group_count_not_regex_any = "count_not_regex_any",
  }
  for method, output in pairs(counts) do
    local grouped = df[method](df, "team", "name", { "^a" })
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_regex_any" then
        want = row.team == "red" and 1 or 0
      else
        want = row.team == "red" and 2 or 2
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_regex_any = "has_regex_any",
    group_has_not_regex_any = "has_not_regex_any",
  }
  for method, output in pairs(flags) do
    local grouped = df[method](df, "team", "name", { "^a" })
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_has_not_regex_any" and true or
        row.team == "red"
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local marked = df:group_has_not_regex_ignore_case("team", "name", "^A")
  for _, row in ipairs(marked:to_table()) do
    eq(row.has_not_regex_ignore_case, true, "group_has_not_regex_ignore_case")
  end
  marked:close()
  local none = df:group_has_not_regex_ignore_case("team", "name", "^")
  for _, row in ipairs(none:to_table()) do
    eq(row.has_not_regex_ignore_case, false,
      "group_has_not_regex_ignore_case match-all")
  end
  none:close()
  df:close()
end)

test("grouped regex any-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_regex_any",
      "group_has_regex_any", "group_count_not_regex_any",
      "group_has_not_regex_any" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "^a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_regex_ignore_case("team", "name", "")
  end)
  eq(ok, false, "group_has_not_regex_ignore_case accepted empty pattern")
  truthy(tostring(err):find("non-empty", 1, true),
    "group_has_not_regex_ignore_case value error: " .. tostring(err))
  ok, err = pcall(function()
    df:group_has_regex_any("team", "name", { "^a" }, "team")
  end)
  eq(ok, false, "group_has_regex_any accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_regex_any collision error: " .. tostring(err))
  df:close()
end)

test("grouped case-insensitive regex any-list helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_regex_any_ignore_case = "count_regex_any_ignore_case",
    group_count_not_regex_any_ignore_case =
      "count_not_regex_any_ignore_case",
  }
  for method, output in pairs(counts) do
    local grouped = df[method](df, "team", "name", { "^A" })
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_regex_any_ignore_case" then
        want = row.team == "red" and 1 or 0
      else
        want = 2
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_regex_any_ignore_case = "has_regex_any_ignore_case",
    group_has_not_regex_any_ignore_case =
      "has_not_regex_any_ignore_case",
  }
  for method, output in pairs(flags) do
    local grouped = df[method](df, "team", "name", { "^A" })
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_has_not_regex_any_ignore_case" and true or
        row.team == "red"
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local all = df:group_count_regex_all("team", "name", { "^a", "a$" })
  for _, row in ipairs(all:to_table()) do
    local want = row.team == "red" and 1 or 0
    eq(row.count_regex_all, want, "group_count_regex_all")
  end
  all:close()
  df:close()
end)

test("grouped case-insensitive regex any-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_regex_any_ignore_case",
      "group_has_regex_any_ignore_case",
      "group_count_not_regex_any_ignore_case",
      "group_has_not_regex_any_ignore_case", "group_count_regex_all" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "^A" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_count_regex_all("team", "name", { "^a" }, "team")
  end)
  eq(ok, false, "group_count_regex_all accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_count_regex_all collision error: " .. tostring(err))
  df:close()
end)

test("grouped regex all and ignore-case helpers", function()
  local df = polars.read_csv(fixture)
  local markers = {
    group_has_regex_all = "has_regex_all",
    group_has_not_regex_all = "has_not_regex_all",
    group_has_regex_all_ignore_case = "has_regex_all_ignore_case",
  }
  for method, output in pairs(markers) do
    local patterns
    if method == "group_has_regex_all_ignore_case" then
      patterns = { "^A", "A$" }
    else
      patterns = { "^a", "a$" }
    end
    local grouped = df[method](df, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_not_regex_all" then
        want = true
      else
        want = row.team == "red"
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local counts = {
    group_count_not_regex_all = "count_not_regex_all",
    group_count_regex_all_ignore_case = "count_regex_all_ignore_case",
  }
  for method, output in pairs(counts) do
    local patterns
    if method == "group_count_regex_all_ignore_case" then
      patterns = { "^A", "A$" }
    else
      patterns = { "^a", "a$" }
    end
    local grouped = df[method](df, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_not_regex_all" then
        want = 2
      else
        want = row.team == "red" and 1 or 0
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped regex all and ignore-case helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_regex_all",
      "group_count_not_regex_all", "group_has_not_regex_all",
      "group_count_regex_all_ignore_case",
      "group_has_regex_all_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "^a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_regex_all("team", "name", { "^a" }, "team")
  end)
  eq(ok, false, "group_has_regex_all accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_regex_all collision error: " .. tostring(err))
  df:close()
end)

test("negative and grouped ignore-case regex helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:count_not_regex_ignore_case("name", "^A"), 4)
  eq(df:has_regex_match_ignore_case("name", "^A"), true)
  eq(df:has_not_regex_ignore_case("name", "^A"), true)
  local counts = df:group_count_not_regex_all_ignore_case("team", "name",
    { "^A", "A$" })
  for _, row in ipairs(counts:to_table()) do
    eq(row.count_not_regex_all_ignore_case, 2,
      "group_count_not_regex_all_ignore_case")
  end
  counts:close()
  local marked = df:group_has_not_regex_all_ignore_case("team", "name",
    { "^A", "A$" })
  for _, row in ipairs(marked:to_table()) do
    eq(row.has_not_regex_all_ignore_case, true,
      "group_has_not_regex_all_ignore_case")
  end
  marked:close()
  df:close()
end)

test("negative and grouped ignore-case regex helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_not_regex_ignore_case",
      "has_regex_match_ignore_case", "has_not_regex_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "^A") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty pattern")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " pattern error: " .. tostring(err))
  end
  for _, method in ipairs({ "group_count_not_regex_all_ignore_case",
      "group_has_not_regex_all_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "^A" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_regex_all_ignore_case("team", "name", { "^A" }, "team")
  end)
  eq(ok, false, "group_has_not_regex_all_ignore_case accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_regex_all_ignore_case collision error: " ..
    tostring(err))
  df:close()
end)

test("grouped literal-list helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_contains_any = { "count_contains_any",
      { "an", "io" } },
    group_count_not_contains_any = { "count_not_contains_any",
      { "an", "io" } },
    group_count_contains_all = { "count_contains_all", { "a", "i" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_not_contains_any" then
        want = row.team == "red" and 2 or 1
      else
        want = 1
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_contains_any = { "has_contains_any", { "an", "io" } },
    group_has_contains_all = { "has_contains_all", { "an", "a" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_contains_all" then
        want = row.team == "red"
      else
        want = true
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped literal-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_contains_any",
      "group_has_contains_any", "group_count_contains_all",
      "group_has_contains_all", "group_count_not_contains_any" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_contains_all("team", "name", { "a" }, "team")
  end)
  eq(ok, false, "group_has_contains_all accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_contains_all collision error: " .. tostring(err))
  df:close()
end)

test("grouped negative and ignore-case literal helpers", function()
  local df = polars.read_csv(fixture)
  local count = df:group_count_not_contains_all("team", "name", { "a", "i" })
  for _, row in ipairs(count:to_table()) do
    eq(row.count_not_contains_all, row.team == "red" and 2 or 1,
      "group_count_not_contains_all")
  end
  count:close()
  local negative = df:group_has_not_contains_any("team", "name",
    { "an", "io" })
  for _, row in ipairs(negative:to_table()) do
    eq(row.has_not_contains_any, true, "group_has_not_contains_any")
  end
  negative:close()
  local none_all = df:group_has_not_contains_all("team", "name", { "a", "i" })
  for _, row in ipairs(none_all:to_table()) do
    eq(row.has_not_contains_all, true, "group_has_not_contains_all")
  end
  none_all:close()
  local ignore_count = df:group_count_contains_any_ignore_case("team",
    "name", { "AN", "IO" })
  for _, row in ipairs(ignore_count:to_table()) do
    eq(row.count_contains_any_ignore_case, 1,
      "group_count_contains_any_ignore_case")
  end
  ignore_count:close()
  local ignore_flag = df:group_has_contains_any_ignore_case("team",
    "name", { "AN", "IO" })
  for _, row in ipairs(ignore_flag:to_table()) do
    eq(row.has_contains_any_ignore_case, true,
      "group_has_contains_any_ignore_case")
  end
  ignore_flag:close()
  df:close()
end)

test("grouped negative and ignore-case literal helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_not_contains_any",
      "group_count_not_contains_all", "group_has_not_contains_all",
      "group_count_contains_any_ignore_case",
      "group_has_contains_any_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_contains_all("team", "name", { "a" }, "team")
  end)
  eq(ok, false, "group_has_not_contains_all accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_contains_all collision error: " .. tostring(err))
  df:close()
end)

test("grouped ignore-case literal-list helpers", function()
  local df = polars.read_csv(fixture)
  local all_count = df:group_count_contains_all_ignore_case("team", "name",
    { "A", "N" })
  for _, row in ipairs(all_count:to_table()) do
    eq(row.count_contains_all_ignore_case, row.team == "red" and 1 or 0,
      "group_count_contains_all_ignore_case")
  end
  all_count:close()
  local all_flag = df:group_has_contains_all_ignore_case("team", "name",
    { "A", "N" })
  for _, row in ipairs(all_flag:to_table()) do
    eq(row.has_contains_all_ignore_case, row.team == "red",
      "group_has_contains_all_ignore_case")
  end
  all_flag:close()
  local none_count = df:group_count_not_contains_any_ignore_case("team",
    "name", { "AN", "IO" })
  for _, row in ipairs(none_count:to_table()) do
    eq(row.count_not_contains_any_ignore_case, row.team == "red" and 2 or 1,
      "group_count_not_contains_any_ignore_case")
  end
  none_count:close()
  local none_flag = df:group_has_not_contains_any_ignore_case("team",
    "name", { "AN", "IO" })
  for _, row in ipairs(none_flag:to_table()) do
    eq(row.has_not_contains_any_ignore_case, true,
      "group_has_not_contains_any_ignore_case")
  end
  none_flag:close()
  local partial = df:group_count_not_contains_all_ignore_case("team",
    "name", { "A", "I" })
  for _, row in ipairs(partial:to_table()) do
    eq(row.count_not_contains_all_ignore_case, row.team == "red" and 2 or 1,
      "group_count_not_contains_all_ignore_case")
  end
  partial:close()
  df:close()
end)

test("grouped ignore-case literal-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_contains_all_ignore_case",
      "group_has_contains_all_ignore_case",
      "group_count_not_contains_any_ignore_case",
      "group_has_not_contains_any_ignore_case",
      "group_count_not_contains_all_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_contains_all_ignore_case("team", "name", { "a" }, "team")
  end)
  eq(ok, false, "group_has_contains_all_ignore_case accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_contains_all_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("grouped prefix, suffix, and remaining literal helpers", function()
  local df = polars.read_csv(fixture)
  local partial = df:group_has_not_contains_all_ignore_case("team", "name",
    { "A", "I" })
  for _, row in ipairs(partial:to_table()) do
    eq(row.has_not_contains_all_ignore_case, true,
      "group_has_not_contains_all_ignore_case")
  end
  partial:close()
  local counts = {
    group_count_starts_with_any = { "count_starts_with_any",
      { "a", "b" } },
    group_count_ends_with_any = { "count_ends_with_any", { "a", "o" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_starts_with_any" then
        want = row.team == "red" and 2 or 0
      else
        want = row.team == "red" and 3 or 2
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_starts_with_any = { "has_starts_with_any", { "a", "b" } },
    group_has_ends_with_any = { "has_ends_with_any", { "a", "o" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_starts_with_any" then
        want = row.team == "red"
      else
        want = true
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped prefix and suffix helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_starts_with_any",
      "group_has_starts_with_any", "group_count_ends_with_any",
      "group_has_ends_with_any",
      "group_has_not_contains_all_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_ends_with_any("team", "name", { "a" }, "team")
  end)
  eq(ok, false, "group_has_ends_with_any accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_ends_with_any collision error: " .. tostring(err))
  df:close()
end)

test("grouped ignore-case prefix and suffix helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_starts_with_any_ignore_case = {
      "count_starts_with_any_ignore_case", { "A", "B" } },
    group_count_ends_with_any_ignore_case = {
      "count_ends_with_any_ignore_case", { "A", "O" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_starts_with_any_ignore_case" then
        want = row.team == "red" and 2 or 0
      else
        want = row.team == "red" and 3 or 2
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_starts_with_any_ignore_case = {
      "has_starts_with_any_ignore_case", { "A", "B" } },
    group_has_ends_with_any_ignore_case = {
      "has_ends_with_any_ignore_case", { "A", "O" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_starts_with_any_ignore_case" then
        want = row.team == "red"
      else
        want = true
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local negative = df:group_has_not_starts_with_any("team", "name",
    { "a", "b" })
  for _, row in ipairs(negative:to_table()) do
    eq(row.has_not_starts_with_any, true, "group_has_not_starts_with_any")
  end
  negative:close()
  df:close()
end)

test("grouped ignore-case prefix and suffix helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_starts_with_any_ignore_case",
      "group_has_starts_with_any_ignore_case",
      "group_count_ends_with_any_ignore_case",
      "group_has_ends_with_any_ignore_case",
      "group_has_not_starts_with_any" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_starts_with_any("team", "name", { "a" }, "team")
  end)
  eq(ok, false, "group_has_not_starts_with_any accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_starts_with_any collision error: " .. tostring(err))
  df:close()
end)

test("grouped negative prefix and suffix helpers", function()
  local df = polars.read_csv(fixture)
  local starts = df:group_count_not_starts_with_any("team", "name",
    { "a", "b" })
  for _, row in ipairs(starts:to_table()) do
    eq(row.count_not_starts_with_any, row.team == "red" and 1 or 2,
      "group_count_not_starts_with_any")
  end
  starts:close()
  local starts_flag = df:group_has_not_starts_with_any_ignore_case("team",
    "name", { "A", "B" })
  for _, row in ipairs(starts_flag:to_table()) do
    eq(row.has_not_starts_with_any_ignore_case, true,
      "group_has_not_starts_with_any_ignore_case")
  end
  starts_flag:close()
  local ends = df:group_count_not_ends_with_any("team", "name", { "a" })
  for _, row in ipairs(ends:to_table()) do
    eq(row.count_not_ends_with_any, row.team == "blue" and 1 or 0,
      "group_count_not_ends_with_any")
  end
  ends:close()
  local ends_flag = df:group_has_not_ends_with_any("team", "name", { "a" })
  for _, row in ipairs(ends_flag:to_table()) do
    eq(row.has_not_ends_with_any, row.team == "blue",
      "group_has_not_ends_with_any")
  end
  ends_flag:close()
  local ends_ignore = df:group_count_not_ends_with_any_ignore_case("team",
    "name", { "A" })
  for _, row in ipairs(ends_ignore:to_table()) do
    eq(row.count_not_ends_with_any_ignore_case,
      row.team == "blue" and 1 or 0,
      "group_count_not_ends_with_any_ignore_case")
  end
  ends_ignore:close()
  df:close()
end)

test("grouped negative prefix and suffix helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_starts_with_any",
      "group_has_not_starts_with_any_ignore_case",
      "group_count_not_ends_with_any", "group_has_not_ends_with_any",
      "group_count_not_ends_with_any_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_ends_with_any("team", "name", { "a" }, "team")
  end)
  eq(ok, false, "group_has_not_ends_with_any accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_ends_with_any collision error: " .. tostring(err))
  df:close()
end)

test("grouped prefix and suffix all-list helpers", function()
  local df = polars.read_csv(fixture)
  local remaining = df:group_has_not_ends_with_any_ignore_case("team",
    "name", { "A" })
  for _, row in ipairs(remaining:to_table()) do
    eq(row.has_not_ends_with_any_ignore_case, row.team == "blue",
      "group_has_not_ends_with_any_ignore_case")
  end
  remaining:close()
  local counts = {
    group_count_starts_with_all = { "count_starts_with_all",
      { "a", "an" } },
    group_count_ends_with_all = { "count_ends_with_all", { "a", "na" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], row.team == "red" and 1 or 0, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_starts_with_all = { "has_starts_with_all", { "a", "an" } },
    group_has_ends_with_all = { "has_ends_with_all", { "a", "na" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], row.team == "red", method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped prefix and suffix all-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_not_ends_with_any_ignore_case",
      "group_count_starts_with_all", "group_has_starts_with_all",
      "group_count_ends_with_all", "group_has_ends_with_all" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_ends_with_all("team", "name", { "a" }, "team")
  end)
  eq(ok, false, "group_has_ends_with_all accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_ends_with_all collision error: " .. tostring(err))
  df:close()
end)

test("grouped ignore-case prefix and suffix all-list helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_starts_with_all_ignore_case = {
      "count_starts_with_all_ignore_case", { "A", "AN" } },
    group_count_ends_with_all_ignore_case = {
      "count_ends_with_all_ignore_case", { "A", "NA" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], row.team == "red" and 1 or 0, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_starts_with_all_ignore_case = {
      "has_starts_with_all_ignore_case", { "A", "AN" } },
    group_has_ends_with_all_ignore_case = {
      "has_ends_with_all_ignore_case", { "A", "NA" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], row.team == "red", method)
    end
    grouped:close()
  end
  local starts = df:group_count_not_starts_with_any_ignore_case("team",
    "name", { "A", "B" })
  for _, row in ipairs(starts:to_table()) do
    eq(row.count_not_starts_with_any_ignore_case,
      row.team == "red" and 1 or 2,
      "group_count_not_starts_with_any_ignore_case")
  end
  starts:close()
  df:close()
end)

test("grouped ignore-case all-list prefix helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_starts_with_all_ignore_case",
      "group_has_starts_with_all_ignore_case",
      "group_count_ends_with_all_ignore_case",
      "group_has_ends_with_all_ignore_case",
      "group_count_not_starts_with_any_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_starts_with_all_ignore_case("team", "name", { "a" }, "team")
  end)
  eq(ok, false, "group_has_starts_with_all_ignore_case accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_starts_with_all_ignore_case collision error: " ..
    tostring(err))
  df:close()
end)

test("grouped not-all prefix and suffix helpers", function()
  local df = polars.read_csv(fixture)
  local starts = df:group_count_not_starts_with_all("team", "name", { "a" })
  for _, row in ipairs(starts:to_table()) do
    eq(row.count_not_starts_with_all, 2, "group_count_not_starts_with_all")
  end
  starts:close()
  local starts_flag = df:group_has_not_starts_with_all("team", "name",
    { "a" })
  for _, row in ipairs(starts_flag:to_table()) do
    eq(row.has_not_starts_with_all, true, "group_has_not_starts_with_all")
  end
  starts_flag:close()
  local ends = df:group_count_not_ends_with_all("team", "name", { "a" })
  for _, row in ipairs(ends:to_table()) do
    eq(row.count_not_ends_with_all, row.team == "blue" and 1 or 0,
      "group_count_not_ends_with_all")
  end
  ends:close()
  local ends_flag = df:group_has_not_ends_with_all("team", "name", { "a" })
  for _, row in ipairs(ends_flag:to_table()) do
    eq(row.has_not_ends_with_all, row.team == "blue",
      "group_has_not_ends_with_all")
  end
  ends_flag:close()
  local ends_ignore = df:group_count_not_ends_with_all_ignore_case("team",
    "name", { "A" })
  for _, row in ipairs(ends_ignore:to_table()) do
    eq(row.count_not_ends_with_all_ignore_case,
      row.team == "blue" and 1 or 0,
      "group_count_not_ends_with_all_ignore_case")
  end
  ends_ignore:close()
  df:close()
end)

test("grouped not-all prefix and suffix helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_starts_with_all",
      "group_has_not_starts_with_all", "group_count_not_ends_with_all",
      "group_has_not_ends_with_all",
      "group_count_not_ends_with_all_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_starts_with_all("team", "name", { "a" }, "team")
  end)
  eq(ok, false, "group_has_not_starts_with_all accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_starts_with_all collision error: " .. tostring(err))
  df:close()
end)

test("grouped not-all ignore-case and LIKE helpers", function()
  local df = polars.read_csv(fixture)
  local starts = df:group_count_not_starts_with_all_ignore_case("team",
    "name", { "A" })
  for _, row in ipairs(starts:to_table()) do
    eq(row.count_not_starts_with_all_ignore_case, 2,
      "group_count_not_starts_with_all_ignore_case")
  end
  starts:close()
  local starts_flag = df:group_has_not_starts_with_all_ignore_case("team",
    "name", { "A" })
  for _, row in ipairs(starts_flag:to_table()) do
    eq(row.has_not_starts_with_all_ignore_case, true,
      "group_has_not_starts_with_all_ignore_case")
  end
  starts_flag:close()
  local ends_flag = df:group_has_not_ends_with_all_ignore_case("team",
    "name", { "A" })
  for _, row in ipairs(ends_flag:to_table()) do
    eq(row.has_not_ends_with_all_ignore_case, row.team == "blue",
      "group_has_not_ends_with_all_ignore_case")
  end
  ends_flag:close()
  local likes = df:group_count_like_any("team", "name", { "a%", "b%" })
  for _, row in ipairs(likes:to_table()) do
    eq(row.count_like_any, row.team == "red" and 2 or 0,
      "group_count_like_any")
  end
  likes:close()
  local like_flag = df:group_has_like_any("team", "name", { "a%", "b%" })
  for _, row in ipairs(like_flag:to_table()) do
    eq(row.has_like_any, row.team == "red", "group_has_like_any")
  end
  like_flag:close()
  df:close()
end)

test("grouped not-all ignore-case and LIKE helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_starts_with_all_ignore_case",
      "group_has_not_starts_with_all_ignore_case",
      "group_has_not_ends_with_all_ignore_case",
      "group_count_like_any", "group_has_like_any" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_like_any("team", "name", { "a%" }, "team")
  end)
  eq(ok, false, "group_has_like_any accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_like_any collision error: " .. tostring(err))
  df:close()
end)

test("grouped LIKE and ignore-case helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_like_any_ignore_case = {
      "count_like_any_ignore_case", { "A%", "B%" } },
    group_count_not_like_any = { "count_not_like_any", { "a%", "b%" } },
    group_count_like_all = { "count_like_all", { "a%", "%a" } },
  }
  for method, spec in pairs(counts) do
    local output, patterns = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_like_any_ignore_case" then
        want = row.team == "red" and 2 or 0
      elseif method == "group_count_not_like_any" then
        want = row.team == "red" and 1 or 2
      else
        want = row.team == "red" and 1 or 0
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_like_any_ignore_case = {
      "has_like_any_ignore_case", { "A%", "B%" } },
    group_has_not_like_any = { "has_not_like_any", { "a%", "b%" } },
  }
  for method, spec in pairs(flags) do
    local output, patterns = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_like_any_ignore_case" then
        want = row.team == "red"
      else
        want = true
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped LIKE and ignore-case helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_like_any_ignore_case",
      "group_has_like_any_ignore_case", "group_count_not_like_any",
      "group_has_not_like_any", "group_count_like_all" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a%" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_count_like_all("team", "name", { "a%" }, "team")
  end)
  eq(ok, false, "group_count_like_all accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_count_like_all collision error: " .. tostring(err))
  df:close()
end)

test("grouped LIKE all-list helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_not_like_all = { "count_not_like_all", { "a%", "%a" } },
    group_count_like_all_ignore_case = {
      "count_like_all_ignore_case", { "A%", "%A" } },
  }
  for method, spec in pairs(counts) do
    local output, patterns = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_not_like_all" then
        want = 2
      else
        want = row.team == "red" and 1 or 0
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_like_all = { "has_like_all", { "a%", "%a" } },
    group_has_like_all_ignore_case = {
      "has_like_all_ignore_case", { "A%", "%A" } },
    group_has_not_like_all = { "has_not_like_all", { "a%", "%a" } },
  }
  for method, spec in pairs(flags) do
    local output, patterns = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_not_like_all" then
        want = true
      else
        want = row.team == "red"
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped LIKE all-list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_like_all",
      "group_count_not_like_all", "group_has_not_like_all",
      "group_count_like_all_ignore_case",
      "group_has_like_all_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a%" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_like_all("team", "name", { "a%" }, "team")
  end)
  eq(ok, false, "group_has_like_all accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_like_all collision error: " .. tostring(err))
  df:close()
end)

test("grouped LIKE single and negative ignore-case helpers", function()
  local df = polars.read_csv(fixture)
  local count = df:group_count_like("team", "name", "a%")
  for _, row in ipairs(count:to_table()) do
    eq(row.count_like, row.team == "red" and 1 or 0, "group_count_like")
  end
  count:close()
  local marked = df:group_has_like("team", "name", "a%")
  for _, row in ipairs(marked:to_table()) do
    eq(row.has_like, row.team == "red", "group_has_like")
  end
  marked:close()
  local partial = df:group_count_not_like_all_ignore_case("team", "name",
    { "A%", "%A" })
  for _, row in ipairs(partial:to_table()) do
    eq(row.count_not_like_all_ignore_case, 2,
      "group_count_not_like_all_ignore_case")
  end
  partial:close()
  local partial_flag = df:group_has_not_like_all_ignore_case("team",
    "name", { "A%", "%A" })
  for _, row in ipairs(partial_flag:to_table()) do
    eq(row.has_not_like_all_ignore_case, true,
      "group_has_not_like_all_ignore_case")
  end
  partial_flag:close()
  local none_flag = df:group_has_not_like_any_ignore_case("team", "name",
    { "A%", "B%" })
  for _, row in ipairs(none_flag:to_table()) do
    eq(row.has_not_like_any_ignore_case, true,
      "group_has_not_like_any_ignore_case")
  end
  none_flag:close()
  df:close()
end)

test("grouped LIKE single and negative ignore-case helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_like", "group_has_like" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", "a%") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty pattern")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " pattern error: " .. tostring(err))
  end
  for _, method in ipairs({ "group_count_not_like_all_ignore_case",
      "group_has_not_like_all_ignore_case",
      "group_has_not_like_any_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "a%" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_like("team", "name", "a%", "team")
  end)
  eq(ok, false, "group_has_like accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_like collision error: " .. tostring(err))
  df:close()
end)

test("grouped LIKE single-pattern variants", function()
  local df = polars.read_csv(fixture)
  local counts = df:group_count_like_ignore_case("team", "name", "A%")
  for _, row in ipairs(counts:to_table()) do
    eq(row.count_like_ignore_case, row.team == "red" and 1 or 0,
      "group_count_like_ignore_case")
  end
  counts:close()
  local flags = df:group_has_like_ignore_case("team", "name", "A%")
  for _, row in ipairs(flags:to_table()) do
    eq(row.has_like_ignore_case, row.team == "red",
      "group_has_like_ignore_case")
  end
  flags:close()
  local negative = df:group_count_not_like("team", "name", "a%")
  for _, row in ipairs(negative:to_table()) do
    eq(row.count_not_like, 2, "group_count_not_like")
  end
  negative:close()
  local negative_flag = df:group_has_not_like("team", "name", "a%")
  for _, row in ipairs(negative_flag:to_table()) do
    eq(row.has_not_like, true, "group_has_not_like")
  end
  negative_flag:close()
  local any_ignore = df:group_count_not_like_any_ignore_case("team",
    "name", { "A%", "B%" })
  for _, row in ipairs(any_ignore:to_table()) do
    eq(row.count_not_like_any_ignore_case,
      row.team == "red" and 1 or 2,
      "group_count_not_like_any_ignore_case")
  end
  any_ignore:close()
  df:close()
end)

test("grouped LIKE single-pattern variants reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_like_ignore_case",
      "group_has_like_ignore_case", "group_count_not_like",
      "group_has_not_like" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", "a%") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty pattern")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " pattern error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_count_not_like_any_ignore_case("team", "name", {})
  end)
  eq(ok, false, "group_count_not_like_any_ignore_case accepted empty list")
  truthy(tostring(err):find("non-empty", 1, true),
    "group_count_not_like_any_ignore_case list error: " .. tostring(err))
  ok, err = pcall(function()
    df:group_has_not_like("team", "name", "a%", "team")
  end)
  eq(ok, false, "group_has_not_like accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_like collision error: " .. tostring(err))
  df:close()
end)

test("grouped LIKE ignore-case and equality helpers", function()
  local df = polars.read_csv(fixture)
  local not_like = df:group_count_not_like_ignore_case("team", "name", "A%")
  for _, row in ipairs(not_like:to_table()) do
    eq(row.count_not_like_ignore_case, 2,
      "group_count_not_like_ignore_case")
  end
  not_like:close()
  local not_like_flag = df:group_has_not_like_ignore_case("team", "name",
    "A%")
  for _, row in ipairs(not_like_flag:to_table()) do
    eq(row.has_not_like_ignore_case, true,
      "group_has_not_like_ignore_case")
  end
  not_like_flag:close()
  local equals = df:group_count_equals("team", "name", "ana")
  for _, row in ipairs(equals:to_table()) do
    eq(row.count_equals, row.team == "red" and 1 or 0, "group_count_equals")
  end
  equals:close()
  local equals_flag = df:group_has_equals("team", "name", "ana")
  for _, row in ipairs(equals_flag:to_table()) do
    eq(row.has_equals, row.team == "red", "group_has_equals")
  end
  equals_flag:close()
  local not_equals = df:group_count_not_equals("team", "name", "ana")
  for _, row in ipairs(not_equals:to_table()) do
    eq(row.count_not_equals, 2, "group_count_not_equals")
  end
  not_equals:close()
  df:close()
end)

test("grouped LIKE ignore-case and equality helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_like_ignore_case",
      "group_has_not_like_ignore_case", "group_count_equals",
      "group_has_equals", "group_count_not_equals" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", "x") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty value")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " value error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_equals("team", "name", "ana", "team")
  end)
  eq(ok, false, "group_has_equals accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_equals collision error: " .. tostring(err))
  df:close()
end)

test("grouped equality ignore-case helpers", function()
  local df = polars.read_csv(fixture)
  local not_equals = df:group_has_not_equals("team", "name", "ana")
  for _, row in ipairs(not_equals:to_table()) do
    eq(row.has_not_equals, true, "group_has_not_equals")
  end
  not_equals:close()
  local equals = df:group_count_equals_ignore_case("team", "name", "ANA")
  for _, row in ipairs(equals:to_table()) do
    eq(row.count_equals_ignore_case, row.team == "red" and 1 or 0,
      "group_count_equals_ignore_case")
  end
  equals:close()
  local equals_flag = df:group_has_equals_ignore_case("team", "name", "ANA")
  for _, row in ipairs(equals_flag:to_table()) do
    eq(row.has_equals_ignore_case, row.team == "red",
      "group_has_equals_ignore_case")
  end
  equals_flag:close()
  local not_equals_ci = df:group_count_not_equals_ignore_case("team",
    "name", "ANA")
  for _, row in ipairs(not_equals_ci:to_table()) do
    eq(row.count_not_equals_ignore_case, 2,
      "group_count_not_equals_ignore_case")
  end
  not_equals_ci:close()
  local not_equals_ci_flag = df:group_has_not_equals_ignore_case("team",
    "name", "ANA")
  for _, row in ipairs(not_equals_ci_flag:to_table()) do
    eq(row.has_not_equals_ignore_case, true,
      "group_has_not_equals_ignore_case")
  end
  not_equals_ci_flag:close()
  df:close()
end)

test("grouped equality ignore-case helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_not_equals",
      "group_count_equals_ignore_case", "group_has_equals_ignore_case",
      "group_count_not_equals_ignore_case",
      "group_has_not_equals_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", "x") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty value")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " value error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_equals("team", "name", "ana", "team")
  end)
  eq(ok, false, "group_has_not_equals accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_equals collision error: " .. tostring(err))
  df:close()
end)

test("grouped equality list helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_equals_any = { "count_equals_any", { "ana", "bia" } },
    group_count_equals_any_ignore_case = {
      "count_equals_any_ignore_case", { "ANA", "BIA" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], row.team == "red" and 2 or 0, method)
    end
    grouped:close()
  end
  local not_any = df:group_count_not_equals_any("team", "name", { "ana" })
  for _, row in ipairs(not_any:to_table()) do
    eq(row.count_not_equals_any, 2, "group_count_not_equals_any")
  end
  not_any:close()
  local flags = {
    group_has_equals_any = { "has_equals_any", { "ana", "bia" } },
    group_has_equals_any_ignore_case = {
      "has_equals_any_ignore_case", { "ANA", "BIA" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], row.team == "red", method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped equality list helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_equals_any",
      "group_has_equals_any", "group_count_equals_any_ignore_case",
      "group_has_equals_any_ignore_case",
      "group_count_not_equals_any" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "x" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_equals_any("team", "name", { "ana" }, "team")
  end)
  eq(ok, false, "group_has_equals_any accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_equals_any collision error: " .. tostring(err))
  df:close()
end)

test("grouped equality complements and non-empty helpers", function()
  local df = polars.read_csv(fixture)
  local not_any = df:group_has_not_equals_any("team", "name", { "ana" })
  for _, row in ipairs(not_any:to_table()) do
    eq(row.has_not_equals_any, true, "group_has_not_equals_any")
  end
  not_any:close()
  local not_any_ci = df:group_count_not_equals_any_ignore_case("team",
    "name", { "ANA" })
  for _, row in ipairs(not_any_ci:to_table()) do
    eq(row.count_not_equals_any_ignore_case, 2,
      "group_count_not_equals_any_ignore_case")
  end
  not_any_ci:close()
  local not_any_ci_flag = df:group_has_not_equals_any_ignore_case("team",
    "name", { "ANA" })
  for _, row in ipairs(not_any_ci_flag:to_table()) do
    eq(row.has_not_equals_any_ignore_case, true,
      "group_has_not_equals_any_ignore_case")
  end
  not_any_ci_flag:close()
  local nonempty = df:group_count_not_empty_string("team", "name")
  for _, row in ipairs(nonempty:to_table()) do
    eq(row.count_not_empty_string, row.team == "red" and 3 or 2,
      "group_count_not_empty_string")
  end
  nonempty:close()
  local nonempty_flag = df:group_has_not_empty_string("team", "name")
  for _, row in ipairs(nonempty_flag:to_table()) do
    eq(row.has_not_empty_string, true, "group_has_not_empty_string")
  end
  nonempty_flag:close()
  df:close()
end)

test("grouped equality complements and non-empty helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_not_equals_any",
      "group_count_not_equals_any_ignore_case",
      "group_has_not_equals_any_ignore_case" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", { "x" })
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_count_not_empty_string("team", "score")
  end)
  eq(ok, false, "group_count_not_empty_string accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "group_count_not_empty_string dtype error: " .. tostring(err))
  ok, err = pcall(function()
    df:group_has_not_empty_string("team", "name", "team")
  end)
  eq(ok, false, "group_has_not_empty_string accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_empty_string collision error: " .. tostring(err))
  df:close()
end)

test("grouped null helpers", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_null", "group_has_null" }) do
    local output = method:gsub("^group_", "")
    local grouped = df[method](df, "team", "score")
    for _, row in ipairs(grouped:to_table()) do
      if method == "group_count_null" then
        eq(row[output], 0, method)
      else
        eq(row[output], false, method)
      end
    end
    grouped:close()
  end
  local not_null = df:group_count_not_null("team", "score")
  for _, row in ipairs(not_null:to_table()) do
    eq(row.count_not_null, row.team == "red" and 3 or 2,
      "group_count_not_null")
  end
  not_null:close()
  local not_null_flag = df:group_has_not_null("team", "score")
  for _, row in ipairs(not_null_flag:to_table()) do
    eq(row.has_not_null, true, "group_has_not_null")
  end
  not_null_flag:close()
  local empty = df:group_count_null_or_empty_string("team", "name")
  for _, row in ipairs(empty:to_table()) do
    eq(row.count_null_or_empty_string, 0,
      "group_count_null_or_empty_string")
  end
  empty:close()
  df:close()
end)

test("grouped null helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_null", "group_has_null",
      "group_count_not_null", "group_has_not_null" }) do
    local ok, err = pcall(function() df[method](df, "team", "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("is not a column", 1, true),
      method .. " column error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_count_null("team", "score", "team")
  end)
  eq(ok, false, "group_count_null accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_count_null collision error: " .. tostring(err))
  ok, err = pcall(function()
    df:group_count_null_or_empty_string("team", "score")
  end)
  eq(ok, false, "group_count_null_or_empty_string accepted numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "group_count_null_or_empty_string dtype error: " .. tostring(err))
  df:close()
end)

test("grouped null/empty and whitespace complement helpers", function()
  local df = polars.read_csv(fixture)
  local has_empty = df:group_has_null_or_empty_string("team", "name")
  for _, row in ipairs(has_empty:to_table()) do
    eq(row.has_null_or_empty_string, false,
      "group_has_null_or_empty_string")
  end
  has_empty:close()
  local not_empty = df:group_count_not_null_or_empty_string("team", "name")
  for _, row in ipairs(not_empty:to_table()) do
    eq(row.count_not_null_or_empty_string, row.team == "red" and 3 or 2,
      "group_count_not_null_or_empty_string")
  end
  not_empty:close()
  local not_empty_flag = df:group_has_not_null_or_empty_string("team",
    "name")
  for _, row in ipairs(not_empty_flag:to_table()) do
    eq(row.has_not_null_or_empty_string, true,
      "group_has_not_null_or_empty_string")
  end
  not_empty_flag:close()
  local not_ws = df:group_count_not_whitespace("team", "name")
  for _, row in ipairs(not_ws:to_table()) do
    eq(row.count_not_whitespace, row.team == "red" and 3 or 2,
      "group_count_not_whitespace")
  end
  not_ws:close()
  local not_ws_flag = df:group_has_not_whitespace("team", "name")
  for _, row in ipairs(not_ws_flag:to_table()) do
    eq(row.has_not_whitespace, true, "group_has_not_whitespace")
  end
  not_ws_flag:close()
  df:close()
end)

test("grouped null/empty and whitespace complement helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_null_or_empty_string",
      "group_count_not_null_or_empty_string",
      "group_has_not_null_or_empty_string",
      "group_count_not_whitespace", "group_has_not_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_whitespace("team", "name", "team")
  end)
  eq(ok, false, "group_has_not_whitespace accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_whitespace collision error: " .. tostring(err))
  df:close()
end)

test("grouped negative character-class helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_not_letter = "count_not_letter",
    group_count_not_alphanumeric = "count_not_alphanumeric",
  }
  for method, output in pairs(counts) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], 0, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_not_letter = "has_not_letter",
    group_has_not_alphanumeric = "has_not_alphanumeric",
  }
  for method, output in pairs(flags) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], false, method)
    end
    grouped:close()
  end
  local punctuation = df:group_has_not_punctuation("team", "name")
  for _, row in ipairs(punctuation:to_table()) do
    eq(row.has_not_punctuation, true, "group_has_not_punctuation")
  end
  punctuation:close()
  df:close()
end)

test("grouped negative character-class helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_letter",
      "group_has_not_letter", "group_count_not_alphanumeric",
      "group_has_not_alphanumeric", "group_has_not_punctuation" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_punctuation("team", "name", "team")
  end)
  eq(ok, false, "group_has_not_punctuation accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_punctuation collision error: " .. tostring(err))
  df:close()
end)

test("more grouped negative character-class helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_not_punctuation = "count_not_punctuation",
    group_count_not_digit = "count_not_digit",
    group_count_not_uppercase = "count_not_uppercase",
  }
  for method, output in pairs(counts) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], row.team == "red" and 3 or 2, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_not_digit = "has_not_digit",
    group_has_not_uppercase = "has_not_uppercase",
  }
  for method, output in pairs(flags) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], true, method)
    end
    grouped:close()
  end
  df:close()
end)

test("more grouped negative character-class helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_punctuation",
      "group_count_not_digit", "group_has_not_digit",
      "group_count_not_uppercase", "group_has_not_uppercase" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_digit("team", "name", "team")
  end)
  eq(ok, false, "group_has_not_digit accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_digit collision error: " .. tostring(err))
  df:close()
end)

test("grouped lowercase and control negative helpers", function()
  local df = polars.read_csv(fixture)
  local lowercase = df:group_count_not_lowercase("team", "name")
  for _, row in ipairs(lowercase:to_table()) do
    eq(row.count_not_lowercase, 0, "group_count_not_lowercase")
  end
  lowercase:close()
  local lowercase_flag = df:group_has_not_lowercase("team", "name")
  for _, row in ipairs(lowercase_flag:to_table()) do
    eq(row.has_not_lowercase, false, "group_has_not_lowercase")
  end
  lowercase_flag:close()
  local control = df:group_count_not_control("team", "name")
  for _, row in ipairs(control:to_table()) do
    eq(row.count_not_control, row.team == "red" and 3 or 2,
      "group_count_not_control")
  end
  control:close()
  local control_flag = df:group_has_not_control("team", "name")
  for _, row in ipairs(control_flag:to_table()) do
    eq(row.has_not_control, true, "group_has_not_control")
  end
  control_flag:close()
  local space_flag = df:group_has_not_space("team", "name")
  for _, row in ipairs(space_flag:to_table()) do
    eq(row.has_not_space, true, "group_has_not_space")
  end
  space_flag:close()
  df:close()
end)

test("grouped lowercase and control negative helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_lowercase",
      "group_has_not_lowercase", "group_count_not_control",
      "group_has_not_control", "group_has_not_space" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_space("team", "name", "team")
  end)
  eq(ok, false, "group_has_not_space accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_space collision error: " .. tostring(err))
  df:close()
end)

test("grouped whitespace character negative helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_not_space = "count_not_space",
    group_count_not_tab = "count_not_tab",
    group_count_not_newline = "count_not_newline",
  }
  for method, output in pairs(counts) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], row.team == "red" and 3 or 2, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_not_tab = "has_not_tab",
    group_has_not_newline = "has_not_newline",
  }
  for method, output in pairs(flags) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], true, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped whitespace character negative helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_space", "group_count_not_tab",
      "group_has_not_tab", "group_count_not_newline",
      "group_has_not_newline" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_tab("team", "name", "team")
  end)
  eq(ok, false, "group_has_not_tab accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_tab collision error: " .. tostring(err))
  df:close()
end)

test("grouped carriage-return and ignore-case literal helpers", function()
  local df = polars.read_csv(fixture)
  local cr = df:group_count_not_carriage_return("team", "name")
  for _, row in ipairs(cr:to_table()) do
    eq(row.count_not_carriage_return, row.team == "red" and 3 or 2,
      "group_count_not_carriage_return")
  end
  cr:close()
  local cr_flag = df:group_has_not_carriage_return("team", "name")
  for _, row in ipairs(cr_flag:to_table()) do
    eq(row.has_not_carriage_return, true,
      "group_has_not_carriage_return")
  end
  cr_flag:close()
  local contains = df:group_count_contains_ignore_case("team", "name", "AN")
  for _, row in ipairs(contains:to_table()) do
    eq(row.count_contains_ignore_case, row.team == "red" and 1 or 0,
      "group_count_contains_ignore_case")
  end
  contains:close()
  local contains_flag = df:group_has_contains_ignore_case("team", "name",
    "AN")
  for _, row in ipairs(contains_flag:to_table()) do
    eq(row.has_contains_ignore_case, row.team == "red",
      "group_has_contains_ignore_case")
  end
  contains_flag:close()
  local starts = df:group_count_starts_with_ignore_case("team", "name", "A")
  for _, row in ipairs(starts:to_table()) do
    eq(row.count_starts_with_ignore_case, row.team == "red" and 1 or 0,
      "group_count_starts_with_ignore_case")
  end
  starts:close()
  df:close()
end)

test("grouped carriage-return and ignore-case literal helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_carriage_return",
      "group_has_not_carriage_return" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "group_count_contains_ignore_case",
      "group_has_contains_ignore_case",
      "group_count_starts_with_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", "a") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " literal error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_contains_ignore_case("team", "name", "a", "team")
  end)
  eq(ok, false, "group_has_contains_ignore_case accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_contains_ignore_case collision error: " .. tostring(err))
  df:close()
end)

test("grouped starts/ends ignore-case and negative helpers", function()
  local df = polars.read_csv(fixture)
  local starts_flag = df:group_has_starts_with_ignore_case("team", "name",
    "A")
  for _, row in ipairs(starts_flag:to_table()) do
    eq(row.has_starts_with_ignore_case, row.team == "red",
      "group_has_starts_with_ignore_case")
  end
  starts_flag:close()
  local ends = df:group_count_ends_with_ignore_case("team", "name", "A")
  for _, row in ipairs(ends:to_table()) do
    eq(row.count_ends_with_ignore_case, row.team == "red" and 3 or 1,
      "group_count_ends_with_ignore_case")
  end
  ends:close()
  local ends_flag = df:group_has_ends_with_ignore_case("team", "name", "A")
  for _, row in ipairs(ends_flag:to_table()) do
    eq(row.has_ends_with_ignore_case, true,
      "group_has_ends_with_ignore_case")
  end
  ends_flag:close()
  local not_starts = df:group_count_not_starts_with("team", "name", "a")
  for _, row in ipairs(not_starts:to_table()) do
    eq(row.count_not_starts_with, 2, "group_count_not_starts_with")
  end
  not_starts:close()
  local not_starts_flag = df:group_has_not_starts_with("team", "name", "a")
  for _, row in ipairs(not_starts_flag:to_table()) do
    eq(row.has_not_starts_with, true, "group_has_not_starts_with")
  end
  not_starts_flag:close()
  df:close()
end)

test("grouped starts/ends ignore-case and negative helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_starts_with_ignore_case",
      "group_count_ends_with_ignore_case",
      "group_has_ends_with_ignore_case", "group_count_not_starts_with",
      "group_has_not_starts_with" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", "a") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty affix")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " affix error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_starts_with("team", "name", "a", "team")
  end)
  eq(ok, false, "group_has_not_starts_with accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_starts_with collision error: " .. tostring(err))
  df:close()
end)

test("grouped negative prefix and suffix single-pattern helpers", function()
  local df = polars.read_csv(fixture)
  local not_ends = df:group_count_not_ends_with("team", "name", "a")
  for _, row in ipairs(not_ends:to_table()) do
    eq(row.count_not_ends_with, row.team == "blue" and 1 or 0,
      "group_count_not_ends_with")
  end
  not_ends:close()
  local not_ends_flag = df:group_has_not_ends_with("team", "name", "a")
  for _, row in ipairs(not_ends_flag:to_table()) do
    eq(row.has_not_ends_with, row.team == "blue",
      "group_has_not_ends_with")
  end
  not_ends_flag:close()
  local not_starts_ci = df:group_count_not_starts_with_ignore_case("team",
    "name", "A")
  for _, row in ipairs(not_starts_ci:to_table()) do
    eq(row.count_not_starts_with_ignore_case, 2,
      "group_count_not_starts_with_ignore_case")
  end
  not_starts_ci:close()
  local not_starts_ci_flag = df:group_has_not_starts_with_ignore_case(
    "team", "name", "A")
  for _, row in ipairs(not_starts_ci_flag:to_table()) do
    eq(row.has_not_starts_with_ignore_case, true,
      "group_has_not_starts_with_ignore_case")
  end
  not_starts_ci_flag:close()
  local not_ends_ci = df:group_count_not_ends_with_ignore_case("team",
    "name", "A")
  for _, row in ipairs(not_ends_ci:to_table()) do
    eq(row.count_not_ends_with_ignore_case, row.team == "blue" and 1 or 0,
      "group_count_not_ends_with_ignore_case")
  end
  not_ends_ci:close()
  df:close()
end)

test("grouped negative affix single-pattern helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_not_ends_with",
      "group_has_not_ends_with", "group_count_not_starts_with_ignore_case",
      "group_has_not_starts_with_ignore_case",
      "group_count_not_ends_with_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", "a") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty affix")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " affix error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_ends_with("team", "name", "a", "team")
  end)
  eq(ok, false, "group_has_not_ends_with accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_ends_with collision error: " .. tostring(err))
  df:close()
end)

test("grouped negative contains and suffix ignore-case helpers", function()
  local df = polars.read_csv(fixture)
  local ends_flag = df:group_has_not_ends_with_ignore_case("team", "name",
    "A")
  for _, row in ipairs(ends_flag:to_table()) do
    eq(row.has_not_ends_with_ignore_case, row.team == "blue",
      "group_has_not_ends_with_ignore_case")
  end
  ends_flag:close()
  local counts = {
    group_count_not_contains = { "count_not_contains", "an" },
    group_count_not_contains_ignore_case = {
      "count_not_contains_ignore_case", "AN" },
  }
  for method, spec in pairs(counts) do
    local output, needle = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", needle)
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], 2, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_not_contains = { "has_not_contains", "an" },
    group_has_not_contains_ignore_case = {
      "has_not_contains_ignore_case", "AN" },
  }
  for method, spec in pairs(flags) do
    local output, needle = spec[1], spec[2]
    local grouped = df[method](df, "team", "name", needle)
    for _, row in ipairs(grouped:to_table()) do
      eq(row[output], true, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped negative contains helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_not_ends_with_ignore_case",
      "group_count_not_contains", "group_has_not_contains",
      "group_count_not_contains_ignore_case",
      "group_has_not_contains_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", "a") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", "") end)
    eq(ok, false, method .. " accepted an empty literal")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " literal error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_not_contains("team", "name", "a", "team")
  end)
  eq(ok, false, "group_has_not_contains accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_not_contains collision error: " .. tostring(err))
  df:close()
end)

test("grouped string length statistics", function()
  local df = polars.read_csv(fixture)
  local expected = {
    group_min_length = "min_length",
    group_max_length = "max_length",
    group_sum_length = "sum_length",
    group_avg_length = "avg_length",
    group_count_distinct_length = "count_distinct_length",
  }
  for method, output in pairs(expected) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_min_length" or method == "group_max_length"
          or method == "group_avg_length" then
        want = row.team == "red" and 3 or 4
      elseif method == "group_sum_length" then
        want = row.team == "red" and 9 or 8
      else
        want = 1
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped string length statistics reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_min_length", "group_max_length",
      "group_sum_length", "group_avg_length",
      "group_count_distinct_length" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_sum_length("team", "name", "team")
  end)
  eq(ok, false, "group_sum_length accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_sum_length collision error: " .. tostring(err))
  df:close()
end)

test("length threshold filters and counts", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "filter_length_eq", args = { 3 }, rows = 3 },
    { method = "filter_length_gt", args = { 3 }, rows = 2 },
    { method = "filter_length_lt", args = { 3 }, rows = 0 },
    { method = "filter_length_between", args = { 3, 3 }, rows = 3 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "name", unpack(case.args))
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  eq(df:count_length_between("name", 3, 4), 5)
  df:close()
end)

test("length threshold helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_length_eq", "filter_length_gt",
      "filter_length_lt" }) do
    local ok, err = pcall(function() df[method](df, "score", 3) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", -1) end)
    eq(ok, false, method .. " accepted a negative length")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " length error: " .. tostring(err))
  end
  for _, method in ipairs({ "filter_length_between",
      "count_length_between" }) do
    local ok, err = pcall(function() df[method](df, "name", 4, 3) end)
    eq(ok, false, method .. " accepted inverted bounds")
    truthy(tostring(err):find("must not exceed", 1, true),
      method .. " bounds error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:filter_length_eq("name", 1.5)
  end)
  eq(ok, false, "filter_length_eq accepted a fractional length")
  truthy(tostring(err):find("non-negative integer", 1, true),
    "filter_length_eq fractional error: " .. tostring(err))
  df:close()
end)

test("additional length filters and counts", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_length_gte", "filter_length_lte" }) do
    local filtered = df[method](df, "name", 3)
    eq(filtered:shape(), method == "filter_length_gte" and 5 or 3, method)
    filtered:close()
  end
  eq(df:count_length_eq("name", 3), 3)
  eq(df:count_length_gt("name", 3), 2)
  eq(df:count_length_lt("name", 3), 0)
  df:close()
end)

test("additional length filters and counts reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_length_gte", "filter_length_lte",
      "count_length_eq", "count_length_gt", "count_length_lt" }) do
    local ok, err = pcall(function() df[method](df, "score", 3) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", -1) end)
    eq(ok, false, method .. " accepted a negative length")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " length error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", 1.5) end)
    eq(ok, false, method .. " accepted a fractional length")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " fractional error: " .. tostring(err))
  end
  df:close()
end)

test("string length complement helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:count_length_gte("name", 3), 5)
  eq(df:count_length_lte("name", 3), 3)
  local not_eq = df:filter_length_not_eq("name", 3)
  eq(not_eq:shape(), 2)
  not_eq:close()
  local outside = df:filter_length_not_between("name", 3, 3)
  eq(outside:shape(), 2)
  outside:close()
  eq(df:count_length_not_between("name", 3, 3), 2)
  df:close()
end)

test("string length complement helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_length_gte", "count_length_lte",
      "filter_length_not_eq" }) do
    local ok, err = pcall(function() df[method](df, "score", 3) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "filter_length_not_between",
      "count_length_not_between" }) do
    local ok, err = pcall(function() df[method](df, "score", 3, 4) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:filter_length_not_eq("name", -1)
  end)
  eq(ok, false, "filter_length_not_eq accepted a negative length")
  truthy(tostring(err):find("non-negative integer", 1, true),
    "filter_length_not_eq length error: " .. tostring(err))
  for _, method in ipairs({ "filter_length_not_between",
      "count_length_not_between" }) do
    local call_ok, call_err = pcall(function()
      df[method](df, "name", 4, 3)
    end)
    eq(call_ok, false, method .. " accepted inverted bounds")
    truthy(tostring(call_err):find("must not exceed", 1, true),
      method .. " bounds error: " .. tostring(call_err))
  end
  df:close()
end)

test("string length markers", function()
  local df = polars.read_csv(fixture)
  local expected = {
    is_length_eq = true,
    is_length_gt = false,
    is_length_lt = false,
    is_length_gte = true,
    is_length_lte = true,
  }
  for method, want in pairs(expected) do
    local marked = df[method](df, "name", 3)
    eq(marked:to_table()[1][method], want, method)
    marked:close()
  end
  df:close()
end)

test("string length markers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_length_eq", "is_length_gt",
      "is_length_lt", "is_length_gte", "is_length_lte" }) do
    local ok, err = pcall(function() df[method](df, "score", 3) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", -1) end)
    eq(ok, false, method .. " accepted a negative length")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " length error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:is_length_eq("name", 3, "name")
  end)
  eq(ok, false, "is_length_eq accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "is_length_eq collision error: " .. tostring(err))
  df:close()
end)

test("additional length markers and presence checks", function()
  local df = polars.read_csv(fixture)
  local not_eq = df:is_length_not_eq("name", 3)
  eq(not_eq:to_table()[1].is_length_not_eq, false)
  not_eq:close()
  local between = df:is_length_between("name", 3, 4)
  eq(between:to_table()[1].is_length_between, true)
  between:close()
  local outside = df:is_length_not_between("name", 3, 3)
  eq(outside:to_table()[1].is_length_not_between, false)
  outside:close()
  eq(df:has_length_eq("name", 3), true)
  eq(df:has_length_gt("name", 3), true)
  df:close()
end)

test("additional length markers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_length_not_eq", "has_length_eq",
      "has_length_gt" }) do
    local ok, err = pcall(function() df[method](df, "score", 3) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", -1) end)
    eq(ok, false, method .. " accepted a negative length")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " length error: " .. tostring(err))
  end
  for _, method in ipairs({ "is_length_between",
      "is_length_not_between" }) do
    local ok, err = pcall(function()
      df[method](df, "name", 4, 3)
    end)
    eq(ok, false, method .. " accepted inverted bounds")
    truthy(tostring(err):find("must not exceed", 1, true),
      method .. " bounds error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:is_length_between("name", 3, 4, "name")
  end)
  eq(ok, false, "is_length_between accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "is_length_between collision error: " .. tostring(err))
  df:close()
end)

test("remaining length presence checks", function()
  local df = polars.read_csv(fixture)
  eq(df:has_length_lt("name", 3), false)
  eq(df:has_length_gte("name", 3), true)
  eq(df:has_length_lte("name", 3), true)
  eq(df:has_length_between("name", 3, 4), true)
  eq(df:has_length_not_between("name", 3, 3), true)
  df:close()
end)

test("remaining length presence checks reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_length_lt", "has_length_gte",
      "has_length_lte" }) do
    local ok, err = pcall(function() df[method](df, "score", 3) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", -1) end)
    eq(ok, false, method .. " accepted a negative length")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " length error: " .. tostring(err))
  end
  for _, method in ipairs({ "has_length_between",
      "has_length_not_between" }) do
    local ok, err = pcall(function() df[method](df, "name", 4, 3) end)
    eq(ok, false, method .. " accepted inverted bounds")
    truthy(tostring(err):find("must not exceed", 1, true),
      method .. " bounds error: " .. tostring(err))
  end
  df:close()
end)

test("literal wrappers", function()
  local df = polars.read_csv(fixture)
  local expected = {
    square_bracket = "[ana]",
    brace_str = "{ana}",
    angle_bracket = "<ana>",
    double_quote_str = '"ana"',
    backtick_str = "`ana`",
  }
  for method, want in pairs(expected) do
    local wrapped = df[method](df, "name")
    eq(wrapped:to_table()[1][method], want, method)
    wrapped:close()
  end
  local named = df:square_bracket("name", "wrapped")
  eq(named:to_table()[1].wrapped, "[ana]")
  named:close()
  df:close()
end)

test("literal wrappers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "square_bracket", "brace_str",
      "angle_bracket", "double_quote_str", "backtick_str" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:brace_str("name", "name")
  end)
  eq(ok, false, "brace_str accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "brace_str collision error: " .. tostring(err))
  df:close()
end)

test("additional literal wrappers", function()
  local df = polars.read_csv(fixture)
  local expected = {
    equals_signs = "=ana=",
    pipe_str = "|ana|",
    slash_str = "/ana/",
    tilde_str = "~ana~",
    asterisk_str = "*ana*",
  }
  for method, want in pairs(expected) do
    local wrapped = df[method](df, "name")
    eq(wrapped:to_table()[1][method], want, method)
    wrapped:close()
  end
  local named = df:pipe_str("name", "wrapped")
  eq(named:to_table()[1].wrapped, "|ana|")
  named:close()
  df:close()
end)

test("additional literal wrappers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "equals_signs", "pipe_str", "slash_str",
      "tilde_str", "asterisk_str" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:slash_str("name", "name")
  end)
  eq(ok, false, "slash_str accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "slash_str collision error: " .. tostring(err))
  df:close()
end)

test("character position and drop helpers", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "second_char", "middle_char",
      "penultimate_char" }) do
    local value = df[method](df, "name")
    eq(value:to_table()[1][method], "n", method)
    value:close()
  end
  local left = df:drop_left("name", 1)
  eq(left:to_table()[1].drop_left, "na")
  left:close()
  local right = df:drop_right("name", 1)
  eq(right:to_table()[1].drop_right, "an")
  right:close()
  local zero = df:drop_right("name", 0)
  eq(zero:to_table()[1].drop_right, "ana")
  zero:close()
  df:close()
end)

test("character position and drop helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "second_char", "middle_char",
      "penultimate_char" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "drop_left", "drop_right" }) do
    local ok, err = pcall(function() df[method](df, "score", 1) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", -1) end)
    eq(ok, false, method .. " accepted a negative count")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " count error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:drop_left("name", 1, "name")
  end)
  eq(ok, false, "drop_left accepted a collision")
  truthy(tostring(err):find("already exists", 1, true),
    "drop_left collision error: " .. tostring(err))
  df:close()
end)

test("whitespace edge helpers", function()
  local df = polars.read_csv(fixture)
  local trimmed = df:is_trimmed("name")
  eq(trimmed:to_table()[1].is_trimmed, true)
  trimmed:close()
  local leading = df:has_leading_whitespace("name")
  eq(leading:to_table()[1].has_leading_whitespace, false)
  leading:close()
  local trailing = df:has_trailing_whitespace("name")
  eq(trailing:to_table()[1].has_trailing_whitespace, false)
  trailing:close()
  eq(df:count_has_leading_whitespace("name"), 0)
  eq(df:count_has_trailing_whitespace("name"), 0)
  df:close()
end)

test("whitespace edge helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "is_trimmed", "has_leading_whitespace",
      "has_trailing_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "count_has_leading_whitespace",
      "count_has_trailing_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:has_leading_whitespace("name", "name")
  end)
  eq(ok, false, "has_leading_whitespace accepted a colliding marker")
  truthy(tostring(err):find("already exists", 1, true),
    "has_leading_whitespace collision error: " .. tostring(err))
  df:close()
end)

test("whitespace complement helpers", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_not_leading_whitespace",
      "has_not_trailing_whitespace" }) do
    local marked = df[method](df, "name")
    eq(marked:to_table()[1][method], true, method)
    marked:close()
  end
  eq(df:count_not_has_leading_whitespace("name"), 5)
  eq(df:count_not_has_trailing_whitespace("name"), 5)
  local trimmed = df:filter_is_trimmed("name")
  eq(trimmed:shape(), 5)
  trimmed:close()
  df:close()
end)

test("whitespace complement helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_not_leading_whitespace",
      "has_not_trailing_whitespace", "count_not_has_leading_whitespace",
      "count_not_has_trailing_whitespace", "filter_is_trimmed" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:has_not_leading_whitespace("name", "name")
  end)
  eq(ok, false, "has_not_leading_whitespace accepted a collision")
  truthy(tostring(err):find("already exists", 1, true),
    "has_not_leading_whitespace collision error: " .. tostring(err))
  df:close()
end)

test("whitespace edge filters and marker", function()
  local df = polars.read_csv(fixture)
  local leading = df:filter_has_leading_whitespace("name")
  eq(leading:shape(), 0)
  leading:close()
  local trailing = df:filter_has_trailing_whitespace("name")
  eq(trailing:shape(), 0)
  trailing:close()
  local not_leading = df:filter_not_has_leading_whitespace("name")
  eq(not_leading:shape(), 5)
  not_leading:close()
  local not_trailing = df:filter_not_has_trailing_whitespace("name")
  eq(not_trailing:shape(), 5)
  not_trailing:close()
  local edge = df:has_edge_whitespace("name")
  eq(edge:to_table()[1].has_edge_whitespace, false)
  edge:close()
  df:close()
end)

test("whitespace edge filters and marker reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_has_leading_whitespace",
      "filter_has_trailing_whitespace",
      "filter_not_has_leading_whitespace",
      "filter_not_has_trailing_whitespace", "has_edge_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:has_edge_whitespace("name", "name")
  end)
  eq(ok, false, "has_edge_whitespace accepted a collision")
  truthy(tostring(err):find("already exists", 1, true),
    "has_edge_whitespace collision error: " .. tostring(err))
  df:close()
end)

test("edge whitespace complement helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:count_edge_whitespace("name"), 0)
  local marked = df:has_not_edge_whitespace("name")
  eq(marked:to_table()[1].has_not_edge_whitespace, true)
  marked:close()
  eq(df:count_not_has_edge_whitespace("name"), 5)
  local with_edge = df:filter_has_edge_whitespace("name")
  eq(with_edge:shape(), 0)
  with_edge:close()
  local without_edge = df:filter_not_has_edge_whitespace("name")
  eq(without_edge:shape(), 5)
  without_edge:close()
  df:close()
end)

test("edge whitespace complement helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_edge_whitespace",
      "has_not_edge_whitespace", "count_not_has_edge_whitespace",
      "filter_has_edge_whitespace", "filter_not_has_edge_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:has_not_edge_whitespace("name", "name")
  end)
  eq(ok, false, "has_not_edge_whitespace accepted a collision")
  truthy(tostring(err):find("already exists", 1, true),
    "has_not_edge_whitespace collision error: " .. tostring(err))
  df:close()
end)

test("grouped edge whitespace helpers", function()
  local df = polars.read_csv(fixture)
  local counts = {
    group_count_edge_whitespace = "count_edge_whitespace",
    group_count_not_edge_whitespace = "count_not_edge_whitespace",
  }
  for method, output in pairs(counts) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_edge_whitespace" then
        want = 0
      else
        want = row.team == "red" and 3 or 2
      end
      eq(row[output], want, method)
    end
    grouped:close()
  end
  local flags = {
    group_has_edge_whitespace = "has_edge_whitespace",
    group_has_not_edge_whitespace = "has_not_edge_whitespace",
    group_has_leading_whitespace = "has_leading_whitespace",
  }
  for method, output in pairs(flags) do
    local grouped = df[method](df, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_has_not_edge_whitespace"
      eq(row[output], want, method)
    end
    grouped:close()
  end
  df:close()
end)

test("grouped edge whitespace helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_edge_whitespace",
      "group_has_edge_whitespace", "group_count_not_edge_whitespace",
      "group_has_not_edge_whitespace", "group_has_leading_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_edge_whitespace("team", "name", "team")
  end)
  eq(ok, false, "group_has_edge_whitespace accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_edge_whitespace collision error: " .. tostring(err))
  df:close()
end)

test("grouped leading and trailing whitespace helpers", function()
  local df = polars.read_csv(fixture)
  local not_leading = df:group_has_not_leading_whitespace("team", "name")
  for _, row in ipairs(not_leading:to_table()) do
    eq(row.has_not_leading_whitespace, true,
      "group_has_not_leading_whitespace")
  end
  not_leading:close()
  local leading = df:group_count_has_leading_whitespace("team", "name")
  for _, row in ipairs(leading:to_table()) do
    eq(row.count_has_leading_whitespace, 0,
      "group_count_has_leading_whitespace")
  end
  leading:close()
  local not_leading_count =
    df:group_count_not_has_leading_whitespace("team", "name")
  for _, row in ipairs(not_leading_count:to_table()) do
    eq(row.count_not_has_leading_whitespace,
      row.team == "red" and 3 or 2,
      "group_count_not_has_leading_whitespace")
  end
  not_leading_count:close()
  local trailing = df:group_has_trailing_whitespace("team", "name")
  for _, row in ipairs(trailing:to_table()) do
    eq(row.has_trailing_whitespace, false,
      "group_has_trailing_whitespace")
  end
  trailing:close()
  local trailing_count = df:group_count_has_trailing_whitespace("team",
    "name")
  for _, row in ipairs(trailing_count:to_table()) do
    eq(row.count_has_trailing_whitespace, 0,
      "group_count_has_trailing_whitespace")
  end
  trailing_count:close()
  df:close()
end)

test("grouped leading and trailing whitespace helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_not_leading_whitespace",
      "group_count_has_leading_whitespace",
      "group_count_not_has_leading_whitespace",
      "group_has_trailing_whitespace",
      "group_count_has_trailing_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_trailing_whitespace("team", "name", "team")
  end)
  eq(ok, false, "group_has_trailing_whitespace accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_trailing_whitespace collision error: " .. tostring(err))
  df:close()
end)

test("grouped trailing whitespace and length helpers", function()
  local df = polars.read_csv(fixture)
  local trailing = df:group_has_not_trailing_whitespace("team", "name")
  for _, row in ipairs(trailing:to_table()) do
    eq(row.has_not_trailing_whitespace, true,
      "group_has_not_trailing_whitespace")
  end
  trailing:close()
  local trailing_count = df:group_count_not_has_trailing_whitespace("team",
    "name")
  for _, row in ipairs(trailing_count:to_table()) do
    eq(row.count_not_has_trailing_whitespace,
      row.team == "red" and 3 or 2,
      "group_count_not_has_trailing_whitespace")
  end
  trailing_count:close()
  local eq_count = df:group_count_length_eq("team", "name", 3)
  for _, row in ipairs(eq_count:to_table()) do
    eq(row.count_length_eq, row.team == "red" and 3 or 0,
      "group_count_length_eq")
  end
  eq_count:close()
  local gt_count = df:group_count_length_gt("team", "name", 3)
  for _, row in ipairs(gt_count:to_table()) do
    eq(row.count_length_gt, row.team == "blue" and 2 or 0,
      "group_count_length_gt")
  end
  gt_count:close()
  local eq_flag = df:group_has_length_eq("team", "name", 3)
  for _, row in ipairs(eq_flag:to_table()) do
    eq(row.has_length_eq, row.team == "red", "group_has_length_eq")
  end
  eq_flag:close()
  df:close()
end)

test("grouped trailing whitespace and length helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_has_not_trailing_whitespace",
      "group_count_not_has_trailing_whitespace" }) do
    local ok, err = pcall(function() df[method](df, "team", "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  for _, method in ipairs({ "group_count_length_eq",
      "group_count_length_gt", "group_has_length_eq" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "score", 3)
    end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", -1) end)
    eq(ok, false, method .. " accepted a negative length")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " length error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_length_eq("team", "name", 3, "team")
  end)
  eq(ok, false, "group_has_length_eq accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_length_eq collision error: " .. tostring(err))
  df:close()
end)

test("remaining grouped length helpers", function()
  local df = polars.read_csv(fixture)
  local lt = df:group_count_length_lt("team", "name", 3)
  for _, row in ipairs(lt:to_table()) do
    eq(row.count_length_lt, 0, "group_count_length_lt")
  end
  lt:close()
  local gt_flag = df:group_has_length_gt("team", "name", 3)
  for _, row in ipairs(gt_flag:to_table()) do
    eq(row.has_length_gt, row.team == "blue", "group_has_length_gt")
  end
  gt_flag:close()
  local lt_flag = df:group_has_length_lt("team", "name", 3)
  for _, row in ipairs(lt_flag:to_table()) do
    eq(row.has_length_lt, false, "group_has_length_lt")
  end
  lt_flag:close()
  local between = df:group_count_length_between("team", "name", 3, 4)
  for _, row in ipairs(between:to_table()) do
    eq(row.count_length_between, row.team == "red" and 3 or 2,
      "group_count_length_between")
  end
  between:close()
  local between_flag = df:group_has_length_between("team", "name", 3, 4)
  for _, row in ipairs(between_flag:to_table()) do
    eq(row.has_length_between, true, "group_has_length_between")
  end
  between_flag:close()
  df:close()
end)

test("remaining grouped length helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_length_lt", "group_has_length_gt",
      "group_has_length_lt" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", 3) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", -1) end)
    eq(ok, false, method .. " accepted a negative length")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " length error: " .. tostring(err))
  end
  for _, method in ipairs({ "group_count_length_between",
      "group_has_length_between" }) do
    local ok, err = pcall(function()
      df[method](df, "team", "name", 4, 3)
    end)
    eq(ok, false, method .. " accepted inverted bounds")
    truthy(tostring(err):find("must not exceed", 1, true),
      method .. " bounds error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_length_between("team", "name", 3, 4, "team")
  end)
  eq(ok, false, "group_has_length_between accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_length_between collision error: " .. tostring(err))
  df:close()
end)

test("grouped length gte/lte complement helpers", function()
  local df = polars.read_csv(fixture)
  local gte_count = df:group_count_length_gte("team", "name", 3)
  for _, row in ipairs(gte_count:to_table()) do
    eq(row.count_length_gte, row.team == "red" and 3 or 2,
      "group_count_length_gte")
  end
  gte_count:close()
  local lte_count = df:group_count_length_lte("team", "name", 3)
  for _, row in ipairs(lte_count:to_table()) do
    eq(row.count_length_lte, row.team == "red" and 3 or 0,
      "group_count_length_lte")
  end
  lte_count:close()
  local gte_flag = df:group_has_length_gte("team", "name", 3)
  for _, row in ipairs(gte_flag:to_table()) do
    eq(row.has_length_gte, true, "group_has_length_gte")
  end
  gte_flag:close()
  local lte_flag = df:group_has_length_lte("team", "name", 3)
  for _, row in ipairs(lte_flag:to_table()) do
    eq(row.has_length_lte, row.team == "red", "group_has_length_lte")
  end
  lte_flag:close()
  local outside = df:group_count_length_not_between("team", "name", 3, 3)
  for _, row in ipairs(outside:to_table()) do
    eq(row.count_length_not_between, row.team == "blue" and 2 or 0,
      "group_count_length_not_between")
  end
  outside:close()
  df:close()
end)

test("grouped length gte/lte complement helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "group_count_length_gte",
      "group_count_length_lte", "group_has_length_gte",
      "group_has_length_lte" }) do
    local ok, err = pcall(function() df[method](df, "team", "score", 3) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "team", "name", -1) end)
    eq(ok, false, method .. " accepted a negative length")
    truthy(tostring(err):find("non-negative integer", 1, true),
      method .. " length error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_count_length_not_between("team", "name", 4, 3)
  end)
  eq(ok, false, "group_count_length_not_between accepted inverted bounds")
  truthy(tostring(err):find("must not exceed", 1, true),
    "group_count_length_not_between bounds error: " .. tostring(err))
  ok, err = pcall(function()
    df:group_has_length_lte("team", "name", 3, "team")
  end)
  eq(ok, false, "group_has_length_lte accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_length_lte collision error: " .. tostring(err))
  df:close()
end)

test("empty-string helpers and grouped length complement", function()
  local df = polars.read_csv(fixture)
  local empty = df:filter_empty_string("name")
  eq(empty:shape(), 0)
  empty:close()
  local nonempty = df:filter_not_empty_string("name")
  eq(nonempty:shape(), 5)
  nonempty:close()
  eq(df:count_not_empty_string("name"), 5)
  eq(df:has_not_empty_string("name"), true)
  local grouped = df:group_has_length_not_between("team", "name", 3, 3)
  for _, row in ipairs(grouped:to_table()) do
    eq(row.has_length_not_between, row.team == "blue",
      "group_has_length_not_between")
  end
  grouped:close()
  df:close()
end)

test("empty-string helpers and grouped length complement reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_empty_string",
      "filter_not_empty_string", "count_not_empty_string",
      "has_not_empty_string" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:group_has_length_not_between("team", "name", 4, 3)
  end)
  eq(ok, false, "group_has_length_not_between accepted inverted bounds")
  truthy(tostring(err):find("must not exceed", 1, true),
    "group_has_length_not_between bounds error: " .. tostring(err))
  ok, err = pcall(function()
    df:group_has_length_not_between("team", "name", 3, 4, "team")
  end)
  eq(ok, false, "group_has_length_not_between accepted a collision")
  truthy(tostring(err):find("collides", 1, true),
    "group_has_length_not_between collision error: " .. tostring(err))
  df:close()
end)

test("whitespace, carriage-return, and equality filters", function()
  local df = polars.read_csv(fixture)
  local cases = {
    { method = "filter_has_whitespace", rows = 0 },
    { method = "filter_not_has_whitespace", rows = 5 },
    { method = "filter_has_carriage_return", rows = 0 },
    { method = "filter_not_has_carriage_return", rows = 5 },
  }
  for _, case in ipairs(cases) do
    local filtered = df[case.method](df, "name")
    eq(filtered:shape(), case.rows, case.method)
    filtered:close()
  end
  local equal = df:filter_equals_ignore_case("name", "ANA")
  eq(equal:shape(), 1)
  equal:close()
  df:close()
end)

test("whitespace, carriage-return, and equality filters reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_has_whitespace",
      "filter_not_has_whitespace", "filter_has_carriage_return",
      "filter_not_has_carriage_return" }) do
    local ok, err = pcall(function() df[method](df, "score") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:filter_equals_ignore_case("score", "10")
  end)
  eq(ok, false, "filter_equals_ignore_case accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "filter_equals_ignore_case dtype error: " .. tostring(err))
  ok, err = pcall(function()
    df:filter_equals_ignore_case("name", 1)
  end)
  eq(ok, false, "filter_equals_ignore_case accepted a number")
  truthy(tostring(err):find("must be a string", 1, true),
    "filter_equals_ignore_case value error: " .. tostring(err))
  df:close()
end)

test("case-insensitive equality helpers", function()
  local df = polars.read_csv(fixture)
  local different = df:filter_not_equals_ignore_case("name", "ANA")
  eq(different:shape(), 4)
  different:close()
  eq(df:count_equals_ignore_case("name", "ANA"), 1)
  eq(df:count_not_equals_ignore_case("name", "ANA"), 4)
  eq(df:has_equals_ignore_case("name", "ANA"), true)
  eq(df:has_not_equals_ignore_case("name", "ANA"), true)
  df:close()
end)

test("case-insensitive equality helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_equals_ignore_case",
      "count_equals_ignore_case", "count_not_equals_ignore_case",
      "has_equals_ignore_case", "has_not_equals_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "10") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", 1) end)
    eq(ok, false, method .. " accepted a number")
    truthy(tostring(err):find("must be a string", 1, true),
      method .. " value error: " .. tostring(err))
  end
  df:close()
end)

test("case-sensitive equality helpers", function()
  local df = polars.read_csv(fixture)
  local equal = df:filter_equals("name", "ana")
  eq(equal:shape(), 1)
  equal:close()
  local different = df:filter_not_equals("name", "ana")
  eq(different:shape(), 4)
  different:close()
  eq(df:count_equals("name", "ana"), 1)
  eq(df:count_not_equals("name", "ana"), 4)
  eq(df:has_equals("name", "ana"), true)
  df:close()
end)

test("case-sensitive equality helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_equals", "filter_not_equals",
      "count_equals", "count_not_equals", "has_equals" }) do
    local ok, err = pcall(function() df[method](df, "score", "10") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", 1) end)
    eq(ok, false, method .. " accepted a number")
    truthy(tostring(err):find("must be a string", 1, true),
      method .. " value error: " .. tostring(err))
  end
  df:close()
end)

test("negative contains and ignore-case affix filters", function()
  local df = polars.read_csv(fixture)
  eq(df:has_not_equals("name", "zz"), true)
  eq(df:has_not_contains("name", "zz"), true)
  local contains = df:filter_not_contains_ignore_case("name", "AN")
  eq(contains:shape(), 4)
  contains:close()
  local starts = df:filter_not_starts_with_ignore_case("name", "A")
  eq(starts:shape(), 4)
  starts:close()
  local ends = df:filter_not_ends_with_ignore_case("name", "A")
  eq(ends:shape(), 1)
  ends:close()
  df:close()
end)

test("negative contains and ignore-case affix filters reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_not_equals", "has_not_contains" }) do
    local ok, err = pcall(function() df[method](df, "score", "x") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:has_not_equals("name", 1)
  end)
  eq(ok, false, "has_not_equals accepted a number")
  truthy(tostring(err):find("must be a string", 1, true),
    "has_not_equals value error: " .. tostring(err))
  for _, method in ipairs({ "filter_not_contains_ignore_case",
      "filter_not_starts_with_ignore_case",
      "filter_not_ends_with_ignore_case" }) do
    local call_ok, call_err = pcall(function()
      df[method](df, "score", "a")
    end)
    eq(call_ok, false, method .. " accepted a numeric column")
    truthy(tostring(call_err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(call_err))
    call_ok, call_err = pcall(function() df[method](df, "name", "") end)
    eq(call_ok, false, method .. " accepted an empty literal")
    truthy(tostring(call_err):find("non-empty", 1, true),
      method .. " literal error: " .. tostring(call_err))
  end
  df:close()
end)

test("remaining LIKE helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:count_like("name", "a%"), 1)
  local matching = df:filter_like_ignore_case("name", "A%")
  eq(matching:shape(), 1)
  matching:close()
  local other = df:filter_not_like_ignore_case("name", "A%")
  eq(other:shape(), 4)
  other:close()
  eq(df:has_not_like("name", "z%"), true)
  eq(df:has_not_like_any("name", { "a%", "b%" }), true)
  df:close()
end)

test("remaining LIKE helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_like", "filter_like_ignore_case",
      "filter_not_like_ignore_case", "has_not_like" }) do
    local ok, err = pcall(function() df[method](df, "score", "a%") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", 1) end)
    eq(ok, false, method .. " accepted a number")
    truthy(tostring(err):find("must be a string", 1, true),
      method .. " pattern error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:has_not_like_any("name", {})
  end)
  eq(ok, false, "has_not_like_any accepted an empty list")
  truthy(tostring(err):find("non-empty", 1, true),
    "has_not_like_any list error: " .. tostring(err))
  df:close()
end)

test("remaining equality helpers", function()
  local df = polars.read_csv(fixture)
  local different = df:filter_not_eq("name", "ana")
  eq(different:shape(), 4)
  different:close()
  eq(df:count_eq("name", "ana"), 1)
  eq(df:count_not_eq("name", "ana"), 4)
  eq(df:has_eq("name", "ana"), true)
  eq(df:has_not_eq("name", "ana"), true)
  df:close()
end)

test("remaining equality helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_not_eq", "count_eq", "count_not_eq",
      "has_eq", "has_not_eq" }) do
    local ok, err = pcall(function() df[method](df, "score", "10") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", 1) end)
    eq(ok, false, method .. " accepted a number")
    truthy(tostring(err):find("must be a string", 1, true),
      method .. " value error: " .. tostring(err))
  end
  df:close()
end)

test("negative regex helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:has_not_regex("name", "z"), true)
  eq(df:count_not_regex_any("name", { "^a", "^b" }), 3)
  eq(df:has_not_regex_any("name", { "^a", "^b" }), true)
  eq(df:count_not_regex_all("name", { "^a", "^b" }), 5)
  eq(df:has_not_regex_all("name", { "^a", "^b" }), true)
  df:close()
end)

test("negative regex helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  local ok, err = pcall(function()
    df:has_not_regex("score", "1")
  end)
  eq(ok, false, "has_not_regex accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "has_not_regex dtype error: " .. tostring(err))
  for _, method in ipairs({ "count_not_regex_any", "has_not_regex_any",
      "count_not_regex_all", "has_not_regex_all" }) do
    local call_ok, call_err = pcall(function()
      df[method](df, "score", { "1" })
    end)
    eq(call_ok, false, method .. " accepted a numeric column")
    truthy(tostring(call_err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(call_err))
    call_ok, call_err = pcall(function() df[method](df, "name", {}) end)
    eq(call_ok, false, method .. " accepted an empty list")
    truthy(tostring(call_err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(call_err))
  end
  df:close()
end)

test("negative regex ignore-case and like-any count helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:count_not_regex_any_ignore_case("name", { "^A", "^B" }), 3)
  eq(df:has_not_regex_any_ignore_case("name", { "^A", "^B" }), true)
  eq(df:count_not_regex_all_ignore_case("name", { "^A", "^B" }), 5)
  eq(df:has_not_regex_all_ignore_case("name", { "^A", "^B" }), true)
  eq(df:count_not_like_any("name", { "a%", "b%" }), 3)
  df:close()
end)

test("negative regex ignore-case and like-any count helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_not_regex_any_ignore_case",
      "has_not_regex_any_ignore_case",
      "count_not_regex_all_ignore_case",
      "has_not_regex_all_ignore_case", "count_not_like_any" }) do
    local ok, err = pcall(function() df[method](df, "score", { "1" }) end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", {}) end)
    eq(ok, false, method .. " accepted an empty list")
    truthy(tostring(err):find("non-empty", 1, true),
      method .. " list error: " .. tostring(err))
  end
  df:close()
end)

test("column equality count and presence helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:count_eq_column("name", "name"), 5)
  eq(df:has_eq_column("name", "name"), true)
  eq(df:count_ne_column("name", "name"), 0)
  eq(df:has_ne_column("name", "name"), false)
  eq(df:count_eq_column_ignore_case("name", "name"), 5)
  df:close()
end)

test("column equality count and presence helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_eq_column", "has_eq_column",
      "count_ne_column", "has_ne_column" }) do
    local ok, err = pcall(function() df[method](df, "name", "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("not a column", 1, true),
      method .. " column error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "", "name") end)
    eq(ok, false, method .. " accepted an empty left column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " name error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:count_eq_column_ignore_case("score", "name")
  end)
  eq(ok, false, "count_eq_column_ignore_case accepted a numeric column")
  truthy(tostring(err):find("str dtype", 1, true),
    "count_eq_column_ignore_case dtype error: " .. tostring(err))
  df:close()
end)

test("remaining column comparison helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:count_ne_column_ignore_case("name", "name"), 0)
  eq(df:has_ne_column_ignore_case("name", "name"), false)
  eq(df:count_less_column("name", "name"), 0)
  eq(df:has_less_column("name", "name"), false)
  eq(df:count_less_equal_column("name", "name"), 5)
  df:close()
end)

test("remaining column comparison helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_less_column", "has_less_column",
      "count_less_equal_column" }) do
    local ok, err = pcall(function() df[method](df, "name", "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("not a column", 1, true),
      method .. " column error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty right column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " name error: " .. tostring(err))
  end
  for _, method in ipairs({ "count_ne_column_ignore_case",
      "has_ne_column_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "name") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
end)

test("final column comparison helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:has_less_equal_column("name", "name"), true)
  eq(df:count_greater_column("name", "name"), 0)
  eq(df:has_greater_column("name", "name"), false)
  eq(df:count_greater_equal_column("name", "name"), 5)
  eq(df:has_greater_equal_column("name", "name"), true)
  df:close()
end)

test("final column comparison helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_less_equal_column",
      "count_greater_column", "has_greater_column",
      "count_greater_equal_column", "has_greater_equal_column" }) do
    local ok, err = pcall(function() df[method](df, "missing", "name") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("not a column", 1, true),
      method .. " column error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "") end)
    eq(ok, false, method .. " accepted an empty right column")
    truthy(tostring(err):find("non-empty string", 1, true),
      method .. " name error: " .. tostring(err))
  end
  df:close()
end)

test("remaining ignore-case column comparison helpers", function()
  local df = polars.read_csv(fixture)
  local greater_equal =
    df:filter_greater_equal_column_ignore_case("name", "name")
  eq(greater_equal:shape(), 5)
  greater_equal:close()
  eq(df:count_less_column_ignore_case("name", "name"), 0)
  eq(df:has_less_column_ignore_case("name", "name"), false)
  eq(df:count_less_equal_column_ignore_case("name", "name"), 5)
  eq(df:has_less_equal_column_ignore_case("name", "name"), true)
  df:close()
end)

test("remaining ignore-case column comparison helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "filter_greater_equal_column_ignore_case",
      "count_less_column_ignore_case", "has_less_column_ignore_case",
      "count_less_equal_column_ignore_case",
      "has_less_equal_column_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "name") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "missing") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("not a column", 1, true),
      method .. " column error: " .. tostring(err))
  end
  df:close()
end)

test("final ignore-case column comparison helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:has_eq_column_ignore_case("name", "name"), true)
  eq(df:count_greater_column_ignore_case("name", "name"), 0)
  eq(df:has_greater_column_ignore_case("name", "name"), false)
  eq(df:count_greater_equal_column_ignore_case("name", "name"), 5)
  eq(df:has_greater_equal_column_ignore_case("name", "name"), true)
  df:close()
end)

test("final ignore-case column comparison helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_eq_column_ignore_case",
      "count_greater_column_ignore_case",
      "has_greater_column_ignore_case",
      "count_greater_equal_column_ignore_case",
      "has_greater_equal_column_ignore_case" }) do
    local ok, err = pcall(function() df[method](df, "score", "name") end)
    eq(ok, false, method .. " accepted a numeric column")
    truthy(tostring(err):find("str dtype", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "missing", "name") end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("not a column", 1, true),
      method .. " column error: " .. tostring(err))
  end
  df:close()
end)

test("between-columns count and presence helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:count_between_columns("score", "score", "score"), 5)
  eq(df:has_between_columns("score", "score", "score"), true)
  local outside = df:filter_not_between_columns("score", "score", "score")
  eq(outside:shape(), 0)
  outside:close()
  eq(df:count_not_between_columns("score", "score", "score"), 0)
  eq(df:has_not_between_columns("score", "score", "score"), false)
  df:close()
end)

test("between-columns count and presence helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "count_between_columns",
      "has_between_columns", "filter_not_between_columns",
      "count_not_between_columns", "has_not_between_columns" }) do
    local ok, err = pcall(function()
      df[method](df, "score", "missing", "score")
    end)
    eq(ok, false, method .. " accepted an unknown column")
    truthy(tostring(err):find("not a column", 1, true),
      method .. " column error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "name", "score", "score") end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
  end
  df:close()
end)

test("remaining scalar between helpers", function()
  local df = polars.read_csv(fixture)
  eq(df:has_between("score", 7, 10), true)
  local outside = df:filter_not_between("score", 7, 10)
  eq(outside:shape(), 2)
  outside:close()
  eq(df:count_not_between("score", 7, 10), 2)
  eq(df:has_not_between("score", 7, 10), true)
  local marked = df:not_between("score", 7, 10)
  local rows = marked:to_table()
  eq(rows[1].not_between, false)
  eq(rows[3].not_between, true)
  marked:close()
  df:close()
end)

test("remaining scalar between helpers reject arguments", function()
  local df = polars.read_csv(fixture)
  for _, method in ipairs({ "has_between", "count_not_between",
      "has_not_between", "filter_not_between", "not_between" }) do
    local ok, err = pcall(function() df[method](df, "name", 1, 2) end)
    eq(ok, false, method .. " accepted a string column")
    truthy(tostring(err):find("numeric", 1, true),
      method .. " dtype error: " .. tostring(err))
    ok, err = pcall(function() df[method](df, "score", 2, 1) end)
    eq(ok, false, method .. " accepted inverted bounds")
    truthy(tostring(err):find("must not", 1, true),
      method .. " bounds error: " .. tostring(err))
  end
  local ok, err = pcall(function()
    df:not_between("score", 1, 2, "score")
  end)
  eq(ok, false, "not_between accepted a colliding output")
  truthy(tostring(err):find("already exists", 1, true),
    "not_between collision error: " .. tostring(err))
  df:close()
end)

cleanup_temp_files()

test("drop_nulls and fill_null work on CSV nulls", function()
  local df = polars.read_csv(roundtrip_fixture)
  local dropped = df:drop_nulls()
  eq(select(1, dropped:shape()), 2)
  dropped:close()
  local filled = df:fill_null("zero")
  local rows = filled:to_table()
  eq(tostring(find_row(rows, { id = 3 }).note), "0")
  filled:close(); df:close()
  local bad = polars.read_csv(roundtrip_fixture)
  local ok = pcall(function() bad:fill_null({}) end)
  eq(ok, false); bad:close()
end)

test("drop_nulls accepts a column subset", function()
  local df = polars.read_csv(roundtrip_fixture)
  local by_id = df:drop_nulls("id")
  eq(by_id:shape(), 3)
  by_id:close()

  local by_note = df:drop_nulls("note")
  eq(by_note:shape(), 2)
  local rows = by_note:to_table()
  eq(rows[1].id, 1)
  eq(rows[2].id, 2)
  eq(table.concat(by_note:columns(), ","), "id,name,note")
  by_note:close()

  local by_pair = df:drop_nulls({ "name", "note" })
  eq(by_pair:shape(), 2)
  by_pair:close()

  local all = df:drop_nulls()
  eq(all:shape(), 2)
  all:close()

  local no_nulls = polars.read_csv(fixture):drop_nulls({ "team", "score" })
  eq(no_nulls:shape(), 5)
  no_nulls:close()
  df:close()
end)
test("drop_nulls rejects invalid subsets", function()
  local df = polars.read_csv(roundtrip_fixture)
  local cases = {
    { 42, "columns must be a column name or a list of names" },
    { true, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { id = true }, "columns must be a column name or a list of names" },
    { { [1] = "id", [3] = "note" }, "contiguous list" },
    { { "" }, "entries must be non-empty strings" },
    { { 42 }, "entries must be non-empty strings" },
    { { "id", "id" }, "duplicate drop_nulls column 'id'" },
    { { "missing" }, "is not a column in the DataFrame" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:drop_nulls(case[1]) end)
    eq(ok, false, "invalid drop_nulls subset accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:drop_nulls("id") end)
  eq(ok, false, "closed drop_nulls accepted")
  truthy(tostring(err):find("closed", 1, true), "closed drop_nulls error")
end)

test("fill_null accepts literal values and a column subset", function()
  local df = polars.read_csv(roundtrip_fixture)
  local quoted = df:fill_null("O'Reilly", "note")
  local rows = quoted:to_table()
  eq(find_row(rows, { id = 3 }).note, "O'Reilly")
  eq(find_row(rows, { id = 1 }).note, "hello, world")
  eq(find_row(rows, { id = 2 }).note, 'say "hi"')
  quoted:close()

  local empty = df:fill_null("", "note")
  eq(find_row(empty:to_table(), { id = 3 }).note, "")
  empty:close()

  local numeric = df:fill_null(42.5, { "id", "note" })
  rows = numeric:to_table()
  eq(find_row(rows, { id = 3 }).note, "42.5")
  eq(find_row(rows, { id = 1 }).note, "hello, world")
  eq(find_row(rows, { id = 1 }).id, 1)
  numeric:close()

  local scoped = polars.read_csv(null_fixture, {
    null_values = { score = "9" },
  })
  local scored = scoped:fill_null(0, "score")
  rows = scored:to_table()
  eq(find_row(rows, { id = 5 }).score, 0)
  eq(find_row(rows, { id = 1 }).score, 10)
  eq(find_row(rows, { id = 3 }).note, polars.null)
  scored:close()

  local aliased = scoped:fill_null("zero", { "score" })
  eq(find_row(aliased:to_table(), { id = 5 }).score, 0)
  aliased:close()
  scoped:close()
  df:close()
end)
test("fill_null fills booleans and keeps unselected columns", function()
  local path = new_temp_path(".csv")
  local file = assert(io.open(path, "w"))
  file:write("id,active\n1,true\n2,\n3,false\n")
  file:close()
  local df = polars.read_csv(path)
  eq(df:schema().active, "bool")
  eq(df:to_table()[2].active, polars.null)
  local filled = df:fill_null(false, "active")
  local rows = filled:to_table()
  eq(rows[1].active, true)
  eq(rows[2].active, false)
  eq(rows[3].active, false)
  filled:close()
  df:close()
end)
test("fill_null rejects invalid values and subsets", function()
  local df = polars.read_csv(roundtrip_fixture)
  local cases = {
    { {}, "value must be zero, one, a finite number, a string, or a boolean" },
    { function() end, "value must be zero, one" },
    { 0 / 0, "must not be NaN" },
    { math.huge, "must be finite" },
    { -math.huge, "must be finite" },
    { "a\0b", "must not contain NUL" },
  }
  for _, case in ipairs(cases) do
    local ok, err = pcall(function() df:fill_null(case[1]) end)
    eq(ok, false, "invalid fill_null value accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  local subset_cases = {
    { 42, "columns must be a column name or a list of names" },
    { {}, "columns must not be empty" },
    { { [1] = "id", [3] = "note" }, "contiguous list" },
    { { "id", "id" }, "duplicate fill_null column 'id'" },
    { { "missing" }, "is not a column in the DataFrame" },
  }
  for _, case in ipairs(subset_cases) do
    local ok, err = pcall(function() df:fill_null(0, case[1]) end)
    eq(ok, false, "invalid fill_null subset accepted")
    truthy(tostring(err):find(case[2], 1, true),
      "expected '" .. case[2] .. "' in: " .. tostring(err))
  end
  df:close()
  local ok, err = pcall(function() df:fill_null(0) end)
  eq(ok, false, "closed fill_null accepted")
  truthy(tostring(err):find("closed", 1, true), "closed fill_null error")
end)

test("row iteration and emptiness helpers", function()
  local df = polars.read_csv(fixture)
  local count = 0
  for row in df:iter_rows() do count = count + 1 end
  eq(count, select(1, df:shape()))
  eq(df:is_empty(), false)
  eq(#df:column_names(), select(2, df:shape()))
  df:close()
end)

test("unique and null_count", function()
  local df = polars.read_csv(roundtrip_fixture)
  local counts = df:null_count()
  eq(counts.note, 1)
  eq(counts.id, 0)
  local unique = df:unique()
  eq(select(1, unique:shape()), 3)
  unique:close(); df:close()
end)

io.write(string.format("\n\n%d tests, %d passed, %d failed\n", passed + failed,
  passed, failed))
if failed > 0 then
  for _, failure in ipairs(failures) do
    io.write("\n" .. failure .. "\n")
  end
  os.exit(1)
end
