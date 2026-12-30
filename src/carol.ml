type 'count part =
  | Text of string
  | Name
  | Count of 'count

type no_count = |

type verse =
  | Sing of no_count part list
  | Countdown of Nat.t * unit part list

type t = verse list

let christmas count =
  [
    Sing [ Text "Dear "; Name; Text "," ];
    Countdown
      (count, [ Text "Merry Christmas "; Count (); Text ", "; Name; Text "!" ]);
  ]

(* What is left of a part once the count is known: text known in stage 1, or
   the name, which has to wait for stage 2. *)
type piece =
  | Known of string
  | The_name

(* Resolve the counts and join neighbouring known text, so that all the string
   building that can happen in stage 1 does. *)
let rec pieces show_count = function
  | [] -> []
  | part :: rest -> (
      let piece =
        match part with
        | Text s -> Known s
        | Name -> The_name
        | Count c -> Known (show_count c)
      in
      match (piece, pieces show_count rest) with
      | Known a, Known b :: rest -> Known (a ^ b) :: rest
      | piece, rest -> piece :: rest)

let rec countdown n parts =
  match Nat.unary n with
  | Zero -> []
  | Succ m ->
      pieces (fun () -> string_of_int (n :> int)) parts :: countdown m parts

(* Every line of the carol, in order. Both the interpreter and the compiler
   start from this; they differ only in when a line's text is assembled and
   printed. *)
let lines carol =
  List.concat_map
    (function
      | Sing parts -> [ pieces (function (_ : no_count) -> .) parts ]
      | Countdown (n, parts) -> countdown n parts)
    carol

let interpret carol name =
  let text = function
    | Known s -> s
    | The_name -> name
  in
  List.iter
    (fun line -> print_endline (String.concat "" (List.map text line)))
    (lines carol)

let compile_body carol name =
  let text = function
    | Known s -> .< s >.
    | The_name -> name
  in
  let rec line = function
    | [] -> .< "" >.
    | [ piece ] -> text piece
    | piece :: rest -> .< .~(text piece) ^ .~(line rest) >.
  in
  List.fold_right
    (fun pieces rest -> .< begin print_endline .~(line pieces); .~rest end >.)
    (lines carol) .< () >.

let compile carol = .< fun name -> .~(compile_body carol .<name>.) >.
