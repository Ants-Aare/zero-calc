#import "@preview/parsely:0.1.1"
#import "../../zero/src/zero.typ": impl.utility.retrieve-metadata
#import "utility.typ"
#import "utility-display.typ"
#import "operations.typ"

#let symbol-names = (
  math.alpha: "alpha",
  math.Alpha: "Alpha",
  math.beta: "beta",
  math.Beta: "Beta",
  math.gamma: "gamma",
  math.Gamma: "Gamma",
  math.delta: "delta",
  math.Delta: "Delta",
  math.epsilon: "epsilon",
  math.Epsilon: "Epsilon",
  math.zeta: "zeta",
  math.Zeta: "Zeta",
  math.eta: "eta",
  math.Eta: "Eta",
  math.theta: "theta",
  math.Theta: "Theta",
  math.iota: "iota",
  math.Iota: "Iota",
  math.kappa: "kappa",
  math.Kappa: "Kappa",
  math.lambda: "lambda",
  math.Lambda: "Lambda",
  math.mu: "mu",
  math.Mu: "Mu",
  math.nu: "nu",
  math.Nu: "Nu",
  math.xi: "xi",
  math.Xi: "Xi",
  math.omicron: "omicron",
  math.Omicron: "Omicron",
  math.pi: "pi",
  math.Pi: "Pi",
  math.rho: "rho",
  math.Rho: "Rho",
  math.sigma: "sigma",
  math.Sigma: "Sigma",
  math.tau: "tau",
  math.Tau: "Tau",
  math.upsilon: "upsilon",
  math.Upsilon: "Upsilon",
  math.phi: "phi",
  math.Phi: "Phi",
  math.chi: "chi",
  math.Chi: "Chi",
  math.psi: "psi",
  math.Psi: "Psi",
  math.omega: "omega",
  math.Omega: "Omega",
)


#let valid-number-regex = regex("[+\-]?(\d+\.\d*|\d*\.\d+|\d+)([e][+\-]?\d+)?")
#let invisible-symbols = regex("[, \)]")
#let illegal-symbols = regex("[.−\(]")

#let to-str(content) = {
  if content == none {
    return none
  } else if type(content) == str {
    content
  } else if content.has("text") {
    // operators like `exp` or `max` (math.op) hold content, not a string
    if type(content.text) != str {
      to-str(content.text)
    } else {
      symbol-names.at(content.text, default: content.text)
    }
  } else if content.func() == math.attach {
    (
      to-str(content.base) + "-",
      to-str(content.at("b", default: none)),
      to-str(content.at("br", default: none)),
      to-str(content.at("bl", default: none)),
      to-str(content.at("t", default: none)),
      to-str(content.at("tr", default: none)),
      to-str(content.at("tl", default: none)),
    )
      .filter(x => x != none)
      .join()
  } else if content.has("children") {
    content.children.map(to-str).join("")
  } else if content.has("body") {
    to-str(content.body)
  } else if content == [ ] {
    "-"
  }
}

// the name of a variable written in math, e.g. `K-M` for $K_M$
#let leaf-name(it) = to-str(it).replace(invisible-symbols, "").replace(illegal-symbols, "-")

// the constants that can be written in an equation
#let constants = (e: calc.e, pi: calc.pi, tau: calc.tau)

// math functions written as a prefix and the operation they stand for
#let functions = (
  ln: "ln",
  exp: "exp",
  sin: "sin",
  cos: "cos",
  tan: "tan",
  arcsin: "asin",
  arccos: "acos",
  arctan: "atan",
)

#let grammar = (
  eq: (infix: $=$, prec: 0),

  add: (infix: $+$, prec: 1, assoc: true),
  sub: (infix: $-$, prec: 1),
  pos: (prefix: $+$, prec: 2),
  neg: (prefix: $-$, prec: 2),

  times: (infix: $times$, prec: 2, assoc: true),
  dot: (infix: $dot$, prec: 2),
  mul: (infix: none, prec: 2.5, assoc: true),

  group: (match: $(parsely.slot("expr*"))$),
  frac: (match: math.frac),
  abs: (match: $abs(parsely.slot("value*"))$),
  abs-bars: (match: $|parsely.slot("value*")|$),

  pow: (
    match: math.attach,
    guard: slots => "t" in slots,
    rewrite: ((slots,)) => {
      let (base, t, ..rest) = slots
      let base = if rest.len() == 0 { base } else { math.attach(base, ..rest) }
      (head: "pow", args: (base, t), slots: (:))
    },
  ),

  root: (match: math.root(parsely.slot("index", guard: it => it != none), parsely.slot("radicand"))),
  sqrt: (match: $sqrt(parsely.slot("radicand"))$),

  ln: (prefix: $ln$, prec: 10),
  log: (prefix: $log_parsely.slot("base")$, prec: 10),
  log10: (prefix: $log$, prec: 10),
  exp: (prefix: $exp$, prec: 10),

  sin: (prefix: $sin$, prec: 10),
  cos: (prefix: $cos$, prec: 10),
  tan: (prefix: $tan$, prec: 10),
  arcsin: (prefix: $arcsin$, prec: 10),
  arccos: (prefix: $arccos$, prec: 10),
  arctan: (prefix: $arctan$, prec: 10),
  call: (match: $parsely.slot("fn") parsely.tight (parsely.slot("args*"))$),

  delta: (prefix: $delta$, prec: 3),
  Delta: (prefix: $Delta$, prec: 3),
)

