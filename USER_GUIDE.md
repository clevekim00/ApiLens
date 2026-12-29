# ApiLens User Guide

## From a request to a workflow

ApiLens opens in **Requests**. **Dashboard** shows local HTTP history across workgroups for the last 24 hours by default. Switch to 1 hour or 7 days to compare. Load Hub opens with sample data.

**[Feature guide and five captioned videos](docs/tutorials/en.md)** · [Watch the dashboard walkthrough](docs/tutorials/videos/dashboard-en.mp4)

1. Enter a URL and send. Each HTTP tab keeps its own draft and response. Editing a sent request or switching environments marks the previous result as stale.
2. Save with a name and workgroup. **Save As** creates a separate request. A dot marks unsaved changes. Closing a modified tab asks for confirmation. Save before quitting.
3. Drag a saved request to the workflow canvas or choose **⋯ → Add to workflow**. Nodes are independent copies. Basic auth and Protobuf conversion are excluded.
4. Use the connector beside a scalar JSON field such as `accessToken`. Name the variable and choose a saved target to set `Authorization: Bearer {{vars.accessToken}}`. Each run reads a fresh value from the successful response. Missing fields, objects and arrays fail extraction.

Hold **⌘** on macOS or **Ctrl** on Windows and Linux.

| Key | Action |
| --- | --- |
| N / W | New HTTP tab / close tab |
| L / Enter | Focus URL / send |
| S / Shift+S | Save / save as |
| K / F | Find requests, workflows and commands / search the response body |

Drag the explorer and response dividers to resize. History opens a copy in a new tab. Opening Protobuf leaves decoding unchanged. Use `{{env.api}}` for the active environment and `{{node.<id>.response.body.users[0].id}}` for earlier output. Check copied headers and bodies for credentials before sharing.

## 1. Importing API Specifications
- **Swagger URL**: Paste a Swagger UI address, and ApiLens will auto-discover the specification.
- **Local Files**: Upload `JSON` or `YAML` OpenAPI files directly.
- **Filtering**: Use tag-based filtering to select only the endpoints you need.

## 2. Workflow Editor
- **Nodes**: Start, API Request, Condition, and End nodes.
- **Connections**: Drag lines between ports to define the execution flow.
- **Variables**: Use `{{node.<id>.response.body.path}}` to pass data between requests.

## 3. Load Hub
- **Distributed Performance Tests**: Split one Workflow across multiple remote agents.
- **Machine and Agent Management**: Monitor machine state, agent heartbeat, capacity, and versions.
- **Live Metrics**: Track shard status, RPS, error rate, and latency percentiles.
- **Agent Upgrades**: Follow drain, install, restart, health check, and rollback progress.
- **Exports**: Generate JSON, CSV, and Markdown reports for completed runs.

See [Load Hub Operations](docs/LOAD_HUB_OPERATIONS.ko.md) and [Remote Agent Setup](docs/REMOTE_AGENT_SETUP.ko.md) for details.

---
Other languages: [한국어](USER_GUIDE_KO.md) | [中文](USER_GUIDE_CN.md)
