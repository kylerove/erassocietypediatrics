#!/usr/bin/env Rscript

# Generate a deterministic SVG map of institutions represented by approved
# contributors. This script uses local YAML data and embedded, simplified land
# polygons: it never geocodes or performs a network request.

options(stringsAsFactors = FALSE, warn = 1)

required_r_version <- "4.6.2"
required_yaml_version <- "2.3.12"

fail <- function(message) {
  writeLines(paste0("Contributor institution map: ", message), con = stderr())
  quit(save = "no", status = 1L, runLast = FALSE)
}

warn_map <- function(message) {
  writeLines(paste0("Contributor institution map warning: ", message), con = stderr())
}

usage <- function() {
  paste(
    "Usage:",
    "  Rscript _r/generate-contributor-institution-map.R",
    "    [--contributors DIRECTORY] [--institutions DIRECTORY] [--output PATH]",
    sep = "\n"
  )
}

parse_args <- function(args) {
  values <- list(
    contributors = "_data/contributors",
    institutions = "_data/institutions",
    output = "assets/generated/contributor-institutions-map.svg"
  )

  if (length(args) == 0L) {
    return(values)
  }

  index <- 1L
  while (index <= length(args)) {
    flag <- args[[index]]
    if (flag %in% c("--help", "-h")) {
      writeLines(usage())
      quit(save = "no", status = 0L, runLast = FALSE)
    }

    key <- switch(
      flag,
      "--contributors" = "contributors",
      "--institutions" = "institutions",
      "--output" = "output",
      NULL
    )
    if (is.null(key)) {
      fail(paste0("unknown argument `", flag, "`.\n", usage()))
    }
    if (index == length(args)) {
      fail(paste0("missing value after `", flag, "`.\n", usage()))
    }

    values[[key]] <- args[[index + 1L]]
    index <- index + 2L
  }

  values
}

mask_yaml_strings_and_comments <- function(line) {
  characters <- strsplit(line, "", fixed = TRUE)[[1L]]
  if (length(characters) == 0L) {
    return("")
  }

  masked <- characters
  quote <- NULL
  index <- 1L
  while (index <= length(characters)) {
    character <- characters[[index]]

    if (is.null(quote)) {
      if (character %in% c("\"", "'")) {
        quote <- character
        masked[[index]] <- " "
      } else if (identical(character, "#") &&
                 (index == 1L || grepl("[[:space:]]", characters[[index - 1L]]))) {
        masked[index:length(masked)] <- " "
        break
      }
    } else {
      masked[[index]] <- " "
      if (identical(quote, "\"") && identical(character, "\\")) {
        if (index < length(characters)) {
          index <- index + 1L
          masked[[index]] <- " "
        }
      } else if (identical(quote, "'") && identical(character, "'") &&
                 index < length(characters) && identical(characters[[index + 1L]], "'")) {
        index <- index + 1L
        masked[[index]] <- " "
      } else if (identical(character, quote)) {
        quote <- NULL
      }
    }

    index <- index + 1L
  }

  if (!is.null(quote)) {
    fail("encountered an unterminated quoted scalar during YAML preflight")
  }
  paste0(masked, collapse = "")
}

leading_space_count <- function(line) {
  match <- regexpr("[^ ]", line)
  if (match[[1L]] == -1L) nchar(line, type = "chars") else match[[1L]] - 1L
}

contains_yaml_node_token <- function(line, symbol, require_name = TRUE) {
  escaped_symbol <- paste0("\\", symbol)
  suffix <- if (require_name) "[^[:space:]\\[\\]{},]+" else ""
  patterns <- c(
    paste0("^[[:space:]]*", escaped_symbol, suffix),
    paste0("^[[:space:]]*[-?][[:space:]]+", escaped_symbol, suffix),
    paste0(":[[:space:]]*", escaped_symbol, suffix),
    paste0("[\\[\\{,][[:space:]]*", escaped_symbol, suffix)
  )
  any(vapply(patterns, grepl, logical(1L), x = line, perl = TRUE))
}

