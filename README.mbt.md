# wuyh266/mcp_server_by_moonbit

用 MoonBit 实现的本地记账 MCP 服务，通过标准输入输出交换 JSON-RPC 消息。

| 工具 | 参数 | 功能 |
| --- | --- | --- |
| `add_expense` | `amount`、`category`、可选 `note` | 添加一笔支出 |
| `list_expenses` | 可选 `category` | 列出支出，可按分类筛选 |
| `stats` | 无 | 统计总支出和各分类小计 |

分类为 `food`、`transport`、`shopping`、`entertainment`、`other`。记录保存在服务进程的内存中，重启会清空。

## Windows PowerShell

```powershell
moon test --target native
moon build --target native --release
'{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | & '.\_build\native\release\build\cmd\main\main.exe'
```

## Claude Desktop

把 [配置示例](claude_desktop_config.example.json) 中的 `expense-tracker` 条目合并到 `%APPDATA%\Claude\claude_desktop_config.json` 的 `mcpServers` 对象，然后重启 Claude Desktop。如果移动了项目目录，同步更新示例中的 `command` 路径。[MCP 本地服务配置指南](https://github.com/modelcontextprotocol/modelcontextprotocol/blob/main/docs/docs/2026-07-28/develop/connect-local-servers.mdx)

项目依据 [软件工艺师的 MoonBit 记账 MCP 视频](https://www.bilibili.com/video/BV1AR856oECb) 实现。
