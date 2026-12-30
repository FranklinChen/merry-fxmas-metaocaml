(** What the programs do with their arguments. *)

(** Print the problem and how to use the program, and exit with status 2. *)
val refuse : usage:string -> string -> 'a

(** The argument as a number of steps to generate code for, or {!refuse} it.
    Generated code grows with the number, so there is a limit: 10,000 takes
    about 2 seconds, ten times as many about 25, and a billion would exhaust
    the stack. *)
val size : usage:string -> name:string -> string -> Merry_fxmas.Nat.t

(** The argument as any integer, or {!refuse} it. *)
val integer : usage:string -> name:string -> string -> int