validate_yaml_source <- function(lines, file_label) {
  if (length(lines) == 0L) {
    fail(paste0("YAML file is empty: ", file_label))
  }
  if (any(!validUTF8(lines))) {
    fail(paste0("YAML file is not valid UTF-8: ", file_label))
  }

  block_parent_indent <- NULL
  saw_content <- FALSE
  saw_document_start <- FALSE
  saw_document_end <- FALSE

  for (line_number in seq_along(lines)) {
    raw_line <- lines[[line_number]]
    trimmed_raw <- trimws(raw_line, which = "both")
    indentation <- leading_space_count(raw_line)

    if (!is.null(block_parent_indent)) {
      if (identical(trimmed_raw, "") || indentation > block_parent_indent) {
        next
      }
      block_parent_indent <- NULL
    }

    code <- mask_yaml_strings_and_comments(raw_line)
    trimmed <- trimws(code, which = "both")
    if (identical(trimmed, "")) {
      next
    }

    location <- paste0(file_label, ":", line_number)
    if (grepl("^%", trimmed)) {
      fail(paste0(location, " uses a YAML directive; directives are not supported"))
    }
    if (identical(trimmed, "---")) {
      if (saw_document_start || saw_content || saw_document_end) {
        fail(paste0(location, " starts an additional YAML document"))
      }
      saw_document_start <- TRUE
      next
    }
    if (identical(trimmed, "...")) {
      if (saw_document_end) {
        fail(paste0(location, " repeats the YAML document-end marker"))
      }
      saw_document_end <- TRUE
      next
    }
    if (saw_document_end) {
      fail(paste0(location, " contains content after the YAML document-end marker"))
    }

    if (contains_yaml_node_token(code, "&")) {
      fail(paste0(location, " uses a YAML anchor; anchors are not supported"))
    }
    if (contains_yaml_node_token(code, "*")) {
      fail(paste0(location, " uses a YAML alias; aliases are not supported"))
    }
    if (contains_yaml_node_token(code, "!", require_name = FALSE)) {
      fail(paste0(location, " uses a YAML tag; custom and explicit tags are not supported"))
    }
    merge_key <- grepl(
      "(^[[:space:]]*|^[[:space:]]*-[[:space:]]+|[\\{,][[:space:]]*)<<[[:space:]]*:",
      code,
      perl = TRUE
    ) || grepl("^[[:space:]]*\\?[[:space:]]+<<[[:space:]]*$", code, perl = TRUE)
    if (merge_key) {
      fail(paste0(location, " uses a YAML merge key; merge keys are not supported"))
    }

    saw_content <- TRUE
    if (grepl("(^|:[[:space:]]+|-[[:space:]]+)[>|][0-9+-]*[[:space:]]*$", code, perl = TRUE)) {
      block_parent_indent <- indentation
    }
  }

  invisible(NULL)
}

assert_runtime_dependencies <- function() {
  installed_r_version <- as.character(getRversion())
  if (!identical(installed_r_version, required_r_version)) {
    fail(paste0(
      "R ", required_r_version, " is required; found ", installed_r_version,
      ". Restore the runtime recorded in renv.lock."
    ))
  }

  if (!requireNamespace("yaml", quietly = TRUE)) {
    fail(
      paste0(
        "the pinned R package `yaml` ", required_yaml_version,
        " is required to read map data"
      )
    )
  }
  installed_version <- as.character(utils::packageVersion("yaml"))
  if (!identical(installed_version, required_yaml_version)) {
    fail(paste0(
      "R package `yaml` ", required_yaml_version, " is required; found ",
      installed_version, ". Update the documented pin only after deterministic-output tests."
    ))
  }
}

