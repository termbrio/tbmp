# Termbrio Automation for Codex

The skills-only plugin `tba@tbmp` 0.1.0 requires Termbrio Automation 0.1.0-pilot.8 or later on Windows. Desktop 3.2.9 includes it on first install and on upgrade from Desktop 3.2.8. Keep the installer-managed local marketplace registered.

If you already use this public Codex marketplace and have the required Automation runtime, install with `codex plugin add tba@tbmp`. Restart Codex and ask in a new chat, for example

> Use tba-automation to check which GitHub account and repository I can monitor. Show me the plan before activating it.

> Use tba-automation to check my Work group permissions and explain why the last reminder was delayed.

This plugin installs no runtime, server, hook or MCP endpoint. Agent operations require a compatible Relay or Termbrio Team plugin and the corresponding grants. Installing the skill does not grant access or enable polling.
