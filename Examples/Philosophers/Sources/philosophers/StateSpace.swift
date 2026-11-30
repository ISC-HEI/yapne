import Petri

/// A graph representing the state space of a Petri net, or a subset thereof.
struct StateSpace: Sendable {

  /// The label of an outgoing edge in the graph.
  struct Label: Hashable, Sendable {

    /// The transition being fired.
    let transition: PetriNet.Transition

    /// The binding with which the transition was enabled.
    let binding: Term.Binding

  }

  /// The markings in the graph and their successors.
  var successors: [Marking: [Label: Marking]]

  /// Creates an empty instance.
  init() {
    self.successors = [:]
  }

  /// The markings in the graphl.
  public var markings: Dictionary<Marking, [Label: Marking]>.Keys {
    successors.keys
  }

  /// Inserts the given marking to the graph, returning `true` iff it was not already present.
  @discardableResult
  public mutating func insertMarking(_ m: Marking) -> Bool {
    modify(&successors[m]) { (s) in
      if s != nil {
        return false
      } else {
        s = [:]
        return true
      }
    }

  }

  /// Inserts an edge labeled by `l` between `m0` and and `m1`, returning `nil` if there was no
  /// edge with that label, or the former target if there was.
  ///
  /// If there already exists an edge labeled by `l` going out of `m0` to some marking `m2`, then
  /// this edge is removed before the new one is inserted and the result is `m2`. Otherwise, the
  /// result is `nil`. In both cases, `m1` is added to the graph. In both cases, `m1` is added to
  /// the graph unless it was already present.
  ///
  /// Note that this method will not remove inaccessible markings.
  @discardableResult
  public mutating func updateEdge(
    from m0: Marking, to m1: consuming Marking, labeledBy l: Label
  ) -> Marking? {
    insertMarking(m1)
    return modify(&successors[m0, default: [:]]) { (s) -> Marking? in
      if var m2 = s[l] {
        swap(&m1, &m2)
        return m2
      } else {
        s[l] = m1
        return nil
      }
    }
  }

}
