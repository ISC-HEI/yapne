/// The possible outcomes of a transition firing.
///
/// Firing a transition requires a binding assigning the variable occurring free on incoming edges.
/// Different bindings may result in different markings, meaning that firing a transition can have
/// multiple outcomes.
///
/// This iterator enumerates all possible outcomes, each of which returned in the form of a pair
/// associating a binding with a corresponding marking. Each result is obtained by computing a
/// different assignment and checking whether it enables the transition.
public struct FiringResults: Sequence, IteratorProtocol {

  /// The result of a firing.
  public struct Element: Hashable, Sendable {

    /// The variable assignments with which the transition has been fired.
    public let binding: Term.Binding

    /// The marking obtained after firing the transition.
    public let marking: Marking

  }

  /// The model containing the transition that was fired.
  private let model: PetriNet

  /// The transition that was fired.
  private let transition: PetriNet.Transition

  /// A table mapping a place to the tokens that it contains.
  private var available: [Multiset<Term>] = []

  /// A table mapping a place to the tokens that are yet to be consumed from it.
  private var outstanding: [[Term]] = []

  /// The variables occuring free in the labels of incoming edges.
  private var variables: SortedSet<Term.Variable> = []

  /// The set of all possible assignments of free variables.
  private var choices: Product<[Set<Term>]> = .init([])

  /// The index of the next variable assignment, or `nil` if `self` has been exhausted.
  private var nextChoice: Product<[Set<Term>]>.Index? = nil

  /// Creates an iterator producing all markings that can result from firing the transition `t`
  /// from the marking `m` in `model`.
  ///
  /// - Requires: `model` is well-typed and `m` is a well-typed marking of `model`.
  public init(model: PetriNet, transition t: PetriNet.Transition, marking m: Marking) {
    precondition(model.places.count == m.count)
    self.model = model
    self.transition = t

    // No firing is possible if the transition is ill-typed or unsatisfiable.
    guard let environment = model.environments[t], !model.guards[t].isKnown(false) else {
      nextChoice = nil
      return
    }

    // Setup internal data structures for generating results.
    self.available.reserveCapacity(model.places.count)
    self.outstanding.reserveCapacity(model.places.count)

    var assignments = SortedDictionary<Term.Variable, Set<Term>>()

    // Consume all constant tokens while gathering information about the variables that have to be
    // bound. The goal is to narrow down the set of bindings that will be consided by `self.next`.
    for p in model.places {
      // Bail out if the place does not contain enough tokens anyway.
      let flow = model.arcs(transition: t, place: p)
      if m[p].count < flow.consumed.count { return }

      // Go trough the labels of the incoming arc and consume every token that can be consumed
      // before binding free variables, keeping track of those variables, and bailing out if the
      // input place does not contain the requested tokens.
      var variables = Set<Term.Variable>()
      var a = m[p]
      var o: [Term] = []
      for e in flow.consumed {
        let xs = e.variables
        if !xs.isEmpty {
          variables.formUnion(xs)
          o.append(e)
        } else if a.remove(e) < 1 {
          return
        }
      }

      // Identify the possible assignments for each free variable labeling the incoming arc.
      var candidates = SortedDictionary<Term.Variable, Set<Term>>()
      for pattern in o {
        for e in a.distinctElements {
          var binding: Term.Binding = [:]
          if e.matches(pattern, forming: &binding) {
            for (v, a) in binding { candidates[v, default: Set()].insert(a) }
          }
        }
      }

      // Narrow down the set of possible assignments, bailing out if we get to an empty set.
      for v in variables {
        // Bail out if there is no way to assign `v`.
        guard let cs = candidates[v] else { return }

        // Did we already determine potential assignments for `v`?
        if var xs = assignments[v] {
          xs.formIntersection(cs)
          if xs.isEmpty { return }
          assignments[v] = xs
        }

        // If we didn't, do we know about constraints that should be upheld?
        else if let t = environment[v] {
          let xs = cs.reduce(into: Set<Term>()) { (xs, e) in
            // Tokens in markings type check in an empty environment.
            if t.unifiable(with: e.type()!) { xs.insert(e) }
          }
          if xs.isEmpty { return }
          assignments[v] = xs
        }

        // Otherwise, any remaining token is a candidate.
        else {
          assignments[v] = cs
        }
      }

      self.available.append(a)
      self.outstanding.append(o)
    }

    // Finally, setup the iterator that will produce candidate assignments for all free variables.
    self.variables = assignments.keys
    self.choices = Product(assignments.map(\.value))
    self.nextChoice = choices.startIndex
  }

  /// Returns the next result or `nil` if all have been produced already.
  public mutating func next() -> Element? {
    // We're done if the next choice index is unsassigned.
    guard var i = nextChoice else { return nil }

    let g = model.guards[transition]

    // If there isn't any variable to bind, then there is only one result to produce.
    if variables.isEmpty {
      assert(i == choices.endIndex)
      assert(g.isKnown(true))
      nextChoice = nil
      return next(for: [:])
    }

    // Otherwise, look for the next viable binding.
    while i != choices.endIndex {
      let values = choices[i]
      choices.formIndex(after: &i)

      let binding = Term.Binding(uniqueKeysWithValues: zip(variables, values))
      if g.isSatisfied(for: binding), let r = next(for: binding) {
        nextChoice = i
        return r
      }
    }

    // All results have been produced if we get there.
    nextChoice = nil
    return nil
  }

  /// If `binding` is a viable binding, returns the marking obtained by consuming the outstanding
  /// tokens; otherwise, returns nil.
  private mutating func next(for binding: Term.Binding) -> Element? {
    var candidate = available
    for p in model.places where !outstanding.isEmpty {
      for e in outstanding[p] {
        let a = e.substituting(binding)
        guard let v = a.reduced(), candidate[p].remove(v) != 0 else { return nil }
      }
    }

    for p in model.places {
      let flow = model.arcs(transition: transition, place: p)
      for t in flow.produced {
        // Bail out if the label is ill-typed given the current binding.
        let u = t.substituting(binding)
        if u.type() == nil { return nil }

        candidate[p].insert(u.reduced() ?? .error)
      }
    }
    return .init(binding: binding, marking: Marking(candidate))
  }

}
