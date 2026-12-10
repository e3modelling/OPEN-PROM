# ============================================================
# Climate Model (Emulator) Assessment Runner
# ============================================================
# Runs the IIASA climate-assessment workflow (MAGICC or CICERO-SCM) on the
# emissions.csv of an OPEN-PROM run folder and plots median GSAT against the
# climate-assessment reference output. See tutorial 13 for the installation.
#
# The Python workflow always runs in Linux: MAGICC needs Linux libraries. Two backends
# (config.json -> paths.climate_backend, or --backend):
#   wsl    (default) from Windows the script calls `wsl bash`; if R itself runs inside
#          WSL/Linux, bash is called directly. Installed with installClimateAssessmentToolWSL.sh
#          and installRimeWSL.sh.
#   docker everything runs in the image built from docker/Dockerfile.climate
#          (paths.climate_docker_image, default open-prom-climate:local). The OPEN-PROM checkout,
#          the RIME data cache and paths.magicc_path (MAGICC binary, probabilistic file,
#          infiller database) are mounted; no WSL installation is needed.
#
# Usage (from the OPEN-PROM root, or the VS Code task "RUN CLIMATE EMULATOR"):
#   Rscript scripts/tools/runClimateModels.r --model magicc --runFolder <name>
#   Rscript scripts/tools/runClimateModels.r --model ciceroscm --emissions <file> --output <dir>
#   --runFolder defaults to "latest": the most recent runs/* folder containing emissions.csv.
#
# Location of climate-assessment: config.json -> paths.climate_assessment_path,
# otherwise ../climate-assessment (same parent folder as OPEN-PROM).
#
# Outputs: <output>/<emissions>_alloutput.xlsx and <output>/Global_Mean_Temperature.png
# (default <output> = runs/<runFolder>/EmissionsOutput-<model>). All GSAT and GMST variables
# of the output are also appended to runs/<runFolder>/reporting.mif (region World);
# --steps report redoes only that step on an existing output.
#
# Climate feedback loop 1 (OPEN-PROM -> MAGICC -> RIME -> OPEN-PROM): after MAGICC,
#   scripts/tools/rimeMaps.py       median GSAT -> RIME degree-day maps (rime_maps_<ind>.nc)
#   scripts/tools/climDegreeDays.py maps -> iClimDegDays.csv (+ _absolute.csv, _diagnostics.png)
# run with the RIME environment (paths.rime_path, installed by scripts/tools/installRimeWSL.sh).
# Settings: config.json -> "climate_feedback". --steps rime reruns RIME on an existing MAGICC output.
#
# Climate impact reporting (--steps impacts): RIME maps for any Climate Solutions Explorer
# indicators (--indicators tr20,wsi,... or all), averaged per OPEN-PROM region by
# scripts/tools/rimeImpacts.py -> <output>/rime_impacts.mif/.csv; --tables true adds country
# results via RIME's table route -> rime_impacts_countries.mif/.csv. Settings: "climate_impacts".
#
# R packages: optparse, jsonlite, readxl, dplyr, ggplot2, magclass, quitte

suppressPackageStartupMessages({
  library(optparse)
  library(jsonlite)
  library(readxl)
  library(dplyr)
  library(ggplot2)
  library(magclass)
  library(quitte)
})

# Default for missing settings: NULL or a single empty string (lists and vectors are kept as they are).
`%||%` <- function(a, b) if (is.null(a) || (is.character(a) && length(a) == 1 && !nzchar(a))) b else a
onWindows <- .Platform$OS.type == "windows"

# Backend settings, set in Main from config.json / --backend.
BACKEND      <- "wsl"
DOCKER_IMAGE <- "open-prom-climate:local"
MAGICC_DIR   <- NULL   # folder with the MAGICC probabilistic file (and, for docker, binary + infiller DB)
CA_DIR_DOCKER  <- "/opt/climate-assessment"
RIME_PY_DOCKER <- "/opt/rime/.venv/bin/python"
INFILLER_DB  <- "1652361598937-ar6_emissions_vetted_infillerdatabase_10.5281-zenodo.6390768.csv"

