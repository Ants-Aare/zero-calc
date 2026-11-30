// zcalc.display.error-method (show-result: true, the default): `error calculation = error` as one equation.
#import "/src/zero-calc.typ" as zcalc
#import "@preview/zero:0.7.1": *
#import "/tests/helpers.typ": cases, check
#set page(width: auto, height: auto, margin: .5em)

#cases(
  // 1: add
  zcalc.display.error-method(zcalc.add("1.5+-0.1", "2.5+-0.2")),
  // 2: mul
  zcalc.display.error-method(zcalc.mul("2.0+-0.1", "3.0+-0.1")),
  // 3: quantity
  zcalc.display.error-method(zcalc.div(zi.m("30+-0.3"), zi.s("5+-0.4"))),
  // 4: error-method-result of sub
  zcalc.display.error-method(zcalc.sub("5.0+-0.1", "2.0+-0.2")),
)
