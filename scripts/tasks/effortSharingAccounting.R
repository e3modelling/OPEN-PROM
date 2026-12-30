source("scripts/tasks/dlsInput.R")

readEsRemainingBudgets <- function(input_file, regions) {
  if (!file.exists(input_file)) {
    stop("Fair-shares remaining-budget file does not exist: ", input_file)
  }
  data <- read.csv(
    input_file,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    na.strings = c("", "NA")
  )
  names(data) <- tolower(trimws(names(data)))
  required <- c("region", "remaining_budget_gtco2e")
  missing <- setdiff(required, names(data))
  if (length(missing)) {
    stop("Fair-shares budget file is missing column(s): ",
         paste(missing, collapse = ", "))
  }
  if (anyNA(data$region) || any(!nzchar(trimws(data$region)))) {
    stop("Fair-shares budget file contains an empty region.")
  }
  if (anyDuplicated(data$region)) {
    stop("Fair-shares budget file contains duplicate regional budgets.")
  }
  unknown <- setdiff(data$region, regions)
  missing_regions <- setdiff(regions, data$region)
  if (length(unknown) || length(missing_regions)) {
    stop(
      "Fair-shares budget regions do not match the OPEN-PROM run. Unknown: ",
      paste(unknown, collapse = ", "),
      "; missing: ", paste(missing_regions, collapse = ", "), "."
    )
  }
  data$remaining_budget_gtco2e <- suppressWarnings(
    as.numeric(data$remaining_budget_gtco2e)
  )
  if (any(!is.finite(data$remaining_budget_gtco2e))) {
    stop("Fair-shares remaining budgets must be finite numeric Gt CO2e values.")
  }
  data[match(regions, data$region), c("region", "remaining_budget_gtco2e")]
}

readEsCoveredSeries <- function(input_file, model, scenario, regions, years) {
  if (!file.exists(input_file)) {
    stop("Fair-shares covered-emissions file does not exist: ", input_file)
  }
  data <- read.csv(
    input_file,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    na.strings = c("", "NA")
  )
  names(data) <- tolower(trimws(names(data)))
  required <- c("model", "scenario", "region", "variable", "unit", "year", "value")
  missing <- setdiff(required, names(data))
  if (length(missing)) {
    stop("Fair-shares covered-emissions file is missing column(s): ",
         paste(missing, collapse = ", "))
  }
  data$year <- suppressWarnings(as.numeric(data$year))
  data$value <- suppressWarnings(as.numeric(data$value))
  selected <- data[
    data$model == model &
      data$scenario == scenario &
      data$variable == "Emissions|Covered" &
      data$unit == "Mt CO2e/yr" &
      data$year %in% years,
    ,
    drop = FALSE
  ]
  if (!nrow(selected)) {
    stop(
      "No Emissions|Covered rows found for model ", model,
      ", scenario ", scenario, ", and years ",
      min(years), "-", max(years), "."
    )
  }
  if (any(!is.finite(selected$year)) ||
      any(selected$year != floor(selected$year))) {
    stop("Fair-shares covered-emissions data contains invalid years.")
  }
  if (any(!is.finite(selected$value))) {
    stop("Fair-shares covered emissions must be finite numeric values.")
  }
  unexpected_regions <- setdiff(unique(selected$region), c(regions, "World", "Global"))
  if (length(unexpected_regions)) {
    stop("Covered-emissions data contains unmapped region(s): ",
         paste(unexpected_regions, collapse = ", "))
  }
  selected <- selected[selected$region %in% regions, , drop = FALSE]
  keys <- paste(selected$region, selected$year, sep = "\r")
  if (anyDuplicated(keys)) {
    stop("Covered-emissions data contains duplicate region/year records.")
  }
  expected <- expand.grid(
    region = regions,
    year = years,
    stringsAsFactors = FALSE
  )
  expected_keys <- paste(expected$region, expected$year, sep = "\r")
  if (length(setdiff(expected_keys, keys))) {
    stop("Covered-emissions data is missing one or more region/year records.")
  }
  selected
}

