(*
  Answers to the exercises in the README. Try them first!

  test/answers.ml checks what these compute, and test/answers.expected shows the
  code that they generate.
*)
open Merry_fxmas

(* 1. Count up to n. *)

let greeting n = "Merry Christmas Bill " ^ string_of_int n ^ "!"

(* Moving the escape is enough: the code for the smaller numbers goes first. The
   base case's () now stands at the front, where it does nothing. *)
let rec up_by_moving_the_escape n =
  if n > 0 then
    let s = greeting n in
    .< begin .~(up_by_moving_the_escape (n - 1)); print_endline s end >.
  else .< () >.

(* Recursing upward leaves the shape of the code as it was in lesson 1. Both
   print exactly n times, and neither counts in stage 2. *)
let up_by_recursing_upward n =
  let rec from i =
    if i <= n then
      let s = greeting i in
      .< begin print_endline s; .~(from (i + 1)) end >.
    else .< () >.
  in
  from 1

(* 2. No useless "* 1". Whether the exponent is 1 is known in stage 1, so give
   it a case of its own. *)

let rec linear n x =
  match Nat.unary n with
  | Zero -> .< 1 >.
  | Succ m -> (
      match Nat.unary m with
      | Zero -> x
      | Succ _ -> .< .~x * .~(linear m x) >.)

(* 3. No useless let. Code cannot be looked into, so what the generator needs to
   know about it travels beside it. *)

type operand =
  | Variable of int Codelib.code  (* free to splice as often as you like *)
  | Computation of int Codelib.code  (* splice once *)

let code = function Variable c | Computation c -> c

let square = function
  | Variable c -> Computation .< .~c * .~c >.
  | Computation c -> Computation .< let y = .~c in y * y >.

let power n =
  let rec go n x =
    match Nat.binary n with
    | Nought -> Computation .< 1 >.
    | One -> Variable x
    | Even m -> square (go m x)
    | Odd m -> Computation .< .~x * .~(code (square (go m x))) >.
  in
  .< fun x -> .~(code (go n .< x >.)) >.

(* MetaOCaml has this ready made. [Codelib.letl] binds its argument with a [let],
   unless that is a variable already. *)
let square_with_letl c = Codelib.letl c (fun y -> .< .~y * .~y >.)

(* 4. Repeat, by translation into the language that already exists. After that
   the interpreter and the compiler both sing it. (Inside carol.ml it would be
   one more constructor of [verse], and one more case in [lines].)

   The generated code grows with the number of repeats: twice as many, twice as
   long. When it grows too long, generate a loop. *)

type verse =
  | Once of Carol.verse
  | Repeat of Nat.t * verse list

let rec expand verses =
  List.concat_map
    (function
      | Once verse -> [ verse ]
      | Repeat (n, verses) ->
          List.concat (List.init (n :> int) (fun _ -> expand verses)))
    verses

(* 5. The count arrives in stage 2. Then so does everything that depends on it:
   the test, the recursion, and building the strings. Stage 1 has nothing left
   to do. *)

let countdown_later =
  .< let rec count_down n =
       if n > 0 then begin
         print_endline ("Merry Christmas Bill " ^ string_of_int n ^ "!");
         count_down (n - 1)
       end
     in
     count_down >.

(* For a carol's countdown, the parts of the line are still known, so walking
   over them stays in stage 1. [Carol.lines] cannot do this: it returns a list
   with one element for each count, and how many there are is no longer known. *)
let carol_countdown_later parts =
  let text count name = function
    | Carol.Text s -> .< s >.
    | Name -> name
    | Count () -> .< string_of_int .~count >.
  in
  let rec line count name = function
    | [] -> .< "" >.
    | [ part ] -> text count name part
    | part :: rest -> .< .~(text count name part) ^ .~(line count name rest) >.
  in
  .< fun n name ->
       for i = n downto 1 do
         print_endline .~(line .< i >. .< name >. parts)
       done >.

(* 6. Greeting with a function of the generator's own. This code runs with
   Runcode.run, but Offline refuses it: [shout] exists only in this process. *)

let shout s = String.uppercase_ascii s ^ "!"
let refused = .< fun name -> print_endline (shout name) >.

(* Splice the function's code in place of a call to the function. Then nothing
   of this process is left. (Or put [shout] in a library, and give that library
   to the standalone program as well as to the generator.) *)
let shout_code s = .< String.uppercase_ascii .~s ^ "!" >.
let accepted = .< fun name -> print_endline .~(shout_code .< name >.) >.
