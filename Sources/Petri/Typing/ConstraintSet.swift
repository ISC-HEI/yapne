/// A set of constraints on unification variables.
public struct ConstraintSet {

  /// A table mapping a type variable to its constraint.
  private var constraints: [UnificationVariable: Type]

  /// The identity of the next unification variable.
  private var nextFresh: Int = 0

  /// Creates an empty instance.
  public init() {
    self.constraints = [:]
  }

  /// Accesses the constraint on `x`.
  public subscript(x: UnificationVariable) -> Type {
    constraints[x] ?? .unification(x)
  }

  /// Constrains `x` to be equal to `t`, returning `false` iff such a constraint is unsatisfiable.
  internal mutating func insert(_ x: UnificationVariable, equals t: Type) -> Bool {
    switch constraints[x] {
    case .some(.unification(x)):
      return true
    case .some(.unification(let y)):
      return insert(y, equals: t)
    case .some(let u):
      return insert(u, equals: t)
    case _ where t == .unification(x):
      return true
    case _ where !t.contains(x):
      constraints[x] = t
      return true
    default:
      return false
    }
  }

  /// Constrains `t` to be equal to `u`, returning `false` iff such a constraint is unsatisfiable.
  internal mutating func insert(_ t: Type, equals u: Type) -> Bool {
    switch (t, u) {
    case (.unification(let x), _):
      return insert(x, equals: u)

    case (_, .unification(let x)):
      return insert(x, equals: t)

    case (.arrow(let a0, let b0), .arrow(let a1, let b1)):
      return insert(a0, equals: a1) && insert(b0, equals: b1)

    case (.datum(let f0, let e0), .datum(let f1, let e1)):
      if (f0 != f1) || (e0.count != e1.count) {
        return false
      } else {
        for (a, b) in zip(e0, e1) { if !insert(a, equals: b) { return false } }
        return true
      }

    case (let a, let b):
      return a == b
    }
  }

  /// Returns a fresh unification variable.
  internal mutating func fresh() -> Type {
    defer { nextFresh += 1 }
    return .unification(.unbound(nextFresh))
  }

}
