#import "utility.typ"
#import "utility-display.typ" as ud

/// Shows a value like its regular output, allowing you to change the arguments; `show-error: false` hides the uncertainty.
///
/// Without the uncertainty the number is rounded exactly like in the full number.
///
/// ```example
/// #let v = zcalc.div(zi.m("30+-0.3"), zi.s("5.0+-0.4"))
/// #zcalc.display.variable(v) \
/// #zcalc.display.variable(v, show-error: false)
/// ```
/// -> content
#let variable(
  /// The value: a zcalc result, a zero number or quantity, a string, an integer or a float.
  /// -> content | str | int | float
  value,
  /// Show the uncertainty.
  /// -> bool
  show-error: true,
) = ud.variable(value, show-error: show-error)

/// Shows only the uncertainty of a value, rounded exactly like in the full number.
///
/// ```example
/// #zcalc.display.error(zcalc.div(zi.m("30+-0.3"), zi.s("5.0+-0.4")))
/// ```
/// -> content
#let error(
  /// The value whose uncertainty is shown.
  /// -> content | str | int | float
  value,
) = ud.error(value)

/// Shows how a value was calculated, as a math equation with the operands filled in.
///
/// With `show-result: true` the calculation is followed by `= result` and returned
/// as a `math.equation`; with `false` only the calculation is returned, to be
/// used inside your own equation.
///
/// ```example
/// #let v = zcalc.div(zi.m("30+-1.45"), zi.s("5.0+-0.20"))
/// #let v = zcalc.pow(v, 2)
/// #zcalc.display.method(v)
/// ```
/// ```example
/// #let v = zcalc.sqrt(zcalc.div(zi.m("30+-1.45"), zi.s("5.0+-0.20")))
/// #zcalc.display.method(v, depth: 1) \
/// #zcalc.display.method(v, show-error: true, fraction: "inline") \
/// $ #zcalc.display.method(v, show-result: false) + 1 $
/// ```
/// -> content
#let method(
  /// The result of a zcalc operation or an equation from `zcalc.equation.define`.
  /// -> content
  value,
  /// Add `= result` and return an equation, which takes the remaining arguments
  /// of `math.equation` (e.g. `block: true`).
  /// -> bool
  show-result: true,
  /// The symbol between the calculation and the result.
  /// -> symbol | content
  equals: sym.eq,
  /// Show the uncertainty of the operands (and of the result).
  /// -> bool
  show-error: false,
  /// How many operations are expanded; `none` expands all of them.
  /// -> none | int
  depth: none,
  /// Expand everything below the first operation, whatever the `depth`. This is mostly an internal variable.
  /// (variables of an equation stay whole).
  /// -> bool
  frozen: false,
  /// The symbol between factors: `auto` follows zero's `product`,
  /// `none` writes the factors next to each other.
  /// -> auto | none | symbol | content
  product: auto,
  /// How divisions are written: `"fraction"` (stacked) or `"inline"` ($a slash b$).
  /// -> str
  fraction: "fraction",
  /// Show the units of the operands.
  /// -> bool
  show-units: true,
  /// How $e^x$ is written: as a `"power"` or as the `"function"` $exp(x)$.
  /// -> str
  exponential: "power",
  /// Arguments for `math.equation` (only with `show-result: true`), e.g. `block: true`.
  /// -> any
  ..args,
) = {
  value = utility.normalise-quantity(value, allow-special: true)
  let calculation = ud.method-tree(value, ud.method-options(
    show-error,
    depth,
    frozen,
    product,
    fraction,
    show-units,
    exponential,
  ))
  if not show-result {
    if args.named().len() != 0 {
      panic("display.method: " + repr(args.named().keys()) + " only apply with show-result: true")
    }
    return calculation
  }
  math.equation($ #calculation #equals #ud.variable(value, show-error: show-error) $, ..args)
}

/// Shows how the uncertainty of a value was calculated (Gaussian error propagation).
///
/// With `show-result: true` the calculation is followed by `= uncertainty` and
/// returned as a `math.equation`; with `false` only the calculation is returned.
///
/// ```example
/// #let v = zcalc.pow(zcalc.div(zi.m("30+-1.45"), zi.s("5.0+-0.20")), 2)
/// #zcalc.display.error-method(v)
/// ```
/// -> content
#let error-method(
  /// The result of a zcalc operation or an equation from `zcalc.equation.define`.
  /// -> content
  value,
  /// Add `= uncertainty` and return an equation, which takes the remaining
  /// arguments of `math.equation` (e.g. `block: true`).
  /// -> bool
  show-result: true,
  /// The symbol between the calculation and the uncertainty.
  /// -> symbol | content
  equals: sym.eq,
  /// How many operations are expanded; `none` expands all of them.
  /// -> none | int
  depth: none,
  /// Expand everything below the first operation, whatever the `depth`. This is mostly an internal variable.
  /// -> bool
  frozen: false,
  /// The symbol between factors: `auto` follows zero's `product`,
  /// `none` writes the factors next to each other.
  /// -> auto | none | symbol | content
  product: auto,
  /// Show the units of the operands.
  /// -> bool
  show-units: true,
  /// Arguments for `math.equation` (only with `show-result: true`), e.g. `block: true`.
  /// -> any
  ..args,
) = {
  value = utility.normalise-quantity(value, allow-special: true)
  let calculation = ud.error-method-tree(
    value,
    (depth: depth, frozen: frozen, product: product, show-units: show-units, show-error: false),
  )
  if not show-result {
    if args.named().len() != 0 {
      panic("display.error-method: " + repr(args.named().keys()) + " only apply with show-result: true")
    }
    return calculation
  }
  math.equation($ #calculation #equals #ud.error(value) $, ..args)
}
