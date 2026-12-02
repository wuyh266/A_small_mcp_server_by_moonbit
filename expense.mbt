///|
pub(all) struct Expense {
  amount : Double
  category : Category
  note : String
}

///|
#derive(Eq, Hash, Debug)
pub(all) enum Category {
  Food
  Transport
  Shopping
  Entertainment
  Other
}

///|
pub(all) suberror ExpenseError {
  UnknownCategory(String)
  InvalidAmount(Double)
}

///|
pub impl Show for ExpenseError with fn output(self, logger) {
  match self {
    UnknownCategory(name) =>
      logger.write_string(
        "unknown category '\{name}', expected one of: food, transport, shopping, entertainment, other",
      )
    InvalidAmount(amount) =>
      logger.write_string("amount must be positive, got \{amount}")
  }
}

///|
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
pub fn all_categories() -> Array[Category] {
  [Food, Transport, Shopping, Entertainment, Other]
}

///|
pub fn Expense::to_json(self : Expense) -> Json {
  Json::object({
    "amount": Json(self.amount),
    "category": Json(self.category.to_string()),
    "note": Json(self.note),
  })
}

///|
pub fn add(
  amount : Double,
  category : Category,
  note : String,
) -> Expense raise ExpenseError {
  guard amount.is_finite() && amount > 0.0 else { raise InvalidAmount(amount) }
  let expense : Expense = { amount, category, note, }
  store.val.push(expense)
  expense
}

///|
pub fn list(category? : Category) -> Array[Expense] {
  match category {
    Some(cat) => store.val.filter(fn(expense) { expense.category == cat })
    None => store.val
  }
}

///|
pub fn stats() -> (Double, Map[Category, Double]) {
  let by_category : Map[Category, Double] = Map([])
  let mut total = 0.0
  for expense in store.val {
    total += expense.amount
    let previous = by_category.get_or_default(expense.category, 0.0)
    by_category[expense.category] = previous + expense.amount
  }
  (total, by_category)
}

///|
let store : Ref[Array[Expense]] = { val: [], }

///|
pub fn clear() -> Unit {
  store.val = []
}
