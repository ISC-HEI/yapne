/// Returns the application of `action` on a mutable projection of `value`.
public func modify<T, U>(_ value: inout T, _ action: (inout T) throws -> U) rethrows -> U {
  try action(&value)
}

extension String.StringInterpolation {

  /// Appends the string descriptions of the elements in `list` separated by `separator`.
  internal mutating func appendInterpolation<L: Sequence>(
    list: L, joinedBy separator: String = ", "
  ) {
    for (i, e) in list.enumerated() {
      if i != 0 { appendLiteral(separator) }
      appendLiteral(String(describing: e))
    }
  }

  /// Appends the string descriptions of the elements in `list` separated by `separator`.
  internal mutating func appendInterpolation<T>(disambiguated item: T) {
    let s = String(describing: item)
    if Self.requiresParentheses(s) {
      appendLiteral("(\(s))")
    } else {
      appendLiteral(s)
    }
  }

  /// Returns `true` iff `s` contains a space or multiple non-nested groups parentheses.
  private static func requiresParentheses(_ s: String) -> Bool {
    var opened = 0
    for (i, c) in s.enumerated() {
      switch c {
      case _ where c.isWhitespace:
        return true
      case "(" where (opened == 0) && (i > 0):
        return true
      case "(":
        opened += 1
      case ")":
        opened -= 1
      default:
        break
      }
    }
    return false
  }

}
