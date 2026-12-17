"""Read-only MCP server for OPEN-PROM results. See README.md for setup."""

from __future__ import annotations

import argparse
import functools
import hmac
import logging
import os
import sys
from pathlib import Path
from typing import Annotated, Any

from mcp.server import MCPServer
from mcp.server.mcpserver.exceptions import ToolError
from mcp.server.transport_security import TransportSecuritySettings
from mcp.types import ToolAnnotations
from pydantic import Field

from run_store import RunStore, RunStoreError

API_KEY_VARIABLE = "OPEN_PROM_MCP_API_KEY"
LOOPBACK_HOSTS = {"127.0.0.1", "localhost", "::1"}

# Keeps one answer small enough for a chat model to read.
MAX_VALUES = 2000
DEFAULT_YEAR_STEP = 5

REGION_NOTES = {
    "CAZ": "Canada, Australia, New Zealand",
    "CHA": "China, including Hong Kong, Macao and Taiwan",
    "LAM": "Latin America and the Caribbean",
    "MEA": "Middle East and North Africa",
    "NEU": "Non-EU Europe, including Norway, Switzerland and Turkey; the UK is separate (GBR)",
    "OAS": "Other Asia and Pacific, including Korea and Indonesia; India and Japan are separate",
    "REF": "Reforming economies of the former Soviet Union",
    "SSA": "Sub-Saharan Africa",
    "EU": "EU27 aggregate, without the UK",
    "World": "Global aggregate",
}

INSTRUCTIONS = """\
Results of OPEN-PROM, a global energy-system and integrated assessment model with annual steps to 2100.
Workflow: list_runs, then search_variables to find exact variable names, then get_timeseries or compare_runs.
- Variable names are hierarchical, with '|' between levels, e.g. 'Secondary Energy|Electricity|Coal'.
- Regions are three-letter codes (DEU, FRA, USA), multi-country groups (get_run_info explains them) and World.
- Values before 2024 are the historical calibration period; later values are scenario projections, not forecasts.
- Always state the run, region, year and unit with any number. Never estimate a value that a tool did not return.
- If a run's solve status is not 'successful', tell the user, because its results may be unreliable.
"""

# Parameters below use plain types with empty defaults instead of Optional: Copilot Studio
# does not reliably handle tool schemas that contain anyOf or $ref.
RunId = Annotated[str, Field(description="Run id from list_runs. A scenario name also works if it is unique.")]
Regions = Annotated[list[str], Field(description="Region codes, e.g. ['DEU', 'World'].")]
Years = Annotated[list[int], Field(description="Years to return. Leave empty for every fifth year.")]


def _check_size(count: int) -> None:
    if count > MAX_VALUES:
        raise RunStoreError(
            f"This request would return {count} values; the limit is {MAX_VALUES}. Ask for fewer variables, regions or years."
        )


def _pick_years(mif, years: list[int]) -> list[int]:
    return mif.resolve_years(years) if years else [y for y in mif.years if y % DEFAULT_YEAR_STEP == 0]


def _unique(names: list[str]) -> list[str]:
    return list(dict.fromkeys(names))


