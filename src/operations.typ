// zero's functions, not zero itself (see utility.typ)
#import "../../zero/src/zero.typ": (
  impl.parsing.parse-numeral,
  impl.units.prefix-exponents,
  impl.units.split-unit-prefix,
  impl.utility.normalize-micro,
)
#import "units.typ"
#import "utility.typ": (
  any-undefined, as-float, as-round, as-uncertainty, create-add-result, empty-info, flag-special, get-last-digits,
  is-constant, make-quantity, make-result, make-source, merge-args, normalise-constant, normalise-quantity, number-to-str, rss,
  undefined-result,
)

#let const = normalise-constant

#let pi = normalise-constant(calc.pi)
#let e = normalise-constant(calc.e)
#let tau = normalise-constant(calc.tau)
#let inf = normalise-constant(calc.inf)

#let add(terms) = {
  if any-undefined(terms) { return undefined-result("add", terms) }
  let unit = terms.map(units.unit-of).find(x => x != none)
  assert(
    terms.all(x => units.unit-of(x) == none or units.equal(units.unit-of(x), unit)),
    message: "All parameters must have the same unit.",
  )
  let sum = terms.map(as-float).sum()
  let error = rss(terms.map(as-uncertainty))
  let digits = get-last-digits(terms)
  let plain = terms.all(x => x.info.e in (none, "0"))
  let shown = create-add-result(sum, error, digits, plain: plain)
  return flag-special((
    float: sum,
    uncertainty: error,
    info: shown.info,
    round: shown.round,
    unit: unit,
    constant: terms.all(is-constant),
    source: make-source("add", terms, flatten: true),
    args: merge-args(terms, unit: unit),
  ))
}

#let sub(a, terms) = {
  if type(terms) != array { terms = (terms,) }
  let negative-terms = terms.map(x => {
    if x.at("float", default: none) != none { x.float = -x.float }
    x.info.sign = if x.info.sign == "-" { "+" } else { "-" }
    x
  })
  let result = add((a,) + negative-terms)
  result.source = make-source("sub", (a, terms))
  return result
}

#let neg(term) = {
  if any-undefined(term) { return undefined-result("neg", term) }
  let original = term
  let value = as-float(term)
  let info = term.info
  if value != 0 { info.sign = if info.sign == "-" { "+" } else { "-" } }
  return (
    float: if value == 0 { value } else { -value },
    uncertainty: as-uncertainty(term),
    info: info,
    round: as-round(term),
    unit: units.unit-of(term),
    constant: is-constant(term),
    source: make-source("neg", original),
    args: term.at("args", default: none),
  )
}

#let abs(term) = {
  if any-undefined(term) { return undefined-result("abs", term) }
  let original = term
  let value = as-float(term)
  let info = term.info
  info.sign = "+"
  return (
    float: calc.abs(value),
    uncertainty: as-uncertainty(term),
    info: info,
    round: as-round(term),
    unit: units.unit-of(term),
    constant: is-constant(term),
    source: make-source("abs", original),
    args: term.at("args", default: none),
  )
}

#let mul(terms) = {
  if any-undefined(terms) { return undefined-result("mul", terms) }
  let product = terms.map(as-float).product(default: 0)
  let error = rss(terms
    .enumerate()
    .map(((i, x)) => {
      let uncertainty = as-uncertainty(x)
      if uncertainty != none {
        (
          uncertainty
            * calc.abs(
              terms.enumerate().filter(((j, _)) => j != i).map(((_, y)) => as-float(y)).product(default: 1),
            )
        )
      }
    }))
  make-result(
    "mul",
    terms,
    product,
    error,
    unit: units.multiply-unit(terms.map(units.unit-of)),
    source: make-source("mul", terms, flatten: true),
  )
}

#let div(dividend, divisor) = {
  if any-undefined(dividend, divisor) { return undefined-result("div", (dividend, divisor)) }
  let (a, b) = (as-float(dividend), as-float(divisor))
  if b == 0 { return undefined-result("div", (dividend, divisor)) }
  let (ua, ub) = (as-uncertainty(dividend), as-uncertainty(divisor))
  let error = rss((
    if ua != none { ua / calc.abs(b) },
    if ub != none { ub * calc.abs(a) / (b * b) },
  ))
  make-result(
    "div",
    (dividend, divisor),
    a / b,
    error,
    unit: units.multiply-unit((units.unit-of(dividend), units.invert-unit(units.unit-of(divisor)))),
  )
}

