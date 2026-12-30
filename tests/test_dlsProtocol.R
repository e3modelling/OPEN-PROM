# ================================================================
# OPEN-PROM / JustMIP - DLS scenario protocol check (model outputs)
# ================================================================
#
# PURPOSE
#   Checks the actual OPEN-PROM results of SSP2_dls1/2/3 against the
#   reference SSP2_800f and the JustMIP protocol. The loader tests
#   (test_dlsInput.R) only show that the factors are read correctly;
#   this script checks whether the scenarios look right.
#
# CHECKS                                              severity
#   A  Scenario names present                          FAIL
#   B  Carbon price identical to SSP2_800f             FAIL
#   C  GDP and population identical to SSP2_800f       WARN (document if intended)
#   D  No change up to 2025 (build-out starts 2026)    FAIL
#   E  Realised FE ratio vs DESIRE factor (sign)       FAIL
#      Realised FE ratio vs DESIRE factor (size)       WARN (> TOL_MF)
#   F  dls1 final energy >= reference after 2025       FAIL
#   G  RI ordering dls3 <= dls2 (Res&Com, Transport)   WARN
#   H  Primary biomass <= 110 EJ/yr (fallback 156)     FAIL/WARN
#   I  Cumulative geological storage <= 438 Gt (2100)  FAIL
#   J  Cumulative CO2 2020-2100: dls1 > reference      WARN (report values)
#   K  Traditional biomass not above reference         WARN
#   L  Variables DESIRE needs are reported             WARN
#   Missing variables are reported as NOT VERIFIED.
#
# SCENARIO NAMES
#   Timestamp suffixes such as _2026-12-29_19-38-35 are removed from
#   scenario names in the data and from run-folder names, so
#   SSP2_dls2_2026-12-29_19-38-35 is treated as SSP2_dls2.
#
# RUN (from the OPEN-PROM repository root, after editing CONFIG)
#   Rscript scripts/tests/test_dlsProtocol.R
# OUTPUT
#   Console report + dls_protocol_report.csv + dls_mf_comparison.csv
# ================================================================

# ------------------------- CONFIG -------------------------------
# Run folders/files may carry a timestamp, e.g. SSP2_dls2_2026-12-29_19-38-35.
# Option 1: list files explicitly (timestamps are stripped automatically)
RESULT_FILES <- NULL
# RESULT_FILES <- c("runs/SSP2_800f_2026-12-20_10-00-00/reporting.mif", ...)
# Option 2: leave RESULT_FILES <- NULL and the latest run of each scenario
#           is picked from RUNS_DIR (folder name = scenario + timestamp)
RUNS_DIR    <- "runs"
REPORT_FILE <- "reporting.mif"          # file name inside each run folder
DESIRE_FILE <- "multiplicationfactors_justmip_OPEN-PROM 2.2_SSP1_SSP2_allvariants_2026-11-25.csv"
REF <- "SSP2_800f"
DLS <- c(SSP2_dls1 = "DLS", SSP2_dls2 = "DLS_RI1", SSP2_dls3 = "DLS_RI2")
WORLD <- "World"

V <- list(                              # adjust to your reporting names
  price   = "Price|Carbon",
  gdp     = "GDP|PPP",
  pop     = "Population",
  fe      = "Final Energy",
  fe_sec  = c("Final Energy|Industry",
              "Final Energy|Residential and Commercial",
              "Final Energy|Transportation"),
  biomass = "Gross Inland Consumption|Biofuels",
  ccs     = "Carbon Capture|Geological Storage",          # Mt CO2/yr
  co2     = "Emissions|CO2",                   # Mt CO2/yr
  tradbio = "Final Energy|Residential and Commercial|Solids|Biomass|Traditional",
  desire_needs = c("Final Energy|Commercial",
                   "Final Energy|Transportation|Aviation",
                   "Energy Service|Residential and Commercial|Floor Space",
                   "Energy Service|Transportation|Passenger")
)
TOL_REL <- 1e-6    # "identical" tolerance
TOL_MF  <- 0.10    # warn if realised FE ratio deviates >10% from DESIRE
# ----------------------------------------------------------------

TS_PATTERN <- "_[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}-[0-9]{2}-[0-9]{2}$"
strip_ts <- function(x) sub(TS_PATTERN, "", x)

# Latest timestamped run folder for each scenario
find_latest_runs <- function(runs_dir, scenarios, report_file) {
  dirs <- list.dirs(runs_dir, full.names = TRUE, recursive = FALSE)
  sapply(scenarios, function(s) {
    hit <- dirs[strip_ts(basename(dirs)) == s &
                file.exists(file.path(dirs, report_file))]
    if (!length(hit)) stop("No run folder with ", report_file, " found for ", s)
    hit <- hit[order(basename(hit), decreasing = TRUE)]   # timestamps sort lexically
    if (length(hit) > 1) cat("Note:", s, "has", length(hit), "runs; using", basename(hit[1]), "\n")
    file.path(hit[1], report_file)
  })
}