read_yaml_records <- function(path, label, file_prefix) {
  if (!dir.exists(path)) {
    fail(paste0(label, " directory does not exist: ", path))
  }

  assert_runtime_dependencies()

  entries <- sort(
    list.files(
      path,
      full.names = TRUE,
      recursive = FALSE,
      all.files = TRUE,
      no.. = TRUE
    ),
    method = "radix"
  )
  if (length(entries) == 0L) {
    return(list())
  }

  # Git cannot retain an empty directory. Permit a sole, regular `.gitkeep`
  # sentinel so the canonical entity directories can exist before Milestone 3
  # content is authored. Once an entity is present, the sentinel must be
  # removed; every other directory entry remains an error.
  if (length(entries) == 1L && identical(basename(entries[[1L]]), ".gitkeep")) {
    sentinel_path <- entries[[1L]]
    is_symlink <- !identical(Sys.readlink(sentinel_path), "")
    is_regular_file <- isTRUE(file_test("-f", sentinel_path))
    if (!is_symlink && is_regular_file) {
      return(list())
    }
  }

  records <- vector("list", length(entries))
  for (index in seq_along(entries)) {
    file_path <- entries[[index]]
    file_label <- basename(file_path)
    expected_pattern <- paste0("^", file_prefix, "-([1-9][0-9]*)[.]yml$")
    filename_match <- regexec(expected_pattern, file_label)
    filename_parts <- regmatches(file_label, filename_match)[[1L]]
    is_symlink <- !identical(Sys.readlink(file_path), "")
    is_regular_file <- isTRUE(file_test("-f", file_path))
    if (length(filename_parts) != 2L || is_symlink || !is_regular_file) {
      fail(paste0(
        label, " directory contains an unsupported entry `", file_label,
        "`; expected a regular, non-symlink file named `",
        file_prefix, "-<positive-integer-id>.yml`, or a sole regular `.gitkeep` sentinel"
      ))
    }

    yaml_lines <- tryCatch(
      readLines(file_path, warn = TRUE, encoding = "UTF-8"),
      error = function(error) {
        fail(paste0(
          "could not read ", label, " file `", file_path, "`: ",
          conditionMessage(error)
        ))
      }
    )
    validate_yaml_source(yaml_lines, file_label)

    record <- tryCatch(
      yaml::yaml.load(
        paste(yaml_lines, collapse = "\n"),
        error.label = file_path,
        eval.expr = FALSE,
        handlers = list(
          seq = function(items) structure(items, class = c("yaml_sequence", "list"))
        )
      ),
      error = function(error) {
        fail(paste0(
          "could not read ", label, " file `", file_path, "`: ",
          conditionMessage(error)
        ))
      }
    )

    if (is.null(record)) {
      fail(paste0(label, " file is empty: ", file_label))
    }
    if (!is.list(record) || inherits(record, "yaml_sequence") ||
        is.null(names(record)) || any(names(record) == "")) {
      fail(paste0(label, " file must contain one top-level YAML mapping: ", file_label))
    }
    if (anyDuplicated(names(record))) {
      fail(paste0(label, " file contains duplicate field names: ", file_label))
    }
    attr(record, "source_file") <- file_label
    attr(record, "filename_id") <- filename_parts[[2L]]
    records[[index]] <- record
  }
  records
}

record_label <- function(rows, index, label) {
  source_file <- attr(rows[[index]], "source_file")
  if (is.null(source_file)) paste0(label, " record ", index) else paste0(label, " file `", source_file, "`")
}

require_fields <- function(rows, fields, label) {
  if (length(rows) == 0L) {
    return(invisible(NULL))
  }

  for (index in seq_along(rows)) {
    missing_fields <- setdiff(fields, names(rows[[index]]))
    if (length(missing_fields) > 0L) {
      fail(paste0(
        record_label(rows, index, label),
        " is missing required field(s): ",
        paste(missing_fields, collapse = ", ")
      ))
    }
  }
  invisible(NULL)
}

scalar_character <- function(value, field, rows, label, row_index, allow_blank = TRUE) {
  context <- record_label(rows, row_index, label)
  if (is.null(value)) {
    if (allow_blank) {
      return("")
    }
    fail(paste0(context, " has a blank `", field, "` value"))
  }
  if (length(value) != 1L || is.list(value) || is.na(value)) {
    fail(paste0(context, " field `", field, "` must be a scalar value"))
  }

  normalized <- trimws(as.character(value), which = "both")
  if (!allow_blank && identical(normalized, "")) {
    fail(paste0(context, " has a blank `", field, "` value"))
  }
  normalized
}

