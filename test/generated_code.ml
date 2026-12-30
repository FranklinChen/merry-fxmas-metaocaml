(*
  Print, without running, the code each lesson generates.

  Guards: the staging itself, that is, which work is left for stage 2. The
  programs' output cannot show this: an unstaged generator prints the same
  lines. No type can show it either, since code that loops at run time and code
  that was unrolled both have type [unit code].
*)
open Merry_fxmas

let show title code = Format.printf "-- %s@.%a" title Codelib.print_code code

let () =
  show "countdown, 25" Countdown.action_code;
  show "countdown, 0" (Countdown.repeat_message_staged 0);
  List.iter
    (fun strategy ->
      List.iter
        (fun n ->
          show (Printf.sprintf "power, %s, %d" (Power.name strategy) n)
            (Power.specialize strategy (Support.nat n)))
        [ 0; 1; 5; 8 ])
    Power.strategies;
  show "carol, empty" (Carol.compile []);
  show "carol, known text merged around the name"
    (Carol.compile
       [
         Sing [];
         Sing [ Text "Dear "; Text "old "; Name; Text ","; Text " hello" ];
         Countdown (Support.nat 2, [ Text "Merry Christmas "; Count (); Text "!" ]);
       ])
