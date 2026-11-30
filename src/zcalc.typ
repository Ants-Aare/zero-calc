#import "operations.typ"
#import "utility.typ"
#import "utility-display.typ"

/// Marks a value as a constant: it is exact and never limits the precision of a result.
///
/// Use it for numbers that are exact by definition (conversion factors, counts,
/// physical constants you want to treat as exact). Constants keep their unit.
///
/// ```example
/// #let avogadro = zcalc.const(num("6.02214076e23"))
/// #zcalc.mul(avogadro, "2.000")
/// ```
/// -> content
#let const(
  /// The value: a zero number or quantity, a string like `"9.81"`, an integer or a float.
  /// -> content | str | int | float
  value,
) = {
  let result = utility.normalise-constant(value)
  utility-display.display-info(result)
}

/// The constant $pi$, exact (never limits the precision).
///
/// ```example
/// #zcalc.mul(zcalc.pi, "2.00")
/// ```
/// -> content
#let pi = const(calc.pi)
/// Euler's number $e$, exact (never limits the precision).
/// -> content
#let e = const(calc.e)
/// The constant $tau = 2 pi$, exact (never limits the precision).
/// -> content
#let tau = const(calc.tau)
/// Infinity as a zcalc value.
/// -> content
#let inf = const(calc.inf)

/// Adds numbers or quantities, propagating the uncertainty and keeping the unit.
///
/// All summands need the same unit (or `convert-si: true`). The result is rounded
/// to the least precise decimal place of the summands. Returns `none` if a summand is `none`.
///
/// ```example
/// #zcalc.add(zi.m("1.25+-0.05"), zi.m("2.5+-0.1"))
/// ```
/// -> content | none
#let add(
  /// Convert the operands into SI base units before calculating, e.g. to add `km` and `m`.
  /// -> bool
  convert-si: false,
  /// The summands, and named arguments for zero that apply to the result
  /// (`exponent: "eng"`, ...). Each summand is a zero number or quantity,
  /// a string like `"1.5+-0.1"`, content like `[1.5+-0.1]`, an integer or a float.
  /// -> content | str | int | float
  ..summands,
) = {
  if summands.pos().any(x => x == none) { return none }
  let datas = utility.normalise-quantities(summands.pos())
  if convert-si { datas = datas.map(operations.convert-units-to-si) }
  let result = operations.add(datas)
  return utility-display.display-info(result, call-args: summands)
}

/// Subtracts one or more values from the first, propagating the uncertainty and keeping the unit.
///
/// All operands need the same unit (or `convert-si: true`). Returns `none` if an operand is `none`.
///
/// ```example
/// #zcalc.sub(zi.kg("5.00+-0.02"), zi.kg("1.2+-0.1"))
/// ```
/// -> content | none
#let sub(
  /// The value that is subtracted from.
  /// -> content | str | int | float
  minuend,
  /// Convert the operands into SI base units before calculating, e.g. to add `km` and `m`.
  /// -> bool
  convert-si: false,
  /// The values to subtract, and named arguments for zero that apply to the result.
  /// -> content | str | int | float
  ..subtrahends,
) = {
  if ((minuend,) + subtrahends.pos()).any(x => x == none) { return none }
  let datas = utility.normalise-quantities((minuend,) + subtrahends.pos())
  if convert-si { datas = datas.map(operations.convert-units-to-si) }
  let result = operations.sub(datas.first(), datas.slice(1))
  return utility-display.display-info(result, call-args: subtrahends)
}