extract_scalar_field <- function(rows, field, label, allow_blank = TRUE) {
  if (length(rows) == 0L) {
    return(character())
  }
  vapply(
    seq_along(rows),
    function(index) scalar_character(
      rows[[index]][[field]], field, rows, label, index, allow_blank
    ),
    character(1L),
    USE.NAMES = FALSE
  )
}

validate_filename_ids <- function(rows, ids, label, id_field) {
  if (length(rows) == 0L) {
    return(invisible(NULL))
  }
  for (index in seq_along(rows)) {
    filename_id <- attr(rows[[index]], "filename_id")
    if (!identical(ids[[index]], filename_id)) {
      fail(paste0(
        record_label(rows, index, label), " has `", id_field, ": ", ids[[index]],
        "`, which does not match filename ID ", filename_id
      ))
    }
  }
  invisible(NULL)
}

validate_approval <- function(values, label) {
  allowed <- c("APPROVED", "NOT APPROVED")
  invalid <- unique(values[!(values %in% allowed)])
  if (length(invalid) > 0L) {
    shown <- ifelse(invalid == "", "<blank>", invalid)
    fail(paste0(
      label,
      " contains invalid approved value(s): ",
      paste(shown, collapse = ", "),
      ". Allowed values are APPROVED and NOT APPROVED."
    ))
  }
}

validate_ids <- function(values, label) {
  invalid <- unique(values[!grepl("^[1-9][0-9]*$", values)])
  if (length(invalid) > 0L) {
    shown <- ifelse(invalid == "", "<blank>", invalid)
    fail(paste0(label, " contains invalid ID(s): ", paste(shown, collapse = ", ")))
  }
  if (anyDuplicated(values)) {
    duplicates <- unique(values[duplicated(values)])
    fail(paste0(label, " contains duplicate ID(s): ", paste(duplicates, collapse = ", ")))
  }
}

validate_yaml_integer_field <- function(rows, field, label) {
  if (length(rows) == 0L) {
    return(invisible(NULL))
  }
  for (index in seq_along(rows)) {
    value <- rows[[index]][[field]]
    is_integer_value <- length(value) == 1L && !is.list(value) && !is.na(value) &&
      (is.integer(value) || (is.numeric(value) && is.finite(value) && value == floor(value)))
    if (!is_integer_value) {
      fail(paste0(record_label(rows, index, label), " field `", field, "` must be a YAML integer"))
    }
  }
  invisible(NULL)
}

parse_id_array <- function(value, contributor_id) {
  if (is.null(value) || length(value) == 0L) {
    fail(paste0("contributor ", contributor_id, " has no institution_id"))
  }

  if (!inherits(value, "yaml_sequence")) {
    fail(paste0("contributor ", contributor_id, " institution_id must be a YAML array"))
  }
  invalid_item <- vapply(
    value,
    function(item) {
      length(item) != 1L || is.list(item) || is.na(item) ||
        !(is.integer(item) || (is.numeric(item) && is.finite(item) && item == floor(item)))
    },
    logical(1L)
  )
  if (any(invalid_item)) {
    fail(paste0("contributor ", contributor_id, " institution_id must contain only YAML integers"))
  }
  ids <- vapply(value, as.character, character(1L), USE.NAMES = FALSE)
  ids <- trimws(ids, which = "both")
  if (length(ids) == 0L || any(ids == "") || any(!grepl("^[1-9][0-9]*$", ids))) {
    fail(paste0(
      "contributor ", contributor_id,
      " has an invalid institution_id array"
    ))
  }
  if (anyDuplicated(ids)) {
    fail(paste0("contributor ", contributor_id, " repeats an institution_id"))
  }
  ids
}

