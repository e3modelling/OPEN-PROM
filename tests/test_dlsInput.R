# ================================================================
# OPEN-PROM / JustMIP - DLS input loader test suite
# ================================================================
#
# PURPOSE
#   Unit tests for scripts/tasks/dlsInput.R, which reads the DESIRE
#   multiplication-factor CSV, validates it, interpolates the factors
#   to annual values and writes the GAMS include file dlsFactors.gms.
#
#   Scenario / DESIRE variant mapping:
#     SSP2_dls1 -> DLS      (Minimum Needs)
#     SSP2_dls2 -> DLS_RI1  (Minimum Needs + Reduced Inequality 1)
#     SSP2_dls3 -> DLS_RI2  (Minimum Needs + Reduced Inequality 2)
#
# DATA
#   Synthetic fixtures only (regions R1, R2; 5-year steps 2020-2050).
#   The real DESIRE CSV is NOT needed. Values test software behaviour,
#   not JustMIP protocol compliance.
#
# SCOPE
#   Loader : coverage, interpolation, RI factors < 1, neutral factors,
#            duplicates, missing records/variants/regions, unknown
#            regions/sectors/variants, invalid factors, units,
#            closure-year selection, adjusted-value consistency,
#            missing columns, irregular years, base-year neutrality,
#            end-year coverage.
#   Wiring : region parsing from core/sets.gms, include-file content,
#            env-var override, disabled DLS, invalid reference scenario.
#
# NOT COVERED (needs model runs): application of the factors in the
#   GAMS demand equations, carbon prices equal to SSP2_800f, realised
#   demand changes, biomass/CCS limits, emissions.
#
# RUN (from the OPEN-PROM repository root)
#   Rscript scripts/tests/test_dlsInput.R
#   or in R:  source("scripts/tests/test_dlsInput.R")
#
# OUTPUT
#   [PASS]/[FAIL] per test, a summary, and a non-zero exit if any fail.
# ================================================================

source("scripts/tasks/dlsInput.R")

