(*
  Print the code that each answer in solutions/ generates, after checking what
  it computes.

  Guards: that the answers a reader is told to compare with are right.
  Kind: contract. An answer stands in for the lesson's own version.
  Not a type: an answer to the wrong question can have the right type.
  State: temporary files, as in laws.ml.
  Concurrency: none.
*)
open Merry_fxmas
open Support

let check what ok =
  if not ok then (
    prerr_endline ("FAILED: " ^ what);
    exit 1)

let show title code = Format.printf "-- %s@.%s" title (text code)

let () =
  let upward = "Merry Christmas Bill 1!\nMerry Christmas Bill 2!\nMerry Christmas Bill 3!\n" in
  List.iter
    (fun (title, code) ->
      show title code;
      check title (printed (fun () -> Runcode.run code) = upward))
    [
      ("1, moving the escape", Solutions.up_by_moving_the_escape 3);
      ("1, recursing upward", Solutions.up_by_recursing_upward 3);
    ]

let () =
  let linear n = .< fun x -> .~(Solutions.linear n .< x >.) >. in
  show "2, power 5" (linear (nat 5));
  show "3, power 5" (Solutions.power (nat 5));
  show "3, letl on a variable, and on a computation"
    .< fun x -> (.~(Solutions.square_with_letl .< x >.),
                 .~(Solutions.square_with_letl .< x + 1 >.)) >.;
  for n = 0 to 32 do
    List.iter
      (fun generate ->
        let code = generate (nat n) in
        check
          (Printf.sprintf "power %d" n)
          (Runcode.run code 3 = product n 3
          && multiplications code <= max 0 (n - 1)))
      [ linear; Solutions.power ]
  done

let () =
  let carol =
    Solutions.(
      expand
        [
          Repeat (nat 2, [ Once (Sing [ Text "Dear "; Name ]);
                           Repeat (nat 2, [ Once (Sing [ Text "Hey!" ]) ]) ]);
        ])
  in
  show "4" (Carol.compile carol);
  check "repeat" (sing carol "Ann" = "Dear Ann\nHey!\nHey!\nDear Ann\nHey!\nHey!\n")

let () =
  show "5, lesson 1" Solutions.countdown_later;
  let later = Runcode.run Solutions.countdown_later in
  let parts = Carol.[ Name; Text ", "; Count () ] in
  let code = Solutions.carol_countdown_later parts in
  show "5, a carol" code;
  let carol_later = Runcode.run code in
  for n = 0 to 4 do
    let now = Countdown.repeat_message_staged n in
    check "countdown later"
      (printed (fun () -> later n) = printed (fun () -> Runcode.run now));
    check "carol later"
      (printed (fun () -> carol_later n "Ann")
      = sing [ Countdown (nat n, parts) ] "Ann")
  done

let () =
  let write code = Offline.print_definition Format.std_formatter "greet" code in
  Format.printf "-- 6@.";
  (match write Solutions.refused with
  | () -> check "a function of this process is refused" false
  | exception Failure _ -> Format.printf "refused@.");
  write Solutions.accepted;
  check "shout"
    (printed (fun () -> Runcode.run Solutions.accepted "ann")
    = printed (fun () -> Runcode.run Solutions.refused "ann"))