# ------------------- Paths ----------------------

# A path that already lives inside the Docker image: passed through unchanged.
ctrPath <- function(x) structure(x, class = "ctrPath")

# Host path -> path seen by the Python workflow:
#   wsl:    "C:/Users/..." -> "/mnt/c/Users/..." (no-op when R already runs in Linux)
#   docker: path inside the container, via the bind mounts (added on demand)
toLinuxPath <- function(path) {
  if (inherits(path, "ctrPath")) return(unclass(path))
  if (BACKEND == "docker") return(toContainerPath(path))
  path <- normalizePath(path, winslash = "/", mustWork = FALSE)
  if (!onWindows) return(path)
  gsub("^([A-Za-z]):", "/mnt/\\L\\1", path, perl = TRUE)
}

# ------------------- Docker backend ----------------------

dockerMounts <- new.env()
dockerMounts$list <- list()

# Bind-mount a host folder at a container path (once per container path).
addMount <- function(host, ctr, readonly = FALSE) {
  for (m in dockerMounts$list) if (m$ctr == ctr) return(invisible(ctr))
  host <- normalizePath(host, winslash = "/", mustWork = FALSE)
  dockerMounts$list[[length(dockerMounts$list) + 1]] <- list(host = host, ctr = ctr, readonly = readonly)
  invisible(ctr)
}

# Host path -> container path. Paths outside every mount get their folder mounted under /ext/<n>
# (e.g. the region mapping inside the mrprom R library, the temporary run script).
toContainerPath <- function(path) {
  p <- normalizePath(path, winslash = "/", mustWork = FALSE)
  key <- function(x) if (onWindows) tolower(x) else x
  ms <- dockerMounts$list
  ms <- ms[order(-nchar(vapply(ms, function(m) m$host, "")))]   # most specific mount first
  for (m in ms) {
    if (key(p) == key(m$host)) return(m$ctr)
    if (startsWith(key(p), paste0(key(m$host), "/"))) return(paste0(m$ctr, substring(p, nchar(m$host) + 1)))
  }
  ctr <- paste0("/ext/", length(dockerMounts$list) + 1)
  if (dir.exists(p)) return(addMount(p, ctr))
  addMount(dirname(p), ctr)
  paste0(ctr, "/", basename(p))
}

checkDocker <- function(image) {
  if (!nzchar(Sys.which("docker"))) {
    stop("Docker not found. Install Docker Desktop (tutorial 16, section 1b) or set paths.climate_backend to \"wsl\".")
  }
  if (system2("docker", c("info"), stdout = FALSE, stderr = FALSE) != 0) {
    stop("Docker is installed but not running. Start Docker Desktop and retry.")
  }
  if (system2("docker", c("image", "inspect", image), stdout = FALSE, stderr = FALSE) != 0) {
    stop("Docker image '", image, "' not found. Build it once from the OPEN-PROM root:\n",
         "  docker build -t ", image, " -f docker/Dockerfile.climate .")
  }
}

# Run a bash script (container path) in a fresh container with all mounts.
runDocker <- function(script) {
  q <- function(x) shQuote(x, type = if (onWindows) "cmd" else "sh")
  mounts <- unlist(lapply(dockerMounts$list, function(m) c("--mount", q(paste0(
    "type=bind,source=", m$host, ",target=", m$ctr, if (m$readonly) ",readonly" else "")))))
  # Linux hosts: write outputs as the calling user, not root.
  user <- if (!onWindows) c("--user", paste0(system("id -u", intern = TRUE), ":", system("id -g", intern = TRUE)))
  env <- if (nzchar(Sys.getenv("MAGICC_WORKER_NUMBER"))) c("-e", paste0("MAGICC_WORKER_NUMBER=", Sys.getenv("MAGICC_WORKER_NUMBER")))
  system2("docker", c("run", "--rm", user, mounts, env, DOCKER_IMAGE, "bash", q(script)))
}

