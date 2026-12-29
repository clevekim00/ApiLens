# ApiLens · 分功能实操指南

[한국어](ko.md) · [English](en.md) · [简体中文](zh.md)

建议先按第 1、2 章发送一个请求，然后在仪表板中找到对应记录。

各段演示使用示例数据并自动循环播放。如需暂停或回看某一步，请打开下方的 MP4。

## 1. 发送 HTTP 请求与管理标签页

![发送 HTTP 请求与管理标签页](previews/requests-zh.webp)

[打开 MP4 · 0:25](videos/requests-zh.mp4)

1. 在**请求 → HTTP** 中选择 GET，输入 `https://jsonplaceholder.typicode.com/todos/1`。无需认证和请求体，点击**发送**。
2. 查看状态码 `200`、响应耗时和 JSON 中的 `id` 值 `1`。点击**保存**，选择工作组并命名为 `Todo 1`。视频中的 `Session` 是第 3 章的另一组示例。
3. 点击 **+** 新建标签页，发送路径以 `/todos/2` 结尾的请求。切回第一个标签页，原响应仍然保留。修改请求或切换环境后，如果提示响应已过期，请重新发送。
4. 从资源管理器打开已保存的请求，或按名称搜索。退出前请保存标有 ● 的标签页。使用**另存为**可保留原请求。

**切换环境** · 点击环境选择器旁的齿轮，新建环境，将 `api` 设为 `https://jsonplaceholder.typicode.com`，保存并选中。发送 `{{api}}/todos/1`，检查结果是否一致。在工作流中使用 `{{env.api}}`。

**快捷键** · macOS 按住 ⌘，Windows 和 Linux 按住 Ctrl。N 新建标签页，W 关闭，L 定位到 URL，Enter 发送，S 保存，Shift+S 另存为，K 搜索命令和已保存的请求，F 搜索响应正文。

## 2. 在仪表板查看执行历史

![在仪表板查看执行历史](previews/dashboard-zh.webp)

[打开 MP4 · 0:27](videos/dashboard-zh.mp4)

1. 打开**仪表板**。默认显示最近 **24 小时**，每小时一组。**1 小时**按 5 分钟分组，**7 天**按 24 小时分组。所有时间范围都以当前时刻为终点。
2. 对比图中红色部分和最近记录的状态码。成功率为 2xx 响应占全部记录的比例。4xx、5xx 和未收到 HTTP 响应的请求计为错误。1xx、3xx 仅计入总数。平均耗时和 P95 仅统计收到 HTTP 响应的请求。按耗时升序排列后，取第 `ceil(0.95 × 样本数)` 个值作为 P95。
3. 点击最近 10 条记录中的一行，在新标签页打开未保存的副本。列表会隐藏 URL 中的用户信息、查询参数和片段。副本可能包含原来的认证设置和请求体，请检查环境和内容后再发送。恢复不会自动发送。

**统计范围** · 包括本机所有工作组在请求页记录的 HTTP 调用，也包括 HTTP Protobuf。侧栏搜索条件和 50 条显示上限不会影响统计。已取消的请求、工作流执行、WebSocket、GraphQL 和 Load Hub 不计入。

**找不到记录时** · 扩大时间范围或刷新。如果没有数据，点击按钮前往请求页发送一次。仪表板打开时会在历史变化时及每分钟刷新。删除历史记录后，对应数据也会从统计中移除。

## 3. 提取响应令牌并传给下一个请求

![提取响应令牌并传给下一个请求](previews/workflow-zh.webp)

[打开 MP4 · 0:27](videos/workflow-zh.mp4)

1. 在测试服务器上，将返回 `{"accessToken":"demo"}` 等数据的登录请求保存为 `Session`，将接收令牌的请求保存为 `Orders`。第 1 章的公共 API 不返回令牌。如果只练习提取，可选择 `userId`，不指定下一个请求。
2. 发送 Session，在响应 JSON 树中点击 `accessToken` 旁的连接图标。将变量命名为 `accessToken`，选择 `Orders` 作为下一个请求并添加到工作流。
3. 检查 Session → Orders 的连线、**Variables** 中的 `$.accessToken` 路径及 Orders 的 `Authorization: Bearer {{vars.accessToken}}` 请求头。视频演示到此步骤。
4. 检查从 Start 到两个节点的路径。点击**运行**，在日志中查看各节点的状态和输出。每次运行都会从新的成功响应中提取值。路径不存在或指向对象、数组时，请选择字符串或数字等标量字段。

也可以将已保存的请求从资源管理器拖到画布，或使用 **⋯ → 添加到工作流**。节点是独立副本。暂不支持复制使用 Basic 认证或 Protobuf 转换的请求。分享前请检查请求头和正文中的敏感信息。

## 4. 导入 OpenAPI 操作与查看 Load Hub 指标

![导入 OpenAPI 操作与查看 Load Hub 指标](previews/import-zh.webp)

[打开 MP4 · 0:21](videos/import-zh.mp4)

1. 保存 [example.json](example.json)，在**导入 → Choose Spec File** 中打开。也可以输入规范 URL 或选择自己的 JSON、YAML 文件。
2. 在 `QA Petstore` 中找到 `Users` 标签，只选择 `GET /users`。**Select visible** 会选中所有可见操作，点击 **Import** 前请核对数量。导入后从资源管理器打开请求，检查 `page` 参数。示例主机仅用于演示，发送前请换成测试服务地址。
3. 在 **Load Hub → Metrics** 查看每秒请求数和 P95。初始界面使用示例数据。实际压测前请在获准的环境中准备代理和工作流。在 **Machines** 检查连接，在 **Runs** 查看进度，在 **Reports** 查看结果。

视频展示导入前的操作选择和示例指标，不会启动远程压测。

## 5. 使用 WebSocket、GraphQL 和 HTTP Protobuf

![使用 WebSocket、GraphQL 和 HTTP Protobuf](previews/protocols-zh.webp)

[打开 MP4 · 0:36](videos/protocols-zh.mp4)

在请求页左上角的 **HTTP** 菜单切换客户端。视频演示各编辑器的位置。实际发送需要支持对应协议的测试服务器。

- **WebSocket** · 输入 `wss://` 地址并点击 **Connect**。如果使用回显服务器，发送 `{"type":"ping"}`，在接收日志中确认收到相同内容，然后断开连接。
- **GraphQL** · 填写端点，在 **Query** 输入 `query { __typename }`，在 **Variables** 输入 `{}`。点击 **Execute**，查看 `data.__typename` 或 `errors`。如果服务器允许内省，可以在 **Schema** 浏览类型。
- **HTTP Protobuf** · 在桌面端准备 JDK 和 `mj_proto_assist` 的 CLI 发行包。在 **Settings → Protobuf Engine** 指定 `cli/build/install/proto-assist/bin/proto-assist` 并测试连接。在 **HTTP / REST → Protobuf** 打开包含依赖的 FileDescriptorSet。不能直接加载原始 `.proto` 文件。选择 POST、PROTOBUF 请求体和消息类型，输入 ProtoJSON 并检查编码。GET 和 HEAD 不支持 Protobuf 请求体。接收二进制响应时，请开启 Protobuf 响应解码并选择成功响应类型后再发送。打开编辑器不会自动开启解码。
