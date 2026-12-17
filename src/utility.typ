#import "../../zero/src/zero.typ": (
  impl.parsing.decompose-unsigned-float-numeral, impl.parsing.parse-numeral, impl.rounding.count-leading-zeros,
  impl.rounding.get-rounding-digit, impl.utility.info-to-float, impl.utility.info-to-uncertainty,
  impl.utility.retrieve-metadata, impl.utility.shift-decimal-left,
)
#import "units.typ"

/// Converts an int or float to a string with an ASCII hyphen-minus
/// (`str` writes negative numbers with the minus sign U+2212).
/// -> str
#let number-to-str(value) = str(value).replace("−", "-")

/// The exponent of a number info as an int (0 without exponent).
/// -> int
#let info-exponent(info) = if info.e == none { 0 } else { int(info.e) }

/// Whether the uncertainty `pm` of a number info is asymmetric, i.e. a pair
/// of (integer, fractional) tuples instead of a single one.
/// -> bool
#let is-asymmetric(pm) = pm not in (none, ()) and type(pm.first()) == array

/// The (integer, fractional) tuples of the uncertainty `pm` of a number info:
/// none, one (symmetric) or two (asymmetric).
/// -> array
#let pm-pairs(pm) = if pm in (none, ()) { () } else if is-asymmetric(pm) { pm } else { (pm,) }

/// The value as a float. Zero numbers and quantities made from a number keep it
/// in `raw`, which is preferred over the digits in `info` (it has no rounding).
/// Integers are returned as floats, so calculations cannot overflow.
/// -> float
#let as-float(value) = {
  let x = value.at("float", default: none)
  if x == none and type(value.at("raw", default: none)) in (int, float) { x = value.raw }
  if x == none and value.at("info", default: none) != none { x = info-to-float(value.info) }
  if x == none { 0.0 } else { float(x) }
}
#let as-uncertainty(value) = {
  if value.at("uncertainty", default: none) != none {
    value.uncertainty
  } else if value.at("info", default: none) != none {
    info-to-uncertainty(value.info)
  }
}

#let as-round(value) = {
  let args = value.at("args", default: none)
  if args != none {
    return args.named().at("round", default: value.at("round", default: none))
  }
  return value.at("round", default: none)
}

#let is-constant(x) = x.at("constant", default: false)

#let is-finite(x) = type(x) in (int, float) and x == x and calc.abs(x) != float.inf

#let round-float-noise(x) = {
  if x == none or x == 0 or type(x) != float or not is-finite(x) { return x }
  let n = 12 - calc.floor(calc.log(calc.abs(x), base: 10))
  if calc.abs(n) > 22 { return x }
  let scale = float("1e" + str(calc.abs(n)))
  if n >= 0 { float(calc.round(x * scale)) / scale } else { float(calc.round(x / scale)) * scale }
}

#let round-option(round, key) = {
  if round == none { return none }
  let value = round.at(key, default: none)
  if value == auto { none } else { value }
}
// decimal places of a number rounded to `precision` in `mode` ("places" or "figures")
#let precision-to-places(int, frac, mode, precision) = (
  get-rounding-digit(int, frac, mode, precision) - int.len()
)

#let places-to-figures(int, frac, places) = {
  let digits = int + frac
  let lead = count-leading-zeros(digits)
  if lead == digits.len() { return calc.max(1, places + 1) }
  calc.max(1, places + int.len() - lead)
}

