(** Which ordinary algorithm each staged strategy should be compared with. *)

(** The one that recurses in the same way. *)
val of_strategy : Merry_fxmas.Power.strategy -> Contest.algorithm

(** {!Contest.exponent}, for generators. *)
val exponent : Merry_fxmas.Nat.t
