// 黑盒测试通过公开接口调用账本。

///|
/// 检查五个分类名称的解析。
test {
  let food = @mcp_server.Category::from_string("food") catch {
    _ => fail("`food` 应该能解析")
  }
  let transport = @mcp_server.Category::from_string("transport") catch {
    _ => fail("`transport` 应该能解析")
  }
  let shopping = @mcp_server.Category::from_string("shopping") catch {
    _ => fail("`shopping` 应该能解析")
  }
  let entertainment = @mcp_server.Category::from_string("entertainment") catch {
    _ => fail("`entertainment` 应该能解析")
  }
  let other = @mcp_server.Category::from_string("other") catch {
    _ => fail("`other` 应该能解析")
  }
  assert_eq(food, @mcp_server.Food)
  assert_eq(transport, @mcp_server.Transport)
  assert_eq(shopping, @mcp_server.Shopping)
  assert_eq(entertainment, @mcp_server.Entertainment)
  assert_eq(other, @mcp_server.Other)
}

///|
/// 分类名称可以转换回对应的分类。
test {
  for category in @mcp_server.all_categories() {
    let back = @mcp_server.Category::from_string(category.to_string()) catch {
      _ => fail("往返转换不应该失败")
    }
    assert_eq(back, category)
  }
}

///|
/// 未知分类的错误里包含输入的名称。
test {
  let err : Error = try {
    ignore(@mcp_server.Category::from_string("pizza"))
    fail("`pizza` 应该被拒绝")
  } catch {
    err => err
  }
  assert_true(err.to_string().contains("unknown category"))
  assert_true(err.to_string().contains("pizza"))
}

///|
/// 用对象模式检查序列化后的字段。
test {
  let expense : @mcp_server.Expense = @mcp_server.Expense::{
    amount: 42.5,
    category: @mcp_server.Food,
    note: "lunch",
  }
  let json = expense.to_json()
  assert_true(
    json
    is Object(
      {
        "amount": Number(42.5, ..),
        "category": String("food"),
        "note": String("lunch"),
        ..
      },
    ),
  )
}
