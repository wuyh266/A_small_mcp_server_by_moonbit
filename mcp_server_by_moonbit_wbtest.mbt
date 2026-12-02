///|
test "a nonpositive expense is rejected and never stored" {
  clear()
  let error = try {
    ignore(add(0.0, Food, "free lunch"))
    fail("zero should be rejected")
  } catch {
    error => error
  }
  assert_true(error is InvalidAmount(_))
  assert_eq(list().length(), 0)
}

///|
test "add, list, filter and total expenses" {
  clear()
  ignore(add(20.0, Food, "lunch"))
  ignore(add(5.0, Transport, "bus"))
  ignore(add(80.0, Shopping, "headphones"))

  assert_eq(list().length(), 3)
  assert_eq(list(category=Food).length(), 1)
  assert_eq(list(category=Entertainment).length(), 0)

  let (total, by_category) = stats()
  assert_eq(total, 105.0)
  assert_eq(by_category[Food], 20.0)
  assert_eq(by_category[Transport], 5.0)
  assert_eq(by_category[Shopping], 80.0)
  clear()
}
