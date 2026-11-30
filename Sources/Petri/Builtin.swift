/// A built-in symbol.
public enum Builtin: Hashable, Sendable {

  /// Integer negation.
  case ineg

  /// Integer addition.
  case iadd

  /// Integer subtraction.
  case isub

  /// Integer multiplication.
  case imul

  /// Integer division.
  case idiv

  /// Integer modulo.
  case imod

  /// Integer comparison.
  case icmp(Builtin.IntegerRelation)

  /// Boolean negation.
  case bnot

  /// Logical AND.
  case band

  /// Logical OR.
  case bor

  /// Boolean comparison.
  case bcmp(Builtin.BooleanRelation)

  /// Returns `self` applied to `a` if the operation is defined if `a` is an application.
  ///
  /// The result is defined as follows:
  /// - If `self` denotes a unary operator `A -> R`, `a` is a value of type `A`, and `a` is in the
  ///   domain of `self`, then the result is a value of type `R`.
  /// - If `self` denotes a binary operator `A -> B -> R`, then the result is a partial application
  ///   of `self` to `a`, regardless of `a`.
  /// - In any other case, the result is `nil`.
  internal func apply(_ a: Term) -> Term? {
    switch self {
    case .ineg:
      return if case .integer(let x) = a, x > Int.min { .integer(-x) } else { nil }
    case .bnot:
      return if case .boolean(let x) = a { .boolean(!x) } else { nil }
    case .iadd, .isub, .imul, .idiv, .imod, .icmp, .band, .bor, .bcmp:
      return .partial(self, a)
    }
  }

  /// Returns `self` applied to `a` and `b`.
  ///
  /// The result is defined as follows:
  /// - If `self` denotes a binary operator `A -> B -> R`, `a` and `b` are values of types `A` and
  ///   `B`, respectively, and these values are in the domain of `self`, then the result is a value
  ///   of type `R`.
  /// - In any other case, the result is `nil`.
  internal func apply(_ a: Term, _ b: Term) -> Term? {
    switch (self, a, b) {
    case (.iadd, .integer(let x), .integer(let y)):
      let (z, o) = x.addingReportingOverflow(y)
      return o ? nil : .integer(z)

    case (.isub, .integer(let x), .integer(let y)):
      let (z, o) = x.subtractingReportingOverflow(y)
      return o ? nil : .integer(z)

    case (.imul, .integer(let x), .integer(let y)):
      let (z, o) = x.multipliedReportingOverflow(by: y)
      return o ? nil : .integer(z)

    case (.idiv, .integer(let x), .integer(let y)):
      let (z, o) = x.dividedReportingOverflow(by: y)
      return o ? nil : .integer(z)

    case (.imod, .integer(let x), .integer(let y)):
      let (z, o) = x.remainderReportingOverflow(dividingBy: y)
      return o ? nil : .integer(z)

    case (.icmp(let r), .integer(let x), .integer(let y)):
      return .boolean(r.contains(x, y))

    case (.band, .boolean(let x), .boolean(let y)):
      return .boolean(x && y)

    case (.bor, .boolean(let x), .boolean(let y)):
      return .boolean(x || y)

    case (.bcmp(let r), .boolean(let x), .boolean(let y)):
      return .boolean(r.contains(x, y))

    default:
      return nil
    }
  }

}

extension Builtin {

  /// A relation between two integer values.
  public enum IntegerRelation: Hashable, Sendable {

    case eq, ne, gt, ge, lt, le

    /// Returns `true` iff `self` contains the pair `(x, y)`.
    public func contains(_ x: Int, _ y: Int) -> Bool {
      switch self {
      case .eq: x == y
      case .ne: x != y
      case .gt: x > y
      case .ge: x >= y
      case .lt: x < y
      case .le: x <= y
      }
    }

  }

  /// A relation between two Boolean values.
  public enum BooleanRelation: Hashable, Sendable {

    case eq, ne

    /// Returns `true` iff `self` contains the pair `(x, y)`.
    public func contains(_ x: Bool, _ y: Bool) -> Bool {
      switch self {
      case .eq: x == y
      case .ne: x != y
      }
    }

  }

}
