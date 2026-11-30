/// The expression of a value.
public enum Term: Hashable, Sendable {

  /// A table mapping a variable to its value.
  public typealias Binding = [Term.Variable: Term]

  /// An error.
  case error

  /// A unit value.
  case unit

  /// A Boolean literal.
  case boolean(Bool)

  /// An integer literal.
  case integer(Int)

  /// A built-in symbol.
  case builtin(Builtin)

  /// A variable.
  ///
  /// Terms are represented using De Bruijn indices to avoid variable names simplify substitutions.
  /// As a consequence, syntactic equivalence also implies α-equivalence.
  case variable(Term.Variable)

  /// A term abstraction (i.e., a function).
  indirect case abstraction(Type, Term)

  /// A term application.
  indirect case application(Term, Term)

  /// The partial application of a built-in symbol.
  indirect case partial(Builtin, Term)

  /// A conditional expression.
  indirect case conditional(Term, Term, Term)

  /// The application of a data constructor.
  case datum(String, [Term])

  /// `true` iff `self` is a variable.
  public var isVariable: Bool {
    if case .variable = self { true } else { false }
  }

  /// The free variables of `self`.
  public var variables: SortedSet<Term.Variable> {
    var result = SortedSet<Term.Variable>()
    var work = [(self, 0)]
    while let (e, bound) = work.popLast() {
      switch e {
      case .variable(let x) where x.rawValue >= bound:
        result.insert(x)
      case .abstraction(_, let b):
        work.append((b, bound + 1))
      case .application(let f, let a):
        work.append((f, bound))
        work.append((a, bound))
      case .datum(_, let es):
        work.append(contentsOf: es.map({ (v) in (v, 0) }))
      default:
        continue
      }
    }
    return result
  }

  /// Returns the application of `self` to `a`.
  public func callAsFunction(_ a: Term) -> Term {
    .application(self, a)
  }

  /// Returns the value to which this term reduces, or `nil` if its evaluation encounters a error.
  ///
  /// - Requires: `self` is closed and well-typed.
  public func reduced() -> Term? {
    switch self {
    case .application(let f, let a):
      guard let x = f.reduced() else { return nil }
      guard let y = a.reduced() else { return nil }
      switch x {
      case .abstraction(_, let z):
        return z.substituting(y, for: 0).reduced()
      case .builtin(let f):
        return f.apply(y)
      case .partial(let f, let l):
        return f.apply(l, a)
      default:
        preconditionFailure("term is ill-typed")
      }

    case .partial(let f, let a):
      guard let y = a.reduced() else { return nil }
      return .partial(f, y)

    case .conditional(let a, let b, let c):
      guard let x = a.reduced() else { return nil }
      if case .boolean(let v) = x {
        return v ? b.reduced() : c.reduced()
      } else {
        preconditionFailure("term is ill-typed")
      }

    case .datum(let f, let es):
      var vs: [Term] = []
      for e in es {
        if let v = e.reduced() { vs.append(v) } else { return nil }
      }
      return .datum(f, vs)

    default:
      return self
    }
  }

  /// Returns a copy of `self` in which well-typed constant expressions have been folded.
  public func minimized() -> Term {
    switch self {
    case .application(let f, let a):
      let x = f.minimized()
      let y = a.minimized()
      switch x {
      case .abstraction(y.type(), let z):
        return z.substituting(y, for: 0).minimized()
      case .builtin(let f):
        return f.apply(a) ?? .application(x, y)
      case .partial(let f, let l):
        return f.apply(l, a) ?? .application(x, y)
      default:
        return .application(x, y)
      }

    case .conditional(let a, let b, let c):
      let x = a.minimized()
      let y = b.minimized()
      let z = c.minimized()
      if case .boolean(let v) = a {
        return v ? y : z
      } else {
        return .conditional(x, y, z)
      }

    case .datum(let f, let es):
      return .datum(f, es.map({ (e) in e.minimized() }))

    default:
      return self
    }
  }

