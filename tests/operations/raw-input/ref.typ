// Zero numbers and quantities made from a number keep it in `raw`, which as-float
// prefers over the digits in `info`. Every operation must give the same result as
// for the same quantity written as a string: ref.typ is this file with
// zi.m("5") instead of zi.m(5). `check` also pins the value.
#import "/src/zero-calc.typ" as zcalc
#import "@preview/zero:0.7.1": *
#import "/tests/helpers.typ": cases
#set page(width: auto, height: auto, margin: .5em)

#cases(
  // 1: add
  zcalc.add(zi.m("5"), zi.m("3")),
  // 2: add with a negative summand
  zcalc.add(zi.m("-5"), zi.m("3")),
  // 3: sub: zcalc.sub(zi.m(5), zi.m(3)) is 2, not 8
  zcalc.sub(zi.m("5"), zi.m("3")),
  // 4: sub with several subtrahends
  zcalc.sub(zi.m("5"), zi.m("3"), zi.m("1")),
  // 5: sub of a negative number
  zcalc.sub(zi.m("5"), zi.m("-3")),
  // 6: sub from a negative number
  zcalc.sub(zi.m("-5"), zi.m("3")),
  // 7: sub with floats
  zcalc.sub(zi.m("5.5"), zi.m("2.25")),
  // 8: sub mixed with a string quantity
  zcalc.sub(zi.m("5"), zi.m("3.0+-0.1")),
  // 9: sub of a sub
  zcalc.sub(zi.m("10"), zcalc.sub(zi.m("5"), zi.m("3"))),
  // 10: sub of a constant
  zcalc.sub(zi.m("5"), zcalc.const(zi.m("3"))),
  // 11: sub with convert-si
  zcalc.sub(zi.km("5"), zi.m("300"), convert-si: true),
  // 12: neg
  zcalc.neg(zi.m("5")),
  // 13: neg of a negative number
  zcalc.neg(zi.m("-5")),
  // 14: abs
  zcalc.abs(zi.m("-5")),
  // 15: mul
  zcalc.mul(zi.m("5"), zi.m("3")),
  // 16: mul beyond the integer range
  zcalc.mul(zi.m("100000"), zi.m("100000"), zi.m("100000"), zi.m("100000")),
  // 17: div
  zcalc.div(zi.m("6"), zi.s("4")),
  // 18: div of a negative number
  zcalc.div(zi.m("-6"), zi.s("4")),
  // 19: pow
  zcalc.pow(zi.m("3"), num("2")),
  // 20: pow beyond the integer range
  zcalc.pow(zi.m("100000"), num("4")),
  // 21: pow of a negative base
  zcalc.pow(num("-2"), num("3")),
  // 22: exp
  zcalc.exp(num("2")),
  // 23: root
  zcalc.root(num("27"), num("3")),
  // 24: sqrt
  zcalc.sqrt(zi.declare("m^2")("16")),
  // 25: log
  zcalc.log(num("100"), num("10")),
  // 26: ln
  zcalc.ln(num("2")),
  // 27: sin
  zcalc.sin(zi.degree("30")),
  // 28: cos
  zcalc.cos(zi.degree("60")),
  // 29: tan
  zcalc.tan(zi.degree("45")),
  // 30: asin
  zcalc.asin(num("0.5")),
  // 31: acos
  zcalc.acos(num("0.5")),
  // 32: atan
  zcalc.atan(num("1")),
  // 33: convert-units
  zcalc.convert-units(zi.km("5"), zi.m),
  // 34: convert-units-to-si
  zcalc.convert-units-to-si(zi.km("5")),
  // 35: const
  zcalc.const(zi.m("5")),
  // 36: equation with a difference
  zcalc.equation.define($a - b$)(a: zi.m("5"), b: zi.m("3")),
  // 37: equation with a negation
  zcalc.equation.define($-a + b$)(a: zi.m("5"), b: zi.m("3")),
  // 38: display.method shows the operands of a sub unchanged
  zcalc.display.method(zcalc.sub(zi.m("5"), zi.m("3"), zi.m("1"))),
  // 39: display.method of a negation
  zcalc.display.method(zcalc.neg(zcalc.sub(zi.m("5"), zi.m("3")))),
  // 40: display.error-method of a sub
  zcalc.display.error-method(zcalc.sub(zi.m("5"), zi.m("3.0+-0.1"))),
  // 41: display.variable
  zcalc.display.variable(zcalc.sub(zi.m("5"), zi.m("3"))),
  // 42: to-float
  [#zcalc.to-float(zcalc.sub(zi.m("5"), zi.m("3")))],
  // 43: to-float of a quantity in another unit
  [#zcalc.to-float(zi.km("5"), unit: zi.m)],
)
