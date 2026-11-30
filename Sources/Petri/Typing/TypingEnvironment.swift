/// A table mapping a term variable to its type.
public struct TypingEnvironment: Sendable {

  /// A table from a variable to its type.
  ///
  /// The table is organized so that the `i`-th element corresponds to the type of the variable
  /// having index `n - i - 1`, where `n` is the lenght of the environment.
  private var types: [Type]

  /// Creates an empty environment.
  public init() {
    self.types = []
  }

  /// Creates an environment in which the term variables identified by De Brujin indices in the
  /// range `0 ..< (n + 1)` are all assigned to a fresh unification variable.
  internal init(introducing n: Int) {
    self.types = (0 ..< (n + 1)).reversed().map { (i) in
      Type.unification(.bound(.init(rawValue: i)))
    }
  }

  /// Same as `init(introducing:)` except that the type of each term variable if assigned to its
  /// constraint in `s`.
  internal init(introducing n: Int, constrainedBy s: ConstraintSet) {
    self.types = (0 ..< (n + 1)).reversed().map { (i) in
      s[.bound(.init(rawValue: i))]
    }
  }

  /// The type assigned to `x`, if any.
  public subscript(x: Term.Variable) -> Type? {
    if x.rawValue < types.count {
      return types[types.count - x.rawValue - 1]
    } else {
      return nil
    }
  }

  /// Returns a copy of `self` in which a new variable has been introduced and assigned to `t`.
  public consuming func appending(_ t: Type) -> Self {
    types.append(t)
    return self
  }

}
