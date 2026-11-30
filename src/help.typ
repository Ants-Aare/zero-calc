
/// Prints the documentation of zero-calc into your document.
///
/// Call it without arguments for the whole documentation, with a name for one
/// function, or with `search` to find functions. Delete the call when you are done.
///
/// ```typ
/// #zcalc.help()                         // everything
/// #zcalc.help("div")                    // one function
/// #zcalc.help("display.method")         // a function in a namespace
/// #zcalc.help("display")                // a whole namespace
/// #zcalc.help("display.method(depth)")  // one parameter
/// #zcalc.help(search: "unit")           // all functions that mention "unit"
/// ```
/// -> content
#let help(
  /// What to show: `"div"`, `"display.method"`, a namespace like `"display"`,
  /// or a parameter like `"div(convert-si)"`. Nothing shows everything.
  /// -> str
  ..args,
) = {
  import "@preview/tidy:0.4.3"
  import "@preview/zero:0.7.1" as zero
  import "zero-calc.typ" as zcalc

  let scope = dictionary(zero) + (zcalc: zcalc)
  let parse(namespace) = tidy.parse-module(
    namespaces.at(namespace).map(read).join("\n"),
    name: if namespace == "" { "zcalc" } else { "zcalc." + namespace },
    scope: scope,
    label-prefix: "zcalc-help-" + namespace + "-",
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

  let names = args.pos()
  if names.len() == 0 {
    return help-box(
      (
        [Modules:],
        list(..namespaces
          .keys()
          .map(x => link(label("zcalc-help-" + x + "-"), if x == "" { "zcalc" } else { "zcalc." + x }))),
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

  // "display.method(depth)" -> namespace "display", definition "method", parameter "depth"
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