#let operand-digits(info, round) = {
  let mode = round-option(round, "mode")
  if mode == none { mode = "places" }
  let precision = round-option(round, "precision")
  let (int, frac) = (info.int, info.frac)
  let places = if precision == none { frac.len() } else { precision-to-places(int, frac, mode, precision) }
  let figures = if precision != none and mode == "figures" { precision } else {
    places-to-figures(int, frac, places)
  }
  let result = (
    e: info-exponent(info),
    places: places,
    figures: figures,
    u-places: none,
    u-figures: none,
  )
  let pm = pm-pairs(info.at("pm", default: none))
  if pm != () {
    let (pint, pfrac) = pm.first()
    let spec = round-option(round, "uncertainty-precision")
    let u-places = if spec == none { pfrac.len() } else if type(spec) == dictionary { spec.places } else {
      precision-to-places(pint, pfrac, "figures", spec)
    }
    let u-figures = if type(spec) == int { spec } else { places-to-figures(pint, pfrac, u-places) }
    result += (u-places: u-places, u-figures: u-figures)
  }
  result
}
// the digits of the operands (constants don't limit the precision)
#let operand-infos(terms) = terms.filter(x => not is-constant(x)).map(x => (x.info, as-round(x)))

#let get-last-digits(terms) = {
  let infos = operand-infos(terms)
  if infos == () { return none }
  let digits = infos.map(((info, round)) => operand-digits(info, round))
  let value = calc.min(calc.max(..digits.map(d => d.e - d.places)), calc.min(..digits.map(d => d.e)))
  let with-error = digits.filter(d => d.u-places != none)
  let uncertainty = if with-error.len() > 0 { calc.max(..with-error.map(d => d.e - d.u-places)) }
  if uncertainty != none { value = uncertainty }
  (value: value, uncertainty: uncertainty)
}

#let get-sig-figs(terms) = {
  let infos = operand-infos(terms)
  if infos == () { return none }
  let digits = infos.map(((info, round)) => operand-digits(info, round))
  let round = (precision: calc.min(..digits.map(d => d.figures)), mode: "figures", pad: true)
  let uncertainties = digits.filter(d => d.u-figures != none).map(d => d.u-figures)
  if uncertainties.len() > 0 { round += (uncertainty-precision: calc.min(..uncertainties)) }
  round
}
#let round-significant(x, precision) = {
  let places = precision - 1 - calc.floor(calc.log(x, base: 10))
  if places > 300 { return x }
  if places >= 0 { calc.round(x, digits: places) } else {
    let scale = float("1e" + str(-places))
    calc.round(x / scale) * scale
  }
}

#let round-at(x, lsd) = {
  if x == 0 or not is-finite(x) { return x }
  if lsd <= 0 { calc.round(x, digits: calc.min(-lsd, 300)) } else {
    let scale = float("1e" + str(lsd))
    calc.round(x / scale) * scale
  }
}

#let get-value-e(value, round: none) = {
  if value == 0 or not is-finite(value) { return 0 }
  let x = calc.abs(round-float-noise(value))
  let precision = round-option(round, "precision")
  if precision != none and round-option(round, "mode") == "figures" { x = round-significant(x, precision) }
  calc.floor(calc.log(x, base: 10))
}

#let result-e(value, round: none) = {
  let e = get-value-e(value, round: round)
  if e == 1 { 0 } else { e }
}

#let rss(terms) = {
  terms = terms.filter(x => x != none)
  if terms != () { calc.sqrt(terms.map(t => t * t).sum()) }
}

// the info of a number that is not shown (a bare unit)
#let empty-info = (int: "", frac: "", sign: "+", pm: none, e: none)

#let create-info(value, uncertainty, e) = {
  if not is-finite(value) { return parse-numeral(value) }
  let value = round-float-noise(value)
  let uncertainty = round-float-noise(uncertainty)
  let (integer, fractional) = shift-decimal-left(
    ..decompose-unsigned-float-numeral(str(calc.abs(value))),
    digits: e,
  )
  return (
    int: integer,
    frac: fractional,
    sign: if value >= 0 { "+" } else { "-" },
    pm: if uncertainty != none {
      shift-decimal-left(
        ..decompose-unsigned-float-numeral(str(calc.abs(uncertainty))),
        digits: e,
      )
    },
    e: if e != 0 { number-to-str(e) },
  )
}

