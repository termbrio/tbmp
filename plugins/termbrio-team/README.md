# Termbrio Team Plugin

This plugin adds three deliberately separate agent behaviors through the
following skills:

- `termbrio-cli`: general Termbrio operation and troubleshooting through the
  installed `tb` CLI;
- `termbrio-team-agent`: member-scoped TeamRelay messaging through the
  Server-hosted MCP endpoint;
- `termbrio-team-orchestrator`: explicitly assigned team-definition and
  lifecycle work through the installed `tb` CLI.

The plugin uses the stateless Streamable HTTP endpoint hosted by the installed `Termbrio.Server`:

~~~text
http://127.0.0.1:56789/mcp
~~~

There is no standalone MCP runtime, download cache, or stdio process.

The MCP surface is reserved for member-scoped TeamRelay messaging. Team definition and lifecycle management use the installed CLI over the Server's REST contracts; no second management secret or second MCP connection is introduced.

Plugin version 0.4.7 requires Termbrio 0.5.10 or newer. The published 0.4.6 plugin requires Termbrio 0.5.9 or newer for the sole schema-6 Team definition, named views, persistent linked agents, owner-controlled remote placement, one-hop linked discovery, and the current lifecycle/view contracts. Update the product before relying on a newer plugin's workflows after a plugin-only upgrade.

TeamRelay notifications remain reference-only by default; an operator may explicitly opt a global or team template into fixed-frame untrusted `{body}` presentation. Protected MCP tools also expose sender-authorized delivery status, ordered thread reads, exact-message reply acknowledgement, and policy-controlled on-demand `team_read_screen`. A committed MessageId means durable inbox acceptance, while `message_status` reports the separate terminal-notification state. Screen reads are same-host, bounded, untrusted, non-redacting observations and are never a readiness or monitoring loop.

## Codex Install

The marketplace repository is public, so GitHub authentication is not required.
Add the marketplace and plugin:

```powershell
codex plugin marketplace add termbrio/tbmp --ref main
codex plugin add termbrio-team@tbmp
```

For updates:

```powershell
codex plugin marketplace upgrade tbmp
codex plugin add termbrio-team@tbmp
```

## Claude Code Install

Claude Code uses the same skill and HTTP MCP configuration through the Claude marketplace catalog in this repository. GitHub authentication is not required for this public marketplace. For first-time setup:

```powershell
claude plugin marketplace add https://github.com/termbrio/tbmp.git#main --scope user
claude plugin install termbrio-team@tbmp --scope user
```

For updates:

```powershell
claude plugin marketplace update tbmp
claude plugin update termbrio-team@tbmp --scope user
```

Restart Claude Code or run `/reload-plugins` after installation or update.

## Experimental local Antigravity CLI plugin

AGY uses a generated projection of this same plugin source. It has no separate
Termbrio marketplace entry or independently maintained skill/MCP payload. With
Termbrio 0.5.10 or newer and `agy` installed, build and validate the projection
from a checked-out TBMP revision, then install it from the generated directory.
After plugin 0.4.7 is published, use its immutable source tag:

```powershell
git clone --depth 1 --branch v0.4.7 https://github.com/termbrio/tbmp.git
Set-Location tbmp
$projection = Join-Path $env:TEMP ("termbrio-team-agy-" + [guid]::NewGuid().ToString("N"))
powershell -NoProfile -File scripts/build-agy-plugin.ps1 -RepositoryRoot . -OutputDirectory $projection
agy plugin validate $projection
agy plugin install $projection
agy plugin list
```

The source tag fixes the shared skills, MCP endpoint, hooks, and builder
together. The local AGY path does not promise remote or unattended
TeamRelay delivery, or publication in the Antigravity marketplace.

## macOS and Linux

Install the Codex or Claude Code plugin with the matching POSIX shell bootstrap:

```sh
curl -fsSL https://termbrio.dev/apps/tb/install-plugin.sh | sh
curl -fsSL https://termbrio.dev/apps/tb/install-claude-plugin.sh | sh
```

Update later with:

```sh
curl -fsSL https://termbrio.dev/apps/tb/update-plugin.sh | sh
curl -fsSL https://termbrio.dev/apps/tb/update-claude-plugin.sh | sh
```

These commands manage only the plugin. A reachable `Termbrio.Server` is still required for the HTTP MCP endpoint.

## Activity Hooks

Codex and Claude use the shared `hooks/hooks.json` manifest. SessionStart and SessionEnd run synchronously with a two-second limit to establish and close the session. The remaining activity commands run in the background with a configured timeout of 15 seconds. These hooks only report activity. They never approve or block an action. Use a client with async command hook support (checked with Codex CLI 0.179.0) and review changed hooks in `/hooks`. Older clients may skip background hooks.

`tbhookemit` timestamps each invocation before reading input. The Server uses the runtime generation and event sequence to prevent late reports from reverting newer activity. Live reports expire 90 seconds after observation. The loopback request has a separate 750 ms budget. Termbrio retains bounded metadata and summaries and discards the raw hook input. A transport failure does not block the provider.

Every managed runtime receives `TB_SESSION_ID`, `TB_SESSION_REF`, `TB_WORKSPACE`, `TB_SERVER_URL`, `TB_RUNTIME_GENERATION`, `TB_HOOK_TOKEN`, and `TB_BOARD_URL`. An actual team-member runtime additionally receives `AGENT_TEAM`, `AGENT_NAME`, `AGENT_PIN`, and `AGENT_IDENTITY`, plus provider/member metadata when configured. `TB_HOOK_TOKEN` is a narrow write-only activity credential bound to that exact session and runtime generation; it is separate from TeamRelay messaging identity. Hooks read `TB_SERVER_URL`; the retired `TB_AGENT_URL` name has no fallback. Sessions without managed hook identity are ignored safely.

Use `tb team status TEAM --json` for the latest member state and `tb hook events --team TEAM --json` for the ordered observer stream. Treat hook state as provider evidence with an expiry, not as proof that the terminal process is alive.

Install or update Termbrio before installing this plugin so `tb` is available on `PATH`.

## Identity

Termbrio team-member sessions expose `AGENT_IDENTITY` in `agentName@team:pin` form. The six-hex `AGENT_PIN` is a local accidental-use guard derived from canonical `team/agentName`; pairing and the Server bearer remain remote authority. The shared MCP endpoint is stateless, so every protected tool call receives the known value as `agentIdentity`. An agent reads it from its own process environment once on first need and reuses it, rather than shell-reading before every call. Do not print it in user-facing output.

Registration uses the known identity or reads `AGENT_IDENTITY` once, adds optional metadata from the current terminal environment, and calls `register_agent` once. It does not inspect databases, team plans, config files, source code, or construct JSON.

Member identity values remain scoped to protected TeamRelay calls. Team Orchestrator operations use `tb team` commands and never place `AGENT_IDENTITY` or `AGENT_PIN` on the command line.