read_iamc <- function(f) {
  sep <- if (grepl("\\.mif$", f)) ";" else ","
  d <- read.csv(f, sep = sep, check.names = FALSE, stringsAsFactors = FALSE)
  names(d)[1:5] <- c("Model", "Scenario", "Region", "Variable", "Unit")
  yrs <- grep("^[0-9]{4}$", names(d), value = TRUE)
  out <- do.call(rbind, lapply(yrs, function(y) data.frame(
    Scenario = strip_ts(d$Scenario), Region = d$Region, Variable = d$Variable,
    year = as.integer(y), value = suppressWarnings(as.numeric(d[[y]])),
    stringsAsFactors = FALSE)))
  out[is.finite(out$value), ]
}

if (is.null(RESULT_FILES))
  RESULT_FILES <- find_latest_runs(RUNS_DIR, c(REF, names(DLS)), REPORT_FILE)
cat("Using result files:\n"); cat(paste0("  ", RESULT_FILES, "\n"), sep = "")
res <- do.call(rbind, lapply(RESULT_FILES, read_iamc))
dup <- unique(res[, c("Scenario", "Region", "Variable", "year")])
if (nrow(dup) < nrow(res))
  stop("The same scenario appears in more than one result file after removing ",
       "timestamps. Keep only one run per scenario in RESULT_FILES.")
report <- data.frame(check = character(), scenario = character(),
                     status = character(), detail = character(),
                     stringsAsFactors = FALSE)
add <- function(check, scen, status, detail = "") {
  report[nrow(report) + 1, ] <<- list(check, scen, status, detail)
  cat(sprintf("[%-12s] %-40s %-10s %s\n", status, check, scen, detail))
}
get <- function(s, v, r = NULL) {
  x <- res[res$Scenario == s & res$Variable %in% v, ]
  if (!is.null(r)) x <- x[x$Region %in% r, ]
  x
}
paired <- function(s, v, r = NULL) {
  a <- get(s, v, r); b <- get(REF, v, r)
  m <- merge(a, b, by = c("Region", "Variable", "year"), suffixes = c("", ".ref"))
  m
}
cum_gt <- function(x, from = 2020, to = 2100) {      # trapezoid, Mt -> Gt
  x <- x[x$year >= from & x$year <= to, ]; x <- x[order(x$year), ]
  if (nrow(x) < 2) return(NA)
  sum(diff(x$year) * (head(x$value, -1) + tail(x$value, -1)) / 2) / 1000
}
rel <- function(a, b) abs(a - b) / pmax(abs(b), 1e-9)

# A ----------------------------------------------------------------
for (s in c(REF, names(DLS)))
  add("A scenario present", s, if (s %in% res$Scenario) "PASS" else "FAIL")

for (s in names(DLS)) {
  # B
  m <- paired(s, V$price); m <- m[m$Region != WORLD, ]
  if (!nrow(m)) add("B carbon price = reference", s, "NOT VERIFIED", "variable missing")
  else { d <- max(rel(m$value, m$value.ref))
    add("B carbon price = reference", s, if (d <= TOL_REL) "PASS" else "FAIL",
        sprintf("max rel diff %.2e", d)) }
  # C
  for (v in c(V$gdp, V$pop)) {
    m <- paired(s, v)
    if (!nrow(m)) add(paste("C", v, "= reference"), s, "NOT VERIFIED", "variable missing")
    else { d <- max(rel(m$value, m$value.ref))
      add(paste("C", v, "= reference"), s, if (d <= TOL_REL) "PASS" else "WARN",
          sprintf("max rel diff %.2e", d)) }
  }
  # D
  m <- paired(s, V$fe); m <- m[m$year <= 2025, ]
  if (!nrow(m)) add("D unchanged <= 2025", s, "NOT VERIFIED")
  else { d <- max(rel(m$value, m$value.ref))
    add("D unchanged <= 2025", s, if (d <= TOL_REL) "PASS" else "FAIL",
        sprintf("max rel diff %.2e", d)) }
}

