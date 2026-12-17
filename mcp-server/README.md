# OPEN-PROM MCP server

Lets an AI assistant (Microsoft Copilot, Claude, or any other MCP client) answer questions about finished OPEN-PROM
runs, such as *"Compare German CO2 emissions in 2050 between these two scenarios"*.

The server is read-only: it cannot start runs or change files. It does not need GAMS or R.

## Tools

| Tool | Purpose |
|---|---|
| `list_runs` | Find runs, with description and solve result |
| `get_run_info` | Scenario settings, code version, solver issues, regions and years |
| `search_variables` | Find exact variable names and units |
| `get_timeseries` | Values for variables, regions and years from one run |
| `compare_runs` | One variable across runs, with differences from the first run |

A run is any folder that contains `reporting.mif`. The solve result comes from `modelstat.txt` and follows the same rule
as `isRunSuccessful` in `start.R`. Runs that failed are still available, but are marked as failed.

## Install

Requires Python 3.10 or newer. From the repository root:

```bash
python -m venv .venv-mcp
.venv-mcp\Scripts\activate          # Linux/macOS: source .venv-mcp/bin/activate
pip install -r mcp-server/requirements.txt
```

## Use it on your own machine

MCP clients that run on your machine can start the server themselves. For Claude Code, with absolute paths:

```bash
claude mcp add open-prom -- C:\path\to\OPEN-PROM\.venv-mcp\Scripts\python.exe C:\path\to\OPEN-PROM\mcp-server\server.py
```

By default the server reads the repository's `runs/` folder. Use `--runs-dir` for another location. It accepts a folder
of runs or a single run folder, and can be repeated.

## Use it from Microsoft Copilot

Copilot runs in Microsoft's cloud, so it needs an HTTPS address that it can reach.

1. **Choose an API key** and start the server over HTTP on the machine that will host it (PowerShell):

   ```powershell
   $env:OPEN_PROM_MCP_API_KEY = "<a long random value>"
   python mcp-server/server.py --transport http --host 0.0.0.0 --port 8000 --runs-dir D:\prom\runs --allowed-host prom.example.org
   ```

   `--allowed-host` is the public host name that clients use. Other host names are rejected with status 421.

2. **Put HTTPS in front of it**, for example with a reverse proxy or your cloud provider's web hosting. The server
   itself only speaks plain HTTP. The MCP address is then `https://prom.example.org/mcp`.

3. **Add it in Copilot Studio.** Open the agent, go to **Tools > Add a tool > Model Context Protocol**, and enter the
   address. For authentication choose **API key**, type **Header**, name `X-API-Key`. Generative orchestration must be
   enabled for the agent. See
   [Microsoft's guide](https://learn.microsoft.com/microsoft-copilot-studio/mcp-add-existing-server-to-agent).

The model that Copilot uses (Claude, GPT or another) is chosen in Copilot Studio and needs no change here.

## Before sharing it

- Everyone with the API key can read every run in the folders you serve. Serve a folder that holds only the runs you
  intend to share.
- Query results, scenario names, descriptions and settings are sent to the assistant. Local paths and author names from
  `config.json` and `metadata.json` are not.
- There is one shared key and no per-user access control. If you need individual sign-in, put the server behind a
  gateway that handles it.

## Tests

```bash
pip install pytest
python -m pytest mcp-server/tests
```
