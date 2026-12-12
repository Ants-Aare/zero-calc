#import "@preview/zero:0.7.1"
#import "@preview/parsely:0.1.1"
#import "arithmetic.typ"
#import "utility.typ"
#import "display.typ"

/// Turns a math equation into a function of its variables, which calculates with zcalc.
///
/// Call the returned function with the variables as named arguments. Variable
/// names are taken from the math: $m$ is `m`, $K_M$ is `K-M`, $Delta x$ is `Delta-x`,
/// $f(x)$ is `f-x`. Numbers written in the equation are constants. A variable may
/// itself be a function from `define`; it gets the same variables.
/// Supported: `+ - times dot`, fractions, implicit products, powers, `sqrt`, `root`,
/// `abs` and `|x|`, `ln`, `log`, `log_b`, `exp`, `sin cos tan`, `arcsin arccos arctan`,
/// $pi$ and $e$. The left side of `=` is ignored.
///
/// ```example
/// #let kinetic = zcalc.equation.define($E = 1/2 m v^2$)
/// #let E = kinetic(m: zi.kg("10.0+-0.1"), v: zi.m-s("6.0+-0.2"))
/// #zcalc.display.method(E)
/// ```
/// -> function
#let define(
  /// The equation, e.g. `$E = 1/2 m v^2$`.
  /// -> content
  math-equation,
) = {
  let type = type(math-equation)
  if type == content and math-equation.func() == math.equation {
    let math-equation = math.equation(block: math-equation.block, arithmetic.pair-bars(math-equation.body))
    let (tree, rest) = parsely.parse(math-equation, arithmetic.grammar)
    return arithmetic.calculate-tree.with(tree)
  }
}