# E ----------------------------------------------------------------
mf <- read.csv(DESIRE_FILE, check.names = FALSE, stringsAsFactors = FALSE)
mf <- mf[mf$scenario == REF & mf[["year.closure.DLS.gaps"]] == 2040, ]
cmp_all <- NULL
for (s in names(DLS)) {
  f <- mf[mf[["DESIRE.type.of.run"]] == DLS[[s]],
          c("region", "variable", "year", "multiplication.factor")]
  names(f) <- c("Region", "Variable", "year", "mf_desire")
  m <- paired(s, V$fe_sec)
  m <- merge(m, f, by = c("Region", "Variable", "year"))
  m <- m[m$year > 2025 & m$value.ref > 0, ]
  if (!nrow(m)) { add("E realised vs DESIRE factor", s, "NOT VERIFIED", "no overlap"); next }
  m$mf_real <- m$value / m$value.ref
  m$rel_dev <- (m$mf_real - m$mf_desire) / m$mf_desire
  m$Scenario <- s
  cmp_all <- rbind(cmp_all, m)
  moved <- abs(m$mf_desire - 1) > 0.01
  wrong <- moved & sign(m$mf_real - 1) != sign(m$mf_desire - 1)
  add("E sign of change matches DESIRE", s, if (any(wrong)) "FAIL" else "PASS",
      sprintf("%d of %d cells with opposite sign", sum(wrong), sum(moved)))
  big <- abs(m$rel_dev) > TOL_MF
  w <- m[which.max(abs(m$rel_dev)), ]
  add("E size of change vs DESIRE", s, if (any(big)) "WARN" else "PASS",
      sprintf("%d cells >%.0f%%; worst %s %s %d: real %.3f vs %.3f",
              sum(big), 100 * TOL_MF, w$Region, w$Variable, w$year, w$mf_real, w$mf_desire))
}
if (!is.null(cmp_all)) write.csv(cmp_all, "dls_mf_comparison.csv", row.names = FALSE)

# F ----------------------------------------------------------------
m <- paired("SSP2_dls1", V$fe, WORLD); m <- m[m$year > 2025, ]
if (nrow(m)) add("F dls1 FE >= reference", "SSP2_dls1",
                 if (all(m$value >= m$value.ref * (1 - TOL_REL))) "PASS" else "FAIL")

# G ----------------------------------------------------------------
for (v in V$fe_sec[2:3]) {
  a <- get("SSP2_dls2", v, WORLD); b <- get("SSP2_dls3", v, WORLD)
  a <- a$value[a$year == 2040]; b <- b$value[b$year == 2040]
  if (length(a) && length(b))
    add(paste("G RI2 <= RI1 2040", v), "World", if (b <= a) "PASS" else "WARN",
        sprintf("RI1 %.2f, RI2 %.2f", a, b))
}

# H-L --------------------------------------------------------------
for (s in c(REF, names(DLS))) {
  b <- get(s, V$biomass, WORLD)
  if (!nrow(b)) add("H biomass limit", s, "NOT VERIFIED")
  else { mx <- max(b$value)
    add("H biomass limit", s, if (mx <= 110) "PASS" else if (mx <= 156) "WARN" else "FAIL",
        sprintf("max %.1f EJ/yr (110 preferred, 156 fallback)", mx)) }

  c2 <- get(s, V$ccs, WORLD)
  cg <- if (nrow(c2)) cum_gt(c2) else NA
  add("I geological storage <= 438 Gt", s,
      if (is.na(cg)) "NOT VERIFIED" else if (cg <= 438) "PASS" else "FAIL",
      if (is.na(cg)) "" else sprintf("%.0f Gt CO2 2020-2100", cg))

  e <- get(s, V$co2, WORLD)
  ce <- if (nrow(e)) cum_gt(e) else NA
  add("J cumulative CO2 2020-2100", s, if (is.na(ce)) "NOT VERIFIED" else "INFO",
      if (is.na(ce)) "" else sprintf("%.0f Gt CO2", ce))
}
e_ref <- cum_gt(get(REF, V$co2, WORLD)); e_d1 <- cum_gt(get("SSP2_dls1", V$co2, WORLD))
if (!is.na(e_ref) && !is.na(e_d1))
  add("J dls1 budget > reference", "SSP2_dls1", if (e_d1 > e_ref) "PASS" else "WARN",
      sprintf("%.0f vs %.0f Gt; equal values suggest the budget was re-fixed", e_d1, e_ref))

for (s in names(DLS)) {
  m <- paired(s, V$tradbio); m <- m[m$year > 2025, ]
  if (!nrow(m)) add("K traditional biomass <= ref", s, "NOT VERIFIED")
  else { up <- m[m$value > m$value.ref * (1 + 1e-3), ]
    add("K traditional biomass <= ref", s, if (nrow(up)) "WARN" else "PASS",
        if (nrow(up)) paste("higher in", paste(unique(up$Region), collapse = ",")) else "") }
}
for (v in V$desire_needs)
  add(paste("L reported:", v), REF, if (nrow(get(REF, v))) "PASS" else "WARN")

# Summary ----------------------------------------------------------
write.csv(report, "dls_protocol_report.csv", row.names = FALSE)
cat("\nSummary:\n"); print(table(report$status))
if (any(report$status == "FAIL")) stop("Protocol check has FAIL items - see dls_protocol_report.csv")
cat("No FAIL items. Review WARN / NOT VERIFIED before submission.\n")