def build_server(store: RunStore) -> MCPServer:
    server = MCPServer("open-prom", title="OPEN-PROM results", instructions=INSTRUCTIONS)

    def tool(function):
        """Register a read-only tool whose RunStoreError messages are shown to the model."""

        @functools.wraps(function)
        def wrapper(*args, **kwargs):
            try:
                return function(*args, **kwargs)
            except RunStoreError as error:
                raise ToolError(str(error)) from error

        annotations = ToolAnnotations(read_only_hint=True, open_world_hint=False)
        return server.tool(annotations=annotations)(wrapper)

    @tool
    def list_runs(
        query: Annotated[str, Field(description="Optional text to look for in run ids and descriptions.")] = "",
        limit: Annotated[int, Field(description="Maximum number of runs to return.", ge=1, le=100)] = 25,
    ) -> dict[str, Any]:
        """List the available OPEN-PROM scenario runs, newest first, with description and solve status."""
        matches = []
        for run in store.runs():
            scenario = run.scenario
            text = f"{run.run_id} {scenario.get('scenario_name', '')} {scenario.get('description', '')}".lower()
            if all(word in text for word in query.lower().split()):
                matches.append((run, scenario))
        return {
            "total_matches": len(matches),
            "runs": [
                {
                    "run_id": run.run_id,
                    "scenario_name": scenario.get("scenario_name", ""),
                    "description": scenario.get("description", ""),
                    "reported": run.finished,
                    "solve_result": run.solve_status()["result"],
                }
                for run, scenario in matches[:limit]
            ],
        }

    @tool
    def get_run_info(run: RunId) -> dict[str, Any]:
        """Describe one run: scenario settings, code version, solver status, regions and years covered."""
        found = store.get(run)
        mif = store.mif(found)
        return {
            "run_id": found.run_id,
            "scenario_settings": found.scenario,
            "code_version": found.git,
            "solve_status": found.solve_status(),
            "years": {"first": mif.years[0], "last": mif.years[-1]},
            "variable_count": len(mif.units),
            "regions": mif.regions,
            "region_notes": {code: note for code, note in REGION_NOTES.items() if code in mif.regions},
        }

    @tool
    def search_variables(
        run: RunId,
        query: Annotated[str, Field(description="Words in the variable name, e.g. 'electricity coal ccs'.")],
        limit: Annotated[int, Field(description="Maximum number of variables to return.", ge=1, le=200)] = 40,
    ) -> dict[str, Any]:
        """Find exact variable names and units. Broader variables come first."""
        mif = store.mif(store.get(run))
        matches = mif.search(query)
        return {
            "total_matches": len(matches),
            "variables": [{"variable": name, "unit": mif.units[name]} for name in matches[:limit]],
        }

    @tool
    def get_timeseries(
        run: RunId,
        variables: Annotated[list[str], Field(description="Exact variable names from search_variables.")],
        regions: Regions,
        years: Years = [],
    ) -> dict[str, Any]:
        """Get values over time for one or more variables and regions from one run."""
        found = store.get(run)
        mif = store.mif(found)
        names = _unique([mif.resolve_variable(name) for name in variables])
        codes = _unique([mif.resolve_region(name) for name in regions])
        chosen = _pick_years(mif, years)
        _check_size(len(names) * len(codes) * len(chosen))

        series, not_reported = [], []
        for name in names:
            for code in codes:
                values = mif.values(name, code, chosen)
                if values is None:
                    not_reported.append({"variable": name, "region": code})
                else:
                    series.append({"variable": name, "region": code, "unit": mif.units[name], "values": values})
        return {
            "run_id": found.run_id,
            "solve_result": found.solve_status()["result"],
            "series": series,
            "not_reported": not_reported,
        }

    @tool
    def compare_runs(
        runs: Annotated[list[str], Field(description="Two or more run ids. The first is the reference.")],
        variable: Annotated[str, Field(description="Exact variable name from search_variables.")],
        regions: Regions,
        years: Years = [],
    ) -> dict[str, Any]:
        """Compare one variable across runs, with differences from the first run."""
        found = list({run.run_id: run for run in map(store.get, runs)}.values())
        if len(found) < 2:
            raise RunStoreError("Give at least two different runs to compare.")
        mifs = [store.mif(run) for run in found]
        names = [mif.resolve_variable(variable) for mif in mifs]
        units = {mif.units[name] for mif, name in zip(mifs, names)}
        if len(units) > 1:
            raise RunStoreError(f"The runs report '{variable}' in different units: {', '.join(sorted(units))}.")
        codes = _unique([mifs[0].resolve_region(name) for name in regions])
        chosen = _pick_years(mifs[0], years)
        _check_size(len(found) * len(codes) * len(chosen) * 3)

        rows = []
        for code in codes:
            reference = None
            for index, (run, mif, name) in enumerate(zip(found, mifs, names)):
                values = mif.values(name, mif.resolve_region(code), mif.resolve_years(chosen))
                row: dict[str, Any] = {"region": code, "run_id": run.run_id, "values": values}
                if values is None:
                    row["note"] = "Not reported for this region."
                elif index == 0:
                    reference = values
                elif reference is not None:
                    row["difference"] = {y: _difference(values[y], reference[y]) for y in chosen}
                    row["percent_difference"] = {y: _percent(values[y], reference[y]) for y in chosen}
                rows.append(row)
        return {
            "variable": names[0],
            "unit": units.pop(),
            "reference_run": found[0].run_id,
            "solve_results": {run.run_id: run.solve_status()["result"] for run in found},
            "results": rows,
        }

    return server


