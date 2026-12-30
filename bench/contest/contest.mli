(** What both benchmarks share: ordinary power functions for generated ones to
    beat, and the stopwatch. *)

(** The exponent that every contestant raises its argument to. *)
val exponent : int

type algorithm =
  | Loop  (** One multiplication for each unit of the exponent. *)
  | Halving  (** Squaring the half-power. *)

val algorithm_name : algorithm -> string

(** The ordinary function: exponent, then base. *)
val ordinary : algorithm -> int -> int -> int

(** The function's result, and the processor time it took, in seconds. *)
val seconds : (unit -> 'a) -> 'a * float

(** Nanoseconds for one call, the call itself included: the least of several
    measurements, since other activity only ever adds time. *)
val ns_per_call : (int -> int) -> float
