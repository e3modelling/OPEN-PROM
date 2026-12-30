readDlsMultipliers <- function(input_file, reference_scenario, regions,
                               base_year = 2023L, end_year = 2100L,
                               closure_year = 2040L) {
  required_columns <- c(
    "model", "scenario", "region", "variable", "unit", "year",
    "original.value", "multiplication.factor",
    "value.after.applying.multiplication.factor",
    "DESIRE.type.of.run", "year.closure.DLS.gaps"
  )
  data <- read.csv(
    input_file,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    na.strings = c("", "NA")
  )
  missing_columns <- setdiff(required_columns, names(data))
  if (length(missing_columns)) {
    stop("DESIRE input is missing required column(s): ",
         paste(missing_columns, collapse = ", "))
  }

  data$year <- suppressWarnings(as.numeric(data$year))
  data$closure_year <- suppressWarnings(as.numeric(data[["year.closure.DLS.gaps"]]))
  data$original <- suppressWarnings(as.numeric(data[["original.value"]]))
  data$factor <- suppressWarnings(as.numeric(data[["multiplication.factor"]]))
  data$adjusted <- suppressWarnings(
    as.numeric(data[["value.after.applying.multiplication.factor"]])
  )
  selected <- data[
    data$scenario == reference_scenario &
      data$closure_year == closure_year,
    ,
    drop = FALSE
  ]
  if (!nrow(selected)) {
    stop("No DESIRE rows found for scenario ", reference_scenario,
         " and DLS gap-closure year ", closure_year, ".")
  }

  sector_map <- c(
    "Final Energy|Industry" = "Industry",
    "Final Energy|Residential and Commercial" = "ResidentialCommercial",
    "Final Energy|Transportation" = "Transportation"
  )
  unknown_sectors <- setdiff(unique(selected$variable), names(sector_map))
  if (length(unknown_sectors)) {
    stop("DESIRE input contains unmapped sector(s): ",
         paste(unknown_sectors, collapse = ", "))
  }
  selected$sector <- unname(sector_map[selected$variable])

  invalid_regions <- setdiff(unique(selected$region), regions)
  if (length(invalid_regions)) {
    stop("DESIRE input contains region code(s) not used by this model run: ",
         paste(invalid_regions, collapse = ", "))
  }
  missing_regions <- setdiff(regions, unique(selected$region))
  if (length(missing_regions)) {
    stop("DESIRE input is missing model region(s): ",
         paste(missing_regions, collapse = ", "))
  }

  variants <- c("DLS", "DLS_RI1", "DLS_RI2")
  invalid_variants <- setdiff(unique(selected[["DESIRE.type.of.run"]]), variants)
  if (length(invalid_variants)) {
    stop("DESIRE input contains unsupported variant(s): ",
         paste(invalid_variants, collapse = ", "))
  }
  selected$variant <- selected[["DESIRE.type.of.run"]]
  missing_variants <- setdiff(variants, unique(selected$variant))
  if (length(missing_variants)) {
    stop("DESIRE input is missing variant(s): ",
         paste(missing_variants, collapse = ", "))
  }

  if (any(!is.finite(selected$year)) ||
      any(selected$year != floor(selected$year))) {
    stop("DESIRE input contains invalid year values.")
  }
  if (any(!is.finite(selected$factor)) || any(selected$factor <= 0)) {
    stop("DESIRE multiplication factors must all be finite and greater than zero.")
  }
  if (any(!is.finite(selected$original)) || any(!is.finite(selected$adjusted))) {
    stop("DESIRE original and adjusted values must all be finite numeric values.")
  }
  expected_adjusted <- selected$original * selected$factor
  if (any(abs(selected$adjusted - expected_adjusted) >
          1e-6 * pmax(1, abs(expected_adjusted)))) {
    stop("DESIRE adjusted values do not match original values times their factors.")
  }
  if (any(!is.finite(selected$closure_year)) ||
      any(selected$closure_year != closure_year)) {
    stop("DESIRE input contains invalid DLS closure-year values.")
  }

  key_columns <- c("region", "sector", "year", "variant")
  keys <- do.call(paste, c(selected[key_columns], sep = "\r"))
  if (anyDuplicated(keys)) {
    stop("DESIRE input contains duplicate region/sector/year/variant records.")
  }

  source_years <- sort(unique(selected$year))
  if (length(source_years) < 2L || source_years[1] > base_year ||
      tail(source_years, 1) < end_year) {
    stop("DESIRE input must cover the model base year ", base_year,
         " through the end year ", end_year, ".")
  }
  if (length(unique(diff(source_years))) != 1L) {
    stop("DESIRE input years must use a consistent interval; missing or irregular years detected.")
  }

  expected <- expand.grid(
    region = regions,
    sector = unname(sector_map),
    year = source_years,
    variant = variants,
    stringsAsFactors = FALSE
  )
  actual <- unique(selected[key_columns])
  expected_keys <- do.call(paste, c(expected[key_columns], sep = "\r"))
  actual_keys <- do.call(paste, c(actual[key_columns], sep = "\r"))
  if (length(setdiff(expected_keys, actual_keys))) {
    stop("DESIRE input is missing one or more region/sector/year/variant factors.")
  }

  annual_years <- seq.int(base_year, end_year)
  annual_rows <- vector(
    "list",
    length(variants) * length(sector_map) * length(regions)
  )
  row_index <- 0L
  for (variant in variants) {
    for (sector in unname(sector_map)) {
      for (region in regions) {
        rows <- selected[
          selected$variant == variant &
            selected$sector == sector &
            selected$region == region,
          ,
          drop = FALSE
        ]
        rows <- rows[order(rows$year), , drop = FALSE]
        factors <- approx(
          x = rows$year,
          y = rows$factor,
          xout = annual_years,
          method = "linear",
          rule = 1
        )$y
        row_index <- row_index + 1L
        annual_rows[[row_index]] <- data.frame(
          region = region,
          sector = sector,
          year = annual_years,
          variant = variant,
          multiplier = factors,
          stringsAsFactors = FALSE
        )
      }
    }
  }
  annual <- do.call(rbind, annual_rows)
  rownames(annual) <- NULL

  base_values <- annual$multiplier[annual$year == base_year]
  if (any(abs(base_values - 1) > 1e-8)) {
    stop("DESIRE multipliers must equal 1 in the model base year (",
         base_year, ") to preserve the reference base-year demand.")
  }
  if (any(!is.finite(annual$multiplier)) || any(annual$multiplier <= 0)) {
    stop("Annual DESIRE interpolation produced invalid multiplier values.")
  }
  annual
}

