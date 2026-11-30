/// The type of a term.
public enum Type: Hashable, Sendable {

  /// The type of an error.
  case error

  /// The unit type.
  case unit

  /// The type of a Boolean value.
  case boolean

  /// The type of an integer value.
  case integer

  /// A unification variable.
  case unification(UnificationVariable)

  /// The type of a function.
  indirect case arrow(Type, Type)

  /// The type of a datum.
  case datum(String, [Type])

  /// Returns `true` iff `self` contains `x`.
  public func contains(_ x: UnificationVariable) -> Bool {
    switch self {
    case .error, .unit, .boolean, .integer:
      return false
    case .unification(let y):
      return x == y
    case .arrow(let t, let u):
      return t.contains(x) || u.contains(x)
    case .datum(_, let ts):
      return ts.contains(where: { (t) in t.contains(x) })
    }
  }

  /// Returns `true` iff `self` and `other` are unifiable.
  public func unifiable(with other: Type) -> Bool {
    var s = ConstraintSet()
    return s.insert(self, equals: other)
  }

}

extension Type: CustomStringConvertible {

  public var description: String {
    switch self {
    case .error:
      return "Error"
    case .unit:
      return "Unit"
    case .boolean:
      return "Bool"
    case .integer:
      return "Int"
    case .unification(let x):
      return x.description
    case .arrow(let t, let u):
      return "\(disambiguated: t) -> \(disambiguated: u)"
    case .datum(let f, let ts):
      return "#\(f)(\(list: ts))"
    }
  }

}
