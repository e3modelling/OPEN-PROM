"""Read-only access to OPEN-PROM run folders (reporting.mif, config.json, modelstat.txt)."""

from __future__ import annotations

import difflib
import json
import logging
import re
import threading
from collections import Counter, OrderedDict
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path

logger = logging.getLogger("open-prom-mcp")

MIF_NAME = "reporting.mif"
ID_COLUMNS = ["Model", "Scenario", "Region", "Variable", "Unit"]

# GAMS model statuses that start.R (isRunSuccessful) accepts as a successful solve.
ACCEPTED_STATUSES = {2, 5}
STATUS_LABELS = {
    1: "optimal",
    2: "locally optimal",
    3: "unbounded",
    4: "infeasible",
    5: "locally infeasible",
    6: "intermediate infeasible",
    7: "intermediate nonoptimal",
}
STATUS_LINE = re.compile(r"Country:(\S+)\s+Model Status:([\d.]+)\s+Year:(\d+)")

MAX_OPEN_MIFS = 8


class RunStoreError(ValueError):
    """A problem the caller can fix, e.g. an unknown run or variable name."""


def _suggest(name: str, options, n: int = 5) -> str:
    by_lower = {option.lower(): option for option in options}
    close = difflib.get_close_matches(name.lower(), list(by_lower), n=n, cutoff=0.5)
    return f" Did you mean: {'; '.join(by_lower[c] for c in close)}?" if close else ""


class MifFile:
    """A MIF file indexed by (variable, region).

    Only the index is kept in memory; values are read from disk on request, because one
    reporting.mif holds about 10 million numbers.
    """

    def __init__(self, path: Path):
        self.path = path
        self.units: dict[str, str] = {}
        self.regions: list[str] = []
        self._offsets: dict[tuple[str, str], int] = {}
        seen_regions: set[str] = set()

        with path.open("rb") as handle:
            header = self._split(handle.readline())
            if header[:5] != ID_COLUMNS:
                raise RunStoreError(f"{path.name} is not a MIF file with columns {ID_COLUMNS}.")
            self.years = [int(column) for column in header[5:] if column]
            offset = handle.tell()
            for line in handle:
                fields = line.split(b";", 5)
                if len(fields) == 6:
                    region, variable, unit = (f.decode("utf-8", "replace") for f in fields[2:5])
                    self._offsets[(variable, region)] = offset
                    self.units[variable] = unit
                    if region not in seen_regions:
                        seen_regions.add(region)
                        self.regions.append(region)
                offset += len(line)

    @staticmethod
    def _split(line: bytes) -> list[str]:
        return line.decode("utf-8", "replace").rstrip("\r\n").split(";")

    def resolve_variable(self, name: str) -> str:
        if name in self.units:
            return name
        for variable in self.units:
            if variable.lower() == name.strip().lower():
                return variable
        raise RunStoreError(
            f"Unknown variable '{name}'.{_suggest(name, self.units)} Use search_variables to find exact names."
        )

    def resolve_region(self, name: str) -> str:
        for region in self.regions:
            if region.lower() == name.strip().lower():
                return region
        raise RunStoreError(f"Unknown region '{name}'. Available regions: {', '.join(self.regions)}.")

    def resolve_years(self, years: list[int]) -> list[int]:
        missing = sorted(set(years) - set(self.years))
        if missing:
            raise RunStoreError(f"Years {missing} are not available. Range: {self.years[0]}-{self.years[-1]}.")
        return sorted(set(years))

    def values(self, variable: str, region: str, years: list[int]) -> dict[int, float | None] | None:
        """Values by year, or None if this variable is not reported for this region."""
        offset = self._offsets.get((variable, region))
        if offset is None:
            return None
        with self.path.open("rb") as handle:
            handle.seek(offset)
            cells = self._split(handle.readline())[5:]
        by_year = dict(zip(self.years, cells))
        return {year: _number(by_year.get(year, "")) for year in years}

    def search(self, query: str) -> list[str]:
        """Variables containing every word of the query; if there are none, those matching the most words."""
        words = re.findall(r"[^\s|]+", query.lower())
        if not words:
            return sorted(self.units, key=lambda v: (v.count("|"), v))
        hits = {}
        for variable in self.units:
            count = sum(word in variable.lower() for word in words)
            if count:
                hits[variable] = count
        best = max(hits.values(), default=0)
        matches = [variable for variable, count in hits.items() if count == best]
        return sorted(matches, key=lambda v: (v.lower() != query.strip().lower(), v.count("|"), len(v), v))


