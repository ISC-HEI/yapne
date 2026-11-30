/// The cartesian product of a sequence of collections.
public struct Product<T: Collection> where T.Element: Collection {

  /// The collections containing the elements in `self`.
  private var sources: T

  /// Creates the cartesian product of `sources`.
  public init(_ sources: T) {
    self.sources = sources
  }

}

extension Product: Equatable where T: Equatable {}

extension Product: Hashable where T: Hashable {}

extension Product: Sendable where T: Sendable {}

extension Product: Collection {

  public typealias Element = [T.Element.Element]

  public struct Index: Comparable {

    /// The index of each component of `self` in its original source.
    fileprivate var components: [T.Element.Index]

    public static func < (lhs: Self, rhs: Self) -> Bool {
      lhs.components.lexicographicallyPrecedes(rhs.components)
    }

  }

  public var startIndex: Index {
    var result = Index(components: [])
    result.components.reserveCapacity(sources.count)
    for s in sources {
      result.components.append(s.startIndex)
      if result.components.last! == s.endIndex { return self.endIndex }
    }
    return result
  }

  public var endIndex: Index {
    .init(components: sources.map(\.endIndex))
  }

  public func index(after i: Index) -> Index {
    var cs = i.components
    for (p, s) in sources.enumerated() {
      s.formIndex(after: &cs[p])
      if cs[p] < s.endIndex { return .init(components: cs) }
      cs[p] = s.startIndex
    }
    return endIndex
  }

  public subscript(i: Index) -> Element {
    zip(sources, i.components).map({ (s, c) in s[c] })
  }

}

extension Product: CustomStringConvertible {

  public var description: String {
    Array(self).description
  }

}
