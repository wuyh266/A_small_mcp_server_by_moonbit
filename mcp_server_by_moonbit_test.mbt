///|
test "parse all five categories" {
  assert_eq(
    @mcp_server_by_moonbit.Category::from_string("food"),
    @mcp_server_by_moonbit.Food,
  )
  assert_eq(
    @mcp_server_by_moonbit.Category::from_string("transport"),
    @mcp_server_by_moonbit.Transport,
  )
  assert_eq(
    @mcp_server_by_moonbit.Category::from_string("shopping"),
    @mcp_server_by_moonbit.Shopping,
  )
  assert_eq(
    @mcp_server_by_moonbit.Category::from_string("entertainment"),
    @mcp_server_by_moonbit.Entertainment,
  )
  assert_eq(
    @mcp_server_by_moonbit.Category::from_string("other"),
    @mcp_server_by_moonbit.Other,
  )
}

///|
test "convert categories to strings and back" {
  for category in @mcp_server_by_moonbit.all_categories() {
    let name = category.to_string()
    assert_eq(@mcp_server_by_moonbit.Category::from_string(name), category)
  }
}

///|
test "unknown category error includes the requested name" {
  let error = try {
    ignore(@mcp_server_by_moonbit.Category::from_string("pizza"))
    fail("pizza should be rejected")
  } catch {
    error => error
  }
  assert_true(error.to_string().contains("unknown category"))
  assert_true(error.to_string().contains("pizza"))
}

///|
test "expense JSON has amount, category and note" {
  let expense : @mcp_server_by_moonbit.Expense = {
    amount: 42.5,
    category: @mcp_server_by_moonbit.Food,
    note: "lunch",
  }
  let expected : Json = { "amount": 42.5, "category": "food", "note": "lunch" }
  assert_eq(expense.to_json(), expected)
}
