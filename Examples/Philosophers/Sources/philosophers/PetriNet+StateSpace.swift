import Petri

extension PetriNet {

  /// Returns the markings reachable from `m` with at most `fuel` transition firings.
  func states(from m: Marking, maxDepth fuel: consuming Int) -> StateSpace {
    var result = StateSpace()
    var work = [m]

    while fuel > 0 {
      var next: [Marking] = []
      for w in work {
        for t in transitions {
          for r in fire(t, from: w) {
            if result.insertMarking(r.marking) { next.append(r.marking) }
            result.updateEdge(
              from: m, to: r.marking, labeledBy: .init(transition: t, binding: r.binding))
          }
        }
      }
      swap(&next, &work)
      fuel -= 1
    }

    return result
  }

}