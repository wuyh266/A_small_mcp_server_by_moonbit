///|
/// 从文件描述符读取原始字节。输入结束时返回 0，读取失败时返回负数。
#borrow(buf)
extern "C" fn read_ffi(
  fd : Int32,
  buf : FixedArray[Byte],
  len~ : Int32,
) -> Int32 = "read"

///|
/// 将原始字节写入文件描述符，返回实际写入的字节数。
#borrow(buf)
extern "C" fn write_ffi(fd : Int32, buf : Bytes, len~ : Int32) -> Int32 = "write"

///|
/// 把一条回复直接写到标准输出。
fn write_reply(line : String) -> Unit {
  let data = @utf8.encode(line + "\n")
  ignore(write_ffi(1, data, len=data.length()))
}

///|
/// 作为 MCP 客户端启动的子进程，通过标准输入输出处理 JSON-RPC。
fn main {
  serve()
}

///|
/// 从 stdin 读取字节。收到完整 JSON 后就处理，也兼容消息末尾省略换行。
fn serve() -> Unit {
  let mut pending : Bytes = b""
  let buf = FixedArray::make(4096, b'\x00')
  while true {
    let n = read_ffi(0, buf, len=4096)
    if n <= 0 {
      break
    }
    let input = pending + Bytes::from_array(buf[0:n])
    pending = drain_messages(input[:]).to_owned()
  }
  // 结束读取后，再尝试处理剩余的完整消息。
  ignore(drain_messages(pending[:]))
}

///|
/// 先按换行字节分帧，再解码 UTF-8，保留尚未处理的字节。
fn drain_messages(pending : BytesView) -> BytesView {
  match pending.find(b"\n"[:]) {
    Some(pos) => {
      let text = @utf8.decode_lossy(pending[:pos])
      let message = text.trim()
      if message != "" {
        handle_line(message)
      }
      drain_messages(pending[pos + 1:])
    }
    None => {
      let text = @utf8.decode_lossy(pending)
      let trimmed = text.trim()
      if trimmed == "" {
        return b""[:]
      }
      let request = @json.parse(trimmed) catch { _ => return pending }
      match handle_message(request) {
        Some(reply) => write_reply(reply)
        None => ()
      }
      b""[:]
    }
  }
}

///|
/// 解析一条请求，写出需要返回的回复。
fn handle_line(line : StringView) -> Unit {
  let request = @json.parse(line) catch {
    parse_error => {
      write_reply(rpc_error(None, -32700, "parse error: \{parse_error}"))
      return
    }
  }
  match handle_message(request) {
    Some(reply) => write_reply(reply)
    None => ()
  }
}

///|
/// 按 JSON-RPC 方法名分发，通知类消息不回包。
fn handle_message(request : Json) -> String? {
  let obj = match request {
    Object(obj) => obj
    _ => return Some(rpc_error(None, -32600, "request must be a JSON object"))
  }
  let id = obj.get("id")
  let method_name = match obj.get("method") {
    Some(String(method_name)) => method_name
    _ => return Some(rpc_error(id, -32600, "missing string `method` field"))
  }
  match method_name {
    "initialize" => Some(rpc_result(id, initialize_result()))
    "ping" => Some(rpc_result(id, Map([])))
    "tools/list" => Some(rpc_result(id, tools_list()))
    "tools/call" => Some(rpc_result(id, call_tool(obj.get("params"))))
    _ =>
      if method_name.contains("notifications/") {
        None
      } else {
        Some(rpc_error(id, -32601, "method not found: \{method_name}"))
      }
  }
}

///|
/// 在初始化响应中声明工具能力，并返回服务端信息。
fn initialize_result() -> Map[String, Json] {
  {
    "protocolVersion": Json("2024-11-05"),
    "capabilities": Json::object({ "tools": Json::empty_object() }),
    "serverInfo": Json::object({
      "name": Json("expense-tracker"),
      "version": Json("0.1.0"),
    }),
  }
}

///|
/// 将结果包装成一行 JSON-RPC 成功回复。
fn rpc_result(id : Json?, result : Map[String, Json]) -> String {
  let response = Json::object({
    "jsonrpc": Json("2.0"),
    "id": match id {
      Some(value) => value
      None => Json::null()
    },
    "result": Json::object(result),
  })
  response.stringify()
}

///|
/// 将错误码和错误消息包装成 JSON-RPC 回复。
fn rpc_error(id : Json?, code : Int32, message : String) -> String {
  let response = Json::object({
    "jsonrpc": Json("2.0"),
    "id": match id {
      Some(value) => value
      None => Json::null()
    },
    "error": Json::object({ "code": Json(code), "message": Json(message) }),
  })
  response.stringify()
}