#let uncertainty-precision-of(uncertainty, digits, e) = {
  let last = if digits.uncertainty != none { digits.uncertainty } else { digits.value }
  let figures = if uncertainty == 0 { 0 } else { get-value-e(uncertainty) - last + 1 }
  (uncertainty-precision: if figures >= 1 { figures } else { (places: calc.max(0, e - last)) })
}
#let create-add-result(value, uncertainty, digits, plain: true) = {
  if digits == none {
    return (info: create-info(value, uncertainty, if plain { 0 } else { result-e(value) }), round: none)
  }
  let last = digits.value
  let rounded = round-at(value, last)
  let e = if plain { 0 } else { result-e(rounded) }

  if rounded == 0 {
    let info = create-info(0.0, uncertainty, e)
    if uncertainty == none {
      return (info: info + (frac: "0" * calc.max(0, -last)), round: none)
    }
    return (
      info: info,
      round: (mode: "figures", pad: true, precision: calc.max(1, 1 - last))
        + uncertainty-precision-of(uncertainty, digits, e),
    )
  }

  let shown = if get-value-e(rounded) != get-value-e(value) { rounded } else { value }
  let round = (
    mode: "figures",
    pad: true,
    precision: calc.max(1, get-value-e(shown) - last + 1),
  )
  if uncertainty != none { round += uncertainty-precision-of(uncertainty, digits, e) }
  (info: create-info(shown, uncertainty, e), round: round)
}

#let flag-special(result) = {
  let x = result.at("float", default: none)
  if type(x) != float { return result }
  if x != x { result.undefined = true } else if calc.abs(x) == float.inf { result.infinite = true }
  result
}
#let is-undefined(x) = type(x) == dictionary and x.at("undefined", default: false)
#let is-infinite(x) = type(x) == dictionary and x.at("infinite", default: false)
#let any-undefined(..terms) = terms.pos().flatten().any(is-undefined)

#let source-data(source) = source.data.value

// The history of a result: the operation and its operands.
// The operands are wrapped in a content element. Typst walks plain nested values again and again (whenever a function is
// called with them), which makes long chains of calculations quadratic, but it hashes content only once.
//
// `flatten` (for associative operations): an operand that is itself the same operation is replaced by its operands,
// so `(a + b) + c` is the history `add(a, b, c)`. Operands that are boundaries (variables of an equation) stay as they are.
#let make-source(head, data, flatten: false) = {
  let mergeable(x) = {
    let source = x.at("source", default: none)
    source != none and source.head == head and not x.at("boundary", default: false)
  }
  if flatten and data.any(mergeable) {
    data = data.map(x => if mergeable(x) { source-data(x.source) } else { (x,) }).flatten()
  }
  (head: head, data: metadata(data))
}

// the result of an operation that has no value, the operands are kept for `display.method`
#let undefined-result(head, data) = (
  float: float.nan,
  uncertainty: none,
  info: empty-info,
  round: none,
  unit: none,
  constant: false,
  source: make-source(head, data),
  args: arguments(),
  undefined: true,
)

#let num-metadata(info, raw, args) = flag-special((
  float: if type(raw) in (int, float) { float(raw) } else { info-to-float(info) },
  uncertainty: info-to-uncertainty(info),
  info: info,
  args: args,
))

/// `args` (arguments or none) without the named arguments `keys`.
#let without-args(args, ..keys) = {
  if args == none { return arguments() }
  let named = args.named()
  for key in keys.pos() { let _ = named.remove(key, default: none) }
  arguments(..args.pos(), ..named)
}

/// `args` (arguments or none) with the named arguments of `new` added or replaced.
#let with-args(args, ..new) = {
  if args == none { return arguments(..new.named()) }
  arguments(..args.pos(), ..args.named(), ..new.named())
}

#let merge-args(terms, unit: none) = {
  let named = (:)
  for term in terms.rev() {
    let dropped = if units.equal(units.unit-of(term), unit) { ("round",) } else { ("round", "alt") }
    named += without-args(term.at("args", default: none), ..dropped).named()
  }
  arguments(..named)
}

#let with-call-args(result, call) = {
  result.args = with-args(result.at("args", default: none), ..call.named())
  result
}

