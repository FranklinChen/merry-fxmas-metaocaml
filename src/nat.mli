(** Natural numbers: the static inputs that generators recurse over.

    A generator that recurses on a plain [int] must decide what a negative
    number means, and usually decides silently. Here a negative number is
    rejected once, by {!of_int} or {!of_string}, and the views below give each
    generator exactly the cases it has to handle. *)

type t = private int

type error =
  | Negative of int
  | Not_an_integer of string

val of_int : int -> (t, error) result

(** Reads decimal digits, perhaps after a minus sign, and nothing else. *)
val of_string : string -> (t, error) result

val error_message : error -> string

(** One step of ordinary recursion: [Succ m] is [m + 1]. *)
type unary =
  | Zero
  | Succ of t

val unary : t -> unary

(** One step of recursion by halving. [Even m] is [2 * m] and [Odd m] is
    [2 * m + 1]; [m] is at least 1 in both, because 0 and 1 have cases of their
    own. *)
type binary =
  | Nought
  | One
  | Even of t
  | Odd of t

val binary : t -> binary