def _difference(value: float | None, reference: float | None) -> float | None:
    return None if value is None or reference is None else round(value - reference, 6)


def _percent(value: float | None, reference: float | None) -> float | None:
    if value is None or not reference:
        return None
    # abs() keeps the sign meaningful for negative references such as net-negative emissions.
    return round(100 * (value - reference) / abs(reference), 2)


class ApiKeyMiddleware:
    """Reject HTTP requests without the key in 'X-API-Key' or 'Authorization: Bearer'."""

    def __init__(self, app, api_key: str):
        self.app = app
        self.api_key = api_key.encode()

    async def __call__(self, scope, receive, send):
        if scope["type"] == "http" and not self._authorized(dict(scope["headers"])):
            headers = [(b"content-type", b"application/json"), (b"www-authenticate", b"Bearer")]
            await send({"type": "http.response.start", "status": 401, "headers": headers})
            await send({"type": "http.response.body", "body": b'{"error": "Missing or invalid API key"}'})
            return
        await self.app(scope, receive, send)

    def _authorized(self, headers: dict[bytes, bytes]) -> bool:
        scheme, _, token = headers.get(b"authorization", b"").partition(b" ")
        candidates = [headers.get(b"x-api-key", b""), token.strip() if scheme.lower() == b"bearer" else b""]
        return any([hmac.compare_digest(candidate, self.api_key) for candidate in candidates])


def build_http_app(server: MCPServer, api_key: str, allowed_hosts: list[str]):
    hosts = [*allowed_hosts, "127.0.0.1:*", "localhost:*", "[::1]:*"]
    app = server.streamable_http_app(
        stateless_http=True,
        json_response=True,
        transport_security=TransportSecuritySettings(
            allowed_hosts=hosts,
            allowed_origins=[f"https://{host}" for host in allowed_hosts]
            + ["http://127.0.0.1:*", "http://localhost:*", "http://[::1]:*"],
        ),
    )
    return ApiKeyMiddleware(app, api_key) if api_key else app


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--runs-dir",
        action="append",
        type=Path,
        help="folder with run folders, or one run folder; repeatable (default: the repository's runs folder)",
    )
    parser.add_argument("--transport", choices=["stdio", "http"], default="stdio")
    parser.add_argument("--host", default="127.0.0.1", help="address to listen on (http only)")
    parser.add_argument("--port", type=int, default=8000, help="port to listen on (http only)")
    parser.add_argument(
        "--allowed-host",
        action="append",
        default=[],
        help="public host name that clients use, e.g. prom.example.org; repeatable (http only)",
    )
    args = parser.parse_args(argv)
    args.runs_dir = args.runs_dir or [Path(__file__).resolve().parents[1] / "runs"]
    args.api_key = os.environ.get(API_KEY_VARIABLE, "").strip()
    exposed = args.host not in LOOPBACK_HOSTS or args.allowed_host
    if args.transport == "http" and exposed and not args.api_key:
        parser.error(f"set the {API_KEY_VARIABLE} environment variable before exposing the server to other machines")
    return args


def main() -> None:
    args = parse_args()
    # stdout carries the protocol in stdio mode, so log to stderr.
    logging.basicConfig(level=logging.INFO, stream=sys.stderr)
    store = RunStore(args.runs_dir)
    logging.getLogger("open-prom-mcp").info("Serving %d run(s)", len(store.runs()))
    server = build_server(store)
    if args.transport == "stdio":
        server.run()
    else:
        import uvicorn

        uvicorn.run(build_http_app(server, args.api_key, args.allowed_host), host=args.host, port=args.port)


if __name__ == "__main__":
    main()
