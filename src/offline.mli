(** Lesson 4: write generated code to a source file, instead of running it. *)

(** [print_definition ppf name code] prints [let name = code] as ordinary OCaml
    source, without brackets, for any OCaml compiler to compile.

    Code can refer to a value that exists only in this process, such as a
    function defined in the generator. [Codelib.close_code] refuses such code,
    so this raises [Failure] rather than print a file that cannot work. *)
val print_definition :
  Format.formatter -> string -> 'a Codelib.code -> unit
