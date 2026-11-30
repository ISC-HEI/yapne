extension Term {

  /// Returns the type of `self` iff `self` is well-typed in the typing environment `g`.
  public func type(in g: TypingEnvironment = .init()) -> Type? {
    var cs = ConstraintSet()
    return type(in: g, accumulatingConstraintsInto: &cs)
  }

  /// Returns the type of `self` iff `self` is well-typed in the typing environment `g`, collecting
  /// constraints on free variables in `s`.
  ///
  /// If the result is not `nil`, then `s` maps each term variable occurring free in `self` to a
  /// possibly open type representing a constraint on bindings for which `self` is well-typed. For
  /// example, if `self` is equal to `λ:Unit.42 $0`, then calling this method with an environment
  /// mapping `$0` to the type `$U0` and an empty constraint set will return `integer` and assign
  /// `$0` to `unit` in `s`.
  ///
  /// If the result is `nil`, then the value of `s` is indeterminate.
  public func type(
    in g: TypingEnvironment, accumulatingConstraintsInto s: inout ConstraintSet
  ) -> Type? {
    switch self {
    case .error:
      return .error

    case .unit:
      return .unit

    case .boolean:
      return .boolean

    case .integer:
      return .integer

    case .builtin(let f):
      return f.type

    case .variable(let x):
      return g[x]

    case .abstraction(let t, let b):
      if let u = b.type(in: g.appending(t), accumulatingConstraintsInto: &s) {
        return .arrow(t, u)
      } else {
        return nil
      }

    case .application(let f, let a):
      guard let v = a.type(in: g, accumulatingConstraintsInto: &s) else { return nil }
      switch f.type(in: g, accumulatingConstraintsInto: &s) {
      case .arrow(let t, let u):
        return s.insert(t, equals: v) ? u : nil

      case .unification(let x):
        let u = s.fresh()
        return s.insert(x, equals: .arrow(v, u)) ? u : nil

      default:
        return nil
      }

    case .partial(let f, let a):
      guard let v = a.type(in: g, accumulatingConstraintsInto: &s) else { return nil }
      switch f.type {
      case .arrow(let t, let u):
        return s.insert(t, equals: v) ? u : nil

      default:
        return nil
      }

    case .conditional(let x, let y, let z):
      guard let t = x.type(in: g, accumulatingConstraintsInto: &s) else { return nil }
      if s.insert(t, equals: .boolean) {
        guard let u = y.type(in: g, accumulatingConstraintsInto: &s) else { return nil }
        guard let v = z.type(in: g, accumulatingConstraintsInto: &s) else { return nil }
        return s.insert(u, equals: v) ? u : nil
      } else {
        return nil
      }

    case .datum(let f, let es):
      var ts: [Type] = []
      for e in es {
        if let t = e.type(in: g, accumulatingConstraintsInto: &s) {
          ts.append(t)
        } else {
          return nil
        }
      }
      return .datum(f, ts)
    }
  }

}

extension Builtin {

  /// The type of this symbol.
  public var type: Type {
    switch self {
    case .ineg:
      return .arrow(.integer, .integer)
    case .iadd, .isub, .imul, .idiv, .imod:
      return .arrow(.integer, .arrow(.integer, .integer))
    case .icmp:
      return .arrow(.integer, .arrow(.integer, .boolean))
    case .bnot:
      return .arrow(.boolean, .boolean)
    case .band, .bor, .bcmp:
      return .arrow(.boolean, .arrow(.boolean, .boolean))
    }
  }

}
