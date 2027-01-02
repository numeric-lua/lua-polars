--
-- Installed-layout smoke test, run by scripts/smoke.sh.
--
local prefix, fixture = arg[1], arg[2]
if prefix == nil or fixture == nil then
  error("usage: install_smoke.lua PREFIX FIXTURE", 2)
end

local function check(condition, message)
  if not condition then
    error(message, 2)
  end
end

local polars = require("polars")
local source = debug.getinfo(polars.read_csv, "S").source
check(source:sub(1, 1) == "@", "module source is not a file path")
local module_path = source:sub(2)
check(module_path:sub(1, #prefix) == prefix,
  "loaded polars from outside the installed prefix: " .. module_path)
check(polars.version() == "0.29.0", "unexpected bridge version")
check(polars._VERSION == "0.29.0", "unexpected Lua module version")

local df = polars.read_csv(fixture)
local rows, cols = df:shape()
check(rows == 5 and cols == 4, "unexpected fixture shape")
local columns = df:columns()
check(#columns == 4 and columns[1] == "name", "unexpected column order")
df:close()

local sliced = polars.read_csv(fixture)
local tail = sliced:tail(2)
check(tail:shape() == 2, "unexpected tail shape")
check(tail:to_table()[1].name == "duda", "unexpected tail row")
tail:close()
local window = sliced:slice(1, 2)
check(window:shape() == 2, "unexpected slice shape")
check(window:to_table()[1].name == "bia", "unexpected slice row")
window:close()
local indexed = sliced:with_row_index("row", 10)
check(indexed:columns()[1] == "row", "row index was not prepended")
check(indexed:to_table()[1].row == 10, "unexpected row index offset")
indexed:close()
sliced:close()

local transforms = polars.read_csv(fixture)
local reversed = transforms:reverse()
check(reversed:shape() == 5, "unexpected reversed shape")
check(reversed:to_table()[1].name == "eva", "unexpected reversed row")
reversed:close()
local casted = transforms:cast({ score = "f64" })
check(casted:schema().score == "f64", "unexpected cast dtype")
check(casted:to_table()[1].score == 10, "unexpected cast value")
casted:close()
local teams = transforms:unique("team")
check(teams:shape() == 2, "unexpected unique subset shape")
teams:close()
transforms:close()

local row_tools = polars.read_csv(fixture)
local shifted = row_tools:shift(1)
check(shifted:to_table()[1].score == polars.null,
  "shift did not insert a leading null")
check(shifted:to_table()[2].score == 10, "unexpected shifted value")
shifted:close()
local clipped = row_tools:clip(7, 10)
check(clipped:to_table()[3].score == 10, "unexpected clipped value")
check(clipped:to_table()[4].score == 7, "unexpected clipped lower bound")
clipped:close()
local differences = row_tools:diff(1, "score")
check(differences:to_table()[1].score == polars.null,
  "diff did not leave a leading null")
check(differences:to_table()[2].score == -3, "unexpected diff value")
differences:close()
local cumulative = row_tools:cum_sum("score")
check(cumulative:to_table()[5].score == 43,
  "unexpected cumulative sum")
cumulative:close()
local product = row_tools:cum_prod("score")
check(product:to_table()[5].score == 37800,
  "unexpected cumulative product")
product:close()
local compact = row_tools:rechunk()
check(compact:shape() == row_tools:shape(), "rechunk changed the shape")
check(compact:max_chunks() == 1, "rechunk did not produce one chunk")
compact:close()
local shrunk = row_tools:shrink_to_fit()
check(shrunk:shape() == row_tools:shape(), "shrink changed the shape")
shrunk:close()
check(row_tools:sum("score") == 43, "unexpected scalar sum")
check(row_tools:mean("score") == 8.6, "unexpected scalar mean")
check(row_tools:min("score") == 5, "unexpected scalar minimum")
check(row_tools:max("score") == 12, "unexpected scalar maximum")
check(row_tools:count() == 5, "unexpected row count")
check(row_tools:count("score") == 5, "unexpected non-null count")
check(row_tools:median("score") == 9, "unexpected median")
check(row_tools:quantile("score", 0.5) == 9, "unexpected quantile")
check(row_tools:var("score") == 7.3, "unexpected variance")
check(math.abs(row_tools:std("score") - 2.7018512172213) < 1e-9,
  "unexpected standard deviation")
check(row_tools:n_unique() == 5, "unexpected distinct row count")
check(row_tools:n_unique("team") == 2, "unexpected distinct team count")
check(row_tools:first("name") == "ana", "unexpected first value")
check(row_tools:last("name") == "eva", "unexpected last value")
check(row_tools:corr("score", "score") == 1, "unexpected correlation")
check(row_tools:covar("score", "score") == 7.3,
  "unexpected sample covariance")
check(row_tools:covar_pop("score", "score") == 5.84,
  "unexpected population covariance")
check(row_tools:product("score") == 37800, "unexpected product")
check(row_tools:any("active") == true, "unexpected any result")
check(row_tools:all("active") == false, "unexpected all result")
local replaced = row_tools:replace("red", "RED", "team")
check(replaced:to_table()[1].team == "RED", "unexpected replace value")
replaced:close()
local red_rows = row_tools:filter_in("team", { "red" })
check(red_rows:shape() == 3, "unexpected filter_in shape")
red_rows:close()
local not_red_rows = row_tools:filter_not_in("team", { "red" })
check(not_red_rows:shape() == 2, "unexpected filter_not_in shape")
not_red_rows:close()
local contains = row_tools:contains("name", "a")
check(contains:to_table()[1].contains == true,
  "unexpected contains marker")
contains:close()
do
  local cases = {
    { method = "contains_ignore_case", arg = "A", want = true },
    { method = "not_contains_ignore_case", arg = "ZZ", want = true },
    { method = "starts_with_ignore_case", arg = "A", want = true },
    { method = "not_starts_with_ignore_case", arg = "B", want = true },
    { method = "ends_with_ignore_case", arg = "A", want = true },
  }
  for _, case in ipairs(cases) do
    local marked = row_tools[case.method](row_tools, "name", case.arg)
    check(marked:to_table()[1][case.method] == case.want,
      "unexpected " .. case.method)
    marked:close()
  end
end
do
  local cases = {
    { method = "not_ends_with_ignore_case", arg = "B", want = true },
    { method = "equals_ignore_case", arg = "ANA", want = true },
    { method = "not_equals_ignore_case", arg = "ANA", want = false },
    { method = "contains_any_ignore_case", arg = { "A", "O" },
      want = true },
    { method = "starts_with_any_ignore_case", arg = { "A", "B" },
      want = true },
  }
  for _, case in ipairs(cases) do
    local marked = row_tools[case.method](row_tools, "name", case.arg)
    check(marked:to_table()[1][case.method] == case.want,
      "unexpected " .. case.method)
    marked:close()
  end
end
do
  local cases = {
    { method = "ends_with_any_ignore_case", arg = { "A", "O" },
      want = true },
    { method = "not_contains_any_ignore_case", arg = { "A" },
      want = false },
    { method = "not_starts_with_any_ignore_case", arg = { "Z" },
      want = true },
    { method = "not_ends_with_any_ignore_case", arg = { "B" },
      want = true },
    { method = "like_any_ignore_case", arg = { "A%" }, want = true },
  }
  for _, case in ipairs(cases) do
    local marked = row_tools[case.method](row_tools, "name", case.arg)
    check(marked:to_table()[1][case.method] == case.want,
      "unexpected " .. case.method)
    marked:close()
  end
end
do
  local marked = row_tools:regex_any("name", { "^a", "^c" })
  check(marked:to_table()[1].regex_any == true, "unexpected regex_any")
  marked:close()
  local included = row_tools:filter_regex_any("name", { "^a", "^c" })
  check(included:shape() == 2, "unexpected filter_regex_any")
  included:close()
  local excluded = row_tools:filter_not_regex_any("name", { "^a" })
  check(excluded:shape() == 4, "unexpected filter_not_regex_any")
  excluded:close()
  check(row_tools:count_regex_any("name", { "^a", "^b" }) == 2,
    "unexpected count_regex_any")
  check(row_tools:has_regex_any("name", { "^a" }) == true,
    "unexpected has_regex_any")
  check(row_tools:has_regex_any("name", { "^z" }) == false,
    "unexpected has_regex_any absent")
end
do
  local marked = row_tools:regex_all("name", { "^a", "a$" })
  check(marked:to_table()[1].regex_all == true, "unexpected regex_all")
  marked:close()
  local included = row_tools:filter_regex_all("name", { "^a", "a$" })
  check(included:shape() == 1, "unexpected filter_regex_all")
  included:close()
  local excluded = row_tools:filter_not_regex_all("name", { "^a", "a$" })
  check(excluded:shape() == 4, "unexpected filter_not_regex_all")
  excluded:close()
  check(row_tools:count_regex_all("name", { "^a", "a$" }) == 1,
    "unexpected count_regex_all")
  check(row_tools:has_regex_all("name", { "^a", "a$" }) == true,
    "unexpected has_regex_all")
  check(row_tools:has_regex_all("name", { "^a", "z$" }) == false,
    "unexpected has_regex_all absent")
end
do
  local marked = row_tools:regex_any_ignore_case("name", { "^A" })
  check(marked:to_table()[1].regex_any_ignore_case == true,
    "unexpected regex_any_ignore_case")
  marked:close()
  local included = row_tools:filter_regex_any_ignore_case("name", { "^A" })
  check(included:shape() == 1,
    "unexpected filter_regex_any_ignore_case")
  included:close()
  local excluded = row_tools:filter_not_regex_any_ignore_case("name",
    { "^A" })
  check(excluded:shape() == 4,
    "unexpected filter_not_regex_any_ignore_case")
  excluded:close()
  check(row_tools:count_regex_any_ignore_case("name", { "^A" }) == 1,
    "unexpected count_regex_any_ignore_case")
  check(row_tools:has_regex_any_ignore_case("name", { "^A" }) == true,
    "unexpected has_regex_any_ignore_case")
  check(row_tools:has_regex_any_ignore_case("name", { "^Z" }) == false,
    "unexpected has_regex_any_ignore_case absent")
end
do
  local marked = row_tools:regex_all_ignore_case("name", { "^A", "A$" })
  check(marked:to_table()[1].regex_all_ignore_case == true,
    "unexpected regex_all_ignore_case")
  marked:close()
  local included = row_tools:filter_regex_all_ignore_case("name",
    { "^A", "A$" })
  check(included:shape() == 1,
    "unexpected filter_regex_all_ignore_case")
  included:close()
  local excluded = row_tools:filter_not_regex_all_ignore_case("name",
    { "^A", "A$" })
  check(excluded:shape() == 4,
    "unexpected filter_not_regex_all_ignore_case")
  excluded:close()
  check(row_tools:count_regex_all_ignore_case("name", { "^A", "A$" }) == 1,
    "unexpected count_regex_all_ignore_case")
  check(row_tools:has_regex_all_ignore_case("name", { "^A", "A$" }) == true,
    "unexpected has_regex_all_ignore_case")
  check(row_tools:has_regex_all_ignore_case("name", { "^A", "Z$" }) ==
    false, "unexpected has_regex_all_ignore_case absent")
end
do
  local marked = row_tools:regex_match_ignore_case("name", "A")
  check(marked:to_table()[1].regex_match_ignore_case == true,
    "unexpected regex_match_ignore_case")
  marked:close()
  local negated = row_tools:not_regex_match_ignore_case("name", "Z")
  check(negated:to_table()[1].not_regex_match_ignore_case == true,
    "unexpected not_regex_match_ignore_case")
  negated:close()
  local included = row_tools:filter_regex_ignore_case("name", "^A")
  check(included:shape() == 1, "unexpected filter_regex_ignore_case")
  included:close()
  local excluded = row_tools:filter_not_regex_ignore_case("name", "^A")
  check(excluded:shape() == 4, "unexpected filter_not_regex_ignore_case")
  excluded:close()
  check(row_tools:count_regex_ignore_case("name", "^A") == 1,
    "unexpected count_regex_ignore_case")
end
do
  local counts = {
    group_count_regex_ignore_case = "count_regex_ignore_case",
    group_count_not_regex = "count_not_regex",
    group_count_not_regex_ignore_case = "count_not_regex_ignore_case",
  }
  for method, output in pairs(counts) do
    local grouped = row_tools[method](row_tools, "team", "name", "^A")
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_regex_ignore_case" then
        want = row.team == "red" and 1 or 0
      elseif method == "group_count_not_regex" then
        want = row.team == "red" and 3 or 2
      else
        want = 2
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_regex_ignore_case = "has_regex_ignore_case",
    group_has_not_regex = "has_not_regex",
  }
  for method, output in pairs(flags) do
    local grouped = row_tools[method](row_tools, "team", "name", "^A")
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_has_not_regex" and true or
        row.team == "red"
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local counts = {
    group_count_regex_any = "count_regex_any",
    group_count_not_regex_any = "count_not_regex_any",
  }
  for method, output in pairs(counts) do
    local grouped = row_tools[method](row_tools, "team", "name", { "^a" })
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_regex_any" then
        want = row.team == "red" and 1 or 0
      else
        want = 2
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_regex_any = "has_regex_any",
    group_has_not_regex_any = "has_not_regex_any",
  }
  for method, output in pairs(flags) do
    local grouped = row_tools[method](row_tools, "team", "name", { "^a" })
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_has_not_regex_any" and true or
        row.team == "red"
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local marked = row_tools:group_has_not_regex_ignore_case("team",
    "name", "^A")
  for _, row in ipairs(marked:to_table()) do
    check(row.has_not_regex_ignore_case == true,
      "unexpected group_has_not_regex_ignore_case")
  end
  marked:close()
  local none = row_tools:group_has_not_regex_ignore_case("team",
    "name", "^")
  for _, row in ipairs(none:to_table()) do
    check(row.has_not_regex_ignore_case == false,
      "unexpected group_has_not_regex_ignore_case match-all")
  end
  none:close()
end
do
  local counts = {
    group_count_regex_any_ignore_case = "count_regex_any_ignore_case",
    group_count_not_regex_any_ignore_case =
      "count_not_regex_any_ignore_case",
  }
  for method, output in pairs(counts) do
    local grouped = row_tools[method](row_tools, "team", "name", { "^A" })
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_regex_any_ignore_case" then
        want = row.team == "red" and 1 or 0
      else
        want = 2
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_regex_any_ignore_case = "has_regex_any_ignore_case",
    group_has_not_regex_any_ignore_case =
      "has_not_regex_any_ignore_case",
  }
  for method, output in pairs(flags) do
    local grouped = row_tools[method](row_tools, "team", "name", { "^A" })
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_has_not_regex_any_ignore_case" and true or
        row.team == "red"
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local all = row_tools:group_count_regex_all("team", "name",
    { "^a", "a$" })
  for _, row in ipairs(all:to_table()) do
    local want = row.team == "red" and 1 or 0
    check(row.count_regex_all == want, "unexpected group_count_regex_all")
  end
  all:close()
end
do
  local markers = {
    group_has_regex_all = { "has_regex_all", { "^a", "a$" } },
    group_has_not_regex_all = { "has_not_regex_all", { "^a", "a$" } },
    group_has_regex_all_ignore_case = {
      "has_regex_all_ignore_case", { "^A", "A$" } },
  }
  for method, spec in pairs(markers) do
    local output, patterns = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_has_not_regex_all" and true or
        row.team == "red"
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local counts = {
    group_count_not_regex_all = { "count_not_regex_all", { "^a", "a$" } },
    group_count_regex_all_ignore_case = {
      "count_regex_all_ignore_case", { "^A", "A$" } },
  }
  for method, spec in pairs(counts) do
    local output, patterns = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_count_not_regex_all" and 2 or
        (row.team == "red" and 1 or 0)
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  check(row_tools:count_not_regex_ignore_case("name", "^A") == 4,
    "unexpected count_not_regex_ignore_case")
  check(row_tools:has_regex_match_ignore_case("name", "^A") == true,
    "unexpected has_regex_match_ignore_case")
  check(row_tools:has_not_regex_ignore_case("name", "^A") == true,
    "unexpected has_not_regex_ignore_case")
  local counts = row_tools:group_count_not_regex_all_ignore_case("team",
    "name", { "^A", "A$" })
  for _, row in ipairs(counts:to_table()) do
    check(row.count_not_regex_all_ignore_case == 2,
      "unexpected group_count_not_regex_all_ignore_case")
  end
  counts:close()
  local marked = row_tools:group_has_not_regex_all_ignore_case("team",
    "name", { "^A", "A$" })
  for _, row in ipairs(marked:to_table()) do
    check(row.has_not_regex_all_ignore_case == true,
      "unexpected group_has_not_regex_all_ignore_case")
  end
  marked:close()
