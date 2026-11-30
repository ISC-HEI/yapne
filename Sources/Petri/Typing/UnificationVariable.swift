/// The identity of a unification variable.
public enum UnificationVariable: Hashable, Sendable {

  /// The identity of a type variable associated with a free term variable.
  case bound(Term.Variable)

  /// The identity of an unbound type variable
  case unbound(Int)

}

extension UnificationVariable: CustomStringConvertible {

  public var description: String {
    switch self {
    case .bound(let x):
      return "$T\(x.rawValue)"
    case .unbound(let x):
      return "$U\(x)"
    }
  }

}