#let resolve-leaf-node(it, vars) = {
  let content-to-str = to-str(it)
  let variable-name = leaf-name(it)
  let variable = vars.at(variable-name, default: none)
  let quantity = if variable == none {
    if variable-name in constants { operations.normalise-constant(constants.at(variable-name)) }
  } else if variable != none {
    if type(variable) == function {
      let result = variable(..vars)
      let candidate = retrieve-metadata(result)
      if candidate != none {
        candidate
      } else {
        result
      }
    } else if variable == auto {
      variable
    } else {
      operations.normalise-quantity(variable)
    }
  }

  if (quantity == none) {
    let number-match = content-to-str.match(valid-number-regex)
    if (number-match != none) and (number-match.start == 0) and (number-match.end == content-to-str.len()) {
      quantity = operations.normalise-constant(content-to-str)
    }
  }

  if quantity == none {
    panic(
      "please consider adding a variable called \"" + variable-name + "\"",
      "cannot evaluate symbol: " + repr(it),
    )
  }
  quantity.boundary = true
  return quantity
}

#let apply-operations((head, args, slots), vars) = {
  if (head == "eq") {
    if type(args.at(0)) == content and type(args.at(1)) == dictionary {
      return args.at(1)
    } else if type(args.at(1)) == content and type(args.at(0)) == dictionary {
      return args.at(0)
    } else {
      panic("can't find equation branch to calculate")
    }
  }

  if head == "delta" {
    return resolve-leaf-node($delta-$ + args.first(), vars)
  } else if head == "Delta" {
    return resolve-leaf-node($Delta-$ + args.first(), vars)
  }

  if (head == "call") {
    return resolve-leaf-node(((slots.fn, [-]) + slots.values().slice(1)).join(), vars)
  }

  args = args.map(x => if type(x) == dictionary { x } else { resolve-leaf-node(x, vars) })
  slots = slots.map(x => if type(x) == dictionary { x } else { resolve-leaf-node(x, vars) })
  if head == "add" or head == "pos" {
    operations.add(args)
  } else if head == "sub" {
    operations.sub(args.first(), args.slice(1))
  } else if head == "neg" {
    operations.neg(args.first())
  } else if head == "mul" or head == "dot" or head == "times" {
    operations.mul(args)
  } else if (head == "frac") {
    operations.div(slots.num, slots.denom)
  } else if head == "abs" or head == "abs-bars" {
    operations.abs(slots.value)
  } else if head == "pow" {
    operations.pow(..args)
  } else if head == "exp" {
    operations.exp(args.first())
  } else if head == "group" {
    slots.expr
  } else if head == "root" {
    operations.root(slots.radicand, slots.index)
  } else if head == "sqrt" {
    operations.sqrt(slots.radicand)
  } else if head == "ln" {
    operations.ln(..args)
  } else if head == "log10" or head == "log" {
    operations.log(args.first(), slots.at("base", default: operations.normalise-constant(10)))
  } else if head == "sin" {
    operations.sin(args.first())
  } else if head == "cos" {
    operations.cos(args.first())
  } else if head == "tan" {
    operations.tan(args.first())
  } else if head == "asin" or head == "arcsin" {
    operations.asin(args.first())
  } else if head == "acos" or head == "arccos" {
    operations.acos(args.first())
  } else if head == "atan" or head == "arctan" {
    operations.atan(args.first())
  } else {
    panic(head)
  }
}

#let calculate-tree(tree, ..values) = {
  let variables = values.named()
  let result = parsely.walk(
    tree,
    post: it => apply-operations(it, variables),
  )
  result.boundary = true
  utility-display.display-info(result)
}