end
do
  local counts = {
    group_count_contains_any = { "count_contains_any",
      { "an", "io" } },
    group_count_not_contains_any = { "count_not_contains_any",
      { "an", "io" } },
    group_count_contains_all = { "count_contains_all", { "a", "i" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_not_contains_any" then
        want = row.team == "red" and 2 or 1
      else
        want = 1
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_contains_any = { "has_contains_any", { "an", "io" } },
    group_has_contains_all = { "has_contains_all", { "an", "a" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_contains_all" then
        want = row.team == "red"
      else
        want = true
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local count = row_tools:group_count_not_contains_all("team", "name",
    { "a", "i" })
  for _, row in ipairs(count:to_table()) do
    local want = row.team == "red" and 2 or 1
    check(row.count_not_contains_all == want,
      "unexpected group_count_not_contains_all")
  end
  count:close()
  local negative = row_tools:group_has_not_contains_any("team", "name",
    { "an", "io" })
  for _, row in ipairs(negative:to_table()) do
    check(row.has_not_contains_any == true,
      "unexpected group_has_not_contains_any")
  end
  negative:close()
  local none_all = row_tools:group_has_not_contains_all("team", "name",
    { "a", "i" })
  for _, row in ipairs(none_all:to_table()) do
    check(row.has_not_contains_all == true,
      "unexpected group_has_not_contains_all")
  end
  none_all:close()
  local ignore_count = row_tools:group_count_contains_any_ignore_case(
    "team", "name", { "AN", "IO" })
  for _, row in ipairs(ignore_count:to_table()) do
    check(row.count_contains_any_ignore_case == 1,
      "unexpected group_count_contains_any_ignore_case")
  end
  ignore_count:close()
  local ignore_flag = row_tools:group_has_contains_any_ignore_case(
    "team", "name", { "AN", "IO" })
  for _, row in ipairs(ignore_flag:to_table()) do
    check(row.has_contains_any_ignore_case == true,
      "unexpected group_has_contains_any_ignore_case")
  end
  ignore_flag:close()
end
do
  local all_count = row_tools:group_count_contains_all_ignore_case("team",
    "name", { "A", "N" })
  for _, row in ipairs(all_count:to_table()) do
    local want = row.team == "red" and 1 or 0
    check(row.count_contains_all_ignore_case == want,
      "unexpected group_count_contains_all_ignore_case")
  end
  all_count:close()
  local all_flag = row_tools:group_has_contains_all_ignore_case("team",
    "name", { "A", "N" })
  for _, row in ipairs(all_flag:to_table()) do
    local want = row.team == "red"
    check(row.has_contains_all_ignore_case == want,
      "unexpected group_has_contains_all_ignore_case")
  end
  all_flag:close()
  local none_count = row_tools:group_count_not_contains_any_ignore_case(
    "team", "name", { "AN", "IO" })
  for _, row in ipairs(none_count:to_table()) do
    local want = row.team == "red" and 2 or 1
    check(row.count_not_contains_any_ignore_case == want,
      "unexpected group_count_not_contains_any_ignore_case")
  end
  none_count:close()
  local none_flag = row_tools:group_has_not_contains_any_ignore_case(
    "team", "name", { "AN", "IO" })
  for _, row in ipairs(none_flag:to_table()) do
    check(row.has_not_contains_any_ignore_case == true,
      "unexpected group_has_not_contains_any_ignore_case")
  end
  none_flag:close()
  local partial = row_tools:group_count_not_contains_all_ignore_case(
    "team", "name", { "A", "I" })
  for _, row in ipairs(partial:to_table()) do
    local want = row.team == "red" and 2 or 1
    check(row.count_not_contains_all_ignore_case == want,
      "unexpected group_count_not_contains_all_ignore_case")
  end
  partial:close()
end
do
  local partial = row_tools:group_has_not_contains_all_ignore_case("team",
    "name", { "A", "I" })
  for _, row in ipairs(partial:to_table()) do
    check(row.has_not_contains_all_ignore_case == true,
      "unexpected group_has_not_contains_all_ignore_case")
  end
  partial:close()
  local counts = {
    group_count_starts_with_any = { "count_starts_with_any",
      { "a", "b" } },
    group_count_ends_with_any = { "count_ends_with_any", { "a", "o" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_starts_with_any" then
        want = row.team == "red" and 2 or 0
      else
        want = row.team == "red" and 3 or 2
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_starts_with_any = { "has_starts_with_any", { "a", "b" } },
    group_has_ends_with_any = { "has_ends_with_any", { "a", "o" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_starts_with_any" then
        want = row.team == "red"
      else
        want = true
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local counts = {
    group_count_starts_with_any_ignore_case = {
      "count_starts_with_any_ignore_case", { "A", "B" } },
    group_count_ends_with_any_ignore_case = {
      "count_ends_with_any_ignore_case", { "A", "O" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_starts_with_any_ignore_case" then
        want = row.team == "red" and 2 or 0
      else
        want = row.team == "red" and 3 or 2
      end
      check(row[output] == want, "unexpected " .. method)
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
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_starts_with_any_ignore_case" then
        want = row.team == "red"
      else
        want = true
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local negative = row_tools:group_has_not_starts_with_any("team",
    "name", { "a", "b" })
  for _, row in ipairs(negative:to_table()) do
    check(row.has_not_starts_with_any == true,
      "unexpected group_has_not_starts_with_any")
  end
  negative:close()
end
do
  local starts = row_tools:group_count_not_starts_with_any("team",
    "name", { "a", "b" })
  for _, row in ipairs(starts:to_table()) do
    local want = row.team == "red" and 1 or 2
    check(row.count_not_starts_with_any == want,
      "unexpected group_count_not_starts_with_any")
  end
  starts:close()
  local starts_flag = row_tools:group_has_not_starts_with_any_ignore_case(
    "team", "name", { "A", "B" })
  for _, row in ipairs(starts_flag:to_table()) do
    check(row.has_not_starts_with_any_ignore_case == true,
      "unexpected group_has_not_starts_with_any_ignore_case")
  end
  starts_flag:close()
  local ends = row_tools:group_count_not_ends_with_any("team", "name",
    { "a" })
  for _, row in ipairs(ends:to_table()) do
    local want = row.team == "blue" and 1 or 0
    check(row.count_not_ends_with_any == want,
      "unexpected group_count_not_ends_with_any")
  end
  ends:close()
  local ends_flag = row_tools:group_has_not_ends_with_any("team", "name",
    { "a" })
  for _, row in ipairs(ends_flag:to_table()) do
    local want = row.team == "blue"
    check(row.has_not_ends_with_any == want,
      "unexpected group_has_not_ends_with_any")
  end
  ends_flag:close()
  local ends_ignore = row_tools:group_count_not_ends_with_any_ignore_case(
    "team", "name", { "A" })
  for _, row in ipairs(ends_ignore:to_table()) do
    local want = row.team == "blue" and 1 or 0
    check(row.count_not_ends_with_any_ignore_case == want,
      "unexpected group_count_not_ends_with_any_ignore_case")
  end
  ends_ignore:close()
end
do
  local remaining = row_tools:group_has_not_ends_with_any_ignore_case(
    "team", "name", { "A" })
  for _, row in ipairs(remaining:to_table()) do
    local want = row.team == "blue"
    check(row.has_not_ends_with_any_ignore_case == want,
      "unexpected group_has_not_ends_with_any_ignore_case")
  end
  remaining:close()
  local counts = {
    group_count_starts_with_all = { "count_starts_with_all",
      { "a", "an" } },
    group_count_ends_with_all = { "count_ends_with_all", { "a", "na" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want = row.team == "red" and 1 or 0
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_starts_with_all = { "has_starts_with_all", { "a", "an" } },
    group_has_ends_with_all = { "has_ends_with_all", { "a", "na" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want = row.team == "red"
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local counts = {
    group_count_starts_with_all_ignore_case = {
      "count_starts_with_all_ignore_case", { "A", "AN" } },
    group_count_ends_with_all_ignore_case = {
      "count_ends_with_all_ignore_case", { "A", "NA" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want = row.team == "red" and 1 or 0
      check(row[output] == want, "unexpected " .. method)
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
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want = row.team == "red"
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local starts = row_tools:group_count_not_starts_with_any_ignore_case(
    "team", "name", { "A", "B" })
  for _, row in ipairs(starts:to_table()) do
    local want = row.team == "red" and 1 or 2
    check(row.count_not_starts_with_any_ignore_case == want,
      "unexpected group_count_not_starts_with_any_ignore_case")
  end
  starts:close()
end
do
  local starts = row_tools:group_count_not_starts_with_all("team",
    "name", { "a" })
  for _, row in ipairs(starts:to_table()) do
    check(row.count_not_starts_with_all == 2,
      "unexpected group_count_not_starts_with_all")
  end
  starts:close()
  local starts_flag = row_tools:group_has_not_starts_with_all("team",
    "name", { "a" })
  for _, row in ipairs(starts_flag:to_table()) do
    check(row.has_not_starts_with_all == true,
      "unexpected group_has_not_starts_with_all")
  end
  starts_flag:close()
  local ends = row_tools:group_count_not_ends_with_all("team", "name",
    { "a" })
  for _, row in ipairs(ends:to_table()) do
    local want = row.team == "blue" and 1 or 0
    check(row.count_not_ends_with_all == want,
      "unexpected group_count_not_ends_with_all")
  end
  ends:close()
  local ends_flag = row_tools:group_has_not_ends_with_all("team", "name",
    { "a" })
  for _, row in ipairs(ends_flag:to_table()) do
    local want = row.team == "blue"
    check(row.has_not_ends_with_all == want,
      "unexpected group_has_not_ends_with_all")
  end
  ends_flag:close()
  local ends_ignore = row_tools:group_count_not_ends_with_all_ignore_case(
    "team", "name", { "A" })
  for _, row in ipairs(ends_ignore:to_table()) do
    local want = row.team == "blue" and 1 or 0
    check(row.count_not_ends_with_all_ignore_case == want,
      "unexpected group_count_not_ends_with_all_ignore_case")
  end
  ends_ignore:close()
end
do
  local starts = row_tools:group_count_not_starts_with_all_ignore_case(
    "team", "name", { "A" })
  for _, row in ipairs(starts:to_table()) do
    check(row.count_not_starts_with_all_ignore_case == 2,
      "unexpected group_count_not_starts_with_all_ignore_case")
  end
  starts:close()
  local starts_flag = row_tools:group_has_not_starts_with_all_ignore_case(
    "team", "name", { "A" })
  for _, row in ipairs(starts_flag:to_table()) do
    check(row.has_not_starts_with_all_ignore_case == true,
      "unexpected group_has_not_starts_with_all_ignore_case")
  end
  starts_flag:close()
  local ends_flag = row_tools:group_has_not_ends_with_all_ignore_case(
    "team", "name", { "A" })
  for _, row in ipairs(ends_flag:to_table()) do
    local want = row.team == "blue"
    check(row.has_not_ends_with_all_ignore_case == want,
      "unexpected group_has_not_ends_with_all_ignore_case")
  end
  ends_flag:close()
  local likes = row_tools:group_count_like_any("team", "name",
    { "a%", "b%" })
  for _, row in ipairs(likes:to_table()) do
    local want = row.team == "red" and 2 or 0
    check(row.count_like_any == want, "unexpected group_count_like_any")
  end
  likes:close()
  local like_flag = row_tools:group_has_like_any("team", "name",
    { "a%", "b%" })
  for _, row in ipairs(like_flag:to_table()) do
    local want = row.team == "red"
    check(row.has_like_any == want, "unexpected group_has_like_any")
  end
  like_flag:close()
end
do
  local counts = {
    group_count_like_any_ignore_case = {
      "count_like_any_ignore_case", { "A%", "B%" } },
    group_count_not_like_any = { "count_not_like_any", { "a%", "b%" } },
    group_count_like_all = { "count_like_all", { "a%", "%a" } },
  }
  for method, spec in pairs(counts) do
    local output, patterns = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_like_any_ignore_case" then
        want = row.team == "red" and 2 or 0
      elseif method == "group_count_not_like_any" then
        want = row.team == "red" and 1 or 2
      else
        want = row.team == "red" and 1 or 0
      end
      check(row[output] == want, "unexpected " .. method)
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
    local grouped = row_tools[method](row_tools, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_like_any_ignore_case" then
        want = row.team == "red"
      else
        want = true
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local counts = {
    group_count_not_like_all = { "count_not_like_all", { "a%", "%a" } },
    group_count_like_all_ignore_case = {
      "count_like_all_ignore_case", { "A%", "%A" } },
  }
  for method, spec in pairs(counts) do
    local output, patterns = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_not_like_all" then
        want = 2
      else
        want = row.team == "red" and 1 or 0
      end
      check(row[output] == want, "unexpected " .. method)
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
    local grouped = row_tools[method](row_tools, "team", "name", patterns)
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_has_not_like_all" then
        want = true
      else
        want = row.team == "red"
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local count = row_tools:group_count_like("team", "name", "a%")
  for _, row in ipairs(count:to_table()) do
    local want = row.team == "red" and 1 or 0
    check(row.count_like == want, "unexpected group_count_like")
  end
  count:close()
  local marked = row_tools:group_has_like("team", "name", "a%")
  for _, row in ipairs(marked:to_table()) do
    local want = row.team == "red"
    check(row.has_like == want, "unexpected group_has_like")
  end
  marked:close()
  local partial = row_tools:group_count_not_like_all_ignore_case("team",
    "name", { "A%", "%A" })
  for _, row in ipairs(partial:to_table()) do
    check(row.count_not_like_all_ignore_case == 2,
      "unexpected group_count_not_like_all_ignore_case")
  end
  partial:close()
  local partial_flag = row_tools:group_has_not_like_all_ignore_case("team",
    "name", { "A%", "%A" })
  for _, row in ipairs(partial_flag:to_table()) do
    check(row.has_not_like_all_ignore_case == true,
      "unexpected group_has_not_like_all_ignore_case")
  end
  partial_flag:close()
  local none_flag = row_tools:group_has_not_like_any_ignore_case("team",
    "name", { "A%", "B%" })
  for _, row in ipairs(none_flag:to_table()) do
    check(row.has_not_like_any_ignore_case == true,
      "unexpected group_has_not_like_any_ignore_case")
  end
  none_flag:close()
end
do
  local counts = row_tools:group_count_like_ignore_case("team", "name", "A%")
  for _, row in ipairs(counts:to_table()) do
    local want = row.team == "red" and 1 or 0
    check(row.count_like_ignore_case == want,
      "unexpected group_count_like_ignore_case")
  end
  counts:close()
  local flags = row_tools:group_has_like_ignore_case("team", "name", "A%")
  for _, row in ipairs(flags:to_table()) do
    local want = row.team == "red"
    check(row.has_like_ignore_case == want,
      "unexpected group_has_like_ignore_case")
  end
  flags:close()
  local negative = row_tools:group_count_not_like("team", "name", "a%")
  for _, row in ipairs(negative:to_table()) do
    check(row.count_not_like == 2, "unexpected group_count_not_like")
  end
  negative:close()
  local negative_flag = row_tools:group_has_not_like("team", "name", "a%")
  for _, row in ipairs(negative_flag:to_table()) do
    check(row.has_not_like == true, "unexpected group_has_not_like")
  end
  negative_flag:close()
  local any_ignore = row_tools:group_count_not_like_any_ignore_case(
    "team", "name", { "A%", "B%" })
  for _, row in ipairs(any_ignore:to_table()) do
    local want = row.team == "red" and 1 or 2
    check(row.count_not_like_any_ignore_case == want,
      "unexpected group_count_not_like_any_ignore_case")
  end
  any_ignore:close()
end
do
  local not_like = row_tools:group_count_not_like_ignore_case("team",
    "name", "A%")
  for _, row in ipairs(not_like:to_table()) do
    check(row.count_not_like_ignore_case == 2,
      "unexpected group_count_not_like_ignore_case")
  end
  not_like:close()
  local not_like_flag = row_tools:group_has_not_like_ignore_case("team",
    "name", "A%")
  for _, row in ipairs(not_like_flag:to_table()) do
    check(row.has_not_like_ignore_case == true,
      "unexpected group_has_not_like_ignore_case")
  end
  not_like_flag:close()
  local equals = row_tools:group_count_equals("team", "name", "ana")
  for _, row in ipairs(equals:to_table()) do
    local want = row.team == "red" and 1 or 0
    check(row.count_equals == want, "unexpected group_count_equals")
  end
  equals:close()
  local equals_flag = row_tools:group_has_equals("team", "name", "ana")
  for _, row in ipairs(equals_flag:to_table()) do
    local want = row.team == "red"
    check(row.has_equals == want, "unexpected group_has_equals")
  end
  equals_flag:close()
  local not_equals = row_tools:group_count_not_equals("team", "name",
    "ana")
  for _, row in ipairs(not_equals:to_table()) do
    check(row.count_not_equals == 2, "unexpected group_count_not_equals")
  end
  not_equals:close()
end
do
  local not_equals = row_tools:group_has_not_equals("team", "name", "ana")
  for _, row in ipairs(not_equals:to_table()) do
    check(row.has_not_equals == true, "unexpected group_has_not_equals")
  end
  not_equals:close()
  local equals = row_tools:group_count_equals_ignore_case("team", "name",
    "ANA")
  for _, row in ipairs(equals:to_table()) do
    local want = row.team == "red" and 1 or 0
    check(row.count_equals_ignore_case == want,
      "unexpected group_count_equals_ignore_case")
  end
  equals:close()
  local equals_flag = row_tools:group_has_equals_ignore_case("team",
    "name", "ANA")
  for _, row in ipairs(equals_flag:to_table()) do
    local want = row.team == "red"
    check(row.has_equals_ignore_case == want,
      "unexpected group_has_equals_ignore_case")
  end
  equals_flag:close()
  local not_equals_ci = row_tools:group_count_not_equals_ignore_case(
    "team", "name", "ANA")
  for _, row in ipairs(not_equals_ci:to_table()) do
    check(row.count_not_equals_ignore_case == 2,
      "unexpected group_count_not_equals_ignore_case")
  end
  not_equals_ci:close()
  local not_equals_ci_flag =
    row_tools:group_has_not_equals_ignore_case("team", "name", "ANA")
  for _, row in ipairs(not_equals_ci_flag:to_table()) do
    check(row.has_not_equals_ignore_case == true,
      "unexpected group_has_not_equals_ignore_case")
  end
  not_equals_ci_flag:close()
end
do
  local counts = {
    group_count_equals_any = { "count_equals_any", { "ana", "bia" } },
    group_count_equals_any_ignore_case = {
      "count_equals_any_ignore_case", { "ANA", "BIA" } },
  }
  for method, spec in pairs(counts) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want = row.team == "red" and 2 or 0
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local not_any = row_tools:group_count_not_equals_any("team", "name",
    { "ana" })
  for _, row in ipairs(not_any:to_table()) do
    check(row.count_not_equals_any == 2,
      "unexpected group_count_not_equals_any")
  end
  not_any:close()
  local flags = {
    group_has_equals_any = { "has_equals_any", { "ana", "bia" } },
    group_has_equals_any_ignore_case = {
      "has_equals_any_ignore_case", { "ANA", "BIA" } },
  }
  for method, spec in pairs(flags) do
    local output, values = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", values)
    for _, row in ipairs(grouped:to_table()) do
      local want = row.team == "red"
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local not_any = row_tools:group_has_not_equals_any("team", "name",
    { "ana" })
  for _, row in ipairs(not_any:to_table()) do
    check(row.has_not_equals_any == true,
      "unexpected group_has_not_equals_any")
  end
  not_any:close()
  local not_any_ci = row_tools:group_count_not_equals_any_ignore_case(
    "team", "name", { "ANA" })
  for _, row in ipairs(not_any_ci:to_table()) do
    check(row.count_not_equals_any_ignore_case == 2,
      "unexpected group_count_not_equals_any_ignore_case")
  end
  not_any_ci:close()
  local not_any_ci_flag =
    row_tools:group_has_not_equals_any_ignore_case("team", "name",
      { "ANA" })
  for _, row in ipairs(not_any_ci_flag:to_table()) do
    check(row.has_not_equals_any_ignore_case == true,
      "unexpected group_has_not_equals_any_ignore_case")
  end
  not_any_ci_flag:close()
  local nonempty = row_tools:group_count_not_empty_string("team", "name")
  for _, row in ipairs(nonempty:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_not_empty_string == want,
      "unexpected group_count_not_empty_string")
  end
  nonempty:close()
  local nonempty_flag = row_tools:group_has_not_empty_string("team",
    "name")
  for _, row in ipairs(nonempty_flag:to_table()) do
    check(row.has_not_empty_string == true,
      "unexpected group_has_not_empty_string")
  end
  nonempty_flag:close()
end
do
  local nulls = row_tools:group_count_null("team", "score")
  for _, row in ipairs(nulls:to_table()) do
    check(row.count_null == 0, "unexpected group_count_null")
  end
  nulls:close()
  local has_null = row_tools:group_has_null("team", "score")
  for _, row in ipairs(has_null:to_table()) do
    check(row.has_null == false, "unexpected group_has_null")
  end
  has_null:close()
  local not_null = row_tools:group_count_not_null("team", "score")
  for _, row in ipairs(not_null:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_not_null == want, "unexpected group_count_not_null")
  end
  not_null:close()
  local has_not_null = row_tools:group_has_not_null("team", "score")
  for _, row in ipairs(has_not_null:to_table()) do
    check(row.has_not_null == true, "unexpected group_has_not_null")
  end
  has_not_null:close()
  local empty = row_tools:group_count_null_or_empty_string("team", "name")
  for _, row in ipairs(empty:to_table()) do
    check(row.count_null_or_empty_string == 0,
      "unexpected group_count_null_or_empty_string")
  end
  empty:close()
end
do
  local has_empty = row_tools:group_has_null_or_empty_string("team", "name")
  for _, row in ipairs(has_empty:to_table()) do
    check(row.has_null_or_empty_string == false,
      "unexpected group_has_null_or_empty_string")
  end
  has_empty:close()
  local not_empty = row_tools:group_count_not_null_or_empty_string("team",
    "name")
  for _, row in ipairs(not_empty:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_not_null_or_empty_string == want,
      "unexpected group_count_not_null_or_empty_string")
  end
  not_empty:close()
  local not_empty_flag = row_tools:group_has_not_null_or_empty_string(
    "team", "name")
  for _, row in ipairs(not_empty_flag:to_table()) do
    check(row.has_not_null_or_empty_string == true,
      "unexpected group_has_not_null_or_empty_string")
  end
  not_empty_flag:close()
  local not_ws = row_tools:group_count_not_whitespace("team", "name")
  for _, row in ipairs(not_ws:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_not_whitespace == want,
      "unexpected group_count_not_whitespace")
  end
  not_ws:close()
  local not_ws_flag = row_tools:group_has_not_whitespace("team", "name")
  for _, row in ipairs(not_ws_flag:to_table()) do
    check(row.has_not_whitespace == true,
      "unexpected group_has_not_whitespace")
  end
  not_ws_flag:close()
end
do
  local counts = {
    group_count_not_letter = "count_not_letter",
    group_count_not_alphanumeric = "count_not_alphanumeric",
  }
  for method, output in pairs(counts) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == 0, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_not_letter = "has_not_letter",
    group_has_not_alphanumeric = "has_not_alphanumeric",
  }
  for method, output in pairs(flags) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == false, "unexpected " .. method)
    end
    grouped:close()
  end
  local punctuation = row_tools:group_has_not_punctuation("team", "name")
  for _, row in ipairs(punctuation:to_table()) do
    check(row.has_not_punctuation == true,
      "unexpected group_has_not_punctuation")
  end
  punctuation:close()
end
do
  local counts = {
    group_count_not_punctuation = "count_not_punctuation",
    group_count_not_digit = "count_not_digit",
    group_count_not_uppercase = "count_not_uppercase",
  }
  for method, output in pairs(counts) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local want = row.team == "red" and 3 or 2
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_not_digit = "has_not_digit",
    group_has_not_uppercase = "has_not_uppercase",
  }
  for method, output in pairs(flags) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == true, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local lowercase = row_tools:group_count_not_lowercase("team", "name")
  for _, row in ipairs(lowercase:to_table()) do
    check(row.count_not_lowercase == 0,
      "unexpected group_count_not_lowercase")
  end
  lowercase:close()
  local lowercase_flag = row_tools:group_has_not_lowercase("team", "name")
  for _, row in ipairs(lowercase_flag:to_table()) do
    check(row.has_not_lowercase == false,
      "unexpected group_has_not_lowercase")
  end
  lowercase_flag:close()
  local control = row_tools:group_count_not_control("team", "name")
  for _, row in ipairs(control:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_not_control == want,
      "unexpected group_count_not_control")
  end
  control:close()
  local control_flag = row_tools:group_has_not_control("team", "name")
  for _, row in ipairs(control_flag:to_table()) do
    check(row.has_not_control == true,
      "unexpected group_has_not_control")
  end
  control_flag:close()
  local space_flag = row_tools:group_has_not_space("team", "name")
  for _, row in ipairs(space_flag:to_table()) do
    check(row.has_not_space == true, "unexpected group_has_not_space")
  end
  space_flag:close()
end
do
  local counts = {
    group_count_not_space = "count_not_space",
    group_count_not_tab = "count_not_tab",
    group_count_not_newline = "count_not_newline",
  }
  for method, output in pairs(counts) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local want = row.team == "red" and 3 or 2
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_not_tab = "has_not_tab",
    group_has_not_newline = "has_not_newline",
  }
  for method, output in pairs(flags) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == true, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local cr = row_tools:group_count_not_carriage_return("team", "name")
  for _, row in ipairs(cr:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_not_carriage_return == want,
      "unexpected group_count_not_carriage_return")
  end
  cr:close()
  local cr_flag = row_tools:group_has_not_carriage_return("team", "name")
  for _, row in ipairs(cr_flag:to_table()) do
    check(row.has_not_carriage_return == true,
      "unexpected group_has_not_carriage_return")
  end
  cr_flag:close()
  local contains = row_tools:group_count_contains_ignore_case("team",
    "name", "AN")
  for _, row in ipairs(contains:to_table()) do
    local want = row.team == "red" and 1 or 0
    check(row.count_contains_ignore_case == want,
      "unexpected group_count_contains_ignore_case")
  end
  contains:close()
  local contains_flag = row_tools:group_has_contains_ignore_case("team",
    "name", "AN")
  for _, row in ipairs(contains_flag:to_table()) do
    local want = row.team == "red"
    check(row.has_contains_ignore_case == want,
      "unexpected group_has_contains_ignore_case")
  end
  contains_flag:close()
  local starts = row_tools:group_count_starts_with_ignore_case("team",
    "name", "A")
  for _, row in ipairs(starts:to_table()) do
    local want = row.team == "red" and 1 or 0
    check(row.count_starts_with_ignore_case == want,
      "unexpected group_count_starts_with_ignore_case")
  end
  starts:close()
end
do
  local starts_flag = row_tools:group_has_starts_with_ignore_case("team",
    "name", "A")
  for _, row in ipairs(starts_flag:to_table()) do
    local want = row.team == "red"
    check(row.has_starts_with_ignore_case == want,
      "unexpected group_has_starts_with_ignore_case")
  end
  starts_flag:close()
  local ends = row_tools:group_count_ends_with_ignore_case("team", "name",
    "A")
  for _, row in ipairs(ends:to_table()) do
    local want = row.team == "red" and 3 or 1
    check(row.count_ends_with_ignore_case == want,
      "unexpected group_count_ends_with_ignore_case")
  end
  ends:close()
  local ends_flag = row_tools:group_has_ends_with_ignore_case("team",
    "name", "A")
  for _, row in ipairs(ends_flag:to_table()) do
    check(row.has_ends_with_ignore_case == true,
      "unexpected group_has_ends_with_ignore_case")
  end
  ends_flag:close()
  local not_starts = row_tools:group_count_not_starts_with("team", "name",
    "a")
  for _, row in ipairs(not_starts:to_table()) do
    check(row.count_not_starts_with == 2,
      "unexpected group_count_not_starts_with")
  end
  not_starts:close()
  local not_starts_flag = row_tools:group_has_not_starts_with("team",
    "name", "a")
  for _, row in ipairs(not_starts_flag:to_table()) do
    check(row.has_not_starts_with == true,
      "unexpected group_has_not_starts_with")
  end
  not_starts_flag:close()
end
do
  local not_ends = row_tools:group_count_not_ends_with("team", "name", "a")
  for _, row in ipairs(not_ends:to_table()) do
    local want = row.team == "blue" and 1 or 0
    check(row.count_not_ends_with == want,
      "unexpected group_count_not_ends_with")
  end
  not_ends:close()
  local not_ends_flag = row_tools:group_has_not_ends_with("team", "name",
    "a")
  for _, row in ipairs(not_ends_flag:to_table()) do
    local want = row.team == "blue"
    check(row.has_not_ends_with == want,
      "unexpected group_has_not_ends_with")
  end
  not_ends_flag:close()
  local not_starts_ci = row_tools:group_count_not_starts_with_ignore_case(
    "team", "name", "A")
  for _, row in ipairs(not_starts_ci:to_table()) do
    check(row.count_not_starts_with_ignore_case == 2,
      "unexpected group_count_not_starts_with_ignore_case")
  end
  not_starts_ci:close()
  local not_starts_ci_flag =
    row_tools:group_has_not_starts_with_ignore_case("team", "name", "A")
  for _, row in ipairs(not_starts_ci_flag:to_table()) do
    check(row.has_not_starts_with_ignore_case == true,
      "unexpected group_has_not_starts_with_ignore_case")
  end
  not_starts_ci_flag:close()
  local not_ends_ci = row_tools:group_count_not_ends_with_ignore_case(
    "team", "name", "A")
  for _, row in ipairs(not_ends_ci:to_table()) do
    local want = row.team == "blue" and 1 or 0
    check(row.count_not_ends_with_ignore_case == want,
      "unexpected group_count_not_ends_with_ignore_case")
  end
  not_ends_ci:close()
end
do
  local ends_flag = row_tools:group_has_not_ends_with_ignore_case("team",
    "name", "A")
  for _, row in ipairs(ends_flag:to_table()) do
    local want = row.team == "blue"
    check(row.has_not_ends_with_ignore_case == want,
      "unexpected group_has_not_ends_with_ignore_case")
  end
  ends_flag:close()
  local counts = {
    group_count_not_contains = { "count_not_contains", "an" },
    group_count_not_contains_ignore_case = {
      "count_not_contains_ignore_case", "AN" },
  }
  for method, spec in pairs(counts) do
    local output, needle = spec[1], spec[2]
    local grouped = row_tools[method](row_tools, "team", "name", needle)
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == 2, "unexpected " .. method)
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
    local grouped = row_tools[method](row_tools, "team", "name", needle)
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == true, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local expected = {
    group_min_length = "min_length",
    group_max_length = "max_length",
    group_sum_length = "sum_length",
    group_avg_length = "avg_length",
    group_count_distinct_length = "count_distinct_length",
  }
  for method, output in pairs(expected) do
    local grouped = row_tools[method](row_tools, "team", "name")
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
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local cases = {
    { method = "filter_length_eq", args = { 3 }, rows = 3 },
    { method = "filter_length_gt", args = { 3 }, rows = 2 },
    { method = "filter_length_lt", args = { 3 }, rows = 0 },
    { method = "filter_length_between", args = { 3, 3 }, rows = 3 },
  }
  for _, case in ipairs(cases) do
    local filtered = row_tools[case.method](row_tools, "name",
      unpack(case.args))
    check(filtered:shape() == case.rows, "unexpected " .. case.method)
    filtered:close()
  end
  check(row_tools:count_length_between("name", 3, 4) == 5,
    "unexpected count_length_between")
end
do
  local gte = row_tools:filter_length_gte("name", 3)
  check(gte:shape() == 5, "unexpected filter_length_gte")
  gte:close()
  local lte = row_tools:filter_length_lte("name", 3)
  check(lte:shape() == 3, "unexpected filter_length_lte")
  lte:close()
  check(row_tools:count_length_eq("name", 3) == 3,
    "unexpected count_length_eq")
  check(row_tools:count_length_gt("name", 3) == 2,
    "unexpected count_length_gt")
  check(row_tools:count_length_lt("name", 3) == 0,
    "unexpected count_length_lt")
end
do
  check(row_tools:count_length_gte("name", 3) == 5,
    "unexpected count_length_gte")
  check(row_tools:count_length_lte("name", 3) == 3,
    "unexpected count_length_lte")
  local not_eq = row_tools:filter_length_not_eq("name", 3)
  check(not_eq:shape() == 2, "unexpected filter_length_not_eq")
  not_eq:close()
  local outside = row_tools:filter_length_not_between("name", 3, 3)
  check(outside:shape() == 2, "unexpected filter_length_not_between")
  outside:close()
  check(row_tools:count_length_not_between("name", 3, 3) == 2,
    "unexpected count_length_not_between")
end
do
  local expected = {
    is_length_eq = true,
    is_length_gt = false,
    is_length_lt = false,
    is_length_gte = true,
    is_length_lte = true,
  }
  for method, want in pairs(expected) do
    local marked = row_tools[method](row_tools, "name", 3)
    check(marked:to_table()[1][method] == want,
      "unexpected " .. method)
    marked:close()
  end
end
do
  local not_eq = row_tools:is_length_not_eq("name", 3)
  check(not_eq:to_table()[1].is_length_not_eq == false,
    "unexpected is_length_not_eq")
  not_eq:close()
  local between = row_tools:is_length_between("name", 3, 4)
  check(between:to_table()[1].is_length_between == true,
    "unexpected is_length_between")
  between:close()
  local outside = row_tools:is_length_not_between("name", 3, 3)
  check(outside:to_table()[1].is_length_not_between == false,
    "unexpected is_length_not_between")
  outside:close()
  check(row_tools:has_length_eq("name", 3) == true,
    "unexpected has_length_eq")
  check(row_tools:has_length_gt("name", 3) == true,
    "unexpected has_length_gt")
end
do
  check(row_tools:has_length_lt("name", 3) == false,
    "unexpected has_length_lt")
  check(row_tools:has_length_gte("name", 3) == true,
    "unexpected has_length_gte")
  check(row_tools:has_length_lte("name", 3) == true,
    "unexpected has_length_lte")
  check(row_tools:has_length_between("name", 3, 4) == true,
    "unexpected has_length_between")
  check(row_tools:has_length_not_between("name", 3, 3) == true,
    "unexpected has_length_not_between")
end
local member = row_tools:is_in("team", { "red" })
check(member:to_table()[1].is_in == true, "unexpected is_in marker")
member:close()
local band = row_tools:between("score", 7, 10)
check(band:to_table()[1].between == true, "unexpected between marker")
band:close()
local nulls = row_tools:is_null("score")
check(nulls:to_table()[1].is_null == false, "unexpected is_null marker")
nulls:close()
local matching = row_tools:like("name", "a%")
check(matching:to_table()[1].like == true, "unexpected like marker")
matching:close()
local blanks = row_tools:is_blank("name")
check(blanks:to_table()[1].is_blank == false, "unexpected is_blank marker")
blanks:close()
local joined = row_tools:concat_str({ "name", "team" }, "-")
check(joined:to_table()[1].concat_str == "ana-red",
  "unexpected concat_str value")
joined:close()
local lowered = row_tools:lower("name")
check(lowered:to_table()[1].lower == "ana", "unexpected lower value")
lowered:close()
local uppered = row_tools:upper("name")
check(uppered:to_table()[1].upper == "ANA", "unexpected upper value")
uppered:close()
local lengths = row_tools:length("name")
check(lengths:to_table()[1].length == 3, "unexpected length value")
lengths:close()
local trimmed = row_tools:trim("name")
check(trimmed:to_table()[1].trim == "ana", "unexpected trim value")
trimmed:close()
local replaced_str = row_tools:replace_str("name", "a", "A")
check(replaced_str:to_table()[1].replace_str == "AnA",
  "unexpected replace_str value")
replaced_str:close()
local substring = row_tools:substr("name", 2, 2)
check(substring:to_table()[1].substr == "na", "unexpected substr value")
substring:close()
local absolute = row_tools:abs("score")
check(absolute:to_table()[1].abs == 10, "unexpected abs value")
absolute:close()
local rounded = row_tools:round("score", 1)
check(rounded:to_table()[1].round == 10, "unexpected round value")
rounded:close()
local floored = row_tools:floor("score")
check(floored:to_table()[1].floor == 10, "unexpected floor value")
floored:close()
local ceiled = row_tools:ceil("score")
check(ceiled:to_table()[1].ceil == 10, "unexpected ceil value")
ceiled:close()
local signed = row_tools:sign("score")
check(signed:to_table()[1].sign == 1, "unexpected sign value")
signed:close()
local added = row_tools:add("score", 5)
check(added:to_table()[1].add == 15, "unexpected add value")
added:close()
local subtracted = row_tools:subtract("score", 5)
check(subtracted:to_table()[1].subtract == 5, "unexpected subtract value")
subtracted:close()
local multiplied = row_tools:multiply("score", 3)
check(multiplied:to_table()[1].multiply == 30, "unexpected multiply value")
multiplied:close()
local divided = row_tools:divide("score", 2)
check(divided:to_table()[1].divide == 5, "unexpected divide value")
divided:close()
local modulo = row_tools:modulo("score", 4)
check(modulo:to_table()[1].modulo == 2, "unexpected modulo value")
modulo:close()
local padded = row_tools:pad_left("name", 5, "x")
check(padded:to_table()[1].pad_left == "xxana", "unexpected pad_left value")
padded:close()
do
  local cases = {
    { method = "pad_left_zeros", args = { 5 }, expected = "00ana" },
    { method = "pad_right_zeros", args = { 5 }, expected = "ana00" },
    { method = "pad_left_spaces", args = { 5 }, expected = "  ana" },
    { method = "pad_right_spaces", args = { 5 }, expected = "ana  " },
    { method = "pad_center", args = { 5, "." }, expected = ".ana." },
  }
  for _, case in ipairs(cases) do
    local padded = row_tools[case.method](row_tools, "name",
      unpack(case.args))
    check(padded:to_table()[1][case.method] == case.expected,
      "unexpected " .. case.method)
    padded:close()
  end
end
local repeated = row_tools:repeat_str("name", 2)
check(repeated:to_table()[1].repeat_str == "anaana",
  "unexpected repeat_str value")
repeated:close()
local reversed_name = row_tools:reverse_str("team")
check(reversed_name:to_table()[1].reverse_str == "der",
  "unexpected reverse_str value")
reversed_name:close()
local capitalized = row_tools:capitalize("name")
check(capitalized:to_table()[1].capitalize == "Ana",
  "unexpected capitalize value")
capitalized:close()
local left_chars = row_tools:left("name", 2)
check(left_chars:to_table()[1].left == "an", "unexpected left value")
left_chars:close()
local right_chars = row_tools:right("name", 2)
check(right_chars:to_table()[1].right == "na", "unexpected right value")
right_chars:close()
local split_part = row_tools:split_part("name", "a", 2)
check(split_part:to_table()[1].split_part == "n",
  "unexpected split_part value")
split_part:close()
do
  local cases = {
    { method = "split_first", expected = "" },
    { method = "split_second", expected = "n" },
    { method = "split_third", expected = "" },
    { method = "split_last", expected = "" },
    { method = "split_penultimate", expected = "n" },
  }
  for _, case in ipairs(cases) do
    local split = row_tools[case.method](row_tools, "name", "a")
    check(split:to_table()[1][case.method] == case.expected,
      "unexpected " .. case.method)
    split:close()
  end
end
local position = row_tools:strpos("name", "a")
check(position:to_table()[1].strpos == 1, "unexpected strpos value")
position:close()
local character = row_tools:char_at("name", 2)
check(character:to_table()[1].char_at == "n", "unexpected char_at value")
character:close()
local coalesced = row_tools:coalesce({ "name", "team" })
check(coalesced:columns()[5] == "coalesce", "unexpected coalesce column")
coalesced:close()
local shuffled = row_tools:shuffle(42)
check(shuffled:shape() == 5, "unexpected shuffle shape")
shuffled:close()
local sampled = row_tools:sample(2, 7)
check(sampled:shape() == 2, "unexpected sample shape")
sampled:close()
local fraction = row_tools:sample_frac(0.4, 7)
check(fraction:shape() == 2, "unexpected sample_frac shape")
fraction:close()
local boot = row_tools:bootstrap(7, 3)
check(boot:shape() == 7, "unexpected bootstrap shape")
boot:close()
local train, test = row_tools:train_test_split(0.6, 5)
check(train:shape() == 3, "unexpected train split shape")
check(test:shape() == 2, "unexpected test split shape")
train:close()
test:close()
do
  local before, after = row_tools:split_at(2)
  check(before:shape() == 2, "unexpected split_at head shape")
  check(after:shape() == 3, "unexpected split_at tail shape")
  before:close()
  after:close()
  local chunks = row_tools:chunks(2)
  check(#chunks == 3, "unexpected chunks count")
  check(chunks[3]:shape() == 1, "unexpected final chunk shape")
  for _, chunk in ipairs(chunks) do
    chunk:close()
  end
  local parts = row_tools:random_split({ 0.6, 0.4 }, 5)
  check(parts[1]:shape() == 3, "unexpected random split head shape")
  check(parts[2]:shape() == 2, "unexpected random split tail shape")
  parts[1]:close()
  parts[2]:close()
end
do
  local numeric = row_tools:select_numeric()
  check(table.concat(numeric:columns(), ",") == "score",
    "unexpected numeric selection")
  numeric:close()
  local strings = row_tools:select_strings()
  check(table.concat(strings:columns(), ",") == "name,team",
    "unexpected string selection")
  strings:close()
  local booleans = row_tools:select_booleans()
  check(table.concat(booleans:columns(), ",") == "active",
    "unexpected boolean selection")
  booleans:close()
  local dropped = row_tools:drop_by_dtype("string")
  check(table.concat(dropped:columns(), ",") == "score,active",
    "unexpected dtype drop")
  dropped:close()
end
do
  local standardized = row_tools:standardize("score")
  check(math.abs(standardized:to_table()[1].standardize -
    0.51816324713832) < 1e-12, "unexpected standardized value")
  standardized:close()
  local scaled = row_tools:min_max_scale("score")
  check(math.abs(scaled:to_table()[1].min_max_scale -
    0.71428571428571) < 1e-12, "unexpected min-max value")
  scaled:close()
  local centered = row_tools:center("score")
  check(math.abs(centered:to_table()[1].center - 1.4) < 1e-12,
    "unexpected center value")
  centered:close()
  local logged = row_tools:log1p("score")
  check(math.abs(logged:to_table()[1].log1p - 2.3978952727984) < 1e-12,
    "unexpected log1p value")
  logged:close()
  local exponentiated = row_tools:exp("score")
  check(math.abs(exponentiated:to_table()[1].exp - 22026.465794807) < 1e-9,
    "unexpected exp value")
  exponentiated:close()
end
do
  local added = row_tools:add_columns("score", "score")
  check(added:to_table()[1].add_columns == 20,
    "unexpected column addition")
  added:close()
  local subtracted = row_tools:subtract_columns("score", "score")
  check(subtracted:to_table()[1].subtract_columns == 0,
    "unexpected column subtraction")
  subtracted:close()
  local multiplied = row_tools:multiply_columns("score", "score")
  check(multiplied:to_table()[1].multiply_columns == 100,
    "unexpected column multiplication")
  multiplied:close()
  local divided = row_tools:divide_columns("score", "score")
  check(divided:to_table()[1].divide_columns == 1,
    "unexpected column division")
  divided:close()
  local modulo = row_tools:modulo_columns("score", "score")
  check(modulo:to_table()[1].modulo_columns == 0,
    "unexpected column modulo")
  modulo:close()
end
do
  local equal = row_tools:equal_columns("score", "score")
  check(equal:to_table()[1].equal_columns == true,
    "unexpected equal_columns marker")
  equal:close()
  local different = row_tools:not_equal_columns("score", "score")
  check(different:to_table()[1].not_equal_columns == false,
    "unexpected not_equal_columns marker")
  different:close()
  local less = row_tools:less_columns("score", "score")
  check(less:to_table()[1].less_columns == false,
    "unexpected less_columns marker")
  less:close()
  local less_equal = row_tools:less_equal_columns("score", "score")
  check(less_equal:to_table()[1].less_equal_columns == true,
    "unexpected less_equal_columns marker")
  less_equal:close()
  local greater = row_tools:greater_columns("score", "score")
  check(greater:to_table()[1].greater_columns == false,
    "unexpected greater_columns marker")
  greater:close()
end
do
  local anded = row_tools:and_columns("active", "active")
  check(anded:to_table()[1].and_columns == true,
    "unexpected and_columns marker")
  check(anded:to_table()[3].and_columns == false,
    "unexpected and_columns false marker")
  anded:close()
  local ored = row_tools:or_columns("active", "active")
  check(ored:to_table()[1].or_columns == true, "unexpected or_columns marker")
  ored:close()
  local xored = row_tools:xor_columns("active", "active")
  check(xored:to_table()[1].xor_columns == false,
    "unexpected xor_columns marker")
  xored:close()
  local negated = row_tools:not_column("active")
  check(negated:to_table()[1].not_column == false,
    "unexpected not_column marker")
  check(negated:to_table()[3].not_column == true,
    "unexpected not_column true marker")
  negated:close()
  local ge = row_tools:greater_equal_columns("score", "score")
  check(ge:to_table()[1].greater_equal_columns == true,
    "unexpected greater_equal_columns marker")
  ge:close()
end
do
  local square = row_tools:sqrt("score")
  check(math.abs(square:to_table()[1].sqrt - 3.1622776601684) < 1e-12,
    "unexpected square root")
  square:close()
  local cube = row_tools:cbrt("score")
  check(math.abs(cube:to_table()[1].cbrt - 2.1544346900319) < 1e-12,
    "unexpected cube root")
  cube:close()
  local natural = row_tools:ln("score")
  check(math.abs(natural:to_table()[1].ln - 2.302585092994) < 1e-12,
    "unexpected natural log")
  natural:close()
  local base10 = row_tools:log10("score")
  check(math.abs(base10:to_table()[1].log10 - 1) < 1e-12,
    "unexpected base-10 log")
  base10:close()
  local powered = row_tools:pow("score", 2)
  check(powered:to_table()[1].pow == 100, "unexpected power")
  powered:close()
end
do
  local sine = row_tools:sin("score")
  check(math.abs(sine:to_table()[1].sin + 0.54402111088937) < 1e-12,
    "unexpected sine")
  sine:close()
  local cosine = row_tools:cos("score")
  check(math.abs(cosine:to_table()[1].cos + 0.83907152907645) < 1e-12,
    "unexpected cosine")
  cosine:close()
  local tangent = row_tools:tan("score")
  check(math.abs(tangent:to_table()[1].tan - 0.64836082745909) < 1e-12,
    "unexpected tangent")
  tangent:close()
end
do
  check(row_tools:has_column("score") == true, "unexpected has_column")
  check(row_tools:has_column("missing") == false,
    "unexpected missing has_column")
  check(row_tools:column_dtype("score") == "i64",
    "unexpected column dtype")
  check(row_tools:column_index("score") == 3, "unexpected column index")
  check(row_tools:is_numeric_column("score") == true,
    "unexpected numeric column")
  check(row_tools:is_temporal_column("score") == false,
    "unexpected temporal column")
end
do
  local reordered = row_tools:reorder({ "score", "name" })
  check(table.concat(reordered:columns(), ",") == "score,name,team,active",
    "unexpected column reorder")
  reordered:close()
  local moved = row_tools:move_column("active", 1)
  check(table.concat(moved:columns(), ",") == "active,name,team,score",
    "unexpected column move")
  moved:close()
  local swapped = row_tools:swap_columns("name", "score")
  check(table.concat(swapped:columns(), ",") == "score,team,name,active",
    "unexpected column swap")
  swapped:close()
  local prefixed = row_tools:prefix_columns("p_")
  check(table.concat(prefixed:columns(), ",") == "p_name,p_team,p_score,p_active",
    "unexpected column prefix")
  prefixed:close()
  local suffixed = row_tools:suffix_columns("_s")
  check(table.concat(suffixed:columns(), ",") == "name_s,team_s,score_s,active_s",
    "unexpected column suffix")
  suffixed:close()
end
do
  local head_cols = row_tools:head_columns(2)
  check(table.concat(head_cols:columns(), ",") == "name,team",
    "unexpected head columns")
  head_cols:close()
  local tail_cols = row_tools:tail_columns(2)
  check(table.concat(tail_cols:columns(), ",") == "score,active",
    "unexpected tail columns")
  tail_cols:close()
  local sliced = row_tools:slice_columns(1, 2)
  check(table.concat(sliced:columns(), ",") == "team,score",
    "unexpected column slice")
  sliced:close()
  local taken = row_tools:take_columns({ 1, -1 })
  check(table.concat(taken:columns(), ",") == "name,active",
    "unexpected column take")
  taken:close()
  local dropped = row_tools:drop_columns({ 2, 3 })
  check(table.concat(dropped:columns(), ",") == "name,active",
    "unexpected column drop")
  dropped:close()
end
do
  check(row_tools:has_nulls("score") == false, "unexpected has_nulls")
  check(row_tools:null_fraction("score") == 0, "unexpected null fraction")
  check(row_tools:non_null_fraction("score") == 1,
    "unexpected non-null fraction")
  check(row_tools:is_constant("team") == false,
    "unexpected is_constant")
  check(row_tools:duplicate_row_count() == 0,
    "unexpected duplicate row count")
end
do
  local i32 = row_tools:to_i32("score")
  check(i32:schema().to_i32 == "i32", "unexpected to_i32 dtype")
  check(i32:to_table()[1].to_i32 == 10, "unexpected to_i32 value")
  i32:close()
  local i64 = row_tools:to_i64("score")
  check(i64:schema().to_i64 == "i64", "unexpected to_i64 dtype")
  i64:close()
  local f64 = row_tools:to_f64("score")
  check(f64:schema().to_f64 == "f64", "unexpected to_f64 dtype")
  f64:close()
  local text = row_tools:to_str("score")
  check(text:schema().to_str == "str", "unexpected to_str dtype")
  check(text:to_table()[1].to_str == "10", "unexpected to_str value")
  text:close()
  local boolean = row_tools:to_bool("active")
  check(boolean:schema().to_bool == "bool", "unexpected to_bool dtype")
  check(boolean:to_table()[1].to_bool == true, "unexpected to_bool value")
  boolean:close()
end
do
  local true_rows = row_tools:filter_true("active")
  check(true_rows:shape() == 3, "unexpected filter_true shape")
  true_rows:close()
  local false_rows = row_tools:filter_false("active")
  check(false_rows:shape() == 2, "unexpected filter_false shape")
  false_rows:close()
  local band = row_tools:filter_between("score", 7, 10)
  check(band:shape() == 3, "unexpected filter_between shape")
  band:close()
  local present = row_tools:filter_not_null("score")
  check(present:shape() == 5, "unexpected filter_not_null shape")
  present:close()
end
do
  local equal = row_tools:filter_eq("score", 10)
  check(equal:shape() == 1, "unexpected filter_eq shape")
  equal:close()
  local different = row_tools:filter_ne("score", 10)
  check(different:shape() == 4, "unexpected filter_ne shape")
  different:close()
  local less = row_tools:filter_less("score", 10)
  check(less:shape() == 3, "unexpected filter_less shape")
  less:close()
  local less_equal = row_tools:filter_less_equal("score", 9)
  check(less_equal:shape() == 3, "unexpected filter_less_equal shape")
  less_equal:close()
  local greater = row_tools:filter_greater("score", 7)
  check(greater:shape() == 3, "unexpected filter_greater shape")
  greater:close()
end
do
  local ge = row_tools:filter_greater_equal("score", 9)
  check(ge:shape() == 3, "unexpected filter_greater_equal shape")
  ge:close()
  local contains = row_tools:filter_contains("name", "n")
  check(contains:shape() == 1, "unexpected filter_contains shape")
  contains:close()
  local starts = row_tools:filter_starts_with("name", "a")
  check(starts:shape() == 1, "unexpected filter_starts_with shape")
  starts:close()
  local ends = row_tools:filter_ends_with("name", "o")
  check(ends:shape() == 1, "unexpected filter_ends_with shape")
  ends:close()
  local like = row_tools:filter_like("name", "a%")
  check(like:shape() == 1, "unexpected filter_like shape")
  like:close()
end
do
  local not_contains = row_tools:filter_not_contains("name", "n")
  check(not_contains:shape() == 4, "unexpected filter_not_contains shape")
  not_contains:close()
  local not_starts = row_tools:filter_not_starts_with("name", "a")
  check(not_starts:shape() == 4, "unexpected filter_not_starts_with shape")
  not_starts:close()
  local not_ends = row_tools:filter_not_ends_with("name", "o")
  check(not_ends:shape() == 4, "unexpected filter_not_ends_with shape")
  not_ends:close()
  local not_like = row_tools:filter_not_like("name", "a%")
  check(not_like:shape() == 4, "unexpected filter_not_like shape")
  not_like:close()
  local blanks = row_tools:filter_blank("name")
  check(blanks:shape() == 0, "unexpected filter_blank shape")
  blanks:close()
end
do
  local regex = row_tools:filter_regex("name", "^a")
  check(regex:shape() == 1, "unexpected filter_regex shape")
  regex:close()
  local not_regex = row_tools:filter_not_regex("name", "^a")
  check(not_regex:shape() == 4, "unexpected filter_not_regex shape")
  not_regex:close()
  local not_blank = row_tools:filter_not_blank("name")
  check(not_blank:shape() == 5, "unexpected filter_not_blank shape")
  not_blank:close()
  local equal = row_tools:filter_eq_column("score", "score")
  check(equal:shape() == 5, "unexpected filter_eq_column shape")
  equal:close()
  local different = row_tools:filter_ne_column("score", "score")
  check(different:shape() == 0, "unexpected filter_ne_column shape")
  different:close()
end
do
  local less = row_tools:filter_less_column("score", "score")
  check(less:shape() == 0, "unexpected filter_less_column shape")
  less:close()
  local less_equal = row_tools:filter_less_equal_column("score", "score")
  check(less_equal:shape() == 5, "unexpected filter_less_equal_column shape")
  less_equal:close()
  local greater = row_tools:filter_greater_column("score", "score")
  check(greater:shape() == 0, "unexpected filter_greater_column shape")
  greater:close()
  local greater_equal = row_tools:filter_greater_equal_column("score", "score")
  check(greater_equal:shape() == 5,
    "unexpected filter_greater_equal_column shape")
  greater_equal:close()
  local between = row_tools:filter_between_columns("score", "score", "score")
  check(between:shape() == 5, "unexpected filter_between_columns shape")
  between:close()
end
do
  local row = row_tools:row(2)
  check(row:to_table()[1].name == "bia", "unexpected row value")
  row:close()
  local dropped = row_tools:drop_row(2)
  check(dropped:shape() == 4, "unexpected drop_row shape")
  dropped:close()
  local duplicated = row_tools:duplicate_row(1)
  check(duplicated:shape() == 6, "unexpected duplicate_row shape")
  duplicated:close()
  local headless = row_tools:drop_first(2)
  check(headless:shape() == 3, "unexpected drop_first shape")
  headless:close()
  local tailless = row_tools:drop_last(2)
  check(tailless:shape() == 3, "unexpected drop_last shape")
  tailless:close()
end
do
  local sum = row_tools:sum_columns({ "score" })
  check(sum:to_table()[1].sum_columns == 10, "unexpected horizontal sum")
  sum:close()
  local mean = row_tools:mean_columns({ "score" })
  check(mean:to_table()[1].mean_columns == 10, "unexpected horizontal mean")
  mean:close()
  local minimum = row_tools:min_columns({ "score" })
  check(minimum:to_table()[1].min_columns == 10,
    "unexpected horizontal minimum")
  minimum:close()
  local maximum = row_tools:max_columns({ "score" })
  check(maximum:to_table()[1].max_columns == 10,
    "unexpected horizontal maximum")
  maximum:close()
  local count = row_tools:count_columns({ "score" })
  check(count:to_table()[1].count_columns == 1,
    "unexpected horizontal count")
  count:close()
end
do
  local product = row_tools:product_columns({ "score" })
  check(product:to_table()[1].product_columns == 10,
    "unexpected horizontal product")
  product:close()
  local any = row_tools:any_columns({ "active" })
  check(any:to_table()[1].any_columns == true, "unexpected horizontal any")
  any:close()
  local all = row_tools:all_columns({ "active" })
  check(all:to_table()[1].all_columns == true, "unexpected horizontal all")
  all:close()
  local count_true = row_tools:count_true_columns({ "active" })
  check(count_true:to_table()[1].count_true_columns == 1,
    "unexpected horizontal true count")
  count_true:close()
  local first = row_tools:first_non_null_columns({ "name", "team" })
  check(first:to_table()[1].first_non_null_columns == "ana",
    "unexpected first non-null")
  first:close()
end
do
  local count = row_tools:group_count("team"):sort("team")
  check(count:shape() == 2, "unexpected group_count shape")
  check(count:to_table()[1].count == 2, "unexpected group_count value")
  count:close()
  local sum = row_tools:group_sum("team", "score"):sort("team")
  check(sum:to_table()[1].sum == 17, "unexpected group_sum value")
  sum:close()
  local mean = row_tools:group_mean("team", "score"):sort("team")
  check(mean:to_table()[1].mean == 8.5, "unexpected group_mean value")
  mean:close()
  local minimum = row_tools:group_min("team", "score"):sort("team")
  check(minimum:to_table()[1].min == 5, "unexpected group_min value")
  minimum:close()
  local maximum = row_tools:group_max("team", "score"):sort("team")
  check(maximum:to_table()[1].max == 12, "unexpected group_max value")
  maximum:close()
end
do
  local median = row_tools:group_median("team", "score"):sort("team")
  check(median:to_table()[1].median == 8.5,
    "unexpected group_median value")
  median:close()
  local std = row_tools:group_std("team", "score"):sort("team")
  check(math.abs(std:to_table()[1].std - 4.9497474683058) < 1e-12,
    "unexpected group_std value")
  std:close()
  local variance = row_tools:group_var("team", "score"):sort("team")
  check(variance:to_table()[1].var == 24.5, "unexpected group_var value")
  variance:close()
  local distinct = row_tools:group_n_unique("team", "score"):sort("team")
  check(distinct:to_table()[1].n_unique == 2,
    "unexpected group_n_unique value")
  distinct:close()
  local first = row_tools:group_first("team", "score"):sort("team")
  check(first:to_table()[1].first ~= nil, "unexpected group_first value")
  first:close()
end
do
  local last = row_tools:group_last("team", "active"):sort("team")
  check(last:to_table()[1].last == true, "unexpected group_last value")
  last:close()
  local any = row_tools:group_any("team", "active"):sort("team")
  check(any:to_table()[1].any == true, "unexpected group_any value")
  any:close()
  local all = row_tools:group_all("team", "active"):sort("team")
  check(all:to_table()[1].all == false, "unexpected group_all value")
  all:close()
  local count_true = row_tools:group_count_true("team", "active"):sort("team")
  check(count_true:to_table()[1].count_true == 1,
    "unexpected group_count_true value")
  count_true:close()
  local count_false =
    row_tools:group_count_false("team", "active"):sort("team")
  check(count_false:to_table()[1].count_false == 1,
    "unexpected group_count_false value")
  count_false:close()
end
do
  local bounds = row_tools:min_max("score")
  check(bounds.min == 5 and bounds.max == 12, "unexpected min_max")
  check(row_tools:range("score") == 7, "unexpected range")
  check(row_tools:midrange("score") == 8.5, "unexpected midrange")
  check(row_tools:iqr("score") == 3, "unexpected iqr")
  local summary = row_tools:five_number_summary("score")
  check(summary.min == 5 and summary.median == 9 and summary.max == 12,
    "unexpected five-number summary")
end
do
  local quantile = row_tools:group_quantile("team", "score", 0.5):sort("team")
  check(quantile:to_table()[1].quantile == 8.5,
    "unexpected group_quantile")
  quantile:close()
  local q1 = row_tools:group_q1("team", "score"):sort("team")
  check(q1:to_table()[1].q1 == 6.75, "unexpected group_q1")
  q1:close()
  local q3 = row_tools:group_q3("team", "score"):sort("team")
  check(q3:to_table()[1].q3 == 10.25, "unexpected group_q3")
  q3:close()
  local iqr = row_tools:group_iqr("team", "score"):sort("team")
  check(iqr:to_table()[1].iqr == 3.5, "unexpected group_iqr")
  iqr:close()
  local spread = row_tools:group_range("team", "score"):sort("team")
  check(spread:to_table()[1].range == 7, "unexpected group_range")
  spread:close()
end
do
  local minimum = row_tools:group_min_text("team", "name"):sort("team")
  check(minimum:to_table()[1].min_text == "caio",
    "unexpected group_min_text")
  minimum:close()
  local maximum = row_tools:group_max_text("team", "name"):sort("team")
  check(maximum:to_table()[1].max_text == "duda",
    "unexpected group_max_text")
  maximum:close()
  local concat = row_tools:group_concat("team", "name", "-"):sort("team")
  check(concat:to_table()[1].concat:find("caio", 1, true) ~= nil,
    "unexpected group_concat")
  concat:close()
  local distinct =
    row_tools:group_concat_distinct("team", "name", ","):sort("team")
  check(distinct:to_table()[1].concat_distinct:find("caio", 1, true) ~= nil,
    "unexpected group_concat_distinct")
  distinct:close()
  local blank = row_tools:group_count_blank("team", "name")
  check(blank:to_table()[1].count_blank == 0,
    "unexpected group_count_blank")
  blank:close()
end
do
  local positive = row_tools:is_positive("score")
  check(positive:to_table()[1].is_positive == true,
    "unexpected is_positive")
  positive:close()
  local negative = row_tools:is_negative("score")
  check(negative:to_table()[1].is_negative == false,
    "unexpected is_negative")
  negative:close()
  local zero = row_tools:is_zero("score")
  check(zero:to_table()[1].is_zero == false, "unexpected is_zero")
  zero:close()
  local even = row_tools:is_even("score")
  check(even:to_table()[1].is_even == true, "unexpected is_even")
  even:close()
  local odd = row_tools:is_odd("score")
  check(odd:to_table()[1].is_odd == false, "unexpected is_odd")
  odd:close()
end
do
  local regex = row_tools:regex_match("name", "^a")
  check(regex:to_table()[1].regex_match == true,
    "unexpected regex_match")
  regex:close()
  local not_regex = row_tools:not_regex_match("name", "^a")
  check(not_regex:to_table()[1].not_regex_match == false,
    "unexpected not_regex_match")
  not_regex:close()
  local not_blank = row_tools:is_not_blank("name")
  check(not_blank:to_table()[1].is_not_blank == true,
    "unexpected is_not_blank")
  not_blank:close()
  local empty = row_tools:is_empty_string("name")
  check(empty:to_table()[1].is_empty_string == false,
    "unexpected is_empty_string")
  empty:close()
  local whitespace = row_tools:is_whitespace("name")
  check(whitespace:to_table()[1].is_whitespace == false,
    "unexpected is_whitespace")
  whitespace:close()
end
do
  local prefix = row_tools:strip_prefix("name", "a")
  check(prefix:to_table()[1].strip_prefix == "na",
    "unexpected strip_prefix")
  prefix:close()
  local suffix = row_tools:strip_suffix("name", "a")
  check(suffix:to_table()[1].strip_suffix == "an",
    "unexpected strip_suffix")
  suffix:close()
  do
    local prefix = row_tools:strip_prefix_ignore_case("name", "A")
    check(prefix:to_table()[1].strip_prefix_ignore_case == "na",
      "unexpected strip_prefix_ignore_case")
    prefix:close()
    local suffix = row_tools:strip_suffix_ignore_case("name", "A")
    check(suffix:to_table()[1].strip_suffix_ignore_case == "an",
      "unexpected strip_suffix_ignore_case")
    suffix:close()
    local ensured_prefix = row_tools:ensure_prefix("name", "pre-")
    check(ensured_prefix:to_table()[1].ensure_prefix == "pre-ana",
      "unexpected ensure_prefix")
    ensured_prefix:close()
    local ensured_suffix = row_tools:ensure_suffix("name", "-end")
    check(ensured_suffix:to_table()[1].ensure_suffix == "ana-end",
      "unexpected ensure_suffix")
    ensured_suffix:close()
    local paired = row_tools:strip_affixes("name", "a", "a")
    check(paired:to_table()[1].strip_affixes == "n",
      "unexpected strip_affixes")
    paired:close()
  end
  do
    local prefix = row_tools:ensure_prefix_ignore_case("name", "A-")
    check(prefix:to_table()[1].ensure_prefix_ignore_case == "A-ana",
      "unexpected ensure_prefix_ignore_case")
    prefix:close()
    local suffix = row_tools:ensure_suffix_ignore_case("name", "-A")
    check(suffix:to_table()[1].ensure_suffix_ignore_case == "ana-A",
      "unexpected ensure_suffix_ignore_case")
    suffix:close()
    local ensured = row_tools:ensure_affixes("name", "pre-", "-end")
    check(ensured:to_table()[1].ensure_affixes == "pre-ana-end",
      "unexpected ensure_affixes")
    ensured:close()
    local ensured_ci = row_tools:ensure_affixes_ignore_case("name",
      "PRE-", "-END")
    check(ensured_ci:to_table()[1].ensure_affixes_ignore_case ==
      "PRE-ana-END", "unexpected ensure_affixes_ignore_case")
    ensured_ci:close()
    local stripped = row_tools:strip_affixes_ignore_case("name", "A", "A")
    check(stripped:to_table()[1].strip_affixes_ignore_case == "n",
      "unexpected strip_affixes_ignore_case")
    stripped:close()
  end
  local count = row_tools:count_substring("name", "a")
  check(count:to_table()[1].count_substring == 2,
    "unexpected count_substring")
  count:close()
  local alpha = row_tools:is_alpha("name")
  check(alpha:to_table()[1].is_alpha == true, "unexpected is_alpha")
  alpha:close()
  local digit = row_tools:is_digit("name")
  check(digit:to_table()[1].is_digit == false, "unexpected is_digit")
  digit:close()
end
do
  local degrees = row_tools:degrees("score")
  check(math.abs(degrees:to_table()[1].degrees - 572.95779513082) < 1e-9,
    "unexpected degrees")
  degrees:close()
  local radians = row_tools:radians("score")
  check(math.abs(radians:to_table()[1].radians - 0.17453292519943) < 1e-12,
    "unexpected radians")
  radians:close()
  local cotangent = row_tools:cot("score")
  check(math.abs(cotangent:to_table()[1].cot - 1.5423510453569) < 1e-12,
    "unexpected cot")
  cotangent:close()
  local secant = row_tools:sec("score")
  check(math.abs(secant:to_table()[1].sec + 1.1917935066879) < 1e-12,
    "unexpected sec")
  secant:close()
  local atan2 = row_tools:atan2("score", "score")
  check(math.abs(atan2:to_table()[1].atan2 - math.pi / 4) < 1e-12,
    "unexpected atan2")
  atan2:close()
end
do
  local constant = row_tools:drop_constant_columns()
  check(#constant:columns() == 4, "unexpected drop_constant_columns")
  constant:close()
  local all_null = row_tools:drop_all_null_columns()
  check(#all_null:columns() == 4, "unexpected drop_all_null_columns")
  all_null:close()
  local with_nulls = row_tools:drop_columns_with_nulls()
  check(#with_nulls:columns() == 4, "unexpected drop_columns_with_nulls")
  with_nulls:close()
  local duplicates = row_tools:drop_duplicate_columns()
  check(#duplicates:columns() == 4, "unexpected drop_duplicate_columns")
  duplicates:close()
  local prefixed = row_tools:drop_columns_by_prefix("pre_")
  check(#prefixed:columns() == 4, "unexpected drop_columns_by_prefix")
  prefixed:close()
end
do
  local prefix = row_tools:select_columns_by_prefix("na")
  check(table.concat(prefix:columns(), ",") == "name",
    "unexpected select_columns_by_prefix")
  prefix:close()
  local suffix = row_tools:select_columns_by_suffix("e")
  check(table.concat(suffix:columns(), ",") == "name,score,active",
    "unexpected select_columns_by_suffix")
  suffix:close()
  local pattern = row_tools:select_columns_by_pattern("^s")
  check(table.concat(pattern:columns(), ",") == "score",
    "unexpected select_columns_by_pattern")
  pattern:close()
  local dropped_suffix = row_tools:drop_columns_by_suffix("e")
  check(table.concat(dropped_suffix:columns(), ",") == "team",
    "unexpected drop_columns_by_suffix")
  dropped_suffix:close()
  local dropped_pattern = row_tools:drop_columns_by_pattern("^s")
  check(table.concat(dropped_pattern:columns(), ",") == "name,team,active",
    "unexpected drop_columns_by_pattern")
  dropped_pattern:close()
end
do
  local upper = row_tools:uppercase_columns()
  check(upper:columns()[1] == "NAME", "unexpected uppercase_columns")
  upper:close()
  local lower = row_tools:lowercase_columns()
  check(lower:columns()[1] == "name", "unexpected lowercase_columns")
  lower:close()
  local replaced = row_tools:replace_column_prefix("na", "x_")
  check(replaced:columns()[1] == "x_me",
    "unexpected replace_column_prefix")
  replaced:close()
  local replaced_suffix = row_tools:replace_column_suffix("e", "x")
  check(replaced_suffix:columns()[1] == "namx",
    "unexpected replace_column_suffix")
  replaced_suffix:close()
  local spaced = row_tools:rename({ name = " name " })
  local trimmed = spaced:trim_column_names()
  check(trimmed:columns()[1] == "name", "unexpected trim_column_names")
  trimmed:close()
  spaced:close()
end
do
  local log2 = row_tools:log2("score")
  check(math.abs(log2:to_table()[1].log2 - 3.3219280948874) < 1e-12,
    "unexpected log2")
  log2:close()
  local logged = row_tools:log("score", 2)
  check(math.abs(logged:to_table()[1].log - 3.3219280948874) < 1e-12,
    "unexpected log")
  logged:close()
  local powered = row_tools:pow_base(2, "score")
  check(powered:to_table()[1].pow_base == 1024, "unexpected pow_base")
  powered:close()
  local root = row_tools:root("score", 2)
  check(math.abs(root:to_table()[1].root - 3.1622776601684) < 1e-12,
    "unexpected root")
  root:close()
  local exponential = row_tools:exp10("score")
  check(exponential:to_table()[1].exp10 == 10000000000,
    "unexpected exp10")
  exponential:close()
end
do
  local numeric = row_tools:numeric_summary("score")
  check(numeric.count == 5 and numeric.mean == 8.6,
    "unexpected numeric_summary")
  local text = row_tools:string_summary("name")
  check(text.min == "ana" and text.max == "eva",
    "unexpected string_summary")
  local boolean = row_tools:column_summary("active")
  check(boolean.dtype == "bool" and boolean.n_unique == 2,
    "unexpected column_summary")
  local described = row_tools:describe({ "team", "score" })
  check(#described == 2 and described[2].name == "score",
    "unexpected describe")
end
do
  local chosen = row_tools:if_else("active", "name", "team")
  check(chosen:to_table()[1].if_else == "ana", "unexpected if_else")
  chosen:close()
  local filled = row_tools:if_null("score", 0)
  check(filled:to_table()[1].if_null == 10, "unexpected if_null")
  filled:close()
  local zero = row_tools:if_zero("score", 7)
  check(zero:to_table()[1].if_zero == 10, "unexpected if_zero")
  zero:close()
  local negative = row_tools:if_negative("score", 7)
  check(negative:to_table()[1].if_negative == 10,
    "unexpected if_negative")
  negative:close()
  local positive = row_tools:if_positive("score", 7)
  check(positive:to_table()[1].if_positive == 7,
    "unexpected if_positive")
  positive:close()
end
do
  local prepended = row_tools:prepend_str("name", "<")
  check(prepended:to_table()[1].prepend_str == "<ana",
    "unexpected prepend_str")
  prepended:close()
  local appended = row_tools:append_str("name", ">")
  check(appended:to_table()[1].append_str == "ana>",
    "unexpected append_str")
  appended:close()
  local surrounded = row_tools:surround_str("name", "[", "]")
  check(surrounded:to_table()[1].surround_str == "[ana]",
    "unexpected surround_str")
  surrounded:close()
  local quoted = row_tools:quote_str("name")
  check(quoted:to_table()[1].quote_str == "'ana'", "unexpected quote_str")
  quoted:close()
  local parenthesized = row_tools:parenthesize("name")
  check(parenthesized:to_table()[1].parenthesize == "(ana)",
    "unexpected parenthesize")
  parenthesized:close()
  local expected = {
    square_bracket = "[ana]",
    brace_str = "{ana}",
    angle_bracket = "<ana>",
    double_quote_str = '"ana"',
    backtick_str = "`ana`",
  }
  for method, want in pairs(expected) do
    local wrapped = row_tools[method](row_tools, "name")
    check(wrapped:to_table()[1][method] == want,
      "unexpected " .. method)
    wrapped:close()
  end
end
do
  local expected = {
    equals_signs = "=ana=",
    pipe_str = "|ana|",
    slash_str = "/ana/",
    tilde_str = "~ana~",
    asterisk_str = "*ana*",
  }
  for method, want in pairs(expected) do
    local wrapped = row_tools[method](row_tools, "name")
    check(wrapped:to_table()[1][method] == want,
      "unexpected " .. method)
    wrapped:close()
  end
end
do
  for _, method in ipairs({ "second_char", "middle_char",
      "penultimate_char" }) do
    local value = row_tools[method](row_tools, "name")
    check(value:to_table()[1][method] == "n", "unexpected " .. method)
    value:close()
  end
  local left = row_tools:drop_left("name", 1)
  check(left:to_table()[1].drop_left == "na", "unexpected drop_left")
  left:close()
  local right = row_tools:drop_right("name", 1)
  check(right:to_table()[1].drop_right == "an", "unexpected drop_right")
  right:close()
end
do
  local trimmed = row_tools:is_trimmed("name")
  check(trimmed:to_table()[1].is_trimmed == true, "unexpected is_trimmed")
  trimmed:close()
  local leading = row_tools:has_leading_whitespace("name")
  check(leading:to_table()[1].has_leading_whitespace == false,
    "unexpected has_leading_whitespace")
  leading:close()
  local trailing = row_tools:has_trailing_whitespace("name")
  check(trailing:to_table()[1].has_trailing_whitespace == false,
    "unexpected has_trailing_whitespace")
  trailing:close()
  check(row_tools:count_has_leading_whitespace("name") == 0,
    "unexpected count_has_leading_whitespace")
  check(row_tools:count_has_trailing_whitespace("name") == 0,
    "unexpected count_has_trailing_whitespace")
end
do
  local leading = row_tools:has_not_leading_whitespace("name")
  check(leading:to_table()[1].has_not_leading_whitespace == true,
    "unexpected has_not_leading_whitespace")
  leading:close()
  local trailing = row_tools:has_not_trailing_whitespace("name")
  check(trailing:to_table()[1].has_not_trailing_whitespace == true,
    "unexpected has_not_trailing_whitespace")
  trailing:close()
  check(row_tools:count_not_has_leading_whitespace("name") == 5,
    "unexpected count_not_has_leading_whitespace")
  check(row_tools:count_not_has_trailing_whitespace("name") == 5,
    "unexpected count_not_has_trailing_whitespace")
  local trimmed = row_tools:filter_is_trimmed("name")
  check(trimmed:shape() == 5, "unexpected filter_is_trimmed")
  trimmed:close()
end
do
  local leading = row_tools:filter_has_leading_whitespace("name")
  check(leading:shape() == 0, "unexpected filter_has_leading_whitespace")
  leading:close()
  local trailing = row_tools:filter_has_trailing_whitespace("name")
  check(trailing:shape() == 0, "unexpected filter_has_trailing_whitespace")
  trailing:close()
  local not_leading = row_tools:filter_not_has_leading_whitespace("name")
  check(not_leading:shape() == 5,
    "unexpected filter_not_has_leading_whitespace")
  not_leading:close()
  local not_trailing = row_tools:filter_not_has_trailing_whitespace("name")
  check(not_trailing:shape() == 5,
    "unexpected filter_not_has_trailing_whitespace")
  not_trailing:close()
  local edge = row_tools:has_edge_whitespace("name")
  check(edge:to_table()[1].has_edge_whitespace == false,
    "unexpected has_edge_whitespace")
  edge:close()
end
do
  check(row_tools:count_edge_whitespace("name") == 0,
    "unexpected count_edge_whitespace")
  local marked = row_tools:has_not_edge_whitespace("name")
  check(marked:to_table()[1].has_not_edge_whitespace == true,
    "unexpected has_not_edge_whitespace")
  marked:close()
  check(row_tools:count_not_has_edge_whitespace("name") == 5,
    "unexpected count_not_has_edge_whitespace")
  local with_edge = row_tools:filter_has_edge_whitespace("name")
  check(with_edge:shape() == 0,
    "unexpected filter_has_edge_whitespace")
  with_edge:close()
  local without_edge = row_tools:filter_not_has_edge_whitespace("name")
  check(without_edge:shape() == 5,
    "unexpected filter_not_has_edge_whitespace")
  without_edge:close()
end
do
  local counts = {
    group_count_edge_whitespace = "count_edge_whitespace",
    group_count_not_edge_whitespace = "count_not_edge_whitespace",
  }
  for method, output in pairs(counts) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local want
      if method == "group_count_edge_whitespace" then
        want = 0
      else
        want = row.team == "red" and 3 or 2
      end
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local flags = {
    group_has_edge_whitespace = "has_edge_whitespace",
    group_has_not_edge_whitespace = "has_not_edge_whitespace",
    group_has_leading_whitespace = "has_leading_whitespace",
  }
  for method, output in pairs(flags) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local want = method == "group_has_not_edge_whitespace"
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local not_leading = row_tools:group_has_not_leading_whitespace("team",
    "name")
  for _, row in ipairs(not_leading:to_table()) do
    check(row.has_not_leading_whitespace == true,
      "unexpected group_has_not_leading_whitespace")
  end
  not_leading:close()
  local leading = row_tools:group_count_has_leading_whitespace("team",
    "name")
  for _, row in ipairs(leading:to_table()) do
    check(row.count_has_leading_whitespace == 0,
      "unexpected group_count_has_leading_whitespace")
  end
  leading:close()
  local not_leading_count =
    row_tools:group_count_not_has_leading_whitespace("team", "name")
  for _, row in ipairs(not_leading_count:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_not_has_leading_whitespace == want,
      "unexpected group_count_not_has_leading_whitespace")
  end
  not_leading_count:close()
  local trailing = row_tools:group_has_trailing_whitespace("team", "name")
  for _, row in ipairs(trailing:to_table()) do
    check(row.has_trailing_whitespace == false,
      "unexpected group_has_trailing_whitespace")
  end
  trailing:close()
  local trailing_count = row_tools:group_count_has_trailing_whitespace(
    "team", "name")
  for _, row in ipairs(trailing_count:to_table()) do
    check(row.count_has_trailing_whitespace == 0,
      "unexpected group_count_has_trailing_whitespace")
  end
  trailing_count:close()
end
do
  local trailing = row_tools:group_has_not_trailing_whitespace("team",
    "name")
  for _, row in ipairs(trailing:to_table()) do
    check(row.has_not_trailing_whitespace == true,
      "unexpected group_has_not_trailing_whitespace")
  end
  trailing:close()
  local trailing_count = row_tools:group_count_not_has_trailing_whitespace(
    "team", "name")
  for _, row in ipairs(trailing_count:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_not_has_trailing_whitespace == want,
      "unexpected group_count_not_has_trailing_whitespace")
  end
  trailing_count:close()
  local eq_count = row_tools:group_count_length_eq("team", "name", 3)
  for _, row in ipairs(eq_count:to_table()) do
    local want = row.team == "red" and 3 or 0
    check(row.count_length_eq == want, "unexpected group_count_length_eq")
  end
  eq_count:close()
  local gt_count = row_tools:group_count_length_gt("team", "name", 3)
  for _, row in ipairs(gt_count:to_table()) do
    local want = row.team == "blue" and 2 or 0
    check(row.count_length_gt == want, "unexpected group_count_length_gt")
  end
  gt_count:close()
  local eq_flag = row_tools:group_has_length_eq("team", "name", 3)
  for _, row in ipairs(eq_flag:to_table()) do
    local want = row.team == "red"
    check(row.has_length_eq == want, "unexpected group_has_length_eq")
  end
  eq_flag:close()
end
do
  local lt = row_tools:group_count_length_lt("team", "name", 3)
  for _, row in ipairs(lt:to_table()) do
    check(row.count_length_lt == 0, "unexpected group_count_length_lt")
  end
  lt:close()
  local gt_flag = row_tools:group_has_length_gt("team", "name", 3)
  for _, row in ipairs(gt_flag:to_table()) do
    local want = row.team == "blue"
    check(row.has_length_gt == want, "unexpected group_has_length_gt")
  end
  gt_flag:close()
  local lt_flag = row_tools:group_has_length_lt("team", "name", 3)
  for _, row in ipairs(lt_flag:to_table()) do
    check(row.has_length_lt == false, "unexpected group_has_length_lt")
  end
  lt_flag:close()
  local between = row_tools:group_count_length_between("team", "name", 3,
    4)
  for _, row in ipairs(between:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_length_between == want,
      "unexpected group_count_length_between")
  end
  between:close()
  local between_flag = row_tools:group_has_length_between("team", "name",
    3, 4)
  for _, row in ipairs(between_flag:to_table()) do
    check(row.has_length_between == true,
      "unexpected group_has_length_between")
  end
  between_flag:close()
end
do
  local gte_count = row_tools:group_count_length_gte("team", "name", 3)
  for _, row in ipairs(gte_count:to_table()) do
    local want = row.team == "red" and 3 or 2
    check(row.count_length_gte == want,
      "unexpected group_count_length_gte")
  end
  gte_count:close()
  local lte_count = row_tools:group_count_length_lte("team", "name", 3)
  for _, row in ipairs(lte_count:to_table()) do
    local want = row.team == "red" and 3 or 0
    check(row.count_length_lte == want,
      "unexpected group_count_length_lte")
  end
  lte_count:close()
  local gte_flag = row_tools:group_has_length_gte("team", "name", 3)
  for _, row in ipairs(gte_flag:to_table()) do
    check(row.has_length_gte == true,
      "unexpected group_has_length_gte")
  end
  gte_flag:close()
  local lte_flag = row_tools:group_has_length_lte("team", "name", 3)
  for _, row in ipairs(lte_flag:to_table()) do
    local want = row.team == "red"
    check(row.has_length_lte == want,
      "unexpected group_has_length_lte")
  end
  lte_flag:close()
  local outside = row_tools:group_count_length_not_between("team", "name",
    3, 3)
  for _, row in ipairs(outside:to_table()) do
    local want = row.team == "blue" and 2 or 0
    check(row.count_length_not_between == want,
      "unexpected group_count_length_not_between")
  end
  outside:close()
end
do
  local empty = row_tools:filter_empty_string("name")
  check(empty:shape() == 0, "unexpected filter_empty_string")
  empty:close()
  local nonempty = row_tools:filter_not_empty_string("name")
  check(nonempty:shape() == 5, "unexpected filter_not_empty_string")
  nonempty:close()
  check(row_tools:count_not_empty_string("name") == 5,
    "unexpected count_not_empty_string")
  check(row_tools:has_not_empty_string("name") == true,
    "unexpected has_not_empty_string")
  local grouped = row_tools:group_has_length_not_between("team", "name",
    3, 3)
  for _, row in ipairs(grouped:to_table()) do
    local want = row.team == "blue"
    check(row.has_length_not_between == want,
      "unexpected group_has_length_not_between")
  end
  grouped:close()
end
do
  local cases = {
    { method = "filter_has_whitespace", rows = 0 },
    { method = "filter_not_has_whitespace", rows = 5 },
    { method = "filter_has_carriage_return", rows = 0 },
    { method = "filter_not_has_carriage_return", rows = 5 },
  }
  for _, case in ipairs(cases) do
    local filtered = row_tools[case.method](row_tools, "name")
    check(filtered:shape() == case.rows, "unexpected " .. case.method)
    filtered:close()
  end
  local equal = row_tools:filter_equals_ignore_case("name", "ANA")
  check(equal:shape() == 1, "unexpected filter_equals_ignore_case")
  equal:close()
end
do
  local different = row_tools:filter_not_equals_ignore_case("name", "ANA")
  check(different:shape() == 4,
    "unexpected filter_not_equals_ignore_case")
  different:close()
  check(row_tools:count_equals_ignore_case("name", "ANA") == 1,
    "unexpected count_equals_ignore_case")
  check(row_tools:count_not_equals_ignore_case("name", "ANA") == 4,
    "unexpected count_not_equals_ignore_case")
  check(row_tools:has_equals_ignore_case("name", "ANA") == true,
    "unexpected has_equals_ignore_case")
  check(row_tools:has_not_equals_ignore_case("name", "ANA") == true,
    "unexpected has_not_equals_ignore_case")
end
do
  local equal = row_tools:filter_equals("name", "ana")
  check(equal:shape() == 1, "unexpected filter_equals")
  equal:close()
  local different = row_tools:filter_not_equals("name", "ana")
  check(different:shape() == 4, "unexpected filter_not_equals")
  different:close()
  check(row_tools:count_equals("name", "ana") == 1,
    "unexpected count_equals")
  check(row_tools:count_not_equals("name", "ana") == 4,
    "unexpected count_not_equals")
  check(row_tools:has_equals("name", "ana") == true,
    "unexpected has_equals")
end
do
  check(row_tools:has_not_equals("name", "zz") == true,
    "unexpected has_not_equals")
  check(row_tools:has_not_contains("name", "zz") == true,
    "unexpected has_not_contains")
  local contains = row_tools:filter_not_contains_ignore_case("name", "AN")
  check(contains:shape() == 4,
    "unexpected filter_not_contains_ignore_case")
  contains:close()
  local starts = row_tools:filter_not_starts_with_ignore_case("name", "A")
  check(starts:shape() == 4,
    "unexpected filter_not_starts_with_ignore_case")
  starts:close()
  local ends = row_tools:filter_not_ends_with_ignore_case("name", "A")
  check(ends:shape() == 1,
    "unexpected filter_not_ends_with_ignore_case")
  ends:close()
end
do
  check(row_tools:count_like("name", "a%") == 1,
    "unexpected count_like")
  local matching = row_tools:filter_like_ignore_case("name", "A%")
  check(matching:shape() == 1, "unexpected filter_like_ignore_case")
  matching:close()
  local other = row_tools:filter_not_like_ignore_case("name", "A%")
  check(other:shape() == 4, "unexpected filter_not_like_ignore_case")
  other:close()
  check(row_tools:has_not_like("name", "z%") == true,
    "unexpected has_not_like")
  check(row_tools:has_not_like_any("name", { "a%", "b%" }) == true,
    "unexpected has_not_like_any")
end
do
  local different = row_tools:filter_not_eq("name", "ana")
  check(different:shape() == 4, "unexpected filter_not_eq")
  different:close()
  check(row_tools:count_eq("name", "ana") == 1,
    "unexpected count_eq")
  check(row_tools:count_not_eq("name", "ana") == 4,
    "unexpected count_not_eq")
  check(row_tools:has_eq("name", "ana") == true,
    "unexpected has_eq")
  check(row_tools:has_not_eq("name", "ana") == true,
    "unexpected has_not_eq")
end
do
  check(row_tools:has_not_regex("name", "z") == true,
    "unexpected has_not_regex")
  check(row_tools:count_not_regex_any("name", { "^a", "^b" }) == 3,
    "unexpected count_not_regex_any")
  check(row_tools:has_not_regex_any("name", { "^a", "^b" }) == true,
    "unexpected has_not_regex_any")
  check(row_tools:count_not_regex_all("name", { "^a", "^b" }) == 5,
    "unexpected count_not_regex_all")
  check(row_tools:has_not_regex_all("name", { "^a", "^b" }) == true,
    "unexpected has_not_regex_all")
end
do
  check(row_tools:count_not_regex_any_ignore_case("name",
    { "^A", "^B" }) == 3,
    "unexpected count_not_regex_any_ignore_case")
  check(row_tools:has_not_regex_any_ignore_case("name",
    { "^A", "^B" }) == true,
    "unexpected has_not_regex_any_ignore_case")
  check(row_tools:count_not_regex_all_ignore_case("name",
    { "^A", "^B" }) == 5,
    "unexpected count_not_regex_all_ignore_case")
  check(row_tools:has_not_regex_all_ignore_case("name",
    { "^A", "^B" }) == true,
    "unexpected has_not_regex_all_ignore_case")
  check(row_tools:count_not_like_any("name", { "a%", "b%" }) == 3,
    "unexpected count_not_like_any")
end
do
  check(row_tools:count_eq_column("name", "name") == 5,
    "unexpected count_eq_column")
  check(row_tools:has_eq_column("name", "name") == true,
    "unexpected has_eq_column")
  check(row_tools:count_ne_column("name", "name") == 0,
    "unexpected count_ne_column")
  check(row_tools:has_ne_column("name", "name") == false,
    "unexpected has_ne_column")
  check(row_tools:count_eq_column_ignore_case("name", "name") == 5,
    "unexpected count_eq_column_ignore_case")
end
do
  check(row_tools:count_ne_column_ignore_case("name", "name") == 0,
    "unexpected count_ne_column_ignore_case")
  check(row_tools:has_ne_column_ignore_case("name", "name") == false,
    "unexpected has_ne_column_ignore_case")
  check(row_tools:count_less_column("name", "name") == 0,
    "unexpected count_less_column")
  check(row_tools:has_less_column("name", "name") == false,
    "unexpected has_less_column")
  check(row_tools:count_less_equal_column("name", "name") == 5,
    "unexpected count_less_equal_column")
end
do
  check(row_tools:has_less_equal_column("name", "name") == true,
    "unexpected has_less_equal_column")
  check(row_tools:count_greater_column("name", "name") == 0,
    "unexpected count_greater_column")
  check(row_tools:has_greater_column("name", "name") == false,
    "unexpected has_greater_column")
  check(row_tools:count_greater_equal_column("name", "name") == 5,
    "unexpected count_greater_equal_column")
  check(row_tools:has_greater_equal_column("name", "name") == true,
    "unexpected has_greater_equal_column")
end
do
  local greater_equal =
    row_tools:filter_greater_equal_column_ignore_case("name", "name")
  check(greater_equal:shape() == 5,
    "unexpected filter_greater_equal_column_ignore_case")
  greater_equal:close()
  check(row_tools:count_less_column_ignore_case("name", "name") == 0,
    "unexpected count_less_column_ignore_case")
  check(row_tools:has_less_column_ignore_case("name", "name") == false,
    "unexpected has_less_column_ignore_case")
  check(row_tools:count_less_equal_column_ignore_case("name", "name") == 5,
    "unexpected count_less_equal_column_ignore_case")
  check(row_tools:has_less_equal_column_ignore_case("name", "name") == true,
    "unexpected has_less_equal_column_ignore_case")
end
do
  check(row_tools:has_eq_column_ignore_case("name", "name") == true,
    "unexpected has_eq_column_ignore_case")
  check(row_tools:count_greater_column_ignore_case("name", "name") == 0,
    "unexpected count_greater_column_ignore_case")
  check(row_tools:has_greater_column_ignore_case("name", "name") == false,
    "unexpected has_greater_column_ignore_case")
  check(row_tools:count_greater_equal_column_ignore_case("name", "name") == 5,
    "unexpected count_greater_equal_column_ignore_case")
  check(row_tools:has_greater_equal_column_ignore_case("name", "name") == true,
    "unexpected has_greater_equal_column_ignore_case")
end
do
  check(row_tools:count_between_columns("score", "score", "score") == 5,
    "unexpected count_between_columns")
  check(row_tools:has_between_columns("score", "score", "score") == true,
    "unexpected has_between_columns")
  local outside = row_tools:filter_not_between_columns("score", "score",
    "score")
  check(outside:shape() == 0, "unexpected filter_not_between_columns")
  outside:close()
  check(row_tools:count_not_between_columns("score", "score",
    "score") == 0, "unexpected count_not_between_columns")
  check(row_tools:has_not_between_columns("score", "score",
    "score") == false, "unexpected has_not_between_columns")
end
do
  check(row_tools:has_between("score", 7, 10) == true,
    "unexpected has_between")
  local outside = row_tools:filter_not_between("score", 7, 10)
  check(outside:shape() == 2, "unexpected filter_not_between")
  outside:close()
  check(row_tools:count_not_between("score", 7, 10) == 2,
    "unexpected count_not_between")
  check(row_tools:has_not_between("score", 7, 10) == true,
    "unexpected has_not_between")
  local marked = row_tools:not_between("score", 7, 10)
  local rows = marked:to_table()
  check(rows[1].not_between == false, "unexpected not_between")
  check(rows[3].not_between == true, "unexpected not_between")
  marked:close()
end
do
  local negated = row_tools:negate("score")
  check(negated:to_table()[1].negate == -10, "unexpected negate")
  negated:close()
  local squared = row_tools:square("score")
  check(squared:to_table()[1].square == 100, "unexpected square")
  squared:close()
  local cubed = row_tools:cube("score")
  check(cubed:to_table()[1].cube == 1000, "unexpected cube")
  cubed:close()
  local reciprocal = row_tools:reciprocal("score")
  check(reciprocal:to_table()[1].reciprocal == 0.1,
    "unexpected reciprocal")
  reciprocal:close()
  local linear = row_tools:linear("score", 2, 3)
  check(linear:to_table()[1].linear == 23, "unexpected linear")
  linear:close()
end
do
  local source = row_tools:linear("score", 1.23456, 0)
  local truncated = source:trunc("linear")
  check(truncated:to_table()[1].trunc == 12, "unexpected trunc")
  truncated:close()
  local precise = source:trunc_to("linear", 2)
  check(precise:to_table()[1].trunc_to == 12.34, "unexpected trunc_to")
  precise:close()
  local fraction = source:fract("linear")
  check(math.abs(fraction:to_table()[1].fract - 0.3456) < 1e-12,
    "unexpected fract")
  fraction:close()
  local floored = source:floor_to("linear", 2)
  check(floored:to_table()[1].floor_to == 12.34, "unexpected floor_to")
  floored:close()
  local ceiled = source:ceil_to("linear", 2)
  check(ceiled:to_table()[1].ceil_to == 12.35, "unexpected ceil_to")
  ceiled:close()
  source:close()
end
do
  local minimum = row_tools:clip_min("score", 8)
  check(minimum:to_table()[1].clip_min == 10, "unexpected clip_min")
  minimum:close()
  local maximum = row_tools:clip_max("score", 8)
  check(maximum:to_table()[1].clip_max == 8, "unexpected clip_max")
  maximum:close()
  local range = row_tools:clip_range("score", 8, 9)
  check(range:to_table()[1].clip_range == 9, "unexpected clip_range")
  range:close()
  local symmetric = row_tools:clip_symmetric("score", 9)
  check(symmetric:to_table()[1].clip_symmetric == 9,
    "unexpected clip_symmetric")
  symmetric:close()
  local columns = row_tools:clip_columns("score", "score", "score")
  check(columns:to_table()[1].clip_columns == 10,
    "unexpected clip_columns")
  columns:close()
end
do
  local below = row_tools:is_below("score", 10)
  check(below:to_table()[1].is_below == false, "unexpected is_below")
  below:close()
  local at_most = row_tools:is_at_most("score", 10)
  check(at_most:to_table()[1].is_at_most == true, "unexpected is_at_most")
  at_most:close()
  local above = row_tools:is_above("score", 10)
  check(above:to_table()[1].is_above == false, "unexpected is_above")
  above:close()
  local at_least = row_tools:is_at_least("score", 10)
  check(at_least:to_table()[1].is_at_least == true,
    "unexpected is_at_least")
  at_least:close()
  local approx = row_tools:is_approx("score", 10, 1)
  check(approx:to_table()[1].is_approx == true, "unexpected is_approx")
  approx:close()
end
do
  check(row_tools:q1("score") == 7, "unexpected q1")
  check(row_tools:q3("score") == 10, "unexpected q3")
  check(row_tools:percentile("score", 0.5) == 9, "unexpected percentile")
  check(row_tools:count_true("active") == 3, "unexpected count_true")
  check(row_tools:count_false("active") == 2, "unexpected count_false")
end
do
  local values = row_tools:column_values("name")
  check(#values == 5 and values[1] == "ana", "unexpected column_values")
  local distinct = row_tools:distinct_values("team")
  check(#distinct == 2 and distinct[1] == "red",
    "unexpected distinct_values")
  check(row_tools:first_non_null("name") == "ana",
    "unexpected first_non_null")
  check(row_tools:last_non_null("name") == "eva",
    "unexpected last_non_null")
  check(row_tools:value_at("name", -1) == "eva", "unexpected value_at")
end
do
  local row = row_tools:row_values(1)
  check(row.name == "ana" and row.score == 10, "unexpected row_values")
  local array = row_tools:row_array(2)
  check(#array == 4 and array[1] == "bia", "unexpected row_array")
  check(row_tools:first_row_values().name == "ana",
    "unexpected first_row_values")
  check(row_tools:last_row_values().name == "eva",
    "unexpected last_row_values")
  check(row_tools:cell(2, "name") == "bia", "unexpected cell")
end
do
  local global = row_tools:row_number("score")
  check(global:to_table()[1].row_number == 4, "unexpected row_number")
  global:close()
  local descending = row_tools:row_number_desc("score")
  check(descending:to_table()[1].row_number_desc == 2,
    "unexpected row_number_desc")
  descending:close()
  local grouped = row_tools:group_row_number("team", "score")
  check(grouped:to_table()[1].group_row_number == 3,
    "unexpected group_row_number")
  grouped:close()
  local grouped_desc = row_tools:group_row_number_desc("team", "score")
  check(grouped_desc:to_table()[1].group_row_number_desc == 1,
    "unexpected group_row_number_desc")
  grouped_desc:close()
  local by_columns = row_tools:row_number_by({ "team", "score" })
  check(by_columns:to_table()[1].row_number_by == 5,
    "unexpected row_number_by")
  by_columns:close()
end
do
  local rank = row_tools:percent_rank("score")
  check(rank:to_table()[1].percent_rank == 0.75,
    "unexpected percent_rank")
  rank:close()
  local sum = row_tools:group_sum_over("team", "score")
  check(sum:to_table()[1].group_sum_over == 26,
    "unexpected group_sum_over")
  sum:close()
  local mean = row_tools:group_mean_over("team", "score")
  check(math.abs(mean:to_table()[1].group_mean_over - 26 / 3) < 1e-12,
    "unexpected group_mean_over")
  mean:close()
  local minimum = row_tools:group_min_over("team", "score")
  check(minimum:to_table()[1].group_min_over == 7,
    "unexpected group_min_over")
  minimum:close()
  local maximum = row_tools:group_max_over("team", "score")
  check(maximum:to_table()[1].group_max_over == 10,
    "unexpected group_max_over")
  maximum:close()
end
do
  local source = row_tools:concat_str({ "name", "team" }, "-")
  local before = source:before("concat_str", "-")
  check(before:to_table()[1].before == "ana", "unexpected before")
  before:close()
  local after = source:after("concat_str", "-")
  check(after:to_table()[1].after == "red", "unexpected after")
  after:close()
  local before_last = source:before_last("concat_str", "-")
  check(before_last:to_table()[1].before_last == "ana",
    "unexpected before_last")
  before_last:close()
  local after_last = source:after_last("concat_str", "-")
  check(after_last:to_table()[1].after_last == "red",
    "unexpected after_last")
  after_last:close()
  local count = source:split_count("concat_str", "-")
  check(count:to_table()[1].split_count == 2, "unexpected split_count")
  count:close()
  source:close()
end
do
  local text = row_tools:to_str("score")
  local integer = text:is_integer_string("to_str")
  check(integer:to_table()[1].is_integer_string == true,
    "unexpected is_integer_string")
  integer:close()
  local decimal = text:is_decimal_string("to_str")
  check(decimal:to_table()[1].is_decimal_string == true,
    "unexpected is_decimal_string")
  decimal:close()
  local hex = text:is_hex_string("to_str")
  check(hex:to_table()[1].is_hex_string == true,
    "unexpected is_hex_string")
  hex:close()
  local uuid = text:is_uuid("to_str")
  check(uuid:to_table()[1].is_uuid == false, "unexpected is_uuid")
  uuid:close()
  local email = text:is_email("to_str")
  check(email:to_table()[1].is_email == false, "unexpected is_email")
  email:close()
  local ipv4 = text:is_ipv4("to_str")
  check(ipv4:to_table()[1].is_ipv4 == false, "unexpected is_ipv4")
  ipv4:close()
  local url = text:is_url("to_str")
  check(url:to_table()[1].is_url == false, "unexpected is_url")
  url:close()
  local date = text:is_date_string("to_str")
  check(date:to_table()[1].is_date_string == false,
    "unexpected is_date_string")
  date:close()
  local time = text:is_time_string("to_str")
  check(time:to_table()[1].is_time_string == false,
    "unexpected is_time_string")
  time:close()
  local datetime = text:is_datetime_string("to_str")
  check(datetime:to_table()[1].is_datetime_string == false,
    "unexpected is_datetime_string")
  datetime:close()
  local upper = text:is_uppercase("to_str")
  check(upper:to_table()[1].is_uppercase == false, "unexpected is_uppercase")
  upper:close()
  local lower = text:is_lowercase("to_str")
  check(lower:to_table()[1].is_lowercase == false, "unexpected is_lowercase")
  lower:close()
  local has_upper = text:has_uppercase("to_str")
  check(has_upper:to_table()[1].has_uppercase == false,
    "unexpected has_uppercase")
  has_upper:close()
  local has_lower = text:has_lowercase("to_str")
  check(has_lower:to_table()[1].has_lowercase == false,
    "unexpected has_lowercase")
  has_lower:close()
  local has_digit = text:has_digit("to_str")
  check(has_digit:to_table()[1].has_digit == true, "unexpected has_digit")
  has_digit:close()
  text:close()
end
do
  local divided = row_tools:divide_or("score", 2, 0)
  check(divided:to_table()[1].divide_or == 5, "unexpected divide_or")
  divided:close()
  divided = row_tools:divide_or("score", 0, 99)
  check(divided:to_table()[1].divide_or == 99,
    "unexpected divide_or fallback")
  divided:close()
  local columns = row_tools:divide_columns_or("score", "score", 99)
  check(columns:to_table()[1].divide_columns_or == 1,
    "unexpected divide_columns_or")
  columns:close()
  local zero = row_tools:subtract("score", 10)
  local reciprocal = zero:reciprocal_or("subtract", 99)
  check(reciprocal:to_table()[1].reciprocal_or == 99,
    "unexpected reciprocal_or")
  reciprocal:close()
  zero:close()
  local modulo = row_tools:modulo_or("score", 0, 99)
  check(modulo:to_table()[1].modulo_or == 99, "unexpected modulo_or")
  modulo:close()
  local modulo_columns = row_tools:modulo_columns_or("score", "score", 99)
  check(modulo_columns:to_table()[1].modulo_columns_or == 0,
    "unexpected modulo_columns_or")
  modulo_columns:close()
end
do
  local root = row_tools:sqrt_or("score", 0)
  check(math.abs(root:to_table()[1].sqrt_or - math.sqrt(10)) < 1e-12,
    "unexpected sqrt_or")
  root:close()
  local natural = row_tools:ln_or("score", 0)
  check(math.abs(natural:to_table()[1].ln_or - math.log(10)) < 1e-12,
    "unexpected ln_or")
  natural:close()
  local binary = row_tools:log2_or("score", 0)
  check(math.abs(binary:to_table()[1].log2_or - math.log(10, 2)) < 1e-12,
    "unexpected log2_or")
  binary:close()
  local logged = row_tools:log_or("score", 2, 0)
  check(math.abs(logged:to_table()[1].log_or - math.log(10, 2)) < 1e-12,
    "unexpected log_or")
  logged:close()
  local nth = row_tools:root_or("score", 2, 0)
  check(math.abs(nth:to_table()[1].root_or - math.sqrt(10)) < 1e-12,
    "unexpected root_or")
  nth:close()
end
do
  local asin = row_tools:asin_or("score", 99)
  check(asin:to_table()[1].asin_or == 99, "unexpected asin_or")
  asin:close()
  local acos = row_tools:acos_or("score", 99)
  check(acos:to_table()[1].acos_or == 99, "unexpected acos_or")
  acos:close()
  local cot = row_tools:cot_or("score", 99)
  check(math.abs(cot:to_table()[1].cot_or - 1 / math.tan(10)) < 1e-12,
    "unexpected cot_or")
  cot:close()
  local sec = row_tools:sec_or("score", 99)
  check(math.abs(sec:to_table()[1].sec_or - 1 / math.cos(10)) < 1e-12,
    "unexpected sec_or")
  sec:close()
  local atan2 = row_tools:atan2_or("score", "score", 99)
  check(math.abs(atan2:to_table()[1].atan2_or - math.pi / 4) < 1e-12,
    "unexpected atan2_or")
  atan2:close()
end
do
  local positive = row_tools:filter_positive("score")
  check(positive:shape() == 5, "unexpected filter_positive shape")
  positive:close()
  local negative = row_tools:filter_negative("score")
  check(negative:shape() == 0, "unexpected filter_negative shape")
  negative:close()
  local zero = row_tools:filter_zero("score")
  check(zero:shape() == 0, "unexpected filter_zero shape")
  zero:close()
  local even = row_tools:filter_even("score")
  check(even:shape() == 2, "unexpected filter_even shape")
  even:close()
  local odd = row_tools:filter_odd("score")
  check(odd:shape() == 3, "unexpected filter_odd shape")
  odd:close()
end
do
  check(row_tools:count_blank("name") == 0, "unexpected count_blank")
  check(row_tools:count_empty_string("name") == 0,
    "unexpected count_empty_string")
  check(row_tools:count_whitespace("name") == 0,
    "unexpected count_whitespace")
  check(row_tools:count_positive("score") == 5, "unexpected count_positive")
  check(row_tools:count_negative("score") == 0, "unexpected count_negative")
end
do
  check(row_tools:count_not_blank("name") == 5,
    "unexpected count_not_blank")
  check(row_tools:count_non_negative("score") == 5,
    "unexpected count_non_negative")
  check(row_tools:count_zero("score") == 0, "unexpected count_zero")
  check(row_tools:count_even("score") == 2, "unexpected count_even")
  check(row_tools:count_odd("score") == 3, "unexpected count_odd")
end
do
  check(row_tools:count_contains("name", "a") == 5,
    "unexpected count_contains")
  check(row_tools:count_starts_with("name", "a") == 1,
    "unexpected count_starts_with")
  check(row_tools:count_ends_with("name", "a") == 4,
    "unexpected count_ends_with")
  check(row_tools:count_regex("name", "^a") == 1,
    "unexpected count_regex")
  check(row_tools:count_alpha("name") == 5, "unexpected count_alpha")
end
do
  check(row_tools:has_contains("name", "a") == true,
    "unexpected has_contains")
  check(row_tools:has_contains("name", "zz") == false,
    "unexpected has_contains absent")
  check(row_tools:has_starts_with("name", "a") == true,
    "unexpected has_starts_with")
  check(row_tools:has_ends_with("name", "a") == true,
    "unexpected has_ends_with")
  check(row_tools:has_regex_match("name", "^c") == true,
    "unexpected has_regex_match")
  check(row_tools:has_like("name", "d%") == true,
    "unexpected has_like")
end
do
  local cases = {
    has_integer_string = false,
    has_decimal_string = false,
    has_hex_string = false,
    has_uuid = false,
    has_email = false,
  }
  for method, want in pairs(cases) do
    check(row_tools[method](row_tools, "name") == want,
      "unexpected " .. method)
  end
end
do
  local cases = {
    has_ipv4 = false,
    has_url = false,
    has_date_string = false,
    has_time_string = false,
    has_datetime_string = false,
  }
  for method, want in pairs(cases) do
    check(row_tools[method](row_tools, "name") == want,
      "unexpected " .. method)
  end
end
do
  local filters = {
    filter_integer_string = 0,
    filter_decimal_string = 0,
    filter_hex_string = 0,
    filter_uuid = 0,
    filter_email = 0,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local filters = {
    filter_ipv4 = 0,
    filter_url = 0,
    filter_date_string = 0,
    filter_time_string = 0,
    filter_datetime_string = 0,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local filters = {
    filter_not_integer_string = 5,
    filter_not_decimal_string = 5,
    filter_not_hex_string = 5,
    filter_not_uuid = 5,
    filter_not_email = 5,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local filters = {
    filter_not_ipv4 = 5,
    filter_not_url = 5,
    filter_not_date_string = 5,
    filter_not_time_string = 5,
    filter_not_datetime_string = 5,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local filters = {
    filter_not_printable_ascii = 0,
    filter_not_upper_snake_case = 5,
    filter_not_upper_kebab_case = 5,
    filter_not_title_case = 5,
    filter_not_sentence_case = 5,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local not_start = row_tools:filter_not_starts_with_any("name",
    { "a", "b" })
  check(not_start:shape() == 3, "unexpected filter_not_starts_with_any")
  not_start:close()
  local not_end = row_tools:filter_not_ends_with_any("name", { "a" })
  check(not_end:shape() == 1, "unexpected filter_not_ends_with_any")
  not_end:close()
  local not_like = row_tools:filter_not_like_any("name", { "a%", "b%" })
  check(not_like:shape() == 3, "unexpected filter_not_like_any")
  not_like:close()
  local all = row_tools:filter_contains_all("name", { "a", "i" })
  check(all:shape() == 2, "unexpected filter_contains_all")
  all:close()
  local not_all = row_tools:filter_not_contains_all("name", { "a", "i" })
  check(not_all:shape() == 3, "unexpected filter_not_contains_all")
  not_all:close()
end
do
  local equal = row_tools:filter_eq_ignore_case("name", "ANA")
  check(equal:shape() == 1, "unexpected filter_eq_ignore_case")
  equal:close()
  local different = row_tools:filter_ne_ignore_case("name", "ANA")
  check(different:shape() == 4, "unexpected filter_ne_ignore_case")
  different:close()
  local contains = row_tools:filter_contains_ignore_case("name", "A")
  check(contains:shape() == 5, "unexpected filter_contains_ignore_case")
  contains:close()
  local starts = row_tools:filter_starts_with_ignore_case("name", "A")
  check(starts:shape() == 1, "unexpected filter_starts_with_ignore_case")
  starts:close()
  local ends = row_tools:filter_ends_with_ignore_case("name", "A")
  check(ends:shape() == 4, "unexpected filter_ends_with_ignore_case")
  ends:close()
end
do
  check(row_tools:count_eq_ignore_case("name", "ANA") == 1,
    "unexpected count_eq_ignore_case")
  check(row_tools:count_ne_ignore_case("name", "ANA") == 4,
    "unexpected count_ne_ignore_case")
  check(row_tools:count_contains_ignore_case("name", "A") == 5,
    "unexpected count_contains_ignore_case")
  check(row_tools:count_starts_with_ignore_case("name", "A") == 1,
    "unexpected count_starts_with_ignore_case")
  check(row_tools:count_ends_with_ignore_case("name", "A") == 4,
    "unexpected count_ends_with_ignore_case")
end
do
  local cases = {
    has_eq_ignore_case = true,
    has_ne_ignore_case = true,
    has_contains_ignore_case = true,
    has_starts_with_ignore_case = true,
    has_ends_with_ignore_case = true,
  }
  for method, want in pairs(cases) do
    local value = method == "has_starts_with_ignore_case" and "A" or
      method == "has_ends_with_ignore_case" and "A" or
      method == "has_contains_ignore_case" and "A" or "ANA"
    check(row_tools[method](row_tools, "name", value) == want,
      "unexpected " .. method)
  end
end
do
  check(row_tools:count_not_contains_ignore_case("name", "A") == 0,
    "unexpected count_not_contains_ignore_case")
  check(row_tools:count_not_starts_with_ignore_case("name", "A") == 4,
    "unexpected count_not_starts_with_ignore_case")
  check(row_tools:count_not_ends_with_ignore_case("name", "A") == 1,
    "unexpected count_not_ends_with_ignore_case")
  check(row_tools:count_like_ignore_case("name", "A%") == 1,
    "unexpected count_like_ignore_case")
  check(row_tools:count_not_like_ignore_case("name", "A%") == 4,
    "unexpected count_not_like_ignore_case")
end
do
  check(row_tools:has_not_contains_ignore_case("name", "A") == false,
    "unexpected has_not_contains_ignore_case")
  check(row_tools:has_not_starts_with_ignore_case("name", "A") == true,
    "unexpected has_not_starts_with_ignore_case")
  check(row_tools:has_not_ends_with_ignore_case("name", "A") == true,
    "unexpected has_not_ends_with_ignore_case")
  check(row_tools:has_like_ignore_case("name", "A%") == true,
    "unexpected has_like_ignore_case")
  check(row_tools:has_not_like_ignore_case("name", "A%") == true,
    "unexpected has_not_like_ignore_case")
end
do
  local cases = {
    { method = "count_contains_any_ignore_case",
      values = { "A", "O" }, rows = 5 },
    { method = "count_not_contains_any_ignore_case",
      values = { "A" }, rows = 0 },
    { method = "count_starts_with_any_ignore_case",
      values = { "A", "B" }, rows = 2 },
    { method = "count_ends_with_any_ignore_case",
      values = { "A", "O" }, rows = 5 },
    { method = "count_like_any_ignore_case",
      values = { "C%", "D%" }, rows = 2 },
  }
  for _, case in ipairs(cases) do
    check(row_tools[case.method](row_tools, "name", case.values) ==
      case.rows, "unexpected " .. case.method)
  end
end
do
  check(row_tools:count_contains_all("name", { "a", "i" }) == 2,
    "unexpected count_contains_all")
  check(row_tools:count_not_contains_all("name", { "a", "i" }) == 3,
    "unexpected count_not_contains_all")
  check(row_tools:count_contains_all_ignore_case("name",
    { "A", "I" }) == 2, "unexpected count_contains_all_ignore_case")
  check(row_tools:count_not_contains_all_ignore_case("name",
    { "A", "I" }) == 3, "unexpected count_not_contains_all_ignore_case")
  check(row_tools:has_contains_all("name", { "a", "i" }) == true,
    "unexpected has_contains_all")
end
do
  check(row_tools:has_contains_any("name", { "an", "io" }) == true,
    "unexpected has_contains_any")
  check(row_tools:has_not_contains_any("name", { "zz" }) == true,
    "unexpected has_not_contains_any")
  check(row_tools:has_starts_with_any("name", { "a", "e" }) == true,
    "unexpected has_starts_with_any")
  check(row_tools:has_ends_with_any("name", { "a", "o" }) == true,
    "unexpected has_ends_with_any")
  check(row_tools:has_like_any("name", { "a%", "c%" }) == true,
    "unexpected has_like_any")
end
do
  local cases = {
    { method = "has_contains_any_ignore_case",
      values = { "A", "O" }, want = true },
    { method = "has_not_contains_any_ignore_case",
      values = { "A" }, want = false },
    { method = "has_starts_with_any_ignore_case",
      values = { "A", "B" }, want = true },
    { method = "has_ends_with_any_ignore_case",
      values = { "A", "O" }, want = true },
    { method = "has_like_any_ignore_case",
      values = { "C%", "D%" }, want = true },
  }
  for _, case in ipairs(cases) do
    check(row_tools[case.method](row_tools, "name", case.values) ==
      case.want, "unexpected " .. case.method)
  end
end
do
  local equal = row_tools:filter_eq_column_ignore_case("name", "team")
  check(equal:shape() == 0, "unexpected filter_eq_column_ignore_case")
  equal:close()
  local different = row_tools:filter_ne_column_ignore_case("name", "team")
  check(different:shape() == 5,
    "unexpected filter_ne_column_ignore_case")
  different:close()
end
do
  local cases = {
    { method = "equal_columns_ignore_case", rows = 0 },
    { method = "not_equal_columns_ignore_case", rows = 5 },
    { method = "less_columns_ignore_case", rows = 3 },
    { method = "less_equal_columns_ignore_case", rows = 3 },
    { method = "greater_columns_ignore_case", rows = 2 },
  }
  for _, case in ipairs(cases) do
    local marked = row_tools[case.method](row_tools, "name", "team")
    local count = 0
    for _, row in ipairs(marked:to_table()) do
      if row[case.method] then count = count + 1 end
    end
    check(count == case.rows, "unexpected " .. case.method)
    marked:close()
  end
end
do
  local cases = {
    { method = "is_equal_ignore_case", rows = 1 },
    { method = "is_not_equal_ignore_case", rows = 4 },
    { method = "is_less_ignore_case", rows = 0 },
    { method = "is_less_equal_ignore_case", rows = 1 },
    { method = "is_greater_ignore_case", rows = 4 },
  }
  for _, case in ipairs(cases) do
    local marked = row_tools[case.method](row_tools, "name", "ANA")
    local count = 0
    for _, row in ipairs(marked:to_table()) do
      if row[case.method] then count = count + 1 end
    end
    check(count == case.rows, "unexpected " .. case.method)
    marked:close()
  end
end
do
  local included = row_tools:filter_in_ignore_case("name", { "ANA", "BIA" })
  check(included:shape() == 2, "unexpected filter_in_ignore_case")
  included:close()
  local excluded = row_tools:filter_not_in_ignore_case("name",
    { "ANA", "BIA" })
  check(excluded:shape() == 3, "unexpected filter_not_in_ignore_case")
  excluded:close()
  local in_marker = row_tools:is_in_ignore_case("name", { "ANA", "BIA" })
  check(in_marker:to_table()[1].is_in_ignore_case == true,
    "unexpected is_in_ignore_case")
  in_marker:close()
  local not_in_marker = row_tools:is_not_in_ignore_case("name",
    { "ANA", "BIA" })
  check(not_in_marker:to_table()[1].is_not_in_ignore_case == false,
    "unexpected is_not_in_ignore_case")
  not_in_marker:close()
  check(row_tools:count_in_ignore_case("name", { "ANA", "BIA" }) == 2,
    "unexpected count_in_ignore_case")
end
do
  local contains = row_tools:filter_contains_any_ignore_case("name",
    { "A", "O" })
  check(contains:shape() == 5, "unexpected filter_contains_any_ignore_case")
  contains:close()
  local none = row_tools:filter_not_contains_any_ignore_case("name",
    { "A" })
  check(none:shape() == 0,
    "unexpected filter_not_contains_any_ignore_case")
  none:close()
  local starts = row_tools:filter_starts_with_any_ignore_case("name",
    { "A", "B" })
  check(starts:shape() == 2,
    "unexpected filter_starts_with_any_ignore_case")
  starts:close()
  local ends = row_tools:filter_ends_with_any_ignore_case("name",
    { "A", "O" })
  check(ends:shape() == 5, "unexpected filter_ends_with_any_ignore_case")
  ends:close()
  local like = row_tools:filter_like_any_ignore_case("name",
    { "C%", "D%" })
  check(like:shape() == 2, "unexpected filter_like_any_ignore_case")
  like:close()
end
do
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
    local filtered = row_tools[case.method](row_tools, "name",
      case.values)
    check(filtered:shape() == case.rows, "unexpected " .. case.method)
    filtered:close()
  end
end
do
  check(row_tools:count_not_contains("name", "zz") == 5,
    "unexpected count_not_contains")
  check(row_tools:count_not_starts_with("name", "a") == 4,
    "unexpected count_not_starts_with")
  check(row_tools:count_not_ends_with("name", "a") == 1,
    "unexpected count_not_ends_with")
  check(row_tools:count_not_regex("name", "^a") == 4,
    "unexpected count_not_regex")
  check(row_tools:count_not_like("name", "a%") == 4,
    "unexpected count_not_like")
end
do
  check(row_tools:count_not_alpha("name") == 0,
    "unexpected count_not_alpha")
  check(row_tools:count_not_uppercase("name") == 5,
    "unexpected count_not_uppercase")
  check(row_tools:count_not_lowercase("name") == 0,
    "unexpected count_not_lowercase")
  check(row_tools:count_not_has_uppercase("name") == 5,
    "unexpected count_not_has_uppercase")
  check(row_tools:count_not_has_digit("name") == 5,
    "unexpected count_not_has_digit")
end
do
  local cases = {
    is_not_alpha = false,
    is_not_digit = true,
    is_not_alnum = false,
    is_not_uppercase = true,
    is_not_lowercase = false,
  }
  for method, want in pairs(cases) do
    local marked = row_tools[method](row_tools, "name")
    check(marked:to_table()[1][method] == want, "unexpected " .. method)
    marked:close()
  end
end
do
  local cases = {
    is_not_integer_string = true,
    is_not_decimal_string = true,
    is_not_hex_string = true,
    is_not_uuid = true,
    is_not_email = true,
  }
  for method, want in pairs(cases) do
    local marked = row_tools[method](row_tools, "name")
    check(marked:to_table()[1][method] == want, "unexpected " .. method)
    marked:close()
  end
end
do
  local cases = {
    is_not_ipv4 = true,
    is_not_url = true,
    is_not_date_string = true,
    is_not_time_string = true,
    is_not_datetime_string = true,
  }
  for method, want in pairs(cases) do
    local marked = row_tools[method](row_tools, "name")
    check(marked:to_table()[1][method] == want, "unexpected " .. method)
    marked:close()
  end
end
do
  local cases = {
    is_not_printable_ascii = false,
    is_not_upper_snake_case = true,
    is_not_upper_kebab_case = true,
    is_not_title_case = true,
    is_not_sentence_case = true,
  }
  for method, want in pairs(cases) do
    local marked = row_tools[method](row_tools, "name")
    check(marked:to_table()[1][method] == want, "unexpected " .. method)
    marked:close()
  end
end
do
  check(row_tools:count_uppercase("name") == 0,
    "unexpected count_uppercase")
  check(row_tools:count_lowercase("name") == 5,
    "unexpected count_lowercase")
  check(row_tools:count_has_uppercase("name") == 0,
    "unexpected count_has_uppercase")
  check(row_tools:count_has_lowercase("name") == 5,
    "unexpected count_has_lowercase")
  check(row_tools:count_has_digit("name") == 0,
    "unexpected count_has_digit")
end
do
  local text = row_tools:to_str("score")
  check(text:count_integer_string("to_str") == 5,
    "unexpected count_integer_string")
  check(text:count_decimal_string("to_str") == 5,
    "unexpected count_decimal_string")
  check(text:count_hex_string("to_str") == 5,
    "unexpected count_hex_string")
  check(text:count_uuid("to_str") == 0, "unexpected count_uuid")
  check(text:count_email("to_str") == 0, "unexpected count_email")
  check(text:count_ipv4("to_str") == 0, "unexpected count_ipv4")
  check(text:count_url("to_str") == 0, "unexpected count_url")
  check(text:count_date_string("to_str") == 0,
    "unexpected count_date_string")
  check(text:count_time_string("to_str") == 0,
    "unexpected count_time_string")
  check(text:count_datetime_string("to_str") == 0,
    "unexpected count_datetime_string")
  text:close()
end
do
  check(row_tools:has_blank("name") == false, "unexpected has_blank")
  check(row_tools:has_empty_string("name") == false,
    "unexpected has_empty_string")
  check(row_tools:has_whitespace("name") == false,
    "unexpected has_whitespace")
  check(row_tools:has_duplicates() == false, "unexpected has_duplicates")
  check(row_tools:has_constant_columns() == false,
    "unexpected has_constant_columns")
end
do
  check(row_tools:has_positive("score") == true, "unexpected has_positive")
  check(row_tools:has_negative("score") == false,
    "unexpected has_negative")
  check(row_tools:has_zero("score") == false, "unexpected has_zero")
  check(row_tools:has_even("score") == true, "unexpected has_even")
  check(row_tools:has_odd("score") == true, "unexpected has_odd")
end
do
  local text = row_tools:to_str("score")
  check(text:has_integer_string("to_str") == true,
    "unexpected has_integer_string")
  check(text:has_decimal_string("to_str") == true,
    "unexpected has_decimal_string")
  check(text:has_hex_string("to_str") == true,
    "unexpected has_hex_string")
  check(text:has_uuid("to_str") == false, "unexpected has_uuid")
  check(text:has_email("to_str") == false, "unexpected has_email")
  check(text:has_ipv4("to_str") == false, "unexpected has_ipv4")
  check(text:has_url("to_str") == false, "unexpected has_url")
  check(text:has_date_string("to_str") == false,
    "unexpected has_date_string")
  check(text:has_time_string("to_str") == false,
    "unexpected has_time_string")
  check(text:has_datetime_string("to_str") == false,
    "unexpected has_datetime_string")
  text:close()
end
do
  local spaces = row_tools:remove_spaces("name")
  check(spaces:to_table()[1].remove_spaces == "ana", "unexpected remove_spaces")
  spaces:close()
  local tabs = row_tools:remove_tabs("name")
  check(tabs:to_table()[1].remove_tabs == "ana", "unexpected remove_tabs")
  tabs:close()
  local lines = row_tools:remove_newlines("name")
  check(lines:to_table()[1].remove_newlines == "ana",
    "unexpected remove_newlines")
  lines:close()
  local returns = row_tools:remove_carriage_returns("name")
  check(returns:to_table()[1].remove_carriage_returns == "ana",
    "unexpected remove_carriage_returns")
  returns:close()
  local all = row_tools:remove_whitespace("name")
  check(all:to_table()[1].remove_whitespace == "ana",
    "unexpected remove_whitespace")
  all:close()
end
do
  for _, method in ipairs({ "remove_hyphens", "remove_underscores",
      "remove_dots", "remove_slashes", "remove_backslashes" }) do
    local cleared = row_tools[method](row_tools, "name")
    check(cleared:to_table()[1][method] == "ana",
      "unexpected " .. method)
    cleared:close()
  end
end
do
  for _, method in ipairs({ "remove_commas", "remove_colons",
      "remove_semicolons", "remove_quotes", "remove_parentheses" }) do
    local cleared = row_tools[method](row_tools, "name")
    check(cleared:to_table()[1][method] == "ana",
      "unexpected " .. method)
    cleared:close()
  end
end
do
  for _, method in ipairs({ "remove_pipes", "remove_asterisks",
      "remove_plus_signs", "remove_exclamation_marks",
      "remove_question_marks" }) do
    local cleared = row_tools[method](row_tools, "name")
    check(cleared:to_table()[1][method] == "ana",
      "unexpected " .. method)
    cleared:close()
  end
end
do
  for _, method in ipairs({ "remove_square_brackets",
      "remove_curly_braces", "remove_equals_signs", "remove_at_signs",
      "remove_hash_signs" }) do
    local cleared = row_tools[method](row_tools, "name")
    check(cleared:to_table()[1][method] == "ana",
      "unexpected " .. method)
    cleared:close()
  end
end
do
  for _, method in ipairs({ "remove_percent_signs",
      "remove_dollar_signs", "remove_caret_signs", "remove_tildes",
      "remove_ampersands" }) do
    local cleared = row_tools[method](row_tools, "name")
    check(cleared:to_table()[1][method] == "ana",
      "unexpected " .. method)
    cleared:close()
  end
end
do
  for _, method in ipairs({ "remove_digits", "remove_binary_digits",
      "remove_apostrophes", "remove_backticks",
      "remove_angle_brackets" }) do
    local cleared = row_tools[method](row_tools, "name")
    check(cleared:to_table()[1][method] == "ana",
      "unexpected " .. method)
    cleared:close()
  end
end
do
  local cases = {
    { method = "remove_lowercase_letters", expected = "" },
    { method = "remove_uppercase_letters", expected = "ana" },
    { method = "remove_vowels", expected = "n" },
    { method = "remove_even_digits", expected = "ana" },
    { method = "remove_odd_digits", expected = "ana" },
  }
  for _, case in ipairs(cases) do
    local cleared = row_tools[case.method](row_tools, "name")
    check(cleared:to_table()[1][case.method] == case.expected,
      "unexpected " .. case.method)
    cleared:close()
  end
end
do
  local cases = {
    { method = "remove_lowercase_vowels", expected = "n" },
    { method = "remove_uppercase_vowels", expected = "ana" },
    { method = "remove_hex_letters", expected = "n" },
    { method = "remove_lowercase_hex_letters", expected = "n" },
    { method = "remove_uppercase_hex_letters", expected = "ana" },
  }
  for _, case in ipairs(cases) do
    local cleared = row_tools[case.method](row_tools, "name")
    check(cleared:to_table()[1][case.method] == case.expected,
      "unexpected " .. case.method)
    cleared:close()
  end
end
do
  local cases = {
    { method = "remove_octal_digits", expected = "ana" },
    { method = "remove_nonzero_digits", expected = "ana" },
    { method = "remove_nonbinary_digits", expected = "ana" },
    { method = "remove_lowercase_consonants", expected = "aa" },
    { method = "remove_uppercase_consonants", expected = "ana" },
  }
  for _, case in ipairs(cases) do
    local cleared = row_tools[case.method](row_tools, "name")
    check(cleared:to_table()[1][case.method] == case.expected,
      "unexpected " .. case.method)
    cleared:close()
  end
end
do
  local cases = {
    { method = "remove_hex_digits", expected = "n" },
    { method = "remove_lowercase_hex_digits", expected = "n" },
    { method = "remove_uppercase_hex_digits", expected = "ana" },
    { method = "remove_brackets", expected = "ana" },
    { method = "remove_punctuation", expected = "ana" },
  }
  for _, case in ipairs(cases) do
    local cleared = row_tools[case.method](row_tools, "name")
    check(cleared:to_table()[1][case.method] == case.expected,
      "unexpected " .. case.method)
    cleared:close()
  end
end
do
  local cases = {
    contains_space = false,
    contains_tab = false,
    contains_newline = false,
    contains_carriage_return = false,
    contains_punctuation = false,
  }
  for method, want in pairs(cases) do
    check(row_tools[method](row_tools, "name") == want,
      "unexpected " .. method)
  end
end
do
  local cases = {
    contains_digit = false,
    contains_letter = true,
    contains_uppercase = false,
    contains_lowercase = true,
    contains_alphanumeric = true,
  }
  for method, want in pairs(cases) do
    check(row_tools[method](row_tools, "name") == want,
      "unexpected " .. method)
  end
end
do
  local cases = {
    count_has_letter = 5,
    count_has_alphanumeric = 5,
    count_has_space = 0,
    count_has_tab = 0,
    count_has_punctuation = 0,
  }
  for method, want in pairs(cases) do
    check(row_tools[method](row_tools, "name") == want,
      "unexpected " .. method)
  end
end
do
  local cases = {
    count_has_newline = 0,
    count_has_carriage_return = 0,
    count_has_whitespace = 0,
    count_has_control = 0,
    count_printable_ascii = 5,
  }
  for method, want in pairs(cases) do
    check(row_tools[method](row_tools, "name") == want,
      "unexpected " .. method)
  end
end
do
  local cases = {
    has_letter = true,
    has_alphanumeric = true,
    has_punctuation = false,
    has_control = false,
    has_printable_ascii = true,
  }
  for method, want in pairs(cases) do
    check(row_tools[method](row_tools, "name") == want,
      "unexpected " .. method)
  end
end
do
  local filters = {
    filter_has_space = 0,
    filter_has_tab = 0,
    filter_has_newline = 0,
    filter_has_control = 0,
    filter_has_punctuation = 0,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local filters = {
    filter_not_has_space = 5,
    filter_not_has_tab = 5,
    filter_not_has_newline = 5,
    filter_not_has_control = 5,
    filter_not_has_punctuation = 5,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local filters = {
    filter_contains_digit = 0,
    filter_contains_letter = 5,
    filter_contains_uppercase = 0,
    filter_contains_lowercase = 5,
    filter_contains_alphanumeric = 5,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local filters = {
    filter_not_contains_digit = 5,
    filter_not_contains_letter = 0,
    filter_not_contains_uppercase = 5,
    filter_not_contains_lowercase = 0,
    filter_not_contains_alphanumeric = 0,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  check(row_tools:sum_positive("score") == 43, "unexpected sum_positive")
  check(row_tools:sum_negative("score") == 0, "unexpected sum_negative")
  check(row_tools:sum_abs("score") == 43, "unexpected sum_abs")
  check(row_tools:sum_even("score") == 22, "unexpected sum_even")
  check(row_tools:sum_odd("score") == 21, "unexpected sum_odd")
end
do
  check(row_tools:sum_above("score", 2) == 43,
    "unexpected sum_above")
  check(row_tools:sum_below("score", 2) == polars.null,
    "unexpected sum_below")
  check(row_tools:sum_between("score", 7, 10) == 26,
    "unexpected sum_between")
  check(row_tools:mean_above("score", 2) == 8.6,
    "unexpected mean_above")
  check(math.abs(row_tools:mean_between("score", 7, 10) - 26 / 3) < 1e-12,
    "unexpected mean_between")
end
do
  check(row_tools:count_above("score", 2) == 5,
    "unexpected count_above")
  check(row_tools:count_below("score", 2) == 0,
    "unexpected count_below")
  check(row_tools:count_between("score", 7, 10) == 3,
    "unexpected count_between")
  check(row_tools:min_above("score", 2) == 5,
    "unexpected min_above")
  check(row_tools:max_between("score", 7, 10) == 10,
    "unexpected max_between")
end
do
  check(math.abs(row_tools:std_above("score", 2) - math.sqrt(7.3)) < 1e-9,
    "unexpected std_above")
  check(math.abs(row_tools:std_between("score", 7, 10) -
    math.sqrt(7 / 3)) < 1e-9, "unexpected std_between")
  check(math.abs(row_tools:var_above("score", 2) - 7.3) < 1e-9,
    "unexpected var_above")
  check(math.abs(row_tools:var_between("score", 7, 10) - 7 / 3) < 1e-9,
    "unexpected var_between")
  check(row_tools:median_between("score", 7, 10) == 9,
    "unexpected median_between")
end
do
  check(row_tools:mean_positive("score") == 8.6,
    "unexpected mean_positive")
  check(row_tools:mean_negative("score") == polars.null,
    "unexpected mean_negative")
  check(row_tools:mean_abs("score") == 8.6, "unexpected mean_abs")
  check(row_tools:mean_even("score") == 11, "unexpected mean_even")
  check(row_tools:mean_odd("score") == 7, "unexpected mean_odd")
end
do
  check(row_tools:min_positive("score") == 5, "unexpected min_positive")
  check(row_tools:max_positive("score") == 12, "unexpected max_positive")
  check(row_tools:min_negative("score") == polars.null,
    "unexpected min_negative")
  check(row_tools:max_negative("score") == polars.null,
    "unexpected max_negative")
  check(row_tools:min_abs("score") == 5, "unexpected min_abs")
end
do
  local std_positive = row_tools:std_positive("score")
  local var_positive = row_tools:var_positive("score")
  check(math.abs(std_positive * std_positive - var_positive) < 1e-9,
    "unexpected std_positive")
  check(row_tools:std_negative("score") == polars.null,
    "unexpected std_negative")
  check(row_tools:var_negative("score") == polars.null,
    "unexpected var_negative")
  check(row_tools:std_abs("score") > 0, "unexpected std_abs")
end
do
  check(row_tools:median_positive("score") == 9,
    "unexpected median_positive")
  check(row_tools:median_negative("score") == polars.null,
    "unexpected median_negative")
  check(row_tools:median_abs("score") == 9, "unexpected median_abs")
  check(row_tools:median_even("score") == 11, "unexpected median_even")
  check(row_tools:median_odd("score") == 7, "unexpected median_odd")
end
do
  local function sums_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "score")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local positive = sums_for("group_sum_positive", "sum_positive")
  check(positive.red == 26 and positive.blue == 17,
    "unexpected group_sum_positive")
  local negative = sums_for("group_sum_negative", "sum_negative")
  check(negative.red == 0 and negative.blue == 0,
    "unexpected group_sum_negative")
  local absolute = sums_for("group_sum_abs", "sum_abs")
  check(absolute.red == 26 and absolute.blue == 17,
    "unexpected group_sum_abs")
  local even = sums_for("group_sum_even", "sum_even")
  check(even.red == 10 and even.blue == 12, "unexpected group_sum_even")
  local odd = sums_for("group_sum_odd", "sum_odd")
  check(odd.red == 16 and odd.blue == 5, "unexpected group_sum_odd")
end
do
  local function means_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "score")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local positive = means_for("group_mean_positive", "mean_positive")
  check(math.abs(positive.red - 26 / 3) < 1e-12 and
    positive.blue == 8.5, "unexpected group_mean_positive")
  local negative = means_for("group_mean_negative", "mean_negative")
  check(negative.red == polars.null and negative.blue == polars.null,
    "unexpected group_mean_negative")
  local absolute = means_for("group_mean_abs", "mean_abs")
  check(math.abs(absolute.red - 26 / 3) < 1e-12 and
    absolute.blue == 8.5, "unexpected group_mean_abs")
  local even = means_for("group_mean_even", "mean_even")
  check(even.red == 10 and even.blue == 12,
    "unexpected group_mean_even")
  local odd = means_for("group_mean_odd", "mean_odd")
  check(odd.red == 8 and odd.blue == 5, "unexpected group_mean_odd")
end
do
  local function extrema_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "score")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local min_positive = extrema_for("group_min_positive", "min_positive")
  check(min_positive.red == 7 and min_positive.blue == 5,
    "unexpected group_min_positive")
  local max_positive = extrema_for("group_max_positive", "max_positive")
  check(max_positive.red == 10 and max_positive.blue == 12,
    "unexpected group_max_positive")
  local min_negative = extrema_for("group_min_negative", "min_negative")
  check(min_negative.red == polars.null and
    min_negative.blue == polars.null,
    "unexpected group_min_negative")
  local max_negative = extrema_for("group_max_negative", "max_negative")
  check(max_negative.red == polars.null and
    max_negative.blue == polars.null,
    "unexpected group_max_negative")
  local min_abs = extrema_for("group_min_abs", "min_abs")
  check(min_abs.red == 7 and min_abs.blue == 5,
    "unexpected group_min_abs")
end
do
  local function medians_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "score")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local positive = medians_for("group_median_positive", "median_positive")
  check(positive.red == 9 and positive.blue == 8.5,
    "unexpected group_median_positive")
  local negative = medians_for("group_median_negative", "median_negative")
  check(negative.red == polars.null and negative.blue == polars.null,
    "unexpected group_median_negative")
  local absolute = medians_for("group_median_abs", "median_abs")
  check(absolute.red == 9 and absolute.blue == 8.5,
    "unexpected group_median_abs")
  local even = medians_for("group_median_even", "median_even")
  check(even.red == 10 and even.blue == 12,
    "unexpected group_median_even")
  local odd = medians_for("group_median_odd", "median_odd")
  check(odd.red == 8 and odd.blue == 5, "unexpected group_median_odd")
end
do
  local function deviations_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "score")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local positive = deviations_for("group_std_positive", "std_positive")
  local positive_variance = deviations_for("group_var_positive",
    "var_positive")
  for team, deviation in pairs(positive) do
    check(math.abs(deviation * deviation - positive_variance[team]) < 1e-9,
      "unexpected group_std_positive for " .. team)
  end
  local negative = deviations_for("group_std_negative", "std_negative")
  check(negative.red == polars.null and negative.blue == polars.null,
    "unexpected group_std_negative")
  local negative_variance = deviations_for("group_var_negative",
    "var_negative")
  check(negative_variance.red == polars.null and
    negative_variance.blue == polars.null,
    "unexpected group_var_negative")
  local absolute = deviations_for("group_std_abs", "std_abs")
  check(absolute.red > 0 and absolute.blue > 0,
    "unexpected group_std_abs")
end
do
  local function counts_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "score")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local positive = counts_for("group_count_positive", "count_positive")
  check(positive.red == 3 and positive.blue == 2,
    "unexpected group_count_positive")
  local negative = counts_for("group_count_negative", "count_negative")
  check(negative.red == 0 and negative.blue == 0,
    "unexpected group_count_negative")
  local zero = counts_for("group_count_zero", "count_zero")
  check(zero.red == 0 and zero.blue == 0, "unexpected group_count_zero")
  local even = counts_for("group_count_even", "count_even")
  check(even.red == 1 and even.blue == 1, "unexpected group_count_even")
  local odd = counts_for("group_count_odd", "count_odd")
  check(odd.red == 2 and odd.blue == 1, "unexpected group_count_odd")
end
do
  local function text_counts_for(method, output, argument)
    local grouped
    if argument == nil then
      grouped = row_tools[method](row_tools, "team", "name")
    else
      grouped = row_tools[method](row_tools, "team", "name", argument)
    end
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local not_blank = text_counts_for("group_count_not_blank",
    "count_not_blank")
  check(not_blank.red == 3 and not_blank.blue == 2,
    "unexpected group_count_not_blank")
  local contains = text_counts_for("group_count_contains",
    "count_contains", "a")
  check(contains.red == 3 and contains.blue == 2,
    "unexpected group_count_contains")
  local starts = text_counts_for("group_count_starts_with",
    "count_starts_with", "a")
  check(starts.red == 1 and starts.blue == 0,
    "unexpected group_count_starts_with")
  local ends = text_counts_for("group_count_ends_with", "count_ends_with",
    "a")
  check(ends.red == 3 and ends.blue == 1,
    "unexpected group_count_ends_with")
  local regex = text_counts_for("group_count_regex", "count_regex", "^a")
  check(regex.red == 1 and regex.blue == 0,
    "unexpected group_count_regex")
end
do
  local outputs = {
    group_count_integer_string = "count_integer_string",
    group_count_decimal_string = "count_decimal_string",
    group_count_hex_string = "count_hex_string",
    group_count_uuid = "count_uuid",
    group_count_email = "count_email",
    group_count_ipv4 = "count_ipv4",
    group_count_url = "count_url",
    group_count_date_string = "count_date_string",
    group_count_time_string = "count_time_string",
    group_count_datetime_string = "count_datetime_string",
  }
  for method, output in pairs(outputs) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == 0, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local function case_counts_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "name")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local uppercase = case_counts_for("group_count_uppercase",
    "count_uppercase")
  check(uppercase.red == 0 and uppercase.blue == 0,
    "unexpected group_count_uppercase")
  local lowercase = case_counts_for("group_count_lowercase",
    "count_lowercase")
  check(lowercase.red == 3 and lowercase.blue == 2,
    "unexpected group_count_lowercase")
  local has_uppercase = case_counts_for("group_count_has_uppercase",
    "count_has_uppercase")
  check(has_uppercase.red == 0 and has_uppercase.blue == 0,
    "unexpected group_count_has_uppercase")
  local has_lowercase = case_counts_for("group_count_has_lowercase",
    "count_has_lowercase")
  check(has_lowercase.red == 3 and has_lowercase.blue == 2,
    "unexpected group_count_has_lowercase")
  local has_digit = case_counts_for("group_count_has_digit",
    "count_has_digit")
  check(has_digit.red == 0 and has_digit.blue == 0,
    "unexpected group_count_has_digit")
end
do
  local function presence_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "score")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local positive = presence_for("group_has_positive", "has_positive")
  check(positive.red == true and positive.blue == true,
    "unexpected group_has_positive")
  local negative = presence_for("group_has_negative", "has_negative")
  check(negative.red == false and negative.blue == false,
    "unexpected group_has_negative")
  local zero = presence_for("group_has_zero", "has_zero")
  check(zero.red == false and zero.blue == false,
    "unexpected group_has_zero")
  local even = presence_for("group_has_even", "has_even")
  check(even.red == true and even.blue == true,
    "unexpected group_has_even")
  local odd = presence_for("group_has_odd", "has_odd")
  check(odd.red == true and odd.blue == true,
    "unexpected group_has_odd")
end
do
  local function text_presence_for(method, output, argument)
    local grouped
    if argument == nil then
      grouped = row_tools[method](row_tools, "team", "name")
    else
      grouped = row_tools[method](row_tools, "team", "name", argument)
    end
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local blank = text_presence_for("group_has_blank", "has_blank")
  check(blank.red == false and blank.blue == false,
    "unexpected group_has_blank")
  local not_blank = text_presence_for("group_has_not_blank",
    "has_not_blank")
  check(not_blank.red == true and not_blank.blue == true,
    "unexpected group_has_not_blank")
  local contains = text_presence_for("group_has_contains", "has_contains",
    "a")
  check(contains.red == true and contains.blue == true,
    "unexpected group_has_contains")
  local starts = text_presence_for("group_has_starts_with",
    "has_starts_with", "a")
  check(starts.red == true and starts.blue == false,
    "unexpected group_has_starts_with")
  local ends = text_presence_for("group_has_ends_with", "has_ends_with", "o")
  check(ends.red == false and ends.blue == true,
    "unexpected group_has_ends_with")
end
do
  local function shape_presence_for(method, output, argument)
    local grouped
    if argument == nil then
      grouped = row_tools[method](row_tools, "team", "name")
    else
      grouped = row_tools[method](row_tools, "team", "name", argument)
    end
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local regex = shape_presence_for("group_has_regex", "has_regex", "^a")
  check(regex.red == true and regex.blue == false,
    "unexpected group_has_regex")
  local outputs = {
    group_has_integer_string = "has_integer_string",
    group_has_decimal_string = "has_decimal_string",
    group_has_hex_string = "has_hex_string",
    group_has_uuid = "has_uuid",
    group_has_email = "has_email",
    group_has_ipv4 = "has_ipv4",
    group_has_url = "has_url",
    group_has_date_string = "has_date_string",
    group_has_time_string = "has_time_string",
    group_has_datetime_string = "has_datetime_string",
  }
  for method, output in pairs(outputs) do
    local values = shape_presence_for(method, output)
    check(values.red == false and values.blue == false,
      "unexpected " .. method)
  end
end
do
  local function class_presence_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "name")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local uppercase = class_presence_for("group_has_uppercase",
    "has_uppercase")
  check(uppercase.red == false and uppercase.blue == false,
    "unexpected group_has_uppercase")
  local lowercase = class_presence_for("group_has_lowercase",
    "has_lowercase")
  check(lowercase.red == true and lowercase.blue == true,
    "unexpected group_has_lowercase")
  local digit = class_presence_for("group_has_digit", "has_digit")
  check(digit.red == false and digit.blue == false,
    "unexpected group_has_digit")
  local alpha = class_presence_for("group_has_alpha", "has_alpha")
  check(alpha.red == true and alpha.blue == true,
    "unexpected group_has_alpha")
end
do
  local function empty_counts_for(method, output)
    local grouped = row_tools[method](row_tools, "team", "name")
    local values = {}
    for _, row in ipairs(grouped:to_table()) do
      values[row.team] = row[output]
    end
    grouped:close()
    return values
  end
  local empty = empty_counts_for("group_count_empty_string",
    "count_empty_string")
  check(empty.red == 0 and empty.blue == 0,
    "unexpected group_count_empty_string")
  local whitespace = empty_counts_for("group_count_whitespace",
    "count_whitespace")
  check(whitespace.red == 0 and whitespace.blue == 0,
    "unexpected group_count_whitespace")
  local alpha = empty_counts_for("group_count_alpha", "count_alpha")
  check(alpha.red == 3 and alpha.blue == 2, "unexpected group_count_alpha")
  local has_empty = empty_counts_for("group_has_empty_string",
    "has_empty_string")
  check(has_empty.red == false and has_empty.blue == false,
    "unexpected group_has_empty_string")
  local has_whitespace = empty_counts_for("group_has_whitespace",
    "has_whitespace")
  check(has_whitespace.red == false and has_whitespace.blue == false,
    "unexpected group_has_whitespace")
end
do
  for _, method in ipairs({ "is_alnum", "is_printable_ascii",
      "is_snake_case", "is_kebab_case", "is_camel_case" }) do
    local marked = row_tools[method](row_tools, "name")
    check(marked:to_table()[1][method] == true,
      "unexpected " .. method)
    marked:close()
  end
end
do
  for _, method in ipairs({ "is_pascal_case", "is_upper_snake_case",
      "is_upper_kebab_case", "is_title_case", "is_sentence_case" }) do
    local marked = row_tools[method](row_tools, "name")
    check(marked:to_table()[1][method] == false,
      "unexpected " .. method)
    marked:close()
  end
end
do
  local filters = {
    filter_alnum = 5,
    filter_snake_case = 5,
    filter_kebab_case = 5,
    filter_camel_case = 5,
    filter_pascal_case = 0,
    filter_printable_ascii = 5,
    filter_upper_snake_case = 0,
    filter_upper_kebab_case = 0,
    filter_title_case = 0,
    filter_sentence_case = 0,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local outputs = {
    group_count_alnum = "count_alnum",
    group_count_snake_case = "count_snake_case",
    group_count_kebab_case = "count_kebab_case",
    group_count_camel_case = "count_camel_case",
  }
  for method, output in pairs(outputs) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local expected = row.team == "red" and 3 or 2
      check(row[output] == expected, "unexpected " .. method)
    end
    grouped:close()
  end
  local pascal = row_tools:group_count_pascal_case("team", "name")
  for _, row in ipairs(pascal:to_table()) do
    check(row.count_pascal_case == 0, "unexpected group_count_pascal_case")
  end
  pascal:close()
end
do
  local counts = {
    group_count_printable_ascii = "count_printable_ascii",
    group_count_upper_snake_case = "count_upper_snake_case",
    group_count_upper_kebab_case = "count_upper_kebab_case",
    group_count_title_case = "count_title_case",
    group_count_sentence_case = "count_sentence_case",
  }
  for method, output in pairs(counts) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local expected = method == "group_count_printable_ascii" and
        (row.team == "red" and 3 or 2) or 0
      check(row[output] == expected, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local expected = {
    group_has_alnum = true,
    group_has_snake_case = true,
    group_has_kebab_case = true,
    group_has_camel_case = true,
    group_has_pascal_case = false,
    group_has_printable_ascii = true,
    group_has_upper_snake_case = false,
    group_has_upper_kebab_case = false,
    group_has_title_case = false,
    group_has_sentence_case = false,
  }
  for method, want in pairs(expected) do
    local grouped = row_tools[method](row_tools, "team", "name")
    local output = method:gsub("^group_", "")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local expected = {
    group_has_letter = true,
    group_has_alphanumeric = true,
    group_has_punctuation = false,
    group_has_control = false,
    group_has_space = false,
  }
  for method, want in pairs(expected) do
    local grouped = row_tools[method](row_tools, "team", "name")
    local output = method:gsub("^group_", "")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local expected = {
    group_count_has_letter = "count_has_letter",
    group_count_has_alphanumeric = "count_has_alphanumeric",
  }
  for method, output in pairs(expected) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      local want = row.team == "red" and 3 or 2
      check(row[output] == want, "unexpected " .. method)
    end
    grouped:close()
  end
  local zero = {
    group_count_has_punctuation = "count_has_punctuation",
    group_count_has_control = "count_has_control",
    group_count_has_space = "count_has_space",
  }
  for method, output in pairs(zero) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == 0, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local markers = {
    group_has_tab = "has_tab",
    group_has_newline = "has_newline",
    group_has_carriage_return = "has_carriage_return",
  }
  for method, output in pairs(markers) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == false, "unexpected " .. method)
    end
    grouped:close()
  end
  local counts = {
    group_count_has_tab = "count_has_tab",
    group_count_has_newline = "count_has_newline",
  }
  for method, output in pairs(counts) do
    local grouped = row_tools[method](row_tools, "team", "name")
    for _, row in ipairs(grouped:to_table()) do
      check(row[output] == 0, "unexpected " .. method)
    end
    grouped:close()
  end
end
do
  local prefixed = row_tools:prefix_columns("x_")
  check(prefixed:columns()[1] == "x_name", "unexpected prefix_columns")
  local restored = prefixed:strip_column_prefix("x_")
  check(restored:columns()[1] == "name", "unexpected strip_column_prefix")
  restored:close()
  prefixed:close()
  local suffixed = row_tools:suffix_columns("_x")
  check(suffixed:columns()[1] == "name_x", "unexpected suffix_columns")
  local trimmed = suffixed:strip_column_suffix("_x")
  check(trimmed:columns()[1] == "name", "unexpected strip_column_suffix")
  trimmed:close()
  suffixed:close()
  local replaced = row_tools:replace_column_names("a", "A")
  check(replaced:columns()[1] == "nAme", "unexpected replace_column_names")
  replaced:close()
end
do
  check(row_tools:has_column("score") == true, "unexpected has_column")
  check(row_tools:has_column("missing") == false,
    "unexpected missing has_column")
  check(row_tools:column_index("score") == 3, "unexpected column_index")
  local renamed = row_tools:rename_column("score", "points")
  check(renamed:columns()[3] == "points", "unexpected rename_column")
  renamed:close()
  local front = row_tools:move_column_to_front("active")
  check(front:columns()[1] == "active", "unexpected move_column_to_front")
  front:close()
  local back = row_tools:move_column_to_back("name")
  check(back:columns()[4] == "name", "unexpected move_column_to_back")
  back:close()
end
do
  local before = row_tools:move_column_before("active", "team")
  check(before:columns()[2] == "active", "unexpected move_column_before")
  before:close()
  local after = row_tools:move_column_after("name", "score")
  check(after:columns()[3] == "name", "unexpected move_column_after")
  after:close()
  local swapped = row_tools:swap_columns("name", "score")
  check(swapped:columns()[1] == "score", "unexpected swap_columns")
  swapped:close()
  local kept = row_tools:keep_columns({ "score", "name" })
  check(table.concat(kept:columns(), ",") == "score,name",
    "unexpected keep_columns")
  kept:close()
  local reordered = row_tools:reorder_columns({ "active", "score", "team", "name" })
  check(reordered:columns()[1] == "active", "unexpected reorder_columns")
  reordered:close()
end
do
  local prefixed = row_tools:prefix_columns("x_")
  check(#prefixed:columns_with_prefix("x_") == 4,
    "unexpected columns_with_prefix")
  check(prefixed:columns_with_suffix("name")[1] == "x_name",
    "unexpected columns_with_suffix")
  local kept = prefixed:keep_columns_by_prefix("x_")
  check(#kept:columns() == 4, "unexpected keep_columns_by_prefix")
  kept:close()
  local dropped = prefixed:drop_columns_by_suffix("name")
  check(dropped:columns()[1] == "x_team", "unexpected drop_columns_by_suffix")
  dropped:close()
  prefixed:close()
end
do
  check(table.concat(row_tools:columns_with_substring("am"), ",") ==
    "name,team", "unexpected columns_with_substring")
  check(table.concat(row_tools:columns_with_regex("^s"), ",") ==
    "score", "unexpected columns_with_regex")
  local kept = row_tools:keep_columns_by_substring("am")
  check(table.concat(kept:columns(), ",") == "name,team",
    "unexpected keep_columns_by_substring")
  kept:close()
  local dropped = row_tools:drop_columns_by_substring("am")
  check(table.concat(dropped:columns(), ",") == "score,active",
    "unexpected drop_columns_by_substring")
  dropped:close()
  local matched = row_tools:keep_columns_by_regex("^[ns]")
  check(table.concat(matched:columns(), ",") == "name,score",
    "unexpected keep_columns_by_regex")
  matched:close()
end
do
  check(table.concat(row_tools:columns_with_dtype("numeric"), ",") ==
    "score", "unexpected columns_with_dtype")
  check(row_tools:count_columns_with_dtype("string") == 2,
    "unexpected count_columns_with_dtype")
  check(row_tools:has_dtype("boolean") == true, "unexpected has_dtype")
  local selected = row_tools:select_columns_with_dtype("numeric")
  check(table.concat(selected:columns(), ",") == "score",
    "unexpected select_columns_with_dtype")
  selected:close()
  local counts = row_tools:dtype_counts()
  check(counts.str == 2 and counts.bool == 1 and counts.i64 == 1,
    "unexpected dtype_counts")
end
do
  check(row_tools:total_null_count() == 0, "unexpected total_null_count")
  check(row_tools:has_any_nulls() == false, "unexpected has_any_nulls")
  check(row_tools:has_no_nulls() == true, "unexpected has_no_nulls")
  check(#row_tools:columns_with_nulls() == 0,
    "unexpected columns_with_nulls")
  check(#row_tools:columns_without_nulls() == 4,
    "unexpected columns_without_nulls")
end
do
  check(row_tools:count_rows_with_nulls() == 0,
    "unexpected count_rows_with_nulls")
  check(row_tools:count_complete_rows() == 5,
    "unexpected count_complete_rows")
  local with_nulls = row_tools:filter_rows_with_nulls()
  check(with_nulls:shape() == 0, "unexpected filter_rows_with_nulls")
  with_nulls:close()
  local complete = row_tools:filter_complete_rows()
  check(complete:shape() == 5, "unexpected filter_complete_rows")
  complete:close()
  local counts = row_tools:row_null_counts()
  for index = 1, 5 do
    check(counts[index] == 0, "unexpected row_null_counts")
  end
  check(row_tools:row_null_count(1) == 0, "unexpected row_null_count")
  check(row_tools:row_has_null(1) == false, "unexpected row_has_null")
  check(row_tools:row_is_complete(1) == true, "unexpected row_is_complete")
  check(row_tools:first_null_row() == polars.null,
    "unexpected first_null_row")
  check(row_tools:last_null_row() == polars.null,
    "unexpected last_null_row")
end
do
  check(row_tools:first_complete_row() == 1,
    "unexpected first_complete_row")
  check(row_tools:last_complete_row() == 5,
    "unexpected last_complete_row")
  check(#row_tools:null_row_indices() == 0,
    "unexpected null_row_indices")
  check(table.concat(row_tools:complete_row_indices(), ",") == "1,2,3,4,5",
    "unexpected complete_row_indices")
  check(row_tools:has_complete_rows() == true,
    "unexpected has_complete_rows")
end
do
  check(row_tools:null_cell_at("name", 1) == false,
    "unexpected null_cell_at")
  check(#row_tools:null_columns_in_row(1) == 0,
    "unexpected null_columns_in_row")
  check(#row_tools:null_cell_indices() == 0,
    "unexpected null_cell_indices")
  check(row_tools:first_null_cell() == polars.null,
    "unexpected first_null_cell")
  check(row_tools:last_null_cell() == polars.null,
    "unexpected last_null_cell")
end
do
  check(row_tools:complete_cell_count() == 20,
    "unexpected complete_cell_count")
  check(row_tools:null_cell_fraction() == 0,
    "unexpected null_cell_fraction")
  check(row_tools:complete_cell_fraction() == 1,
    "unexpected complete_cell_fraction")
  check(#row_tools:null_positions_in_column("score") == 0,
    "unexpected null_positions_in_column")
  check(table.concat(row_tools:complete_positions_in_column("score"), ",") ==
    "1,2,3,4,5", "unexpected complete_positions_in_column")
end
do
  check(row_tools:column_null_count("score") == 0,
    "unexpected column_null_count")
  check(row_tools:column_complete_count("score") == 5,
    "unexpected column_complete_count")
  check(row_tools:first_null_position("score") == polars.null,
    "unexpected first_null_position")
  check(row_tools:last_null_position("score") == polars.null,
    "unexpected last_null_position")
  check(row_tools:first_complete_position("score") == 1,
    "unexpected first_complete_position")
end
do
  check(row_tools:last_complete_position("score") == 5,
    "unexpected last_complete_position")
  check(row_tools:is_column_complete("score") == true,
    "unexpected is_column_complete")
  check(row_tools:is_column_all_null("score") == false,
    "unexpected is_column_all_null")
  check(row_tools:first_all_null_column() == polars.null,
    "unexpected first_all_null_column")
  check(row_tools:last_all_null_column() == polars.null,
    "unexpected last_all_null_column")
end
do
  check(row_tools:count_rows_with_nulls_in({ "score" }) == 0,
    "unexpected count_rows_with_nulls_in")
  check(row_tools:count_complete_rows_in({ "score" }) == 5,
    "unexpected count_complete_rows_in")
  local partial = row_tools:filter_rows_with_nulls_in({ "score" })
  check(partial:shape() == 0, "unexpected filter_rows_with_nulls_in")
  partial:close()
  local complete = row_tools:filter_complete_rows_in({ "score" })
  check(complete:shape() == 5, "unexpected filter_complete_rows_in")
  complete:close()
  local counts = row_tools:row_null_counts_in({ "score" })
  for index = 1, 5 do
    check(counts[index] == 0, "unexpected row_null_counts_in")
  end
  check(row_tools:row_null_count_in({ "score" }, 1) == 0,
    "unexpected row_null_count_in")
  check(row_tools:row_has_null_in({ "score" }, 1) == false,
    "unexpected row_has_null_in")
  check(row_tools:row_is_complete_in({ "score" }, 1) == true,
    "unexpected row_is_complete_in")
  check(row_tools:first_null_row_in({ "score" }) == polars.null,
    "unexpected first_null_row_in")
  check(row_tools:last_null_row_in({ "score" }) == polars.null,
    "unexpected last_null_row_in")
end
do
  check(row_tools:first_complete_row_in({ "score" }) == 1,
    "unexpected first_complete_row_in")
  check(row_tools:last_complete_row_in({ "score" }) == 5,
    "unexpected last_complete_row_in")
  check(#row_tools:null_row_indices_in({ "score" }) == 0,
    "unexpected null_row_indices_in")
  check(table.concat(row_tools:complete_row_indices_in({ "score" }), ",") ==
    "1,2,3,4,5", "unexpected complete_row_indices_in")
  check(row_tools:has_complete_rows_in({ "score" }) == true,
    "unexpected has_complete_rows_in")
end
do
  local first = row_tools:first_char("name")
  check(first:to_table()[1].first_char == "a", "unexpected first_char")
  first:close()
  local last = row_tools:last_char("name")
  check(last:to_table()[1].last_char == "a", "unexpected last_char")
  last:close()
  local from_end = row_tools:char_at_from_end("name", 2)
  check(from_end:to_table()[1].char_at_from_end == "n",
    "unexpected char_at_from_end")
  from_end:close()
  local right = row_tools:strpos_from_right("name", "a")
  check(right:to_table()[1].strpos_from_right == 3,
    "unexpected strpos_from_right")
  right:close()
  local trimmed = row_tools:trimmed_length("name")
  check(trimmed:to_table()[1].trimmed_length == 3,
    "unexpected trimmed_length")
  trimmed:close()
end
do
  local cases = {
    to_percent = 1000,
    to_permille = 10000,
    to_basis_points = 100000,
    from_percent = 0.1,
    from_basis_points = 0.001,
  }
  for method, value in pairs(cases) do
    local scaled = row_tools[method](row_tools, "score")
    check(scaled:to_table()[1][method] == value,
      "unexpected " .. method)
    scaled:close()
  end
end
do
  local millis = row_tools:from_permille("score")
  check(millis:to_table()[1].from_permille == 0.01,
    "unexpected from_permille")
  millis:close()
  local fractions = row_tools:fraction_of_total("score")
  check(math.abs(fractions:to_table()[1].fraction_of_total - 10 / 43) < 1e-12,
    "unexpected fraction_of_total")
  fractions:close()
  local percent = row_tools:percent_of_total("score")
  check(math.abs(percent:to_table()[1].percent_of_total - 1000 / 43) < 1e-12,
    "unexpected percent_of_total")
  percent:close()
  local permille = row_tools:permille_of_total("score")
  check(math.abs(permille:to_table()[1].permille_of_total - 10000 / 43) < 1e-12,
    "unexpected permille_of_total")
  permille:close()
  local points = row_tools:basis_points_of_total("score")
  check(math.abs(points:to_table()[1].basis_points_of_total - 100000 / 43) <
    1e-9, "unexpected basis_points_of_total")
  points:close()
end
do
  local cases = {
    cum_fraction = 10 / 43,
    cum_percent = 1000 / 43,
    cum_permille = 10000 / 43,
    cum_basis_points = 100000 / 43,
    cum_remaining_fraction = 33 / 43,
  }
  for method, expected in pairs(cases) do
    local shared = row_tools[method](row_tools, "score")
    local value = shared:to_table()[1][method]
    check(math.abs(value - expected) < 1e-9, "unexpected " .. method)
    shared:close()
  end
end
do
  local filters = {
    filter_not_positive = 0,
    filter_not_negative = 5,
    filter_not_zero = 5,
    filter_not_even = 3,
    filter_not_odd = 2,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "score")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local cases = {
    is_not_positive = { false, false, false, false, false },
    is_not_negative = { true, true, true, true, true },
    is_not_zero = { true, true, true, true, true },
    is_not_even = { false, true, false, true, true },
    is_not_odd = { true, false, true, false, false },
  }
  for method, expected in pairs(cases) do
    local marked = row_tools[method](row_tools, "score")
    for index, want in ipairs(expected) do
      check(marked:to_table()[index][method] == want,
        "unexpected " .. method)
    end
    marked:close()
  end
end
do
  local cases = {
    { method = "is_equal", args = { 10 },
      expected = { true, false, false, false, false } },
    { method = "is_not_equal", args = { 10 },
      expected = { false, true, true, true, true } },
    { method = "is_not_below", args = { 10 },
      expected = { true, false, true, false, false } },
    { method = "is_not_above", args = { 10 },
      expected = { true, true, false, true, true } },
    { method = "is_not_between", args = { 7, 10 },
      expected = { false, false, true, true, false } },
  }
  for _, case in ipairs(cases) do
    local marked = row_tools[case.method](row_tools, "score",
      unpack(case.args))
    for index, want in ipairs(case.expected) do
      check(marked:to_table()[index][case.method] == want,
        "unexpected " .. case.method)
    end
    marked:close()
  end
end
do
  local excluded = row_tools:is_not_in("name", { "ana" })
  check(excluded:to_table()[1].is_not_in == false,
    "unexpected is_not_in")
  excluded:close()
  local equal = row_tools:equals("name", "ana")
  check(equal:to_table()[1].equals == true, "unexpected equals")
  equal:close()
  local different = row_tools:not_equals("name", "ana")
  check(different:to_table()[1].not_equals == false,
    "unexpected not_equals")
  different:close()
  local truths = row_tools:is_true("active")
  local falses = row_tools:is_false("active")
  for index = 1, 5 do
    check(truths:to_table()[index].is_true ==
      (not falses:to_table()[index].is_false),
      "unexpected boolean marker")
  end
  truths:close()
  falses:close()
end
do
  local filters = {
    filter_alpha = 5,
    filter_digit = 0,
    filter_ascii = 5,
    filter_uppercase = 0,
    filter_lowercase = 5,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local filters = {
    filter_not_alpha = 0,
    filter_not_digit = 5,
    filter_not_ascii = 0,
    filter_not_uppercase = 5,
    filter_not_lowercase = 0,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local filters = {
    filter_not_alnum = 0,
    filter_not_snake_case = 0,
    filter_not_kebab_case = 0,
    filter_not_camel_case = 0,
    filter_not_pascal_case = 5,
  }
  for method, rows in pairs(filters) do
    local filtered = row_tools[method](row_tools, "name")
    check(filtered:shape() == rows, "unexpected " .. method)
    filtered:close()
  end
end
do
  local truth = row_tools:filter_bool("active", true)
  check(truth:shape() == 3, "unexpected filter_bool")
  truth:close()
  local not_true = row_tools:filter_not_true("active")
  check(not_true:shape() == 2, "unexpected filter_not_true")
  not_true:close()
  local not_false = row_tools:filter_not_false("active")
  check(not_false:shape() == 3, "unexpected filter_not_false")
  not_false:close()
  local true_or_null = row_tools:filter_true_or_null("active")
  check(true_or_null:shape() == 3, "unexpected filter_true_or_null")
  true_or_null:close()
  local false_or_null = row_tools:filter_false_or_null("active")
  check(false_or_null:shape() == 2, "unexpected filter_false_or_null")
  false_or_null:close()
end
do
  local first = row_tools:fill_null_first("score")
  check(first:to_table()[1].score == 10, "unexpected fill_null_first")
  first:close()
  local last = row_tools:fill_null_last("score")
  check(last:to_table()[1].score == 10, "unexpected fill_null_last")
  last:close()
  local zero = row_tools:fill_null_zero("score")
  check(zero:to_table()[1].score == 10, "unexpected fill_null_zero")
  zero:close()
  local empty = row_tools:fill_null_empty_string("name")
  check(empty:to_table()[1].name == "ana",
    "unexpected fill_null_empty_string")
  empty:close()
  local falsy = row_tools:fill_null_false("active")
  check(falsy:to_table()[1].active == true, "unexpected fill_null_false")
  falsy:close()
end
do
  check(row_tools:has_true("active") == true, "unexpected has_true")
  check(row_tools:has_false("active") == true, "unexpected has_false")
  check(table.concat(row_tools:columns_with_true(), ",") == "active",
    "unexpected columns_with_true")
  check(table.concat(row_tools:columns_with_false(), ",") == "active",
    "unexpected columns_with_false")
  check(row_tools:count_boolean_columns() == 1,
    "unexpected count_boolean_columns")
end
do
  local none = row_tools:none_columns({ "active" })
  check(none:to_table()[1].none_columns == false,
    "unexpected none_columns")
  none:close()
  local nand = row_tools:nand_columns({ "active" })
  check(nand:to_table()[1].nand_columns == false,
    "unexpected nand_columns")
  nand:close()
  local false_count = row_tools:count_false_columns({ "active" })
  check(false_count:to_table()[1].count_false_columns == 0,
    "unexpected count_false_columns")
  false_count:close()
  local null_count = row_tools:count_null_columns({ "active" })
  check(null_count:to_table()[1].count_null_columns == 0,
    "unexpected count_null_columns")
  null_count:close()
  local non_null = row_tools:count_non_null_columns({ "active" })
  check(non_null:to_table()[1].count_non_null_columns == 1,
    "unexpected count_non_null_columns")
  non_null:close()
end
do
  local null_count = row_tools:null_count_columns({ "name", "score" })
  check(null_count:to_table()[1].null_count_columns == 0,
    "unexpected horizontal null_count_columns")
  null_count:close()
  local any_null = row_tools:any_null_columns({ "name", "score" })
  check(any_null:to_table()[1].any_null_columns == false,
    "unexpected horizontal any_null_columns")
  any_null:close()
  local all_null = row_tools:all_null_columns({ "name", "score" })
  check(all_null:to_table()[1].all_null_columns == false,
    "unexpected horizontal all_null_columns")
  all_null:close()
  local any_present = row_tools:any_non_null_columns({ "name", "score" })
  check(any_present:to_table()[1].any_non_null_columns == true,
    "unexpected horizontal any_non_null_columns")
  any_present:close()
  local all_present = row_tools:all_non_null_columns({ "name", "score" })
  check(all_present:to_table()[1].all_non_null_columns == true,
    "unexpected horizontal all_non_null_columns")
  all_present:close()
end
do
  local contains = row_tools:contains_any("name", { "an", "io" })
  check(contains:to_table()[1].contains_any == true,
    "unexpected contains_any")
  contains:close()
  local not_contains = row_tools:not_contains_any("name", { "zz" })
  check(not_contains:to_table()[1].not_contains_any == true,
    "unexpected not_contains_any")
  not_contains:close()
  local starts = row_tools:starts_with_any("name", { "a", "e" })
  check(starts:to_table()[1].starts_with_any == true,
    "unexpected starts_with_any")
  starts:close()
  local ends = row_tools:ends_with_any("name", { "a", "o" })
  check(ends:to_table()[1].ends_with_any == true,
    "unexpected ends_with_any")
  ends:close()
  local like = row_tools:like_any("name", { "a%", "c%" })
  check(like:to_table()[1].like_any == true, "unexpected like_any")
  like:close()
end
do
  local contains = row_tools:filter_contains_any("name", { "an", "io" })
  check(contains:shape() == 2, "unexpected filter_contains_any")
  contains:close()
  local not_contains = row_tools:filter_not_contains_any("name", { "an", "io" })
  check(not_contains:shape() == 3, "unexpected filter_not_contains_any")
  not_contains:close()
  local starts = row_tools:filter_starts_with_any("name", { "a", "e" })
  check(starts:shape() == 2, "unexpected filter_starts_with_any")
  starts:close()
  local ends = row_tools:filter_ends_with_any("name", { "a", "o" })
  check(ends:shape() == 5, "unexpected filter_ends_with_any")
  ends:close()
  local like = row_tools:filter_like_any("name", { "a%", "c%" })
  check(like:shape() == 2, "unexpected filter_like_any")
  like:close()
end
local mean_filled = row_tools:fill_null_mean("score")
check(mean_filled:to_table()[1].score == 10,
  "unexpected mean-filled value")
mean_filled:close()
local median_filled = row_tools:fill_null_median("score")
check(median_filled:to_table()[1].score == 10,
  "unexpected median-filled value")
median_filled:close()
local min_filled = row_tools:fill_null_min("score")
check(min_filled:to_table()[1].score == 10, "unexpected min-filled value")
min_filled:close()
local max_filled = row_tools:fill_null_max("score")
check(max_filled:to_table()[1].score == 10, "unexpected max-filled value")
max_filled:close()
local mode_filled = row_tools:fill_null_mode("team")
check(mode_filled:to_table()[1].team == "red",
  "unexpected mode-filled value")
mode_filled:close()
local row_stack = row_tools:concat(row_tools)
check(row_stack:shape() == 10, "unexpected concat shape")
row_stack:close()
local right_columns = row_tools:sql('SELECT "score" AS "score2" FROM df')
local column_stack = row_tools:hstack(right_columns)
check(column_stack:shape() == 5, "unexpected hstack shape")
check(column_stack:columns()[5] == "score2", "unexpected hstack column")
column_stack:close()
right_columns:close()
local duplicated = row_tools:is_duplicated()
check(duplicated:columns()[5] == "duplicated",
  "duplicate marker was not appended")
check(duplicated:to_table()[1].duplicated == false,
  "unexpected duplicate marker value")
duplicated:close()
local unique_rows = row_tools:is_unique()
check(unique_rows:to_table()[1].unique == true,
  "unexpected unique marker value")
unique_rows:close()
local strided = row_tools:gather_every(2)
check(strided:shape() == 3, "unexpected gather_every shape")
check(strided:to_table()[1].name == "ana", "unexpected gather_every row")
strided:close()
local picked = row_tools:take({ 2, 4 })
check(picked:shape() == 2, "unexpected take shape")
check(picked:to_table()[1].name == "bia", "unexpected take row")
picked:close()
local top = row_tools:top_k(2, "score")
check(top:to_table()[1].name == "caio", "unexpected top_k row")
top:close()
local bottom = row_tools:bottom_k(2, "score")
check(bottom:to_table()[1].name == "duda", "unexpected bottom_k row")
bottom:close()
check(row_tools:estimated_size() > 0, "estimated_size was not positive")
check(row_tools:is_sorted("name"), "sorted names were not detected")
local sorted_rows = row_tools:sort("score", false)
check(sorted_rows:is_sorted("score"), "sorted scores were not detected")
sorted_rows:close()
local null_placed = row_tools:sort("score", false, { nulls_last = true })
check(null_placed:shape() == row_tools:shape(),
  "null-placed sort changed the shape")
null_placed:close()
local numeric = row_tools:sql('SELECT "score" FROM df')
local transposed = numeric:transpose()
local transpose_rows, transpose_cols = transposed:shape()
check(transpose_rows == 1 and transpose_cols == 5,
  "unexpected transpose shape")
check(transposed:to_table()[1].column_0 == 10,
  "unexpected transpose value")
transposed:close()
numeric:close()
local masked = row_tools:null_mask()
check(masked:columns()[5] == "has_nulls", "null mask was not appended")
check(masked:to_table()[1].has_nulls == false, "unexpected null mask value")
masked:close()
local nullable_path = os.tmpname()
local nullable_file = assert(io.open(nullable_path, "w"))
nullable_file:write("id,note\n1,one\n2,\n3,three\n")
nullable_file:close()
local nullable = polars.read_csv(nullable_path)
local forward_filled = nullable:fill_null_forward()
check(forward_filled:to_table()[2].note == "one",
  "unexpected forward fill value")
forward_filled:close()
local backward_filled = nullable:fill_null_backward()
check(backward_filled:to_table()[2].note == "three",
  "unexpected backward fill value")
backward_filled:close()
nullable:close()
os.remove(nullable_path)
row_tools:close()

local string_schema = polars.read_csv(fixture, { infer_schema_length = 0 })
check(string_schema:schema().score == "str",
  "infer_schema_length did not force string inference")
check(string_schema:to_table()[1].score == "10",
  "unexpected inferred string value")
string_schema:close()

local nan_source = polars.read_csv(fixture)
local nan = nan_source:sql([[
  SELECT "score",
         CASE WHEN "score" = 7 THEN NULL
              WHEN "score" = 10 THEN 0.0 / 0.0
              ELSE CAST("score" AS DOUBLE) END AS "x"
  FROM df
]])
local filled_nan = nan:fill_nan(2.5)
check(filled_nan:to_table()[1].x == 2.5, "unexpected fill_nan value")
check(filled_nan:to_table()[2].x == polars.null,
  "fill_nan replaced a null")
filled_nan:close()
local dropped_nan = nan:drop_nans()
check(dropped_nan:shape() == 4, "unexpected drop_nans shape")
check(dropped_nan:to_table()[1].x == polars.null,
  "drop_nans removed a null row")
dropped_nan:close()
nan:close()
nan_source:close()

local empty_path = os.tmpname()
local empty_file = assert(io.open(empty_path, "w"))
empty_file:close()
check(pcall(polars.read_csv, empty_path) == false,
  "empty CSV accepted without raise_if_empty = false")
local empty = polars.read_csv(empty_path, { raise_if_empty = false })
check(empty:shape() == 0 and #empty:columns() == 0,
  "unexpected empty CSV frame")
empty:close()
os.remove(empty_path)

local low_memory_csv = polars.read_csv(fixture, {
  low_memory = true,
  columns = { "score", "name" },
  n_rows = 2,
})
check(low_memory_csv:shape() == 2, "unexpected low-memory CSV shape")
check(low_memory_csv:to_table()[1].score == 10,
  "unexpected low-memory CSV value")
low_memory_csv:close()

local rechunked_csv = polars.read_csv(fixture, {
  rechunk = true,
  columns = { "score", "name" },
})
check(rechunked_csv:max_chunks() == 1,
  "read_csv rechunk did not consolidate chunks")
check(rechunked_csv:shape() == 5, "unexpected rechunked CSV shape")
rechunked_csv:close()

local projected = polars.read_csv(fixture, { columns = { "score", "name" } })
local projected_rows, projected_cols = projected:shape()
check(projected_rows == 5 and projected_cols == 2,
  "unexpected projected fixture shape")
check(table.concat(projected:columns(), ",") == "score,name",
  "unexpected projected column order")
check(projected:to_table()[1].score == 10, "unexpected projected value")
projected:close()

local typed = polars.read_csv(fixture, {
  columns = { "score", "name" },
  dtypes = { score = "f64" },
})
check(typed:schema().score == "f64", "unexpected dtype override")
check(table.concat(typed:columns(), ",") == "score,name",
  "unexpected typed column order")
check(typed:to_table()[1].score == 10, "unexpected typed value")
typed:close()

local nulled = polars.read_csv(fixture, {
  columns = { "score", "name" },
  null_values = { "10", "7" },
})
check(nulled:schema().score == "i64", "unexpected null_values schema")
local nulled_rows = nulled:to_table()
check(nulled_rows[1].score == polars.null, "10 was not read as null")
check(nulled_rows[2].score == polars.null, "7 was not read as null")
check(nulled_rows[3].score == 12, "unmatched score changed")
nulled:close()

local per_column = polars.read_csv(fixture, {
  columns = { "score", "name" },
  dtypes = { score = "f64" },
  null_values = { score = "10", name = "eva" },
})
check(per_column:schema().score == "f64",
  "unexpected per-column null dtype")
local per_column_rows = per_column:to_table()
check(per_column_rows[1].score == polars.null,
  "per-column score marker mismatch")
check(per_column_rows[1].name == "ana", "per-column name changed")
check(per_column_rows[2].score == 7, "per-column unmatched score changed")
check(per_column_rows[5].name == polars.null,
  "per-column name marker mismatch")
per_column:close()

local windowed = polars.read_csv(fixture, {
  columns = { "score", "name" },
  dtypes = { score = "f64" },
  null_values = "10",
  skip_rows = 0,
  n_rows = 2,
})
check(windowed:shape() == 2, "unexpected row-window shape")
check(table.concat(windowed:columns(), ",") == "score,name",
  "unexpected row-window column order")
check(windowed:schema().score == "f64", "unexpected row-window dtype")
local windowed_rows = windowed:to_table()
check(windowed_rows[1].score == polars.null, "row-window null marker mismatch")
check(windowed_rows[2].score == 7, "row-window value mismatch")
windowed:close()

local skipped = polars.read_csv(fixture, {
  header = false,
  skip_rows = 2,
  n_rows = 1,
})
check(skipped:to_table()[1].column_1 == "bia", "skip_rows mismatch")
skipped:close()

local renamed = polars.read_csv(fixture, {
  rename_columns = { "who", "squad", "points", "enabled" },
})
check(table.concat(renamed:columns(), ",") == "who,squad,points,enabled",
  "unexpected renamed columns")
check(renamed:schema().points == "i64", "unexpected renamed dtype")
check(renamed:to_table()[1].who == "ana", "unexpected renamed value")
renamed:close()

local lossy_path = os.tmpname()
local lossy_file = assert(io.open(lossy_path, "wb"))
lossy_file:write("name,note\nana,caf\233\n")
lossy_file:close()
local strict_ok = pcall(polars.read_csv, lossy_path)
check(strict_ok == false, "invalid UTF-8 accepted without lossy encoding")
local lossy = polars.read_csv(lossy_path, { encoding = "utf8-lossy" })
check(lossy:to_table()[1].note == "caf\239\191\189",
  "lossy replacement mismatch")
lossy:close()
os.remove(lossy_path)

local dated_path = os.tmpname()
local dated_file = assert(io.open(dated_path, "w"))
dated_file:write("id,day,stamp\n" ..
  "1,2024-01-02,2024-01-02 03:04:05\n" ..
  "2,2024-12-31,2024-12-31 23:59:59\n")
dated_file:close()
local dated = polars.read_csv(dated_path, { try_parse_dates = true })
check(dated:schema().day == "date", "unexpected inferred date dtype")
check(dated:to_table()[1].day == "2024-01-02", "unexpected inferred date value")
local years = dated:year("day")
check(years:to_table()[1].year == 2024, "unexpected year value")
years:close()
local months = dated:month("day")
check(months:to_table()[1].month == 1, "unexpected month value")
months:close()
local days = dated:day("day", "day_value")
check(days:to_table()[1].day_value == 2, "unexpected day value")
days:close()
local hours = dated:hour("stamp")
check(hours:to_table()[1].hour == 3, "unexpected hour value")
hours:close()
local minutes = dated:minute("stamp")
check(minutes:to_table()[1].minute == 4, "unexpected minute value")
minutes:close()
local quarters = dated:quarter("day")
check(quarters:to_table()[1].quarter == 1, "unexpected quarter value")
quarters:close()
local weeks = dated:week("day")
check(weeks:to_table()[1].week == 1, "unexpected week value")
weeks:close()
local weekdays = dated:weekday("day")
check(weekdays:to_table()[1].weekday == 2, "unexpected weekday value")
weekdays:close()
local ordinals = dated:day_of_year("day")
check(ordinals:to_table()[1].day_of_year == 2, "unexpected ordinal value")
ordinals:close()
local seconds = dated:second("stamp")
check(seconds:to_table()[1].second == 5, "unexpected second value")
seconds:close()
local date_only = dated:to_date("stamp")
check(date_only:to_table()[1].to_date == "2024-01-02",
  "unexpected to_date value")
date_only:close()
local datetime_col = dated:to_datetime("day", "stamp2")
check(datetime_col:to_table()[1].stamp2 == "2024-01-02 00:00:00",
  "unexpected to_datetime value")
datetime_col:close()
do
  local source = polars.read_csv(fixture)
  local as_int = source:to_int("score")
  check(as_int:to_table()[1].to_int == 10, "unexpected to_int value")
  as_int:close()
  local as_float = source:to_float("score")
  check(as_float:to_table()[1].to_float == 10, "unexpected to_float value")
  as_float:close()
  local as_bool = source:to_boolean("score")
  check(as_bool:to_table()[1].to_boolean == true,
    "unexpected to_boolean value")
  as_bool:close()
  local as_string = source:to_string("score")
  check(as_string:to_table()[1].to_string == "10",
    "unexpected to_string value")
  as_string:close()
  local as_uint = source:to_uint("score")
  check(as_uint:to_table()[1].to_uint == 10, "unexpected to_uint value")
  as_uint:close()
  source:close()
end
do
  local source = polars.read_csv(fixture)
  local cases = {
    { method = "to_int8", dtype = "i8" },
    { method = "to_int16", dtype = "i16" },
    { method = "to_int32", dtype = "i32" },
    { method = "to_float32", dtype = "f32" },
    { method = "to_uint32", dtype = "u32" },
  }
  for _, case in ipairs(cases) do
    local casted = source[case.method](source, "score")
    check(casted:schema()[case.method] == case.dtype,
      "unexpected " .. case.method .. " dtype")
    casted:close()
  end
  source:close()
end
do
  local source = polars.read_csv(fixture)
  local cases = {
    { method = "to_i8", dtype = "i8" },
    { method = "to_i16", dtype = "i16" },
    { method = "to_f32", dtype = "f32" },
    { method = "to_u32", dtype = "u32" },
    { method = "to_u64", dtype = "u64" },
  }
  for _, case in ipairs(cases) do
    local casted = source[case.method](source, "score")
    check(casted:schema()[case.method] == case.dtype,
      "unexpected " .. case.method .. " dtype")
    casted:close()
  end
  source:close()
end
local formatted = dated:strftime("stamp", "%Y-%m-%d %H:%M")
check(formatted:to_table()[1].strftime == "2024-01-02 03:04",
  "unexpected strftime value")
formatted:close()
local epoch = dated:epoch("stamp")
check(epoch:to_table()[1].epoch == 1704164645, "unexpected epoch value")
epoch:close()
dated:close()
os.remove(dated_path)

local roundtrip_fixture = fixture:gsub("sample%.csv$", "roundtrip.csv")
local written = os.tmpname()
os.remove(written)
local writer = polars.read_csv(roundtrip_fixture)
local csv_text = writer:to_csv({
  delimiter = ";",
  header = false,
  null_value = "NA",
})
check(csv_text:find("1;ana;", 1, true) ~= nil,
  "unexpected to_csv first row")
check(csv_text:find("3;caio;NA\n", 1, true) ~= nil,
  "unexpected to_csv null placeholder")

local bom_path = os.tmpname()
os.remove(bom_path)
writer:write_csv(bom_path, { include_bom = true })
local bom_handle = assert(io.open(bom_path, "rb"))
local bom_raw = bom_handle:read("*a")
bom_handle:close()
check(bom_raw:sub(1, 3) == "\239\187\191", "missing UTF-8 BOM")
local bom_loaded = polars.read_csv(bom_path)
check(bom_loaded:shape() == 3, "unexpected BOM round-trip shape")
bom_loaded:close()
os.remove(bom_path)

local complete = writer:drop_nulls("note")
check(complete:shape() == 2, "unexpected drop_nulls subset shape")
complete:close()
local filled = writer:fill_null("missing", "note")
check(filled:to_table()[3].note == "missing",
  "unexpected fill_null subset value")
filled:close()
local counts = polars.read_csv(fixture):value_counts("team")
check(counts:shape() == 2 and counts:columns()[2] == "count",
  "unexpected value_counts shape")
check(counts:to_table()[1].team == "red" and counts:to_table()[1].count == 3,
  "unexpected value_counts result")
counts:close()

local lenient_path = os.tmpname()
local lenient_file = assert(io.open(lenient_path, "w"))
lenient_file:write("name,team,score\nana,red,10\nbia,blue,20,extra\n" ..
  "caio,red,30\n")
lenient_file:close()
local strict_ragged = pcall(polars.read_csv, lenient_path)
check(strict_ragged == false, "ragged CSV accepted without truncation")
local ragged = polars.read_csv(lenient_path, { truncate_ragged_lines = true })
check(ragged:shape() == 3, "unexpected truncated ragged shape")
check(ragged:to_table()[2].score == 20, "unexpected truncated ragged value")
ragged:close()
os.remove(lenient_path)

local errors_path = os.tmpname()
local errors_file = assert(io.open(errors_path, "w"))
errors_file:write("id,score\n1,10\n2,oops\n3,30\n")
errors_file:close()
local recovered = polars.read_csv(errors_path, {
  dtypes = { score = "i64" },
  ignore_errors = true,
})
check(recovered:shape() == 3, "unexpected ignore_errors shape")
check(recovered:to_table()[2].score == polars.null,
  "unexpected ignore_errors null")
recovered:close()
os.remove(errors_path)

local float_path = os.tmpname()
local float_file = assert(io.open(float_path, "w"))
float_file:write("id,ratio\n1,1.23456\n2,2.5\n")
float_file:close()
local floats = polars.read_csv(float_path)
local rounded_path = os.tmpname()
os.remove(rounded_path)
floats:write_csv(rounded_path, { float_precision = 2 })
local rounded_file = assert(io.open(rounded_path, "rb"))
local rounded_raw = rounded_file:read("*a")
rounded_file:close()
check(rounded_raw:find("1,1.23\n", 1, true) ~= nil,
  "unexpected float precision output")
check(rounded_raw:find("2,2.50\n", 1, true) ~= nil,
  "unexpected float precision padding")
local comma_path = os.tmpname()
os.remove(comma_path)
floats:write_csv(comma_path, { delimiter = ";", decimal_comma = true })
local comma_handle = assert(io.open(comma_path, "rb"))
local comma_raw = comma_handle:read("*a")
comma_handle:close()
check(comma_raw:find("1;1,23456\n", 1, true) ~= nil,
  "unexpected decimal comma output")
local comma_loaded = polars.read_csv(comma_path, {
  delimiter = ";",
  decimal_comma = true,
})
check(comma_loaded:to_table()[2].ratio == 2.5,
  "unexpected decimal comma round-trip")
comma_loaded:close()
os.remove(comma_path)
floats:close()
os.remove(float_path)
os.remove(rounded_path)

writer:write_csv(written, {
  delimiter = ";",
  header = false,
  null_value = "NA",
})
local handle = assert(io.open(written, "rb"))
local raw = handle:read("*a")
handle:close()
check(raw:find("1;ana;", 1, true) ~= nil, "headerless writer output mismatch")
check(raw:find("3;caio;NA\n", 1, true) ~= nil, "null placeholder mismatch")
local reloaded = polars.read_csv(written, { delimiter = ";", header = false })
check(select(1, reloaded:shape()) == 3, "unexpected writer round-trip rows")
check(reloaded:to_table()[3].column_3 == "NA",
  "null placeholder did not read back literally")
reloaded:close()
local nulled_writer = polars.read_csv(written, {
  delimiter = ";",
  header = false,
  null_values = "NA",
})
check(nulled_writer:to_table()[3].column_3 == polars.null,
  "null placeholder did not read back as null")
nulled_writer:close()

local crlf_written = os.tmpname()
os.remove(crlf_written)
writer:write_csv(crlf_written, { line_terminator = "\r\n", null_value = "NA" })
handle = assert(io.open(crlf_written, "rb"))
raw = handle:read("*a")
handle:close()
check(raw:find("id,name,note\r\n", 1, true) ~= nil, "CRLF header mismatch")
check(raw:find("3,caio,NA\r\n", 1, true) ~= nil, "CRLF null record mismatch")
local bare = raw:gsub("\r\n", "")
check(not bare:find("[\r\n]"), "CRLF output has a lone separator")
local crlf_loaded = polars.read_csv(crlf_written)
check(crlf_loaded:shape() == 3, "unexpected CRLF round-trip shape")
check(crlf_loaded:to_table()[3].note == "NA", "CRLF round-trip mismatch")
crlf_loaded:close()
os.remove(crlf_written)

local quoted_csv = os.tmpname()
os.remove(quoted_csv)
writer:write_csv(quoted_csv, { quote_style = "always" })
handle = assert(io.open(quoted_csv, "rb"))
raw = handle:read("*a")
handle:close()
check(raw:find('"id","name","note"\n', 1, true) ~= nil,
  "quote_style header mismatch")
check(raw:find('"1","ana","hello, world"\n', 1, true) ~= nil,
  "quote_style record mismatch")
local quoted_loaded = polars.read_csv(quoted_csv)
check(quoted_loaded:shape() == 3, "unexpected quote_style round-trip shape")
quoted_loaded:close()
os.remove(quoted_csv)

local json_out = os.tmpname()
os.remove(json_out)
writer:write_json(json_out)
local json_loaded = polars.read_json(json_out)
check(json_loaded:shape() == 3, "unexpected JSON round-trip shape")
check(json_loaded:to_table()[3].note == polars.null,
  "unexpected JSON null round-trip")
json_loaded:close()
writer:write_json(json_out, { format = "lines" })
json_loaded = polars.read_json(json_out, {
  format = "lines",
  infer_schema_length = 0,
})
check(json_loaded:shape() == 3, "unexpected JSON Lines round-trip shape")
check(json_loaded:to_table()[1].name == "ana",
  "unexpected JSON Lines round-trip value")
json_loaded:close()
local json_lines_string = writer:to_json({ format = "lines" })
check(json_lines_string:sub(1, 1) == "{",
  "to_json lines output does not start with an object")
local json_array_string = writer:to_json()
check(json_array_string:sub(1, 1) == "[",
  "default to_json output does not start with an array")
local pretty_string = writer:to_json({ pretty = true })
check(pretty_string:sub(1, 1) == "[", "pretty to_json is not an array")
check(pretty_string:find("\n", 1, true) ~= nil,
  "pretty to_json has no line breaks")
local pretty_json = os.tmpname()
os.remove(pretty_json)
writer:write_json(pretty_json, { pretty = true })
local pretty_handle = assert(io.open(pretty_json, "rb"))
local pretty_raw = pretty_handle:read("*a")
pretty_handle:close()
check(pretty_raw:sub(1, 1) == "[", "pretty JSON is not an array")
check(pretty_raw:find("\n", 1, true) ~= nil,
  "pretty JSON has no line breaks")
local pretty_loaded = polars.read_json(pretty_json)
check(pretty_loaded:shape() == 3, "unexpected pretty JSON round-trip shape")
pretty_loaded:close()
os.remove(pretty_json)
os.remove(json_out)

local lenient_json = os.tmpname()
local lenient_json_file = assert(io.open(lenient_json, "w"))
lenient_json_file:write('{"x":1}\n{"x":2}\n{"x":"oops"}\n')
lenient_json_file:close()
local lenient = polars.read_json(lenient_json, {
  format = "lines",
  infer_schema_length = 2,
  ignore_errors = true,
})
check(lenient:shape() == 3, "unexpected lenient JSON shape")
check(lenient:to_table()[3].x == polars.null,
  "unexpected lenient JSON null")
lenient:close()
os.remove(lenient_json)

local nested_json = os.tmpname()
local nested_json_file = assert(io.open(nested_json, "w"))
nested_json_file:write('[{"id":1,"meta":{"a":1,"b":"x"}}]')
nested_json_file:close()
local nested = polars.read_json(nested_json)
local expanded = nested:unnest()
check(table.concat(expanded:columns(), ",") == "id,a,b",
  "unexpected unnest column order")
check(expanded:to_table()[1].b == "x", "unexpected unnest value")
expanded:close()
nested:close()
os.remove(nested_json)

local parquet_out = os.tmpname()
os.remove(parquet_out)
writer:write_parquet(parquet_out, {
  compression = "snappy",
  statistics = false,
  row_group_size = 2,
  data_page_size = 1024,
})
local parquet = polars.read_parquet(parquet_out, {
  columns = { "note", "id" },
  skip_rows = 1,
  n_rows = 1,
})
check(parquet:shape() == 1, "unexpected Parquet window shape")
check(table.concat(parquet:columns(), ",") == "note,id",
  "unexpected Parquet column order")
check(parquet:to_table()[1].id == 2, "unexpected Parquet row value")
check(parquet:to_table()[1].note == 'say "hi"',
  "unexpected Parquet note value")
parquet:close()
local low_memory = polars.read_parquet(parquet_out, { low_memory = true })
check(low_memory:shape() == 3, "unexpected low-memory Parquet shape")
check(low_memory:to_table()[3].note == polars.null,
  "unexpected low-memory Parquet null")
low_memory:close()
local rechunked = polars.read_parquet(parquet_out, {
  low_memory = true,
  rechunk = true,
})
check(rechunked:shape() == 3, "unexpected rechunked Parquet shape")
check(rechunked:to_table()[3].note == polars.null,
  "unexpected rechunked Parquet null")
rechunked:close()
writer:write_parquet(parquet_out, {
  compression = "zstd",
  compression_level = 3,
})
local leveled = polars.read_parquet(parquet_out)
check(leveled:shape() == 3, "unexpected leveled Parquet shape")
leveled:close()
do
  writer:write_parquet(parquet_out, {
    compression = "zstd",
    metadata = { owner = "lua-polars" },
    parallel = false,
  })
  local metadata_parquet = polars.read_parquet(parquet_out)
  check(metadata_parquet:shape() == 3, "unexpected metadata Parquet shape")
  metadata_parquet:close()
  local footer = polars.parquet_metadata(parquet_out)
  check(footer.num_rows == 3, "unexpected Parquet footer rows")
  check(footer.key_value_metadata.owner == "lua-polars",
    "unexpected Parquet footer metadata")
  check(polars.parquet_num_rows(parquet_out) == 3,
    "unexpected Parquet row count")
  check(polars.parquet_num_row_groups(parquet_out) >= 1,
    "unexpected Parquet row group count")
  check(polars.parquet_created_by(parquet_out) ~= nil,
    "unexpected Parquet created_by")
  check(polars.parquet_key_value_metadata(parquet_out).owner ==
    "lua-polars", "unexpected Parquet key/value metadata")
  check(footer.num_columns >= 1, "unexpected Parquet column count")
  check(#footer.column_names == footer.num_columns,
    "unexpected Parquet column names")
  check(polars.parquet_num_columns(parquet_out) == footer.num_columns,
    "unexpected Parquet column count helper")
  check(polars.parquet_num_physical_columns(parquet_out) ==
    footer.num_physical_columns, "unexpected Parquet physical column count")
  check(#polars.parquet_physical_column_names(parquet_out) ==
    footer.num_physical_columns, "unexpected Parquet physical column names")
  check(polars.parquet_physical_column_type(parquet_out, 1) ~= nil,
    "unexpected Parquet physical column type")
  check(polars.parquet_physical_column_max_definition_level(parquet_out, 1) >=
    0, "unexpected Parquet max definition level")
  check(polars.parquet_physical_column_max_repetition_level(parquet_out, 1) >=
    0, "unexpected Parquet max repetition level")
  check(#footer.row_groups == footer.num_row_groups,
    "unexpected Parquet row group list")
  check(polars.parquet_row_group_num_rows(parquet_out, 1) >= 1,
    "unexpected Parquet row group rows")
  check(polars.parquet_row_group_bytes(parquet_out, 1) >= 0,
    "unexpected Parquet row group bytes")
  check(polars.parquet_row_group_num_columns(parquet_out, 1) ==
    footer.num_columns, "unexpected Parquet row group columns")
  check(polars.parquet_row_group_compressed_bytes(parquet_out, 1) >= 0,
    "unexpected Parquet row group compressed bytes")
  check(polars.parquet_row_group_byte_range_start(parquet_out, 1) <
    polars.parquet_row_group_byte_range_end(parquet_out, 1),
    "unexpected Parquet row group byte range")
  check(polars.parquet_row_group_has_sorting_columns(parquet_out, 1) == false,
    "unexpected Parquet row group sorting columns")
  local chunks = polars.parquet_column_chunks(parquet_out, 1)
  check(#chunks == footer.num_columns, "unexpected Parquet column chunks")
  check(polars.parquet_column_chunk_num_values(parquet_out, 1, 1) >= 1,
    "unexpected Parquet column chunk values")
  check(polars.parquet_column_chunk_compressed_bytes(parquet_out, 1, 1) >= 0,
    "unexpected Parquet column chunk compressed bytes")
  check(polars.parquet_column_chunk_uncompressed_bytes(parquet_out, 1, 1) >= 0,
    "unexpected Parquet column chunk uncompressed bytes")
  check(polars.parquet_column_chunk_offset(parquet_out, 1, 1) > 0,
    "unexpected Parquet column chunk offset")
  check(polars.parquet_column_chunk_has_index_page(parquet_out, 1, 1) == false,
    "unexpected Parquet column chunk index page")
  check(polars.parquet_column_chunk_index_offset(parquet_out, 1, 1) ==
    polars.null, "unexpected Parquet column chunk index offset")
  check(polars.parquet_column_chunk_has_dictionary_page(parquet_out, 1, 1) ==
    true, "unexpected Parquet column chunk dictionary page")
  check(polars.parquet_column_chunk_dictionary_offset(parquet_out, 1, 1) > 0,
    "unexpected Parquet column chunk dictionary offset")
  check(polars.parquet_column_chunk_bloom_filter_offset(parquet_out, 1, 1) ==
    polars.null, "unexpected Parquet column chunk bloom filter")
  check(type(polars.parquet_column_chunk_compression(parquet_out, 1, 1)) ==
    "string", "unexpected Parquet column chunk compression")
  check(polars.parquet_column_chunk_has_bloom_filter(parquet_out, 1, 1) ==
    false, "unexpected Parquet column chunk bloom filter presence")
  check(polars.parquet_column_chunk_bloom_filter_length(parquet_out, 1, 1) ==
    polars.null, "unexpected Parquet column chunk bloom filter length")
  check(polars.parquet_column_chunk_offset_index_offset(parquet_out, 1, 1) > 0,
    "unexpected Parquet column chunk offset index")
  check(polars.parquet_column_chunk_column_index_offset(parquet_out, 1, 1) > 0,
    "unexpected Parquet column chunk column index")
  check(polars.parquet_column_chunk_has_offset_index(parquet_out, 1, 1) == true,
    "unexpected Parquet column chunk offset index presence")
  check(polars.parquet_column_chunk_offset_index_length(parquet_out, 1, 1) > 0,
    "unexpected Parquet column chunk offset index length")
  check(polars.parquet_column_chunk_column_index_length(parquet_out, 1, 1) > 0,
    "unexpected Parquet column chunk column index length")
  check(polars.parquet_column_chunk_byte_range_start(parquet_out, 1, 1) <
    polars.parquet_column_chunk_byte_range_end(parquet_out, 1, 1),
    "unexpected Parquet column chunk byte range")
  check(polars.parquet_column_chunk_has_statistics(parquet_out, 1, 1) == true,
    "unexpected Parquet column chunk statistics")
  check(polars.parquet_column_chunk_null_count(parquet_out, 1, 1) == 0,
    "unexpected Parquet column chunk null count")
  check(polars.parquet_column_chunk_has_min_max(parquet_out, 1, 1) == true,
    "unexpected Parquet column chunk min/max")
  local statistics = polars.parquet_column_chunk_statistics(parquet_out, 1, 1)
  check(statistics.has_statistics == true and statistics.null_count == 0,
    "unexpected Parquet column chunk statistics table")
end
local bad_compression = pcall(function()
  writer:write_parquet(parquet_out, { compression = "lzo" })
end)
check(bad_compression == false, "invalid Parquet compression accepted")
os.remove(parquet_out)

writer:close()
os.remove(written)

io.write("install smoke: ok\n")
