@testable import Petri
import Testing

@Suite struct BuiltinTests {

  @Test func ineg() {
    #expect(Builtin.ineg.apply(.integer(2)) == .integer(-2))
    #expect(Builtin.ineg.apply(.integer(-2)) == .integer(2))
    #expect(Builtin.ineg.apply(.integer(Int.min)) == nil)
  }

  @Test func iadd() {
    #expect(Builtin.iadd.apply(.integer(2), .integer(3)) == .integer(5))
    #expect(Builtin.iadd.apply(.integer(Int.max), .integer(1)) == nil)
  }

  @Test func isub() {
    #expect(Builtin.isub.apply(.integer(2), .integer(3)) == .integer(-1))
    #expect(Builtin.isub.apply(.integer(Int.min), .integer(1)) == nil)
  }

  @Test func imul() {
    #expect(Builtin.imul.apply(.integer(2), .integer(3)) == .integer(6))
    #expect(Builtin.imul.apply(.integer(Int.min), .integer(2)) == nil)
  }

  @Test func idiv() {
    #expect(Builtin.idiv.apply(.integer(6), .integer(3)) == .integer(2))
    #expect(Builtin.idiv.apply(.integer(6), .integer(0)) == nil)
  }

  @Test func imod() {
    #expect(Builtin.imod.apply(.integer(6), .integer(4)) == .integer(2))
    #expect(Builtin.imod.apply(.integer(6), .integer(0)) == nil)
  }

  @Test func icmp() {
    #expect(Builtin.icmp(.eq).apply(.integer(6), .integer(6)) == .boolean(true))
    #expect(Builtin.icmp(.eq).apply(.integer(6), .integer(2)) == .boolean(false))

    #expect(Builtin.icmp(.ne).apply(.integer(6), .integer(6)) == .boolean(false))
    #expect(Builtin.icmp(.ne).apply(.integer(6), .integer(2)) == .boolean(true))

    #expect(Builtin.icmp(.gt).apply(.integer(6), .integer(6)) == .boolean(false))
    #expect(Builtin.icmp(.gt).apply(.integer(6), .integer(2)) == .boolean(true))
    #expect(Builtin.icmp(.gt).apply(.integer(2), .integer(6)) == .boolean(false))

    #expect(Builtin.icmp(.ge).apply(.integer(6), .integer(6)) == .boolean(true))
    #expect(Builtin.icmp(.ge).apply(.integer(6), .integer(2)) == .boolean(true))
    #expect(Builtin.icmp(.ge).apply(.integer(2), .integer(6)) == .boolean(false))

    #expect(Builtin.icmp(.lt).apply(.integer(6), .integer(6)) == .boolean(false))
    #expect(Builtin.icmp(.lt).apply(.integer(2), .integer(6)) == .boolean(true))
    #expect(Builtin.icmp(.lt).apply(.integer(6), .integer(2)) == .boolean(false))

    #expect(Builtin.icmp(.le).apply(.integer(6), .integer(6)) == .boolean(true))
    #expect(Builtin.icmp(.le).apply(.integer(2), .integer(6)) == .boolean(true))
    #expect(Builtin.icmp(.le).apply(.integer(6), .integer(2)) == .boolean(false))
  }

  @Test func bnot() {
    #expect(Builtin.bnot.apply(.boolean(true)) == .boolean(false))
    #expect(Builtin.bnot.apply(.boolean(false)) == .boolean(true))
  }

  @Test func band() {
    #expect(Builtin.band.apply(.boolean(true), .boolean(true)) == .boolean(true))
    #expect(Builtin.band.apply(.boolean(true), .boolean(false)) == .boolean(false))
    #expect(Builtin.band.apply(.boolean(false), .boolean(true)) == .boolean(false))
    #expect(Builtin.band.apply(.boolean(false), .boolean(false)) == .boolean(false))
  }

  @Test func bor() {
    #expect(Builtin.bor.apply(.boolean(true), .boolean(true)) == .boolean(true))
    #expect(Builtin.bor.apply(.boolean(true), .boolean(false)) == .boolean(true))
    #expect(Builtin.bor.apply(.boolean(false), .boolean(true)) == .boolean(true))
    #expect(Builtin.bor.apply(.boolean(false), .boolean(false)) == .boolean(false))
  }

  @Test func bcmp() {
    #expect(Builtin.bcmp(.eq).apply(.boolean(true), .boolean(true)) == .boolean(true))
    #expect(Builtin.bcmp(.eq).apply(.boolean(true), .boolean(false)) == .boolean(false))

    #expect(Builtin.bcmp(.ne).apply(.boolean(true), .boolean(true)) == .boolean(false))
    #expect(Builtin.bcmp(.ne).apply(.boolean(true), .boolean(false)) == .boolean(true))
  }

}
