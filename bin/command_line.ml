open Merry_fxmas

let refuse ~usage problem =
  prerr_endline problem;
  prerr_endline ("usage: " ^ usage);
  exit 2

let largest = 10_000

let size ~usage ~name argument =
  match Nat.of_string argument with
  | Ok n when (n :> int) <= largest -> n
  | Ok n ->
      refuse ~usage
        (Printf.sprintf "%s: %d is more than %d" name (n :> int) largest)
  | Error e -> refuse ~usage (name ^ ": " ^ Nat.error_message e)

let integer ~usage ~name argument =
  match int_of_string_opt argument with
  | Some n -> n
  | None ->
      refuse ~usage (Printf.sprintf "%s: %S is not an integer" name argument)
