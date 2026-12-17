import asyncio
import json
import os
import sys
from pathlib import Path

import pytest
from mcp import Client
from starlette.testclient import TestClient

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import server as server_module  # noqa: E402
from run_store import RunStore  # noqa: E402

HEADER = "Model;Scenario;Region;Variable;Unit;2010;2020;2024;2025;2030;"
COAL = "Secondary Energy|Electricity|Coal"


def write_run(root: Path, name: str, scenario: str, rows: list[str], status: str, mtime: int) -> None:
    folder = root / name
    folder.mkdir(parents=True)
    body = [HEADER] + [f"OPEN-PROM 2.2;{name};{row}" for row in rows]
    (folder / "reporting.mif").write_bytes(("\r\n".join(body) + "\r\n").encode())
    os.utime(folder / "reporting.mif", (mtime, mtime))
    config = {
        "paths": {"gams_path": "C:\\secret\\"},
        "scenario": {"scenario_name": scenario, "description": f"{scenario} test"},
    }
    (folder / "config.json").write_text(json.dumps(config))
    metadata = {"Git Information": {"Author": ["someone"], "Commit Hash": ["abc"], "Branch Name": ["main"]}}
    (folder / "metadata.json").write_text(json.dumps(metadata))
    (folder / "modelstat.txt").write_text(status)


@pytest.fixture
def store(tmp_path):
    write_run(
        tmp_path / "runs",
        "REF_1",
        "REF",
        [
            f"DEU;{COAL};TWh;10;8;6;5;4;",
            f"World;{COAL};TWh;100;80;60;50;40;",
            "DEU;Secondary Energy|Electricity;TWh;20;21;22;23;24;",
            "DEU;Emissions|CO2;Mt CO2/yr;5;4;3;;-2;",
        ],
        "Country:DEU          Model Status:2.00 Year:2024\nCountry:DEU          Model Status:5.00 Year:2030\n",
        1_000,
    )
    write_run(
        tmp_path / "runs",
        "POL_1",
        "POL",
        [
            f"DEU;{COAL};TWh;10;8;6;4;1;",
            "DEU;Secondary Energy|Electricity;GWh;20;21;22;23;24;",
            "DEU;Emissions|CO2;Mt CO2/yr;5;4;3;2;-4;",
        ],
        "Country:DEU          Model Status:4.00 Year:2024\n",
        2_000,
    )
    (tmp_path / "runs" / "unfinished").mkdir()
    (tmp_path / "private").mkdir()
    (tmp_path / "private" / "reporting.mif").write_text(HEADER + "\n")
    return RunStore([tmp_path / "runs"])


def call(store, name, **arguments):
    async def run():
        async with Client(server_module.build_server(store)) as client:
            return await client.call_tool(name, arguments)

    result = asyncio.run(run())
    text = result.content[0].text
    return text if result.is_error else json.loads(text)


def test_list_runs_is_newest_first_and_shows_status(store):
    runs = call(store, "list_runs")["runs"]
    assert [(r["run_id"], r["solve_result"]) for r in runs] == [("POL_1", "failed"), ("REF_1", "successful")]
    assert call(store, "list_runs", query="ref")["total_matches"] == 1


def test_run_folder_can_be_given_directly(store):
    direct = RunStore([store.folders[0] / "REF_1"])
    assert [run.run_id for run in direct.runs()] == ["REF_1"]


def test_run_info_reports_issues_without_private_details(store):
    info = call(store, "get_run_info", run="ref")
    assert info["run_id"] == "REF_1"
    assert info["solve_status"]["solves_not_optimal"] == {"locally infeasible": 1}
    assert info["code_version"] == {"branch": "main", "commit": "abc"}
    assert "secret" not in json.dumps(info) and "someone" not in json.dumps(info)


def test_search_puts_broad_variables_first(store):
    found = call(store, "search_variables", run="REF_1", query="electricity")["variables"]
    assert [v["variable"] for v in found] == ["Secondary Energy|Electricity", COAL]
    partial = call(store, "search_variables", run="REF_1", query="coal unicorn")
    assert partial["variables"] == [{"variable": COAL, "unit": "TWh"}]


