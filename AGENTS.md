# AGENTS.md

Instructions for anyone, human or coding agent, changing this repository. Read [README.md](README.md) for what the project teaches and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how the build is wired; this file is the short list of rules and the checks to run.

## What this is

A short course in multi-stage programming with BER MetaOCaml, in four lessons: `src/countdown.ml`, `src/power.ml` and `src/carol.ml` generate code, and the programs in `bin/` compile and run it; `standalone/` generates code at build time instead and ships it as a native program. The README is a tutorial, so its correctness and clarity matter as much as the code's.

## Environment

The compiler is BER MetaOCaml, opam package `ocaml-variants.5.3.0+BER`, in a switch local to the checkout (`_opam/`, git-ignored):

```console
$ opam switch create . ocaml-variants.5.3.0+BER --deps-only --with-test
$ eval $(opam env)
```

Run every command below inside that switch. A stock OCaml compiler cannot parse `.< >.` or `.~`.

## Commands

| Task | Command |
| --- | --- |
| Build | `dune build` |
| Test (output, arguments, generated code, laws, answers, README) | `dune test` |
| Check that the tests notice faults (27 seconds on an M3 Ultra) | `dune exec ./test/mutants.exe` |
| Run | `dune exec merry-fxmas`, `dune exec merry-fxmas-power -- 8 2`, `dune exec merry-fxmas-carol -- 3 Bill`, `dune exec merry-fxmas-standalone -- Bill` |
| Benchmarks: bytecode, native | `dune exec ./bench/bench.exe`, `dune exec ./bench/native.exe` |
| Interactive MetaOCaml toplevel | `metaocaml` |
| Regenerate the opam file after editing `dune-project` | `dune build @opam && dune promote` |
| Lint the opam file | `opam lint merry-fxmas.opam` |
| Lint the CI workflow | `actionlint && zizmor --offline .github/workflows/CI.yml` |

## Rules

1. **`merry-fxmas.opam` is generated.** Change package metadata and dependencies only in `dune-project`, then regenerate. CI fails on a stale opam file.
2. **Depend on `metaocaml_byte`, never on `metaocaml` directly.** `src/metaocaml_byte/dune` supplies the link dependencies and order that dune cannot read from MetaOCaml's `META`. An executable that depends on `metaocaml` without `metaocaml_byte` fails to link (`No implementation provided for ... Toploop`).
3. **Everything that generates code, or runs it in the same process, is bytecode.** Keep `(modes byte)` on those libraries, executables and tests; `Runcode.run` needs the in-process toplevel, which exists only in bytecode. Only code generated at build time is native: `standalone/main.ml` and `bench/native.ml`, which must never depend on `metaocaml_byte` or `merry_fxmas`.
4. **Review an expected-file diff before promoting it.** `test/generated_code.expected` is the generated code, the thing this project exists to show. A diff there means the staging changed. Promote only after reading the diff and confirming the change is intended, and say why in the commit message. **Run `dune test` again immediately before `dune promote`:** promoting writes the file as it was at the last test run, and silently discards any edit made since, to the README above all.
5. **Types used inside brackets come from separately compiled modules.** A constructor or record label declared in the same file cannot appear inside `.< >.`; put such types in their own module.
6. **The README is tested.** `test/readme_check.ml` replays its toplevel sessions, runs the programs whose output it shows, and looks up its code excerpts in the source. Write the input, run `dune test`, and promote the output after reading it; never type output by hand. The measurements are the exception: rerun both benchmarks and copy the figures, with the date and machine.
7. **Keep the docs in step with the code in the same change.** Explanations of build wiring live once, in `docs/ARCHITECTURE.md`; comments in `dune` files and the workflow point to its sections by title, so renaming a section means updating those pointers.
8. **CI uses the latest releases.** Before editing `.github/workflows/CI.yml`, look up each action's latest release (`gh api repos/<owner>/<action>/releases/latest --jq .tag_name`), pin the floating major tag if one exists (verify with `gh api repos/<owner>/<action>/git/ref/tags/<tag>`), and fix any deprecation warning a run reports in the same change. `.github/zizmor.yml` tells zizmor that tags are intended.
9. **Upgrading BER MetaOCaml** means changing the compiler version in `dune-project`, the README, this file, `docs/ARCHITECTURE.md` and `.github/workflows/CI.yml`. Find the newest published version with `opam show ocaml-variants --field=all-versions`; the BER versions end in `+BER`. Then rebuild the switch, run `dune test`, rerun both benchmarks for the README's tables and review the `generated_code.expected` diff, which may change with the pretty-printer.
10. **State a law before an example.** What generated code must compute goes in `test/laws.ml`, tried on every input where those are few (`law_on_every`) and on random ones otherwise. A new law, or a new kind of check in `test/readme_check.ml`, comes with a fault in `test/mutants.ml` that it notices.
11. **Prose style:** no em-dashes or en-dashes anywhere, including comments and commit messages. Use commas, parentheses, colons, semicolons or separate sentences; use a plain hyphen for ranges.

## Before calling a change done

```console
$ dune build @opam && dune build && dune test && dune exec merry-fxmas
$ dune exec ./test/mutants.exe
$ opam lint merry-fxmas.opam
$ actionlint
$ git diff --check
```

All must succeed, and CI must be green on both Linux and macOS.
