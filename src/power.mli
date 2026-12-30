(** Lesson 2: specializing [x] to the power [n] for an [n] known in stage 1. *)

(** How the generator builds the multiplications. *)
type strategy =
  | Linear  (** [n] multiplications, following the textbook recursion. *)
  | Squaring_duplicated
      (** Recursion by halving, but splicing the half-power's code twice. The
          duplication undoes the saving: this is the mistake to learn from. *)
  | Squaring_shared
      (** Recursion by halving, binding the half-power with a generated [let],
          so it is computed once. *)

(** Every strategy, for programs and tests that go through them all. *)
val strategies : strategy list

val name : strategy -> string

(** Code for the function that raises its argument to the power [n]. *)
val specialize : strategy -> Nat.t -> (int -> int) Codelib.code

(** The ordinary, unstaged function, to compare with the linear strategy. *)
val unstaged : Nat.t -> int -> int
