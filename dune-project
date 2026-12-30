(lang dune 3.24)

(name merry-fxmas)

; merry-fxmas.opam is generated from this file: `dune build @opam`, then
; `dune promote`. Edit the package metadata here, never in the .opam file.
(generate_opam_files true)

(source
 (github FranklinChen/merry-fxmas-metaocaml))

(authors "Franklin Chen <franklinchen@franklinchen.com>")

(maintainers "Franklin Chen <franklinchen@franklinchen.com>")

(license BSD-3-Clause)

(package
 (name merry-fxmas)
 (synopsis "Multi-stage programming in four Christmas lessons, using BER MetaOCaml")
 (description
  "A short course in multi-stage programming: programs that generate code at run time, then compile and run it with BER MetaOCaml. The lessons unroll a countdown of greetings, specialize a power function, turn an interpreter for carols into a compiler, and ship what it generates as a native program.")
 (depends
  ; See docs/ARCHITECTURE.md, "The compiler is the dependency".
  (ocaml-variants
   (= 5.3.0+BER))
  ; ocamlfind is needed only so that base-metaocaml-ocamlfind installs the
  ; `metaocaml` META; see docs/ARCHITECTURE.md, "The `metaocaml` findlib
  ; library needs `ocamlfind`".
  base-metaocaml-ocamlfind
  ocamlfind
  (qcheck-core
   (and
    :with-test
    (>= 0.91)))))
