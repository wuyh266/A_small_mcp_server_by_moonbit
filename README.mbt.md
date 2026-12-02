# solenovex/mcp_server

根据软件工艺师的 [MoonBit 记账 MCP 视频](https://www.bilibili.com/video/BV1AR856oECb) 画面复原。视频展示的模块许可证为 Apache-2.0。

- [项目设置](https://www.bilibili.com/video/BV1AR856oECb?t=250)
- [记账类型和内存存储](https://www.bilibili.com/video/BV1AR856oECb?t=403)
- [黑盒测试和白盒测试](https://www.bilibili.com/video/BV1AR856oECb?t=824)
- [C FFI、JSON-RPC 和三个工具](https://www.bilibili.com/video/BV1AR856oECb?t=1150)
- [Claude Desktop 配置示例](https://www.bilibili.com/video/BV1AR856oECb?t=1565)

```powershell
moon test --target native
moon build --target native --release --target-dir .\_build\tutorial
```

## 本机编译和源码对照

按视频复原了直接绑定 C 的 read/write、递归分帧、Map 响应和 match 参数解析。注释依据画面整理。当前 MoonBit 1.0 RC 使用 #derive，格式化会把 Int 写成 Int32。账本包显式扩展了 ExpenseError 的 Show 方法，工具仍可用视频里的 err.to_string()。

服务先按换行字节分帧，再解码 UTF-8。中文字符跨越两次读取时，缓冲区会保留尚未处理的字节，下一次读取继续拼接。

Claude Desktop 的配置示例指向上述构建命令生成的程序。使用其他构建目录时，把 `command` 改为构建输出列出的可执行文件路径。[配置示例](claude_desktop_config.example.json)
