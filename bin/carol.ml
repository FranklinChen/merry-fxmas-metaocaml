(*
  Lesson 3: compile a carol, show the generated code, and sing it to NAME.
*)
open Merry_fxmas

let usage = "merry-fxmas-carol COUNT NAME"

let () =
  match Sys.argv with
  | [| _; count; name |] ->
      let count = Command_line.size ~usage ~name:"count" count in
      let sing = Shown.run (Carol.compile (Carol.christmas count)) in
      print_newline ();
      sing name
  | _ -> Command_line.refuse ~usage "expected two arguments"