backendLabel <- function() if (BACKEND == "docker") "in Docker" else "in WSL"

# Single-quote for bash, so spaces and non-ASCII characters in paths are safe.
bashQuote <- function(x) paste0("'", gsub("'", "'\\\\''", x), "'")

findClimateAssessment <- function(cfg) {
  path <- cfg$paths$climate_assessment_path %||% file.path("..", "climate-assessment")
  path <- normalizePath(path, winslash = "/", mustWork = FALSE)
  if (!dir.exists(path)) {
    stop("climate-assessment not found at ", path,
         ". Set paths.climate_assessment_path in config.json (see tutorial 13).")
  }
  path
}

latestRunWithEmissions <- function() {
  dirs <- list.dirs("runs", recursive = FALSE)
  dirs <- dirs[file.exists(file.path(dirs, "emissions.csv"))]
  if (!length(dirs)) stop("No runs/* folder with an emissions.csv found. Pass --runFolder or --emissions.")
  basename(dirs[which.max(file.mtime(dirs))])
}

# ------------------- Model configuration ----------------------

# File inside climate-assessment; stays a container path when caDir is one (docker backend).
caPath <- function(caDir, ...) {
  p <- file.path(unclass(caDir), ...)
  if (inherits(caDir, "ctrPath")) ctrPath(p) else p
}

getModelConfig <- function(model, caDir) {
  magiccDir <- MAGICC_DIR %||% file.path(caDir, "magicc-files")
  switch(model,
    ciceroscm = list(
      version      = "v2019vCH4",
      probFile     = caPath(caDir, "data", "cicero", "subset_cscm_configfile.json"),
      expectedFile = caPath(caDir, "tests", "test-data", "expected-output-wg3", "two_ips_climate_cicero.xlsx"),
      extraArgs    = c("--scenario-batch-size", "20")
    ),
    magicc = list(
      version      = "v7.5.3",
      probFile     = file.path(magiccDir, "0fd0f62-derived-metrics-id-f023edb-drawnset.json"),
      expectedFile = caPath(caDir, "tests", "test-data", "expected-output-wg3", "two_ips_climate_magicc.xlsx"),
      extraArgs    = character(0)
    ),
    stop("Unsupported --model '", model, "'. Use magicc or ciceroscm.")
  )
}

# ------------------- Run the Python workflow (WSL or Docker) ----------------------

runAssessment <- function(model, caDir, emissionsFile, outputDir) {
  cfg <- getModelConfig(model, caDir)
  for (f in list(cfg$probFile, emissionsFile)) {
    if (!inherits(f, "ctrPath") && !file.exists(f)) stop("Missing file: ", f)
  }

  if (BACKEND == "docker" && model == "magicc") {
    requiredMagiccFiles <- file.path(MAGICC_DIR, "run", c(
      "MAGCFG_DEFAULTALL.CFG", "MAGCFG_USER.CFG", "MAGCFG_NMLYEARS.CFG"
    ))
    missingMagiccFiles <- requiredMagiccFiles[!file.exists(requiredMagiccFiles)]
    if (length(missingMagiccFiles)) {
      stop("MAGICC runtime files are missing from ", file.path(MAGICC_DIR, "run"), ":\n  ",
           paste(basename(missingMagiccFiles), collapse = "\n  "),
           "\nInstall/extract the complete MAGICC7 Linux binary package in paths.magicc_path; ",
           "the run/ configuration files must be alongside bin/.")
    }
  }

  infillingDb <- if (BACKEND == "docker") {
    candidate <- file.path(MAGICC_DIR, INFILLER_DB)
    if (file.exists(candidate)) candidate else NULL
  } else {
    candidate <- caPath(caDir, "data", INFILLER_DB)
    if (file.exists(candidate)) candidate else NULL
  }
  if (model == "magicc" && is.null(infillingDb)) {
    dbDir <- if (BACKEND == "docker") MAGICC_DIR else file.path(unclass(caDir), "data")
    stop("MAGICC requires the AR6 infiller database. Download it from ",
         "https://data.ene.iiasa.ac.at/ar6/ and place '", INFILLER_DB,
         "' in ", dbDir, ". For Docker, this is the folder set by paths.magicc_path.")
  }

  args <- c(
    toLinuxPath(emissionsFile), toLinuxPath(outputDir),
    "--model", model,
    "--model-version", cfg$version,
    "--num-cfgs", "600",
    "--probabilistic-file", toLinuxPath(cfg$probFile),
    cfg$extraArgs
  )
  if (!is.null(infillingDb)) {
    args <- c(args, "--infilling-database", toLinuxPath(infillingDb))
  }

  cat("Running", toupper(model), "assessment", backendLabel(), "...\n")
  # cd into climate-assessment so its .env (MAGICC executable, workers) is picked up.
  runPython(caDir, ".venv/bin/python", "scripts/run_workflow.py", args,
            "climate-assessment workflow", prepareMagicc = BACKEND == "docker" && model == "magicc")
}

