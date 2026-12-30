type t = int

type error =
  | Negative of int
  | Not_an_integer of string

let of_int n = if n < 0 then Error (Negative n) else Ok n

(* [int_of_string] also reads "0x10", "0u5" and "1_000". *)
let is_decimal = String.for_all (function '0' .. '9' | '-' -> true | _ -> false)

let of_string s =
  match int_of_string_opt s with
  | Some n when is_decimal s -> of_int n
  | Some _ | None -> Error (Not_an_integer s)

let error_message = function
  | Negative n -> string_of_int n ^ " is negative"
  | Not_an_integer s -> Printf.sprintf "%S is not a decimal integer, or is too large" s

type unary =
  | Zero
  | Succ of t

let unary = function
  | 0 -> Zero
  | n -> Succ (n - 1)

type binary =
  | Nought
  | One
  | Even of t
  | Odd of t

let binary = function
  | 0 -> Nought
  | 1 -> One
  | n when n mod 2 = 0 -> Even (n / 2)
  | n -> Odd (n / 2)
