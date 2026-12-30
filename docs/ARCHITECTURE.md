# Architecture

This project is a demonstration of multi-stage programming with BER MetaOCaml: a program that writes a program and then runs it. The [README](../README.md) teaches the staging itself. This document explains how the code is laid out and how dune and opam are wired to a compiler that is not stock OCaml. The wiring has several non-obvious parts, collected under [Tricky parts](#tricky-parts); code comments elsewhere point here rather than repeat them.

## The lessons

Each lesson is one module of the library `merry_fxmas`. Lessons 1 to 3 each have a program in `bin/` that generates code and runs it in the same process; lesson 4 generates code while the project is built (see [Generating at build time](#generating-at-build-time)). The library never runs generated code; it only builds or prints it.

```mermaid
flowchart LR
    subgraph Stage1["Stage 1: generation"]
        G["a generator<br/>recursion, matching, string building"] --> C["a code value"]
    end
    subgraph Stage2["Stage 2: Runcode.run"]
        C --> T["type-check and compile<br/>via the in-process toplevel"] --> X["execute bytecode"]
    end
```

- **`Countdown`** unrolls a recursion. It takes a plain `int`, and any `n <= 0` is an empty countdown; it is kept as simple as possible because it is the first staged code a reader meets.
- **`Power`** offers three strategies for the same function. `Squaring_duplicated` is wrong on purpose (correct result, wasted work): it is the lesson.
- **`Carol`** is an interpreter and a compiler for one small language. Both start from `lines`, which resolves everything that does not depend on the name: it unrolls countdowns, turns counts into text and joins neighbouring known text. They differ only in what they do with the resulting pieces. A new kind of verse is therefore added once, in `lines`.
- **`Offline`** prints a code value as an OCaml definition, for compiling later.

Two types carry rules that would otherwise need checks:

- `Nat.t` is a `private int` that is never negative. Programs parse their arguments into it, so no generator has to decide what a negative exponent means. `Nat.unary` and `Nat.binary` give the cases of each recursion, and the compiler checks that generators handle them all.
- `'count Carol.part` is parameterized by whether a count is available. In `Sing` the parameter is the empty type `no_count`, so a `Count` outside a countdown cannot be written, and `lines` dismisses the case with a refutation (`.`) instead of an error.

A third, MetaOCaml's own `'a Codelib.closed_code`, only helps. `Codelib.format_code` takes nothing else, so code has to go through `Codelib.close_code` before it is printed; but it is that function's default setting, not the type, that refuses code depending on a value of the generating process. `Offline.print_definition` therefore does both steps itself, and a law in `laws.ml` holds the refusal.

## Layout and dependencies

```mermaid
flowchart BT
    META["metaocaml<br/>(findlib, from base-metaocaml-ocamlfind)"]
    CL["compiler-libs.bytecomp<br/>compiler-libs.toplevel"]
    MB["metaocaml_byte<br/>src/metaocaml_byte/dune (no modules)"]
    L["merry_fxmas<br/>src/: Nat, Countdown, Power, Carol, Offline"]
    E["programs<br/>bin/"]
    T["tests and benchmark<br/>test/, bench/"]
    CL --> MB
    META --> MB
    MB --> L
    MB --> E
    MB --> T
    L --> E
    L --> T
```

| Path | Role |
| --- | --- |
| `src/metaocaml_byte/dune` | Library `metaocaml_byte`: no code, only the correct set and order of link dependencies for MetaOCaml in bytecode. Everything that builds or runs staged code depends on this instead of on `metaocaml` directly. |
| `src/nat.ml` | Natural numbers and the views that generators recurse over. |
| `src/countdown.ml`, `src/power.ml`, `src/carol.ml` | The generators of lessons 1 to 3. |
| `src/offline.ml` | Lesson 4: printing generated code to a file. |
| `bin/main.ml`, `bin/power.ml`, `bin/carol.ml` | The programs `merry-fxmas`, `merry-fxmas-power` and `merry-fxmas-carol`. |
| `bin/shown.ml`, `bin/command_line.ml` | What the last two share: showing code and running it, and reading arguments. |
| `standalone/` | Lesson 4's build-time generator, the committed `song.ml` it writes, and the native program `merry-fxmas-standalone`. |
| `solutions/solutions.ml` | Answers to the README's exercises. |
| `test/` | See [What each test guards](#what-each-test-guards). |
| `bench/bench.ml` | In bytecode: time saved per call against time spent compiling. Run by hand; its figures vary, so nothing checks them. |
| `bench/native.ml` | The same contest in native code, with functions generated when it was built. `bench/contest/` holds the ordinary functions and the stopwatch for both. |
| `dune-project` | Single source of package metadata; `merry-fxmas.opam` is generated from it. |
| `.github/workflows/CI.yml` | Lints, builds, tests and runs on Linux and macOS. |

The generators live in a library, separate from the programs, so that tests can inspect the code values directly.

## What each test guards

| Test | Guards | Would miss |
| --- | --- | --- |
| `main.expected` | The installed program's complete output. | Work moving between stages: the output stays the same. |
| `generated_code.ml` | The code each lesson generates, edge cases included. | Nothing about the code, but it does not show that the code is right. |
| `laws.ml` | On random inputs, or on all of them where they are few: that generated code computes what it should, that each strategy of lesson 2 multiplies as often as it should, that a carol written to a file still sings the same, and that lesson 3's compiler regenerates lesson 1's code. | Whatever no random input happened to reach; it is not a proof. |
| `programs.ml` | That the programs use their arguments, refuse bad ones, and exit as they should. | Where an output comes from: ordinary code would print the same. See below. |
| `answers.ml` | That the answers to the exercises are right, and the code they generate. | Whether the exercises are good ones. |
| `readme_check.ml` | That the README's examples are true. | Prose, and the benchmark figures. |

An intended change to an expected file, or to the README's outputs, is accepted with `dune promote`.

`test/support/` holds what `laws.ml` and `answers.ml` share. Its `sing` is a second, naive implementation of carols: the interpreter and the compiler both begin with `Carol.lines`, so comparing them with each other would not show a fault there.

Some mistakes no test can see, since the output stays the same. The build refuses them instead:

- **Showing generated code and then running something else.** `Shown.run` prints a code value and runs that same value. A program that then calls the interpreter leaves the result of `Shown.run` unused, and an unused variable is an error in a development build. (It is not one in a release build, and nothing stops someone who discards the result on purpose.)
- **A standalone program that is not native.** Its song is a library with native code only, which a bytecode program cannot link.

The programs refuse a count or exponent above 10,000. Generated code grows with that number, and so does the time to compile it: 10,000 takes about 2 seconds, 100,000 about 25, and a billion exhausts the stack. The limit is in `bin/command_line.ml`; the generators themselves have none.

`dune exec ./test/mutants.exe` tests all this. It puts one fault at a time into a copy of the project and requires that the right test fails, or that the build refuses the copy. It is not part of `dune test`, because it runs the whole suite once for each fault. The copies are in `_build/mutants/`.

`dune build` compiles the tests without running them, so that a failing test does not stop anyone from building. That is why the tests with an expected file are written as `runtest` actions and not as `(test)` stanzas: dune counts the output of such a stanza among the things to build.

### How the README is checked

[`mdx`](https://github.com/realworldocaml/mdx) is the usual tool for this. It does not work for this README: `ocaml-mdx test` (2.7.0) brings its own toplevel, which shows every code value as `<abstr>` and cannot run `Runcode.run`. `readme_check.ml` uses the real `metaocaml`.

`readme_check.ml` prints the README with every example corrected, and dune diffs that against the real one. So a wrong output appears as a diff that can be promoted. It handles three kinds of fenced block:

- An `ocaml` block starting with `# ` is a toplevel session. All sessions are fed in order to one `metaocaml` process, so later ones can use earlier definitions. A marker printed between phrases separates the answers.
- Any other `ocaml` block is an excerpt, and must occur, as whole lines, in the source file most recently linked to in the text above it. A missing excerpt is an error, not a diff, since there is nothing to correct it to.
- In a `console` block, output shown under `$ dune exec PROGRAM` is replaced by what the program prints. Commands shown without output, such as the setup steps, are not run. Output under any other command is an error, because nothing would be checking it.

Any other kind of block, except a `mermaid` diagram, is an error. The compiler colours its messages when `dune test` runs in a terminal, so the rule in `test/dune` turns colour off.

A line `...` in shown output stands for any number of lines.

## Tricky parts

### The compiler is the dependency

BER MetaOCaml is a patched OCaml compiler, published in opam as the compiler variant `ocaml-variants.5.3.0+BER` (release N153). It cannot be installed as a library into an existing switch; it has to be the switch's compiler. That is why the README creates a dedicated local switch and CI passes it to `ocaml/setup-ocaml` as `ocaml-compiler`. In CI, setup-ocaml caches the switch, so the compiler (the slow part) is rebuilt only on a cache miss; the other dependencies are deliberately installed fresh on every run, so that upstream changes surface instead of hiding behind a stale cache.

### No `metaocamlc` needed

The project used to build with `ocamlbuild -ocamlc metaocamlc`. `metaocamlc` is only a small C wrapper around the patched `ocamlc` that adds `-open Codelib` and, when linking, the MetaOCaml archives. Neither is needed under dune:

- The patched compiler parses `.< >.` and `.~` by default (`Clflags.metaocaml_mode` starts out `true`), so the plain `ocamlc` that dune invokes understands staging syntax.
- `-open Codelib` is replaced by naming `Codelib.code` explicitly in the `.mli` files.
- The archives come from the findlib library `metaocaml`, through `metaocaml_byte`.

### The `metaocaml` findlib library needs `ocamlfind`

The `metaocaml` library's `META` file is installed by the opam package `base-metaocaml-ocamlfind`, but only if `ocamlfind` is installed: `ocamlfind` is merely an optional dependency (depopt) of it. Without `ocamlfind`, dune reports `Library "metaocaml" not found`. So `dune-project` lists `ocamlfind` as a dependency even though dune never runs it. When `ocamlfind` arrives after `base-metaocaml-ocamlfind`, opam reinstalls the latter, which then writes the `META`.

`base-metaocaml-ocamlfind` is itself already a dependency of the compiler package; `dune-project` names it anyway because this project relies on its `META` directly.

### Dune ignores `requires(byte)`

The `META` declares:

```
requires = "compiler-libs.common"
requires(byte) = "compiler-libs.bytecomp compiler-libs.toplevel"
archive(byte) = "metalib.cma berstart.cmo"
```

Dune honours the `archive(byte)` predicate but does not take dependencies from predicate-qualified `requires(byte)`. Depending on `metaocaml` alone, linking fails with `No implementation provided for ... Toploop` and `Errors`. `src/metaocaml_byte/dune` restores the missing dependencies once, as a library with no modules:

```
(library
 (name metaocaml_byte)
 (modules)
 (libraries compiler-libs.bytecomp compiler-libs.toplevel metaocaml))
```

Their order in that list matters: with `metaocaml` first, linking fails with `Wrong link order: "Berstart" ... depends on "Toploop"`. Because every stanza that builds or runs staged code depends on `metaocaml_byte`, the correct link order comes from the dependency graph, and no executable has to repeat it. Do not add `metaocaml` directly to a stanza's `libraries`.

### Bytecode only

`Runcode.run` compiles the generated code with the toplevel machinery (`Toploop`) inside the running process and executes the resulting bytecode. That machinery exists only in bytecode programs, so every library, executable and test that touches staged code is `(modes byte)`. `berstart.cmo`, linked ahead of the program's own modules, initialises the toplevel environment before `main.ml` runs.

You may notice `_build/default/bin/main.exe` alongside `main.bc`. Dune still provides a `.exe` target for a byte-only executable, building it with `ocamlc -output-complete-exe`: it is bytecode with the runtime embedded, not native code, so it runs correctly too.

BER MetaOCaml also offers `Runnative`, which runs `ocamlopt -shared` on the generated code at run time and loads the result with `Dynlink`; this project does not use it.

### Generating at build time

`standalone/generate.ml` is a bytecode program like the others, but dune runs it as a build rule, and what it prints is OCaml source. The programs built from such source, `standalone/main.ml` and `bench/native.ml`, are native and are linked without MetaOCaml. The `dune` stanzas ensure that: `standalone/main.ml` has only `song`, and `bench/native.ml` has only `contest`, neither of which uses a library.

Building also writes `standalone/song.ml` into the source tree, where it is committed so that readers can see it. The program is always built from what the generator writes now, in release builds too: those skip plain `(mode promote)` rules, but not one that says `(only ...)`. CI fails if the committed copy is a different one. `bench/powers.ml` is only built, since nobody needs to read it.

In `bench/generate_powers.ml` the generated code mentions the constructors `Contest.Loop` and `Contest.Halving`. That works because `contest` is a library of its own (see [Brackets and locally defined types](#brackets-and-locally-defined-types)), and because the native program links it too.

### Generated opam file is promoted by hand

Since dune 3.23, generated `.opam` files are not promoted into the source tree automatically. `dune build @opam` (and `dune test`) produce the file and report a diff against the committed one; `dune promote` accepts it. What it writes is the file as it was built then: an edit made to the same file in between is lost, so run the build or test again first. CI runs `dune build @opam` as its own step, so a stale `merry-fxmas.opam` fails with an obvious name.

### Brackets and locally defined types

A BER MetaOCaml restriction worth knowing before extending the generator: data constructors and record labels used inside brackets must come from separately compiled modules. A `type t = A` declared in the same file cannot be used as `.< A >.`; move such types to their own module.

## Possible upstream fixes

Two of the workarounds above exist because of how `base-metaocaml-ocamlfind` (in ocaml/opam-repository, with its `META` in ocaml/opam-source-archives) packages the `META`. This project has not reported either; search for an existing issue before filing one.

- Its install step runs `ocamlfind install` only when `ocamlfind` is installed. Copying the `META` into place unconditionally would remove the need for the `ocamlfind` dependency.
- Its `META` uses `requires(byte)` and `requires(native)`, which dune does not evaluate. Splitting it into subpackages (a common part, a bytecode runner requiring the toplevel, a native runner requiring `dynlink`) would make `metaocaml_byte` unnecessary.

If either lands, delete the corresponding workaround and its section here.