/// A quantity from a value. Without `info`, the digits are created from the
/// value and uncertainty, with the power of ten `e` (auto: from the value).
#let make-quantity(value, uncertainty: none, unit: none, info: auto, e: auto, round: none, args: arguments()) = (
  float: value,
  uncertainty: uncertainty,
  info: if info == auto { create-info(value, uncertainty, if e == auto { result-e(value) } else { e }) } else { info },
  round: round,
  unit: unit,
  args: args,
)

/// The result of the operation `head` on `operands`. By default it is rounded
/// to the significant figures of the operands (`round`), keeps them as its
/// history (`source`) and takes their arguments (`args`).
#let make-result(head, operands, value, uncertainty, unit: none, round: auto, e: auto, source: auto, args: auto) = {
  let round = if round == auto { get-sig-figs(operands) } else { round }
  flag-special((
    float: value,
    uncertainty: uncertainty,
    info: create-info(value, uncertainty, if e == auto { result-e(value, round: round) } else { e }),
    round: round,
    unit: unit,
    constant: operands.all(is-constant),
    source: if source == auto { make-source(head, operands) } else { source },
    args: if args == auto { merge-args(operands, unit: unit) } else { args },
  ))
}

#let assert-usable(data) = {
  assert(
    not is-undefined(data),
    message: "zcalc: an operand is undefined (e.g. a division by zero), it cannot be used in another calculation.",
  )
  assert(not is-infinite(data), message: "zcalc: an operand is infinite, it cannot be used in another calculation.")
  data
}

#let create-result-metadata(value) = [#metadata(value)<calc-result>]

#let default-state = (
  preferred-units: (),
)

#let zcalc-state = state("zcalc-state", default-state)

#let normalise-quantity(candidate, allow-special: false) = {
  let t = type(candidate)
  let data = retrieve-metadata(candidate)
  if data == none {
    if t == dictionary {
      data = candidate
    } else if (t == int or t == float or t == str or t == content) {
      data = num-metadata(parse-numeral(candidate), candidate, arguments())
    }
  }
  if data != none and data.at("float", default: none) == none and "info" in data {
    data.float = as-float(data)
    data.uncertainty = as-uncertainty(data)
    data = flag-special(data)
  }
  if data != none and not allow-special { assert-usable(data) }
  data
}

#let normalise-constant(candidate) = {
  let data = normalise-quantity(candidate, allow-special: true)
  assert(not is-undefined(data), message: "zcalc: a constant cannot be undefined.")
  data.constant = true
  data
}

#let numeric-start = regex("^[-+−]?(\\d+([.,]\\d*)?|[.,]\\d+)")

/// Whether a string starts like a number ("1.2", "-3,5", "2.5+-0.1", ...).
#let looks-numeric(s) = s.trim().match(numeric-start) != none

/// Reads a number, a string like "1.2+-0.1", a zero number or quantity or a
/// zcalc result as `(float, uncertainty, unit, data)`, where `data` is the
/// quantity for further calculations (none for a plain int or float).
/// Undefined and infinite results are only read with `allow-special: true`.
#let read-value(value, allow-special: false) = {
  if type(value) in (int, float) {
    return (float: float(value), uncertainty: none, unit: none, data: none)
  }
  if type(value) == str {
    if not looks-numeric(value) { panic("cannot interpret " + repr(value) + " as a number.") }
    value = value.trim()
  }
  let readable = type(value) in (str, content) or (type(value) == dictionary and ("info" in value or "float" in value))
  let data = if readable { normalise-quantity(value, allow-special: allow-special) }
  if data == none {
    panic(
      "cannot interpret "
        + repr(value)
        + " as a number. Use floats, zero numbers/quantities, zero-calc results or strings like \"1.2+-0.1\".",
    )
  }
  (float: float(as-float(data)), uncertainty: as-uncertainty(data), unit: units.unit-of(data), data: data)
}

#let normalise-quantities(quantities) = quantities.map(candidate => normalise-quantity(candidate))
