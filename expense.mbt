///|
/// 一条消费记录。金额为正，备注可以为空。
pub(all) struct Expense {
  amount : Double
  category : Category
  note : String
}

///|
/// 消费分类，与工具调用中的小写名称对应。
#derive(Eq, Hash, Debug)
pub(all) enum Category {
  Food
  Transport
  Shopping
  Entertainment
  Other
}

///|
/// 账本可能抛出的错误。
pub(all) suberror ExpenseError {
  UnknownCategory(String)
  InvalidAmount(Double)
}

///|
/// 生成适合直接显示在工具结果中的错误信息。
pub impl Show for ExpenseError with fn output(self, logger) {
  match self {
    UnknownCategory(name) =>
      logger.write_string(
        "unknown category `\{name}`, expected one of: food, transport, shopping, entertainment, other",
      )
    InvalidAmount(amount) =>
      logger.write_string("amount must be positive, got \{amount}")
  }
}

///|
/// 将小写名称转为分类，未知名称会抛错。
pub fn Category::from_string(name : String) -> Category raise ExpenseError {
  match name {
    "food" => Food
    "transport" => Transport
    "shopping" => Shopping
    "entertainment" => Entertainment
    "other" => Other
    _ => raise UnknownCategory(name)
  }
}

///|
/// 供 JSON 输出使用的分类名称。
pub fn Category::to_string(self : Category) -> String {
  match self {
    Food => "food"
    Transport => "transport"
    Shopping => "shopping"
    Entertainment => "entertainment"
    Other => "other"
  }
}

///|
/// 按固定展示顺序列出分类。
pub fn all_categories() -> Array[Category] {
  [Food, Transport, Shopping, Entertainment, Other]
}

///|
/// 将一条消费记录转换为 JSON 对象。
pub fn Expense::to_json(self : Expense) -> Json {
  Json::object({
    "amount": Json(self.amount),
    "category": Json(self.category.to_string()),
    "note": Json(self.note),
  })
}

///|
/// 向内存账本添加支出，非正金额会抛错。
pub fn add(
  amount : Double,
  category : Category,
  note : String,
) -> Expense raise ExpenseError {
  guard amount > 0.0 else { raise InvalidAmount(amount) }
  let expense : Expense = { amount, category, note, }
  store.val.push(expense)
  expense
}

///|
/// 列出记录，也可以按单个分类筛选。
pub fn list(category? : Category) -> Array[Expense] {
  match category {
    Some(cat) => store.val.filter(fn(expense) { expense.category == cat })
    None => store.val
  }
}

///|
/// 计算总支出以及每类支出的小计。
pub fn stats() -> (Double, Map[Category, Double]) {
  let by_category : Map[Category, Double] = Map([])
  let mut total = 0.0
  for expense in store.val {
    total += expense.amount
    let prev = by_category.get_or_default(expense.category, 0.0)
    by_category[expense.category] = prev + expense.amount
  }
  (total, by_category)
}

///|
/// 内存账本的生命周期与服务进程一致。
let store : Ref[Array[Expense]] = { val: [], }

///|
/// 清空账本，便于演示和测试。
pub fn clear() -> Unit {
  store.val = []
}

///|
/// 适配 MoonBit 1.0 RC，使工具中的 err.to_string() 保持视频写法。
pub extend ExpenseError with Show::{to_string}
