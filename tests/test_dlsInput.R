source("scripts/tasks/dlsInput.R")

test_dlsInput <- function() {
assert_error <- function(expr, pattern) {
  error <- tryCatch({
    force(expr)
    NULL
  }, error = identity)
  stopifnot(inherits(error, "error"), grepl(pattern, conditionMessage(error)))
}

make_fixture <- function(path, multiplier = NULL) {
  regions <- c("R1", "R2")
  variables <- c(
    "Final Energy|Industry",
    "Final Energy|Residential and Commercial",
    "Final Energy|Transportation"
  )
  variants <- c("DLS", "DLS_RI1", "DLS_RI2")
  years <- c(2020L, 2025L, 2030L)
  fixture <- expand.grid(
    region = regions,
    variable = variables,
    variant = variants,
    year = years,
    stringsAsFactors = FALSE
  )
  fixture$model <- "OPEN-PROM 2.2"
  fixture$scenario <- "SSP2_800f"
  fixture$unit <- "EJ/yr"
  fixture$original.value <- 10
  fixture$multiplier <- 1
  fixture$multiplier[
    fixture$year == 2030L & fixture$variant == "DLS"
  ] <- 1.5
  fixture$multiplier[
    fixture$year == 2030L & fixture$variant == "DLS_RI1"
  ] <- 0.8
  fixture$multiplier[
    fixture$year == 2030L & fixture$variant == "DLS_RI2"
  ] <- 0.9
  if (!is.null(multiplier)) fixture$multiplier <- multiplier(fixture)
  fixture[["multiplication.factor"]] <- fixture$multiplier
  fixture[["value.after.applying.multiplication.factor"]] <-
    fixture$original.value * fixture$multiplier
  fixture[["DESIRE.type.of.run"]] <- fixture$variant
  fixture[["year.closure.DLS.gaps"]] <- 2040L
  fixture$multiplier <- NULL
  fixture$variant <- NULL
  write.csv(fixture, path, row.names = FALSE, na = "")
  invisible(fixture)
}

temp_dir <- tempfile("dls-tests-")
dir.create(temp_dir)
on.exit(unlink(temp_dir, recursive = TRUE), add = TRUE)
input_file <- file.path(temp_dir, "factors.csv")
fixture <- make_fixture(input_file)
regions <- c("R1", "R2")

factors <- readDlsMultipliers(
  input_file, "SSP2_800f", regions,
  base_year = 2023L, end_year = 2030L
)
stopifnot(
  nrow(factors) == 2L * 3L * 3L * 8L,
  all(factors$multiplier[factors$year == 2023L] == 1),
  factors$multiplier[
    factors$region == "R1" & factors$sector == "Industry" &
      factors$variant == "DLS" & factors$year == 2027L
  ] == 1.2,
  factors$multiplier[
    factors$variant == "DLS_RI1" & factors$year == 2030L
  ][1] == 0.8,
  setequal(unique(factors$variant), c("DLS", "DLS_RI1", "DLS_RI2"))
)

duplicate <- rbind(fixture, fixture[1, , drop = FALSE])
write.csv(duplicate, input_file, row.names = FALSE, na = "")
assert_error(
  readDlsMultipliers(input_file, "SSP2_800f", regions, 2023L, 2030L),
  "duplicate"
)

fixture <- make_fixture(input_file)
fixture <- fixture[-1, , drop = FALSE]
write.csv(fixture, input_file, row.names = FALSE, na = "")
assert_error(
  readDlsMultipliers(input_file, "SSP2_800f", regions, 2023L, 2030L),
  "missing"
)

fixture <- make_fixture(input_file)
fixture$region[1] <- "UNKNOWN"
write.csv(fixture, input_file, row.names = FALSE, na = "")
assert_error(
  readDlsMultipliers(input_file, "SSP2_800f", regions, 2023L, 2030L),
  "region code"
)

fixture <- make_fixture(input_file, function(x) rep(1, nrow(x)))
factors <- readDlsMultipliers(
  input_file, "SSP2_800f", regions,
  base_year = 2023L, end_year = 2030L
)
stopifnot(all(factors$multiplier == 1))

model_dir <- file.path(temp_dir, "model")
dir.create(file.path(model_dir, "core"), recursive = TRUE)
writeLines(c(
  'allCy "All Countries"',
  "/",
  "R1",
  "R2",
  "/",
  'resCy "Research Countries"',
  "/",
  "R1",
  "R2",
  "/"
), file.path(model_dir, "core", "sets.gms"))
stopifnot(identical(readDlsModelRegions(file.path(model_dir, "core", "sets.gms")),
                    regions))

Sys.unsetenv("OPENPROM_DLS_INPUT_FILE")
prepareDlsInput(list(
  dls = list(
    enabled = TRUE,
    reference_scenario = "SSP2_800f",
    input_file = input_file,
    variant = "DLS"
  ),
  gams_flags = list(fStartY = 2024L, fEndY = 2030L)
), model_dir = model_dir)
include <- readLines(file.path(model_dir, "dlsFactors.gms"))
stopifnot(any(grepl('"R1","Industry","2023","DLS") = 1;', include, fixed = TRUE)))
cat("DLS input tests passed.\n")
}

test_dlsInput()
