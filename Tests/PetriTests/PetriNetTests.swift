import Petri
import Testing

@Suite struct PetriNetTests {

  @Test func places() {
    #expect(PetriNet(placeCount: 4, transitionCount: 2).places == 0 ..< 4)
  }

  @Test func transitions() {
    #expect(PetriNet(placeCount: 4, transitionCount: 2).transitions == 0 ..< 2)
  }

  @Test func wellFormed() {
    // (p0) -{ $0 }-> [t0]
    // (p1) -{ $1 }-> [t0] -{ $0 $1 }-> (p1)
    var n0 = PetriNet(placeCount: 2, transitionCount: 1)
    n0.modify(transition: 0) { (t0) in
      t0[0] = .init(consumed: [x(0)])
      t0[1] = .init(consumed: [x(1)], produced: [x(0)(x(1))])
    }
    #expect(n0.diagnostics().isEmpty)
  }

  @Test func illFormed() {
    // [t0] -{ $0 }-> (p0)
    var n0 = PetriNet(placeCount: 1, transitionCount: 1)
    n0.modify(transition: 0) { (t0) in
      t0[0] = .init(consumed: [], produced: [x(0)])
    }
    let d0 = n0.diagnostics()
    #expect(d0.count == 1)
    #expect(d0.contains(where: { (d) in d == .typeError }))

    // (p0) -{ (1 2) }-> [t0]
    var n1 = PetriNet(placeCount: 1, transitionCount: 1)
    n1.modify(transition: 0) { (t0) in
      t0[0] = .init(consumed: [.application(.integer(1), .integer(2))])
    }
    let d1 = n1.diagnostics()
    #expect(d1.count == 1)
    #expect(d1.contains(where: { (d) in d == .typeError }))
  }

  @Test func fire0() {
    // (p0) -{ 1, $0 }-> [t0] -{ $0 }-> (p0)
    // (p1) -{ $0 }-> [t0]
    var model = PetriNet(placeCount: 2, transitionCount: 1)
    model.modify(transition: 0) { (t0) in
      t0[0] = .init(consumed: [.integer(1), x(0)], produced: [x(0)])
      t0[1] = .init(consumed: [x(0)])
    }

    // m0 = [p0: { 1, 2, true, false }, p1: { 2, false }]
    let m0 = Marking(
      [.integer(1), .integer(2), .boolean(true), .boolean(false)],
      [.integer(2), .boolean(false)])

    var all = model.fire(0, from: m0)
    let expected = all.take(2)
    #expect(expected.count == 2)
    #expect(all.next() == nil)

    // m0 -{ t1/[$0:2] }-> m1
    let m1 = m0
      .taking([.integer(1)], from: 0)
      .taking([.integer(2)], from: 1)
    #expect(expected.contains { (s) in (s.binding[0] == .integer(2)) && (s.marking == m1) })

    // m0 -{ t1/[$0:false] }-> m2
    let m2 = m0
      .taking([.integer(1)], from: 0)
      .taking([.boolean(false)], from: 1)
    #expect(expected.contains { (s) in (s.binding[0] == .boolean(false)) && (s.marking == m2) })
  }

  @Test func fire1() {
    // (p0) -{ $0 }-> [t0] -{ ($0 unit) }-> (p0)
    var model = PetriNet(placeCount: 1, transitionCount: 1)
    model.modify(transition: 0) { (t0) in
      t0[0] = .init(consumed: [x(0)], produced: [x(0)(.unit)])
    }

    // m0 = [p0: { λ:Unit.$0, λ:Unit.2, λ:Int.$0 }]
    let e0 = λ(.unit, x(0))
    let e1 = λ(.unit, .integer(2))
    let e2 = λ(.integer, x(0))
    let m0 = Marking([e0, e1, e2])

    var all = model.fire(0, from: m0)
    let expected = all.take(2)
    #expect(expected.count == 2)
    #expect(all.next() == nil)

    #expect(expected.contains(where: { (s) in s.marking[0] == [.unit, e1, e2] }))
    #expect(expected.contains(where: { (s) in s.marking[0] == [e0, .integer(2), e2] }))
  }