/// The absolute value; digits, uncertainty and unit are kept.
///
/// ```example
/// #zcalc.abs(zi.m("-5.0+-0.2"))
/// ```
/// -> content | none
#let abs(
  /// The value, a zero number or quantity, a string like `"-5.0+-0.2"`, content, an integer or a float.
  /// -> content | str | int | float
  value,
  /// Convert the operands into SI base units before calculating, e.g. to add `km` and `m`.
  /// -> bool
  convert-si: false,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (value,).any(x => x == none) { return none }
  let value = utility.normalise-quantity(value)
  if convert-si { value = operations.convert-units-to-si(value) }
  let result = operations.abs(value)
  return utility-display.display-info(result, call-args: args)
}
/// The negated value $-x$; digits, uncertainty and unit are kept.
///
/// ```example
/// #zcalc.neg(zi.s("2.50+-0.01"))
/// ```
/// -> content | none
#let neg(
  /// The value to negate.
  /// -> content | str | int | float
  value,
  /// Convert the operands into SI base units before calculating, e.g. to add `km` and `m`.
  /// -> bool
  convert-si: false,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (value,).any(x => x == none) { return none }
  let value = utility.normalise-quantity(value)
  if convert-si { value = operations.convert-units-to-si(value) }
  let result = operations.neg(value)
  return utility-display.display-info(result, call-args: args)
}

/// Multiplies numbers or quantities, propagating the uncertainty and multiplying the units.
///
/// The result has as many significant figures as the least precise factor.
/// Returns `none` if a factor is `none`.
///
/// ```example
/// #zcalc.mul(zi.m("2.0+-0.1"), zi.m("3.00+-0.05"))
/// ```
/// -> content | none
#let mul(
  /// Convert the operands into SI base units before calculating, e.g. to add `km` and `m`.
  /// -> bool
  convert-si: false,
  /// The factors, and named arguments for zero that apply to the result.
  /// -> content | str | int | float
  ..factors,
) = {
  if factors.pos().any(x => x == none) { return none }
  let datas = utility.normalise-quantities(factors.pos())
  if convert-si { datas = datas.map(operations.convert-units-to-si) }
  let result = operations.mul(datas)
  return utility-display.display-info(result, call-args: factors)
}

/// Divides two numbers or quantities, propagating the uncertainty and dividing the units.
///
/// The result has as many significant figures as the less precise operand.
///
/// ```example
/// #zcalc.div(zi.m("30+-0.3"), zi.s("5.0+-0.4"))
/// ```
/// -> content | none
#let div(
  /// The numerator.
  /// -> content | str | int | float
  dividend,
  /// The denominator.
  /// -> content | str | int | float
  divisor,
  /// Convert the operands into SI base units before calculating, e.g. to add `km` and `m`.
  /// -> bool
  convert-si: false,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (dividend, divisor).any(x => x == none) { return none }
  let (dividend, divisor) = utility.normalise-quantities((dividend, divisor))
  if convert-si {
    (dividend, divisor) = (operations.convert-units-to-si(dividend), operations.convert-units-to-si(divisor))
  }
  let result = operations.div(dividend, divisor)
  return utility-display.display-info(result, call-args: args)
}

/// Raises `base` to the power `exponent`; units are raised as well.
///
/// An exponent without uncertainty is treated as exact.
///
/// ```example
/// #zcalc.pow(zi.m("3.0+-0.1"), 2)
/// ```
/// -> content | none
#let pow(
  /// The base.
  /// -> content | str | int | float
  base,
  /// The exponent, dimensionless.
  /// -> content | str | int | float
  exponent,
  /// Convert the base into SI base units before calculating.
  /// -> bool
  convert-si: false,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (base, exponent).any(x => x == none) { return none }
  let (base, exponent) = utility.normalise-quantities((base, exponent))
  if convert-si { base = operations.convert-units-to-si(base) }
  let result = operations.pow(base, exponent)
  return utility-display.display-info(result, call-args: args)
}

/// The exponential function $e^x$ with uncertainty propagation.
///
/// ```example
/// #zcalc.exp("1.00+-0.01")
/// ```
/// -> content | none
#let exp(
  /// The exponent, dimensionless.
  /// -> content | str | int | float
  exponent,
  /// Accepted like for the other operations; has no effect, the exponent is dimensionless.
  /// -> bool
  convert-si: false,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (exponent,).any(x => x == none) { return none }
  let exponent = utility.normalise-quantity(exponent)
  let result = operations.exp(exponent)
  return utility-display.display-info(result, call-args: args)
}

