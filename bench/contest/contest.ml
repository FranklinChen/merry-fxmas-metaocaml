let exponent = 16

type algorithm =
  | Loop
  | Halving

let algorithm_name = function
  | Loop -> "loop"
  | Halving -> "halving"

(* On plain integers. [Power.unstaged] would flatter staging: it takes the
   exponent apart through [Nat] on every call.

   Each multiplies in the same order as the generated code it is compared with.
   The order changes nothing in the result, but ocamlopt compiles [a * b] and
   [b * a] differently, so another order would be measured along with staging. *)

let loop n x =
  let result = ref 1 in
  for _ = 1 to n do
    result := x * !result
  done;
  !result

let rec halving n x =
  if n = 0 then 1
  else if n = 1 then x
  else
    let y = halving (n / 2) x in
    if n mod 2 = 0 then y * y else x * (y * y)

let ordinary = function
  | Loop -> loop
  | Halving -> halving

let seconds f =
  let start = Sys.time () in
  let result = f () in
  (result, Sys.time () -. start)

let calls = 1_000_000
let repetitions = 15

(* Each call gets the last one's result. Otherwise the processor would start
   calls before earlier ones have finished, and the time for one would look too
   short. [opaque_identity] keeps the compiler from seeing which function is
   called, or that the last result is not used. *)
let ns_per_call f =
  let f = Sys.opaque_identity f in
  let rec chain calls x = if calls = 0 then x else chain (calls - 1) (f x) in
  let once _ =
    snd (seconds (fun () -> Sys.opaque_identity (chain calls 3)))
  in
  let best = List.fold_left min infinity (List.init repetitions once) in
  best *. 1e9 /. float_of_int calls
