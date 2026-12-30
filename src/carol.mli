(** Lesson 3: an interpreter for a tiny language of carols, and the compiler
    obtained by staging it. *)

(** A piece of a line. ['count] says whether the current count is available:
    [Count] needs a value of that type to be built. *)
type 'count part =
  | Text of string
  | Name  (** The name of whoever is being sung to; known only in stage 2. *)
  | Count of 'count

(** The empty type: a [no_count part] can never be a [Count]. *)
type no_count = |

type verse =
  | Sing of no_count part list  (** One line, outside any countdown. *)
  | Countdown of Nat.t * unit part list
      (** The line once for each count, from the given number down to 1. *)

type t = verse list

(** The carol that the programs sing: a salutation, then a countdown from the
    given number. *)
val christmas : Nat.t -> t

(** [interpret carol name] walks the carol, printing as it goes. *)
val interpret : t -> string -> unit

(** Code for the function that sings this particular carol to a given name. The
    carol itself has disappeared from the generated code. *)
val compile : t -> (string -> unit) Codelib.code

(** The body of {!compile}, for splicing into other generated code. *)
val compile_body : t -> string Codelib.code -> unit Codelib.code
