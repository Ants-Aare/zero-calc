// The zero-calc manual: `typst compile --root . docs/manual.typ` (or `make manual`).
#import "@preview/tidy:0.4.3"
#import "@preview/zero:0.7.1"
#import "/src/zero-calc.typ" as zcalc

#let package = toml("/typst.toml").package
#set document(title: "zero-calc manual", author: package.authors.map(a => a.split("<").first().trim()))
#set page(numbering: "1", margin: (x: 2cm, y: 2.5cm))
#set text(size: 10.5pt)
#set heading(numbering: none)
#show link: underline

#align(center)[
  #text(2.4em, weight: "bold")[zero-calc]
  #v(-.5em)
  #text(1.2em)[Version #package.version]
  #v(.3em)
  #eval(package.description, mode: "markup") \
  #link(package.repository)
]

#v(1em)
#outline(depth: 2, indent: auto)
#pagebreak()

= Usage
```typ
#import "@preview/zero:0.7.1": *
#import "@preview/zero-calc:0.7.1" as zcalc
#zcalc.div(zi.m[30+-0.3], zi.s[5+-0.4])
```
All operations are available directly as `zcalc.add`, `zcalc.div`, ... The display
functions, equations and internals are namespaces: `zcalc.display`, `zcalc.equation`
and `zcalc.impl`. Results are zero quantities and can be passed on to further operations.

Everything in this manual can also be printed into your own document with
#raw("#zcalc.help()", lang: "typ"), e.g. #raw("#zcalc.help(\"display.method\")", lang: "typ").

#let scope = dictionary(zero) + (zcalc: zcalc)
#let section(title, namespace, files) = {
  pagebreak(weak: true)
  heading(level: 1, title)
  let module = tidy.parse-module(
    files.map(f => read("/src/" + f)).join("\n"),
    name: namespace,
    scope: scope,
    label-prefix: namespace + ".",
  )
  tidy.show-module(
    module,
    style: tidy.styles.default,
    show-module-name: false,
    show-outline: false,
    first-heading-level: 1,
    sort-functions: false,
  )
}

#section([Operations: `zcalc`], "zcalc", ("zcalc.typ", "help.typ"))
#section([Display: `zcalc.display`], "zcalc.display", ("display.typ",))
#section([Equations: `zcalc.equation`], "zcalc.equation", ("equation.typ",))