# Run a Python script inside WSL (or bash directly when R runs in Linux), or in the Docker
# image. The command goes through a temporary bash script: avoids Windows -> Linux quoting
# problems; binary mode keeps the LF line endings bash requires. Docker scripts live
# inside the already-mounted checkout so Docker does not need to bind-mount R's temp folder.
runPython <- function(workDir, python, script, args, what, prepareMagicc = FALSE) {
  magiccSetup <- if (prepareMagicc) c(
    "magicc_source_root=$(dirname \"$(dirname \"$MAGICC_EXECUTABLE_7\")\")",
    "magicc_runtime_root=/tmp/magicc-runtime",
    "mkdir -p \"$magicc_runtime_root\"",
    "cp -a \"$magicc_source_root/bin\" \"$magicc_source_root/run\" \"$magicc_runtime_root/\"",
    "mkdir -p \"$magicc_runtime_root/out\"",
    "export MAGICC_EXECUTABLE_7=\"$magicc_runtime_root/bin/$(basename \"$MAGICC_EXECUTABLE_7\")\""
  ) else character(0)
  lines <- c(
    "set -e",
    magiccSetup,
    paste("cd", bashQuote(toLinuxPath(workDir))),
    paste(bashQuote(python), bashQuote(script), paste(bashQuote(args), collapse = " "))
  )
  shFile <- tempfile(tmpdir = if (BACKEND == "docker") getwd() else tempdir(), fileext = ".sh")
  con <- file(shFile, open = "wb")
  writeLines(enc2utf8(lines), con, sep = "\n", useBytes = TRUE)
  close(con)
  status <- if (BACKEND == "docker") {
    runDocker(toLinuxPath(shFile))
  } else if (onWindows) {
    system2("wsl", c("bash", shQuote(toLinuxPath(shFile))))
  } else {
    system2("bash", shQuote(shFile))
  }
  unlink(shFile)
  if (!identical(as.integer(status), 0L)) stop(what, " failed (exit status ", status, ").")
}

# ------------------- RIME: degree days for the buildings climate feedback ----------------------

findRegionMapping <- function(fb) {
  path <- fb$regionmapping %||% system.file("extdata", "regional", "regionmappingOPDEV5.csv", package = "mrprom")
  if (!nzchar(path) || !file.exists(path)) {
    stop("OPEN-PROM region mapping not found. Install mrprom or set climate_feedback.regionmapping in config.json.")
  }
  path
}

