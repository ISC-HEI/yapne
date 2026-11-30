import Petri
import Testing

@Suite struct MarkingTests {

  @Test func count() {
    #expect(Marking([]).count == 0)
    #expect(Marking([[.unit], [.unit]]).count == 2)
  }

  @Test func isClosed() {
    // [p0: {}]
    #expect(Marking([]).isClosed)
    // [p0: { unit }, p1: { unit }]
    #expect(Marking([[.unit], [.unit]]).isClosed)
    // [p0: { unit }, p1: { λ:Unit.$0 }]
    #expect(Marking([[.unit], [λ(.unit, x(0))]]).isClosed)

    // [p0: { $0 }, p1: { unit }]
    #expect(!Marking([[x(0)], [.unit]]).isClosed)
    // [p0: { unit }, p1: { $0 }]
    #expect(!Marking([[.unit], [x(0)]]).isClosed)
  }

  @Test func read() {
    let m = Marking([[.unit, .boolean(true)], [.unit]])
    #expect(m[0] == [.unit, .boolean(true)])
    #expect(m[1] == [.unit])
  }

  @Test func modify() {
    var m = Marking([[.unit, .boolean(true)], [.unit]])
    m[0] = [.integer(42)]
    #expect(m[0] == [.integer(42)])
    m[1] = [.boolean(false)]
    #expect(m[1] == [.boolean(false)])
  }

  @Test func map() {
    let m = Marking([[.unit], [.boolean(true)]])
    let n = m.map({ (p, x) in x.union(m[(p + 1) & 1]) })
    #expect(n == Marking([.unit, .boolean(true)], [.unit, .boolean(true)]))
  }

}
