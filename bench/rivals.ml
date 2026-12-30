open Merry_fxmas

let of_strategy = function
  | Power.Linear -> Contest.Loop
  | Power.Squaring_duplicated | Power.Squaring_shared -> Contest.Halving

let exponent =
  match Nat.of_int Contest.exponent with
  | Ok n -> n
  | Error e -> failwith (Nat.error_message e)