# RIME environment and data cache (shared by the feedback and the impacts steps).
rimeEnv <- function(cfg) {
  dataDir <- normalizePath(cfg$paths$rime_data_path %||% file.path("..", "rime-data"), winslash = "/", mustWork = FALSE)
  dir.create(dataDir, recursive = TRUE, showWarnings = FALSE)
  if (BACKEND == "docker") {
    addMount(dataDir, "/rime-data")
    return(list(python = RIME_PY_DOCKER, dataDir = dataDir, root = getwd()))
  }
  rimePath <- normalizePath(cfg$paths$rime_path %||% file.path("..", "rime"), winslash = "/", mustWork = FALSE)
  if (!dir.exists(rimePath)) stop("RIME not found at ", rimePath, ". Run scripts/tools/installRimeWSL.sh (tutorial 16).")
  list(python = paste0(toLinuxPath(rimePath), "/.venv/bin/python"), dataDir = dataDir, root = getwd())
}

# RIME maps for a set of indicators: median GSAT -> rime_maps_<indicator>.nc
runRimeMaps <- function(env, gsatFile, outputDir, indicators, ssp) {
  cat("RIME maps (", paste(indicators, collapse = ", "), ", ", ssp, ") ", backendLabel(), "...\n", sep = "")
  runPython(env$root, env$python, toLinuxPath("scripts/tools/rimeMaps.py"), c(
    "--gsat", toLinuxPath(gsatFile), "--indicators", indicators, "--ssp", ssp,
    "--impact-dir", toLinuxPath(env$dataDir), "--out-dir", toLinuxPath(outputDir)), "RIME map step")
}

# Feedback loop: degree-day maps -> iClimDegDays.csv
runRime <- function(cfg, gsatFile, outputDir) {
  fb <- cfg$climate_feedback %||% list()
  env <- rimeEnv(cfg)
  python <- env$python; root <- env$root; dataDir <- env$dataDir
  indicators <- c(fb$cdd_indicator %||% "sdd_c_24p0", fb$hdd_indicator)
  runRimeMaps(env, gsatFile, outputDir, indicators, fb$ssp %||% "SSP2")

  args <- c("--maps-dir", toLinuxPath(outputDir),
            "--regionmapping", toLinuxPath(findRegionMapping(fb)),
            "--natural-earth", toLinuxPath(dataDir),
            "--out", toLinuxPath(file.path(outputDir, "iClimDegDays.csv")),
            "--cdd-ind", indicators[1])
  if (!is.null(fb$hdd_indicator)) args <- c(args, "--hdd-ind", fb$hdd_indicator)
  if (!is.null(fb$pop_grid))      args <- c(args, "--pop-grid", toLinuxPath(fb$pop_grid))
  for (k in c("floor_cdd", "floor_hdd", "cap")) {
    if (!is.null(fb[[k]])) args <- c(args, paste0("--", gsub("_", "-", k)), fb[[k]])
  }
  cat("Degree-day ratios per OPEN-PROM region...\n")
  runPython(root, python, toLinuxPath("scripts/tools/climDegreeDays.py"), args, "Degree-day step")
  cat("To use it: copy", file.path(outputDir, "iClimDegDays.csv"),
      "to data/ and run OPEN-PROM with --climFeedback=on\n")
}

# Impact reporting: RIME maps for the chosen indicators -> rime_impacts.mif/.csv per OPEN-PROM region
# (+ rime_impacts_countries.mif/.csv with --tables). Settings: config.json -> "climate_impacts".
runImpacts <- function(cfg, gsatFile, outputDir, indicators, tables) {
  ci <- cfg$climate_impacts %||% list()
  fb <- cfg$climate_feedback %||% list()
  env <- rimeEnv(cfg)
  ssp <- ci$ssp %||% fb$ssp %||% "SSP2"
  runRimeMaps(env, gsatFile, outputDir, indicators, ssp)

  args <- c("--maps-dir", toLinuxPath(outputDir), "--indicators", indicators,
            "--regionmapping", toLinuxPath(findRegionMapping(fb)),
            "--natural-earth", toLinuxPath(env$dataDir),
            "--weighting", ci$weighting %||% "auto", "--ssp", ssp,
            "--out-dir", toLinuxPath(outputDir))
  if (!is.null(fb$pop_grid)) args <- c(args, "--pop-grid", toLinuxPath(fb$pop_grid))
  if (tables) {
    args <- c(args, "--tables", "--gsat", toLinuxPath(gsatFile),
              "--table-dir", toLinuxPath(file.path(env$dataDir, "tables")))
  }
  cat("Impacts per OPEN-PROM region", if (tables) "and per country", "...\n")
  runPython(env$root, env$python, toLinuxPath("scripts/tools/rimeImpacts.py"), args, "Impact step")
  cat("Impacts written to", file.path(outputDir, "rime_impacts.mif"),
      if (tables) "and rime_impacts_countries.mif" else "", "\n")
}

