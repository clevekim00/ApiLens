# ApiLens

<div align="center">
  <img src="assets/apilens_icon.svg" alt="ApiLens Icon" width="128" />
  <br/>
  <img src="docs/assets/intro.png" alt="ApiLens Intro" width="100%" />
</div>

<br/>

ApiLens is a desktop/web-based API tool that connects REST, WebSocket, and GraphQL into a single workflow.

## Feature guides

[한국어](docs/tutorials/ko.md) · [English](docs/tutorials/en.md) · [简体中文](docs/tutorials/zh.md)

## From a request to a workflow

ApiLens opens in **Requests**. **Dashboard** shows local HTTP history across workgroups for the last 24 hours by default. Switch to 1 hour or 7 days to compare. Load Hub opens with sample data.

**[Feature guide and five captioned videos](docs/tutorials/en.md)** · [Watch the dashboard walkthrough](docs/tutorials/videos/dashboard-en.mp4)

Keep separate responses in HTTP tabs, drag saved requests to the canvas and bind JSON fields to the next Bearer token. [Shortcuts and walkthrough](USER_GUIDE_EN.md)

## Key Features
- **Main Dashboard**: Track HTTP volume, 2xx rate, mean and P95 latency, errors and recent calls.
- **Multi-Client**: Support for REST / WebSocket / GraphQL Clients.
- **Workflow Editor**: Connect complex API scenarios with nodes and automate them.
- **Load Hub**: Run workflow-based performance tests across remote agents, monitor live metrics, and export reports.
- **Workgroup System**: Isolate and manage projects individually.
- **OpenAPI Import**: Filter by tags and selectively import endpoints.
- **Team Collaboration**: Share workgroups via Export/Import JSON.
- **Platform**: Supports Desktop (macOS, Windows, Linux), Mobile (Android, iOS/iPad), and Web.
- **Theme**: Premium Light / Dark themes.

## Quick Start
1. **Launch ApiLens**: Start in **Requests**.
2. **Create Workgroup**: Click the `+` button in the sidebar to create a new group.
3. **Import OpenAPI**: Right-click group -> `Import Swagger` to load specifications.
4. **Run Request**: Select a request from the list and click `Send`.
5. **Create Workflow**: Click `+ Workflow` to connect multiple requests.
6. **Open Load Hub**: Use the `Load Hub` tab to monitor remote machines, CPU, memory, disk I/O, network throughput, distributed runs, metrics, and agent upgrades.

## Load Hub Docs
- [Remote Load Runner Design](docs/REMOTE_LOAD_RUNNER_DESIGN.ko.md)
- [Load Hub Operations Guide](docs/LOAD_HUB_OPERATIONS.ko.md)
- [Remote Agent Setup Guide](docs/REMOTE_AGENT_SETUP.ko.md)
- [testainers Verification Guide](docs/LOAD_HUB_TESTCONTAINERS.ko.md)

---
Other languages: [한국어](README_KO.md) | [中文](README_CN.md)