  @Test func fire2() {
    // (p0) -{ $0 }-> [t0]
    // (p1) -{ $1 }-> [t0] -{ ($0 $1) }-> (p1)
    var model = PetriNet(placeCount: 2, transitionCount: 1)
    model.modify(transition: 0) { (t0) in
      t0[0] = .init(consumed: [x(0)])
      t0[1] = .init(consumed: [x(1)], produced: [x(0)(x(1))])
    }

    // m0 = [p0: { λ:Unit.$0, λ:Int.$0 }, p1: { unit, true }]
    let e0 = λ(.unit, x(0))
    let e1 = λ(.integer, x(0))
    let m0 = Marking([e0, e1], [.unit, .boolean(true)])

    var all = model.fire(0, from: m0)
    let expected = all.take(1)
    #expect(all.next() == nil)

    #expect(expected.count == 1)
    #expect(expected.contains(where: { (s) in s.marking[0] == [e1] && s.marking[1] == m0[1] }))
  }

  @Test func fire3() {
    // (p0) -{ #foo($0) }-> [t0]
    // (p1) -{ #bar($0) }-> [t0]
    var model = PetriNet(placeCount: 2, transitionCount: 1)
    model.modify(transition: 0) { (t0) in
      t0[0] = .init(consumed: [.datum("foo", [x(0)])])
      t0[1] = .init(consumed: [.datum("bar", [x(0)])])
    }

    // m0 = [p0: { #foo(0), #foo(1) }, p1: { #bar(1), #bar(2) }]
    let e0 = Term.datum("foo", [.integer(0)])
    let e1 = Term.datum("foo", [.integer(1)])
    let e2 = Term.datum("bar", [.integer(1)])
    let e3 = Term.datum("bar", [.integer(2)])
    let m0 = Marking([e0, e1], [e2, e3])

    var all = model.fire(0, from: m0)
    let expected = all.take(1)
    #expect(all.next() == nil)

    #expect(expected.count == 1)
    #expect(expected.contains(where: { (s) in s.marking[0] == [e0] && s.marking[1] == [e3] }))
  }

  @Test func fire4() {
    let f = λ(
      .arrow(.boolean, .arrow(.boolean, .boolean)),
      x(0)(.boolean(true))(.boolean(false)))

    // [t0] ? λ:(Bool -> (Bool -> Bool)).(($0 true) false)
    // (p0) -{ $0 }-> [t0]
    var model = PetriNet(placeCount: 1, transitionCount: 1)
    model.modify(transition: 0) { (t0) in
      t0.guard = .init([f(x(0))])
      t0[0] = .init(consumed: [x(0)])
    }

    // m0 = [p0: { λ:Bool.λ:Bool:$0, λ:Bool.λ:Bool.$1 }]
    let e0 = λ(.boolean, λ(.boolean, x(0)))
    let e1 = λ(.boolean, λ(.boolean, x(1)))
    let m0 = Marking([e0, e1])

    var all = model.fire(0, from: m0)
    let expected = all.take(1)
    #expect(all.next() == nil)

    #expect(expected.count == 1)
    #expect(expected.contains(where: { (s) in s.marking[0] == [e0] }))
  }

  @Test func philosophers() {
    let philosopherCount = 5

    func incremented(_ x: Term) -> Term {
      let a = Term.builtin(.iadd)(x)(.integer(1))
      let b = Term.builtin(.imod)(a)(.integer(philosopherCount))
      return b
    }

    // (p0) -{ #ph($0) }-> [t0]
    // (p1) -{ #fk($0), #fk((#0 + 1) % n) }-> [t0] -{ #fk($0) }-> (p2)
    var model = PetriNet(placeCount: 3, transitionCount: 1)
    model.modify(transition: 0) { (t0) in
      t0[0] = .init(consumed: [.datum("ph", [x(0)])])
      t0[1] = .init(consumed: [.datum("fk", [x(0)]), .datum("fk", [incremented(x(0))])])
      t0[2] = .init(produced: [.datum("ph", [x(0)])])
    }

    // m0 = [p0: { #ph(0), ..., #ph(n - 1) }, p1: { #fk(0), ..., #fk(n - 1) }, p2: {}]
    let m0 = Marking([
      Multiset((0 ..< philosopherCount).map({ (i) in .datum("ph", [.integer(i)]) })),
      Multiset((0 ..< philosopherCount).map({ (i) in .datum("fk", [.integer(i)]) })),
      []
    ])

    var all = model.fire(0, from: m0)
    let expected = all.take(philosopherCount)
    #expect(all.next() == nil)

    #expect(expected.count == philosopherCount)
    for i in 0 ..< philosopherCount {
      #expect(expected.contains(where: { (s) in s.marking[2] == [.datum("ph", [.integer(i)])] }))
    }
  }

}
