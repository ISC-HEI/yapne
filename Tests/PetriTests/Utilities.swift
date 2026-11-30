import Petri

extension IteratorProtocol {

  /// Consumes up to `count` elements from `self`.
  internal mutating func take(_ count: Int) -> [Element] {
    var result: [Element] = []
    for _ in 0 ..< count {
      if let e = next() { result.append(e) } else { break }
    }
    return result
  }

}

// MARK: Embedded DSL

/// Returns a variable with index `n`.
internal func x(_ n: Int) -> Term {
  .variable(.init(rawValue: n))
}

/// Returns an abstraction introducing a value of type `t` into `b`.
internal func λ(_ t: Type, _ b: Term) -> Term {
  .abstraction(t, b)
}