def test_timeseries(store):
    result = call(store, "get_timeseries", run="REF_1", variables=[COAL.lower()], regions=["deu", "World"])
    assert [s["values"] for s in result["series"]] == [
        {"2010": 10, "2020": 8, "2025": 5, "2030": 4},
        {"2010": 100, "2020": 80, "2025": 50, "2030": 40},
    ]
    gaps = call(store, "get_timeseries", run="REF_1", variables=["Emissions|CO2"], regions=["DEU", "World"], years=[2025])
    assert gaps["series"][0]["values"] == {"2025": None}
    assert gaps["not_reported"] == [{"variable": "Emissions|CO2", "region": "World"}]


def test_compare_runs(store):
    result = call(store, "compare_runs", runs=["REF", "POL"], variable="Emissions|CO2", regions=["DEU"], years=[2025, 2030])
    policy = result["results"][1]
    assert policy["difference"] == {"2025": None, "2030": -2}
    assert policy["percent_difference"] == {"2025": None, "2030": -100}
    assert result["solve_results"]["POL_1"] == "failed"


@pytest.mark.parametrize(
    "name, arguments, message",
    [
        ("get_run_info", {"run": "../private"}, "Unknown run"),
        ("get_timeseries", {"run": "REF_1", "variables": ["Secondary Energy|Electricity|Col"], "regions": ["DEU"]}, COAL),
        ("get_timeseries", {"run": "REF_1", "variables": [COAL], "regions": ["XXX"]}, "Available regions: DEU, World"),
        ("get_timeseries", {"run": "REF_1", "variables": [COAL], "regions": ["DEU"], "years": [2200]}, "2200"),
        ("compare_runs", {"runs": ["REF", "REF_1"], "variable": COAL, "regions": ["DEU"]}, "two different runs"),
        (
            "compare_runs",
            {"runs": ["REF", "POL"], "variable": "Secondary Energy|Electricity", "regions": ["DEU"]},
            "different units",
        ),
    ],
)
def test_errors_tell_the_model_what_to_fix(store, name, arguments, message):
    assert message in call(store, name, **arguments)


def test_large_requests_are_refused(store, monkeypatch):
    monkeypatch.setattr(server_module, "MAX_VALUES", 3)
    assert "the limit is 3" in call(store, "get_timeseries", run="REF_1", variables=[COAL], regions=["DEU"])


def test_input_schemas_avoid_what_copilot_studio_cannot_read(store):
    async def run():
        async with Client(server_module.build_server(store)) as client:
            return (await client.list_tools()).tools

    tools = asyncio.run(run())
    assert len(tools) == 5
    for tool in tools:
        schema = json.dumps(tool.input_schema)
        assert "$ref" not in schema and "anyOf" not in schema
        assert tool.annotations.read_only_hint


def test_http_needs_the_key_and_a_known_host(store):
    app = server_module.build_http_app(server_module.build_server(store), "s3cret", ["prom.example.org"])
    request = {
        "jsonrpc": "2.0",
        "id": 1,
        "method": "initialize",
        "params": {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "t", "version": "1"}},
    }
    accept = {"Accept": "application/json, text/event-stream"}
    with TestClient(app.app) as _:  # runs the app's startup

        def post(host="prom.example.org", **headers):
            client = TestClient(app, base_url=f"https://{host}")
            return client.post("/mcp", json=request, headers={**accept, **headers}).status_code

        assert post() == 401
        assert post(**{"X-API-Key": "wrong"}) == 401
        assert post(**{"X-API-Key": "s3cret"}) == 200
        assert post(Authorization="Bearer s3cret") == 200
        assert post(host="evil.example.org", **{"X-API-Key": "s3cret"}) == 421


def test_exposed_server_requires_a_key(monkeypatch):
    monkeypatch.delenv(server_module.API_KEY_VARIABLE, raising=False)
    for extra in (["--host", "0.0.0.0"], ["--allowed-host", "prom.example.org"]):
        with pytest.raises(SystemExit):
            server_module.parse_args(["--transport", "http", *extra])
    assert server_module.parse_args(["--transport", "http"]).api_key == ""
