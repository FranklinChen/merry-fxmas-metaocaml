(** Code that is shown before it runs. *)

(** [run code] prints the code, then compiles and runs it, and returns the
    result. Doing both here means that what a program shows is what it runs. *)
val run : 'a Codelib.code -> 'a
