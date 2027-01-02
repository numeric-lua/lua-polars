## Unreleased

### Added

- five grouped null helpers:
  - `df:group_count_null(keys, column [, name])` and
    `df:group_has_null(keys, column [, name])`;
  - `df:group_count_not_null(keys, column [, name])` and
    `df:group_has_not_null(keys, column [, name])`;
  - `df:group_count_null_or_empty_string(keys, column [, name])`;
- these additions support any column dtype for null predicates, reuse grouped
  validation, add no C ABI symbols, and preserve every earlier default;
- validation covers unknown columns, numeric columns where `str` is required,
  colliding output names, and closed frames;
- `./scripts/test.sh` passes 715 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped null/empty and whitespace complement helpers:
  - `df:group_has_null_or_empty_string(keys, column [, name])`;
  - `df:group_count_not_null_or_empty_string(keys, column [, name])` and
    `df:group_has_not_null_or_empty_string(keys, column [, name])`;
  - `df:group_count_not_whitespace(keys, column [, name])` and
    `df:group_has_not_whitespace(keys, column [, name])`;
- these additions reuse grouped validation and SQL emptiness/whitespace
  predicates, add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 717 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped negative character-class helpers:
  - `df:group_count_not_letter(keys, column [, name])` and
    `df:group_has_not_letter(keys, column [, name])`;
  - `df:group_count_not_alphanumeric(keys, column [, name])` and
    `df:group_has_not_alphanumeric(keys, column [, name])`;
  - `df:group_has_not_punctuation(keys, column [, name])`;
- these additions reuse grouped validation and POSIX/ASCII regex classes, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 719 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped negative character-class helpers:
  - `df:group_count_not_punctuation(keys, column [, name])`;
  - `df:group_count_not_digit(keys, column [, name])` and
    `df:group_has_not_digit(keys, column [, name])`;
  - `df:group_count_not_uppercase(keys, column [, name])` and
    `df:group_has_not_uppercase(keys, column [, name])`;
- these additions reuse grouped validation and POSIX/ASCII regex classes, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 721 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped character-class negative helpers:
  - `df:group_count_not_lowercase(keys, column [, name])` and
    `df:group_has_not_lowercase(keys, column [, name])`;
  - `df:group_count_not_control(keys, column [, name])` and
    `df:group_has_not_control(keys, column [, name])`;
  - `df:group_has_not_space(keys, column [, name])`;
- these additions reuse grouped validation and POSIX/ASCII regex classes, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 723 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped whitespace character negative helpers:
  - `df:group_count_not_space(keys, column [, name])`;
  - `df:group_count_not_tab(keys, column [, name])` and
    `df:group_has_not_tab(keys, column [, name])`;
  - `df:group_count_not_newline(keys, column [, name])` and
    `df:group_has_not_newline(keys, column [, name])`;
- these additions reuse grouped validation and `STRPOS`, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 725 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped carriage-return and ignore-case literal helpers:
  - `df:group_count_not_carriage_return(keys, column [, name])` and
    `df:group_has_not_carriage_return(keys, column [, name])`;
  - `df:group_count_contains_ignore_case(keys, column, needle [, name])` and
    `df:group_has_contains_ignore_case(keys, column, needle [, name])`;
  - `df:group_count_starts_with_ignore_case(keys, column, prefix [, name])`;
- these additions reuse grouped validation and SQL `STRPOS(LOWER(...))`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty literals, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 727 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped ignore-case and negative affix helpers:
  - `df:group_has_starts_with_ignore_case(keys, column, prefix [, name])`;
  - `df:group_count_ends_with_ignore_case(keys, column, suffix [, name])` and
    `df:group_has_ends_with_ignore_case(keys, column, suffix [, name])`;
  - `df:group_count_not_starts_with(keys, column, prefix [, name])` and
    `df:group_has_not_starts_with(keys, column, prefix [, name])`;
- these additions reuse grouped validation and `STARTS_WITH`/`ENDS_WITH`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty affixes, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 729 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped negative prefix/suffix single-pattern helpers:
  - `df:group_count_not_ends_with(keys, column, suffix [, name])` and
    `df:group_has_not_ends_with(keys, column, suffix [, name])`;
  - `df:group_count_not_starts_with_ignore_case(keys, column, prefix [, name])`
    and
    `df:group_has_not_starts_with_ignore_case(keys, column, prefix [, name])`;
  - `df:group_count_not_ends_with_ignore_case(keys, column, suffix [, name])`;
- these additions reuse grouped validation and `STARTS_WITH`/`ENDS_WITH`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty affixes, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 731 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped negative contains and suffix ignore-case helpers:
  - `df:group_has_not_ends_with_ignore_case(keys, column, suffix [, name])`;
  - `df:group_count_not_contains(keys, column, needle [, name])` and
    `df:group_has_not_contains(keys, column, needle [, name])`;
  - `df:group_count_not_contains_ignore_case(keys, column, needle [, name])`
    and
    `df:group_has_not_contains_ignore_case(keys, column, needle [, name])`;
- these additions reuse grouped validation and `STRPOS(LOWER(...))`/`ENDS_WITH`,
  add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty literals, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 733 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped string-length statistics:
  - `df:group_min_length(keys, column [, name])` and
    `df:group_max_length(keys, column [, name])`;
  - `df:group_sum_length(keys, column [, name])` and
    `df:group_avg_length(keys, column [, name])`;
  - `df:group_count_distinct_length(keys, column [, name])`;
- these additions reuse grouped validation and SQL `LENGTH` aggregates, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 735 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string-length threshold helpers:
  - `df:filter_length_eq(column, length)`,
    `df:filter_length_gt(column, length)`, and
    `df:filter_length_lt(column, length)`;
  - `df:filter_length_between(column, min_length, max_length)`;
  - `df:count_length_between(column, min_length, max_length)`;
- these additions reuse string filtering/counting and SQL `LENGTH`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, negative/fractional lengths, inverted
  bounds, and closed frames;
- `./scripts/test.sh` passes 737 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional string-length threshold helpers:
  - `df:filter_length_gte(column, length)` and
    `df:filter_length_lte(column, length)`;
  - `df:count_length_eq(column, length)`,
    `df:count_length_gt(column, length)`, and
    `df:count_length_lt(column, length)`;
- these additions reuse string filtering/counting and SQL `LENGTH`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, negative/fractional lengths, and closed
  frames;
- `./scripts/test.sh` passes 739 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string-length complement helpers:
  - `df:count_length_gte(column, length)` and
    `df:count_length_lte(column, length)`;
  - `df:filter_length_not_eq(column, length)`;
  - `df:filter_length_not_between(column, min_length, max_length)`;
  - `df:count_length_not_between(column, min_length, max_length)`;
- these additions reuse string filtering/counting and SQL `LENGTH`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, negative lengths, inverted bounds, and
  closed frames;
- `./scripts/test.sh` passes 741 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string-length marker helpers:
  - `df:is_length_eq(column, length [, name])`;
  - `df:is_length_gt(column, length [, name])` and
    `df:is_length_lt(column, length [, name])`;
  - `df:is_length_gte(column, length [, name])` and
    `df:is_length_lte(column, length [, name])`;
- these additions reuse string marker validation and SQL `LENGTH`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, negative lengths, colliding marker
  names, and closed frames;
- `./scripts/test.sh` passes 743 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional string-length markers and presence checks:
  - `df:is_length_not_eq(column, length [, name])`;
  - `df:is_length_between(column, min_length, max_length [, name])` and
    `df:is_length_not_between(column, min_length, max_length [, name])`;
  - `df:has_length_eq(column, length)` and
    `df:has_length_gt(column, length)`;
- these additions reuse string marker/count validation and SQL `LENGTH`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, negative lengths, inverted bounds,
  colliding marker names, and closed frames;
- `./scripts/test.sh` passes 745 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional string-length presence checks:
  - `df:has_length_lt(column, length)`;
  - `df:has_length_gte(column, length)` and
    `df:has_length_lte(column, length)`;
  - `df:has_length_between(column, min_length, max_length)` and
    `df:has_length_not_between(column, min_length, max_length)`;
- these additions reuse string count validation and SQL `LENGTH`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, negative lengths, inverted bounds, and
  closed frames;
- `./scripts/test.sh` passes 747 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five literal wrapper helpers:
  - `df:square_bracket(column [, name])`;
  - `df:brace_str(column [, name])` and
    `df:angle_bracket(column [, name])`;
  - `df:double_quote_str(column [, name])` and
    `df:backtick_str(column [, name])`;
- these additions reuse string expression appending and SQL `CONCAT`, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 749 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional literal wrapper helpers:
  - `df:equals_signs(column [, name])`;
  - `df:pipe_str(column [, name])`;
  - `df:slash_str(column [, name])`;
  - `df:tilde_str(column [, name])`;
  - `df:asterisk_str(column [, name])`;
- these additions reuse `surround_str`, add no C ABI symbols, and preserve every
  earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 751 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five character-position and drop helpers:
  - `df:second_char(column [, name])`;
  - `df:middle_char(column [, name])`;
  - `df:penultimate_char(column [, name])`;
  - `df:drop_left(column, count [, name])` and
    `df:drop_right(column, count [, name])`;
- these additions reuse string validation and SQL `SUBSTR`/`LEFT`/`LENGTH`, add
  no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, negative counts, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 753 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five whitespace edge helpers:
  - `df:is_trimmed(column [, name])`;
  - `df:has_leading_whitespace(column [, name])` and
    `df:has_trailing_whitespace(column [, name])`;
  - `df:count_has_leading_whitespace(column)` and
    `df:count_has_trailing_whitespace(column)`;
- these additions reuse string marker/count validation and `TRIM`/`LTRIM`/`RTRIM`,
  add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 755 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five whitespace complement helpers:
  - `df:has_not_leading_whitespace(column [, name])` and
    `df:has_not_trailing_whitespace(column [, name])`;
  - `df:count_not_has_leading_whitespace(column)` and
    `df:count_not_has_trailing_whitespace(column)`;
  - `df:filter_is_trimmed(column)`;
- these additions reuse string marker/count/filter validation and
  `TRIM`/`LTRIM`/`RTRIM`, add no C ABI symbols, and preserve every earlier
  default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 757 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five whitespace edge filter and marker helpers:
  - `df:filter_has_leading_whitespace(column)` and
    `df:filter_has_trailing_whitespace(column)`;
  - `df:filter_not_has_leading_whitespace(column)` and
    `df:filter_not_has_trailing_whitespace(column)`;
  - `df:has_edge_whitespace(column [, name])`;
- these additions reuse string filter/marker validation and
  `TRIM`/`LTRIM`/`RTRIM`, add no C ABI symbols, and preserve every earlier
  default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 759 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five edge whitespace complement helpers:
  - `df:count_edge_whitespace(column)`;
  - `df:has_not_edge_whitespace(column [, name])`;
  - `df:count_not_has_edge_whitespace(column)`;
  - `df:filter_has_edge_whitespace(column)` and
    `df:filter_not_has_edge_whitespace(column)`;
- these additions reuse string marker/count/filter validation and `TRIM`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 761 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped edge whitespace helpers:
  - `df:group_count_edge_whitespace(keys, column [, name])` and
    `df:group_has_edge_whitespace(keys, column [, name])`;
  - `df:group_count_not_edge_whitespace(keys, column [, name])` and
    `df:group_has_not_edge_whitespace(keys, column [, name])`;
  - `df:group_has_leading_whitespace(keys, column [, name])`;
- these additions reuse grouped validation and `TRIM`/`LTRIM`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 763 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped leading/trailing whitespace helpers:
  - `df:group_has_not_leading_whitespace(keys, column [, name])`;
  - `df:group_count_has_leading_whitespace(keys, column [, name])` and
    `df:group_count_not_has_leading_whitespace(keys, column [, name])`;
  - `df:group_has_trailing_whitespace(keys, column [, name])` and
    `df:group_count_has_trailing_whitespace(keys, column [, name])`;
- these additions reuse grouped validation and `LTRIM`/`RTRIM`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 765 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped trailing whitespace and length helpers:
  - `df:group_has_not_trailing_whitespace(keys, column [, name])`;
  - `df:group_count_not_has_trailing_whitespace(keys, column [, name])`;
  - `df:group_count_length_eq(keys, column, length [, name])` and
    `df:group_has_length_eq(keys, column, length [, name])`;
  - `df:group_count_length_gt(keys, column, length [, name])`;
- these additions reuse grouped validation and `RTRIM`/`LENGTH`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, negative lengths, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 767 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five remaining grouped length helpers:
  - `df:group_count_length_lt(keys, column, length [, name])`;
  - `df:group_has_length_gt(keys, column, length [, name])` and
    `df:group_has_length_lt(keys, column, length [, name])`;
  - `df:group_count_length_between(keys, column, min_length, max_length [, name])`
    and
    `df:group_has_length_between(keys, column, min_length, max_length [, name])`;
- these additions reuse grouped validation and `LENGTH`, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, negative lengths, inverted bounds,
  colliding output names, and closed frames;
- `./scripts/test.sh` passes 769 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped length gte/lte complement helpers:
  - `df:group_count_length_gte(keys, column, length [, name])` and
    `df:group_count_length_lte(keys, column, length [, name])`;
  - `df:group_has_length_gte(keys, column, length [, name])` and
    `df:group_has_length_lte(keys, column, length [, name])`;
  - `df:group_count_length_not_between(keys, column, min_length, max_length [, name])`;
- these additions reuse grouped validation and `LENGTH`, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, negative lengths, inverted bounds,
  colliding output names, and closed frames;
- `./scripts/test.sh` passes 771 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five empty-string and grouped length helpers:
  - `df:filter_empty_string(column)` and
    `df:filter_not_empty_string(column)`;
  - `df:count_not_empty_string(column)` and
    `df:has_not_empty_string(column)`;
  - `df:group_has_length_not_between(keys, column, min_length, max_length [, name])`;
- these additions reuse string filter/count validation and `LENGTH`, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, inverted bounds, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 773 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five whitespace, carriage-return, and equality filters:
  - `df:filter_has_whitespace(column)` and
    `df:filter_not_has_whitespace(column)`;
  - `df:filter_has_carriage_return(column)` and
    `df:filter_not_has_carriage_return(column)`;
  - `df:filter_equals_ignore_case(column, value)`;
- these additions reuse string filter validation and SQL `REGEXP_LIKE`/`STRPOS`/
  `LOWER`, add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, non-string values, and closed frames;
- `./scripts/test.sh` passes 775 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive equality helpers:
  - `df:filter_not_equals_ignore_case(column, value)`;
  - `df:count_equals_ignore_case(column, value)` and
    `df:count_not_equals_ignore_case(column, value)`;
  - `df:has_equals_ignore_case(column, value)` and
    `df:has_not_equals_ignore_case(column, value)`;
- these additions reuse string filter/count validation and `LOWER`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, non-string values, and closed frames;
- `./scripts/test.sh` passes 777 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-sensitive equality helpers:
  - `df:filter_equals(column, value)` and
    `df:filter_not_equals(column, value)`;
  - `df:count_equals(column, value)` and
    `df:count_not_equals(column, value)`;
  - `df:has_equals(column, value)`;
- these additions reuse string filter/count validation and SQL equality, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, non-string values, and closed frames;
- `./scripts/test.sh` passes 779 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative contains and ignore-case affix helpers:
  - `df:has_not_equals(column, value)` and
    `df:has_not_contains(column, needle)`;
  - `df:filter_not_contains_ignore_case(column, needle)`;
  - `df:filter_not_starts_with_ignore_case(column, prefix)` and
    `df:filter_not_ends_with_ignore_case(column, suffix)`;
- these additions reuse string filter/count validation and SQL case folding, add
  no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, non-string/empty literals, and closed
  frames;
- `./scripts/test.sh` passes 781 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five remaining scalar LIKE helpers:
  - `df:count_like(column, pattern)`;
  - `df:filter_like_ignore_case(column, pattern)` and
    `df:filter_not_like_ignore_case(column, pattern)`;
  - `df:has_not_like(column, pattern)` and
    `df:has_not_like_any(column, values)`;
- these additions reuse string filter/count validation and SQL `LIKE`/`ILIKE`,
  add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, non-string patterns, empty pattern
  lists, and closed frames;
- `./scripts/test.sh` passes 783 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five remaining scalar equality helpers:
  - `df:filter_not_eq(column, value)`;
  - `df:count_eq(column, value)` and `df:count_not_eq(column, value)`;
  - `df:has_eq(column, value)` and `df:has_not_eq(column, value)`;
- these additions reuse string filter/count validation and SQL equality, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, non-string values, and closed frames;
- `./scripts/test.sh` passes 785 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative regular-expression helpers:
  - `df:has_not_regex(column, pattern)`;
  - `df:count_not_regex_any(column, patterns)` and
    `df:has_not_regex_any(column, patterns)`;
  - `df:count_not_regex_all(column, patterns)` and
    `df:has_not_regex_all(column, patterns)`;
- these additions reuse string filter/count validation and `REGEXP_LIKE`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty pattern lists, and closed frames;
- `./scripts/test.sh` passes 787 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative regex ignore-case and LIKE-any count helpers:
  - `df:count_not_regex_any_ignore_case(column, patterns)` and
    `df:has_not_regex_any_ignore_case(column, patterns)`;
  - `df:count_not_regex_all_ignore_case(column, patterns)` and
    `df:has_not_regex_all_ignore_case(column, patterns)`;
  - `df:count_not_like_any(column, values)`;
- these additions reuse string filter/count validation and case-folded
  `REGEXP_LIKE`/`LIKE`, add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty pattern lists, and closed frames;
