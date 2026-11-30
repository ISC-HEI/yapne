import Petri
import Testing

@Suite struct TermTests {

  @Test func variables() {
    // Literals are closed.
    #expect(Term.unit.variables.isEmpty)
    #expect(Term.boolean(true).variables.isEmpty)
    #expect(Term.integer(0).variables.isEmpty)

    // A closed term.
    #expect(λ(.unit, x(0))(.unit).variables.isEmpty)

    // A single variable.
    #expect(x(0).variables == [0])

    // An open term.
    #expect(λ(.arrow(.unit, .unit), x(0)(x(1))).variables == [1])
  }

  @Test func minimize() {
    // λ:Unit.$1 unit => $1
    let e0 = λ(.unit, x(1))(.unit)
    #expect(e0.minimized() == x(1))

    // λ:Unit.λ:Unit.$1 unit => λ:Unit.unit
    let e1 = λ(.unit, λ(.unit, x(1)))(.unit)
    #expect(e1.minimized() == λ(.unit, .unit))

    // λ:Unit.#foo($0, $1) unit => #foo(unit, $1)
    let e2 = λ(.unit, .datum("foo", [x(0), x(1)]))(.unit)
    #expect(e2.minimized() == .datum("foo", [.unit, x(1)]))

    // $0 (λ:Unit.$0 unit) => $0 unit
    let e3 = x(0)(λ(.unit, x(0))(.unit))
    #expect(e3.minimized() == x(0)(.unit))
  }

  @Test func partial() {
    let e0 = Term.builtin(.iadd)(.integer(1))
    #expect(e0.reduced() == .partial(.iadd, .integer(1)))
    #expect(e0.minimized() == .partial(.iadd, .integer(1)))

    let e1 = Term.builtin(.iadd)(x(0))
    #expect(e1.reduced() == .partial(.iadd, x(0)))
    #expect(e1.minimized() == .partial(.iadd, x(0)))
  }

  @Test func unary() {
    let e0 = Term.builtin(.ineg)(.integer(1))
    #expect(e0.reduced() == .integer(-1))
    #expect(e0.minimized() == .integer(-1))
  }

  @Test func binary() {
    let e0 = Term.builtin(.iadd)(.integer(1))(.integer(2))
    #expect(e0.reduced() == .integer(3))
    #expect(e0.minimized() == .integer(3))
  }

}
