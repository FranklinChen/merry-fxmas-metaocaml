type strategy =
  | Linear
  | Squaring_duplicated
  | Squaring_shared

let strategies = [ Linear; Squaring_duplicated; Squaring_shared ]

let name = function
  | Linear -> "linear"
  | Squaring_duplicated -> "squaring, duplicated"
  | Squaring_shared -> "squaring, shared"

(* Compare [unstaged] with [linear]: the same recursion, plus brackets and
   escapes saying which parts wait for [x]. *)
let rec unstaged n x =
  match Nat.unary n with
  | Zero -> 1
  | Succ m -> x * unstaged m x

let rec linear n x =
  match Nat.unary n with
  | Zero -> .< 1 >.
  | Succ m -> .< .~x * .~(linear m x) >.

(* [c] is code, not a number: splicing it twice writes it out twice, and the
   generated program then computes it twice. *)
let square_duplicated c = .< .~c * .~c >.

(* Splice once, into a generated [let], and refer to the variable twice. *)
let square_shared c = .< let y = .~c in y * y >.

let rec squaring square n x =
  match Nat.binary n with
  | Nought -> .< 1 >.
  | One -> x
  | Even m -> square (squaring square m x)
  | Odd m -> .< .~x * .~(square (squaring square m x)) >.

let specialize strategy n =
  let body =
    match strategy with
    | Linear -> linear n
    | Squaring_duplicated -> squaring square_duplicated n
    | Squaring_shared -> squaring square_shared n
  in
  .< fun x -> .~(body .<x>.) >.