- `./scripts/test.sh` passes 789 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five column equality count and presence helpers:
  - `df:count_eq_column(left, right)` and `df:has_eq_column(left, right)`;
  - `df:count_ne_column(left, right)` and `df:has_ne_column(left, right)`;
  - `df:count_eq_column_ignore_case(left, right)`;
- these additions reuse column-comparison filters, add no C ABI symbols, and
  preserve every earlier default;
- validation covers unknown/empty columns, non-string columns for case-folded
  comparisons, and closed frames;
- `./scripts/test.sh` passes 791 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five remaining column comparison helpers:
  - `df:count_ne_column_ignore_case(left, right)` and
    `df:has_ne_column_ignore_case(left, right)`;
  - `df:count_less_column(left, right)` and
    `df:has_less_column(left, right)`;
  - `df:count_less_equal_column(left, right)`;
- these additions reuse column-comparison filters, add no C ABI symbols, and
  preserve every earlier default;
- validation covers unknown/empty columns, non-string columns for case-folded
  comparisons, and closed frames;
- `./scripts/test.sh` passes 793 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five final column comparison helpers:
  - `df:has_less_equal_column(left, right)`;
  - `df:count_greater_column(left, right)` and
    `df:has_greater_column(left, right)`;
  - `df:count_greater_equal_column(left, right)` and
    `df:has_greater_equal_column(left, right)`;
- these additions reuse column-comparison filters, add no C ABI symbols, and
  preserve every earlier default;
- validation covers unknown/empty columns, incompatible types, and closed
  frames;
- `./scripts/test.sh` passes 795 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five remaining ignore-case column comparison helpers:
  - `df:filter_greater_equal_column_ignore_case(left, right)`;
  - `df:count_less_column_ignore_case(left, right)` and
    `df:has_less_column_ignore_case(left, right)`;
  - `df:count_less_equal_column_ignore_case(left, right)` and
    `df:has_less_equal_column_ignore_case(left, right)`;
- these additions reuse column-comparison filters and case folding, add no C ABI
  symbols, and preserve every earlier default;
- validation covers unknown columns, non-string columns, and closed frames;
- `./scripts/test.sh` passes 797 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five final ignore-case column comparison helpers:
  - `df:has_eq_column_ignore_case(left, right)`;
  - `df:count_greater_column_ignore_case(left, right)` and
    `df:has_greater_column_ignore_case(left, right)`;
  - `df:count_greater_equal_column_ignore_case(left, right)` and
    `df:has_greater_equal_column_ignore_case(left, right)`;
- these additions reuse column-comparison filters and case folding, add no C ABI
  symbols, and preserve every earlier default;
- validation covers unknown columns, non-string columns, and closed frames;
- `./scripts/test.sh` passes 799 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five between-columns count and presence helpers:
  - `df:count_between_columns(column, lower, upper)` and
    `df:has_between_columns(column, lower, upper)`;
  - `df:filter_not_between_columns(column, lower, upper)`;
  - `df:count_not_between_columns(column, lower, upper)` and
    `df:has_not_between_columns(column, lower, upper)`;
- these additions reuse numeric column validation and SQL `BETWEEN`, add no C
  ABI symbols, and preserve every earlier default;
- validation covers unknown/non-numeric columns and closed frames;
- `./scripts/test.sh` passes 801 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five remaining scalar between helpers:
  - `df:has_between(column, lower, upper)`;
  - `df:filter_not_between(column, lower, upper)`;
  - `df:count_not_between(column, lower, upper)` and
    `df:has_not_between(column, lower, upper)`;
  - `df:not_between(column, lower, upper [, name])`;
- these additions reuse scalar range validation and SQL `BETWEEN`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-numeric columns, inverted bounds, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 803 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.

## [0.29.0] — 2026-12-26

### Added

- five regex any-list helpers:
  - `df:regex_any(column, patterns [, name])`;
  - `df:filter_regex_any(column, patterns)` and
    `df:filter_not_regex_any(column, patterns)`;
  - `df:count_regex_any(column, patterns)`;
  - `df:has_regex_any(column, patterns)`;
- these additions reuse any-list regex projections, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, empty pattern lists, colliding marker
  names, and closed frames;
- `./scripts/test.sh` passes 659 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five regex all-list helpers:
  - `df:regex_all(column, patterns [, name])`;
  - `df:filter_regex_all(column, patterns)` and
    `df:filter_not_regex_all(column, patterns)`;
  - `df:count_regex_all(column, patterns)`;
  - `df:has_regex_all(column, patterns)`;
- these additions reuse `REGEXP_LIKE` conjunctions, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, empty pattern lists, colliding marker
  names, and closed frames;
- `./scripts/test.sh` passes 661 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive regex any-list helpers:
  - `df:regex_any_ignore_case(column, patterns [, name])`;
  - `df:filter_regex_any_ignore_case(column, patterns)` and
    `df:filter_not_regex_any_ignore_case(column, patterns)`;
  - `df:count_regex_any_ignore_case(column, patterns)`;
  - `df:has_regex_any_ignore_case(column, patterns)`;
- these additions reuse any-list regex projections and SQL case folding, add
  no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty pattern lists, colliding marker
  names, and closed frames;
- `./scripts/test.sh` passes 663 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive regex all-list helpers:
  - `df:regex_all_ignore_case(column, patterns [, name])`;
  - `df:filter_regex_all_ignore_case(column, patterns)` and
    `df:filter_not_regex_all_ignore_case(column, patterns)`;
  - `df:count_regex_all_ignore_case(column, patterns)`;
  - `df:has_regex_all_ignore_case(column, patterns)`;
- these additions reuse regex conjunction projections and SQL case folding, add
  no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty pattern lists, colliding marker
  names, and closed frames;
- `./scripts/test.sh` passes 665 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive scalar regex helpers:
  - `df:regex_match_ignore_case(column, pattern [, name])` and
    `df:not_regex_match_ignore_case(column, pattern [, name])`;
  - `df:filter_regex_ignore_case(column, pattern)` and
    `df:filter_not_regex_ignore_case(column, pattern)`;
  - `df:count_regex_ignore_case(column, pattern)`;
- these additions reuse scalar regex projections and SQL case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty patterns, colliding marker names,
  and closed frames;
- `./scripts/test.sh` passes 667 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped regex helpers:
  - `df:group_count_regex_ignore_case(keys, column, pattern [, name])`;
  - `df:group_has_regex_ignore_case(keys, column, pattern [, name])`;
  - `df:group_count_not_regex(keys, column, pattern [, name])`;
  - `df:group_count_not_regex_ignore_case(keys, column, pattern [, name])`;
  - `df:group_has_not_regex(keys, column, pattern [, name])`;
- these additions reuse grouped literal validation and regular expressions, add
  no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty patterns, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 669 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped regex any-list and ignore-case helpers:
  - `df:group_has_not_regex_ignore_case(keys, column, pattern [, name])`;
  - `df:group_count_regex_any(keys, column, patterns [, name])` and
    `df:group_has_regex_any(keys, column, patterns [, name])`;
  - `df:group_count_not_regex_any(keys, column, patterns [, name])` and
    `df:group_has_not_regex_any(keys, column, patterns [, name])`;
- these additions reuse grouped regex validation and SQL conjunctions, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty patterns/lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 671 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped case-insensitive regex any-list helpers and grouped all-list
  count:
  - `df:group_count_regex_any_ignore_case(keys, column, patterns [, name])`
    and `df:group_has_regex_any_ignore_case(keys, column, patterns [, name])`;
  - `df:group_count_not_regex_any_ignore_case(keys, column, patterns [, name])`
    and
    `df:group_has_not_regex_any_ignore_case(keys, column, patterns [, name])`;
  - `df:group_count_regex_all(keys, column, patterns [, name])`;
- these additions reuse grouped regex validation and SQL conjunctions, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty pattern lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 673 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped regex all-list helpers:
  - `df:group_has_regex_all(keys, column, patterns [, name])`;
  - `df:group_count_not_regex_all(keys, column, patterns [, name])` and
    `df:group_has_not_regex_all(keys, column, patterns [, name])`;
  - `df:group_count_regex_all_ignore_case(keys, column, patterns [, name])`
    and `df:group_has_regex_all_ignore_case(keys, column, patterns [, name])`;
- these additions reuse grouped regex validation and SQL conjunctions, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty pattern lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 675 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five remaining negative and grouped regex helpers:
  - `df:count_not_regex_ignore_case(column, pattern)`;
  - `df:has_regex_match_ignore_case(column, pattern)` and
    `df:has_not_regex_ignore_case(column, pattern)`;
  - `df:group_count_not_regex_all_ignore_case(keys, column, patterns [, name])`
    and
    `df:group_has_not_regex_all_ignore_case(keys, column, patterns [, name])`;
- these additions reuse regex validation and SQL case folding, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty patterns/lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 677 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped literal-list helpers:
  - `df:group_count_contains_any(keys, column, values [, name])` and
    `df:group_has_contains_any(keys, column, values [, name])`;
  - `df:group_count_contains_all(keys, column, values [, name])` and
    `df:group_has_contains_all(keys, column, values [, name])`;
  - `df:group_count_not_contains_any(keys, column, values [, name])`;
- these additions reuse grouped literal validation and `STRPOS`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 679 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped negative and ignore-case literal helpers:
  - `df:group_has_not_contains_any(keys, column, values [, name])`;
  - `df:group_count_not_contains_all(keys, column, values [, name])` and
    `df:group_has_not_contains_all(keys, column, values [, name])`;
  - `df:group_count_contains_any_ignore_case(keys, column, values [, name])`
    and `df:group_has_contains_any_ignore_case(keys, column, values [, name])`;
- these additions reuse grouped validation and `STRPOS`, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 681 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped ignore-case literal-list helpers:
  - `df:group_count_contains_all_ignore_case(keys, column, values [, name])`
    and `df:group_has_contains_all_ignore_case(keys, column, values [, name])`;
  - `df:group_count_not_contains_any_ignore_case(keys, column, values [, name])`
    and
    `df:group_has_not_contains_any_ignore_case(keys, column, values [, name])`;
  - `df:group_count_not_contains_all_ignore_case(keys, column, values [, name])`;
- these additions reuse grouped validation and `STRPOS(LOWER(...))`, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 683 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped prefix/suffix and literal helper:
  - `df:group_has_not_contains_all_ignore_case(keys, column, values [, name])`;
  - `df:group_count_starts_with_any(keys, column, values [, name])` and
    `df:group_has_starts_with_any(keys, column, values [, name])`;
  - `df:group_count_ends_with_any(keys, column, values [, name])` and
    `df:group_has_ends_with_any(keys, column, values [, name])`;
- these additions reuse grouped validation and `STARTS_WITH`/`ENDS_WITH`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 685 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped ignore-case and negative prefix/suffix helpers:
  - `df:group_count_starts_with_any_ignore_case(keys, column, values [, name])`
    and `df:group_has_starts_with_any_ignore_case(keys, column, values [, name])`;
  - `df:group_count_ends_with_any_ignore_case(keys, column, values [, name])`
    and `df:group_has_ends_with_any_ignore_case(keys, column, values [, name])`;
  - `df:group_has_not_starts_with_any(keys, column, values [, name])`;
- these additions reuse grouped validation and `STARTS_WITH`/`ENDS_WITH`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 687 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped negative prefix/suffix helpers:
  - `df:group_count_not_starts_with_any(keys, column, values [, name])`;
  - `df:group_has_not_starts_with_any_ignore_case(keys, column, values [, name])`;
  - `df:group_count_not_ends_with_any(keys, column, values [, name])` and
    `df:group_has_not_ends_with_any(keys, column, values [, name])`;
  - `df:group_count_not_ends_with_any_ignore_case(keys, column, values [, name])`;
- these additions reuse grouped validation and `STARTS_WITH`/`ENDS_WITH`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 689 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped prefix/suffix all-list helpers:
  - `df:group_count_starts_with_all(keys, column, values [, name])` and
    `df:group_has_starts_with_all(keys, column, values [, name])`;
  - `df:group_count_ends_with_all(keys, column, values [, name])` and
    `df:group_has_ends_with_all(keys, column, values [, name])`;
  - `df:group_has_not_ends_with_any_ignore_case(keys, column, values [, name])`;
- these additions reuse grouped validation and `STARTS_WITH`/`ENDS_WITH`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 691 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped ignore-case prefix/suffix all-list helpers and count:
  - `df:group_count_starts_with_all_ignore_case(keys, column, values [, name])`
    and
    `df:group_has_starts_with_all_ignore_case(keys, column, values [, name])`;
  - `df:group_count_ends_with_all_ignore_case(keys, column, values [, name])`
    and `df:group_has_ends_with_all_ignore_case(keys, column, values [, name])`;
  - `df:group_count_not_starts_with_any_ignore_case(keys, column, values [, name])`;
- these additions reuse grouped validation and `STARTS_WITH`/`ENDS_WITH`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 693 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped not-all prefix/suffix helpers:
  - `df:group_count_not_starts_with_all(keys, column, values [, name])` and
    `df:group_has_not_starts_with_all(keys, column, values [, name])`;
  - `df:group_count_not_ends_with_all(keys, column, values [, name])` and
    `df:group_has_not_ends_with_all(keys, column, values [, name])`;
  - `df:group_count_not_ends_with_all_ignore_case(keys, column, values [, name])`;
- these additions reuse grouped validation and `STARTS_WITH`/`ENDS_WITH`, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 695 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped not-all ignore-case and LIKE helpers:
  - `df:group_count_not_starts_with_all_ignore_case(keys, column, values [, name])`
    and
    `df:group_has_not_starts_with_all_ignore_case(keys, column, values [, name])`;
  - `df:group_has_not_ends_with_all_ignore_case(keys, column, values [, name])`;
  - `df:group_count_like_any(keys, column, patterns [, name])` and
    `df:group_has_like_any(keys, column, patterns [, name])`;
- these additions reuse grouped validation and SQL predicates, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty pattern lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 697 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped LIKE helpers:
  - `df:group_count_like_any_ignore_case(keys, column, patterns [, name])` and
    `df:group_has_like_any_ignore_case(keys, column, patterns [, name])`;
  - `df:group_count_not_like_any(keys, column, patterns [, name])` and
    `df:group_has_not_like_any(keys, column, patterns [, name])`;
  - `df:group_count_like_all(keys, column, patterns [, name])`;
- these additions reuse grouped validation and SQL `LIKE`/`ILIKE`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty pattern lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 699 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped LIKE all-list helpers:
  - `df:group_has_like_all(keys, column, patterns [, name])`;
  - `df:group_count_not_like_all(keys, column, patterns [, name])` and
    `df:group_has_not_like_all(keys, column, patterns [, name])`;
  - `df:group_count_like_all_ignore_case(keys, column, patterns [, name])` and
    `df:group_has_like_all_ignore_case(keys, column, patterns [, name])`;
- these additions reuse grouped validation and SQL `LIKE`/`ILIKE`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty pattern lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 701 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped LIKE and negative ignore-case helpers:
  - `df:group_count_like(keys, column, pattern [, name])` and
    `df:group_has_like(keys, column, pattern [, name])`;
  - `df:group_count_not_like_all_ignore_case(keys, column, patterns [, name])`
    and
    `df:group_has_not_like_all_ignore_case(keys, column, patterns [, name])`;
  - `df:group_has_not_like_any_ignore_case(keys, column, patterns [, name])`;
- these additions reuse grouped validation and SQL `LIKE`/`ILIKE`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty patterns/lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 703 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped LIKE single-pattern variants:
  - `df:group_count_like_ignore_case(keys, column, pattern [, name])` and
    `df:group_has_like_ignore_case(keys, column, pattern [, name])`;
  - `df:group_count_not_like(keys, column, pattern [, name])` and
    `df:group_has_not_like(keys, column, pattern [, name])`;
  - `df:group_count_not_like_any_ignore_case(keys, column, patterns [, name])`;
- these additions reuse grouped validation and SQL `LIKE`/`ILIKE`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty patterns/lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 705 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped LIKE and equality helpers:
  - `df:group_count_not_like_ignore_case(keys, column, pattern [, name])` and
    `df:group_has_not_like_ignore_case(keys, column, pattern [, name])`;
  - `df:group_count_equals(keys, column, value [, name])` and
    `df:group_has_equals(keys, column, value [, name])`;
  - `df:group_count_not_equals(keys, column, value [, name])`;
- these additions reuse grouped validation and SQL equality/`LIKE` predicates,
  add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty values, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 707 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped equality ignore-case helpers:
  - `df:group_has_not_equals(keys, column, value [, name])`;
  - `df:group_count_equals_ignore_case(keys, column, value [, name])` and
    `df:group_has_equals_ignore_case(keys, column, value [, name])`;
  - `df:group_count_not_equals_ignore_case(keys, column, value [, name])` and
    `df:group_has_not_equals_ignore_case(keys, column, value [, name])`;
- these additions reuse grouped validation and SQL equality/case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty values, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 709 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped equality list helpers:
  - `df:group_count_equals_any(keys, column, values [, name])` and
    `df:group_has_equals_any(keys, column, values [, name])`;
  - `df:group_count_equals_any_ignore_case(keys, column, values [, name])` and
    `df:group_has_equals_any_ignore_case(keys, column, values [, name])`;
  - `df:group_count_not_equals_any(keys, column, values [, name])`;
- these additions reuse grouped validation and SQL equality/case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 711 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped equality complement and non-empty helpers:
  - `df:group_has_not_equals_any(keys, column, values [, name])`;
  - `df:group_count_not_equals_any_ignore_case(keys, column, values [, name])`
    and
    `df:group_has_not_equals_any_ignore_case(keys, column, values [, name])`;
  - `df:group_count_not_empty_string(keys, column [, name])` and
    `df:group_has_not_empty_string(keys, column [, name])`;