/// The `index`-th root of `radicand`; units are rooted as well (fractional exponents are allowed).
///
/// ```example
/// #zcalc.root(zi.declare("m^3")("27.0+-0.3"), 3)
/// ```
/// -> content | none
#let root(
  /// The value to take the root of.
  /// -> content | str | int | float
  radicand,
  /// Which root, e.g. `3` for the cube root.
  /// -> content | str | int | float
  index,
  /// Convert the operands into SI base units before calculating, e.g. to add `km` and `m`.
  /// -> bool
  convert-si: false,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (radicand, index).any(x => x == none) { return none }
  let (radicand, index) = utility.normalise-quantities((radicand, index))
  if convert-si {
    (radicand, index) = (operations.convert-units-to-si(radicand), operations.convert-units-to-si(index))
  }
  let result = operations.root(radicand, index)
  return utility-display.display-info(result, call-args: args)
}

/// The square root; the unit is rooted as well.
///
/// ```example
/// #zcalc.sqrt(zi.declare("m^2")("16.0+-0.4"))
/// ```
/// -> content | none
#let sqrt(
  /// The value to take the square root of.
  /// -> content | str | int | float
  radicand,
  /// Convert the operands into SI base units before calculating, e.g. to add `km` and `m`.
  /// -> bool
  convert-si: false,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (radicand,).any(x => x == none) { return none }
  let radicand = utility.normalise-quantity(radicand)
  if convert-si { radicand = operations.convert-units-to-si(radicand) }
  let result = operations.sqrt(radicand)
  return utility-display.display-info(result, call-args: args)
}

/// The logarithm of `value` to the given `base`, with uncertainty propagation.
///
/// ```example
/// #zcalc.log("100.0+-0.5", 10)
/// ```
/// -> content | none
#let log(
  /// The value, dimensionless.
  /// -> content | str | int | float
  value,
  /// The base of the logarithm, e.g. `10` or `2`.
  /// -> content | str | int | float
  base,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (value, base).any(x => x == none) { return none }
  let (value, base) = utility.normalise-quantities((value, base))
  let result = operations.log(value, base)
  return utility-display.display-info(result, call-args: args)
}

/// The natural logarithm $ln(x)$, with uncertainty propagation.
///
/// ```example
/// #zcalc.ln("2.00+-0.02")
/// ```
/// -> content | none
#let ln(
  /// The value, dimensionless.
  /// -> content | str | int | float
  value,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (value,).any(x => x == none) { return none }
  let value = utility.normalise-quantity(value)
  let result = operations.ln(value)
  return utility-display.display-info(result, call-args: args)
}

/// The sine of an angle, with uncertainty propagation.
///
/// ```example
/// #zcalc.sin(zi.degree("30.0+-0.5"))
/// ```
/// -> content | none
#let sin(
  /// The angle: in degree, arcminutes, arcseconds or rad as a unit; a number without unit is in radians.
  /// -> content | str | int | float
  angle,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (angle,).any(x => x == none) { return none }
  let angle = utility.normalise-quantity(angle)
  let result = operations.sin(angle)
  return utility-display.display-info(result, call-args: args)
}
/// The cosine of an angle, with uncertainty propagation.
///
/// ```example
/// #zcalc.cos(zi.degree("60.0+-0.5"))
/// ```
/// -> content | none
#let cos(
  /// The angle: in degree, arcminutes, arcseconds or rad as a unit; a number without unit is in radians.
  /// -> content | str | int | float
  angle,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (angle,).any(x => x == none) { return none }
  let angle = utility.normalise-quantity(angle)
  let result = operations.cos(angle)
  return utility-display.display-info(result, call-args: args)
}
/// The tangent of an angle, with uncertainty propagation.
///
/// ```example
/// #zcalc.tan("0.785+-0.001")
/// ```
/// -> content | none
#let tan(
  /// The angle: in degree, arcminutes, arcseconds or rad as a unit; a number without unit is in radians.
  /// -> content | str | int | float
  angle,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (angle,).any(x => x == none) { return none }
  let angle = utility.normalise-quantity(angle)
  let result = operations.tan(angle)
  return utility-display.display-info(result, call-args: args)
}