test_dlsInput <- function() {

  # ---------------- helpers ----------------
  results <- character()

  run_test <- function(name, expr) {
    ok <- tryCatch({ force(expr); TRUE }, error = function(e) {
      cat("[FAIL]", name, "\n       ", conditionMessage(e), "\n"); FALSE
    })
    if (ok) cat("[PASS]", name, "\n")
    results[name] <<- if (ok) "PASS" else "FAIL"
  }

  assert_error <- function(expr, pattern) {
    err <- tryCatch({ force(expr); NULL }, error = identity)
    if (is.null(err)) stop("Expected an error matching '", pattern, "' but none was raised.")
    if (!grepl(pattern, conditionMessage(err), ignore.case = TRUE))
      stop("Error raised, but message did not match '", pattern, "': ", conditionMessage(err))
  }

  assert_close <- function(actual, expected, tol = 1e-10) {
    if (length(actual) != length(expected) || any(!is.finite(actual)) ||
        any(abs(actual - expected) > tol))
      stop("Expected ", paste(expected, collapse = ", "),
           " but got ", paste(actual, collapse = ", "))
  }

  regions   <- c("R1", "R2")
  variables <- c("Final Energy|Industry",
                 "Final Energy|Residential and Commercial",
                 "Final Energy|Transportation")
  variants  <- c("DLS", "DLS_RI1", "DLS_RI2")
  years_5y  <- seq.int(2020L, 2050L, by = 5L)

  # Factor path per variant (same for all regions/sectors), 2020..2050
  factor_path <- list(
    DLS     = c(1, 1, 1.5, 1.75, 2.0, 1.8,   1.6),
    DLS_RI1 = c(1, 1, 0.9, 0.85, 0.8, 0.825, 0.85),
    DLS_RI2 = c(1, 1, 0.8, 0.7,  0.6, 0.65,  0.7)
  )

  make_fixture <- function(path, years = years_5y, multiplier = NULL) {
    fx <- expand.grid(region = regions, variable = variables,
                      variant = variants, year = years,
                      stringsAsFactors = FALSE)
    fx$model <- "OPEN-PROM 2.2"
    fx$scenario <- "SSP2_800f"
    fx$unit <- "EJ/yr"
    fx$original.value <- 10
    fx$multiplier <- mapply(function(v, y) {
      i <- match(y, years_5y)
      if (is.na(i)) 1 else factor_path[[v]][i]
    }, fx$variant, fx$year)
    if (!is.null(multiplier)) fx$multiplier <- multiplier(fx)
    fx[["multiplication.factor"]] <- fx$multiplier
    fx[["value.after.applying.multiplication.factor"]] <- fx$original.value * fx$multiplier
    fx[["DESIRE.type.of.run"]] <- fx$variant
    fx[["year.closure.DLS.gaps"]] <- 2040L
    fx$multiplier <- NULL
    fx$variant <- NULL
    write.csv(fx, path, row.names = FALSE, na = "")
    invisible(fx)
  }
  write_fx <- function(fx, path) write.csv(fx, path, row.names = FALSE, na = "")

  # ---------------- setup ----------------
  temp_dir <- tempfile("dls-tests-")
  dir.create(temp_dir)
  on.exit(unlink(temp_dir, recursive = TRUE), add = TRUE)
  input_file <- file.path(temp_dir, "factors.csv")

  read_factors <- function(base_year = 2023L, end_year = 2050L, scenario = "SSP2_800f")
    readDlsMultipliers(input_file, scenario, regions,
                       base_year = base_year, end_year = end_year)

  make_fixture(input_file)
  factors <- read_factors()

  select_factor <- function(region, sector, variant, year) {
    x <- factors$multiplier[factors$region == region & factors$sector == sector &
                            factors$variant == variant & factors$year == year]
    if (length(x) != 1L) stop("Expected exactly one factor, found ", length(x))
    x
  }

  # ================= LOADER TESTS =================
  run_test("01 Complete annual coverage", {
    stopifnot(nrow(factors) == length(regions) * 3L * length(variants) * length(2023:2050),
              setequal(unique(factors$region), regions),
              setequal(unique(factors$variant), variants),
              setequal(unique(factors$sector),
                       c("Industry", "ResidentialCommercial", "Transportation")),
              setequal(unique(factors$year), 2023:2050),
              !anyDuplicated(factors[, c("region", "sector", "variant", "year")]))
  })

  run_test("02 Base-year neutrality (2023 = 1)", {
    stopifnot(all(factors$multiplier[factors$year == 2023L] == 1))
  })

  run_test("03 Input years reproduced exactly", {
    assert_close(select_factor("R1", "Industry", "DLS", 2030), 1.5)
    assert_close(select_factor("R2", "Transportation", "DLS", 2040), 2.0)
    assert_close(select_factor("R1", "ResidentialCommercial", "DLS", 2050), 1.6)
  })

  run_test("04 Linear interpolation between input years", {
    assert_close(select_factor("R1", "Industry", "DLS", 2027), 1.2)   # 1.0 -> 1.5
    assert_close(select_factor("R1", "Industry", "DLS", 2032), 1.6)   # 1.5 -> 1.75
    assert_close(select_factor("R1", "Industry", "DLS", 2047), 1.72)  # 1.8 -> 1.6
  })

  run_test("05 RI factors below 1 accepted, RI2 < RI1 in 2040", {
    assert_close(select_factor("R1", "Industry", "DLS_RI1", 2040), 0.8)
    assert_close(select_factor("R1", "Industry", "DLS_RI2", 2040), 0.6)
    stopifnot(select_factor("R1", "Industry", "DLS_RI2", 2040) <
              select_factor("R1", "Industry", "DLS_RI1", 2040))
  })

  run_test("06 Neutral factors (all = 1)", {
    make_fixture(input_file, multiplier = function(x) rep(1, nrow(x)))
    stopifnot(all(read_factors()$multiplier == 1))
  })

  run_test("07 Duplicate records rejected", {
    fx <- make_fixture(input_file)
    write_fx(rbind(fx, fx[1, , drop = FALSE]), input_file)
    assert_error(read_factors(), "duplicate")
  })

  run_test("08 Missing record rejected", {
    fx <- make_fixture(input_file)
    write_fx(fx[-1, , drop = FALSE], input_file)
    assert_error(read_factors(), "missing")
  })

  run_test("09 Unknown region rejected", {
    fx <- make_fixture(input_file); fx$region[1] <- "UNKNOWN"; write_fx(fx, input_file)
    assert_error(read_factors(), "region code")
  })

  run_test("10 Missing model region rejected", {
    fx <- make_fixture(input_file); write_fx(fx[fx$region != "R2", ], input_file)
    assert_error(read_factors(), "missing model region")
  })

  run_test("11 Unmapped sector rejected", {
    fx <- make_fixture(input_file); fx$variable[1] <- "Final Energy|Bunkers"; write_fx(fx, input_file)
    assert_error(read_factors(), "unmapped sector")
  })

  run_test("12 Unsupported variant rejected", {
    fx <- make_fixture(input_file); fx[["DESIRE.type.of.run"]][1] <- "DLS_RI3"; write_fx(fx, input_file)
    assert_error(read_factors(), "unsupported variant")
  })

  run_test("13 Missing variant rejected", {
    fx <- make_fixture(input_file); write_fx(fx[fx[["DESIRE.type.of.run"]] != "DLS_RI2", ], input_file)
    assert_error(read_factors(), "missing variant")
  })

  for (bad in list(NA, NaN, Inf, -Inf, 0, -1)) {
    run_test(paste0("14 Invalid factor rejected (", format(bad), ")"), {
      fx <- make_fixture(input_file)
      fx[["multiplication.factor"]][1] <- bad
      write_fx(fx, input_file)
      assert_error(read_factors(), "finite|greater than zero")
    })
  }

  run_test("15 Wrong unit rejected", {
    fx <- make_fixture(input_file); fx$unit[1] <- "PJ/yr"; write_fx(fx, input_file)
    assert_error(read_factors(), "unit")
  })

  run_test("16 Only 2040 closure year used", {
    fx <- make_fixture(input_file)
    extra <- fx; extra[["year.closure.DLS.gaps"]] <- 2050L
    extra[["multiplication.factor"]] <- 9
    extra[["value.after.applying.multiplication.factor"]] <- extra$original.value * 9
    write_fx(rbind(fx, extra), input_file)
    stopifnot(max(read_factors()$multiplier) <= 2)      # 2050-closure rows ignored
    fx[["year.closure.DLS.gaps"]][1] <- 2050L; write_fx(fx, input_file)
    assert_error(read_factors(), "missing")             # 2040 coverage incomplete
  })

  run_test("17 Inconsistent adjusted value rejected", {
    fx <- make_fixture(input_file)
    fx[["value.after.applying.multiplication.factor"]][1] <- 999
    write_fx(fx, input_file)
    assert_error(read_factors(), "adjusted")
  })

  run_test("18 Missing required column rejected", {
    fx <- make_fixture(input_file); fx[["multiplication.factor"]] <- NULL; write_fx(fx, input_file)
    assert_error(read_factors(), "multiplication.factor")
  })

  run_test("19 Unknown reference scenario rejected", {
    make_fixture(input_file)
    assert_error(read_factors(scenario = "SSP3_800f"), "no desire rows")
  })

  run_test("20 Irregular year spacing rejected", {
    make_fixture(input_file, years = c(2020L, 2025L, 2030L, 2040L, 2050L))
    assert_error(read_factors(), "consistent interval")
  })

  run_test("21 Base-year factor != 1 rejected", {
    make_fixture(input_file, multiplier = function(x) ifelse(x$year <= 2025, 1.1, 1))
    assert_error(read_factors(), "base year")
  })

  run_test("22 Horizon not covered rejected", {
    make_fixture(input_file)
    assert_error(read_factors(end_year = 2060L), "cover")
  })

  # ================= WIRING TESTS =================
  model_dir <- file.path(temp_dir, "model")
  dir.create(file.path(model_dir, "core"), recursive = TRUE)
  writeLines(c('allCy "All Countries"', "/", "R1", "R2", "/",
               'resCy "Research Countries"', "/", "R1", "R2", "/"),
             file.path(model_dir, "core", "sets.gms"))

  cfg <- function(enabled = TRUE, ref = "SSP2_800f", file = input_file)
    list(dls = list(enabled = enabled, reference_scenario = ref,
                    input_file = file, variant = "DLS"),
         gams_flags = list(fStartY = 2024L, fEndY = 2050L))

  old_env <- Sys.getenv("OPENPROM_DLS_INPUT_FILE", unset = NA_character_)
  on.exit(if (is.na(old_env)) Sys.unsetenv("OPENPROM_DLS_INPUT_FILE")
          else Sys.setenv(OPENPROM_DLS_INPUT_FILE = old_env), add = TRUE)
  Sys.unsetenv("OPENPROM_DLS_INPUT_FILE")

  run_test("23 Model regions parsed from sets.gms", {
    stopifnot(identical(readDlsModelRegions(file.path(model_dir, "core", "sets.gms")), regions))
  })

  # Parse dlsFactors.gms into a data.frame (robust to number formatting)
  read_include <- function(path) {
    inc <- grep("^imDlsMultiplier", readLines(path), value = TRUE)
    m <- regmatches(inc, regexec(
      '^imDlsMultiplier\\("([^"]+)","([^"]+)","([0-9]+)","([^"]+)"\\) = ([^;]+);', inc))
    data.frame(region = sapply(m, `[`, 2), sector = sapply(m, `[`, 3),
               year = as.integer(sapply(m, `[`, 4)), variant = sapply(m, `[`, 5),
               value = as.numeric(sapply(m, `[`, 6)), stringsAsFactors = FALSE)
  }
  inc_value <- function(inc, r, s, y, v)
    inc$value[inc$region == r & inc$sector == s & inc$year == y & inc$variant == v]

  run_test("24 GAMS include generated with all factors", {
    make_fixture(input_file)
    prepareDlsInput(cfg(), model_dir = model_dir)
    inc <- read_include(file.path(model_dir, "dlsFactors.gms"))
    stopifnot(nrow(inc) == 2L * 3L * 3L * length(2023:2050),
              all(is.finite(inc$value)),
              setequal(unique(inc$variant), variants))
    assert_close(inc_value(inc, "R1", "Industry", 2023, "DLS"), 1)
    assert_close(inc_value(inc, "R1", "Industry", 2030, "DLS"), 1.5)
    assert_close(inc_value(inc, "R2", "Transportation", 2040, "DLS_RI2"), 0.6)
  })

  run_test("25 Env variable overrides configured input file", {
    alt <- file.path(temp_dir, "neutral.csv")
    make_fixture(alt, multiplier = function(x) rep(1, nrow(x)))
    make_fixture(input_file)
    Sys.setenv(OPENPROM_DLS_INPUT_FILE = alt)
    on.exit(Sys.unsetenv("OPENPROM_DLS_INPUT_FILE"), add = TRUE)
    prepareDlsInput(cfg(), model_dir = model_dir)
    inc <- read_include(file.path(model_dir, "dlsFactors.gms"))
    assert_close(inc_value(inc, "R1", "Industry", 2030, "DLS"), 1)
  })
  Sys.unsetenv("OPENPROM_DLS_INPUT_FILE")

  run_test("26 Disabled DLS writes nothing", {
    off_dir <- file.path(temp_dir, "model_off"); dir.create(off_dir)
    stopifnot(is.null(prepareDlsInput(cfg(enabled = FALSE), model_dir = off_dir)),
              !file.exists(file.path(off_dir, "dlsFactors.gms")))
  })

  run_test("27 Invalid reference scenario rejected", {
    assert_error(prepareDlsInput(cfg(ref = "SSP3_800f"), model_dir = model_dir),
                 "reference_scenario")
  })

  run_test("28 Missing input file rejected", {
    assert_error(prepareDlsInput(cfg(file = file.path(temp_dir, "nope.csv")),
                                 model_dir = model_dir), "does not exist")
  })

  # ---------------- summary ----------------
  n_fail <- sum(results == "FAIL")
  cat(sprintf("\n%d tests: %d passed, %d failed\n",
              length(results), sum(results == "PASS"), n_fail))
  if (n_fail) stop("DLS input tests failed: ",
                   paste(names(results)[results == "FAIL"], collapse = "; "))
  cat("DLS input tests passed.\n")
  invisible(results)
}

test_dlsInput()
