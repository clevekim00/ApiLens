# ApiLens 用户指南

## 从请求到工作流

启动后默认显示**请求**页面。**仪表板**汇总本机所有工作组的 HTTP 执行历史，默认显示最近 24 小时，也可以切换为 1 小时或 7 天。Load Hub 初始页面使用示例数据。

**[分功能指南与五段字幕视频](docs/tutorials/zh.md)** · [观看仪表板演示](docs/tutorials/videos/dashboard-zh.mp4)

1. 输入 URL 并发送。每个 HTTP 标签页分别保留草稿和响应。修改请求或切换环境后，原响应会标记为旧版本。
2. 保存时填写名称并选择工作组。**另存为**会新建副本。圆点表示有未保存的修改，关闭时需要确认。退出前请保存。
3. 将已保存的请求拖到工作流画布，或通过请求的 **⋯** 菜单添加。节点独立于原请求。暂不支持复制 Basic 认证及使用 Protobuf 转换的请求。
4. 点击 JSON 标量字段旁的连接图标，命名为 `accessToken` 并选择下一个请求，即可设置 `Authorization: Bearer {{vars.accessToken}}`。每次运行都会重新提取。字段缺失或值为对象、数组时，提取失败。

macOS 使用 **⌘**，Windows 和 Linux 使用 **Ctrl**。

| 按键 | 操作 |
| --- | --- |
| N / W | 新建 HTTP 标签页 / 关闭标签页 |
| L / Enter | 定位到 URL / 发送 |
| S / Shift+S | 保存 / 另存为 |
| K / F | 搜索请求、工作流和命令 / 搜索响应正文 |

拖动分隔线可调整面板大小。从历史记录恢复时会打开新标签页。打开 Protobuf 编辑器不会自动启用解码。用 `{{env.api}}` 引用当前环境变量，用 `{{node.<id>.response.body.users[0].id}}` 引用前序响应。分享前请检查请求头和正文中的凭据。

## 1. 导入 API 规范
- **Swagger URL**: 粘贴 Swagger UI 地址，ApiLens 将自动发现规范。
- **本地文件**: 直接上传 `JSON` 或 `YAML` 格式的 OpenAPI 文件。
- **过滤**: 使用基于标签的过滤，仅选择所需的端点。

## 2. 工作流编辑器
- **节点**: 开始、API 请求、条件和结束节点。
- **连接**: 在端口之间拖动线条以定义执行流。
- **变量**: 使用 `{{node.<id>.response.body.path}}` 在请求之间传递数据。

## 3. Load Hub
- **分布式性能测试**: 将一个 Workflow 分配给多个远程代理执行。
- **机器和代理管理**: 监控机器状态、代理 heartbeat、容量和版本。
- **实时指标**: 查看 shard 状态、RPS、错误率和延迟百分位。
- **代理升级**: 跟踪 drain、install、restart、health check 和 rollback 进度。
- **导出**: 为已完成的 run 生成 JSON、CSV 和 Markdown 报告。

详情请参考 [Load Hub 运维指南](docs/LOAD_HUB_OPERATIONS.ko.md) 和 [远程代理设置](docs/REMOTE_AGENT_SETUP.ko.md)。

---
其他语言: [English](USER_GUIDE.md) | [한국어](USER_GUIDE_KO.md)
