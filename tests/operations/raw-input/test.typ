// Zero numbers and quantities made from a number keep it in `raw`, which as-float
// prefers over the digits in `info`. Every operation must give the same result as
// for the same quantity written as a string: ref.typ is this file with
// zi.m("5") instead of zi.m(5). `check` also pins the value.
#import "/src/zero-calc.typ" as zcalc
#import "@preview/zero:0.7.1": *
#import "/tests/helpers.typ": cases, check
#set page(width: auto, height: auto, margin: .5em)

#cases(
  // 1: add
  check(zcalc.add(zi.m(5), zi.m(3)), float: 8),
  // 2: add with a negative summand
  check(zcalc.add(zi.m(-5), zi.m(3)), float: -2),
  // 3: sub: zcalc.sub(zi.m(5), zi.m(3)) is 2, not 8
  check(zcalc.sub(zi.m(5), zi.m(3)), float: 2),
  // 4: sub with several subtrahends
  check(zcalc.sub(zi.m(5), zi.m(3), zi.m(1)), float: 1),
  // 5: sub of a negative number
  check(zcalc.sub(zi.m(5), zi.m(-3)), float: 8),
  // 6: sub from a negative number
  check(zcalc.sub(zi.m(-5), zi.m(3)), float: -8),
  // 7: sub with floats
  check(zcalc.sub(zi.m(5.5), zi.m(2.25)), float: 3.25),
  // 8: sub mixed with a string quantity
  check(zcalc.sub(zi.m(5), zi.m("3.0+-0.1")), float: 2),
  // 9: sub of a sub
  check(zcalc.sub(zi.m(10), zcalc.sub(zi.m(5), zi.m(3))), float: 8),
  // 10: sub of a constant
  check(zcalc.sub(zi.m(5), zcalc.const(zi.m(3))), float: 2),
  // 11: sub with convert-si
  check(zcalc.sub(zi.km(5), zi.m(300), convert-si: true), float: 4700),
  // 12: neg
  check(zcalc.neg(zi.m(5)), float: -5),
  // 13: neg of a negative number
  check(zcalc.neg(zi.m(-5)), float: 5),
  // 14: abs
  check(zcalc.abs(zi.m(-5)), float: 5),
  // 15: mul
  check(zcalc.mul(zi.m(5), zi.m(3)), float: 15),
  // 16: mul beyond the integer range
  check(zcalc.mul(zi.m(100000), zi.m(100000), zi.m(100000), zi.m(100000)), float: 1e20),
  // 17: div
  check(zcalc.div(zi.m(6), zi.s(4)), float: 1.5),
  // 18: div of a negative number
  check(zcalc.div(zi.m(-6), zi.s(4)), float: -1.5),
  // 19: pow
  check(zcalc.pow(zi.m(3), num(2)), float: 9),
  // 20: pow beyond the integer range
  check(zcalc.pow(zi.m(100000), num(4)), float: 1e20),
  // 21: pow of a negative base
  check(zcalc.pow(num(-2), num(3)), float: -8),
  // 22: exp
  check(zcalc.exp(num(2)), float: calc.exp(2)),
  // 23: root
  check(zcalc.root(num(27), num(3)), float: 3),
  // 24: sqrt
  check(zcalc.sqrt(zi.declare("m^2")(16)), float: 4),
  // 25: log
  check(zcalc.log(num(100), num(10)), float: 2),
  // 26: ln
  check(zcalc.ln(num(2)), float: calc.ln(2)),
  // 27: sin
  check(zcalc.sin(zi.degree(30)), float: 0.5),
  // 28: cos
  check(zcalc.cos(zi.degree(60)), float: 0.5),
  // 29: tan
  check(zcalc.tan(zi.degree(45)), float: 1),
  // 30: asin
  check(zcalc.asin(num(0.5)), float: 30),
  // 31: acos
  check(zcalc.acos(num(0.5)), float: 60),
  // 32: atan
  check(zcalc.atan(num(1)), float: 45),
  // 33: convert-units
  check(zcalc.convert-units(zi.km(5), zi.m), float: 5000),
  // 34: convert-units-to-si
  check(zcalc.convert-units-to-si(zi.km(5)), float: 5000),
  // 35: const
  check(zcalc.const(zi.m(5)), float: 5),
  // 36: equation with a difference
  check(zcalc.equation.define($a - b$)(a: zi.m(5), b: zi.m(3)), float: 2),
  // 37: equation with a negation
  check(zcalc.equation.define($-a + b$)(a: zi.m(5), b: zi.m(3)), float: -2),
  // 38: display.method shows the operands of a sub unchanged
  zcalc.display.method(zcalc.sub(zi.m(5), zi.m(3), zi.m(1))),
  // 39: display.method of a negation
  zcalc.display.method(zcalc.neg(zcalc.sub(zi.m(5), zi.m(3)))),
  // 40: display.error-method of a sub
  zcalc.display.error-method(zcalc.sub(zi.m(5), zi.m("3.0+-0.1"))),
  // 41: display.variable
  zcalc.display.variable(zcalc.sub(zi.m(5), zi.m(3))),
  // 42: to-float
  [#zcalc.to-float(zcalc.sub(zi.m(5), zi.m(3)))],
  // 43: to-float of a quantity in another unit
  [#zcalc.to-float(zi.km(5), unit: zi.m)],
)

// the results are floats, also for integer input
#assert.eq(type(zcalc.to-float(zcalc.sub(zi.m(5), zi.m(3)))), float)
#assert.eq(type(zcalc.impl.utility.as-float(zcalc.impl.utility.normalise-quantity(zi.m(5)))), float)
