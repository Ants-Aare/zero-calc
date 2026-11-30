#import "@preview/zero:0.7.1": *
#import "/src/zero-calc.typ" as zcalc
#import "@preview/parsely:0.1.1"
#set page(width: auto, height: auto, margin: .5em)
#set align(center)

#set-unit(fraction: "fraction")
#let m = zi.meter
#let g = zi.gram
#let s = zi.second
#let g-m2-s-2 = zi.declare("g m^2 s^-2")

#zcalc.div(m[30+-0.3], s[5+-0.4])
#pagebreak()
#let value = zcalc.div(m[30+-1.45], s[5.0+-0.20]) // 30 / 5 = 6
#let value = zcalc.pow(value, 2)                  // 6^2 = 36
#zcalc.display.method(value, block: true)
#zcalc.display.error-method(value, block: true)

#pagebreak()
#let kinetic-energy-math = $
  E_"kin" = 1/2 m v^2
$
#kinetic-energy-math
#let kinetic-energy-function = zcalc.equation.define(kinetic-energy-math)
#zcalc.display.method(kinetic-energy-function(m: g[10], v: zcalc.div(m[30], s[5.0])))

#pagebreak()
// Display options
#let value = zcalc.div(m[30+-1.45], s[5.0+-0.20])
#let value = zcalc.sqrt(value, 2)
#zcalc.display.method(value, depth: 1, block: true)
#zcalc.display.method(value, show-error: true, fraction: "inline", block: true)
$ #zcalc.display.method(value, show-result: false) + 1 $

#pagebreak()
// Units
#zcalc.display.method(zcalc.convert-units(zi.km-h("3.6"), zi.declare("m/s")), block: true)
#zcalc.display.method(zcalc.convert-units(zi.km("1.5"), zi.m), block: true)
#zcalc.to-float(zi.km("1.5"), unit: zi.m)

