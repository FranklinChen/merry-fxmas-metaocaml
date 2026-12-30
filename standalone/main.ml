(*
  Lesson 4, at run time: sing the song that was compiled when this was built.
*)
let () =
  match Sys.argv with
  | [| _; name |] -> Song.sing name
  | _ ->
      prerr_endline "usage: merry-fxmas-standalone NAME";
      exit 2