#let pow(base, exponent) = {
  if any-undefined(base, exponent) { return undefined-result("pow", (base, exponent)) }
  let exponent-uncertainty = as-uncertainty(exponent)
  // (messages that are built with repr/+ are only built when they are needed: assert would build them on every call)
  if not units.is-unitless(exponent) {
    panic("pow: exponent must not carry a unit: " + repr(units.unit-of(exponent)))
  }
  assert(
    units.is-unitless(base) or exponent-uncertainty == none,
    message: "pow: exponent must be exact (no uncertainty) when base carries a unit.",
  )

  let exponent-float = as-float(exponent)
  let base-float = as-float(base)
  let base-uncertainty = as-uncertainty(base)

  if base-float == 0 and exponent-float <= 0 { return undefined-result("pow", (base, exponent)) }
  if base-float < 0 and int(exponent-float) != exponent-float { return undefined-result("pow", (base, exponent)) }

  let result = calc.pow(base-float, exponent-float)
  let error = rss((
    if base-uncertainty != none {
      if base-float != 0 {
        exponent-float * calc.abs(result) * (base-uncertainty / calc.abs(base-float))
      } else if exponent-float == 1 {
        base-uncertainty
      } else if exponent-float > 1 {
        0.0
      }
    },
    if exponent-uncertainty != none {
      calc.abs(result) * calc.abs(calc.ln(base-float)) * exponent-uncertainty
    },
  ))

  if exponent.info.frac.len() == 0 and exponent.info.pm == none {
    exponent.constant = true
  }
  make-result("pow", (base, exponent), result, error, unit: units.pow-unit(units.unit-of(base), exponent-float))
}

#let exp(exponent) = pow(e, exponent)

#let root(radicand, index) = {
  if any-undefined(radicand, index) { return undefined-result("root", (radicand, index)) }
  let index-float = as-float(index)
  let index-uncertainty = as-uncertainty(index)
  let radicand-float = as-float(radicand)
  let radicand-uncertainty = as-uncertainty(radicand)
  if int(index-float) != index-float { panic("only integer index is allowed. index: " + str(index-float)) }
  assert(
    units.unit-of(radicand) == none or index-uncertainty == none,
    message: "root: index must be exact (no uncertainty) when radicand carries a unit.",
  )

  if index-float == 0 or (radicand-float < 0 and calc.rem(index-float, 2) == 0) {
    return undefined-result("root", (radicand, index))
  }

  let result = calc.root(radicand-float, int(index-float))
  let error = rss((
    if radicand-uncertainty != none and radicand-float != 0 {
      calc.abs(result) * (radicand-uncertainty / calc.abs(radicand-float)) / calc.abs(index-float)
    },
    if index-uncertainty != none {
      calc.abs(result) * calc.abs(calc.ln(radicand-float)) * index-uncertainty / (index-float * index-float)
    },
  ))

  if index.info.pm == none {
    index.constant = true
  }
  make-result("root", (radicand, index), result, error, unit: units.pow-unit(units.unit-of(radicand), 1 / index-float))
}

#let sqrt(radicand) = root(radicand, normalise-constant(2))

#let log(value, base) = {
  if any-undefined(value, base) { return undefined-result("log", (value, base)) }
  let value-float = as-float(value)
  let value-uncertainty = as-uncertainty(value)
  let base-float = as-float(base)
  let base-uncertainty = as-uncertainty(base)

  assert(units.is-unitless(value), message: "log: value must not carry a unit.")
  assert(units.is-unitless(base), message: "log: base must not carry a unit.")
  if value-float <= 0 or base-float <= 0 or base-float == 1 { return undefined-result("log", (value, base)) }

  let result = calc.log(value-float, base: base-float)
  let ln-base = calc.ln(base-float)
  let error = rss((
    if value-uncertainty != none {
      value-uncertainty / (calc.abs(value-float) * calc.abs(ln-base))
    },
    if base-uncertainty != none {
      calc.abs(result) * base-uncertainty / (calc.abs(base-float) * calc.abs(ln-base))
    },
  ))
  make-result("log", (value, base), result, error)
}

#let ln(value) = log(value, e)

#let angle-units = (
  "°": 1deg,
  "rad": 1rad,
  "′": 1deg / 60,
  "″": 1deg / 3600,
)
#let angle-parts(angle, name) = {
  let unit = if units.is-unitless(angle) { "rad" } else { none }
  if unit == none and angle.unit.denominator.len() == 0 and angle.unit.numerator.len() == 1 {
    unit = str(angle.unit.numerator.at(0).at(0))
  }
  if unit not in angle-units {
    panic(
      name
        + ": angle must not carry a unit other than rad, "
        + sym.degree
        + ", "
        + sym.prime
        + " or "
        + sym.prime.double
        + " (radians assumed without unit).",
    )
  }
  let uncertainty = as-uncertainty(angle)
  (
    value: as-float(angle) * angle-units.at(unit),
    uncertainty: if uncertainty != none { (uncertainty * angle-units.at(unit)).rad() },
  )
}

