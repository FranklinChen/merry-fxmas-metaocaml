(*
  Print an OCaml module defining [powers]: for each strategy its name, the
  ordinary algorithm to compare it with, and the generated function. The list is
  itself generated code, so a new strategy joins the benchmark by itself.
*)
open Merry_fxmas

let powers =
  List.fold_right
    (fun strategy rest ->
      let name = Power.name strategy in
      let rival =
        match Rivals.of_strategy strategy with
        | Contest.Loop -> .< Contest.Loop >.
        | Contest.Halving -> .< Contest.Halving >.
      in
      let power = Power.specialize strategy Rivals.exponent in
      .< (name, .~rival, .~power) :: .~rest >.)
    Power.strategies .< [] >.

let () = Offline.print_definition Format.std_formatter "powers" powers
