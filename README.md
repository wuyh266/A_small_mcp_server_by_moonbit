# mcp_server_by_moonbit

这是我跟着教程用 MoonBit 写的本地记账服务，目前是初版（`0.1.0`）。我用这个项目练习如何通过模型上下文协议（Model Context Protocol，MCP）向 Claude Desktop 等客户端提供工具。服务使用 MoonBit 标准库处理 JSON-RPC 消息，通过标准输入输出（stdio）与客户端通信。

## 已实现的功能

| MCP 工具 | 参数 | 功能 |
| --- | --- | --- |
| `add_expense` | `amount`（正数）、`category`、可选 `note` | 记录一笔支出 |
| `list_expenses` | 可选 `category` | 查看全部支出，也可以按分类筛选 |
| `stats` | 无 | 查看支出总额和各分类的支出小计 |

支持的分类包括 `food`（餐饮）、`transport`（交通）、`shopping`（购物）、`entertainment`（娱乐）和 `other`（其他）。

**支出记录保存在服务进程的内存中，重启服务后会清空。**

## 在 Windows 上运行

安装 MoonBit 工具链。`native` 构建还需要兼容 MSVC 的编译工具链和 Windows SDK。参见 [MoonBit 原生编译说明](https://docs.moonbitlang.com/en/latest/toolchain/moon/package.html#c-compiler)。

在项目根目录打开 PowerShell，运行测试并构建可执行文件。

```powershell
moon test --target native
moon build --target native --release
```

构建完成后，可以直接发送 `tools/list` 请求，确认服务能返回三个记账工具。

```powershell
'{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | & '.\_build\native\release\build\cmd\main\main.exe'
```

如果 MCP 客户端正在运行 `main.exe`，可以退出客户端后重新构建，或者用 `--target-dir` 指定另一个构建目录。指定新目录后，以构建输出中列出的可执行文件路径为准。

## 接入 Claude Desktop

1. 在 Claude Desktop 的 **设置 → 开发者 → 编辑配置** 中打开配置文件。Windows 上的路径为 `%APPDATA%\Claude\claude_desktop_config.json`。参见 [MCP 本地服务配置指南](https://github.com/modelcontextprotocol/modelcontextprotocol/blob/main/docs/docs/2026-07-28/develop/connect-local-servers.mdx)。
2. 将 `expense-tracker` 条目合并到配置文件的 `mcpServers` 对象中，把 `command` 改为本机上构建生成的 `main.exe` 的绝对路径。参见 [Claude Desktop 配置示例](claude_desktop_config.example.json)。
3. 完全退出并重新打开 Claude Desktop。工具加载后，可以试着说「帮我记一笔 25 元的午餐支出」。

## 项目结构

| 文件或目录 | 内容 |
| --- | --- |
| [`expense.mbt`](expense.mbt) | 支出数据结构、分类、金额校验、内存存储和汇总逻辑 |
| [`cmd/main/`](cmd/main/) | 服务入口、JSON-RPC 请求处理和工具调用 |
| [`mcp_server_by_moonbit_test.mbt`](mcp_server_by_moonbit_test.mbt)、[`mcp_server_by_moonbit_wbtest.mbt`](mcp_server_by_moonbit_wbtest.mbt) | 记账逻辑的黑盒和白盒测试 |
| [`video_tutorial/`](video_tutorial/README.mbt.md) | 用于和视频画面对照的代码及对应时间点 |

## 教程与许可证

本项目参考了 [软件工艺师的 MoonBit 记账 MCP 视频](https://www.bilibili.com/video/BV1AR856oECb)。

许可证为 [Apache-2.0](LICENSE)。