#let snap-zero(result, angle) = if calc.abs(result) < 1e-15 and calc.abs(angle.rad()) > 1e-3 { 0.0 } else { result }

#let sin(angle) = {
  if any-undefined(angle) { return undefined-result("sin", angle) }
  let (value, uncertainty) = angle-parts(angle, "sin")
  let result = snap-zero(calc.sin(value), value)
  let error = if uncertainty != none { calc.abs(calc.cos(value)) * uncertainty }
  make-result("sin", (angle,), result, error, e: 0, source: make-source("sin", angle))
}

#let cos(angle) = {
  if any-undefined(angle) { return undefined-result("cos", angle) }
  let (value, uncertainty) = angle-parts(angle, "cos")
  let result = snap-zero(calc.cos(value), value)
  let error = if uncertainty != none { calc.abs(calc.sin(value)) * uncertainty }
  make-result("cos", (angle,), result, error, e: 0, source: make-source("cos", angle))
}

#let tan(angle) = {
  if any-undefined(angle) { return undefined-result("tan", angle) }
  let (value, uncertainty) = angle-parts(angle, "tan")
  if calc.abs(calc.cos(value)) < 1e-15 { return undefined-result("tan", angle) }
  let result = snap-zero(calc.tan(value), value)
  let error = if uncertainty != none { uncertainty / calc.pow(calc.cos(value), 2) }
  make-result("tan", (angle,), result, error, source: make-source("tan", angle))
}

#let inverse-trig-result(name, function, derivative, value, unit) = {
  let value-float = as-float(value)
  let value-uncertainty = as-uncertainty(value)
  assert(units.is-unitless(value), message: name + ": value must not carry a unit.")
  let divider = angle-units.at(str(unit), default: 1deg)
  let result = function(value-float) / divider
  let error = if value-uncertainty != none { derivative(value-float) * value-uncertainty * 1rad / divider }
  make-result(
    name,
    (value,),
    result,
    error,
    unit: (numerator: ((unit, "1"),), denominator: ()),
    source: make-source(name, value),
    args: value.at("args", default: none),
  )
}

#let asin(value, unit: sym.degree) = {
  if any-undefined(value) { return undefined-result("asin", value) }
  let value-float = as-float(value)
  assert(units.is-unitless(value), message: "asin: value must not carry a unit.")
  let value-uncertainty = as-uncertainty(value)
  if calc.abs(value-float) > 1 or (calc.abs(value-float) == 1 and value-uncertainty != none) {
    return undefined-result("asin", value)
  }
  inverse-trig-result("asin", calc.asin, x => 1 / calc.sqrt(1 - x * x), value, unit)
}

#let acos(value, unit: sym.degree) = {
  if any-undefined(value) { return undefined-result("acos", value) }
  let value-float = as-float(value)
  assert(units.is-unitless(value), message: "acos: value must not carry a unit.")
  let value-uncertainty = as-uncertainty(value)
  if calc.abs(value-float) > 1 or (calc.abs(value-float) == 1 and value-uncertainty != none) {
    return undefined-result("acos", value)
  }
  inverse-trig-result("acos", calc.acos, x => 1 / calc.sqrt(1 - x * x), value, unit)
}

#let atan(value, unit: sym.degree) = if any-undefined(value) { undefined-result("atan", value) } else {
  inverse-trig-result("atan", calc.atan, x => 1 / (1 + x * x), value, unit)
}

#let apply-prefix(value, unit, in-numerator) = {
  let unit-name = unit.at(0)
  // only prefixes of units that are converted are split off; kg is a base unit with a prefix
  let parts = if unit-name not in units.base-si-units { split-unit-prefix(unit-name) }
  let prefix = if parts != none and parts.first() != "" {
    let base = parts.last()
    if base in units.base-si-units or base in units.si-conversions { parts.first() }
  }
  if prefix != none { unit-name = parts.last() }

  if prefix != none {
    let prefix-e = prefix-exponents.at(normalize-micro(str(prefix)), default: 0)
    let removal-unit = (
      numerator: ((if unit-name == "g" { "kg" } else { unit-name }, unit.at(1)),),
      denominator: ((unit.at(0), unit.at(1)),),
    )
    if not in-numerator {
      removal-unit = (numerator: removal-unit.denominator, denominator: removal-unit.numerator)
    }
    let sign = if in-numerator { 1 } else { -1 }
    // stupid kilograms
    let correction = if unit-name == "g" { -3 } else { 0 }
    let exponent = (prefix-e + correction) * int(unit.at(1)) * sign
    let multiplier = normalise-constant(make-quantity(
      calc.pow(10, exponent),
      info: parse-numeral("1e" + number-to-str(exponent)),
      unit: removal-unit,
      args: arguments(omit-unity-mantissa: true),
    ))
    value = mul((
      value,
      multiplier,
    ))
  }
  return (value, if prefix != none and unit-name == "g" { "kg" } else { unit-name })
}

