(*
  The same contest as bench.ml, but with code generated and compiled when the
  benchmark was built, so everything is native code and there is nothing to pay
  back.
*)
let () =
  Printf.printf "x to the %d, native code, ns per call\n\n" Contest.exponent;
  Printf.printf "%-22s %-8s %9s %9s\n" "strategy" "against" "ordinary" "staged";
  List.iter
    (fun (name, algorithm, staged) ->
      Printf.printf "%-22s %-8s %9.1f %9.1f\n" name
        (Contest.algorithm_name algorithm)
        (Contest.ns_per_call (Contest.ordinary algorithm Contest.exponent))
        (Contest.ns_per_call staged))
    Powers.powers
