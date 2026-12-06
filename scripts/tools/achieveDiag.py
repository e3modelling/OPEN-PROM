"""Compact diagnostics of ACHIEVE runs, as plain text to copy-paste.

For each topic it prints the variables that explain a target (World unless stated), one row per variable,
with the values of every chosen run in a few years. Sector rows such as "Industry: Electricity" sum the
most detailed variables of that fuel in that sector, so nothing is counted twice.

Usage (from the repository root, like checkTargets.py):
    python scripts/tools/achieveDiag.py --compare                    # numbered list of runs, then choose
    python scripts/tools/achieveDiag.py --compare 12 14 --topic elec heat
    python scripts/tools/achieveDiag.py --compare 12 --years 2030 2035 2050

Topics: elec (electricity share), heat (heat supply CO2, steam use), industry (industry CO2), bio (biomass),
h2 (hydrogen), ccs (carbon capture), offshore (offshore wind by region), cars (car sales by technology).
"""
import argparse
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from checkTargets import DEFAULT_RUNS_DIR, list_runs, parse_selection, read_mif, short_name  # noqa: E402

SECTORS = ["Industry", "Residential", "Commercial", "Transportation", "Bunkers",
           "Agriculture, Fishing, Forestry", "Non-Energy Use"]
BIO = "(Biomass and Waste|Biodiesel|Biogasoline|Biokerosene|Biogas)"

# Each topic: (label, kind, pattern). kind "var" = one variable (exact name), "each" = every variable matching
# the regex, "leaf" = sum of the most detailed variables matching the regex.
TOPICS = {
    "elec": [("Final Energy", "var", "Final Energy"),
             ("Final Energy|Electricity", "var", "Final Energy|Electricity")] +
            [(f"{s}: total", "var", f"Final Energy|{s}") for s in SECTORS] +
            [(f"{s}: Electricity", "leaf", rf"Final Energy\|{re.escape(s)}\|(.*\|)?Electricity") for s in SECTORS],
    "heat": [("", "each", r"Emissions\|CO2\|Energy\|Supply\|(Heat|Combined Heat and Power|Electricity)"),
             ("", "each", r"Secondary Energy\|Heat(\|[^|]+)?"),
             ("", "each", r"Capacity\|Heat(\|[^|]+)?")] +
            [(f"{s}: Steam", "leaf", rf"Final Energy\|{re.escape(s)}\|(.*\|)?Steam") for s in SECTORS],
    "industry": [("", "each", r"Emissions\|CO2\|Energy\|Demand\|Industry(\|[^|]+)?"),
                 ("", "each", r"Carbon Capture\|Energy\|Demand\|Industry(\|[^|]+)?")],
    "bio": [("", "each", r"Price\|Primary Energy\|Biomass.*"),
            ("Primary Energy", "var", "Primary Energy"),
            ("", "each", r"Primary Energy\|Biomass(\|[^|]+)?"),
            ("", "each", r"Secondary Energy\|Electricity\|Biomass(\|[^|]+)?"),
            ("", "each", r"Carbon Capture\|Geological Storage\|Biomass"),
            ("", "each", r"Emissions\|CO2\|AFOLU(\|[^|]+)?")] +
           [(f"{s}: biofuels", "leaf", rf"Final Energy\|{re.escape(s)}\|(.*\|)?{BIO}") for s in SECTORS],
    "h2": [("", "each", r"Secondary Energy\|Hydrogen(\|[^|]+)?")] +
          [(f"{s}: Hydrogen", "leaf", rf"Final Energy\|{re.escape(s)}\|(.*\|)?Hydrogen") for s in SECTORS],
    "ccs": [("", "each", r"Carbon Capture(\|Energy(\|[^|]+)?|\|Geological Storage(\|[^|]+)?|\|Direct Air Capture)?")],
    "offshore": [("", "each", r"Capacity\|Electricity\|(Solar|Wind|Wind\|Onshore|Wind\|Offshore)")],
    "cars": [("", "each", r"Capacity Additions\|Passenger Cars(\|[^|]+)?"),
             ("", "each", r"Capacity Additions\|(Passenger Transport - Busses|Goods Transport - Trucks)"
                          r"(\|(Pure Electirc Engine|Fuel Cells: Hydrogen))?")],
}