def _number(text: str) -> float | None:
    try:
        value = float(text)
    except ValueError:
        return None
    # NaN and infinity are not valid JSON.
    return value if abs(value) < float("inf") else None


@dataclass(frozen=True)
class Run:
    run_id: str
    folder: Path

    def _json(self, name: str) -> dict:
        try:
            content = json.loads((self.folder / name).read_text(encoding="utf-8-sig"))
        except (OSError, ValueError):
            return {}
        return content if isinstance(content, dict) else {}

    @property
    def scenario(self) -> dict:
        # Only the scenario block: the rest of config.json holds local paths.
        return self._json("config.json").get("scenario") or {}

    @property
    def git(self) -> dict:
        # Only the code version: metadata.json also holds author names and local file lists.
        info = self._json("metadata.json").get("Git Information") or {}
        return {
            label: info[key][0]
            for label, key in (("branch", "Branch Name"), ("commit", "Commit Hash"), ("date", "Date"))
            if info.get(key)
        }

    @property
    def finished(self) -> str:
        modified = (self.folder / MIF_NAME).stat().st_mtime
        return datetime.fromtimestamp(modified, timezone.utc).strftime("%Y-%m-%d %H:%M UTC")

    def solve_status(self) -> dict:
        """Solver outcome, with the same success rule as isRunSuccessful in start.R."""
        try:
            text = (self.folder / "modelstat.txt").read_text(encoding="utf-8", errors="replace")
        except OSError:
            text = ""
        records = [(region, int(float(code)), int(year)) for region, code, year in STATUS_LINE.findall(text)]
        if not records:
            return {"result": "unknown", "detail": "modelstat.txt is missing or empty."}
        issues = [
            {"region": region, "year": year, "status": STATUS_LABELS.get(code, f"GAMS model status {code}")}
            for region, code, year in records
            if code not in (1, 2)
        ]
        counts = Counter(issue["status"] for issue in issues)
        return {
            "result": "successful" if all(code in ACCEPTED_STATUSES for _, code, _ in records) else "failed",
            "solves": len(records),
            "last_year_solved": max(year for _, _, year in records),
            "solves_not_optimal": dict(counts),
            "examples_not_optimal": issues[:20],
        }


class RunStore:
    """Finds runs below one or more folders. A folder that is itself a run is also accepted."""

    def __init__(self, folders: list[Path]):
        self.folders = [Path(folder).resolve() for folder in folders]
        self._mifs: OrderedDict[tuple, MifFile] = OrderedDict()
        self._lock = threading.Lock()

    def runs(self) -> list[Run]:
        """All runs that have a reporting.mif, newest first."""
        found: dict[str, Run] = {}
        for root in self.folders:
            if not root.is_dir():
                logger.warning("Runs folder does not exist: %s", root)
                continue
            for folder in [root, *sorted(p for p in root.iterdir() if p.is_dir())]:
                if not (folder / MIF_NAME).is_file():
                    continue
                if folder.name in found and found[folder.name].folder != folder:
                    logger.warning("Ignoring %s: another run has the same name", folder)
                    continue
                found[folder.name] = Run(folder.name, folder)
        return sorted(found.values(), key=lambda run: (run.folder / MIF_NAME).stat().st_mtime, reverse=True)

    def get(self, run_id: str) -> Run:
        """Look a run up by folder name, or by scenario name if only one run has it."""
        # Names are matched against the folders found, never joined into a path.
        runs = self.runs()
        wanted = run_id.strip().lower()
        for run in runs:
            if run.run_id.lower() == wanted:
                return run
        same_scenario = [run for run in runs if str(run.scenario.get("scenario_name", "")).lower() == wanted]
        if len(same_scenario) == 1:
            return same_scenario[0]
        if same_scenario:
            ids = "; ".join(run.run_id for run in same_scenario)
            raise RunStoreError(f"Several runs have scenario name '{run_id}'. Use one of these run ids: {ids}.")
        raise RunStoreError(
            f"Unknown run '{run_id}'.{_suggest(run_id, [r.run_id for r in runs])} Use list_runs to see what is available."
        )

    def mif(self, run: Run) -> MifFile:
        path = run.folder / MIF_NAME
        stat = path.stat()
        key = (path, stat.st_mtime_ns, stat.st_size)
        with self._lock:
            if key not in self._mifs:
                self._mifs[key] = MifFile(path)
                while len(self._mifs) > MAX_OPEN_MIFS:
                    self._mifs.popitem(last=False)
            self._mifs.move_to_end(key)
            return self._mifs[key]
