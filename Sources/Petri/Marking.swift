/// A mapping from a place to the tokens that it contains.
///
/// A place is identified by its position a model, meaning that a marking can be seen as a vector
/// whose elements are the tokens present in the corresponding place.
///
/// The tokens in a marking are closed. Moreover, a marking is well-typed iff all its tokens are
/// well-typed in an empty typing environment.
public struct Marking: Hashable, Sendable {

  /// A table from a place to its tokens.
  private var assignments: [Multiset<Term>]

  /// Creates an instance with the given assignments.
  ///
  /// - Parameters:
  ///   - assignments: An array the length of which is the number of places in the marked model.
  ///     Each element of this array describes the tokens assigned to the corresponding place.
  ///
  /// - Requires: all tokens are closed and well-typed.
  public init(_ assignments: [Multiset<Term>]) {
    self.assignments = assignments.map(Self.reduced(_:))
  }

  /// Creates an instance with the given assignments.
  ///
  /// - Parameters:
  ///   - assignments: An array the length of which is the number of places in the marked model.
  ///     Each element of this array describes the tokens assigned to the corresponding place.
  ///
  /// - Requires: all tokens are closed and well-typed.
  public init(_ assignments: Multiset<Term>...) {
    self.init(assignments)
  }

  /// The number of places in this marking.
  public var count: Int {
    assignments.count
  }

  /// `true` iff all tokens in `self` are closed.
  public var isClosed: Bool {
    assignments.allSatisfy { (p) in
      p.distinctElements.allSatisfy({ (e) in e.type() != nil })
    }
  }

  /// Accesses the tokens in `p`.
  public subscript(p: PetriNet.Place) -> Multiset<Term> {
    get { assignments[p] }
    set { assignments[p] = Self.reduced(newValue) }
  }

  /// Returns a marking obtained by applying `transform` to each assignment in `self`.
  public func map(_ transform: (PetriNet.Place, Multiset<Term>) -> Multiset<Term>) -> Marking {
    .init(assignments.enumerated().map({ (p, n) in transform(p, n) }))
  }


  /// Returns `self` with the contents of `tokens` taken from place `p`.
  public func taking<S: Sequence<Term>>(_ tokens: S, from p: PetriNet.Place) -> Marking {
    var result = assignments
    modify(&result[p]) { (a) in
      for t in tokens { a.remove(t) }
    }
    return .init(result)
  }

  /// Returns `self` with the contents of `tokens` added to `p`.
  public func adding<S: Sequence<Term>>(_ tokens: S, to p: PetriNet.Place) -> Marking {
    var result = assignments
    modify(&result[p]) { (a) in
      for t in tokens { a.insert(t.reduced() ?? .error) }
    }
    return .init(result)
  }

  /// Returns the values expressed by the tokens in `assignments`.
  ///
  /// - Requires: all tokens are closed and well-typed.
  private static func reduced(_ assignments: Multiset<Term>) -> Multiset<Term> {
    var m = Multiset<Term>()
    for (e, n) in assignments.elementsAndCount {
      m.insert(e.reduced() ?? .error, count: n)
    }
    return m
  }

}

extension Marking: CustomStringConvertible {

  public var description: String {
    assignments.description
  }

}