# ------------------- Plot median GSAT vs reference ----------------------

readMagpie <- function(file) as.magpie(as.quitte(read_excel(file)))

gsatVar <- function(x) {
  v <- grep("\\|Surface Temperature \\(GSAT\\).*50", getItems(x, dim = 3), value = TRUE)
  if (!length(v)) stop("No median GSAT variable found.")
  v
}

# One data frame (Year, Value, Scenario) per GSAT series of x.
gsatSeries <- function(x) {
  vars <- gsatVar(x)
  scen <- getItems(x, dim = "scenario")
  lapply(seq_along(vars), function(i) {
    df <- as.data.frame(x["World", , vars[i]])
    names(df)[names(df) == "period"] <- "Year"
    data.frame(Year = as.numeric(gsub("y", "", df$Year)), Value = df$Value,
               Scenario = scen[min(i, length(scen))])
  })
}

plotTemperature <- function(outputFile, expectedFile, outputDir, refModel = "REMIND-MAgPIE 3_2-4_6") {
  dfs <- gsatSeries(readMagpie(outputFile))[1]

  if (file.exists(expectedFile)) {
    expected <- readMagpie(expectedFile)
    keep <- grep(refModel, getItems(expected, dim = 3), value = TRUE, fixed = TRUE)
    if (length(keep)) dfs <- c(dfs, gsatSeries(expected[, , keep]))
  } else {
    cat("Reference output not found, plotting this run only:", expectedFile, "\n")
  }

  df <- bind_rows(dfs)

  p <- ggplot(df, aes(x = Year, y = Value, color = Scenario, linetype = Scenario)) +
    geom_line(linewidth = 1.2) +
    labs(title = "Global warming above the 1850-1900 mean", y = "°C", x = "Year") +
    theme_bw()
  plotOut <- file.path(outputDir, "Global_Mean_Temperature.png")
  ggsave(filename = plotOut, plot = p, width = 10, height = 6, dpi = 300)
  cat("Plot saved to", plotOut, "\n")
}

# ------------------- Append GSAT / GMST to reporting.mif ----------------------

# Copies every GSAT and GMST variable (all percentiles, raw and AR6-assessed) of the
# climate-assessment output into the run's reporting.mif, region "World", on the years of
# the MIF. Model and scenario are taken from the MIF so the rows line up with OPEN-PROM's.
# Rerunning replaces earlier copies, so the step can be repeated safely.
TEMP_PATTERN <- "Surface Temperature \\((GSAT|GMST)\\)"