parse_decimal <- function(value, field, institution_id) {
  decimal_pattern <- "^[+-]?([0-9]+([.][0-9]+)?|[.][0-9]+)$"
  if (identical(value, "") || !grepl(decimal_pattern, value)) {
    fail(paste0(
      "approved referenced institution ", institution_id,
      " has invalid ", field, " `", value, "`; a decimal value is required"
    ))
  }

  number <- suppressWarnings(as.numeric(value))
  if (!is.finite(number)) {
    fail(paste0("institution ", institution_id, " has non-finite ", field))
  }
  number
}

xml_escape <- function(value) {
  value <- gsub("&", "&amp;", value, fixed = TRUE)
  value <- gsub("<", "&lt;", value, fixed = TRUE)
  value <- gsub(">", "&gt;", value, fixed = TRUE)
  value <- gsub('"', "&quot;", value, fixed = TRUE)
  gsub("'", "&apos;", value, fixed = TRUE)
}

format_coordinate <- function(value) {
  formatC(value, format = "f", digits = 2L, decimal.mark = ".")
}

map_width <- 1200
map_height <- 600
map_left <- 36
map_right <- 1164
map_top <- 30
map_bottom <- 570
latitude_max <- 85
latitude_min <- -60

project_points <- function(points) {
  longitude <- points[, 1L]
  latitude <- points[, 2L]
  x <- map_left + ((longitude + 180) / 360) * (map_right - map_left)
  y <- map_top + ((latitude_max - latitude) / (latitude_max - latitude_min)) * (map_bottom - map_top)
  cbind(x, y)
}

polygon_path <- function(points) {
  projected <- project_points(points)
  commands <- paste(
    format_coordinate(projected[, 1L]),
    format_coordinate(projected[, 2L]),
    sep = ","
  )
  paste0("M", commands[[1L]], " L", paste(commands[-1L], collapse = " L"), " Z")
}

# Coarse polygons are intentionally embedded so generation remains offline and
# reproducible. They provide geographic context rather than boundary accuracy.
land_polygons <- list(
  north_america = matrix(c(
    -168, 71, -150, 72, -135, 68, -124, 58, -124, 49, -117, 32,
    -105, 25, -97, 19, -88, 19, -83, 25, -80, 31, -73, 40,
    -60, 47, -53, 54, -64, 61, -82, 70, -105, 78, -135, 76,
    -168, 71
  ), ncol = 2L, byrow = TRUE),
  greenland = matrix(c(
    -73, 59, -52, 60, -25, 70, -20, 82, -42, 84, -62, 78,
    -73, 59
  ), ncol = 2L, byrow = TRUE),
  central_america = matrix(c(
    -97, 19, -88, 19, -83, 10, -78, 8, -77, 4, -82, 8,
    -87, 12, -92, 15, -97, 19
  ), ncol = 2L, byrow = TRUE),
  south_america = matrix(c(
    -81, 12, -72, 12, -60, 8, -50, 2, -35, -6, -39, -18,
    -49, -29, -55, -38, -64, -55, -72, -51, -75, -37, -81, -17,
    -81, 12
  ), ncol = 2L, byrow = TRUE),
  europe_asia = matrix(c(
    -10, 36, -10, 44, -5, 57, 8, 70, 28, 71, 43, 66,
    60, 73, 92, 76, 125, 70, 164, 60, 178, 52, 160, 44,
    145, 40, 132, 33, 122, 20, 108, 8, 98, 6, 83, 20,
    70, 25, 58, 28, 45, 38, 35, 42, 28, 36, 18, 40,
    8, 42, -1, 36, -10, 36
  ), ncol = 2L, byrow = TRUE),
  india_southeast_asia = matrix(c(
    65, 25, 77, 8, 85, 7, 92, 22, 104, 10, 115, 4,
    106, -6, 98, 1, 90, 7, 80, 8, 73, 18, 65, 25
  ), ncol = 2L, byrow = TRUE),
  africa = matrix(c(
    -17, 36, 5, 37, 25, 32, 35, 24, 51, 12, 43, -12,
    32, -34, 18, -35, 10, -24, 2, -5, -10, 5, -17, 20,
    -17, 36
  ), ncol = 2L, byrow = TRUE),
  madagascar = matrix(c(
    48, -13, 51, -18, 49, -26, 44, -24, 45, -16, 48, -13
  ), ncol = 2L, byrow = TRUE),
  japan = matrix(c(
    130, 31, 136, 34, 142, 45, 146, 44, 141, 35, 135, 32,
    130, 31
  ), ncol = 2L, byrow = TRUE),
  australia = matrix(c(
    113, -11, 132, -10, 153, -24, 151, -39, 135, -44, 116, -34,
    113, -11
  ), ncol = 2L, byrow = TRUE),
  new_zealand = matrix(c(
    166, -34, 178, -38, 174, -47, 168, -44, 166, -34
  ), ncol = 2L, byrow = TRUE)
)