///|
/// 根据工具名分发 tools/call。
fn call_tool(params : Json?) -> Map[String, Json] {
  let name = match params {
    Some(Object(obj)) =>
      match obj.get("name") {
        Some(String(name)) => name
        _ => return tool_error("missing string `name` in params")
      }
    _ => return tool_error("missing `params` object")
  }
  let arguments = match params {
    Some(Object(obj)) =>
      match obj.get("arguments") {
        Some(arguments) => arguments
        None => Json::empty_object()
      }
    _ => Json::empty_object()
  }
  match name {
    "add_expense" => tool_add_expense(arguments)
    "list_expenses" => tool_list_expenses(arguments)
    "stats" => tool_stats()
    _ => tool_error("unknown tool: \{name}")
  }
}

///|
/// 读取金额、分类和可选备注，添加一笔支出。
fn tool_add_expense(args : Json) -> Map[String, Json] {
  let fields = match args {
    Object(fields) => fields
    _ => return tool_error("`arguments` must be a JSON object")
  }
  let amount = match fields.get("amount") {
    Some(Number(amount, ..)) => amount
    _ => return tool_error("`amount` must be a number")
  }
  let category = match fields.get("category") {
    Some(String(name)) =>
      @mcp_server.Category::from_string(name) catch {
        err => return tool_error(err.to_string())
      }
    _ => return tool_error("`category` must be a string")
  }
  let note = match fields.get("note") {
    Some(String(note)) => note
    _ => ""
  }
  try {
    let expense = @mcp_server.add(amount, category, note)
    tool_ok("Recorded: \{expense.to_json().stringify()}")
  } catch {
    err => tool_error(err.to_string())
  }
}

///|
/// 列出账目，支持可选的分类筛选条件。
fn tool_list_expenses(args : Json) -> Map[String, Json] {
  let category = match args {
    Object(fields) =>
      match fields.get("category") {
        Some(String(name)) =>
          Some(@mcp_server.Category::from_string(name)) catch {
            err => return tool_error(err.to_string())
          }
        None => None
        _ => return tool_error("`category` must be a string")
      }
    _ => None
  }
  let expenses = match category {
    Some(cat) => @mcp_server.list(category=cat)
    None => @mcp_server.list()
  }
  if expenses.is_empty() {
    tool_ok("No expenses recorded yet.")
  } else {
    let lines = expenses.map(fn(expense) { expense.to_json().stringify() })
    tool_ok(lines.iter().join("\n"))
  }
}

///|
/// 按分类顺序显示总额和各分类小计。
fn tool_stats() -> Map[String, Json] {
  let (total, by_category) = @mcp_server.stats()
  let lines = ["Total: \{total}"]
  for category in @mcp_server.all_categories() {
    match by_category.get(category) {
      Some(amount) => lines.push("  \{category.to_string()}: \{amount}")
      None => ()
    }
  }
  tool_ok(lines.iter().join("\n"))
}

///|
/// 将成功结果表示为一个文本块。
fn tool_ok(text : String) -> Map[String, Json] {
  {
    "content": Json([Json::object({ "type": Json("text"), "text": Json(text) })]),
    "isError": Json(false),
  }
}

///|
/// 将工具错误表示为一个文本块，并标记失败。
fn tool_error(message : String) -> Map[String, Json] {
  {
    "content": Json([
      Json::object({ "type": Json("text"), "text": Json(message) }),
    ]),
    "isError": Json(true),
  }
}

///|
/// 返回 tools/list 的三个工具描述。
fn tools_list() -> Map[String, Json] {
  { "tools": Json([tool_meta_add(), tool_meta_list(), tool_meta_stats()]) }
}

///|
fn tool_meta_add() -> Json {
  Json::object({
    "name": Json("add_expense"),
    "description": Json(
      "Record one expense. Entries live in server memory and are lost when the server restarts.",
    ),
    "inputSchema": Json::object({
      "type": Json("object"),
      "properties": Json::object({
        "amount": Json::object({
          "type": Json("number"),
          "description": Json("How much was spent; must be greater than 0."),
        }),
        "category": Json::object({
          "type": Json("string"),
          "description": Json(
            "One of: food, transport, shopping, entertainment, other.",
          ),
        }),
        "note": Json::object({
          "type": Json("string"),
          "description": Json("Optional note about this expense."),
        }),
      }),
      "required": Json([Json("amount"), Json("category")]),
    }),
  })
}

///|
fn tool_meta_list() -> Json {
  Json::object({
    "name": Json("list_expenses"),
    "description": Json(
      "List recorded expenses, optionally filtered by category.",
    ),
    "inputSchema": Json::object({
      "type": Json("object"),
      "properties": Json::object({
        "category": Json::object({
          "type": Json("string"),
          "description": Json(
            "Optional. One of: food, transport, shopping, entertainment, other.",
          ),
        }),
      }),
    }),
  })
}

///|
fn tool_meta_stats() -> Json {
  Json::object({
    "name": Json("stats"),
    "description": Json("Show total spending and per-category subtotals."),
    "inputSchema": Json::object({
      "type": Json("object"),
      "properties": Json::empty_object(),
    }),
  })
}
