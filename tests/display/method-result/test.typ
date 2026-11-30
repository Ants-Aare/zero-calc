// zcalc.display.method (show-result: true, the default): `calculation = result` as one equation.
#import "/src/zero-calc.typ" as zcalc
#import "@preview/zero:0.7.1": *
#import "/tests/helpers.typ": cases, check
#set page(width: auto, height: auto, margin: .5em)

#cases(
  // 1: add
  zcalc.display.method(zcalc.add("1.5", "2.25")),
  // 2: with uncertainty (default hides it)
  zcalc.display.method(zcalc.add("1.5+-0.1", "2.5+-0.1")),
  // 3: show-error: true
  zcalc.display.method(zcalc.add("1.5+-0.1", "2.5+-0.1"), show-error: true),
  // 4: quantities
  zcalc.display.method(zcalc.div(zi.m("30+-0.3"), zi.s("5+-0.4"))),
  // 5: README example
  zcalc.display.method(zcalc.pow(zcalc.div(zi.m("30+-1.45"), zi.s("5.0+-0.20")), 2)),
  // 6: conversion
  zcalc.display.method(zcalc.convert-units-to-si(zi.km("1.5"))),
  // 7: conversion with a compound unit
  zcalc.display.method(zcalc.convert-units-to-si(zi.km-h("3.6"))),
  // 8: method with show-result of neg
  zcalc.display.method(zcalc.neg("5.0")),
)
