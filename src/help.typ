// The body of `help`; `id` keeps the labels of every call unique.
#let help-impl(id, ..args) = {
  import "@preview/tidy:0.4.3"
  import "../../zero/src/zero.typ" as zero
  import "zero-calc.typ" as zcalc

  let scope = dictionary(zero) + (zcalc: zcalc)
  // the documented namespaces and the files (next to this one) whose doc comments they show, "" is `zcalc` itself
  let namespaces = (
    "display": ("display.typ",),
    "equation": ("equation.typ",),
    "": ("zcalc.typ", "help.typ"),
  )
  let parse(namespace) = tidy.parse-module(
    namespaces.at(namespace).map(read).join("\n"),
    name: if namespace == "" { "zcalc" } else { "zcalc." + namespace },
    scope: scope,
    label-prefix: "zcalc-help-" + id + "-" + namespace + "-",
  )
  let render(module) = [
    #heading(module.name, depth: 2)
    #label(module.label-prefix)
    #tidy.show-module(
      module,
      first-heading-level: 2,
      sort-functions: false,
      show-module-name: false,
    )]

  let help-box(body) = block(
    width: 100%,
    inset: 1em,
    stroke: luma(170),
    fill: luma(250),
    radius: 3pt,
    breakable: true,
    {
      block(text(1.4em, weight: "bold")[zero-calc #h(1fr) help])
      body
    },
  )

  let names = args.pos()
  if names.len() == 0 {
    return help-box(
      (
        [Modules:],
        list(..namespaces
          .keys()
          .map(x => link(label("zcalc-help-" + id + "-" + x + "-"), if x == "" { "zcalc" } else { "zcalc." + x }))),
        v(2em),
        ..namespaces.keys().map(namespace => render(parse(namespace))),
      ).join(),
    )
  }

  let name = names.first()
  assert.eq(
    type(name),
    str,
    message: "zcalc.help: expected a name like \"div\" or \"display.method\", got " + repr(name),
  )
  let name = name.trim().trim("zcalc.", at: start)
  if name in namespaces and name != "" {
    return help-box(render(parse(name)))
  }

  let parameter = none
  let match = name.match(regex("^(.*)\((.*)\)$"))
  if match != none {
    name = match.captures.first()
    parameter = match.captures.last().trim()
    if parameter == "" { parameter = none }
  }
  let parts = name.split(".")
  let definition = parts.pop()
  let namespace = parts.join(".", default: "")
  assert(namespace in namespaces, message: "zcalc.help: there is no namespace `zcalc." + namespace + "`")

  let module = parse(namespace)
  let function = module.functions.find(f => f.name == definition)
  let variable = module.variables.find(v => v.name == definition)
  let path = if namespace == "" { "zcalc." + definition } else { "zcalc." + namespace + "." + definition }
  assert(function != none or variable != none, message: "zcalc.help: there is no documented definition `" + path + "`")

  if function == none {
    module.functions = ()
    module.variables = (variable,)
    return help-box(render(module))
  }
  if parameter != none {
    let key = if parameter in function.args { parameter } else { ".." + parameter }
    assert(key in function.args, message: "zcalc.help: `" + path + "` has no parameter `" + parameter + "`")
    function.args = ((key): function.args.at(key))
  }
  module.functions = (function,)
  module.variables = ()

  help-box(render(module))
}

/// Prints the documentation of zero-calc into your document.
///
/// Call it without arguments for the whole documentation, or with a name for one
/// function. Delete the call when you are done.
///
/// ```typ
/// #zcalc.help()                         // everything
/// #zcalc.help("div")                    // one function
/// #zcalc.help("display.method")         // a function in a namespace
/// #zcalc.help("display")                // a whole namespace
/// #zcalc.help("display.method(depth)")  // one parameter
/// ```
/// -> content
#let help(
  /// What to show: `"div"`, `"display.method"`, a namespace like `"display"`,
  /// or a parameter like `"div(convert-si)"`. Nothing shows everything.
  /// -> str
  ..args,
) = {
  // every call gets its own labels, so help can be called more than once in a document
  let calls = counter("zcalc-help")
  [#calls.step()#context help-impl(str(calls.get().first()), ..args)]
}