/// The inverse sine (arcsine) of a value, as an angle in degree (or the given `unit`).
///
/// ```example
/// #zcalc.asin("0.50+-0.01")
/// #zcalc.asin("0.50+-0.01", unit: "rad")
/// ```
/// -> content | none
#let asin(
  /// The value, dimensionless.
  /// -> content | str | int | float
  value,
  /// The unit of the resulting angle: `sym.degree`, `sym.prime` (arcminutes),
  /// `sym.prime.double` (arcseconds) or `"rad"`.
  /// -> symbol | str
  unit: sym.degree,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (value,).any(x => x == none) { return none }
  let value = utility.normalise-quantity(value)
  let result = operations.asin(value, unit: unit)
  return utility-display.display-info(result, call-args: args)
}
/// The inverse cosine (arccosine) of a value, as an angle in degree (or the given `unit`).
///
/// ```example
/// #zcalc.acos("0.50+-0.01")
/// #zcalc.acos("0.50+-0.01", unit: "rad")
/// ```
/// -> content | none
#let acos(
  /// The value, dimensionless.
  /// -> content | str | int | float
  value,
  /// The unit of the resulting angle: `sym.degree`, `sym.prime` (arcminutes),
  /// `sym.prime.double` (arcseconds) or `"rad"`.
  /// -> symbol | str
  unit: sym.degree,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (value,).any(x => x == none) { return none }
  let value = utility.normalise-quantity(value)
  let result = operations.acos(value, unit: unit)
  return utility-display.display-info(result, call-args: args)
}
/// The inverse tangent (arctangent) of a value, as an angle in degree (or the given `unit`).
///
/// ```example
/// #zcalc.atan("1.00+-0.01")
/// #zcalc.atan("1.00+-0.01", unit: "rad")
/// ```
/// -> content | none
#let atan(
  /// The value, dimensionless.
  /// -> content | str | int | float
  value,
  /// The unit of the resulting angle: `sym.degree`, `sym.prime` (arcminutes),
  /// `sym.prime.double` (arcseconds) or `"rad"`.
  /// -> symbol | str
  unit: sym.degree,
  /// Named arguments for zero that apply to the result (`exponent: "eng"`, `product: sym.dot`, ...).
  /// -> any
  ..args,
) = {
  if (value,).any(x => x == none) { return none }
  let value = utility.normalise-quantity(value)
  let result = operations.atan(value, unit: unit)
  return utility-display.display-info(result, call-args: args)
}

/// Converts a quantity into SI base units, e.g. `km/h` into `m s^-1`.
///
/// ```example
/// #zcalc.convert-units-to-si(zi.km-h("36.0"))
/// ```
/// -> content | none
#let convert-units-to-si(
  /// The quantity to convert.
  /// -> content | str | int | float
  quantity,
  /// Record the conversion as a step of the calculation, so that
  /// `zcalc.display.method` shows it.
  /// -> bool
  save-operations: true,
) = {
  if (quantity,).any(x => x == none) { return none }
  let value = utility.normalise-quantity(quantity)
  value = operations.convert-units-to-si(value, save-operations: save-operations)
  return utility-display.display-info(value)
}