render_svg <- function(institutions, output_path) {
  grid_lines <- character()
  for (longitude in seq(-150, 150, by = 30)) {
    projected <- project_points(matrix(c(longitude, latitude_min, longitude, latitude_max), ncol = 2L, byrow = TRUE))
    grid_lines <- c(grid_lines, sprintf(
      '    <line x1="%s" y1="%s" x2="%s" y2="%s" />',
      format_coordinate(projected[1L, 1L]), format_coordinate(projected[1L, 2L]),
      format_coordinate(projected[2L, 1L]), format_coordinate(projected[2L, 2L])
    ))
  }
  for (latitude in c(-30, 0, 30, 60)) {
    projected <- project_points(matrix(c(-180, latitude, 180, latitude), ncol = 2L, byrow = TRUE))
    grid_lines <- c(grid_lines, sprintf(
      '    <line x1="%s" y1="%s" x2="%s" y2="%s" />',
      format_coordinate(projected[1L, 1L]), format_coordinate(projected[1L, 2L]),
      format_coordinate(projected[2L, 1L]), format_coordinate(projected[2L, 2L])
    ))
  }

  land_paths <- vapply(
    land_polygons,
    function(points) paste0('    <path d="', polygon_path(points), '" />'),
    character(1L),
    USE.NAMES = FALSE
  )

  marker_groups <- character()
  if (nrow(institutions) > 0L) {
    projected <- project_points(cbind(institutions$longitude_numeric, institutions$latitude_numeric))
    for (index in seq_len(nrow(institutions))) {
      marker_groups <- c(marker_groups, sprintf(
        paste0(
          '    <g class="institution-marker" data-institution-id="%s">\n',
          '      <title>%s</title>\n',
          '      <circle class="institution-halo" cx="%s" cy="%s" r="13" />\n',
          '      <circle class="institution-dot" cx="%s" cy="%s" r="7" />\n',
          '    </g>'
        ),
        xml_escape(institutions$institution_id[[index]]),
        xml_escape(institutions$name[[index]]),
        format_coordinate(projected[index, 1L]),
        format_coordinate(projected[index, 2L]),
        format_coordinate(projected[index, 1L]),
        format_coordinate(projected[index, 2L])
      ))
    }
  }

  svg <- c(
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="600" viewBox="0 0 1200 600" preserveAspectRatio="xMidYMid meet" style="max-width:100%;height:auto" focusable="false">',
    '  <title>Contributor institution locations</title>',
    '  <desc>A simplified world map with markers for institutions represented by site contributors.</desc>',
    '  <defs>',
    '    <clipPath id="map-frame"><rect x="36" y="30" width="1128" height="540" rx="24" /></clipPath>',
    '  </defs>',
    '  <rect class="map-ocean" x="36" y="30" width="1128" height="540" rx="24" fill="#F3F8FA" />',
    '  <g clip-path="url(#map-frame)">',
    '  <g class="map-grid" stroke="#D5E3EB" stroke-width="1" opacity="0.8">',
    grid_lines,
    '  </g>',
    '  <g class="map-land" fill="#DDE7EE" stroke="#9CB3C2" stroke-width="1.5" stroke-linejoin="round">',
    land_paths,
    '  </g>',
    '  <g class="institution-markers">',
    marker_groups,
    '  </g>',
    '  </g>',
    '  <rect x="36" y="30" width="1128" height="540" rx="24" fill="none" stroke="#B8CAD5" stroke-width="2" />',
    '  <style>',
    '    .institution-halo { fill: #155EEF; opacity: 0.18; }',
    '    .institution-dot { fill: #155EEF; stroke: #FFFFFF; stroke-width: 3; }',
    '  </style>',
    '</svg>'
  )

  output_directory <- dirname(output_path)
  if (!dir.exists(output_directory)) {
    created <- dir.create(output_directory, recursive = TRUE, showWarnings = FALSE)
    if (!created && !dir.exists(output_directory)) {
      fail(paste0("could not create output directory: ", output_directory))
    }
  }

  temporary_path <- paste0(output_path, ".tmp")
  on.exit(unlink(temporary_path), add = TRUE)
  tryCatch(
    writeLines(svg, con = temporary_path, useBytes = TRUE),
    error = function(error) fail(paste0("could not write SVG: ", conditionMessage(error)))
  )
  if (!file.rename(temporary_path, output_path)) {
    fail(paste0("could not move generated SVG into place: ", output_path))
  }
}

