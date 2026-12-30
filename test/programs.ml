(*
  Print what the programs say when they are given various arguments, good and
  bad, and how they exit.

  Guards: that the programs use their arguments, and refuse bad ones. The README
    runs each program once, which a program that ignores its arguments passes.
  Kind: transcript.
  Not a type: arguments come from outside, as text.
  State: runs real programs. That is what is being tested.
  Concurrency: none.
*)

let runs =
  [
    ("merry-fxmas-power", [ "5"; "3" ]);
    ("merry-fxmas-power", [ "0"; "-7" ]);
    ("merry-fxmas-power", [ "-1"; "2" ]);
    ("merry-fxmas-power", [ "0x10"; "2" ]);
    ("merry-fxmas-power", [ "10001"; "2" ]);
    ("merry-fxmas-power", [ "2"; "two" ]);
    ("merry-fxmas-power", [ "2" ]);
    ("merry-fxmas-carol", [ "2"; {|Ann "Lee"|} ]);
    ("merry-fxmas-carol", [ "0"; "" ]);
    ("merry-fxmas-carol", [ "many"; "Ann" ]);
    ("merry-fxmas-carol", [ "1000000000"; "Ann" ]);
    ("merry-fxmas-carol", []);
    ("merry-fxmas-standalone", [ "Ann Lee" ]);
    ("merry-fxmas-standalone", []);
  ]

let () =
  List.iteri
    (fun i (program, arguments) ->
      if i > 0 then print_newline ();
      Printf.printf "$ %s\n%!"
        (String.concat " "
           (program :: List.map (Printf.sprintf "%S") arguments));
      let status =
        Sys.command (Filename.quote_command program arguments ^ " 2>&1")
      in
      Printf.printf "exit %d\n" status)
    runs