- these additions reuse grouped validation and SQL emptiness/equality
  predicates, add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 713 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.

## [0.28.0] — 2026-12-23

### Added

- five grouped network/temporal presence additions:
  - `df:group_has_email(keys, column [, name])`;
  - `df:group_has_ipv4(keys, column [, name])` and
    `df:group_has_url(keys, column [, name])`;
  - `df:group_has_date_string(keys, column [, name])` and
    `df:group_has_time_string(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 437 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped datetime/case presence additions:
  - `df:group_has_datetime_string(keys, column [, name])`;
  - `df:group_has_uppercase(keys, column [, name])` and
    `df:group_has_lowercase(keys, column [, name])`;
  - `df:group_has_digit(keys, column [, name])` and
    `df:group_has_alpha(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 439 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped blank/alpha additions:
  - `df:group_count_empty_string(keys, column [, name])` and
    `df:group_count_whitespace(keys, column [, name])`;
  - `df:group_count_alpha(keys, column [, name])`;
  - `df:group_has_empty_string(keys, column [, name])` and
    `df:group_has_whitespace(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 441 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string naming/character-set markers:
  - `df:is_alnum(column [, name])` and
    `df:is_printable_ascii(column [, name])`;
  - `df:is_snake_case(column [, name])` and
    `df:is_kebab_case(column [, name])`;
  - `df:is_camel_case(column [, name])`;
- these additions reuse the existing SQL marker path, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 443 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string naming markers:
  - `df:is_pascal_case(column [, name])` and
    `df:is_upper_snake_case(column [, name])`;
  - `df:is_upper_kebab_case(column [, name])`;
  - `df:is_title_case(column [, name])` and
    `df:is_sentence_case(column [, name])`;
- these additions reuse the existing SQL marker path, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 445 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string naming filters:
  - `df:filter_alnum(column)` and `df:filter_snake_case(column)`;
  - `df:filter_kebab_case(column)`;
  - `df:filter_camel_case(column)` and `df:filter_pascal_case(column)`;
- these additions reuse `filter_regex`, add no C ABI symbols, and preserve
  every earlier default;
- validation covers non-string or unknown columns and closed frames;
- `./scripts/test.sh` passes 447 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional string naming filters:
  - `df:filter_printable_ascii(column)` and
    `df:filter_upper_snake_case(column)`;
  - `df:filter_upper_kebab_case(column)`;
  - `df:filter_title_case(column)` and `df:filter_sentence_case(column)`;
- these additions reuse `filter_regex`, add no C ABI symbols, and preserve
  every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 449 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped naming-count additions:
  - `df:group_count_alnum(keys, column [, name])` and
    `df:group_count_snake_case(keys, column [, name])`;
  - `df:group_count_kebab_case(keys, column [, name])`;
  - `df:group_count_camel_case(keys, column [, name])` and
    `df:group_count_pascal_case(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 451 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional grouped naming-count additions:
  - `df:group_count_printable_ascii(keys, column [, name])` and
    `df:group_count_upper_snake_case(keys, column [, name])`;
  - `df:group_count_upper_kebab_case(keys, column [, name])`;
  - `df:group_count_title_case(keys, column [, name])` and
    `df:group_count_sentence_case(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 453 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped naming-presence additions:
  - `df:group_has_alnum(keys, column [, name])` and
    `df:group_has_snake_case(keys, column [, name])`;
  - `df:group_has_kebab_case(keys, column [, name])`;
  - `df:group_has_camel_case(keys, column [, name])` and
    `df:group_has_pascal_case(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 455 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional grouped naming-presence additions:
  - `df:group_has_printable_ascii(keys, column [, name])` and
    `df:group_has_upper_snake_case(keys, column [, name])`;
  - `df:group_has_upper_kebab_case(keys, column [, name])`;
  - `df:group_has_title_case(keys, column [, name])` and
    `df:group_has_sentence_case(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 457 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five column-name transform additions:
  - `df:prefix_columns(prefix)` and `df:suffix_columns(suffix)`;
  - `df:strip_column_prefix(prefix)` and `df:strip_column_suffix(suffix)`;
  - `df:replace_column_names(old, new)`;
- these additions reuse the existing rename path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers empty arguments, empty results, duplicate names, and
  closed frames;
- `./scripts/test.sh` passes 459 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five column position helpers:
  - `df:has_column(column)` and `df:column_index(column)`;
  - `df:rename_column(old, new)`;
  - `df:move_column_to_front(column)` and
    `df:move_column_to_back(column)`;
- these additions reuse existing schema and select paths, add no C ABI
  symbols, and preserve every earlier default;
- validation covers empty or unknown names, rename collisions, and closed
  frames;
- `./scripts/test.sh` passes 461 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional column-ordering helpers:
  - `df:move_column_before(column, before)` and
    `df:move_column_after(column, after)`;
  - `df:swap_columns(left, right)`;
  - `df:keep_columns(columns)` and `df:reorder_columns(columns)`;
- these additions reuse the existing select path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers empty or unknown names, duplicate entries, incomplete
  permutations, and closed frames;
- `./scripts/test.sh` passes 463 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five column-affix helpers:
  - `df:columns_with_prefix(prefix)` and
    `df:columns_with_suffix(suffix)`;
  - `df:drop_columns_by_suffix(suffix)`;
  - `df:keep_columns_by_prefix(prefix)` and
    `df:keep_columns_by_suffix(suffix)`;
- these additions reuse existing selection paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers empty affixes, empty matches, frames left without columns,
  and closed frames;
- `./scripts/test.sh` passes 465 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five column substring/pattern helpers:
  - `df:columns_with_substring(text)` and
    `df:drop_columns_by_substring(text)`;
  - `df:keep_columns_by_substring(text)`;
  - `df:columns_with_regex(pattern)` and
    `df:keep_columns_by_regex(pattern)`;
- these additions reuse existing selection paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers empty values, invalid Lua patterns, empty matches, and
  closed frames;
- `./scripts/test.sh` passes 467 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five dtype metadata helpers:
  - `df:columns_with_dtype(kind)` and
    `df:count_columns_with_dtype(kind)`;
  - `df:has_dtype(kind)`;
  - `df:select_columns_with_dtype(kind)`;
  - `df:dtype_counts()`;
- these additions reuse the existing dtype selection path, add no C ABI
  symbols, and preserve every earlier default;
- validation covers empty dtype arguments and closed frames; unknown dtype
  strings match no columns;
- `./scripts/test.sh` passes 469 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five null-summary additions:
  - `df:total_null_count()` and `df:has_any_nulls()`;
  - `df:has_no_nulls()`;
  - `df:columns_with_nulls()` and `df:columns_without_nulls()`;
- these additions reuse `null_count`, add no C ABI symbols, and preserve every
  earlier default;
- validation covers closed frames;
- `./scripts/test.sh` passes 471 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five row-null additions:
  - `df:count_rows_with_nulls()` and `df:count_complete_rows()`;
  - `df:filter_rows_with_nulls()` and `df:filter_complete_rows()`;
  - `df:row_null_counts()`;
- these additions reuse the existing SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers closed frames;
- `./scripts/test.sh` passes 473 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five row-null index additions:
  - `df:row_null_count(index)`, `df:row_has_null(index)`, and
    `df:row_is_complete(index)`;
  - `df:first_null_row()` and `df:last_null_row()`;
- these additions reuse `row_null_counts`, add no C ABI symbols, and preserve
  every earlier default;
- validation covers non-integer or out-of-range 1-based indexes and closed
  frames;
- `./scripts/test.sh` passes 475 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five row completeness-index additions:
  - `df:first_complete_row()` and `df:last_complete_row()`;
  - `df:null_row_indices()` and `df:complete_row_indices()`;
  - `df:has_complete_rows()`;
- these additions reuse `row_null_counts`, add no C ABI symbols, and preserve
  every earlier default;
- validation covers closed frames;
- `./scripts/test.sh` passes 477 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five null-cell additions:
  - `df:null_cell_at(column, index)` and
    `df:null_columns_in_row(index)`;
  - `df:null_cell_indices()`;
  - `df:first_null_cell()` and `df:last_null_cell()`;
- these additions reuse existing table/value access, add no C ABI symbols,
  and preserve every earlier default;
- validation covers unknown columns, non-integer or out-of-range 1-based row
  indexes, and closed frames;
- `./scripts/test.sh` passes 479 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five cell completeness additions:
  - `df:complete_cell_count()`, `df:null_cell_fraction()`, and
    `df:complete_cell_fraction()`;
  - `df:null_positions_in_column(column)` and
    `df:complete_positions_in_column(column)`;
- these additions reuse existing table/value access, add no C ABI symbols,
  and preserve every earlier default;
- validation covers empty or unknown columns and closed frames;
- `./scripts/test.sh` passes 481 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five column-null position additions:
  - `df:column_null_count(column)` and
    `df:column_complete_count(column)`;
  - `df:first_null_position(column)` and
    `df:last_null_position(column)`;
  - `df:first_complete_position(column)`;
- these additions reuse the existing position helpers, add no C ABI symbols,
  and preserve every earlier default;
- validation covers empty or unknown columns and closed frames;
- `./scripts/test.sh` passes 483 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five column-completeness additions:
  - `df:last_complete_position(column)`;
  - `df:is_column_complete(column)` and `df:is_column_all_null(column)`;
  - `df:first_all_null_column()` and `df:last_all_null_column()`;
- these additions reuse existing null-position helpers, add no C ABI symbols,
  and preserve every earlier default;
- validation covers unknown columns and closed frames; empty columns are not
  considered all-null;
- `./scripts/test.sh` passes 485 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five selected-column row-null additions:
  - `df:filter_rows_with_nulls_in(columns)` and
    `df:filter_complete_rows_in(columns)`;
  - `df:count_rows_with_nulls_in(columns)` and
    `df:count_complete_rows_in(columns)`;
  - `df:row_null_counts_in(columns)`;
- these additions reuse the existing SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers empty or non-contiguous column lists, unknown columns, and
  closed frames;
- `./scripts/test.sh` passes 487 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five selected-column row-index additions:
  - `df:row_null_count_in(columns, index)`, `df:row_has_null_in(columns, index)`,
    and `df:row_is_complete_in(columns, index)`;
  - `df:first_null_row_in(columns)` and `df:last_null_row_in(columns)`;
- these additions reuse `row_null_counts_in`, add no C ABI symbols, and
  preserve every earlier default;
- validation covers invalid 1-based row indexes, invalid column subsets, and
  closed frames;
- `./scripts/test.sh` passes 489 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five selected-column completeness-index additions:
  - `df:first_complete_row_in(columns)` and
    `df:last_complete_row_in(columns)`;
  - `df:null_row_indices_in(columns)` and
    `df:complete_row_indices_in(columns)`;
  - `df:has_complete_rows_in(columns)`;
- these additions reuse `row_null_counts_in`, add no C ABI symbols, and
  preserve every earlier default;
- validation covers invalid column subsets and closed frames;
- `./scripts/test.sh` passes 491 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string position/character additions:
  - `df:strpos_from_right(column, needle [, name])`;
  - `df:first_char(column [, name])` and `df:last_char(column [, name])`;
  - `df:char_at_from_end(column, index [, name])`;
  - `df:trimmed_length(column [, name])`;
- these additions reuse the existing string SQL path, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, empty needles, invalid character
  indexes, and closed frames;
- `./scripts/test.sh` passes 493 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five numeric scale additions:
  - `df:to_percent(column [, name])`, `df:to_permille(column [, name])`, and
    `df:to_basis_points(column [, name])`;
  - `df:from_percent(column [, name])` and
    `df:from_basis_points(column [, name])`;
- these additions reuse the scalar arithmetic path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 495 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five total-share additions:
  - `df:from_permille(column [, name])`;
  - `df:fraction_of_total(column [, name])`;
  - `df:percent_of_total(column [, name])`;
  - `df:permille_of_total(column [, name])`;
  - `df:basis_points_of_total(column [, name])`;
- these additions reuse scalar/window SQL paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, colliding output names, and closed
  frames; zero column totals produce null shares;
- `./scripts/test.sh` passes 497 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five cumulative-share additions:
  - `df:cum_fraction(column [, name])`, `df:cum_percent(column [, name])`,
    `df:cum_permille(column [, name])`, and
    `df:cum_basis_points(column [, name])`;
  - `df:cum_remaining_fraction(column [, name])`;
- these additions reuse cumulative sums and expression appends, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-numeric columns, zero totals, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 499 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five complementary numeric row filters:
  - `df:filter_not_positive(column)` and
    `df:filter_not_negative(column)`;
  - `df:filter_not_zero(column)`;
  - `df:filter_not_even(column)` and `df:filter_not_odd(column)`;
- these additions reuse existing numeric filter paths, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 501 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five complementary numeric markers:
  - `df:is_not_positive(column [, name])` and
    `df:is_not_negative(column [, name])`;
  - `df:is_not_zero(column [, name])`;
  - `df:is_not_even(column [, name])` and
    `df:is_not_odd(column [, name])`;
- these additions reuse existing numeric marker paths, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, colliding marker
  names, and closed frames;
- `./scripts/test.sh` passes 503 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five numeric equality/range markers:
  - `df:is_equal(column, threshold [, name])` and
    `df:is_not_equal(column, threshold [, name])`;
  - `df:is_not_below(column, threshold [, name])` and
    `df:is_not_above(column, threshold [, name])`;
  - `df:is_not_between(column, lower, upper [, name])`;
- these additions reuse existing numeric marker paths, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-numeric columns, non-finite thresholds, inverted
  ranges, colliding marker names, and closed frames;
- `./scripts/test.sh` passes 505 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five generic equality and boolean markers:
  - `df:is_not_in(column, values [, name])`;
  - `df:equals(column, value [, name])` and
    `df:not_equals(column, value [, name])`;
  - `df:is_true(column [, name])` and `df:is_false(column [, name])`;
- these additions reuse the existing marker path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers empty value lists, unknown columns, non-finite numbers,
  non-boolean columns, colliding marker names, and closed frames;
- `./scripts/test.sh` passes 507 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string-class filter additions:
  - `df:filter_alpha(column)` and `df:filter_digit(column)`;
  - `df:filter_ascii(column)`;
  - `df:filter_uppercase(column)` and `df:filter_lowercase(column)`;
- these additions reuse existing filter paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string or unknown columns and closed frames;
- `./scripts/test.sh` passes 509 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five complementary string-class filters:
  - `df:filter_not_alpha(column)` and `df:filter_not_digit(column)`;
  - `df:filter_not_ascii(column)`;
  - `df:filter_not_uppercase(column)` and
    `df:filter_not_lowercase(column)`;
- these additions reuse existing filter paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 511 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five complementary naming filters:
  - `df:filter_not_alnum(column)` and `df:filter_not_snake_case(column)`;
  - `df:filter_not_kebab_case(column)`;
  - `df:filter_not_camel_case(column)` and
    `df:filter_not_pascal_case(column)`;
- these additions reuse existing filter paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 513 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five boolean filter additions:
  - `df:filter_bool(column, value)`;
  - `df:filter_not_true(column)` and `df:filter_not_false(column)`;
  - `df:filter_true_or_null(column)` and
    `df:filter_false_or_null(column)`;
- these additions reuse existing boolean filter paths, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-boolean values, non-boolean columns, and closed
  frames;
- `./scripts/test.sh` passes 515 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five fill-null additions:
  - `df:fill_null_first(columns)` and `df:fill_null_last(columns)`;
  - `df:fill_null_zero(columns)`;
  - `df:fill_null_empty_string(columns)` and
    `df:fill_null_false(columns)`;
- these additions reuse window and COALESCE projections, add no C ABI
  symbols, and preserve every earlier default;
- validation covers empty column lists, dtype mismatches, and closed frames;
- `./scripts/test.sh` passes 517 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five boolean profile additions:
  - `df:has_true(column)` and `df:has_false(column)`;
  - `df:columns_with_true()` and `df:columns_with_false()`;
  - `df:count_boolean_columns()`;
- these additions reuse existing boolean counts and schema access, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-boolean columns and closed frames;
- `./scripts/test.sh` passes 519 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five horizontal boolean additions:
  - `df:none_columns(columns [, name])` and
    `df:nand_columns(columns [, name])`;
  - `df:count_false_columns(columns [, name])`;
  - `df:count_null_columns(columns [, name])` and
    `df:count_non_null_columns(columns [, name])`;
- these additions reuse horizontal boolean projections, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-boolean columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 521 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five horizontal null helpers:
  - `df:null_count_columns(columns [, name])`;
  - `df:any_null_columns(columns [, name])` and
    `df:all_null_columns(columns [, name])`;
  - `df:any_non_null_columns(columns [, name])` and
    `df:all_non_null_columns(columns [, name])`;
- these additions reuse horizontal projections, add no C ABI symbols, and
  preserve every earlier default;
- validation covers empty column lists, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 523 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five temporal component additions:
  - `df:millisecond(column [, name])`, `df:microsecond(column [, name])`, and
    `df:nanosecond(column [, name])`;
  - `df:weekday_name(column [, name])` and
    `df:month_name(column [, name])`;
- these additions reuse temporal DATE_PART/STRFTIME paths, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-temporal columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 525 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five temporal-name/epoch additions:
  - `df:weekday_short_name(column [, name])` and
    `df:month_short_name(column [, name])`;
  - `df:epoch_ms(column [, name])`, `df:epoch_us(column [, name])`, and
    `df:epoch_ns(column [, name])`;
- these additions reuse temporal STRFTIME/DATE_PART paths, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-temporal columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 527 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five temporal calendar markers:
  - `df:is_weekend(column [, name])` and `df:is_weekday(column [, name])`;
  - `df:is_month_start(column [, name])`;
  - `df:is_year_start(column [, name])`;
  - `df:is_quarter_start(column [, name])`;
- these additions reuse temporal DATE_PART validation, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-temporal columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 529 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five temporal period-end markers:
  - `df:is_week_start(column [, name])` and
    `df:is_week_end(column [, name])`;
  - `df:is_month_end(column [, name])`;
  - `df:is_year_end(column [, name])`;
  - `df:is_quarter_end(column [, name])`;
- these additions reuse temporal DATE_PART validation and +1 day intervals,
  add no C ABI symbols, and preserve every earlier default;
- validation covers non-temporal columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 531 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five threshold aggregate additions:
  - `df:sum_above(column, threshold)` and
    `df:sum_below(column, threshold)`;
  - `df:sum_between(column, lower, upper)`;
  - `df:mean_above(column, threshold)` and
    `df:mean_between(column, lower, upper)`;
- these additions reuse numeric validation and SQL conditional aggregates, add
  no C ABI symbols, and preserve every earlier default;
- validation covers non-numeric columns, non-finite thresholds, inverted
  ranges, and closed frames;
- `./scripts/test.sh` passes 533 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five range count/min/max additions:
  - `df:count_above(column, threshold)` and
    `df:count_below(column, threshold)`;
  - `df:count_between(column, lower, upper)`;
  - `df:min_above(column, threshold)` and
    `df:max_between(column, lower, upper)`;
- these additions reuse numeric validation and SQL conditional aggregates, add
  no C ABI symbols, and preserve every earlier default;
- validation covers non-numeric columns, non-finite thresholds, inverted
  ranges, and closed frames;
- `./scripts/test.sh` passes 535 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five range deviation/median additions:
  - `df:std_above(column, threshold)` and
    `df:std_between(column, lower, upper)`;
  - `df:var_above(column, threshold)` and
    `df:var_between(column, lower, upper)`;
  - `df:median_between(column, lower, upper)`;
- these additions reuse numeric validation and SQL conditional aggregates, add
  no C ABI symbols, and preserve every earlier default;
- validation covers non-numeric columns, non-finite thresholds, inverted
  ranges, and closed frames;
- `./scripts/test.sh` passes 537 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string presence additions:
  - `df:has_contains(column, needle)`;
  - `df:has_starts_with(column, prefix)` and
    `df:has_ends_with(column, suffix)`;
  - `df:has_regex_match(column, pattern)` and
    `df:has_like(column, pattern)`;
- these additions reuse existing string counts and conditions, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string or unknown columns, empty needles/patterns, and
  closed frames;
- `./scripts/test.sh` passes 539 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five complementary string count additions:
  - `df:count_not_contains(column, needle)`;
  - `df:count_not_starts_with(column, prefix)` and
    `df:count_not_ends_with(column, suffix)`;
  - `df:count_not_regex(column, pattern)` and
    `df:count_not_like(column, pattern)`;
- these additions reuse string condition counting, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string or unknown columns, empty needles/patterns, and
  closed frames;
- `./scripts/test.sh` passes 541 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five complementary class count additions:
  - `df:count_not_alpha(column)`;
  - `df:count_not_uppercase(column)` and
    `df:count_not_lowercase(column)`;
  - `df:count_not_has_uppercase(column)` and
    `df:count_not_has_digit(column)`;
- these additions reuse string condition counting, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 543 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five complementary class marker additions:
  - `df:is_not_alpha(column [, name])`;
  - `df:is_not_digit(column [, name])` and
    `df:is_not_alnum(column [, name])`;
  - `df:is_not_uppercase(column [, name])` and
    `df:is_not_lowercase(column [, name])`;
- these additions reuse string marker validation, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 545 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative format markers:
  - `df:is_not_integer_string(column [, name])`;
  - `df:is_not_decimal_string(column [, name])`;
  - `df:is_not_hex_string(column [, name])`;
  - `df:is_not_uuid(column [, name])`;
  - `df:is_not_email(column [, name])`;
- these additions reuse string marker validation, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 547 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative URL/network/time markers:
  - `df:is_not_ipv4(column [, name])` and `df:is_not_url(column [, name])`;
  - `df:is_not_date_string(column [, name])`;
  - `df:is_not_time_string(column [, name])`;
  - `df:is_not_datetime_string(column [, name])`;
- these additions reuse string marker validation, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 549 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative naming/ASCII markers:
  - `df:is_not_printable_ascii(column [, name])`;
  - `df:is_not_upper_snake_case(column [, name])` and
    `df:is_not_upper_kebab_case(column [, name])`;
  - `df:is_not_title_case(column [, name])` and
    `df:is_not_sentence_case(column [, name])`;
- these additions reuse string marker validation, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 551 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string format filter additions:
  - `df:filter_integer_string(column)` and
    `df:filter_decimal_string(column)`;
  - `df:filter_hex_string(column)`;
  - `df:filter_uuid(column)` and `df:filter_email(column)`;
- these additions reuse string regex filters, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 557 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five URL/network/time format filters:
  - `df:filter_ipv4(column)` and `df:filter_url(column)`;
  - `df:filter_date_string(column)`;
  - `df:filter_time_string(column)`;
  - `df:filter_datetime_string(column)`;
- these additions reuse string regex filters, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 559 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative string format filters:
  - `df:filter_not_integer_string(column)` and
    `df:filter_not_decimal_string(column)`;
  - `df:filter_not_hex_string(column)`;
  - `df:filter_not_uuid(column)` and `df:filter_not_email(column)`;
- these additions reuse string negative regex filters, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 561 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative URL/network/time filters:
  - `df:filter_not_ipv4(column)` and `df:filter_not_url(column)`;
  - `df:filter_not_date_string(column)`;
  - `df:filter_not_time_string(column)`;
  - `df:filter_not_datetime_string(column)`;
- these additions reuse string negative regex filters, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 563 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative naming/ASCII filters:
  - `df:filter_not_printable_ascii(column)`;
  - `df:filter_not_upper_snake_case(column)` and
    `df:filter_not_upper_kebab_case(column)`;
  - `df:filter_not_title_case(column)` and
    `df:filter_not_sentence_case(column)`;
- these additions reuse string negative regex filters, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 565 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string all/none filter additions:
  - `df:filter_not_starts_with_any(column, values)`;
  - `df:filter_not_ends_with_any(column, values)`;
  - `df:filter_not_like_any(column, values)`;
  - `df:filter_contains_all(column, values)` and
    `df:filter_not_contains_all(column, values)`;
- these additions reuse non-empty string-list validation, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty value lists, and closed frames;
- `./scripts/test.sh` passes 567 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive string filters:
  - `df:filter_eq_ignore_case(column, value)` and
    `df:filter_ne_ignore_case(column, value)`;
  - `df:filter_contains_ignore_case(column, needle)`;
  - `df:filter_starts_with_ignore_case(column, prefix)` and
    `df:filter_ends_with_ignore_case(column, suffix)`;
- these additions reuse string condition validation and SQL case folding, add
  no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty literals, non-string values, and
  closed frames;
- `./scripts/test.sh` passes 569 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive string counts:
  - `df:count_eq_ignore_case(column, value)` and
    `df:count_ne_ignore_case(column, value)`;
  - `df:count_contains_ignore_case(column, needle)`;
  - `df:count_starts_with_ignore_case(column, prefix)` and
    `df:count_ends_with_ignore_case(column, suffix)`;
- these additions reuse string condition counting and SQL case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty literals, non-string values, and
  closed frames;
- `./scripts/test.sh` passes 571 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive list filters:
  - `df:filter_contains_any_ignore_case(column, values)` and
    `df:filter_not_contains_any_ignore_case(column, values)`;
  - `df:filter_starts_with_any_ignore_case(column, values)`;
  - `df:filter_ends_with_any_ignore_case(column, values)`;
  - `df:filter_like_any_ignore_case(column, values)`;
- these additions reuse non-empty string-list validation and SQL case folding,
  add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty lists, and closed frames;
- `./scripts/test.sh` passes 573 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive all/none list filters:
  - `df:filter_not_starts_with_any_ignore_case(column, values)`;
  - `df:filter_not_ends_with_any_ignore_case(column, values)`;
  - `df:filter_not_like_any_ignore_case(column, values)`;
  - `df:filter_contains_all_ignore_case(column, values)` and
    `df:filter_not_contains_all_ignore_case(column, values)`;
- these additions reuse non-empty string-list validation and SQL case folding,
  add no C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty lists, and closed frames;
- `./scripts/test.sh` passes 575 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive string presence helpers:
  - `df:has_eq_ignore_case(column, value)` and
    `df:has_ne_ignore_case(column, value)`;
  - `df:has_contains_ignore_case(column, needle)`;
  - `df:has_starts_with_ignore_case(column, prefix)` and
    `df:has_ends_with_ignore_case(column, suffix)`;
- these additions reuse case-insensitive string counts, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, non-string values, and closed frames;
- `./scripts/test.sh` passes 577 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive negative string counts:
  - `df:count_not_contains_ignore_case(column, needle)`;
  - `df:count_not_starts_with_ignore_case(column, prefix)` and
    `df:count_not_ends_with_ignore_case(column, suffix)`;
  - `df:count_like_ignore_case(column, pattern)` and
    `df:count_not_like_ignore_case(column, pattern)`;
- these additions reuse string condition counting and SQL case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty literals, and closed frames;
- `./scripts/test.sh` passes 579 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive negative string presence helpers:
  - `df:has_not_contains_ignore_case(column, needle)`;
  - `df:has_not_starts_with_ignore_case(column, prefix)` and
    `df:has_not_ends_with_ignore_case(column, suffix)`;
  - `df:has_like_ignore_case(column, pattern)` and
    `df:has_not_like_ignore_case(column, pattern)`;
- these additions reuse case-insensitive string counts, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, empty literals, and closed frames;
- `./scripts/test.sh` passes 581 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive any-list counts:
  - `df:count_contains_any_ignore_case(column, values)` and
    `df:count_not_contains_any_ignore_case(column, values)`;
  - `df:count_starts_with_any_ignore_case(column, values)`;
  - `df:count_ends_with_any_ignore_case(column, values)`;
  - `df:count_like_any_ignore_case(column, values)`;
- these additions reuse filter SQL paths and row shapes, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, empty lists, and closed frames;
- `./scripts/test.sh` passes 583 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string all-list count/presence helpers:
  - `df:count_contains_all(column, values)` and
    `df:count_not_contains_all(column, values)`;
  - `df:count_contains_all_ignore_case(column, values)` and
    `df:count_not_contains_all_ignore_case(column, values)`;
  - `df:has_contains_all(column, values)`;
- these additions reuse all-list filter SQL paths and row shapes, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty lists, and closed frames;
- `./scripts/test.sh` passes 585 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string any-list presence helpers:
  - `df:has_contains_any(column, values)` and
    `df:has_not_contains_any(column, values)`;
  - `df:has_starts_with_any(column, values)`;
  - `df:has_ends_with_any(column, values)`;
  - `df:has_like_any(column, values)`;
- these additions reuse any-list filter SQL paths and row presence, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty lists, and closed frames;
- `./scripts/test.sh` passes 587 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive any-list presence helpers:
  - `df:has_contains_any_ignore_case(column, values)` and
    `df:has_not_contains_any_ignore_case(column, values)`;
  - `df:has_starts_with_any_ignore_case(column, values)`;
  - `df:has_ends_with_any_ignore_case(column, values)`;
  - `df:has_like_any_ignore_case(column, values)`;
- these additions reuse any-list filter SQL paths and row presence, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty lists, and closed frames;
- `./scripts/test.sh` passes 589 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive string column comparison filters:
  - `df:filter_eq_column_ignore_case(left, right)` and
    `df:filter_ne_column_ignore_case(left, right)`;
  - `df:filter_less_column_ignore_case(left, right)` and
    `df:filter_less_equal_column_ignore_case(left, right)`;
  - `df:filter_greater_column_ignore_case(left, right)`;
- these additions reuse string column validation and SQL case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 591 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive string column comparison markers:
  - `df:equal_columns_ignore_case(left, right [, name])` and
    `df:not_equal_columns_ignore_case(left, right [, name])`;
  - `df:less_columns_ignore_case(left, right [, name])` and
    `df:less_equal_columns_ignore_case(left, right [, name])`;
  - `df:greater_columns_ignore_case(left, right [, name])`;
- these additions reuse string column validation and SQL case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 593 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive scalar string comparison markers:
  - `df:is_equal_ignore_case(column, value [, name])` and
    `df:is_not_equal_ignore_case(column, value [, name])`;
  - `df:is_less_ignore_case(column, value [, name])` and
    `df:is_less_equal_ignore_case(column, value [, name])`;
  - `df:is_greater_ignore_case(column, value [, name])`;
- these additions reuse string marker validation and SQL case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, non-string values, colliding marker
  names, and closed frames;
- `./scripts/test.sh` passes 595 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive string membership helpers:
  - `df:filter_in_ignore_case(column, values)` and
    `df:filter_not_in_ignore_case(column, values)`;
  - `df:is_in_ignore_case(column, values [, name])` and
    `df:is_not_in_ignore_case(column, values [, name])`;
  - `df:count_in_ignore_case(column, values)`;
- these additions reuse string-list validation and SQL case folding, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, non-string list entries, colliding
  marker names, and closed frames;
- `./scripts/test.sh` passes 597 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five punctuation removal helpers:
  - `df:remove_pipes(column [, name])`;
  - `df:remove_asterisks(column [, name])`;
  - `df:remove_plus_signs(column [, name])`;
  - `df:remove_exclamation_marks(column [, name])`;
  - `df:remove_question_marks(column [, name])`;
- these additions reuse the `remove_character` path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 599 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five bracket/symbol removal helpers:
  - `df:remove_square_brackets(column [, name])` and
    `df:remove_curly_braces(column [, name])`;
  - `df:remove_equals_signs(column [, name])`;
  - `df:remove_at_signs(column [, name])`;
  - `df:remove_hash_signs(column [, name])`;
- these additions reuse string replacement paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 601 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five symbol removal helpers:
  - `df:remove_percent_signs(column [, name])`;
  - `df:remove_dollar_signs(column [, name])`;
  - `df:remove_caret_signs(column [, name])`;
  - `df:remove_tildes(column [, name])`;
  - `df:remove_ampersands(column [, name])`;
- these additions reuse the `remove_character` path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 603 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five digit/quote removal helpers:
  - `df:remove_digits(column [, name])` and
    `df:remove_binary_digits(column [, name])`;
  - `df:remove_apostrophes(column [, name])`;
  - `df:remove_backticks(column [, name])`;
  - `df:remove_angle_brackets(column [, name])`;
- these additions reuse string replacement paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 605 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five letter/vowel/parity removal helpers:
  - `df:remove_lowercase_letters(column [, name])` and
    `df:remove_uppercase_letters(column [, name])`;
  - `df:remove_vowels(column [, name])`;
  - `df:remove_even_digits(column [, name])` and
    `df:remove_odd_digits(column [, name])`;
- these additions reuse string replacement paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 607 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five vowel/hex-letter removal helpers:
  - `df:remove_lowercase_vowels(column [, name])` and
    `df:remove_uppercase_vowels(column [, name])`;
  - `df:remove_hex_letters(column [, name])`;
  - `df:remove_lowercase_hex_letters(column [, name])` and
    `df:remove_uppercase_hex_letters(column [, name])`;
- these additions reuse string replacement paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 609 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five octal/consonant removal helpers:
  - `df:remove_octal_digits(column [, name])`;
  - `df:remove_nonzero_digits(column [, name])` and
    `df:remove_nonbinary_digits(column [, name])`;
  - `df:remove_lowercase_consonants(column [, name])` and
    `df:remove_uppercase_consonants(column [, name])`;
- these additions reuse string replacement paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 611 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five hex/bracket/punctuation removal helpers:
  - `df:remove_hex_digits(column [, name])`,
    `df:remove_lowercase_hex_digits(column [, name])`, and
    `df:remove_uppercase_hex_digits(column [, name])`;
  - `df:remove_brackets(column [, name])`;
  - `df:remove_punctuation(column [, name])`;
- these additions reuse string replacement paths, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 613 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five character-presence helpers:
  - `df:contains_space(column)` and `df:contains_tab(column)`;
  - `df:contains_newline(column)` and
    `df:contains_carriage_return(column)`;
  - `df:contains_punctuation(column)`;
- these additions reuse string condition counting, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 615 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five character-class presence helpers:
  - `df:contains_digit(column)` and `df:contains_letter(column)`;
  - `df:contains_uppercase(column)` and `df:contains_lowercase(column)`;
  - `df:contains_alphanumeric(column)`;
- these additions reuse string condition counting, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 617 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five character-class/punctuation count helpers:
  - `df:count_has_letter(column)` and
    `df:count_has_alphanumeric(column)`;
  - `df:count_has_space(column)`;
  - `df:count_has_tab(column)`;
  - `df:count_has_punctuation(column)`;
- these additions reuse string condition counting, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 619 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five whitespace/control/printable count helpers:
  - `df:count_has_newline(column)` and
    `df:count_has_carriage_return(column)`;
  - `df:count_has_whitespace(column)`;
  - `df:count_has_control(column)`;
  - `df:count_printable_ascii(column)`;
- these additions reuse string condition counting, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 621 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five scalar character-class presence helpers:
  - `df:has_letter(column)` and `df:has_alphanumeric(column)`;
  - `df:has_punctuation(column)`;
  - `df:has_control(column)`;
  - `df:has_printable_ascii(column)`;
- these additions reuse character-class counts, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 623 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five whitespace/control/punctuation filters:
  - `df:filter_has_space(column)` and `df:filter_has_tab(column)`;
  - `df:filter_has_newline(column)`;
  - `df:filter_has_control(column)`;
  - `df:filter_has_punctuation(column)`;
- these additions reuse string condition filters, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 625 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative whitespace/control/punctuation filters:
  - `df:filter_not_has_space(column)` and
    `df:filter_not_has_tab(column)`;
  - `df:filter_not_has_newline(column)`;
  - `df:filter_not_has_control(column)`;
  - `df:filter_not_has_punctuation(column)`;
- these additions reuse string condition filters, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 627 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five character-class filters:
  - `df:filter_contains_digit(column)` and
    `df:filter_contains_letter(column)`;
  - `df:filter_contains_uppercase(column)` and
    `df:filter_contains_lowercase(column)`;
  - `df:filter_contains_alphanumeric(column)`;
- these additions reuse string condition filters, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 629 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five negative character-class filters:
  - `df:filter_not_contains_digit(column)` and
    `df:filter_not_contains_letter(column)`;
  - `df:filter_not_contains_uppercase(column)` and
    `df:filter_not_contains_lowercase(column)`;
  - `df:filter_not_contains_alphanumeric(column)`;
- these additions reuse string condition filters, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 631 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five typed cast helpers:
  - `df:to_int(column [, name])`;
  - `df:to_float(column [, name])`;
  - `df:to_boolean(column [, name])`;
  - `df:to_string(column [, name])`;
  - `df:to_uint(column [, name])`;
- these additions reuse expression append and SQL CAST, add no C ABI symbols,
  and preserve every earlier default;
- validation covers unknown columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 633 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five narrow numeric cast helpers:
  - `df:to_int8(column [, name])` and `df:to_int16(column [, name])`;
  - `df:to_int32(column [, name])`;
  - `df:to_float32(column [, name])`;
  - `df:to_uint32(column [, name])`;
- these additions reuse expression append and SQL CAST, add no C ABI symbols,
  and preserve every earlier default;
- validation covers unknown columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 635 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five narrow cast alias helpers:
  - `df:to_i8(column [, name])` and `df:to_i16(column [, name])`;
  - `df:to_f32(column [, name])`;
  - `df:to_u32(column [, name])` and `df:to_u64(column [, name])`;
- these additions reuse the existing cast-copy path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers unknown columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 637 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped character-class presence helpers:
  - `df:group_has_letter(keys, column [, name])` and
    `df:group_has_alphanumeric(keys, column [, name])`;
  - `df:group_has_punctuation(keys, column [, name])`;
  - `df:group_has_control(keys, column [, name])`;
  - `df:group_has_space(keys, column [, name])`;
- these additions reuse `group_text`/`REGEXP_LIKE`, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and colliding output names;
- `./scripts/test.sh` passes 639 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped character-class count helpers:
  - `df:group_count_has_letter(keys, column [, name])` and
    `df:group_count_has_alphanumeric(keys, column [, name])`;
  - `df:group_count_has_punctuation(keys, column [, name])`;
  - `df:group_count_has_control(keys, column [, name])`;
  - `df:group_count_has_space(keys, column [, name])`;
- these additions reuse `group_text`/`REGEXP_LIKE`/`STRPOS`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns and colliding output names;
- `./scripts/test.sh` passes 641 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped tab/newline helpers:
  - `df:group_has_tab(keys, column [, name])`,
    `df:group_has_newline(keys, column [, name])`, and
    `df:group_has_carriage_return(keys, column [, name])`;
  - `df:group_count_has_tab(keys, column [, name])` and
    `df:group_count_has_newline(keys, column [, name])`;
- these additions reuse `group_text`/`STRPOS`, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns and colliding output names;
- `./scripts/test.sh` passes 643 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five positional split helpers:
  - `df:split_first(column, separator [, name])`,
    `df:split_second(column, separator [, name])`, and
    `df:split_third(column, separator [, name])`;
  - `df:split_last(column, separator [, name])` and
    `df:split_penultimate(column, separator [, name])`;
- these additions reuse `SPLIT_PART` and separator validation, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty separators, and colliding output
  names;
- `./scripts/test.sh` passes 645 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five affix utility helpers:
  - `df:strip_prefix_ignore_case(column, prefix [, name])` and
    `df:strip_suffix_ignore_case(column, suffix [, name])`;
  - `df:ensure_prefix(column, prefix [, name])` and
    `df:ensure_suffix(column, suffix [, name])`;
  - `df:strip_affixes(column, prefix, suffix [, name])`;
- these additions reuse string validation and SQL string operations, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty affixes, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 647 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five ignore-case and paired affix helpers:
  - `df:ensure_prefix_ignore_case(column, prefix [, name])` and
    `df:ensure_suffix_ignore_case(column, suffix [, name])`;
  - `df:ensure_affixes(column, prefix, suffix [, name])`;
  - `df:ensure_affixes_ignore_case(column, prefix, suffix [, name])` and
    `df:strip_affixes_ignore_case(column, prefix, suffix [, name])`;
- these additions reuse string validation and SQL string operations, add no C
  ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty affixes, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 649 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive string markers:
  - `df:contains_ignore_case(column, needle [, name])`;
  - `df:not_contains_ignore_case(column, needle [, name])`;
  - `df:starts_with_ignore_case(column, prefix [, name])`;
  - `df:not_starts_with_ignore_case(column, prefix [, name])`;
  - `df:ends_with_ignore_case(column, suffix [, name])`;
- these additions reuse string marker validation and SQL case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty literals, colliding marker names,
  and closed frames;
- `./scripts/test.sh` passes 651 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional case-insensitive string markers:
  - `df:not_ends_with_ignore_case(column, suffix [, name])`;
  - `df:equals_ignore_case(column, value [, name])` and
    `df:not_equals_ignore_case(column, value [, name])`;
  - `df:contains_any_ignore_case(column, values [, name])` and
    `df:starts_with_any_ignore_case(column, values [, name])`;
- these additions reuse string marker validation and SQL case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, non-string values, empty lists,
  colliding marker names, and closed frames;
- `./scripts/test.sh` passes 653 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case-insensitive any-list markers:
  - `df:ends_with_any_ignore_case(column, values [, name])`;
  - `df:not_contains_any_ignore_case(column, values [, name])`;
  - `df:not_starts_with_any_ignore_case(column, values [, name])` and
    `df:not_ends_with_any_ignore_case(column, values [, name])`;
  - `df:like_any_ignore_case(column, values [, name])`;
- these additions reuse string marker validation and SQL case folding, add no
  C ABI symbols, and preserve every earlier default;
- validation covers non-string columns, empty lists, colliding marker names,
  and closed frames;
- `./scripts/test.sh` passes 655 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five padding convenience helpers:
  - `df:pad_left_zeros(column, width [, name])` and
    `df:pad_right_zeros(column, width [, name])`;
  - `df:pad_left_spaces(column, width [, name])` and
    `df:pad_right_spaces(column, width [, name])`;
  - `df:pad_center(column, width [, fill, name])`;
- these additions reuse padding validation and SQL `LPAD`/`RPAD`, add no C ABI
  symbols, and preserve every earlier default;
- validation covers invalid widths, non-string columns, empty fills, colliding
  output names, and closed frames;
- `./scripts/test.sh` passes 657 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.

## [0.27.0] — 2026-12-11

### Added

- five temporal-format additions:
  - `df:format_date(column [, name])` and
    `df:format_time(column [, name])`;
  - `df:format_datetime(column [, name])`;
  - `df:format_iso_week(column [, name])` and
    `df:format_compact(column [, name])`;
- these additions reuse the existing `strftime` entry point, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-temporal columns, date columns for time formats,
  colliding output names, and closed frames;
- `./scripts/test.sh` passes 363 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.

- five temporal-parse additions:
  - `df:parse_date(column [, name])` and
    `df:parse_datetime(column [, name])`;
  - `df:parse_iso_datetime(column [, name])`;
  - `df:parse_compact_date(column [, name])` and
    `df:parse_us_date(column [, name])`;
- these additions reuse the existing `strptime` entry point, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, invalid data, colliding output names,
  and closed frames;
- `./scripts/test.sh` passes 365 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five numeric row-filter additions:
  - `df:filter_positive(column)`, `df:filter_negative(column)`, and
    `df:filter_zero(column)`;
  - `df:filter_even(column)` and `df:filter_odd(column)` for integer columns;
- these additions reuse the existing SQL entry point, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, unknown columns,
  and closed frames;
- `./scripts/test.sh` passes 367 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five count additions:
  - `df:count_blank(column)`, `df:count_empty_string(column)`, and
    `df:count_whitespace(column)`;
  - `df:count_positive(column)` and `df:count_negative(column)`;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string/non-numeric columns, unknown columns, and closed
  frames;
- `./scripts/test.sh` passes 369 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five additional count helpers:
  - `df:count_non_negative(column)` and `df:count_zero(column)`;
  - `df:count_not_blank(column)`;
  - `df:count_even(column)` and `df:count_odd(column)` for integer columns;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string/non-numeric columns, float parity inputs, and
  closed frames;
- `./scripts/test.sh` passes 371 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string-count additions:
  - `df:count_contains(column, needle)` and
    `df:count_starts_with(column, prefix)`;
  - `df:count_ends_with(column, suffix)`;
  - `df:count_regex(column, pattern)` and `df:count_alpha(column)`;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, empty or invalid patterns, and closed
  frames;
- `./scripts/test.sh` passes 373 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case/digit count additions:
  - `df:count_uppercase(column)` and `df:count_lowercase(column)`;
  - `df:count_has_uppercase(column)` and
    `df:count_has_lowercase(column)`;
  - `df:count_has_digit(column)`;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string or unknown columns and closed frames;
- `./scripts/test.sh` passes 375 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five format-count additions:
  - `df:count_integer_string(column)` and
    `df:count_decimal_string(column)`;
  - `df:count_hex_string(column)`;
  - `df:count_uuid(column)` and `df:count_email(column)`;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string or unknown columns and closed frames;
- `./scripts/test.sh` passes 377 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five shape-count additions:
  - `df:count_ipv4(column)` and `df:count_url(column)`;
  - `df:count_date_string(column)` and
    `df:count_time_string(column)`;
  - `df:count_datetime_string(column)`;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string or unknown columns and closed frames;
- `./scripts/test.sh` passes 379 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five Parquet statistics additions:
  - `polars.parquet_column_chunk_statistics(path, row_group, column)` returns a
    summary table;
  - `polars.parquet_column_chunk_has_statistics(...)`;
  - `polars.parquet_column_chunk_null_count(...)` and
    `polars.parquet_column_chunk_distinct_count(...)`;
  - `polars.parquet_column_chunk_has_min_max(...)`;
- `pl_parquet_metadata_json` column-chunk entries now also expose
  `has_statistics`, `null_count`, `distinct_count`, `has_min_max`, and
  `min_max_exact`; every earlier field and signature is unchanged;
- validation covers invalid or out-of-range 1-based indexes;
- `./scripts/test.sh` passes 380 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five Parquet physical-schema additions:
  - `polars.parquet_num_physical_columns(path)` and
    `polars.parquet_physical_column_names(path)`;
  - `polars.parquet_physical_column_type(path, index)`;
  - `polars.parquet_physical_column_max_definition_level(path, index)` and
    `polars.parquet_physical_column_max_repetition_level(path, index)`;
- `pl_parquet_metadata_json` now also exposes `num_physical_columns` and
  `physical_columns` with name, physical type, and max levels;
- validation covers invalid or out-of-range 1-based indexes and missing files;
- `./scripts/test.sh` passes 381 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five boolean profiling additions:
  - `df:has_blank(column)`, `df:has_empty_string(column)`, and
    `df:has_whitespace(column)`;
  - `df:has_duplicates()` and `df:has_constant_columns()`;
- these additions reuse existing counts/profile entry points, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns and closed frames;
- `./scripts/test.sh` passes 383 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five numeric presence helpers:
  - `df:has_positive(column)`, `df:has_negative(column)`, and
    `df:has_zero(column)`;
  - `df:has_even(column)` and `df:has_odd(column)` for integer columns;
- these additions reuse existing count entry points, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 385 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five format-presence helpers:
  - `df:has_integer_string(column)` and
    `df:has_decimal_string(column)`;
  - `df:has_hex_string(column)`;
  - `df:has_uuid(column)` and `df:has_email(column)`;
- these additions reuse existing count entry points, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string or unknown columns and closed frames;
- `./scripts/test.sh` passes 387 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five shape-presence helpers:
  - `df:has_ipv4(column)` and `df:has_url(column)`;
  - `df:has_date_string(column)` and
    `df:has_time_string(column)`;
  - `df:has_datetime_string(column)`;
- these additions reuse existing count entry points, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string or unknown columns and closed frames;
- `./scripts/test.sh` passes 389 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five whitespace-removal additions:
  - `df:remove_spaces(column [, name])`, `df:remove_tabs(column [, name])`,
    `df:remove_newlines(column [, name])`, and
    `df:remove_carriage_returns(column [, name])`;
  - `df:remove_whitespace(column [, name])` removes all four classes;
- these additions reuse the existing SQL entry point, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 391 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five multi-value string marker additions:
  - `df:contains_any(column, values [, name])` and
    `df:not_contains_any(column, values [, name])`;
  - `df:starts_with_any(column, values [, name])` and
    `df:ends_with_any(column, values [, name])`;
  - `df:like_any(column, patterns [, name])`;
- these additions reuse the existing SQL marker entry point, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, empty/non-contiguous lists, empty or
  non-string entries, colliding marker names, and closed frames;
- `./scripts/test.sh` passes 393 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five multi-value string filters:
  - `df:filter_contains_any(column, values)` and
    `df:filter_not_contains_any(column, values)`;
  - `df:filter_starts_with_any(column, values)` and
    `df:filter_ends_with_any(column, values)`;
  - `df:filter_like_any(column, patterns)`;
- these additions reuse the existing SQL entry point, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, empty/non-contiguous lists, empty or
  non-string entries, and closed frames;
- `./scripts/test.sh` passes 395 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five punctuation-removal additions:
  - `df:remove_hyphens(column [, name])`,
    `df:remove_underscores(column [, name])`, and
    `df:remove_dots(column [, name])`;
  - `df:remove_slashes(column [, name])` and
    `df:remove_backslashes(column [, name])`;
- these additions reuse the existing SQL entry point, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 397 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five delimiter-removal additions:
  - `df:remove_commas(column [, name])`,
    `df:remove_colons(column [, name])`, and
    `df:remove_semicolons(column [, name])`;
  - `df:remove_quotes(column [, name])` and
    `df:remove_parentheses(column [, name])`;
- these additions reuse the existing SQL entry point, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 399 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five conditional sum additions:
  - `df:sum_positive(column)` and `df:sum_negative(column)`;
  - `df:sum_abs(column)`;
  - `df:sum_even(column)` and `df:sum_odd(column)` for integer columns;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 401 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five conditional mean additions:
  - `df:mean_positive(column)` and `df:mean_negative(column)`;
  - `df:mean_abs(column)`;
  - `df:mean_even(column)` and `df:mean_odd(column)` for integer columns;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 403 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five conditional extrema additions:
  - `df:min_positive(column)` and `df:max_positive(column)`;
  - `df:min_negative(column)` and `df:max_negative(column)`;
  - `df:min_abs(column)`;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric or unknown columns and closed frames;
- `./scripts/test.sh` passes 405 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five conditional deviation additions:
  - `df:std_positive(column)` and `df:var_positive(column)`;
  - `df:std_negative(column)` and `df:var_negative(column)`;
  - `df:std_abs(column)`;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric or unknown columns and closed frames;
- `./scripts/test.sh` passes 407 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five conditional median additions:
  - `df:median_positive(column)` and `df:median_negative(column)`;
  - `df:median_abs(column)`;
  - `df:median_even(column)` and `df:median_odd(column)` for integer columns;
- these additions reuse existing SQL aggregates, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 409 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped conditional sum additions:
  - `df:group_sum_positive(keys, column [, name])` and
    `df:group_sum_negative(keys, column [, name])`;
  - `df:group_sum_abs(keys, column [, name])`;
  - `df:group_sum_even(keys, column [, name])` and
    `df:group_sum_odd(keys, column [, name])` for integer columns;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 411 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped conditional mean additions:
  - `df:group_mean_positive(keys, column [, name])` and
    `df:group_mean_negative(keys, column [, name])`;
  - `df:group_mean_abs(keys, column [, name])`;
  - `df:group_mean_even(keys, column [, name])` and
    `df:group_mean_odd(keys, column [, name])` for integer columns;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 413 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped conditional extrema additions:
  - `df:group_min_positive(keys, column [, name])` and
    `df:group_max_positive(keys, column [, name])`;
  - `df:group_min_negative(keys, column [, name])` and
    `df:group_max_negative(keys, column [, name])`;
  - `df:group_min_abs(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 415 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped conditional median additions:
  - `df:group_median_positive(keys, column [, name])` and
    `df:group_median_negative(keys, column [, name])`;
  - `df:group_median_abs(keys, column [, name])`;
  - `df:group_median_even(keys, column [, name])` and
    `df:group_median_odd(keys, column [, name])` for integer columns;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 417 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped conditional deviation additions:
  - `df:group_std_positive(keys, column [, name])` and
    `df:group_var_positive(keys, column [, name])`;
  - `df:group_std_negative(keys, column [, name])` and
    `df:group_var_negative(keys, column [, name])`;
  - `df:group_std_abs(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns and closed frames;
- `./scripts/test.sh` passes 419 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped conditional count additions:
  - `df:group_count_positive(keys, column [, name])`,
    `df:group_count_negative(keys, column [, name])`, and
    `df:group_count_zero(keys, column [, name])`;
  - `df:group_count_even(keys, column [, name])` and
    `df:group_count_odd(keys, column [, name])` for integer columns;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 421 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped text-count additions:
  - `df:group_count_not_blank(keys, column [, name])`;
  - `df:group_count_contains(keys, column, needle [, name])` and
    `df:group_count_starts_with(keys, column, prefix [, name])`;
  - `df:group_count_ends_with(keys, column, suffix [, name])` and
    `df:group_count_regex(keys, column, pattern [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, empty literals, and closed frames;
- `./scripts/test.sh` passes 423 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped format-count additions:
  - `df:group_count_integer_string(keys, column [, name])` and
    `df:group_count_decimal_string(keys, column [, name])`;
  - `df:group_count_hex_string(keys, column [, name])`;
  - `df:group_count_uuid(keys, column [, name])` and
    `df:group_count_email(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 425 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped shape-count additions:
  - `df:group_count_ipv4(keys, column [, name])` and
    `df:group_count_url(keys, column [, name])`;
  - `df:group_count_date_string(keys, column [, name])` and
    `df:group_count_time_string(keys, column [, name])`;
  - `df:group_count_datetime_string(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 427 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped case/digit count additions:
  - `df:group_count_uppercase(keys, column [, name])` and
    `df:group_count_lowercase(keys, column [, name])`;
  - `df:group_count_has_uppercase(keys, column [, name])` and
    `df:group_count_has_lowercase(keys, column [, name])`;
  - `df:group_count_has_digit(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, colliding output names, and closed
  frames;
- `./scripts/test.sh` passes 429 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped presence additions:
  - `df:group_has_positive(keys, column [, name])`,
    `df:group_has_negative(keys, column [, name])`, and
    `df:group_has_zero(keys, column [, name])`;
  - `df:group_has_even(keys, column [, name])` and
    `df:group_has_odd(keys, column [, name])` for integer columns;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-numeric columns, float parity inputs, and closed
  frames;
- `./scripts/test.sh` passes 431 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped text presence additions:
  - `df:group_has_blank(keys, column [, name])` and
    `df:group_has_not_blank(keys, column [, name])`;
  - `df:group_has_contains(keys, column, needle [, name])` and
    `df:group_has_starts_with(keys, column, prefix [, name])`;
  - `df:group_has_ends_with(keys, column, suffix [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, empty literals, and closed frames;
- `./scripts/test.sh` passes 433 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five grouped format-presence additions:
  - `df:group_has_regex(keys, column, pattern [, name])`;
  - `df:group_has_integer_string(keys, column [, name])` and
    `df:group_has_decimal_string(keys, column [, name])`;
  - `df:group_has_hex_string(keys, column [, name])` and
    `df:group_has_uuid(keys, column [, name])`;
- these additions reuse the grouped SQL path, add no C ABI symbols, and
  preserve every earlier default;
- validation covers non-string columns, empty patterns, and closed frames;
- `./scripts/test.sh` passes 435 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.

## [0.26.0] — 2026-12-07

### Added

- five Parquet row-group summary additions:
  - `polars.parquet_row_group_num_columns(path, index)`;
  - `polars.parquet_row_group_compressed_bytes(path, index)`;
  - `polars.parquet_row_group_byte_range_start(path, index)` and
    `polars.parquet_row_group_byte_range_end(path, index)`;
  - `polars.parquet_row_group_has_sorting_columns(path, index)`;
- `pl_parquet_metadata_json` row-group entries now also expose
  `compressed_size`, `byte_range_start`, `byte_range_end`, and
  `has_sorting_columns`; every earlier field and signature is unchanged;
- validation covers invalid or out-of-range 1-based row-group indexes;
- `./scripts/test.sh` passes 341 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five Parquet column-chunk compression/index additions:
  - `polars.parquet_column_chunk_compression(path, row_group, column)`;
  - `polars.parquet_column_chunk_has_bloom_filter(...)` and
    `polars.parquet_column_chunk_bloom_filter_length(...)`;
  - `polars.parquet_column_chunk_offset_index_offset(...)` and
    `polars.parquet_column_chunk_column_index_offset(...)`;
- `pl_parquet_metadata_json` column-chunk entries now also expose
  `compression`, `bloom_filter_length`, `offset_index_offset`, and
  `column_index_offset`; every earlier field and signature is unchanged;
- validation covers invalid or out-of-range 1-based indexes;
- `./scripts/test.sh` passes 342 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five Parquet column-chunk range/index additions:
  - `polars.parquet_column_chunk_has_offset_index(path, row_group, column)`;
  - `polars.parquet_column_chunk_offset_index_length(...)` and
    `polars.parquet_column_chunk_column_index_length(...)`;
  - `polars.parquet_column_chunk_byte_range_start(...)` and
    `polars.parquet_column_chunk_byte_range_end(...)`;
- `pl_parquet_metadata_json` column-chunk entries now also expose
  `offset_index_length`, `column_index_length`, `byte_range_start`, and
  `byte_range_end`; every earlier field and signature is unchanged;
- validation covers invalid or out-of-range 1-based indexes;
- `./scripts/test.sh` passes 343 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five window row-number additions:
  - `df:row_number(column [, name])` and
    `df:row_number_desc(column [, name])`;
  - `df:group_row_number(keys, column [, name])` and
    `df:group_row_number_desc(keys, column [, name])`;
  - `df:row_number_by(columns [, name])` orders by a column list;
- these additions reuse the existing SQL window entry point, add no C ABI
  symbols, and preserve every earlier default;
- validation covers empty, unknown, or colliding columns and closed frames;
- `./scripts/test.sh` passes 345 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five window/rank additions:
  - `df:percent_rank(column [, name])`;
  - `df:group_sum_over(keys, column [, name])` and
    `df:group_mean_over(keys, column [, name])`;
  - `df:group_min_over(keys, column [, name])` and
    `df:group_max_over(keys, column [, name])`;
- these additions reuse the existing SQL window entry point, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-numeric or unknown columns, empty/unknown keys,
  colliding output names, and closed frames;
- `./scripts/test.sh` passes 347 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five delimiter-relative string additions:
  - `df:before(column, separator [, name])` and
    `df:after(column, separator [, name])`;
  - `df:before_last(column, separator [, name])` and
    `df:after_last(column, separator [, name])`;
  - `df:split_count(column, separator [, name])`;
- these additions reuse the existing SQL entry point, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-string columns, empty separators, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 349 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string-format marker additions:
  - `df:is_integer_string(column [, name])` and
    `df:is_decimal_string(column [, name])`;
  - `df:is_hex_string(column [, name])`, `df:is_uuid(column [, name])`, and
    `df:is_email(column [, name])`;
- these additions reuse the existing SQL marker entry point, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 351 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five string-shape marker additions:
  - `df:is_ipv4(column [, name])` and `df:is_url(column [, name])`;
  - `df:is_date_string(column [, name])` and
    `df:is_time_string(column [, name])`;
  - `df:is_datetime_string(column [, name])`;
- these additions reuse the existing SQL marker entry point, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 353 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five case/digit marker additions:
  - `df:is_uppercase(column [, name])` and
    `df:is_lowercase(column [, name])`;
  - `df:has_uppercase(column [, name])` and
    `df:has_lowercase(column [, name])`;
  - `df:has_digit(column [, name])`;
- these additions reuse the existing SQL marker entry point, add no C ABI
  symbols, and preserve every earlier default;
- validation covers non-string columns, colliding marker names, and closed
  frames;
- `./scripts/test.sh` passes 355 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five safe-arithmetic additions:
  - `df:divide_or(column, divisor, fallback [, name])` and
    `df:divide_columns_or(left, right, fallback [, name])`;
  - `df:reciprocal_or(column, fallback [, name])`;
  - `df:modulo_or(column, divisor, fallback [, name])` and
    `df:modulo_columns_or(left, right, fallback [, name])`;
- these additions reuse the existing SQL entry point, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-numeric columns, non-finite divisors/fallbacks,
  colliding output names, and closed frames;
- `./scripts/test.sh` passes 357 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five domain-safe math additions:
  - `df:sqrt_or(column, fallback [, name])` and
    `df:ln_or(column, fallback [, name])`;
  - `df:log2_or(column, fallback [, name])` and
    `df:log_or(column, base, fallback [, name])`;
  - `df:root_or(column, degree, fallback [, name])`;
- these additions reuse the existing SQL entry point, add no C ABI symbols,
  and preserve every earlier default;
- odd roots of negative values use `SIGN * POW(ABS, 1/degree)`;
- validation covers non-numeric columns, invalid bases/degrees, non-finite
  fallbacks, colliding output names, and closed frames;
- `./scripts/test.sh` passes 359 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.
- five domain-safe trigonometric additions:
  - `df:asin_or(column, fallback [, name])` and
    `df:acos_or(column, fallback [, name])`;
  - `df:cot_or(column, fallback [, name])` and
    `df:sec_or(column, fallback [, name])`;
  - `df:atan2_or(left, right, fallback [, name])`;
- these additions reuse the existing SQL entry point, add no C ABI symbols,
  and preserve every earlier default;
- validation covers non-numeric columns, non-finite fallbacks, colliding output
  names, and closed frames;
- `./scripts/test.sh` passes 361 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed layouts without a version or
  rockspec change.

## [0.25.0] — 2026-12-05

This release collects the accumulated Unreleased work since 0.24.0: additive
DataFrame/IO, aggregation, column, string, numeric, temporal, filtering, and
Parquet metadata helpers. Existing APIs keep their signatures and defaults.

### Added

#### DataFrame and IO

- `df:diff(periods [, columns])` computes first differences over every numeric
  column or a validated numeric subset, leaving the first `periods` values
  null.
- `df:sort(columns, descending [, options])` accepts a `nulls_last` option
  (boolean or per-column list) to place null keys first or last.
- `df:rechunk()` returns a copy with one chunk per column while preserving
  schema, values, and row order; `df:max_chunks()` reports the largest chunk
  count, and `df:shrink_to_fit()` returns a copy with excess allocation
  capacity released.
- `polars.read_csv(..., { low_memory = true })` selects Polars' lower-memory
  reader path, and `polars.read_csv(..., { rechunk = true })` consolidates the
  returned frame into single-chunk columns. Both compose with projection,
  inference, renames, dtype overrides, and the row window.
- `df:write_json(..., { pretty = true })` writes an indented JSON array, and
  `df:to_json({ pretty = true })` returns one as a string. The no-option calls
  keep their compact output; JSON Lines stays unformatted and rejects
  `pretty`.
- `df:to_csv([options])` returns the CSV text for the same writer options as
  `write_csv`, with byte-identical default output.
- `df:cum_sum`, `df:cum_min`, `df:cum_max`, `df:cum_count`, and `df:cum_prod`
  apply forward cumulative operations over every numeric column or a validated
  numeric subset.
- `df:concat(other)` stacks another frame's rows below the receiver, and
  `df:hstack(other)` appends another frame's columns beside it.
- `df:unnest([columns [, separator]])` expands struct columns into field
  columns, optionally prefixing each field with the struct name.
- `df:shuffle([seed])`, `df:sample(n [, seed])`,
  `df:sample_frac(fraction [, seed])`, `df:bootstrap(n [, seed])`, and
  `df:train_test_split(ratio [, seed])` provide reproducible row sampling;
  `df:split_at(index)`, `df:chunks(size)`, and
  `df:random_split(ratios [, seed])` partition rows.
- `df:write_parquet(..., { compression_level = n })` sets a codec-specific
  level for zstd, gzip, or brotli; `metadata = { key = value }` writes
  file-level key/value metadata, and `parallel = false` disables parallel
  Parquet column serialization.

#### Aggregates, groups, and summaries

- Scalar aggregates: `df:sum`, `df:mean`, `df:min`, `df:max`, `df:count`,
  `df:std`, `df:var`, `df:median`, `df:quantile`, `df:percentile`, `df:q1`,
  `df:q3`, `df:n_unique`, `df:first`, `df:last`, `df:product`, `df:corr`,
  `df:covar`, `df:covar_pop`, `df:count_true`, and `df:count_false` return one
  value per frame or column, with `polars.null` when no values remain.
- `df:min_max`, `df:range`, `df:midrange`, `df:iqr`, and
  `df:five_number_summary` return numeric spread summaries.
- `df:column_summary`, `df:numeric_summary`, `df:string_summary`,
  `df:temporal_summary`, and `df:describe([columns])` return dtype-aware
  count/null/unique statistics plus appropriate extrema and moments.
- `df:fill_null_mean`, `df:fill_null_median`, `df:fill_null_min`,
  `df:fill_null_max`, and `df:fill_null_mode` replace nulls in selected
  columns with the matching column aggregate.
- `df:sum_columns`, `df:mean_columns`, `df:min_columns`, `df:max_columns`, and
  `df:count_columns` append row-wise horizontal aggregates.
- `df:product_columns`, `df:any_columns`, `df:all_columns`,
  `df:count_true_columns`, and `df:first_non_null_columns` complete the
  horizontal aggregate family.
- `df:group_count`, `df:group_sum`, `df:group_mean`, `df:group_min`, and
  `df:group_max` aggregate one numeric column per key group.
- `df:group_median`, `df:group_std`, `df:group_var`, `df:group_n_unique`, and
  `df:group_first` add grouped statistics.
- `df:group_last`, `df:group_any`, `df:group_all`, `df:group_count_true`, and
  `df:group_count_false` add grouped edge and Boolean aggregates.
- `df:group_quantile`, `df:group_q1`, `df:group_q3`, `df:group_iqr`, and
  `df:group_range` add grouped quantiles and spread.
- `df:group_min_text`, `df:group_max_text`, `df:group_concat`,
  `df:group_concat_distinct`, and `df:group_count_blank` add grouped text
  aggregates.

#### Schema, columns, and rows

- `df:has_column`, `df:column_dtype`, `df:column_index`,
  `df:is_numeric_column`, and `df:is_temporal_column` expose schema and
  column lookup.
- `df:reorder`, `df:move_column`, `df:swap_columns`, `df:prefix_columns`, and
  `df:suffix_columns` add column layout helpers.
- `df:head_columns`, `df:tail_columns`, `df:slice_columns`,
  `df:take_columns`, and `df:drop_columns` select or drop positional columns
  with 1-based or negative positions.
- `df:has_nulls`, `df:is_constant`, `df:null_fraction`,
  `df:non_null_fraction`, and `df:duplicate_row_count` add null, constancy,
  and duplicate profiling.
- `df:to_i32`, `df:to_i64`, `df:to_f64`, `df:to_str`, and `df:to_bool` append
  dtype-converted columns.
- `df:select_numeric`, `df:select_strings`, `df:select_booleans`,
  `df:select_temporal`, and `df:drop_by_dtype` select or drop columns by dtype
  family.
- `df:drop_constant_columns`, `df:drop_all_null_columns`,
  `df:drop_columns_with_nulls`, `df:drop_duplicate_columns`, and
  `df:drop_columns_by_prefix` remove low-information columns.
- `df:select_columns_by_prefix`, `df:select_columns_by_suffix`,
  `df:select_columns_by_pattern`, `df:drop_columns_by_suffix`, and
  `df:drop_columns_by_pattern` select or drop name groups.
- `df:uppercase_columns`, `df:lowercase_columns`, `df:replace_column_prefix`,
  `df:replace_column_suffix`, and `df:trim_column_names` rename columns in
  bulk.
- `df:row(index)`, `df:drop_row(index)`, `df:duplicate_row(index)`,
  `df:drop_first(n)`, and `df:drop_last(n)` edit single or edge rows.
- `df:column_values`, `df:distinct_values`, `df:first_non_null`,
  `df:last_non_null`, and `df:value_at` read column values.
- `df:row_values`, `df:row_array`, `df:first_row_values`,
  `df:last_row_values`, and `df:cell` read whole rows and single cells.

#### Filters, predicates, and Boolean logic

- `df:any` and `df:all` inspect Boolean columns ignoring nulls; `df:replace`
  substitutes a scalar in selected columns; `df:filter_in` and
  `df:filter_not_in` keep or drop rows matching a non-empty value list.
- `df:filter_true`, `df:filter_false`, `df:filter_null`,
  `df:filter_not_null`, and `df:filter_between` keep conditional row sets.
- `df:filter_eq`, `df:filter_ne`, `df:filter_less`,
  `df:filter_less_equal`, and `df:filter_greater` keep scalar comparisons.
- `df:filter_greater_equal`, `df:filter_contains`,
  `df:filter_starts_with`, `df:filter_ends_with`, and `df:filter_like` keep
  ordered or string matches.
- `df:filter_not_contains`, `df:filter_not_starts_with`,
  `df:filter_not_ends_with`, `df:filter_not_like`, and `df:filter_blank` keep
  negative or blank-string rows.
- `df:filter_regex`, `df:filter_not_regex`, `df:filter_not_blank`,
  `df:filter_eq_column`, and `df:filter_ne_column` filter by regular
  expression or column equality.
- `df:filter_less_column`, `df:filter_less_equal_column`,
  `df:filter_greater_column`, `df:filter_greater_equal_column`, and
  `df:filter_between_columns` filter by two-column order or ranges.
- `df:is_null`, `df:is_not_null`, `df:like`, `df:not_like`, and
  `df:is_blank` append null-state, `LIKE`, and blank-string markers.
- `df:is_positive`, `df:is_negative`, `df:is_zero`, `df:is_even`, and
  `df:is_odd` append numeric sign and parity markers.
- `df:is_below`, `df:is_at_most`, `df:is_above`, `df:is_at_least`, and
  `df:is_approx` append threshold markers with finite bounds.
- `df:equal_columns`, `df:not_equal_columns`, `df:less_columns`,
  `df:less_equal_columns`, and `df:greater_columns` append row-wise
  comparison markers.
- `df:greater_equal_columns`, `df:and_columns`, `df:or_columns`,
  `df:xor_columns`, and `df:not_column` complete row-wise comparison and
  Boolean logic.
- `df:contains`, `df:starts_with`, `df:ends_with`, `df:is_in`, and
  `df:between` append string-match, membership, and inclusive-range markers.
- `df:if_else(condition, true_column, false_column [, name])`,
  `df:if_null(column, fallback [, name])`, `df:if_zero`, `df:if_negative`, and
  `df:if_positive` append conditional value columns.

#### Strings

- `df:trim`, `df:ltrim`, `df:rtrim`, `df:replace_str`, and `df:substr`
  append trimmed, replaced, and 1-based substring columns.
- `df:pad_left`, `df:pad_right`, `df:repeat_str`, `df:reverse_str`, and
  `df:capitalize` append padded, repeated, reversed, and capitalized strings.
- `df:left`, `df:right`, `df:split_part`, `df:strpos`, and `df:char_at`
  append prefixes, suffixes, split fields, positions, and characters.
- `df:strip_prefix`, `df:strip_suffix`, `df:count_substring`, `df:is_alpha`,
  and `df:is_digit` remove affixes, count occurrences, and classify ASCII
  character classes.
- `df:prepend_str`, `df:append_str`, `df:surround_str`, `df:quote_str`, and
  `df:parenthesize` decorate string values with literal affixes.
- `df:regex_match`, `df:not_regex_match`, `df:is_not_blank`,
  `df:is_empty_string`, and `df:is_whitespace` append regex and text-content
  markers; `is_empty_string` avoids colliding with the frame-level
  `df:is_empty()`.
- `df:coalesce(columns [, name])`, `df:concat_str(columns, separator
  [, name])`, `df:lower`, `df:upper`, and `df:length` append first-non-null,
  concatenated, case-converted, and length columns.

#### Numeric, math, and temporal transforms

- `df:abs`, `df:floor`, `df:ceil`, `df:sign`, and
  `df:round(column, decimals [, name])` append rounded numeric columns.
- `df:add`, `df:subtract`, `df:multiply`, `df:divide`, and `df:modulo` append
  scalar arithmetic columns with finite scalars and non-zero divisors.
- `df:standardize`, `df:min_max_scale`, `df:center`, `df:log1p`, and `df:exp`
  add normalization and exponential helpers.
- `df:add_columns`, `df:subtract_columns`, `df:multiply_columns`,
  `df:divide_columns`, and `df:modulo_columns` add row-wise arithmetic.
- `df:sqrt`, `df:cbrt`, `df:ln`, `df:log10`, and `df:pow` append roots,
  logarithms, and finite scalar powers.
- `df:sin`, `df:cos`, `df:tan`, `df:asin`, and `df:acos` append trigonometric
  values.
- `df:degrees`, `df:radians`, `df:cot`, `df:sec`, and `df:atan2` add angle
  conversion and reciprocal/two-argument trigonometry.
- `df:log2`, `df:log(column, base [, name])`, `df:pow_base`,
  `df:root(column, degree [, name])`, and `df:exp10` add base logs, roots, and
  base powers.
- `df:negate`, `df:square`, `df:cube`, `df:reciprocal`, and
  `df:linear(column, factor, offset [, name])` add unary and affine numeric
  transforms.
- `df:trunc`, `df:trunc_to`, `df:fract`, `df:floor_to`, and `df:ceil_to` add
  truncation and fixed-decimal rounding.
- `df:clip_min`, `df:clip_max`, `df:clip_range`, `df:clip_symmetric`, and
  `df:clip_columns` add append-only clipping helpers.
- `df:year`, `df:month`, `df:day`, `df:hour`, and `df:minute` append calendar
  and clock parts from `date` or `datetime` columns.
- `df:quarter`, `df:week`, `df:weekday`, `df:day_of_year`, and `df:second`
  append the remaining calendar and clock parts.
- `df:to_date`, `df:to_datetime`, `df:strftime`, `df:strptime`, and `df:epoch`
  add temporal casts, formatting, parsing, and Unix epoch seconds.

#### Parquet metadata

- `polars.parquet_metadata(path)` returns Parquet version, row count,
  row-group count, writer, and key/value metadata;
  `parquet_num_rows`, `parquet_num_row_groups`, `parquet_created_by`, and
  `parquet_key_value_metadata` expose the same footer fields individually.
- `polars.parquet_column_names`, `parquet_num_columns`,
  `parquet_row_groups`, `parquet_row_group_num_rows`, and
  `parquet_row_group_bytes` inspect the footer schema and row groups.
- `polars.parquet_column_chunks`, `parquet_column_chunk_num_values`,
  `parquet_column_chunk_compressed_bytes`,
  `parquet_column_chunk_uncompressed_bytes`, and
  `parquet_column_chunk_offset` inspect per-column chunk details.
- `polars.parquet_column_chunk_has_index_page`,
  `parquet_column_chunk_index_offset`,
  `parquet_column_chunk_dictionary_offset`,
  `parquet_column_chunk_has_dictionary_page`, and
  `parquet_column_chunk_bloom_filter_offset` expose page-level metadata.
- All Parquet helpers validate 1-based row-group and column indexes, reject
  missing files and non-Parquet files, and return `polars.null` for absent
  optional footer fields.

### Changed

- The C ABI gains additive entry points `pl_dataframe_diff`,
  `pl_dataframe_rechunk`, `pl_dataframe_read_csv_low_memory`,
  `pl_dataframe_write_json_pretty`, `pl_dataframe_cumulative`,
  `pl_dataframe_to_json_pretty`, `pl_dataframe_to_csv`,
  `pl_dataframe_max_chunks`, `pl_dataframe_shrink_to_fit`,
  `pl_dataframe_unnest`, `pl_dataframe_vstack`, `pl_dataframe_hstack`,
  `pl_dataframe_write_parquet_leveled`,
  `pl_dataframe_write_parquet_metadata`, and `pl_parquet_metadata_json`.
  Every earlier signature and default is unchanged.
- `pl_parquet_metadata_json` emits `num_columns`, `column_names`,
  `row_groups`, and per-row-group `column_chunks` with value counts,
  compressed/uncompressed sizes, data-page offsets, index-page flags and
  offsets, dictionary-page flags and offsets, and bloom-filter offsets. Every
  earlier field is unchanged.
- The remaining helpers are built on the existing SQL, select, rename,
  `group_by`, `take`, and frame entry points, so they add no C ABI symbols and
  preserve every earlier default.
- Validation rejects malformed or non-numeric argument tables, empty or
  unknown columns, out-of-range positions and indexes, invalid probabilities,
  non-finite numeric bounds, colliding output names, and closed frames. Every
  new error path is covered by the suite.
- Documentation is updated for every new API in `docs/api.md`, with matching
  status and install text in `README.md` and `RELEASE_NOTES.md`.
- `df:to_csv` keeps default output byte-identical to `write_csv`, and
  `df:is_empty_string` is named to avoid colliding with the frame-level
  `df:is_empty()`.
- Release automation now calls the shared `numeric-lua/.github` release
  workflow on `v*` tags and publishes the versioned rockspec to LuaRocks when
  the API key is configured.
- `./scripts/test.sh` passes 340 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed-prefix and LuaRocks layouts
  for `0.25.0-1`.

### Fixed

- No user-visible fixes were required. The feature work in this release is
  additive over 0.24.0 and changes no existing behavior.

## 0.24.0

- five DataFrame/IO additions:
  - `df:transpose([options])` swaps rows and columns, optionally storing the
    original column names in a `keep_names_as` column; Polars casts values to a
    common supertype;
  - `df:estimated_size()` reports the approximate in-memory byte footprint;
  - `df:is_sorted(columns [, descending [, nulls_last]])` checks the current
    row order against one or more keys, with per-column direction flags;
  - `polars.read_json(..., { ignore_errors = true })` keeps unparsable JSON
    Lines values as nulls and composes with `infer_schema_length` and
    projection;
  - `polars.read_parquet(..., { rechunk = true })` consolidates the result into
    single-chunk columns and composes with `low_memory`, projection, and the
    row window;
- the additive C ABI entry points are `pl_dataframe_transpose`,
  `pl_dataframe_estimated_size`, `pl_dataframe_is_sorted`,
  `pl_dataframe_read_json_full`, and `pl_dataframe_read_parquet_full`; every
  earlier signature and default is unchanged;
- validation covers unknown or empty transpose options, empty transpose inputs,
  malformed or unknown sortedness keys, mismatched or non-boolean descending
  lists, non-boolean `nulls_last`, non-boolean `ignore_errors`, `ignore_errors`
  on JSON arrays, non-boolean `rechunk`, and closed frames;
- tests cover numeric transpose with and without name retention, size and
  sortedness checks on ascending/descending/multi-key frames, lenient JSON
  Lines parsing with narrowing inference and projection, Parquet low-memory and
  rechunk combinations, and every new error path, including the
  installed-prefix smoke test;
- `./scripts/test.sh` passed 185 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed-prefix and LuaRocks layouts
  for 0.24.0-1;
- the 0.24.0 tag is created for this release.

## 0.23.0

- five DataFrame/IO additions:
  - `df:take(indices)` returns rows by a non-empty contiguous list of 1-based
    positions, with negative positions counting from the end; order and
    duplicates are preserved;
  - `df:top_k(k, columns)` keeps the `k` largest rows using descending key
    order with null keys last;
  - `df:bottom_k(k, columns)` keeps the `k` smallest rows using ascending key
    order with null keys last;
  - `polars.read_parquet(..., { low_memory = true })` selects Polars'
    lower-memory reader path without changing the schema or values;
  - `df:to_json({ format = "lines" })` returns JSON Lines text while the
    no-option call keeps the existing JSON array and `to_table()` contract;
- the additive C ABI entry points are `pl_dataframe_take`,
  `pl_dataframe_read_parquet_low_memory`, and
  `pl_dataframe_to_json_format`; every earlier signature and default is
  unchanged, and `top_k`/`bottom_k` are built on the existing SQL entry point;
- validation covers empty, non-contiguous, malformed, zero, fractional,
  non-numeric, out-of-range, and above-`2^53 - 1` take positions, invalid rank
  counts and key lists, non-boolean `low_memory`, unknown `to_json` options and
  formats, and closed frames;
- tests cover positive/negative/repeated take positions, top/bottom ordering
  with null keys and empty/past-end counts, JSON Lines output and array
  round-trips, Parquet low-memory projections and windows, and every new error
  path, including the installed-prefix smoke test;
- `./scripts/test.sh` passed 178 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed-prefix and LuaRocks layouts
  for 0.23.0-1;
- the 0.23.0 tag is created for this release.

## 0.22.0

- five DataFrame/IO additions:
  - `df:fill_null_forward([columns])` carries the previous non-null value into
    each null, leaves leading nulls in place, and supports every-column or
    validated-subset filling;
  - `df:fill_null_backward([columns])` carries the next non-null value into
    each null, leaves trailing nulls in place, and uses the same subset rules;
  - `df:gather_every(n [, offset])` returns the strided row window `offset`,
    `offset+n`, and so on, keeping the schema and returning an empty frame when
    the offset is past the end;
  - `df:null_mask([name])` appends a Boolean marker that is true when any
    column in the row is null, with a default `has_nulls` name;
  - `polars.read_json(..., { infer_schema_length = n })` controls JSON Lines
    schema inference, where `0` scans the whole stream and a positive value
    limits the record window; JSON arrays ignore the setting;
- the additive C ABI entry points are `pl_dataframe_fill_null_forward`,
  `pl_dataframe_fill_null_backward`, `pl_dataframe_gather_every`,
  `pl_dataframe_null_mask`, and `pl_dataframe_read_json_inferred`; every
  earlier signature and default is unchanged;
- validation covers malformed or duplicate fill subsets, closed frames,
  zero/negative/fractional/non-numeric/above-`2^53 - 1` gather counts and
  offsets, empty/colliding/non-string null-mask names, zero-column frames, and
  negative/fractional/non-numeric inference lengths;
- tests cover forward/backward propagation with leading and trailing nulls,
  subset isolation, odd/even/past-end striding, any-null masks with custom
  names and clean frames, JSON Lines inference with `0`, positive windows,
  projections and arrays, and every new error path, including the
  installed-prefix smoke test;
- `./scripts/test.sh` passed 172 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed-prefix and LuaRocks layouts
  for 0.22.0-1;
- the 0.22.0 tag is created for this release.

## 0.21.0

- five DataFrame/IO additions:
  - `df:shift(periods [, columns])` shifts values by a row count, inserting
    nulls at the start for positive periods and at the end for negative ones;
    every column shifts by default, and a validated subset leaves the other
    columns in place;
  - `df:clip(minimum, maximum [, columns])` clamps numeric values to an
    inclusive finite range while preserving nulls and column order; every
    numeric column is clipped by default, explicit subsets must be numeric, and
    non-integral bounds on integer columns are rejected;
  - `df:is_duplicated([name])` appends a Boolean marker that is true for rows
    whose full value repeats, with a default `duplicated` name;
  - `df:is_unique([name])` appends the inverse Boolean marker for rows that
    occur exactly once, with a default `unique` name;
  - `polars.read_csv(..., { infer_schema_length = n })` limits the rows used
    for dtype inference, with `0` forcing every column to `str`; it composes
    with projection, renames, dtypes, row windows, and every earlier option;
- the additive C ABI entry points are `pl_dataframe_shift`,
  `pl_dataframe_clip`, `pl_dataframe_is_duplicated`, `pl_dataframe_is_unique`,
  and `pl_dataframe_read_csv_inferred`; every earlier signature and default is
  unchanged;
- validation covers non-integer shift periods, malformed or duplicate column
  subsets, non-finite or reversed clip bounds, fractional integer clip bounds,
  non-numeric clip columns, empty/colliding/non-string marker names,
  negative/fractional/above-`2^53 - 1` inference lengths, and closed frames;
- tests cover shift direction and subset isolation, clip bounds and null
  preservation on integer and float columns, duplicate/unique marker values and
  custom names, schema inference with `0`, `1`, dtype overrides and combined
  reader options, and every new error path, including the installed-prefix
  smoke test;
- `./scripts/test.sh` passed 164 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed-prefix and LuaRocks layouts
  for 0.21.0-1;
- the 0.21.0 tag is created for this release.

## 0.20.0

- five DataFrame/IO additions:
  - `df:fill_nan(value [, columns])` replaces floating-point NaN values with a
    finite number while leaving nulls untouched, targeting every Float32/Float64
    column by default or a validated column subset;
  - `df:drop_nans([columns])` drops rows containing a NaN in any targeted float
    column while keeping nulls, with the same all-float default and validated
    column subsets;
  - `polars.read_csv(..., { raise_if_empty = false })` reads a file with no
    header and no records as an empty frame instead of raising, while malformed
    files still fail and header-only files keep their header-derived schema;
  - `df:write_csv(..., { include_bom = true })` prepends a UTF-8 byte-order mark
    and composes with the delimiter, header, null-value, line-terminator,
    quote-style, and float-precision options;
  - `df:write_csv(..., { decimal_comma = true })` serializes float fields with a
    comma decimal separator, intended with a semicolon or tab delimiter and
    round-tripping through the reader's existing `decimal_comma` option;
- the additive C ABI entry points are `pl_dataframe_fill_nan`,
  `pl_dataframe_drop_nans`, `pl_dataframe_read_csv_empty_policy`, and
  `pl_dataframe_write_csv_complete`; every earlier signature and default is
  unchanged, and non-float columns in a NaN subset are ignored;
- validation covers non-finite fill values, malformed or duplicate column
  subsets, unknown columns, closed frames, non-boolean `raise_if_empty`,
  `include_bom`, and `decimal_comma`, and malformed files that must still fail
  when empty-file handling is relaxed;
- tests cover NaN replacement and dropping with null preservation, subset
  isolation, empty and header-only CSV reads, UTF-8 BOM output with combined
  writer options, decimal-comma output and round-trips, and every new error
  path, including the installed-prefix smoke test;
- `./scripts/test.sh` passed 156 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed-prefix and LuaRocks layouts
  for 0.20.0-1;
- the 0.20.0 tag is created for this release.

## 0.19.0

- five DataFrame/IO additions:
  - `df:reverse()` returns the rows in reverse order while preserving the
    column names, order, dtypes, and nulls, leaving the input frame unchanged;
  - `df:cast({ column = dtype })` strictly casts one or more columns to the
    supported primitive dtypes, preserving column order; unparsable values fail
    the whole operation instead of becoming null;
  - `df:unique([columns, options])` compares every column by default, or only a
    named subset, and supports `keep = "first"`/`"last"`/`"none"`/`"any"` plus
    `maintain_order = false` for the unstable distinct; the earlier no-argument
    behavior is preserved;
  - `df:explode(columns [, options])` flattens list columns into long form, with
    `keep_nulls` and `empty_as_null` controlling the row produced for null and
    empty lists; non-list columns are rejected before Polars runs;
  - `polars.read_csv(..., { skip_rows_after_header = n, decimal_comma = true })`
    drops data rows after the header before `n_rows` applies and parses a comma
    as the decimal separator, composing with every earlier reader option;
- the additive C ABI entry points are `pl_dataframe_reverse`,
  `pl_dataframe_cast`, `pl_dataframe_unique`, `pl_dataframe_explode`, and
  `pl_dataframe_read_csv_extended`; every earlier signature and default is
  unchanged;
- validation covers empty and malformed cast mappings, unsupported dtypes,
  unknown or duplicate columns, strict conversion failures, invalid unique keep
  strategies and option types, non-contiguous subsets, non-list explode columns,
  invalid explode flags, negative or fractional post-header counts, and
  non-boolean `decimal_comma`;
- tests cover reversed row order and input immutability, dtype and value casts,
  keep strategies including `none` and unstable ordering, list explode with
  null/empty lists and both flags, post-header windows combined with `n_rows`,
  decimal-comma parsing with projection and windows, and every new error path;
- `./scripts/test.sh` passed 147 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed-prefix and LuaRocks layouts
  for 0.19.0-1;
- the 0.19.0 tag is created for this release.

## 0.18.0

- five DataFrame/IO additions:
  - `df:drop_nulls([columns])` accepts a single column or a non-empty list and
    drops rows whose nulls occur in those columns only; no argument keeps the
    earlier all-column behavior, and unknown, duplicate, empty, or malformed
    names and non-contiguous lists are rejected;
  - `df:fill_null(value [, columns])` fills nulls with a finite number, string,
    or boolean, optionally limited to selected columns; `nil`, `"zero"`, and
    `"one"` keep the earlier `0`/`1` aliases, while SQL-literal escaping makes
    strings containing quotes safe and non-finite numbers, NUL bytes, invalid
    types, and bad subsets explicit errors;
  - `df:value_counts(columns [, options])` counts distinct combinations of one
    or more key columns, appends a `count` column, sorts by count descending
    with deterministic key tie-breaks, and supports `sort = false` and a custom
    count-column `name`;
  - `polars.read_csv(..., { truncate_ragged_lines = true, ignore_errors = true })`
    truncates rows wider than the header and turns values Polars cannot parse
    into nulls instead of failing the whole read; both flags compose with every
    earlier reader option and reject non-boolean values;
  - `df:write_csv(..., { float_precision = n })` writes float columns with `n`
    digits after the decimal point, including `0`, and composes with the
    delimiter, header, null-value, line-terminator, and quote-style options;
- the additive C ABI entry points are `pl_dataframe_read_csv_lenient` and
  `pl_dataframe_write_csv_precise`; every earlier reader and writer signature
  and default is unchanged;
- validation covers non-contiguous and unknown column subsets, duplicate names,
  count-name collisions, non-boolean lenient flags, non-finite fill values, NUL
  fill strings, negative/fractional/non-numeric/above-`2^53 - 1` float
  precision, closed frames, and filesystem/parse failures;
- tests cover column-scoped null handling, literal and boolean fills, quoted
  fill strings, sorted and unsorted value counts, custom count names, truncated
  ragged rows, recovered parse errors, float precision including zero and
  combined writer options, and the installed-tree path through the prefix smoke
  test and LuaRocks check;
- `./scripts/test.sh` passed 137 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validate the installed-prefix and LuaRocks layouts
  for 0.18.0-1;
- the 0.18.0 tag is created for this release.

## 0.17.0

- five DataFrame/IO additions:
  - `df:tail(n)` returns the last `n` rows with the head defaults, and
    `df:slice(offset, length)` supports negative offsets from the end plus
    empty and past-end windows;
  - `df:with_row_index([name, offset])` prepends a zero-based row-index column,
    defaults to `index`/`0`, and rejects empty, colliding, or invalid names and
    offsets;
  - `polars.read_csv(..., { try_parse_dates = true })` lets Polars infer ISO
    date and datetime columns instead of strings, composing with projection,
    dtype overrides, null markers, renames, row windows, and encoding;
  - `df:write_csv(..., { quote_style = ... })` accepts `necessary`, `always`,
    `non_numeric`/`non-numeric`, and `never`, case-insensitively;
  - `polars.read_json(path, options)` and `df:write_json(path, options)` read
    and write JSON arrays or JSON Lines with `format = "array"`/`"lines"`
    aliases and an optional read-time `columns` projection;
- the additive C ABI entry points are `pl_dataframe_tail`,
  `pl_dataframe_slice`, `pl_dataframe_with_row_index`,
  `pl_dataframe_read_csv_parsed`, `pl_dataframe_write_csv_configured`,
  `pl_dataframe_read_json`, and `pl_dataframe_write_json`; every earlier
  signature and default is unchanged;
- the date/datetime Polars features are enabled so `try_parse_dates` produces
  real `date`/`datetime` dtypes; `QuoteStyle::Always` writes an empty null as
  `""`, which reads back as an empty string unless a `null_value` is used;
- validation covers non-integer and above-`2^53 - 1` counts/offsets, row-index
  collisions, non-boolean date inference, unknown quote styles and JSON
  formats, malformed projections, missing/malformed files, closed frames, and
  filesystem failures;
- tests cover tail/slice windows, row-index offsets and collisions, CSV date
  inference and its option combinations, every quote style and combined writer
  options, JSON array/JSON Lines reads and writes, projections, malformed
  options/files, and the installed-tree path through the prefix smoke test;
- `./scripts/test.sh` passed 125 tests; `./scripts/smoke.sh` and
  `./scripts/rockspec.sh` validated the installed-prefix and LuaRocks layouts
  for 0.17.0-1;
- the 0.17.0 tag is created for this release.

## 0.16.0

- `polars.read_parquet(path, options)` accepts `columns` as a single name or a
  non-empty list of names, applied as a read-time projection in the requested
  order, and `skip_rows`/`n_rows` as a non-negative row window over the data
  rows; `n_rows = 0` keeps the file schema and a window past the end returns an
  empty frame;
- the additive `pl_dataframe_read_parquet_options` C ABI entry point carries
  the projection and row window; `pl_dataframe_read_parquet` keeps its
  signature and reads every row and column;
- `df:write_parquet(path, options)` accepts `compression` (`zstd` default,
  `snappy`, `gzip`, `brotli`, `lz4`/`lz4-raw`, `uncompressed`/`none`, matched
  case-insensitively), `statistics = false` to skip column statistics, and
  positive `row_group_size`/`data_page_size` chunk controls in rows and bytes;
- the additive `pl_dataframe_write_parquet_options` C ABI entry point carries
  the compression codec, statistics flag, and chunk sizes; the earlier writer
  keeps its Zstd/statistics/default-chunking signature and defaults;
- option validation rejects unknown keys, non-string or empty projections,
  duplicate and missing columns, negative or fractional row windows, unknown
  codec names, non-boolean statistics, and non-positive or fractional chunk
  sizes; closed frames and filesystem failures keep their explicit errors;
- tests cover projection order, empty and past-end windows, every compression
  codec plus aliases/case folding, statistics and chunk-size combinations,
  malformed reader/writer options, missing files, closed frames, filesystem
  failures, and the installed-tree path through the prefix smoke test;
- `./scripts/test.sh` passed 107 tests and `./scripts/smoke.sh` passed the
  installed-prefix check; `./scripts/rockspec.sh` built the local crate
  incrementally, installed the 0.16.0-1 rock through LuaRocks, and loaded it,
  and a repeated check reused the bridge and content stamp without a Cargo
  rebuild;
- no tag or package publish is performed for this release.

## 0.15.0

- `polars.read_csv(path, options)` accepts `null_values` as a table mapping
  column names to one marker each; named markers are read as null only in
  their own column, while empty fields remain null in every column, and the
  map composes with projection, dtype overrides, positional renames, the row
  window, and UTF-8 lossy decoding;
- the additive `pl_dataframe_read_csv_named_nulls` C ABI entry point combines
  every earlier reader option, including the encoding and positional rename
  list, with parallel `null_columns`/`null_values` arrays; earlier reader
  entry points keep their signatures and defaults;
- malformed per-column maps (mixed list and column keys, non-string keys,
  empty column names, and non-string or empty markers), markers outside the
  projection, and markers naming columns absent from the file are rejected
  with explicit Lua errors;
- tests cover per-column scoping, empty-field nulls, combinations with
  projection/dtypes/renames/row windows/lossy decoding, malformed maps, a
  marker outside the projection, and an unknown marker column; the
  installed-tree smoke test exercises per-column markers through both the
  prefix and LuaRocks layouts;
- `./scripts/test.sh`, `./scripts/smoke.sh`, and `./scripts/rockspec.sh` were
  run for the release; the LuaRocks check reused the native bridge, and a
  repeated check reused the installed tree without a Cargo rebuild;
- no tag or package publish was performed for this release;
- 99 tests.

## 0.14.0

- `polars.read_csv(path, options)` accepts `rename_columns`, a non-empty,
  contiguous list of replacement names applied positionally to the columns of
  the returned frame; it composes with projection, dtype overrides, null
  markers, and the row window, and fewer names rename only that prefix;
- `polars.read_csv(path, options)` accepts `encoding = "utf8"` (default) or
  `"utf8-lossy"`, matched case-insensitively; lossy mode replaces invalid UTF-8
  bytes with `U+FFFD` instead of failing the read;
- the additive `pl_dataframe_read_csv_encoded` C ABI entry point combines the
  row window and every earlier reader option with a text encoding, and the
  additive `pl_dataframe_read_csv_renamed` entry point adds the positional
  rename list; earlier reader entry points keep their signatures and defaults;
- `df:write_csv(path, options)` accepts `line_terminator`, either `"\n"` (the
  default) or `"\r\n"`; the additive `pl_dataframe_write_csv_full` C ABI entry
  point combines it with the delimiter, header, and null-value writer options,
  and earlier writer entry points keep their signatures and defaults;
- invalid encoding names, malformed rename lists, rename results that collide
  with an existing or duplicate column name, more names than the frame has
  columns, and unsupported line terminators are rejected before or just after
  the read, with explicit Lua errors for option-shape mistakes;
- tests cover positional renames on headed and headerless input, rename
  collisions and width errors, strict and lossy decoding with replacement-byte
  assertions, combinations with projection/dtypes/null markers/row windows, and
  CRLF output round-trips through the reader; the installed-tree smoke test
  exercises the new reader and writer options through both the prefix and
  LuaRocks layouts;
- `./scripts/test.sh`, `./scripts/smoke.sh`, and `./scripts/rockspec.sh` were
  run for the release; the first LuaRocks check repaired the changed content
  stamp, and a repeated check reused the installed tree without a Cargo
  rebuild;
- 95 tests.

## 0.13.0

- `polars.read_csv(path, options)` accepts `skip_rows` and `n_rows`, a
  non-negative row window: `skip_rows` drops CSV rows before the header is
  parsed and `n_rows` limits the data rows read after it; `n_rows = 0` keeps the
  header-derived schema and an absent `n_rows` reads the remaining rows;
- the additive `pl_dataframe_read_csv_row_window` C ABI entry point combines
  the full reader configuration (delimiter, header, quote, comment, projection,
  dtype overrides, and null markers) with `uint64_t skip_rows` and
  `int64_t n_rows`, where `-1` means all remaining rows; earlier reader entry
  points keep their signatures and defaults;
- negative, fractional, non-numeric, and above-`2^53 - 1` row-window values are
  rejected in Lua before the bridge is called, and the bridge rejects other
  negative `n_rows` sentinels;
- tests cover leading preamble rows, row limits, empty and past-end windows,
  headerless input, and combinations with projection, dtype overrides, and
  null markers; the installed-tree smoke test exercises a combined row-window
  read through both the prefix and LuaRocks layouts;
- `./scripts/test.sh`, `./scripts/smoke.sh`, and `./scripts/rockspec.sh` were
  run for the release; a repeated LuaRocks check reused the unchanged content
  stamp without a Cargo rebuild;
- 85 tests.

## 0.12.0

- `polars.read_csv(path, options)` accepts `null_values`, a literal marker
  string or a non-empty list of markers that are read as null in every column;
  markers are compared after surrounding CSV quotes are removed, and empty
  fields remain null by default;
- the additive `pl_dataframe_read_csv_null_values` C ABI entry point combines
  the existing projection and dtype overrides with the null markers; earlier
  reader entry points keep their signatures and defaults;
- markers are validated eagerly: an invalid option type, an empty string or
  list, non-string or empty entries, a list with holes, and duplicate markers
  are errors;
- tests cover single and multiple markers, quote/comment/delimiter/headerless
  combinations, projection and dtype overrides, writer round-trips, and the
  error paths; the installed-tree smoke test reads markers through both the
  prefix and LuaRocks layouts;
- 79 tests.

## 0.11.0

- `df:write_csv(path, options)` accepts a one-byte `delimiter`, a `header`
  boolean (default `true`; `false` omits the header row), and a literal
  `null_value` placeholder for null fields (default the empty string);
- the additive `pl_dataframe_write_csv_options` C ABI entry point carries the
  writer settings; `pl_dataframe_write_csv` keeps its comma/header/empty-null
  signature and defaults;
- writer options are validated eagerly: unknown fields, a non-boolean `header`,
  invalid one-byte delimiters, and a `null_value` containing the delimiter,
  `"`, NUL, newline, or carriage return are errors;
- tests cover semicolon and headerless round-trips, the literal null
  placeholder, unchanged default bytes, option validation, closed-frame and
  filesystem errors, and the installed-tree writer path;
- `scripts/rockspec.sh` now defaults to the ignored `.luarocks-tree/`
  directory, so repeated LuaRocks validation reuses the install stamp;
  `POLARS_LUA_ROCK_TREE` selects another tree and `POLARS_LUA_ROCK_FORCE=1`
  still forces a reinstall;
- 73 tests.

## 0.10.0

- `polars.read_csv(path, options)` accepts `dtypes`, a table that overrides
  inferred dtypes by column name; supported dtypes are `bool`, `i32`, `i64`,
  `u32`, `u64`, `f32`, `f64`, and `str`, with long aliases and
  case-insensitive matching;
- the additive `pl_dataframe_read_csv_typed` C ABI entry point carries both a
  column projection and `column`/`dtype` override pairs; earlier reader entry
  points keep their signatures and defaults;
- overrides are validated eagerly: unsupported dtype names, empty tables,
  non-string keys/values, an override outside the projection, a duplicate
  override, and an override for a column absent from the file are errors;
- tests cover dtype changes on inferred columns, string and numeric overrides,
  aliases and integer widths, projection and headerless combinations,
  quote/comment combinations, unknown/unprojected columns, and unparsable
  values;
- `scripts/rockspec.sh` records a content stamp in a reused
  `POLARS_LUA_ROCK_TREE` and skips `luarocks make` when the rockspec, Lua
  modules, install script, and native bridge are unchanged;
  `POLARS_LUA_ROCK_FORCE=1` forces a reinstall;
- the installed-tree smoke test exercises a projected dtype override;
- 68 tests.

## 0.9.0

- `polars.read_csv(path, options)` accepts `columns` as a single column name or
  a list of names; Polars applies the projection at read time and the returned
  frame keeps the requested order;
- the additive `pl_dataframe_read_csv_projected` C ABI entry point carries the
  projection; `pl_dataframe_read_csv`, `pl_dataframe_read_csv_options`, and
  `pl_dataframe_read_csv_ex` keep their signatures and defaults;
- projection validation rejects empty lists, non-string or empty entries,
  duplicate names, and unknown columns;
- tests cover projection order, single-column selection, headerless and
  quote/comment combinations, projecting every column, and the error paths;
- `scripts/check-version.sh` cross-checks `Cargo.toml`, `Cargo.lock`,
  `polars.lua`, the rockspec name/version/tag, README, API docs, and release
  notes; `scripts/rockspec.sh` runs it before installing and honors
  `POLARS_LUA_ROCK_TREE` for repeatable incremental validation;
- the installed-tree smoke test exercises a projected read;
- 62 tests.

## 0.8.0

- `polars.read_csv(path, options)` accepts a one-byte `quote` character and a
  one-byte `comment` prefix; `quote = false`/`quote = ""` disables quote
  parsing and `comment = false`/`comment = ""` disables comment skipping;
- the additive `pl_dataframe_read_csv_ex` C ABI entry point carries the quote
  and comment controls; `pl_dataframe_read_csv` and
  `pl_dataframe_read_csv_options` keep their signatures and defaults;
- option validation rejects multi-byte and control-byte quote/comment values,
  and rejects a quote or comment byte that collides with the delimiter or with
  each other;
- tests cover single-quote escaping, disabled quote parsing, comment lines
  before the header and between rows, combined delimiter/header/quote/comment
  options, invalid option values, and malformed CSV under the new options;
- `scripts/ensure-bridge.sh` reuses a release bridge newer than the Rust inputs
  and rebuilds only missing or stale bridges; `test.sh`, `rockspec.sh`,
  `install.sh`, and the rockspec build command share it, so LuaRocks
  validation is incremental instead of triggering repeated cold builds;
- `scripts/build.sh` now defaults to one Cargo job;
- 56 tests.

## 0.7.0

- `polars.read_csv(path, options)` accepts a one-byte `delimiter` and a
  `header` boolean; the new `pl_dataframe_read_csv_options` C ABI entry point
  keeps the old comma/header reader available;
- tests cover semicolon- and pipe-delimited reads, headerless input with
  Polars-generated column names, invalid options, and malformed CSV files;
- the LuaRocks source rockspec installs Lua modules through `$(LUADIR)` and the
  native bridge through `$(LIBDIR)` instead of staging everything under the
  rock metadata directory;
- the Lua loader also searches `package.cpath` directories for
  `libpolars_lua`, so a LuaRocks tree loads without `POLARS_LUA_LIB`;
- `scripts/install-rock.sh` stages the rock files and `scripts/rockspec.sh`
  validates the LuaRocks install path in a temporary tree;
- `drop_nulls()` and `fill_null()` SQL-backed null handling;
- `iter_rows()`, `column_names()`, and `is_empty()` frame helpers;
- `unique()` and `null_count()`;
- 50 tests.

## 0.6.0

- LuaRocks source rockspec and `make install` flow;
- install smoke covers the LuaRocks/prefix layout.

## 0.5.0

- ordered `df:columns()` and stable column order;
- writer round-trip and failure-path tests;
- prefix install/smoke workflow and default library discovery fix.

## 0.4.0

- CSV and Parquet writers;
- drop/rename/with_columns helpers;
- 32 tests.

## 0.3.0

- eager full/outer, semi, anti, and cross joins;
- join-type tests;
- 31 tests.

## 0.2.0

- eager inner/left joins.
