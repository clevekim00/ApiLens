# ApiLens · Hands-on feature guide

[한국어](ko.md) · [English](en.md) · [简体中文](zh.md)

Start with chapters 1 and 2 to send one request and find the matching entry in Dashboard.

The silent videos show the app with demo responses and history. Follow the captions and pointer. If GitHub cannot play a clip, choose **Download raw file** and open the MP4 locally.

## 1. Send an HTTP request and manage tabs

[▶ Send an HTTP request and manage tabs · 0:22 · MP4](videos/requests-en.mp4)

1. In **Requests → HTTP**, choose GET and enter `https://jsonplaceholder.typicode.com/todos/1`. Click **Send** with no authentication or body.
2. Check for `200`, the duration and `id` equal to `1` in the JSON. Click **Save**, choose a workgroup and name it `Todo 1`. The video uses `Session` from chapter 3 as a separate example.
3. Click **+**, send a second request ending in `/todos/2`, then switch back. The first tab retains its response. If a request edit or environment change marks the result as stale, send again.
4. Reopen a saved request from the explorer or search by name. Save tabs marked ● before quitting. **Save As** keeps the original intact.

**Environments** · Open the gear next to the environment selector. Create an environment, set `api` to `https://jsonplaceholder.typicode.com`, save and select it. Send `{{api}}/todos/1` to check the result. Use `{{env.api}}` in a workflow.

**Shortcuts** · Hold ⌘ on macOS or Ctrl on Windows and Linux. N opens a tab, W closes it, L focuses the URL and Enter sends. S saves, Shift+S saves a copy, K finds commands and saved requests, and F searches the response.

## 2. Read your HTTP history in Dashboard

[▶ Read your HTTP history in Dashboard · 0:23 · MP4](videos/dashboard-en.mp4)

1. Open **Dashboard**. The default **24h** view shows hourly counts. **1h** uses five-minute intervals and **7d** uses 24-hour intervals. Each window ends at the current time.
2. Compare the red segments with recent status codes. Success rate is the share of all records with 2xx responses. Errors include 4xx, 5xx and calls without an HTTP response. 1xx and 3xx contribute only to the total count. Average and P95 use calls with HTTP responses. P95 is the duration at rank `ceil(0.95 × count)` in ascending order.
3. Select one of the ten most recent rows to open an unsaved copy in a new tab. The list hides URL credentials, queries and fragments. The copy can include the original authentication and body. Review the environment and contents before sending. Restoring never sends automatically.

**Scope** · All locally recorded HTTP calls from Requests across workgroups count, including HTTP Protobuf. The sidebar search and 50-row limit do not apply. Canceled requests, workflow runs, WebSocket, GraphQL and Load Hub are excluded.

**Missing data** · Expand the period or refresh. If empty, use the button to go to Requests and send a call. The open dashboard updates on history changes and every minute. Deleting history removes those records from the metrics.

[![Read your HTTP history in Dashboard](images/dashboard-en.png)](videos/dashboard-en.mp4)

## 3. Pass a response token to the next request

[▶ Pass a response token to the next request · 0:24 · MP4](videos/workflow-en.mp4)

1. On your test server, save a login request returning a value such as `{"accessToken":"demo"}` as `Session`. Save the target request as `Orders`. The public API in chapter 1 has no token. To practice extraction alone, choose `userId` and leave the next request unset.
2. Send Session. In the response JSON tree, click the connector beside `accessToken`. Name the variable `accessToken`, choose `Orders` as the next request and add it to the workflow.
3. Check the Session → Orders connection, the `$.accessToken` path in **Variables** and the `Authorization: Bearer {{vars.accessToken}}` header on Orders. The video ends at this check.
4. Verify the path from Start through both nodes. Click **Run** and inspect each node’s status and output in the logs. Each run reads a fresh successful response. If the path is missing or points to an object or array, choose a scalar field such as a string or number.

You can also drag a saved request from the explorer to the canvas or use **⋯ → Add to workflow**. Nodes are independent copies. Requests with Basic auth or Protobuf conversion cannot be copied. Check headers and bodies for secrets before sharing.

## 4. Import OpenAPI operations and explore Load Hub

[▶ Import OpenAPI operations and explore Load Hub · 0:19 · MP4](videos/import-en.mp4)

1. Save [example.json](example.json) and open it with **Import → Choose Spec File**. You can also supply a spec URL or a JSON or YAML file.
2. In `QA Petstore`, find the `Users` tag and select only `GET /users`. **Select visible** selects every visible operation, so check the count before clicking **Import**. Open the imported request in the explorer and check the `page` parameter. Replace the example host with your test endpoint before sending.
3. In **Load Hub → Metrics**, inspect requests per second and P95. The initial view uses sample data. For a real load test, prepare agents and a workflow on an authorized system. Check agent connectivity in **Machines**, progress in **Runs** and results in **Reports**.

The video previews operation selection and sample metrics. It does not start a load test.

## 5. Use WebSocket, GraphQL and HTTP Protobuf

[▶ Use WebSocket, GraphQL and HTTP Protobuf · 0:32 · MP4](videos/protocols-en.mp4)

Use the **HTTP** menu at the top left of Requests to switch clients. The video locates each editor. To send data you need a compatible test server.

- **WebSocket** · Enter a `wss://` address and click **Connect**. On an echo server, send `{"type":"ping"}`, look for the same payload in the incoming log, then disconnect.
- **GraphQL** · Enter the endpoint, put `query { __typename }` in **Query** and `{}` in **Variables**. Click **Execute** and inspect `data.__typename` or `errors`. Use **Schema** to browse types if introspection is enabled.
- **HTTP Protobuf** · On desktop, install a JDK and the `mj_proto_assist` CLI distribution. Point **Settings → Protobuf Engine** at `cli/build/install/proto-assist/bin/proto-assist` and test the connection. Under **HTTP / REST → Protobuf**, open a FileDescriptorSet with imports included. Raw `.proto` files are unsupported. Choose POST, a PROTOBUF body and a message type. Enter ProtoJSON and check encoding. GET and HEAD cannot carry Protobuf bodies. For binary responses, enable Protobuf response decoding and select the success type before sending. Opening the editor leaves decoding unchanged.
