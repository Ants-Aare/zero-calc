#let base-si-units = (
  "A",
  "cd",
  "K",
  "kg",
  "m",
  "mol",
  "s",
)

#let si-conversions = (
  "min": (unit: (numerator: (("s", "1"),), denominator: ()), factor: "60"),
  "h": (unit: (numerator: (("s", "1"),), denominator: ()), factor: "3600"),
  "d": (unit: (numerator: (("s", "1"),), denominator: ()), factor: "86400"),
  "Bq": (unit: (numerator: (), denominator: (("s", "1"),))),
  "Hz": (unit: (numerator: (), denominator: (("s", "1"),))),
  "H": (unit: (numerator: (("kg", "1"), ("m", "2")), denominator: (("s", "2"), ("A", "2")))),
  "J": (unit: (numerator: (("kg", "1"), ("m", "2")), denominator: (("s", "2"),))),
  "N": (unit: (numerator: (("kg", "1"), ("m", "1")), denominator: (("s", "2"),))),
  "Pa": (unit: (numerator: (("kg", "1"),), denominator: (("m", "1"), ("s", "2")))),
  sym.Omega: (unit: (numerator: (("kg", "1"), ("m", "2")), denominator: (("s", "3"), ("A", "2")))),
  "S": (unit: (numerator: (("s", "3"), ("A", "2")), denominator: (("kg", "1"), ("m", "2")))),
  "kat": (unit: (numerator: (("mol", "1"),), denominator: (("s", "1"),))),
  sym.degree + "C": (unit: (numerator: (("K", "1"),), denominator: ()), offset: "273.15"),
  "C": (unit: (numerator: (("A", "1"), ("s", "1")), denominator: ())),
  "Gy": (unit: (numerator: (("m", "2"),), denominator: (("s", "2"),))),
  "F": (unit: (numerator: (("A", "2"), ("s", "4")), denominator: (("kg", "1"), ("m", "2")))),
  "T": (unit: (numerator: (("kg", "1"),), denominator: (("s", "2"), ("A", "1")))),
  "V": (unit: (numerator: (("kg", "1"), ("m", "2")), denominator: (("s", "3"), ("A", "1")))),
  "W": (unit: (numerator: (("kg", "1"), ("m", "2")), denominator: (("s", "3"),))),
  "au": (unit: (numerator: (("m", "1"),), denominator: ()), factor: "149597870700"),
  "Da": (unit: (numerator: (("kg", "1"),), denominator: ()), factor: "1.66053906892e-27"),
  "eV": (unit: (numerator: (("kg", "1"), ("m", "2")), denominator: (("s", "2"),)), factor: "1.602176634e-19"),
  "ha": (unit: (numerator: (("m", "2"),), denominator: ()), factor: "1e4"),
  "L": (unit: (numerator: (("m", "3"),), denominator: ()), factor: "1e-3"),
  "t": (unit: (numerator: (("kg", "1"),), denominator: ()), factor: "1e3"),
  "g": (unit: (numerator: (("kg", "1"),), denominator: ()), factor: "1e-3"),
)

/// The unit of a value (none without one).
#let unit-of(value) = value.at("unit", default: none)

#let is-unitless(value) = {
  let unit = unit-of(value)
  unit == none or (unit.numerator == () and unit.denominator == ())
}

/// Reads a unit: `zi.m`, `zi.m()`, `zi.declare("mol L^-1")`, a string like
/// `"mol L^-1"`, a zero quantity or zcalc result (its unit) or a unit dictionary.
/// `none` and `auto` give none.
#let resolve-unit(unit) = {
  // imported here and not for the module: it would make every function using `units` slower (see utility.typ)
  import "../../zero/src/zero.typ": zi.declare as declare-unit, impl.utility.retrieve-metadata
  if unit in (none, auto) { return none }
  if type(unit) == function { unit = unit() }
  if type(unit) == str { unit = declare-unit(unit)() }
  if type(unit) == content { unit = retrieve-metadata(unit) }
  if type(unit) != dictionary { panic("cannot read a unit from " + repr(unit)) }
  if "numerator" in unit { unit } else { unit-of(unit) }
}

// (name, signed exponent) of every unit component: the numerators of all units, then their denominators
#let signed-exponents(units) = {
  units = units.filter(x => x != none)
  (
    units.map(x => x.numerator.map(((name, exponent)) => (name, float(exponent))))
      + units.map(x => x.denominator.map(((name, exponent)) => (name, -float(exponent))))
  ).join(default: ())
}

// the summed exponent of every unit name
#let sum-exponents(pairs) = {
  let sum = (:)
  for (name, exponent) in pairs {
    sum.insert(name, sum.at(name, default: 0) + exponent)
  }
  sum
}

/// A unit as a dictionary of unit names and signed exponents, e.g. `(m: 1.0, s: -2.0)`.
#let unit-to-dict(unit) = {
  if unit == none { return (:) }
  let exponents = (
    unit.numerator.to-dict().map(x => float(x)) + unit.denominator.to-dict().map(x => -float(x))
  )
  // only a unit name that appears more than once needs its exponents summed
  if exponents.len() == unit.numerator.len() + unit.denominator.len() { exponents } else {
    sum-exponents(signed-exponents((unit,)))
  }
}

/// The unit of a dictionary from `unit-to-dict` (none if every exponent is zero).
#let dict-to-unit(exponents) = if exponents.values().all(x => x == 0) { none } else {
  (
    numerator: exponents.filter(x => x > 0).map(x => str(x)).pairs(),
    denominator: exponents.filter(x => x < 0).map(x => str(-x)).pairs(),
  )
}

#let equal(a, b) = {
  let normalise(unit) = unit-to-dict(unit).pairs().filter(x => x.at(1) != 0).sorted()
  normalise(a) == normalise(b)
}

#let multiply-unit(units) = dict-to-unit(sum-exponents(signed-exponents(units)))

#let invert-unit(unit) = if unit != none { (numerator: unit.denominator, denominator: unit.numerator) }

/// The unit raised to `exponent` (`1 / n` for the n-th root).
#let pow-unit(unit, exponent) = if unit != none { dict-to-unit(unit-to-dict(unit).map(x => x * exponent)) }

#let contains-unit(unit, rule) = {
  for (rule-unit, rule-exponent) in rule {
    let matched-unit = unit.at(rule-unit, default: none)
    if matched-unit == none {
      return false
    }
    if matched-unit * rule-exponent > 0 and calc.abs(matched-unit) >= calc.abs(rule-exponent) {
      continue
    } else {
      return false
    }
  }
  return true
}
