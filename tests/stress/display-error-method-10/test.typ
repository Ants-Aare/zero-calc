// stress test (compile only, see tests/stress): error-method of 10 nested add+mul steps
#import "/src/zero-calc.typ" as zcalc
#import "@preview/zero:0.7.1": *
#import "/src/impl.typ" as zimpl
#set page(width: auto, height: auto, margin: .5em)
#let step(x, _) = zcalc.mul(zcalc.add(x, "2.0+-0.1"), "1.5+-0.1")
#let v = range(10).fold("1.5+-0.1", step)
#zcalc.display.error-method(v)