appendTemperatureToMif <- function(outputFile, mifFile) {
  if (!file.exists(mifFile)) {
    cat("No reporting.mif in the run folder, temperatures not added:", mifFile, "\n")
    return(invisible(FALSE))
  }
  xl <- as.data.frame(read_excel(outputFile))
  names(xl) <- tolower(names(xl))
  xl <- xl[grepl(TEMP_PATTERN, xl$variable) & xl$region == "World", ]
  if (!nrow(xl)) stop("No GSAT/GMST variables found in ", outputFile)

  raw <- readChar(mifFile, file.info(mifFile)$size, useBytes = TRUE)
  eol <- if (grepl("\r\n", raw, fixed = TRUE)) "\r\n" else "\n"
  lines <- strsplit(raw, "\r?\n")[[1]]
  lines <- lines[nzchar(lines)]
  header <- strsplit(lines[1], ";", fixed = TRUE)[[1]]
  years <- header[-(1:5)]
  first <- strsplit(lines[2], ";", fixed = TRUE)[[1]]

  # Drop GSAT/GMST rows from an earlier run of this step.
  old <- grepl(paste0("^[^;]*;[^;]*;World;[^;]*", TEMP_PATTERN), lines[-1])
  body <- lines[-1][!old]

  vals <- sapply(years, function(y) {
    v <- if (y %in% names(xl)) suppressWarnings(as.numeric(xl[[y]])) else rep(NA_real_, nrow(xl))
    ifelse(is.na(v), "N/A", format(round(v, 4), scientific = FALSE, trim = TRUE))
  })
  vals <- matrix(vals, nrow = nrow(xl))
  new <- paste0(paste(first[1], first[2], "World", xl$variable, xl$unit,
                      apply(vals, 1, paste, collapse = ";"), sep = ";"), ";")

  con <- file(mifFile, open = "wb")
  writeLines(c(lines[1], body, new), con, sep = eol, useBytes = TRUE)
  close(con)
  cat("Added", length(new), "GSAT/GMST variables to", mifFile,
      if (any(old)) paste0("(replaced ", sum(old), " earlier rows)") else "", "\n")
  invisible(TRUE)
}

# ------------------- Main ----------------------

opt <- parse_args(OptionParser(option_list = list(
  make_option("--model", type = "character", default = "magicc",
              help = "Climate emulator: magicc (default) or ciceroscm"),
  make_option("--runFolder", type = "character", default = NULL,
              help = "Run folder under runs/ (default: latest one with emissions.csv)"),
  make_option("--emissions", type = "character", default = NULL,
              help = "Custom emissions CSV (overrides --runFolder)"),
  make_option("--output", type = "character", default = NULL,
              help = "Custom output directory"),
  make_option("--steps", type = "character", default = "all",
              help = paste("all = MAGICC, then RIME degree days (feedback); emulator = MAGICC only;",
                           "rime = RIME degree days from an existing MAGICC output;",
                           "report = add GSAT/GMST of an existing MAGICC output to reporting.mif;",
                           "impacts = RIME impacts for --indicators (runs MAGICC first if no output exists)")),
  make_option("--indicators", type = "character", default = NULL,
              help = "impacts: comma-separated RIME indicators, or 'all' (default: config.json climate_impacts.indicators)"),
  make_option("--tables", type = "character", default = NULL,
              help = "impacts: also country tables, true/false (default: config.json climate_impacts.tables)"),
  make_option("--backend", type = "character", default = NULL,
              help = "wsl or docker (default: config.json paths.climate_backend, otherwise wsl)")
)))
if (!opt$steps %in% c("all", "emulator", "rime", "impacts", "report")) {
  stop("--steps must be all, emulator, rime, impacts or report")
}

# All RIME-ready indicators of the Climate Solutions Explorer data (gridded maps, SSP2)
ALL_INDICATORS <- c("sdd_c", "sdd_c_18p3", "sdd_c_20p0", "sdd_c_24p0",
                    paste0("hw_", c("95", "97", "99"), rep(c("_3", "_5", "_7", "_10"), each = 3)),
                    paste0("hwd_", c("95", "97", "99"), rep(c("_3", "_5", "_7", "_10"), each = 3)),
                    "tr20", "cdd", "pr_r10", "pr_r20", "pr_r95p", "pr_r99p", "sdii",
                    "dri", "dri_qtot", "iavar", "iavar_qtot", "seas", "seas_qtot", "wsi",
                    "lc", "pm2p5_2030", "pm2p5_2050")

cfg <- if (file.exists("config.json")) fromJSON("config.json") else list()