arguments <- parse_args(commandArgs(trailingOnly = TRUE))
contributor_rows <- read_yaml_records(arguments$contributors, "contributors", "contributor")
institution_rows <- read_yaml_records(arguments$institutions, "institutions", "institution")

require_fields(contributor_rows, c("approved", "contributor_id", "institution_id"), "contributors")
require_fields(
  institution_rows,
  c("approved", "institution_id", "name", "latitude", "longitude"),
  "institutions"
)
validate_yaml_integer_field(contributor_rows, "contributor_id", "contributors")
validate_yaml_integer_field(institution_rows, "institution_id", "institutions")

contributors <- data.frame(
  approved = extract_scalar_field(contributor_rows, "approved", "contributors", allow_blank = FALSE),
  contributor_id = extract_scalar_field(contributor_rows, "contributor_id", "contributors", allow_blank = FALSE),
  stringsAsFactors = FALSE
)
contributors$institution_id <- lapply(contributor_rows, function(row) row[["institution_id"]])

institutions <- data.frame(
  approved = extract_scalar_field(institution_rows, "approved", "institutions", allow_blank = FALSE),
  institution_id = extract_scalar_field(institution_rows, "institution_id", "institutions", allow_blank = FALSE),
  name = extract_scalar_field(institution_rows, "name", "institutions"),
  latitude = extract_scalar_field(institution_rows, "latitude", "institutions"),
  longitude = extract_scalar_field(institution_rows, "longitude", "institutions"),
  stringsAsFactors = FALSE
)

validate_approval(contributors$approved, "contributors")
validate_approval(institutions$approved, "institutions")
validate_ids(contributors$contributor_id, "contributors.contributor_id")
validate_ids(institutions$institution_id, "institutions.institution_id")
validate_filename_ids(contributor_rows, contributors$contributor_id, "contributors", "contributor_id")
validate_filename_ids(institution_rows, institutions$institution_id, "institutions", "institution_id")

parsed_contributor_institution_ids <- lapply(
  seq_len(nrow(contributors)),
  function(index) parse_id_array(
    contributors$institution_id[[index]],
    contributors$contributor_id[[index]]
  )
)

approved_contributor_indices <- which(contributors$approved == "APPROVED")
all_referenced_ids <- character()
if (length(approved_contributor_indices) > 0L) {
  for (index in approved_contributor_indices) {
    all_referenced_ids <- c(
      all_referenced_ids,
      parsed_contributor_institution_ids[[index]]
    )
  }
}
all_referenced_ids <- unique(all_referenced_ids)

missing_ids <- setdiff(all_referenced_ids, institutions$institution_id)
if (length(missing_ids) > 0L) {
  fail(paste0(
    "approved contributors reference missing institution_id value(s): ",
    paste(missing_ids, collapse = ", ")
  ))
}

