import ArgumentParser
import Petri

@main struct Philosophers: AsyncParsableCommand {

  @Argument(help: "The number of philosophers.")
  var philosopherCount: Int

  @Flag(name: .shortAndLong, help: "Print verbose output")
  var verbose: Bool = false

  @Option(name: .shortAndLong, help: "The depth of the state space to compute")
  var depth: Int = 1

  func run() async throws {
    // Places:                Transitions:
    // -------                ------------
    // p0 : think             t0 : look for forks
    // p1 : wait for left     t1 : take left
    // p2 : took left         t2 : take right
    // p3 : wait for right    t3 : to eat
    // p4 : took right        t4 : to think
    // p5 : eat
    var model = PetriNet(placeCount: 7, transitionCount: 5)

    // (p0) -{ #ph($0) }-> [t0]
    // [t0] -{ #ph($0) }-> (p1)
    // [t0] -{ #ph($0) }-> (p3)
    model.modify(transition: 0) { (t0) in
      t0[0] = .init(consumed: [ph(x(0))])
      t0[1] = .init(produced: [ph(x(0))])
      t0[3] = .init(produced: [ph(x(0))])
    }

    // (p1) -{ #ph($0) }-> [t1]
    // (p6) -{ #fk($0) }-> [t1]
    // [t1] -{ #ph($0) }-> (p2)
    model.modify(transition: 1) { (t1) in
      t1[1] = .init(consumed: [ph(x(0))])
      t1[6] = .init(consumed: [fk(x(0))])
      t1[2] = .init(produced: [ph(x(0))])
    }

    // (p3) -{ #ph($0) }-> [t2]
    // (p6) -{ #fk(($0 + 1) % n) }-> [t2]
    // [t2] -{ #ph($0) }-> (p4)
    model.modify(transition: 2) { (t2) in
      t2[3] = .init(consumed: [ph(x(0))])
      t2[6] = .init(consumed: [fk(incremented(x(0)))])
      t2[4] = .init(produced: [ph(x(0))])
    }

    // (p2) -{ #ph($0) }-> [t3]
    // (p4) -{ #ph($0) }-> [t3]
    // [t3] -{ #ph($0) }-> (p5)
    model.modify(transition: 3) { (t3) in
      t3[1] = .init(consumed: [ph(x(0))])
      t3[6] = .init(consumed: [fk(x(0))])
      t3[2] = .init(produced: [ph(x(0))])
    }

    // (p5) -{ #ph($0) }-> [t4]
    // [t4] -{ #ph($0) }-> (p0)
    // [t4] -{ #fk($0), #fk(($0 + 1) % n) }-> (p6)
    model.modify(transition: 4) { (t4) in
      t4[5] = .init(consumed: [ph(x(0))])
      t4[0] = .init(produced: [ph(x(0))])
      t4[6] = .init(produced: [fk(x(0)), fk(incremented(x(0)))])
    }

    // m = [p0: { #ph(0), ..., #ph(n - 1) }, p6: { #fk(0), ..., #fk(n - 1) }]
    var m = Marking(Array(repeating: Multiset(), count: 7))
    m[0] = .init((0 ..< philosopherCount).map(ph(_:)))
    m[6] = .init((0 ..< philosopherCount).map(fk(_:)))

    log("initial marking: \(m)")

    log("computing the state space (max depth: \(depth))...")
    var states = StateSpace()
    let clock = ContinuousClock()
    let elapsed = clock.measure {
      states = model.states(from: m, maxDepth: depth)
    }

    print("size of the state space: \(states.markings.count)")
    print("computed in \(elapsed)")
  }

  /// Returns the expression of `x` plus 1 modulo the number of philosophers.
  func incremented(_ x: Term) -> Term {
    let a = Term.builtin(.iadd)(x)(.integer(1))
    let b = Term.builtin(.imod)(a)(.integer(philosopherCount))
    return b
  }

  /// Returns a variable with the given index.
  func x(_ i: Int) -> Term {
    .variable(.init(rawValue: i))
  }

  /// Returns the philosopher identified by the value of `i`.
  func ph(_ i: Term) -> Term {
    .datum("ph", [i])
  }

  /// Returns the philosopher identified by `i`.
  func ph(_ i: Int) -> Term {
    ph(.integer(i))
  }

  /// Returns the fork identified by the value of `i`.
  func fk(_ i: Term) -> Term {
    .datum("fk", [i])
  }

  /// Returns the fork identified by `i`.
  func fk(_ i: Int) -> Term {
    fk(.integer(i))
  }

  /// Writes `message` to the standard output iff `verbose` is `true`.
  func log(_ message: String) {
    if verbose { print(message) }
  }

}
