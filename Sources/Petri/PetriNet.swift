import Algorithms

/// A Petri net.
public struct PetriNet: Sendable {

  /// The identity of a place.
  public typealias Place = Int

  /// The identity of a transition.
  public typealias Transition = Int

  /// The number of places in the model.
  private let placeCount: Int

  /// The number of transitions in the model.
  private let transitionCount: Int

  /// A table mapping a transition and a place to their arcs.
  private var flow: [Flow]

  /// A table mapping a transition to its guard.
  internal private(set) var guards: [Guard]

  /// A table mapping a well-typed transition to its typing environment.
  ///
  /// This property is updated immediately after the specification of a transition is modified. If
  /// the `t`-th position is `nil`, then the transition `t` is ill-typed and considered disabled.
  /// Otherwise, the `t`-th position is a typing environment assigning the free variables of their
  /// type, which may be open if the transition is polymorphic.
  internal private(set) var environments: [TypingEnvironment?]

  /// Creates a model with the given specification.
  ///
  /// - Parameters:
  ///   - placeCount: The number of places in the model.
  ///   - transitionsCount: The number of transitions in the model.
  public init(placeCount: Int, transitionCount: Int) {
    self.placeCount = placeCount
    self.transitionCount = transitionCount
    self.flow = .init(repeating: Flow(), count: placeCount * transitionCount)
    self.guards = .init(repeating: Guard(), count: transitionCount)
    self.environments = .init(repeating: TypingEnvironment(), count: transitionCount)
  }

  /// The places in this model.
  public var places: Range<Place> {
    0 ..< placeCount
  }

  /// The transitions in this model.
  public var transitions: Range<Transition> {
    0 ..< transitionCount
  }

  /// Accesses the specification of `t`.
  public subscript(transition t: Transition) -> TransitionSpecification {
    get { .init(flow: Array(arcs(transition: t)), guard: guards[t]) }
    set {
      // Write the arcs back.
      var v: Int = -1
      for p in places {
        flow[t * placeCount + p] = newValue[p]
        for a in newValue[p].consumed {
          if let y = a.variables.last, y.rawValue > v { v = y.rawValue }
        }
      }

      // Write the guard back.
      guards[t] = newValue.guard

      // Type check the transition and collect the typing constraints of its free variables.
      let g = TypingEnvironment(introducing: v)
      var s = ConstraintSet()
      for e in chain(arcs(transition: t).lazy.flatMap(\.produced), guards[t].predicates) {
        if e.type(in: g, accumulatingConstraintsInto: &s) == nil {
          environments[t] = nil
          return
        }
      }

      environments[t] = TypingEnvironment(introducing: v, constrainedBy: s)
    }
  }

  /// Returns the result of `action` applied on the specification of `t`.
  public mutating func modify<R>(
    transition t: Transition, _ action: (inout TransitionSpecification) throws -> R
  ) rethrows -> R {
    try action(&self[transition: t])
  }

  /// The incoming and outgoing edges of `t`.
  internal func arcs(transition t: Transition) -> some Collection<Flow> {
    let i = t * placeCount
    let j = i + placeCount
    return flow[i ..< j]
  }

  /// The edges between `t` and `p`.
  internal func arcs(transition t: Transition, place p: Place) -> Flow {
    flow[t * placeCount + p]
  }

  /// Returns an empty array if `self` is well-typed; otherwise, returns diagnostics of the issues
  /// with the structure of `self`.
  ///
  /// Let `t` be a transition. We write `I(t)` and `O(t)` for the terms labeling its incoming and
  /// outgoing, respectively, and we write `G(t)` for the terms composing its guards. A model is
  /// well-typed iff the following conditions are satisfied for each transition `t`:
  ///
  /// - the terms in `I(t)`, `O(t)` and `G(t)` are well-typed, and
  /// - each free variable occurring in either `O(t)` or `G(t)` also occurs in `I(t)`.
  ///
  /// The typing environment in which a term is considered assigns a type to each free variable
  /// occurring in `I(t)`. This type is inferred from the uses of the corresponding variable in
  /// `O(t)`. To illustrate, consider a transition with the following edges:
  ///
  ///     (p0) -{ $0 }-> [t0]
  ///     (p1) -{ $1 }-> [t0] -{ $0 $1 }-> (p1)
  ///
  /// Here, the term `$0 $1` is typed in an environment mapping `$0` to `$U0 -> $U1`, where `$U0`
  /// and `$U1` are unification variables.
  public func diagnostics() -> [Diagnostic] {
    var issues: [Diagnostic] = []

    for t in transitions {
      let g = environments[t] ?? .init()
      for e in arcs(transition: t).lazy.flatMap({ (a) in chain(a.consumed, a.produced) }) {
        if e.type(in: g) == nil { issues.append(.typeError) }
      }
      for e in guards[t].predicates {
        if e.type(in: g) != .some(.boolean) { issues.append(.typeError) }
      }
    }

    return issues
  }

  /// Returns all possible markings resulting from the firing of `t` from `m`.
  ///
  /// - Requires: `self` is well-typed and `m` is a well-typed marking of `self`.
  public func fire(_ t: Transition, from m: Marking) -> FiringResults {
    .init(model: self, transition: t, marking: m)
  }

}

extension PetriNet {

  /// The arcs and enabling condition of a transition.
  public struct TransitionSpecification {

    /// A table mapping a place to the tokens that are consumed from and produce to it.
    private var flow: [Flow]

    /// The enabling condition of the transition.
    public var `guard`: Guard

    /// Creates an instance with the given properties.
    public init(flow: [Flow], guard: Guard) {
      self.flow = flow
      self.guard = `guard`
    }

    /// Accesses the incoming and outgoing edges between `p` the transition.
    public subscript(p: Place) -> Flow {
      get { flow[p] }
      set { flow[p] = newValue }
    }

  }

  /// The enabling condition of a transition.
  public struct Guard: Hashable, Sendable {

    /// A conjunction of terms expressing the guard.
    public let predicates: Set<Term>

    /// Creates an instance representing a condition always satisfied.
    public init() {
      self.predicates = []
    }

    /// Creates an instance with the given predicates.
    public init<S: Sequence<Term>>(_ predicates: S) {
      var ps = Set<Term>()
      for e in predicates {
        switch e.minimized() {
        case .boolean(false):
          ps = [.boolean(false)] ; break
        case .boolean(true):
          continue
        case let e:
          ps.insert(e)
        }
      }
      self.predicates = ps
    }

    /// Returns `true` if `self` is known to be `satisfied`.
    public func isKnown(_ satisfied: Bool) -> Bool {
      satisfied ? predicates.isEmpty : (predicates.first == .boolean(false))
    }

    /// Returns `true` iff `self` evaluated with `binding` is satisfied.
    public func isSatisfied(for binding: Term.Binding) -> Bool {
      predicates.allSatisfy { (e) in e.substituting(binding).reduced() == .boolean(true) }
    }

  }

  /// A description the effects of a transition firing.
  public struct Flow: Hashable, Sendable {

    /// The tokens consumed by the transition.
    public let consumed: [Term]

    /// The tokens produced by the transition.
    public let produced: [Term]

    /// Creates an instance with the given properties.
    public init(consumed: [Term] = [], produced: [Term] = []) {
      self.consumed = consumed
      self.produced = produced
    }

  }

}