writeDlsFactorsInclude <- function(multipliers, output_file) {
  numbers <- format(multipliers$multiplier, digits = 17,
                    scientific = FALSE, trim = TRUE)
  lines <- sprintf(
    'imDlsMultiplier("%s","%s","%d","%s") = %s;',
    multipliers$region,
    multipliers$sector,
    multipliers$year,
    multipliers$variant,
    numbers
  )
  writeLines(c(
    "* Generated from the configured DESIRE CSV; annual factors are linearly interpolated.",
    lines
  ), output_file, useBytes = TRUE)
  invisible(output_file)
}

readDlsModelRegions <- function(sets_file) {
  lines <- readLines(sets_file, warn = FALSE)
  starts <- grep("^\\s*resCy\\s+", lines)
  if (length(starts) != 1L) {
    stop("Could not identify the resCy model-region set in ", sets_file, ".")
  }
  after_start <- seq.int(starts + 1L, length(lines))
  delimiters <- after_start[grepl("^\\s*/\\s*$", lines[after_start])]
  if (length(delimiters) < 2L) {
    stop("Could not parse the resCy model-region set in ", sets_file, ".")
  }
  regions <- trimws(lines[seq.int(delimiters[1] + 1L, delimiters[2] - 1L)])
  regions <- regions[nzchar(regions) & !grepl("^\\*", regions)]
  regions <- sub("\\s+.*$", "", regions)
  if (!length(regions) || anyDuplicated(regions)) {
    stop("The resCy model-region set is empty or contains duplicates.")
  }
  regions
}

prepareDlsInput <- function(scn, model_dir = getwd()) {
  dls <- scn$dls
  enabled <- isTRUE(dls$enabled) ||
    (length(dls$enabled) == 1L &&
       tolower(as.character(dls$enabled)) %in% c("true", "on", "1"))
  if (!enabled) return(invisible(NULL))

  reference_scenario <- if (is.null(dls$reference_scenario)) {
    ""
  } else {
    as.character(dls$reference_scenario)
  }
  if (!reference_scenario %in% c("SSP1_800f", "SSP2_800f")) {
    stop("dls.reference_scenario must be SSP1_800f or SSP2_800f.")
  }
  input_file <- Sys.getenv("OPENPROM_DLS_INPUT_FILE", unset = "")
  if (!nzchar(input_file) && !is.null(dls$input_file)) {
    input_file <- as.character(dls$input_file)
  }
  if (!nzchar(input_file) || !file.exists(input_file)) {
    stop("Configured DESIRE input file does not exist: ", input_file)
  }

  flags <- if (is.null(scn$gams_flags)) list() else scn$gams_flags
  start_year_value <- if (is.null(flags$fStartY)) 2024L else flags$fStartY
  end_year_value <- if (is.null(flags$fEndY)) 2100L else flags$fEndY
  start_year <- suppressWarnings(as.integer(start_year_value))
  end_year <- suppressWarnings(as.integer(end_year_value))
  if (is.na(start_year) || is.na(end_year) || start_year < 2L ||
      end_year < start_year) {
    stop("DLS run requires valid gams_flags.fStartY and fEndY values.")
  }
  base_year <- start_year - 1L
  regions <- readDlsModelRegions(file.path(model_dir, "core", "sets.gms"))
  multipliers <- readDlsMultipliers(
    input_file = input_file,
    reference_scenario = reference_scenario,
    regions = regions,
    base_year = base_year,
    end_year = end_year,
    closure_year = 2040L
  )

  copied_input <- file.path(model_dir, basename(input_file))
  if (!identical(normalizePath(input_file, winslash = "/", mustWork = TRUE),
                 normalizePath(copied_input, winslash = "/", mustWork = FALSE))) {
    if (!file.copy(input_file, copied_input, overwrite = TRUE)) {
      stop("Could not copy DESIRE input into the run folder: ", copied_input)
    }
  }
  writeDlsFactorsInclude(multipliers, file.path(model_dir, "dlsFactors.gms"))
  invisible(multipliers)
}
