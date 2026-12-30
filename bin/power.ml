(*
  Lesson 2: show the code each strategy generates for x to the power N, then
  run it on X.
*)
open Merry_fxmas

let usage = "merry-fxmas-power EXPONENT BASE"

let show n x strategy =
  Format.printf "%s:@." (Power.name strategy);
  let power = Shown.run (Power.specialize strategy n) in
  Format.printf "result: %d@.@." (power x)

let () =
  match Sys.argv with
  | [| _; exponent; base |] ->
      let n = Command_line.size ~usage ~name:"exponent" exponent in
      let x = Command_line.integer ~usage ~name:"base" base in
      List.iter (show n x) Power.strategies
  | _ -> Command_line.refuse ~usage "expected two arguments"
