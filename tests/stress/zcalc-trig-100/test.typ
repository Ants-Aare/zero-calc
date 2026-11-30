// stress test (compile only, see tests/stress): 100 chained zcalc trig steps
#import "/src/zero-calc.typ" as zcalc
#import "@preview/zero:0.7.1": *
#import "/src/impl.typ" as zimpl
#set page(width: auto, height: auto, margin: .5em)
#let step(x, _) = zcalc.add(zcalc.sin(x), "1.5")
#range(100).fold("0.5+-0.01", step)
