"""Compact diagnostics of ACHIEVE runs, as plain text to copy-paste.

For each topic it prints the variables that explain a target (World unless stated), one row per variable,
with the values of every chosen run in a few years. Sector rows such as "Industry: Electricity" sum the
most detailed variables of that fuel in that sector, so nothing is counted twice.

Usage (from the repository root, like checkTargets.py):
    python scripts/tools/achieveDiag.py --compare                    # numbered list of runs, then choose
    python scripts/tools/achieveDiag.py --compare 12 14 --topic elec heat
    python scripts/tools/achieveDiag.py --compare 12 --years 2030 2035 2050
    python scripts/tools/achieveDiag.py --brief Bioenergy-Policy-v2-fb --topic bio     # one short line to retype
    python scripts/tools/achieveDiag.py --brief PowerIndustry-Policy-v2 --topic heat industry --years 2030
    python scripts/tools/achieveDiag.py --h2regions AG_NPi AG_power_industry_real --years 2030   # hydrogen by region
    python scripts/tools/achieveDiag.py --h2path AG_NPi AG_power_industry_real                   # hydrogen 2026-2030

Topics: elec (electricity share), heat (heat supply CO2, steam use), industry (industry CO2), bio (biomass),
h2 (hydrogen), ccs (carbon capture), offshore (offshore wind by region), cars (car sales by technology),
avi (aviation: CO2, fuel use and prices of fossil kerosene, biokerosene and hydrogen, hydrogen vs kerosene aircraft).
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
AVI = r"(Transportation\|Passenger Transport - Aviation|Bunkers\|Bunkers aviation)"  # PA and BAV, as in checkTargets
AVIFUEL = "(Fossil Kerosene|Biokerosene|Hydrogen)"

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
    "avi": [("", "each", rf"Emissions\|CO2\|Energy\|Demand\|{AVI}"),
            ("", "each", rf"Final Energy\|{AVI}(\|{AVIFUEL})?"),
            ("", "each", rf"Price\|Final Energy\|{AVI}\|{AVIFUEL}"),
            ("", "each", r"Capacity\|Passenger Transport - Aviation\|(Fuel Cells: Hydrogen|Gas Turbine fueled by Kerosene)")],
}


def _leaf(sector, fuel):
    return rf"Final Energy\|{re.escape(sector)}\|(.*\|)?{fuel}"


# --brief: a few key numbers per topic in one line (short labels, one year), to retype by hand.
BRIEF = {
    "elec": (2035, [("FE", "var", "Final Energy"), ("Elec", "var", "Final Energy|Electricity"),
                    ("IndFE", "var", "Final Energy|Industry"), ("IndE", "leaf", _leaf("Industry", "Electricity")),
                    ("ResFE", "var", "Final Energy|Residential"), ("ResE", "leaf", _leaf("Residential", "Electricity")),
                    ("ComFE", "var", "Final Energy|Commercial"), ("ComE", "leaf", _leaf("Commercial", "Electricity")),
                    ("TraFE", "var", "Final Energy|Transportation"), ("TraE", "leaf", _leaf("Transportation", "Electricity"))]),
    "heat": (2030, [("TotCO2", "var", "Emissions|CO2|Energy and Industrial Processes"),
                    ("HeatCO2", "var", "Emissions|CO2|Energy|Supply|Heat"),
                    ("CHPCO2", "var", "Emissions|CO2|Energy|Supply|Combined Heat and Power"),
                    ("ElecCO2", "var", "Emissions|CO2|Energy|Supply|Electricity"),
                    ("Heat", "var", "Secondary Energy|Heat"), ("HeatCoal", "var", "Secondary Energy|Heat|Coal"),
                    ("HeatGas", "var", "Secondary Energy|Heat|Gas"), ("IndSteam", "leaf", _leaf("Industry", "Steam"))]),
    "industry": (2030, [("Ind", "var", "Emissions|CO2|Energy|Demand|Industry"),
                        ("Steel", "var", "Emissions|CO2|Energy|Demand|Industry|Iron and Steel"),
                        ("Cement", "var", "Emissions|CO2|Energy|Demand|Industry|Non Metallic Minerals"),
                        ("Chem", "var", "Emissions|CO2|Energy|Demand|Industry|Chemicals"),
                        ("OI", "var", "Emissions|CO2|Energy|Demand|Industry|Other Industrial sectors"),
                        ("CCSind", "var", "Carbon Capture|Energy|Demand|Industry")]),
    "bio": (2050, [("Price", "var", "Price|Primary Energy|Biomass and Waste"), ("PE", "var", "Primary Energy"),
                   ("PEbio", "var", "Primary Energy|Biofuels"), ("ElecBio", "var", "Secondary Energy|Electricity|Biofuels"),
                   ("BECCS", "var", "Carbon Capture|Geological Storage|Biomass"), ("AFOLU", "var", "Emissions|CO2|AFOLU"),
                   ("IndBio", "leaf", _leaf("Industry", BIO)), ("ResBio", "leaf", _leaf("Residential", BIO)),
                   ("TraBio", "leaf", _leaf("Transportation", BIO)), ("BunBio", "leaf", _leaf("Bunkers", BIO))]),
    "h2": (2050, [("H2", "var", "Secondary Energy|Hydrogen"), ("fromElec", "var", "Secondary Energy|Hydrogen|Electricity"),
                  ("fromWind", "var", "Secondary Energy|Hydrogen|Wind"), ("fromSolar", "var", "Secondary Energy|Hydrogen|Solar"),
                  ("fromGas", "var", "Secondary Energy|Hydrogen|Gas"), ("Tra", "leaf", _leaf("Transportation", "Hydrogen")),
                  ("Ind", "leaf", _leaf("Industry", "Hydrogen")), ("Bun", "leaf", _leaf("Bunkers", "Hydrogen")),
                  ("Avi", "leaf", rf"Final Energy\|{AVI}\|Hydrogen"),
                  ("Trucks", "var", "Final Energy|Transportation|Goods Transport - Trucks|Hydrogen"),
                  ("pH2avi", "var", "Price|Final Energy|Bunkers|Bunkers aviation|Hydrogen"),
                  ("fromBio", "var", "Secondary Energy|Hydrogen|Biofuels"), ("fromCoal", "var", "Secondary Energy|Hydrogen|Coal"),
                  ("Cars", "var", "Final Energy|Transportation|Passenger Transport - Cars|Hydrogen"),
                  ("Ships", "var", "Final Energy|Bunkers|Bunkers maritime|Hydrogen"),
                  ("ElecFromH2", "var", "Secondary Energy|Electricity|Hydrogen"),
                  ("HeatFromH2", "var", "Secondary Energy|Heat|Hydrogen"),  # hydrogen fuel-cell CHP (TSTE1AH2F)
                  ("pBiomass", "var", "Price|Primary Energy|Biomass and Waste")]),
    "ccs": (2030, [("CCS", "var", "Carbon Capture|Energy"), ("Demand", "var", "Carbon Capture|Energy|Demand"),
                   ("Supply", "var", "Carbon Capture|Energy|Supply"), ("DAC", "var", "Carbon Capture|Direct Air Capture"),
                   ("BECCS", "var", "Carbon Capture|Geological Storage|Biomass")]),
    "offshore": (2030, [("Offshore", "var", "Capacity|Electricity|Wind|Offshore"), ("Solar", "var", "Capacity|Electricity|Solar"),
                        ("Wind", "var", "Capacity|Electricity|Wind")]),
    # Aviation = PA + BAV. Prices are those of bunker aviation (PA has the same World prices).
    "avi": (2050, [("CO2", "leaf", rf"Emissions\|CO2\|Energy\|Demand\|{AVI}"),
                   ("FE", "leaf", rf"Final Energy\|{AVI}"),
                   ("Ker", "leaf", rf"Final Energy\|{AVI}\|Fossil Kerosene"),
                   ("Bio", "leaf", rf"Final Energy\|{AVI}\|Biokerosene"),
                   ("H2", "leaf", rf"Final Energy\|{AVI}\|Hydrogen"),
                   ("pKer", "var", "Price|Final Energy|Bunkers|Bunkers aviation|Fossil Kerosene"),
                   ("pBio", "var", "Price|Final Energy|Bunkers|Bunkers aviation|Biokerosene"),
                   ("pH2", "var", "Price|Final Energy|Bunkers|Bunkers aviation|Hydrogen")]),
}


def find_run(runs, fragment):
    """Newest run whose name (without timestamp) equals fragment, else newest whose folder name contains it
    (case-insensitive). So "Bioenergy-Policy-v2" picks the v2 run, not "Bioenergy-Policy-v2-fb"."""
    exact = [r for r in runs if short_name(r).lower().endswith(fragment.lower())
             and (len(short_name(r)) == len(fragment) or short_name(r)[-len(fragment) - 1] in "-_")]
    hits = exact or [r for r in runs if fragment.lower() in r.name.lower()]
    if not hits:
        sys.exit(f"No run folder name contains '{fragment}'")
    return hits[-1]


def brief(folder, topics, year_override, region):
    """One line per topic with the key numbers of one run."""
    need_all = "offshore" in topics
    data = read_mif(folder / "reporting.mif", AllRegions() if need_all else {region}, region)
    print(short_name(folder))
    for topic in topics:
        year, spec = BRIEF[topic]
        year = year_override or year
        d = data.get(region, {})
        cells = []
        for label, kind, pattern in spec:
            v = leaf_sum(d, pattern, year) if kind == "leaf" else d.get(pattern, ("", {}))[1].get(year)
            cells.append(f"{label}={fmt(v)}")
        if topic == "industry":  # industry as in making_figures.ipynb: direct + processes + share of power CO2
            direct = d.get("Emissions|CO2|Energy|Demand|Industry", ("", {}))[1].get(year)
            proc = d.get("Emissions|CO2|Industrial Processes", ("", {}))[1].get(year)
            ind_el = leaf_sum(d, r"Final Energy\|Industry\|[^|]+\|Electricity", year)
            fe_el = d.get("Final Energy|Electricity", ("", {}))[1].get(year)
            pw = d.get("Emissions|CO2|Energy|Supply|Electricity", ("", {}))[1].get(year)
            if None not in (direct, proc, ind_el, fe_el, pw) and fe_el:
                alloc = ind_el / fe_el * pw
                cells += [f"Proc={fmt(proc)}", f"ElecShare={ind_el / fe_el:.2f}", f"PowerCO2={fmt(pw)}",
                          f"ElecAlloc={fmt(alloc)}", f"NotebookIndustry={fmt(direct + proc + alloc)}"]
        if topic == "offshore":  # the five regions with the most offshore wind
            var = "Capacity|Electricity|Wind|Offshore"
            regs = sorted(((r, rd[var][1].get(year) or 0) for r, rd in data.items() if r != region and var in rd),
                          key=lambda x: -x[1])[:5]
            cells += [f"{r}={fmt(v)}" for r, v in regs]
        print(f"  {topic} {year}: " + " ".join(cells))


H2, H2SOL = "Secondary Energy|Hydrogen", "Secondary Energy|Hydrogen|Solar"


def h2_regions(folder_a, folder_b, year, top=4):
    """Is a change in world solar hydrogen a shift of hydrogen demand between regions, or a change of the
    production mix inside regions? Prints run B's world solar hydrogen as it would be if every region kept
    run A's solar share of its own hydrogen, and the regions whose solar hydrogen changes most."""
    runs = []
    for folder in (folder_a, folder_b):
        data = read_mif(folder / "reporting.mif", AllRegions(), "World")
        regs = {r: (d.get(H2, ("", {}))[1].get(year) or 0.0, d.get(H2SOL, ("", {}))[1].get(year) or 0.0)
                for r, d in data.items() if r not in ("World", "EU")}  # model regions only (EU = sum of members)
        runs.append((short_name(folder), regs))
    (na, a), (nb, b) = runs
    total = lambda regs, i: sum(v[i] for v in regs.values())
    cf = sum(h2b * (a[r][1] / a[r][0] if r in a and a[r][0] > 0 else 0.0) for r, (h2b, _) in b.items())
    print(f"Hydrogen by region {year}, {na} -> {nb} (TWh)")
    print(f"  World: H2 {fmt(total(a, 0))} -> {fmt(total(b, 0))}, solar {fmt(total(a, 1))} -> {fmt(total(b, 1))}, "
          f"solar if each region kept its {na} solar share: {fmt(cf)}")
    for r in sorted(set(a) & set(b), key=lambda r: -abs(b[r][1] - a[r][1]))[:top]:
        print(f"  {r}: H2 {fmt(a[r][0])} -> {fmt(b[r][0])}, solar {fmt(a[r][1])} -> {fmt(b[r][1])}")