  /// Returns `self` in which occurrences of `x` have been replaced with `v`.
  internal func substituting(_ v: Term, for x: Term.Variable) -> Term {
    switch self {
    case .error, .unit, .boolean, .integer, .builtin:
      return self
    case .variable(let y):
      return (x == y) ? v : self
    case .abstraction(let t, let b):
      return .abstraction(t, b.substituting(v, for: x.incremented()))
    case .application(let f, let a):
      return .application(f.substituting(v, for: x), a.substituting(v, for: x))
    case .partial(let f, let a):
      return .partial(f, a.substituting(v, for: x))
    case .conditional(let a, let b, let c):
      return .conditional(
        a.substituting(v, for: x), b.substituting(v, for: x), c.substituting(v, for: x))
    case .datum(let f, let es):
      return .datum(f, es.map({ (e) in e.substituting(v, for: x) }))
    }
  }

  /// Returns `self` in which occurrences of the variables in `binding` have been replaced with
  /// their corresponding assignment.
  internal func substituting(_ binding: Binding) -> Term {
    binding.reduce(self, { (r, b) in r.substituting(b.value, for: b.key) })
  }

  /// Returns `true` iff `self` can be unified with `pattern`, writing to `binding` assignments of
  /// the free variables occurring in `pattern`.
  ///
  /// If the result is false, then the value of `binding` is indeterminate.
  internal func matches(_ pattern: Term, forming binding: inout Binding) -> Bool {
    switch (self, pattern) {
    case (let x, .variable(let y)):
      return modify(&binding[y]) { (b) in
        if let z = b { return z == x } else { b = x ; return true }
      }

    case (.datum(let f0, let e0), .datum(let f1, let e1)):
      if (f0 != f1) || (e0.count != e1.count) {
        return false
      } else {
        for (a, b) in zip(e0, e1) { if !a.matches(b, forming: &binding) { return false } }
        return true
      }

    case (let x, let y):
      return x == y
    }
  }

}

extension Term: CustomStringConvertible {

  public var description: String {
    switch self {
    case .error:
      return "#!"
    case .unit:
      return "unit"
    case .boolean(let v):
      return v.description
    case .integer(let v):
      return v.description
    case .builtin(let v):
      return String(describing: v)
    case .variable(let v):
      return v.description
    case .abstraction(let t, let b):
      return "λ:\(disambiguated: t).\(disambiguated: b)"
    case .application(let f, let a):
      return "\(disambiguated: f) \(disambiguated: a)"
    case .partial(let f, let a):
      return "\(f) \(disambiguated: a)"
    case .conditional(let a, let b, let c):
      return "if \(disambiguated: a) then \(disambiguated: b) else \(disambiguated: c)"
    case .datum(let f, let es):
      return "#\(f)(\(list: es))"
    }
  }

}

extension Term {

  /// The identity of a term variable.
  public struct Variable: Hashable, Comparable, Sendable {

    /// The raw value of this identity.
    public let rawValue: Int

    /// Creates an instance with the given identity.
    public init(rawValue: Int) {
      self.rawValue = rawValue
    }

    /// Returns `self` rebound to the next outer binder.
    internal func incremented() -> Self {
      .init(rawValue: rawValue + 1)
    }

    /// Returns `self` rebound to the next inner binder.
    internal func decremented() -> Self {
      .init(rawValue: rawValue - 1)
    }

    /// Returns `true` if `lhs` is ordered before `rhs` lexicographically.
    public static func < (lhs: Self, rhs: Self) -> Bool {
      lhs.rawValue < rhs.rawValue
    }

  }

}

extension Term.Variable: ExpressibleByIntegerLiteral {

  public init(integerLiteral value: Int) {
    self.init(rawValue: value)
  }

}

extension Term.Variable: CustomStringConvertible {

  public var description: String {
    "$\(rawValue)"
  }

}
