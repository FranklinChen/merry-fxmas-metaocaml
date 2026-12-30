(*
  Laws that generated code must keep, tried on every input where those are few,
  and on random ones otherwise. A failure prints the smallest input found that
  breaks the law, and a seed to repeat the run.

  Guards: that staging changes when work happens, never what is computed; and
    that each strategy of lesson 2 multiplies as often as the README says.
  Kind: contract. Generated code stands in for ordinary code.
  Not a type: a generator that multiplies once too often still has type
    [(int -> int) code].
  State: a temporary file for what a carol prints, since printing is its result.
  Concurrency: none. Each file has a fresh name.
*)
open Merry_fxmas
open Support
module Gen = QCheck2.Gen
module Print = QCheck2.Print

let law ?(count = 1000) ~print name gen holds =
  QCheck2.Test.make ~count ~print ~name gen holds

(* A law on so few values that each is tried. Random ones would miss some. *)
let law_on_every ~print name values holds =
  law ~count:1 ~print:Print.unit name Gen.unit (fun () ->
      match List.find_opt (fun value -> not (holds value)) values with
      | None -> true
      | Some value -> QCheck2.Test.fail_reportf "broken by %s" (print value))

(* Natural numbers *)

let any_int = Gen.oneof [ Gen.int; Gen.int_small ]
let any_natural = Gen.map (fun n -> n land max_int) any_int

(* Short, so that no number in it is too large. *)
let almost_number =
  Gen.string_size_of (Gen.int_bound 5)
    (Gen.oneof_list_weighted
       [ (12, '1'); (4, '0'); (4, '-'); (1, '+'); (1, ' '); (1, '_'); (1, 'x'); (1, '.') ])

let is_number s =
  let digits =
    if String.starts_with ~prefix:"-" s then String.sub s 1 (String.length s - 1)
    else s
  in
  digits <> "" && String.for_all (function '0' .. '9' -> true | _ -> false) digits

let naturals =
  [
    law "a natural number is an int that is not negative" any_int
      ~print:Print.int (fun n ->
        match Nat.of_int n with
        | Ok m -> n >= 0 && (m :> int) = n
        | Error e -> n < 0 && e = Negative n);
    law "reading a number undoes writing it" any_int ~print:Print.int (fun n ->
        Nat.of_string (string_of_int n) = Nat.of_int n);
    law "only decimal digits, perhaps after a minus sign, are read as a number"
      almost_number ~print:Print.string (fun s ->
        let refused = Nat.of_string s = Error (Not_an_integer s) in
        refused = not (is_number s));
    law "the cases of a number add up to it" any_natural ~print:Print.int (fun n ->
        (match Nat.unary (nat n) with
        | Zero -> n = 0
        | Succ m -> (m :> int) + 1 = n)
        &&
        match Nat.binary (nat n) with
        | Nought -> n = 0
        | One -> n = 1
        | Even m -> (m :> int) >= 1 && 2 * (m :> int) = n
        | Odd m -> (m :> int) >= 1 && (2 * (m :> int)) + 1 = n);
  ]

(* Lesson 1 *)

let countdown =
  [
    law_on_every "the countdown greets once for each count, and not at all below 1"
      (List.init 101 (fun i -> i - 50)) ~print:Print.int (fun n ->
        let greetings =
          List.init (max 0 n) (fun i ->
              Printf.sprintf "Merry Christmas Bill %d!\n" (n - i))
        in
        printed (fun () -> Runcode.run (Countdown.repeat_message_staged n))
        = String.concat "" greetings);
  ]

(* Lesson 2. Each exponent up to 64 is tried, so only the base is random. *)

let exponents = List.init 65 Fun.id

(* Lazy, so that a failure here is reported under the law that needs it. *)
let powers =
  lazy
    (List.concat_map
       (fun strategy ->
         List.map
           (fun n -> (n, Runcode.run (Power.specialize strategy (nat n))))
           exponents)
       Power.strategies)

let rec bits n = if n = 0 then 0 else (n mod 2) + bits (n / 2)
let rec log2 n = if n = 1 then 0 else 1 + log2 (n / 2)

(* Each squaring multiplies once, and each odd step once more. *)
let expected_multiplications strategy n =
  match (strategy, n) with
  | Power.Linear, _ -> n
  | (Squaring_duplicated | Squaring_shared), 0 -> 0
  | Squaring_duplicated, _ -> n - 1
  | Squaring_shared, _ -> log2 n + bits n - 1

let power =
  [
    law "every strategy computes the power" any_int ~print:Print.int (fun x ->
        List.for_all (fun (n, power) -> power x = product n x)
          (Lazy.force powers)
        && List.for_all
             (fun n -> Power.unstaged (nat n) x = product n x)
             exponents);
    law_on_every "every strategy multiplies as often as it should"
      (List.concat_map
         (fun strategy -> List.init 201 (fun n -> (strategy, n)))
         Power.strategies)
      ~print:(Print.pair Power.name Print.int) (fun (strategy, n) ->
        multiplications (Power.specialize strategy (nat n))
        = expected_multiplications strategy n);
  ]

(* Lessons 3 and 4 *)

let performance = Gen.pair carol Gen.string_small
let show_performance = Print.pair show_carol Print.string

(* Compile a program's text as an OCaml compiler would, and run it. *)
let run_text source =
  if not (Toploop.use_silently Format.err_formatter (String source)) then
    QCheck2.Test.fail_report "the generated program does not run"

let carols =
  [
    law "the interpreter sings the carol" performance ~print:show_performance
      (fun (carol, name) ->
        printed (fun () -> Carol.interpret carol name) = sing carol name);
    law "the compiled carol sings the same" performance ~count:300
      ~print:show_performance (fun (carol, name) ->
        let compiled = Runcode.run (Carol.compile carol) in
        printed (fun () -> compiled name) = sing carol name);
    law "and still does when written to a file" performance ~count:300
      ~print:show_performance (fun (carol, name) ->
        let source =
          Format.asprintf "%alet () = sing %S"
            (fun ppf -> Offline.print_definition ppf "sing")
            (Carol.compile carol) name
        in
        printed (fun () -> run_text source) = sing carol name);
  ]

(* The claim that lesson 3 ends on: given lesson 1's countdown as a carol, the
   compiler produces the very code that lesson 1 has a generator for. *)

let bill_countdown =
  Carol.
    [
      Countdown
        (nat 25, [ Text "Merry Christmas Bill "; Count (); Text "!" ]);
    ]

let claims =
  [
    law "lesson 3 regenerates lesson 1" Gen.unit ~count:1 ~print:Print.unit
      (fun () ->
        text (Carol.compile_body bill_countdown .< "unused" >.)
        = text Countdown.action_code);
    law "code that needs a value from this process is not written to a file"
      Gen.unit ~count:1 ~print:Print.unit (fun () ->
        let shout s = String.uppercase_ascii s in
        match
          Format.asprintf "%a"
            (fun ppf -> Offline.print_definition ppf "x")
            .< shout "merry" >.
        with
        | (_ : string) -> false
        | exception Failure _ -> true);
  ]

let () =
  QCheck_base_runner.run_tests_main (naturals @ countdown @ power @ carols @ claims)