def h2_path(folder_a, folder_b, years):
    """World hydrogen production and its solar part, year by year, for two runs."""
    (na, a), (nb, b) = [(short_name(f), read_mif(f / "reporting.mif", {"World"}, "World")["World"])
                        for f in (folder_a, folder_b)]
    get = lambda d, var, y: d.get(var, ("", {}))[1].get(y)
    print(f"World hydrogen, {na} / {nb} (TWh)")
    for y in years:
        print(f"  {y}: H2 {fmt(get(a, H2, y))} / {fmt(get(b, H2, y))}, "
              f"solar {fmt(get(a, H2SOL, y))} / {fmt(get(b, H2SOL, y))}")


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
    parser.add_argument("--brief", nargs="+", metavar="NAME",
                        help="short mode: runs given by part of their folder name (newest match), "
                             "a few key numbers per topic on one line")
    parser.add_argument("--h2regions", nargs=2, metavar="NAME",
                        help="two runs (as in --brief): did hydrogen demand move between regions, or did the "
                             "production mix change inside regions? (first --years value, default 2030)")
    parser.add_argument("--h2path", nargs=2, metavar="NAME",
                        help="two runs (as in --brief): world hydrogen and solar hydrogen year by year "
                             "(the --years given, default 2026-2030)")
    args = parser.parse_args()

    if args.h2path:
        runs = list_runs(Path(args.runs_dir))
        years = args.years if args.years != parser.get_default("years") else list(range(2026, 2031))
        h2_path(*(find_run(runs, f) for f in args.h2path), years)
        return 0

    if args.h2regions:
        runs = list_runs(Path(args.runs_dir))
        year = args.years[0] if args.years != parser.get_default("years") else 2030
        h2_regions(*(find_run(runs, f) for f in args.h2regions), year)
        return 0

    if args.brief:
        runs = list_runs(Path(args.runs_dir))
        topics = [t for t in args.topic if t in BRIEF]
        year = args.years[0] if args.years != parser.get_default("years") else None
        for fragment in args.brief:
            brief(find_run(runs, fragment), topics, year, args.region)
        return 0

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