#let pair-bars(body) = {
  if type(body) != content or not body.has("children") { return body }
  let is-bar(it) = type(it) == content and it.has("text") and it.text in ("|", "∣")
  let children = body.children
  // bars around the whole sequence are matched by the grammar already
  if children.filter(is-bar).len() == 2 and is-bar(children.first()) and is-bar(children.last()) { return body }
  let out = ()
  let open = none
  for child in children.map(pair-bars) {
    if is-bar(child) and open == none {
      open = out.len()
      out.push(child)
    } else if is-bar(child) {
      let inner = out.slice(open + 1)
      out = out.slice(0, open)
      out.push(math.abs(inner.join()))
      open = none
    } else {
      out.push(child)
    }
  }
  out.join()
}

// Convert a parsely tree into plain data. Returns (node, labels) where
// labels is an array of (name, content) pairs for every variable.
#let to-data(node) = {
  let many(children) = {
    let nodes = ()
    let labels = ()
    for child in children {
      let (n, l) = to-data(child)
      nodes.push(n)
      labels += l
    }
    (nodes, labels)
  }
  let op(name, children) = {
    let (nodes, labels) = many(children)
    ((op: name, args: nodes), labels)
  }

  if type(node) == content {
    let text = to-str(node)
    let number = text.match(valid-number-regex)
    if number != none and number.start == 0 and number.end == text.len() {
      return ((num: float(text.replace(",", "."))), ())
    }
    let name = leaf-name(node)
    return ((var: name), ((name, math.equation(block: false, node)),))
  }

  let (head, args, slots) = node
  if head == "eq" { panic("an equation may only contain one `=`") }
  if head in ("pos", "group") { return to-data(if head == "pos" { args.first() } else { slots.expr }) }
  if head in ("delta", "Delta") {
    let symbol = if head == "delta" { sym.delta } else { sym.Delta }
    let name = head + "-" + leaf-name(args.first())
    return ((var: name), ((name, math.equation(block: false, symbol + args.first())),))
  }
  if head == "add" { return op("add", args) }
  if head == "sub" { return op("sub", args) }
  if head == "neg" { return op("neg", args) }
  if head in ("mul", "dot", "times") { return op("mul", args) }
  if head == "frac" { return op("div", (slots.num, slots.denom)) }
  if head == "pow" { return op("pow", args) }
  if head == "sqrt" { return op("sqrt", (slots.radicand,)) }
  if head == "root" { return op("root", (slots.radicand, slots.index)) }
  if head in ("abs", "abs-bars") { return op("abs", (slots.value,)) }
  if head == "log10" {
    let (value, labels) = to-data(args.first())
    return ((op: "log", args: (value, (num: 10.0))), labels)
  }
  if head == "log" { return op("log", (args.first(), slots.base)) }
  if head in functions { return op(functions.at(head), args) }
  if head == "call" {
    let (argument, labels) = to-data(slots.args)
    let name = leaf-name(slots.fn)
    return ((call: name, args: (argument,)), labels + ((name, math.equation(block: false, slots.fn)),))
  }
  panic("cannot convert `" + head + "` into a tree")
}

// Variable names of a tree in order of first appearance.
#let variable-names(node) = {
  if "var" in node { return (node.var,) }
  if "args" in node { return node.args.map(variable-names).flatten().dedup() }
  ()
}

/// The structure of a math equation as plain data, for tools that work with the
/// equation itself instead of calculating it (e.g. fitting).
///
/// Returns a dictionary `(lhs, rhs, variables, labels)`: `lhs` and `rhs` are nodes
/// (`lhs` is `none` without `=`), `variables` lists the variable names of the right
/// side in order of appearance and `labels` maps every name to its math content.
///
/// Reached as `zcalc.impl.arithmetic.tree`; variable names follow `zcalc.equation.define`.
///
/// ```example
/// #let t = zcalc.impl.arithmetic.tree($v(S) = (V S)/(K_M + S)$)
/// #repr(t.variables) \
/// #t.rhs.op
/// ```
/// -> dictionary
#let tree(
  /// The equation, e.g. `$v(S) = (V S)/(K_M + S)$`.
  /// -> content
  math-equation,
) = {
  assert(
    type(math-equation) == content and math-equation.func() == math.equation,
    message: "arithmetic.tree: expected a math equation, got " + repr(math-equation),
  )
  let math-equation = math.equation(block: math-equation.block, pair-bars(math-equation.body))
  let result = parsely.parse(math-equation, grammar)
  assert(result.rest == none, message: "arithmetic.tree: could not parse " + repr(result.rest))
  let parsed = result.tree
  let (lhs, rhs) = if type(parsed) == dictionary and parsed.head == "eq" { parsed.args } else { (none, parsed) }
  let (rhs, labels) = to-data(rhs)
  if lhs != none {
    let (converted, lhs-labels) = to-data(lhs)
    lhs = converted
    labels += lhs-labels
  }
  (lhs: lhs, rhs: rhs, variables: variable-names(rhs), labels: labels.dedup(key: ((name, _)) => name).to-dict())
}
