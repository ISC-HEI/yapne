import Petri
import Testing

@Suite struct TypingTests {

  @Test func application() {
    // λ:Unit.$0 unit
    let e = Term.application(.abstraction(.unit, .variable(0)), .unit)
    #expect(e.type() == .some(.unit))
  }

  @Test func occursCheck() {
    let t0 = UnificationVariable.unbound(0)
    let t1 = UnificationVariable.unbound(1)

    #expect(!Type.unit.contains(t0))
    #expect(!Type.boolean.contains(t0))
    #expect(!Type.integer.contains(t0))
    #expect(!Type.unification(t1).contains(t0))
    #expect(!Type.arrow(.unit, .unit).contains(t0))

    #expect(Type.unification(t0).contains(t0))
    #expect(Type.arrow(.unification(t0), .unit).contains(t0))
    #expect(Type.arrow(.unit, .unification(t0)).contains(t0))
  }

  @Test func constraintUnsat() {
    // $0 $0
    let e = Term.application(.variable(0), .variable(0))
    let g = TypingEnvironment().appending(.unification(.bound(0)))
    var s = ConstraintSet()
    #expect(e.type(in: g, accumulatingConstraintsInto: &s) == nil)
  }

  @Test func constraint() throws {
    let e = Term.application(.abstraction(.unit, .integer(42)), .variable(0))
    let g = TypingEnvironment().appending(.unification(.bound(0)))
    var s = ConstraintSet()

    let t = try #require(e.type(in: g, accumulatingConstraintsInto: &s))
    #expect(t == .integer)
    #expect(s[.bound(0)] == .unit)
  }

}