/// Shows combinations of SI base units as named units from here on (`kg m^2 s^-2` as `J`).
///
/// The result has to be placed in the document (it updates a state), e.g. at the
/// top of the document. Rules are applied when results are displayed.
///
/// ```typ
/// #zcalc.set-preferred-units((
///   (match: zi.declare("kg m^2 s^-2"), preferred: zi.joule, exact-match: false),
///   (match: zi.m3, preferred: zi.liter, exact-match: false, factor: 1e3),
/// ))
/// ```
/// -> content
#let set-preferred-units(
  /// An array of rules, each a dictionary with
  /// - `match`: the unit to replace, e.g. `zi.declare("kg m s^-2")`,
  /// - `preferred`: the unit to show instead, e.g. `zi.newton`,
  /// - `exact-match` (default `true`): with `false` the rule also applies when the
  ///   unit only contains `match`, e.g. `kg m^2 s^-2` in `kg m^2 s^-3`,
  /// - `factor` (default `none`): value in `match` times `factor` is the value in
  ///   `preferred`, e.g. `1e3` for `m^3` to litres.
  /// -> array
  rules,
) = context {
  let state = utility.zcalc-state.get()
  let normalise-unit(unit) = {
    let type = type(unit)
    return if type == function {
      let metadata = utility.impl.utility.retrieve-metadata(unit())
      (unit: metadata.unit, alt: metadata.args.named().at("alt", default: auto))
    } else if type == dictionary {
      if unit.at("denominator", default: none) != none and unit.at("numerator", default: none) != none {
        (unit: unit, alt: none)
      } else {
        unit
      }
    } else if type(unit) == content {
      let metadata = utility.impl.utility.retrieve-metadata(unit)
      (unit: metadata.unit, alt: metadata.args.named().at("alt", default: auto))
    }
  }
  let new-state = (
    preferred-units: rules.map(rule => (
      match: normalise-unit(rule.match),
      preferred: normalise-unit(rule.preferred),
      exact-match: rule.at("exact-match", default: true),
      factor: rule.at("factor", default: none),
    )),
  )

  state += new-state

  utility.zcalc-state.update(state)
}

/// Converts a value into another unit of the same dimension.
///
/// ```example
/// #zcalc.convert-units(zi.km-h("3.6"), zi.declare("m/s"))
/// #zcalc.convert-units(zi.declare("m^3")(5e-5), zi.liter)
/// ```
/// -> content | none
#let convert-units(
  /// The value to convert.
  /// -> content | str | int | float
  value,
  /// The target unit: a zero unit function like `zi.m` or a quantity in that unit.
  /// Its named arguments (e.g. `exponent`) apply to the result.
  /// -> function | content
  unit,
  /// Named arguments for zero that apply to the result.
  /// -> any
  ..args,
) = {
  if value == none { return none }
  let value = utility.normalise-quantity(value)
  let target = utility.normalise-quantity(if type(unit) == function { unit() } else { unit })
  let result = operations.convert-units(value, target.unit, args: arguments(..(target.args.named() + args.named())))
  return utility-display.display-info(result)
}

/// The value as a plain float, e.g. for calculations with other packages.
///
/// Arrays are converted element by element; `none` stays `none`.
///
/// ```example
/// #zcalc.to-float(zi.km("1.5"), unit: zi.m)
/// ```
/// -> float | array | none
#let to-float(
  /// The value: a zcalc result, a zero number or quantity, a string, an integer,
  /// a float or an array of these.
  /// -> content | str | int | float | array
  value,
  /// Convert into this unit first (a zero unit function like `zi.m`).
  /// -> none | function | content
  unit: none,
) = {
  if type(value) == array { return value.map(x => to-float(x, unit: unit)) }
  if value == none { return none }

  let t = type(value)
  if t == content {
    value = utility.retrieve-metadata(value)
    if unit != none {
      let target = utility.normalise-quantity(if type(unit) == function { unit() } else { unit })
      value = operations.convert-units(value, target.unit)
    }
    return utility.as-float(value)
  } else if t in (int, float, str) {
    return float(value)
  }
}

/// The absolute uncertainty as a plain float, `none` if the value has no uncertainty.
///
/// Arrays are converted element by element.
///
/// ```example
/// #zcalc.to-uncertainty("3.0+-0.1")
/// ```
/// -> float | array | none
#let to-uncertainty(
  /// The value: a zcalc result, a zero number or quantity, a string, an integer,
  /// a float or an array of these.
  /// -> content | str | int | float | array
  value,
  /// Convert into this unit first (a zero unit function like `zi.m`).
  /// -> none | function | content
  unit: none,
) = {
  if type(value) == array { return value.map(x => to-uncertainty(x, unit: unit)) }
  if value == none { return none }

  let t = type(value)
  if t == content {
    value = utility.retrieve-metadata(value)
    if unit != none {
      let target = utility.normalise-quantity(if type(unit) == function { unit() } else { unit })
      value = operations.convert-units(value, target.unit)
    }
    return utility.as-uncertainty(value)
  } else if t in (int, float, str) {
    return utility.as-uncertainty(utility.normalise-quantity(value))
  }
}