BACKEND <- tolower(opt$backend %||% cfg$paths$climate_backend %||% "wsl")
if (!BACKEND %in% c("wsl", "docker")) stop("--backend / paths.climate_backend must be wsl or docker")
if (BACKEND == "docker") {
  DOCKER_IMAGE <- cfg$paths$climate_docker_image %||% DOCKER_IMAGE
  checkDocker(DOCKER_IMAGE)
  addMount(getwd(), "/openprom")
  # MAGICC is licensed per user: binary, probabilistic file and infiller database come from the host.
  MAGICC_DIR <- normalizePath(cfg$paths$magicc_path %||% file.path("..", "magicc"), winslash = "/", mustWork = FALSE)
  if (dir.exists(MAGICC_DIR)) {
    addMount(MAGICC_DIR, "/inputs", readonly = TRUE)
  } else if (opt$model == "magicc" && opt$steps %in% c("all", "emulator", "impacts")) {
    stop("MAGICC folder not found at ", MAGICC_DIR, ". Set paths.magicc_path in config.json (tutorial 16, section 1b).")
  }
  caDir <- ctrPath(CA_DIR_DOCKER)
} else {
  caDir <- findClimateAssessment(cfg)
}

if (is.null(opt$emissions)) {
  runFolder <- opt$runFolder %||% "latest"
  if (runFolder == "latest") runFolder <- latestRunWithEmissions()
  runDir <- file.path("runs", runFolder)
  emissions <- file.path(runDir, "emissions.csv")
} else {
  emissions <- opt$emissions
  runDir <- dirname(emissions)
}
emissions <- normalizePath(emissions, winslash = "/", mustWork = TRUE)
output <- normalizePath(opt$output %||% file.path(runDir, paste0("EmissionsOutput-", opt$model)),
                        winslash = "/", mustWork = FALSE)
dir.create(output, recursive = TRUE, showWarnings = FALSE)

cat("Model:    ", opt$model, "\nEmissions:", emissions, "\nOutput:   ", output,
    "\nBackend:  ", BACKEND, if (BACKEND == "docker") paste0("(image ", DOCKER_IMAGE, ")"),
    "\nclimate-assessment:", unclass(caDir), "\n")

outputFile <- file.path(output, paste0(tools::file_path_sans_ext(basename(emissions)), "_alloutput.xlsx"))

if (opt$steps %in% c("all", "emulator") || (opt$steps == "impacts" && !file.exists(outputFile))) {
  runAssessment(opt$model, caDir, emissions, output)
  if (!file.exists(outputFile)) stop("Workflow finished but output is missing: ", outputFile)
  plotTemperature(outputFile, getModelConfig(opt$model, caDir)$expectedFile, output)
  appendTemperatureToMif(outputFile, file.path(runDir, "reporting.mif"))
}

if (opt$steps == "report") {
  if (!file.exists(outputFile)) stop("No emulator output to read temperatures from: ", outputFile)
  appendTemperatureToMif(outputFile, file.path(runDir, "reporting.mif"))
}

if (opt$steps %in% c("all", "rime")) {
  if (!file.exists(outputFile)) stop("No emulator output to read GSAT from: ", outputFile, ". Run --steps emulator first.")
  runRime(cfg, outputFile, output)
}

if (opt$steps == "impacts") {
  ci <- cfg$climate_impacts %||% list()
  ind <- if (is.null(opt$indicators)) unlist(ci$indicators) else trimws(strsplit(opt$indicators, ",")[[1]])
  if (!length(ind)) stop("No indicators: pass --indicators or set climate_impacts.indicators in config.json.")
  if (identical(ind, "all")) ind <- ALL_INDICATORS
  unknown <- setdiff(ind, ALL_INDICATORS)
  if (length(unknown)) stop("Unknown indicator(s): ", paste(unknown, collapse = ", "),
                            ". Available: ", paste(ALL_INDICATORS, collapse = ", "))
  tables <- if (is.null(opt$tables)) isTRUE(ci$tables) else tolower(opt$tables) %in% c("true", "1", "yes")
  runImpacts(cfg, outputFile, output, ind, tables)
}
