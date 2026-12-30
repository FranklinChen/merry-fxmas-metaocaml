(*
  Is generating a specialized power function while the program runs worth it?
  Compare each generated function with ordinary code using the same algorithm,
  and set the saving against the time spent generating and compiling. Everything
  here, the generated code included, is bytecode. native.ml has the other case.

  The first compilation in a process costs a little extra. A throwaway one takes
  that cost, so that it does not fall on whichever strategy comes first.
*)
open Merry_fxmas

let measure strategy =
  let staged, compile =
    Contest.seconds (fun () ->
        Runcode.run (Power.specialize strategy Rivals.exponent))
  in
  let algorithm = Rivals.of_strategy strategy in
  let ordinary =
    Contest.ns_per_call (Contest.ordinary algorithm Contest.exponent)
  in
  let staged = Contest.ns_per_call staged in
  let saving = ordinary -. staged in
  let pay_back =
    if saving > 0. then Printf.sprintf "%.0f" (compile *. 1e9 /. saving)
    else "never"
  in
  Printf.printf "%-22s %-8s %9.0f %9.0f %12.0f %18s\n" (Power.name strategy)
    (Contest.algorithm_name algorithm)
    ordinary staged (compile *. 1e6) pay_back

let () =
  Runcode.run .< () >.;
  Printf.printf "x to the %d, bytecode, ns per call\n\n" Contest.exponent;
  Printf.printf "%-22s %-8s %9s %9s %12s %18s\n" "strategy" "against"
    "ordinary" "staged" "compile, us" "calls to pay back";
  List.iter measure Power.strategies