approved_institution_ids <- institutions$institution_id[institutions$approved == "APPROVED"]
dependency_incomplete <- vapply(
  approved_contributor_indices,
  function(index) {
    any(!(parsed_contributor_institution_ids[[index]] %in% approved_institution_ids))
  },
  logical(1L),
  USE.NAMES = FALSE
)
withheld_contributor_indices <- approved_contributor_indices[dependency_incomplete]
if (length(withheld_contributor_indices) > 0L) {
  details <- vapply(
    withheld_contributor_indices,
    function(index) {
      unavailable <- parsed_contributor_institution_ids[[index]][
        !(parsed_contributor_institution_ids[[index]] %in% approved_institution_ids)
      ]
      paste0(
        contributors$contributor_id[[index]],
        " (institution_id ",
        paste(unavailable, collapse = ", "),
        ")"
      )
    },
    character(1L),
    USE.NAMES = FALSE
  )
  warn_map(paste0(
    "omitting approved contributor record(s) with unapproved institution dependencies: ",
    paste(details, collapse = "; ")
  ))
}

eligible_contributor_indices <- setdiff(
  approved_contributor_indices,
  withheld_contributor_indices
)
referenced_ids <- character()
if (length(eligible_contributor_indices) > 0L) {
  for (index in eligible_contributor_indices) {
    referenced_ids <- c(
      referenced_ids,
      parsed_contributor_institution_ids[[index]]
    )
  }
}
referenced_ids <- unique(c(referenced_ids, approved_institution_ids))

represented_indices <- match(referenced_ids, institutions$institution_id)
represented <- institutions[represented_indices, , drop = FALSE]

if (nrow(represented) > 0L) {
  blank_names <- represented$institution_id[represented$name == ""]
  if (length(blank_names) > 0L) {
    fail(paste0("represented institution record(s) have blank names: ", paste(blank_names, collapse = ", ")))
  }

  blank_latitude <- represented$latitude == ""
  blank_longitude <- represented$longitude == ""
  incomplete_coordinates <- represented$institution_id[xor(blank_latitude, blank_longitude)]
  if (length(incomplete_coordinates) > 0L) {
    fail(paste0(
      "represented institution record(s) must provide both latitude and longitude or leave both blank: ",
      paste(incomplete_coordinates, collapse = ", ")
    ))
  }

  omitted_without_coordinates <- represented$institution_id[blank_latitude & blank_longitude]
  if (length(omitted_without_coordinates) > 0L) {
    warn_map(paste0(
      "omitting approved represented institution record(s) with no coordinates: ",
      paste(omitted_without_coordinates, collapse = ", ")
    ))
    represented <- represented[!(blank_latitude & blank_longitude), , drop = FALSE]
  }
}

if (nrow(represented) > 0L) {
  represented$latitude_numeric <- mapply(
    function(value, institution_id) parse_decimal(value, "latitude", institution_id),
    represented$latitude,
    represented$institution_id,
    USE.NAMES = FALSE
  )
  represented$longitude_numeric <- mapply(
    function(value, institution_id) parse_decimal(value, "longitude", institution_id),
    represented$longitude,
    represented$institution_id,
    USE.NAMES = FALSE
  )

  invalid_latitude <- represented$institution_id[
    represented$latitude_numeric < -90 | represented$latitude_numeric > 90
  ]
  if (length(invalid_latitude) > 0L) {
    fail(paste0("institution latitude is outside -90..90: ", paste(invalid_latitude, collapse = ", ")))
  }

  invalid_longitude <- represented$institution_id[
    represented$longitude_numeric < -180 | represented$longitude_numeric > 180
  ]
  if (length(invalid_longitude) > 0L) {
    fail(paste0("institution longitude is outside -180..180: ", paste(invalid_longitude, collapse = ", ")))
  }
}

render_svg(represented, arguments$output)
writeLines(sprintf(
  "Generated %s with %d institution marker(s).",
  arguments$output,
  nrow(represented)
))