calculateEsRegionalAccounting <- function(
    budgets, reference_covered, scenario_covered, regions,
    start_year = 2024L, end_year = 2100L, tolerance_gtco2e = 0.001) {
  years <- seq.int(as.integer(start_year), as.integer(end_year))
  reference <- readEsCoveredSeries(
    reference_covered$path,
    reference_covered$model,
    reference_covered$scenario,
    regions,
    years
  )
  scenario <- readEsCoveredSeries(
    scenario_covered$path,
    scenario_covered$model,
    scenario_covered$scenario,
    regions,
    years
  )
  budget <- readEsRemainingBudgets(budgets, regions)

  cumulative <- function(data) {
    totals <- aggregate(value ~ region, data = data, FUN = sum)
    totals$value <- totals$value / 1000
    totals
  }
  reference_totals <- cumulative(reference)
  scenario_totals <- cumulative(scenario)
  result <- merge(budget, reference_totals, by = "region", all.x = TRUE)
  names(result)[names(result) == "value"] <- "reference_covered_gtco2e"
  result <- merge(result, scenario_totals, by = "region", all.x = TRUE)
  names(result)[names(result) == "value"] <- "scenario_covered_gtco2e"
  result$cumulative_excess_gtco2e <-
    result$scenario_covered_gtco2e - result$remaining_budget_gtco2e
  result$within_budget <-
    result$cumulative_excess_gtco2e <= tolerance_gtco2e

  reference_budget_error <- sum(result$remaining_budget_gtco2e) -
    sum(result$reference_covered_gtco2e)
  if (abs(reference_budget_error) > tolerance_gtco2e) {
    stop(
      "Regional residual budgets do not reconcile to the reference scenario's ",
      start_year, "-", end_year, " covered emissions. Difference: ",
      format(reference_budget_error, digits = 10), " Gt CO2e."
    )
  }

  world <- data.frame(
    region = "World",
    remaining_budget_gtco2e = sum(result$remaining_budget_gtco2e),
    reference_covered_gtco2e = sum(result$reference_covered_gtco2e),
    scenario_covered_gtco2e = sum(result$scenario_covered_gtco2e),
    cumulative_excess_gtco2e = sum(result$cumulative_excess_gtco2e),
    within_budget = sum(result$cumulative_excess_gtco2e) <= tolerance_gtco2e,
    stringsAsFactors = FALSE
  )
  result <- result[
    , c(
      "region", "remaining_budget_gtco2e", "reference_covered_gtco2e",
      "scenario_covered_gtco2e", "cumulative_excess_gtco2e", "within_budget"
    )
  ]
  rbind(result, world)
}

runEsAccounting <- function(
    budgets_file, covered_file, reference_scenario, scenario, output_file,
    model = "OPEN-PROM", model_dir = getwd(),
    start_year = 2024L, end_year = 2100L, tolerance_gtco2e = 0.001) {
  regions <- readDlsModelRegions(file.path(model_dir, "core", "sets.gms"))
  result <- calculateEsRegionalAccounting(
    budgets = budgets_file,
    reference_covered = list(
      path = covered_file, model = model, scenario = reference_scenario
    ),
    scenario_covered = list(
      path = covered_file, model = model, scenario = scenario
    ),
    regions = regions,
    start_year = start_year,
    end_year = end_year,
    tolerance_gtco2e = tolerance_gtco2e
  )
  write.csv(result, output_file, row.names = FALSE, na = "")
  result
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 5L) {
    stop(
      "Usage: Rscript scripts/tasks/effortSharingAccounting.R ",
      "<remaining-budget.csv> <covered-emissions.csv> ",
      "<reference-scenario> <scenario> <output.csv>"
    )
  }
  runEsAccounting(
    budgets_file = args[1],
    covered_file = args[2],
    reference_scenario = args[3],
    scenario = args[4],
    output_file = args[5]
  )
}
