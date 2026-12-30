(** What the tests of the lessons and of the exercises both need. *)

open Merry_fxmas

(** The natural number, or a failed test if it is not one. *)
val nat : int -> Nat.t

(** Everything that the function prints on standard output. *)
val printed : (unit -> unit) -> string

(** Generated code as MetaOCaml prints it. *)
val text : 'a Codelib.code -> string

(** How many multiplications are written in the code. *)
val multiplications : 'a Codelib.code -> int

(** [product n x] is [x] to the power [n], by plain repetition. *)
val product : int -> int -> int

(** Every kind of carol, with any text at all in it. *)
val carol : Carol.t QCheck2.Gen.t

val show_carol : Carol.t -> string

(** [sing carol name] is what the carol should print. It is written as directly
    as possible, and shares no code with [Carol], whose interpreter and
    compiler share enough to be wrong together. *)
val sing : Carol.t -> string -> string
