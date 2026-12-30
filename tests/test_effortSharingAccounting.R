source("scripts/tasks/effortSharingAccounting.R")

assert_error <- function(expr, pattern) {
  error <- tryCatch({
    force(expr)
    NULL
  }, error = identity)
  stopifnot(inherits(error, "error"), grepl(pattern, conditionMessage(error)))
}

temp_dir <- tempfile("es-accounting-tests-")
dir.create(temp_dir)
on.exit(unlink(temp_dir, recursive = TRUE), add = TRUE)
regions <- c("R1", "R2")
years <- 2024:2025
budget_file <- file.path(temp_dir, "remaining.csv")
covered_file <- file.path(temp_dir, "covered.csv")

budgets <- data.frame(
  region = regions,
  remaining_budget_gtco2e = c(-0.1, 1.7)
)
write.csv(budgets, budget_file, row.names = FALSE)

covered <- expand.grid(
  model = "OPEN-PROM",
  scenario = c("SSP1_800f", "SSP1_800f_es1"),
  region = regions,
  year = c(1990L, years),
  stringsAsFactors = FALSE
)
covered$variable <- "Emissions|Covered"
covered$unit <- "Mt CO2e/yr"
covered$value <- 10000
reference_values <- c(R1 = 200, R2 = 600)
for (i in seq_len(nrow(covered))) {
  if (covered$year[i] == 1990L) next
  values <- if (covered$scenario[i] == "SSP1_800f") {
    reference_values
  } else {
    c(R1 = 50, R2 = if (covered$year[i] == 2024L) 700 else 900)
  }
  covered$value[i] <- values[[covered$region[i]]]
}
write.csv(covered, covered_file, row.names = FALSE)

accounting <- calculateEsRegionalAccounting(
  budgets = budget_file,
  reference_covered = list(
    path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f"
  ),
  scenario_covered = list(
    path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f_es1"
  ),
  regions = regions,
  start_year = 2024L,
  end_year = 2025L
)
stopifnot(
  identical(accounting$region, c("R1", "R2", "World")),
  accounting$remaining_budget_gtco2e[1] == -0.1,
  abs(accounting$reference_covered_gtco2e[3] - 1.6) < 1e-12,
  abs(accounting$scenario_covered_gtco2e[3] - 1.7) < 1e-12,
  abs(accounting$cumulative_excess_gtco2e[1] - 0.2) < 1e-12,
  !accounting$within_budget[1],
  accounting$within_budget[2],
  !accounting$within_budget[3]
)

bad_global_budget <- budgets
bad_global_budget$remaining_budget_gtco2e[2] <- 1.8
write.csv(bad_global_budget, budget_file, row.names = FALSE)
assert_error(
  calculateEsRegionalAccounting(
    budget_file,
    list(path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f"),
    list(path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f_es1"),
    regions, 2024L, 2025L
  ),
  "do not reconcile"
)

write.csv(budgets, budget_file, row.names = FALSE)
model_dir <- file.path(temp_dir, "model")
dir.create(file.path(model_dir, "core"), recursive = TRUE)
writeLines(c(
  'resCy "Research Countries"',
  "/",
  "R1",
  "R2",
  "/"
), file.path(model_dir, "core", "sets.gms"))
output_file <- file.path(temp_dir, "accounting.csv")
runEsAccounting(
  budget_file, covered_file, "SSP1_800f", "SSP1_800f_es1", output_file,
  model_dir = model_dir, start_year = 2024L, end_year = 2025L
)
stopifnot(file.exists(output_file), nrow(read.csv(output_file)) == 3L)

duplicate_row <- covered[
  covered$scenario == "SSP1_800f_es1" &
    covered$region == "R1" & covered$year == 2024L,
  ,
  drop = FALSE
]
duplicate <- rbind(covered, duplicate_row)
write.csv(duplicate, covered_file, row.names = FALSE)
assert_error(
  calculateEsRegionalAccounting(
    budget_file,
    list(path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f"),
    list(path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f_es1"),
    regions, 2024L, 2025L
  ),
  "duplicate"
)

write.csv(covered, covered_file, row.names = FALSE)
missing_year <- covered[
  !(covered$scenario == "SSP1_800f_es1" &
      covered$region == "R2" & covered$year == 2025L),
]
write.csv(missing_year, covered_file, row.names = FALSE)
assert_error(
  calculateEsRegionalAccounting(
    budget_file,
    list(path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f"),
    list(path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f_es1"),
    regions, 2024L, 2025L
  ),
  "missing"
)

write.csv(covered, covered_file, row.names = FALSE)
bad_budgets <- budgets
bad_budgets$remaining_budget_gtco2e[1] <- NA
write.csv(bad_budgets, budget_file, row.names = FALSE, na = "")
assert_error(
  readEsRemainingBudgets(budget_file, regions),
  "finite numeric"
)

write.csv(budgets, budget_file, row.names = FALSE)
bad_units <- covered
bad_units$unit[bad_units$scenario == "SSP1_800f_es1"] <- "Mt CO2/yr"
write.csv(bad_units, covered_file, row.names = FALSE)
assert_error(
  calculateEsRegionalAccounting(
    budget_file,
    list(path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f"),
    list(path = covered_file, model = "OPEN-PROM", scenario = "SSP1_800f_es1"),
    regions, 2024L, 2025L
  ),
  "No Emissions\\|Covered rows"
)

cat("Effort-sharing accounting tests passed.\n")
