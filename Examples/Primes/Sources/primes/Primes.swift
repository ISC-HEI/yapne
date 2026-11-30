import ArgumentParser
import Petri

@main struct Primes: ParsableCommand {

  @Argument(help: "The upper bound of the primes being searched.")
  var upperBound: Int

  @Flag(help: "Print verbose output")
  var verbose: Bool = false

  func run() throws {
    var model = PetriNet(placeCount: 1, transitionCount: 1)

    // [t0] ? ($1 % $0) == 0
    // (p0) -{ $0, $1 }-> [t0] -{ $0 }-> (p0)
    model.modify(transition: 0) { (t0) in
      t0[0] = .init(
        consumed: [.variable(0), .variable(1)],
        produced: [.variable(0)])
      t0.guard = .init([
        .builtin(.icmp(.eq))(.builtin(.imod)(.variable(1))(.variable(0)))(.integer(0))
      ])
    }

    var m = Marking([Multiset((2 ..< upperBound).map(Term.integer(_:)))])
    var x = model.fire(0, from: m)
    while let n = x.next() {
      if verbose { print("took \(n.binding[1]!)") }
      m = n.marking
      x = model.fire(0, from: n.marking)
    }

    print(SortedSet(m[0].map(\.i)))
  }

}

extension Term {

  fileprivate var i: Int {
    guard case .integer(let v) = self else { fatalError() }
    return v
  }

}