#let apply-unit-conversion(value, unit, in-numerator, use-division: false) = {
  let unit-conversion = units.si-conversions.at(unit.at(0), default: none)

  if unit-conversion == none {
    return value
  }

  let factor = unit-conversion.at("factor", default: none)
  let offset = unit-conversion.at("offset", default: none)

  let removal-unit = unit-conversion.unit
  removal-unit.denominator.push(unit)

  let multiplier

  if factor != none {
    multiplier = normalise-constant(make-quantity(
      float(factor),
      info: parse-numeral(factor),
      unit: (numerator: removal-unit.numerator, denominator: ()),
      args: arguments(omit-unity-mantissa: true),
    ))
    if unit.at(1) != "1" {
      multiplier = pow(multiplier, normalise-constant(unit.at(1)))
      multiplier.source = none
    }

    let x = normalise-constant(make-quantity(
      1,
      info: parse-numeral("1"),
      unit: (numerator: removal-unit.denominator, denominator: ()),
      args: arguments(omit-unity-mantissa: true),
    ))
    if in-numerator {
      multiplier = div(multiplier, x)
    } else {
      multiplier = div(x, multiplier)
    }
  } else {
    if not in-numerator {
      removal-unit = (numerator: removal-unit.denominator, denominator: removal-unit.numerator)
    }
    multiplier = normalise-constant(make-quantity(1, info: empty-info, unit: removal-unit, args: arguments(omit-unity-mantissa: true)))
  }

  value = mul((
    value,
    multiplier,
  ))

  if offset != none and (value.unit.numerator.len() == 1 and value.unit.denominator.len() == 0) {
    value = add((
      value,
      normalise-constant(make-quantity(float(offset), info: parse-numeral(offset), unit: unit-conversion.unit)),
    ))
  }

  return value
}

#let convert-units-to-si(quantity, save-operations: false) = {
  if units.is-unitless(quantity) { return quantity }
  let result = quantity
  for unit in quantity.unit.numerator {
    (result, unit.at(0)) = apply-prefix(result, unit, true)
    result = apply-unit-conversion(result, unit, true)
  }
  for unit in quantity.unit.denominator {
    (result, unit.at(0)) = apply-prefix(result, unit, false)
    result = apply-unit-conversion(result, unit, false)
  }

  if (result.args.at("exponent", default: none) == "eng") {
    let named = result.args.named()
    named.remove("exponent")
    result.args = arguments(..result.args.pos(), ..named)
  }

  if not save-operations and result != quantity {
    result.source = quantity.at("source", default: none)
  }
  return result
}
#let convert-units(quantity, unit, args: arguments()) = {
  let one = make-quantity(1, info: parse-numeral("1"), unit: unit)
  let one-si = convert-units-to-si(one)
  assert(
    not unit.numerator.any(x => units.si-conversions.at(x.at(0), default: (:)).at("offset", default: none) != none),
    message: "convert-units: units with an offset (°C) are not supported as target",
  )
  let si = convert-units-to-si(quantity)
  if not units.equal(units.unit-of(si), units.unit-of(one-si)) {
    panic("convert-units: cannot convert " + repr(units.unit-of(quantity)) + " into " + repr(unit))
  }
  let factor = as-float(one-si)
  let result = mul((
    si,
    normalise-constant(make-quantity(1 / factor, unit: units.multiply-unit((unit, units.invert-unit(one-si.unit))))),
  ))
  let named = quantity.at("args", default: none)
  named = if named == none { (:) } else { named.named() }
  let _ = named.remove("alt", default: none)
  let _ = named.remove("round", default: none)
  result.unit = unit
  result.args = arguments(..(named + args.named()))
  result.source = make-source("mul", (quantity,))
  return result
}

/// A value from `utility.read-value` in the unit `target` (unchanged if it
/// has no unit, there is no target or it is already in that unit).
#let to-unit(value, target) = {
  if value.unit == none or target == none or units.equal(value.unit, target) { return value }
  let converted = convert-units(value.data, target)
  (float: float(as-float(converted)), uncertainty: as-uncertainty(converted), unit: target, data: converted)
}
