///|
/// 拒绝非正金额，并保持账本为空。
test {
  clear()
  let err : Error = try {
    ignore(add(0.0, Food, "free lunch"))
    fail("金额 0.0 应该被拒绝")
  } catch {
    err => err
  }
  assert_true(err is InvalidAmount(_))
  assert_eq(list().length(), 0)
}

///|
/// 验证添加、查询、筛选和统计的完整流程。
test {
  clear()
  let _ = add(20.0, Food, "lunch") catch { _ => fail("add 不应该失败") }
  let _ = add(5.0, Transport, "bus") catch { _ => fail("add 不应该失败") }
  let _ = add(80.0, Shopping, "headphones") catch {
    _ => fail("add 不应该失败")
  }

  assert_eq(list().length(), 3)
  assert_eq(list(category=Food).length(), 1)
  assert_eq(list(category=Entertainment).length(), 0)

  let (total, by_category) = stats()
  assert_eq(total, 105.0)
  assert_eq(by_category[Food], 20.0)
  assert_eq(by_category[Transport], 5.0)
  assert_eq(by_category[Shopping], 80.0)
}