class AllRegions:
    def __contains__(self, item):
        return True


def leaf_sum(data, regex, year):
    """Sum of the most detailed variables matching regex (a match is dropped if a deeper match is under it)."""
    rx = re.compile(regex + "$")
    names = [v for v in data if rx.match(v)]
    prefixes = [n.rsplit("|", 1)[0] for n in names]
    leaves = [n for n, p in zip(names, prefixes) if not any(q != p and q.startswith(p + "|") for q in prefixes)]
    values = [data[n][1].get(year) for n in leaves]
    return None if not leaves or any(v is None for v in values) else sum(values)


def rows_for(topic, datasets, region):
    """[(label, unit, {run: {year: value}}), ...] for one topic and region."""
    rows = []
    for label, kind, pattern in TOPICS[topic]:
        if kind == "each":
            rx = re.compile(pattern + "$")
            names = sorted({v for d in datasets.values() for v in d.get(region, {}) if rx.match(v)})
            for n in names:
                rows.append((n, next(d[region][n][0] for d in datasets.values() if n in d.get(region, {})),
                             {run: (d.get(region, {}).get(n, ("", {}))[1]) for run, d in datasets.items()}))
        elif kind == "var":
            unit = next((d[region][pattern][0] for d in datasets.values() if pattern in d.get(region, {})), "")
            rows.append((label, unit, {run: d.get(region, {}).get(pattern, ("", {}))[1] for run, d in datasets.items()}))
        else:  # leaf
            rows.append((label, "", {run: _LeafYears(d.get(region, {}), pattern) for run, d in datasets.items()}))
    return rows


class _LeafYears:
    """Looks like {year: value} but sums the leaf variables on demand."""
    def __init__(self, data, regex):
        self.data, self.regex = data, regex

    def get(self, year):
        return leaf_sum(self.data, self.regex, year)


def fmt(v):
    if v is None:
        return "-"
    return f"{v:.3g}" if abs(v) < 10 else f"{v:,.0f}"


def main():
    parser = argparse.ArgumentParser(description="Compact diagnostics of ACHIEVE runs (text to copy-paste).")
    parser.add_argument("--runs-dir", default=str(DEFAULT_RUNS_DIR))
    parser.add_argument("--compare", nargs="*", metavar="N", default=[], help="run numbers (1 3 5-8, or all)")
    parser.add_argument("--topic", nargs="*", default=list(TOPICS), choices=list(TOPICS))
    parser.add_argument("--years", nargs="*", type=int, default=[2025, 2030, 2035, 2050])
    parser.add_argument("--region", default="World")
    args = parser.parse_args()

    runs = list_runs(Path(args.runs_dir))
    print("Runs with a reporting.mif (oldest first):")
    for i, folder in enumerate(runs, start=1):
        print(f"  {i:>3}  {folder.name}")
    choice = " ".join(args.compare) or input("\nRuns to show (e.g. 1 2 5-8): ")
    chosen = [runs[i - 1] for i in parse_selection(choice, len(runs))]

    need_all = "offshore" in args.topic
    datasets = {}
    for folder in chosen:
        regions = AllRegions() if need_all else {args.region}
        datasets[short_name(folder)] = read_mif(folder / "reporting.mif", regions, args.region)

    names = list(datasets)
    print("\nRuns: " + "  ".join(f"[{i}] {n}" for i, n in enumerate(names, start=1)))
    print("Columns: " + " | ".join(f"[{i}] " + " ".join(str(y) for y in args.years) for i in range(1, len(names) + 1)))

    for topic in args.topic:
        region_list = [args.region]
        if topic == "offshore":
            region_list = [args.region] + sorted(r for r in datasets[names[0]] if r != args.region)
        for region in region_list:
            print(f"\n== {topic} ({region})")
            for label, unit, per_run in rows_for(topic, datasets, region):
                cells = " | ".join(" ".join(fmt(per_run[n].get(y)) for y in args.years) for n in names)
                if all(c in "- |" for c in cells):
                    continue
                print(f"{label} [{unit}]: {cells}" if unit else f"{label}: {cells}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
