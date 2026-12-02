///|
extern "C" fn init_stdio() = "expense_init_stdio"

///|
async fn write_reply(line : String) -> Unit {
  let data = @utf8.encode(line + "\n")
  @stdio.stdout.write(data)
}

///|
async fn main {
  init_stdio()
  serve()
}

///|
/// 先按字节分帧，再解码完整消息，避免拆开跨两次读取的 UTF-8 字符。
async fn serve() -> Unit {
  let pending : Array[Byte] = []
  let buf = FixedArray::make(4096, b'\x00')
  while true {
    let len = @stdio.stdin.read_into(buf.mut_view())
    if len == 0 {
      break
    }
    drain_messages(buf, len, pending)
  }
  if !pending.is_empty() {
    ignore(handle_line(pending, framed=true))
  }
}

///|
async fn drain_messages(
  buf : FixedArray[Byte],
  len : Int32,
  pending : Array[Byte],
) -> Unit {
  for index in 0..<len {
    let byte = buf[index]
    if byte == b'\n' {
      ignore(handle_line(pending, framed=true))
      pending.clear()
    } else {
      pending.push(byte)
    }
  }

  if handle_line(pending, framed=false) {
    pending.clear()
  }
}

///|
async fn handle_line(line : Array[Byte], framed~ : Bool) -> Bool {
  if line.is_empty() {
    return true
  }
  let text = @utf8.decode_lossy(Bytes::from_array(line))
  let trimmed = text.trim()
  if trimmed == "" {
    return true
  }
  let request = @json.parse(trimmed) catch {
    error => {
      if framed {
        write_reply(rpc_error(None, -32700, "parse error: \{error}"))
      }
      return framed
    }
  }
  match handle_message(request) {
    Some(reply) => write_reply(reply)
    None => ()
  }
  true
}

///|
fn handle_message(request : Json) -> String? {
  guard request is Object(obj) else {
    return Some(rpc_error(None, -32600, "request must be a JSON object"))
  }
  let id = obj.get("id")
  guard obj.get("method") is Some(String(method_name)) else {
    return Some(rpc_error(id, -32600, "missing string method field"))
  }
  match method_name {
    "initialize" => Some(rpc_result(id, initialize_result()))
    "ping" => Some(rpc_result(id, Json::empty_object()))
    "tools/list" => Some(rpc_result(id, tools_list()))
    "tools/call" => Some(rpc_result(id, call_tool(obj.get("params"))))
    _ =>
      if method_name.has_prefix("notifications/") {
        None
      } else {
        Some(rpc_error(id, -32601, "method not found: \{method_name}"))
      }
  }
}

///|
fn initialize_result() -> Json {
  {
    "protocolVersion": "2024-11-05",
    "capabilities": { "tools": Json::empty_object() },
    "serverInfo": { "name": "expense-tracker", "version": "0.1.0" },
  }
}

///|
fn rpc_result(id : Json?, result : Json) -> String {
  let response : Json = {
    "jsonrpc": "2.0",
    "id": id.unwrap_or(Json::null()),
    "result": result,
  }
  response.stringify()
}

///|
fn rpc_error(id : Json?, code : Int32, message : String) -> String {
  let response : Json = {
    "jsonrpc": "2.0",
    "id": id.unwrap_or(Json::null()),
    "error": { "code": Json(code), "message": Json(message) },
  }
  response.stringify()
}

///|
fn call_tool(params : Json?) -> Json {
  guard params is Some(Object(fields)) else {
    return tool_error("missing params object")
  }
  guard fields.get("name") is Some(String(name)) else {
    return tool_error("missing string name in params")
  }
  let args = fields.get("arguments").unwrap_or(Json::empty_object())
  match name {
    "add_expense" => tool_add_expense(args)
    "list_expenses" => tool_list_expenses(args)
    "stats" => tool_stats()
    _ => tool_error("unknown tool: \{name}")
  }
}

///|
fn tool_add_expense(args : Json) -> Json {
  guard args is Object(fields) else {
    return tool_error("arguments must be a JSON object")
  }
  guard fields.get("amount") is Some(Number(amount, ..)) else {
    return tool_error("amount must be a number")
  }
  guard fields.get("category") is Some(String(name)) else {
    return tool_error("category must be a string")
  }
  let category = @mcp_server_by_moonbit.Category::from_string(name) catch {
    error => return tool_error(Show::to_string(error))
  }
  let note = match fields.get("note") {
    Some(String(note)) => note
    _ => ""
  }
  try {
    let expense = @mcp_server_by_moonbit.add(amount, category, note)
    tool_ok("Recorded: \{expense.to_json().stringify()}")
  } catch {
    error => tool_error(Show::to_string(error))
  }
}

///|
fn tool_list_expenses(args : Json) -> Json {
  let category = match args {
    Object(fields) =>
      match fields.get("category") {
        Some(String(name)) =>
          Some(@mcp_server_by_moonbit.Category::from_string(name)) catch {
            error => return tool_error(Show::to_string(error))
          }
        None => None
        _ => return tool_error("category must be a string")
      }
    _ => None
  }
  let expenses = @mcp_server_by_moonbit.list(category?)
  if expenses.is_empty() {
    tool_ok("No expenses recorded yet.")
  } else {
    tool_ok(
      expenses.iter().map(expense => expense.to_json().stringify()).join("\n"),
    )
  }
}

///|
fn tool_stats() -> Json {
  let (total, by_category) = @mcp_server_by_moonbit.stats()
  let lines = ["Total: \{total}"]
  for category in @mcp_server_by_moonbit.all_categories() {
    match by_category.get(category) {
      Some(amount) => lines.push("  \{category.to_string()}: \{amount}")
      None => ()
    }
  }
  tool_ok(lines.iter().join("\n"))
}

///|
fn tool_ok(text : String) -> Json {
  tool_result(text, is_error=false)
}

///|
fn tool_error(message : String) -> Json {
  tool_result(message, is_error=true)
}

///|
fn tool_result(text : String, is_error~ : Bool) -> Json {
  {
    "content": [{ "type": "text", "text": Json(text) }],
    "isError": Json(is_error),
  }
}

///|
fn tools_list() -> Json {
  { "tools": [tool_meta_add(), tool_meta_list(), tool_meta_stats()] }
}

///|
fn tool_meta_add() -> Json {
  {
    "name": "add_expense",
    "description": "Record an expense in the server's memory. Restarting the server clears the entries.",
    "inputSchema": {
      "type": "object",
      "properties": {
        "amount": {
          "type": "number",
          "description": "Amount spent, greater than zero.",
        },
        "category": {
          "type": "string",
          "description": "One of: food, transport, shopping, entertainment, other.",
        },
        "note": {
          "type": "string",
          "description": "Optional note for the expense.",
        },
      },
      "required": ["amount", "category"],
    },
  }
}

///|
fn tool_meta_list() -> Json {
  {
    "name": "list_expenses",
    "description": "List recorded expenses, with an optional category filter.",
    "inputSchema": {
      "type": "object",
      "properties": {
        "category": {
          "type": "string",
          "description": "Filter by food, transport, shopping, entertainment or other. Omit to list all expenses.",
        },
      },
    },
  }
}

///|
fn tool_meta_stats() -> Json {
  {
    "name": "stats",
    "description": "Show total spending and subtotals by category.",
    "inputSchema": { "type": "object", "properties": Json::empty_object() },
  }
}
