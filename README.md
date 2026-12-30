# merry-fxmas in MetaOCaml

[![CI](https://github.com/FranklinChen/merry-fxmas-metaocaml/actions/workflows/CI.yml/badge.svg)](https://github.com/FranklinChen/merry-fxmas-metaocaml/actions/workflows/CI.yml)

A program that **writes a program and then runs it**. It prints "Merry Christmas" 25 times, counting down, but it does so in two stages: first it *generates* code that prints the greetings, then it *compiles and runs* that code. From there, two more lessons lead to one of the best ideas in the subject, **stage an interpreter and you get a compiler**, and a last one ships what that compiler writes as a small native program with no MetaOCaml in it.

It is a small, complete introduction to **multi-stage programming** with [BER MetaOCaml](https://okmij.org/ftp/ML/MetaOCaml.html). You need to be able to read basic OCaml; no knowledge of staging is assumed. The test suite replays every toplevel session and every program output below, and checks each code excerpt against the source. Only the measurements (times and sizes) are unchecked.

```console
$ dune exec merry-fxmas
Merry Christmas Bill 25!
Merry Christmas Bill 24!
...
Merry Christmas Bill 1!
```

- [Quick start](#quick-start)
- [The idea: two stages](#the-idea-two-stages)
- [Lesson 1: a countdown](#lesson-1-a-countdown)
- [Interlude: play with code values](#interlude-play-with-code-values)
- [Lesson 2: power, and a trap](#lesson-2-power-and-a-trap)
- [Lesson 3: from interpreter to compiler](#lesson-3-from-interpreter-to-compiler)
- [Is it worth it?](#is-it-worth-it)
- [Lesson 4: ship the generated code](#lesson-4-ship-the-generated-code)
- [Exercises](#exercises)
- [How the tests keep this honest](#how-the-tests-keep-this-honest)
- [Project layout](#project-layout)
- [Further reading](#further-reading)

## Quick start

You need [opam](https://opam.ocaml.org/doc/Install.html) 2.x. Everything else is installed by the commands below.

```console
$ git clone https://github.com/FranklinChen/merry-fxmas-metaocaml
$ cd merry-fxmas-metaocaml
```

BER MetaOCaml is not a library: it is a patched OCaml compiler, which opam publishes as the compiler variant `ocaml-variants.5.3.0+BER` (BER MetaOCaml N153, based on OCaml 5.3.0). So the first step builds that compiler into an opam switch kept inside this checkout (in `_opam/`, which git ignores), along with the project's dependencies. It takes several minutes, once.

```console
$ opam switch create . ocaml-variants.5.3.0+BER --deps-only --with-test
$ eval $(opam env)
```

Repeat `eval $(opam env)` in each new terminal, unless you use opam's shell hook. Then build, test and run:

```console
$ dune build
$ dune test
$ dune exec merry-fxmas
```

## The idea: two stages

An ordinary program does its work when it runs. A *staged* program splits its work in two:

1. **Stage 1, generation.** Run code that builds a *code value*: a typed piece of program, not yet executed.
2. **Stage 2, execution.** Compile that code value and run it.

Why bother? Because stage 1 can do work *once*, ahead of time, so that the generated code has less to do. Here, stage 1 performs the recursion over the count and builds every greeting string; stage 2 is left with nothing but 25 `print_endline` calls on constant strings: no loop, no counter, no arithmetic, no string building.

```mermaid
flowchart LR
    A["repeat_message_staged 25<br/>(stage 1: recursion, string building)"] -->|builds| B["code value<br/>.&lt; print_endline &quot;...25!&quot;; ...; () &gt;."]
    B -->|"Runcode.run<br/>(compile, then stage 2)"| C["25 lines of output"]
```

This countdown is a toy, so the savings do not matter; [Is it worth it?](#is-it-worth-it) measures a case where they might. MetaOCaml's guarantee is what makes it pleasant: **if the generator type-checks, the code it generates is well typed too**. (There is one gap, through mutable variables and exceptions, which MetaOCaml catches when the program runs.)

## Lesson 1: a countdown

The whole generator is in [`src/countdown.ml`](src/countdown.ml):

```ocaml
let rec repeat_message_staged n =
  if n > 0 then
    let s = "Merry Christmas Bill " ^ string_of_int n ^ "!" in
    .<
      begin
        print_endline s;
        .~(repeat_message_staged (n-1))
      end
    >.
  else
    .< () >.
```

Its type, from [`src/countdown.mli`](src/countdown.mli), says it all: it takes an `int` and returns a *code value* that, when run, produces `unit`.

```ocaml
val repeat_message_staged : int -> unit Codelib.code
```

The toplevel prints this type as `unit code`; in a source file, write `Codelib.code`.

MetaOCaml adds two constructs to OCaml:

| Syntax | Name | Meaning |
| --- | --- | --- |
| `.< e >.` | bracket | Do not evaluate `e` now; build code for it. If `e : t`, then `.< e >. : t code`. |
| `.~ e` | escape | Inside a bracket only: evaluate `e` *now* (it must be a `t code`) and splice the resulting code in place. |

Read the function with those in mind:

- `if n > 0` and `let s = ...` are **outside** any bracket, so they run in stage 1. `s` is an ordinary string such as `"Merry Christmas Bill 25!"`.
- `.< begin print_endline s; ... end >.` is a bracket, so it is **code**, not an action: nothing is printed when the generator runs.
- `s` is a stage-1 value used inside the bracket. MetaOCaml carries it across to stage 2 (this is called *cross-stage persistence*); for a string it simply inlines the literal.
- `.~(repeat_message_staged (n-1))` escapes back to stage 1: it calls the generator recursively *right now* and splices the code it returns into this code.
- The base case `.< () >.` is the code for "do nothing".

So the recursion unrolls completely during generation. See for yourself in `metaocaml`, the toplevel (REPL) that comes with the switch. Start it from the project root, then load the generator; what you type follows the `#` prompt. Generating code prints no greetings; only running it does:

```ocaml
# #use "src/countdown.ml";;
val repeat_message_staged : int -> unit code = <fun>
val action_code : unit code = .<
  Stdlib.print_endline "Merry Christmas Bill 25!";
...
  Stdlib.print_endline "Merry Christmas Bill 1!";
  ()>.
# repeat_message_staged 3;;
- : unit code = .<
Stdlib.print_endline "Merry Christmas Bill 3!";
Stdlib.print_endline "Merry Christmas Bill 2!";
Stdlib.print_endline "Merry Christmas Bill 1!";
()>.
# Runcode.run (repeat_message_staged 3);;
Merry Christmas Bill 3!
Merry Christmas Bill 2!
Merry Christmas Bill 1!
- : unit = ()
```

Finally, [`bin/main.ml`](bin/main.ml) is one line: `Runcode.run` compiles the 25-greeting code value and executes it.

```ocaml
let () = Runcode.run Merry_fxmas.Countdown.action_code
```

### What runs when

| Work | Stage 1 (generation) | Stage 2 (generated code) |
| --- | --- | --- |
| Testing `n > 0`, recursing on `n - 1` | yes | no |
| `string_of_int n` and the `^` concatenations | yes | no |
| `print_endline` | no | yes, 25 times |

The boundary is not something the compiler infers: **you draw it**, with brackets and escapes. Here is a variant that builds the string *inside* the bracket instead of before it:

```ocaml
# let rec late n =
    if n > 0 then
      .< begin
           print_endline ("Merry Christmas Bill " ^ string_of_int n ^ "!");
           .~(late (n-1))
         end >.
    else .< () >.;;
val late : int -> unit code = <fun>
# late 2;;
- : unit code = .<
Stdlib.print_endline
  ("Merry Christmas Bill " ^ ((Stdlib.string_of_int 2) ^ "!"));
Stdlib.print_endline
  ("Merry Christmas Bill " ^ ((Stdlib.string_of_int 1) ^ "!"));
()>.
```

It prints the same greetings, but the conversion and concatenations now happen in stage 2, every time the generated code runs. Only `n` itself is carried across, as a literal. Where a computation sits relative to the brackets decides which stage pays for it.

## Interlude: play with code values

Brackets produce code; escapes splice code into code; `Runcode.run` executes it:

```ocaml
# .< 2 + 4 >.;;
- : int code = .<2 + 4>.
# let x = .< 2 + 4 >. in .< .~x + .~x >.;;
- : int code = .<(2 + 4) + (2 + 4)>.
# Runcode.run .< 2 + 3 >.;;
- : int = 5
```

Type errors are caught while type-checking the *generator*, before it runs. You cannot splice code of the wrong type:

```ocaml
# .< 1 + .~(.< "two" >.) >.;;
Line 1, characters 13-18:
1 | .< 1 + .~(.< "two" >.) >.;;
                 ^^^^^
Error: This constant has type "string" but an expression was expected of type
         "int"
```

You cannot use a variable now if it will have a value only later:

```ocaml
# .< fun x -> .~(print_endline x; .<x>.) >.;;
Line 1, characters 29-30:
1 | .< fun x -> .~(print_endline x; .<x>.) >.;;
                                 ^
Error: A variable that was bound within brackets is used outside brackets
for example: .<fun x -> .~(foo x)>.
Hint: enclose the variable in brackets,
as in: .<fun x -> .~(foo .<x>.)>.;;
```

And an escape makes sense only inside a bracket:

```ocaml
# .~ .< 2 + 3 >.;;
Line 1, characters 0-14:
1 | .~ .< 2 + 3 >.;;
    ^^^^^^^^^^^^^^
Error: An escape may appear only within brackets
```

## Lesson 2: power, and a trap

Suppose a program raises many numbers to the same power. The exponent is known early, the base late: exactly the split staging wants. In [`src/power.ml`](src/power.ml), compare the ordinary recursive function with its staged version:

```ocaml
let rec unstaged n x =
  match Nat.unary n with
  | Zero -> 1
  | Succ m -> x * unstaged m x

let rec linear n x =
  match Nat.unary n with
  | Zero -> .< 1 >.
  | Succ m -> .< .~x * .~(linear m x) >.
```

They are the same function; the second only marks which parts wait for `x`. (`Nat` is a natural number, so a negative exponent is rejected where it enters the program. `Nat.unary` offers the two cases to recurse on.)

But `linear` returns code for a number, and needs code for `x`. Where does that come from? From a generated function:

```ocaml
  .< fun x -> .~(body .<x>.) >.
```

This is the last line of `specialize`, and the idiom to remember. Here `body` is `linear n`: a generator still waiting for code for `x`. In `linear`, `x` was a stage-1 variable that *held* code, so it was spliced with `.~x`. In this line `x` is a stage-2 variable, so it is written `.<x>.`, to make code that refers to it. To try it in `metaocaml`, load `Nat` first:

```ocaml
# #mod_use "src/nat.ml";;
module Nat :
...
# #use "src/power.ml";;
type strategy = Linear | Squaring_duplicated | Squaring_shared
val strategies : strategy list =
  [Linear; Squaring_duplicated; Squaring_shared]
val name : strategy -> string = <fun>
val unstaged : int -> int -> int = <fun>
val linear : int -> int code -> int code = <fun>
val square_duplicated : int code -> int code = <fun>
val square_shared : int code -> int code = <fun>
val squaring : (int code -> int code) -> int -> int code -> int code = <fun>
val specialize : strategy -> int -> (int -> int) code = <fun>
# specialize Linear (Result.get_ok (Nat.of_int 5));;
- : (int -> int) code = .<
fun x_1 -> x_1 * (x_1 * (x_1 * (x_1 * (x_1 * 1))))>.
```

(`#mod_use` loads `src/nat.ml` without its interface, so `Nat.t` shows up as plain `int` here. In the compiled programs it is a separate type.)

To multiply less, use `x^8 = (x^4)^2` and recurse by halving, given some way to `square`:

```ocaml
let rec squaring square n x =
  match Nat.binary n with
  | Nought -> .< 1 >.
  | One -> x
  | Even m -> square (squaring square m x)
  | Odd m -> .< .~x * .~(square (squaring square m x)) >.
```

Squaring code looks trivial, and this is the trap:

```ocaml
let square_duplicated c = .< .~c * .~c >.
```

`c` is not a number. It is *code*, and splicing it twice writes it out twice. That is harmless when the code is only a variable, which is why `linear` may splice `x` many times. But `c` may be a whole computation, and then the generated program does the work twice, side effects included:

```ocaml
# let square_duplicated c = .< .~c * .~c >.;;
val square_duplicated : int code -> int code = <fun>
# let noisy = .< (print_endline "working"; 3) >.;;
val noisy : int code = .<Stdlib.print_endline "working"; 3>.
# square_duplicated noisy;;
- : int code = .<
(Stdlib.print_endline "working"; 3) * (Stdlib.print_endline "working"; 3)>.
# Runcode.run (square_duplicated noisy);;
working
working
- : int = 9
```

The cure is to splice once, into a generated `let`, and use the variable twice:

```ocaml
let square_shared c = .< let y = .~c in y * y >.
```

The `merry-fxmas-power` program shows what each strategy generates. Count the multiplications for `x^8`: eight, then seven, then three. (In general that is `n`, then `n - 1`, then between `log2 n` and twice that. The tests count them.)

```console
$ dune exec merry-fxmas-power -- 8 2
linear:
.<
fun x_1 -> x_1 * (x_1 * (x_1 * (x_1 * (x_1 * (x_1 * (x_1 * (x_1 * 1)))))))>.
result: 256

squaring, duplicated:
.<fun x_2 -> ((x_2 * x_2) * (x_2 * x_2)) * ((x_2 * x_2) * (x_2 * x_2))>.
result: 256

squaring, shared:
.<
fun x_3 ->
  let y_6 = let y_5 = let y_4 = x_3 in y_4 * y_4 in y_5 * y_5 in y_6 * y_6>.
result: 256
```

Halving with duplication gains nothing real, because every squaring doubles the code beneath it: the one multiplication it saves is `linear`'s useless `* 1`. Notice also the names `y_4`, `y_5` and `y_6`: the source says `y` each time, and MetaOCaml renames, so that one generated variable can never capture another. This is called *hygiene*.

## Lesson 3: from interpreter to compiler

Lesson 1 needed a generator written by hand for one particular song. Suppose we want many songs. Then we want a *language* of songs, defined in [`src/carol.mli`](src/carol.mli):

```ocaml
type verse =
  | Sing of no_count part list  (** One line, outside any countdown. *)
  | Countdown of Nat.t * unit part list
      (** The line once for each count, from the given number down to 1. *)

type t = verse list
```

A line is a list of parts: `Text`, the current `Count`, or the `Name` of whoever is being sung to. (The type parameter only keeps `Count ()` out of lines that are not in a countdown.) This is the carol that we will compile, from [`src/carol.ml`](src/carol.ml):

```ocaml
let christmas count =
  [
    Sing [ Text "Dear "; Name; Text "," ];
    Countdown
      (count, [ Text "Merry Christmas "; Count (); Text ", "; Name; Text "!" ]);
  ]
```

Both the interpreter and the compiler begin with `lines`, ordinary code that expands every countdown into its lines and joins neighbouring text. Each line comes out as a list of pieces: `Known s`, for text already known, or `The_name`.

The interpreter prints each line. From [`src/carol.ml`](src/carol.ml):

```ocaml
let interpret carol name =
  let text = function
    | Known s -> s
    | The_name -> name
  in
  List.iter
    (fun line -> print_endline (String.concat "" (List.map text line)))
    (lines carol)
```

Now ask the staging question: what is known early, and what late? The carol is known early; the name comes late. So bracket what depends on the name, and leave the rest, `lines` included, alone:

```ocaml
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
```

This has the interpreter's shape: `text` handles the same two cases, and the same `lines` are visited in the same order. We changed one thing, by hand: `name` is no longer a string but *code* for a string, so whatever is built from it must be code too. Nothing is sung. A carol goes in and an OCaml program comes out, and a program that translates one language into another is a **compiler**. As in lesson 2, `compile` wraps the body in a function, `.< fun name -> .~(compile_body carol .<name>.) >.`. The program shows the translation and then runs it:

```console
$ dune exec merry-fxmas-carol -- 3 Bill
.<
fun name_1 ->
  Stdlib.print_endline ("Dear " ^ (name_1 ^ ","));
  Stdlib.print_endline ("Merry Christmas 3, " ^ (name_1 ^ "!"));
  Stdlib.print_endline ("Merry Christmas 2, " ^ (name_1 ^ "!"));
  Stdlib.print_endline ("Merry Christmas 1, " ^ (name_1 ^ "!"));
  ()>.

Dear Bill,
Merry Christmas 3, Bill!
Merry Christmas 2, Bill!
Merry Christmas 1, Bill!
```

The carol's data structure has vanished: no lists, no matching, no counting. And because `lines` ran in stage 1, known text is already joined up: `"Merry Christmas "`, `3` and `", "` became one literal. Specializing an interpreter to one program gives that program, compiled. This is known as the *first Futamura projection*, after Yoshihiko Futamura.

And lesson 1? Its countdown is just one more carol, written here as in [`test/laws.ml`](test/laws.ml):

```ocaml
      Countdown
        (nat 25, [ Text "Merry Christmas Bill "; Count (); Text "!" ]);
```

Give it to `compile_body` and out comes, character for character, the code that lesson 1's handwritten generator produced. That test checks exactly this.

## Is it worth it?

Not always. Generated code must be compiled while the program runs, and that costs far more than a few multiplications. The benchmark weighs one against the other:

```console
$ dune exec ./bench/bench.exe
```

For `x^16`, in bytecode, on an Apple M3 Ultra (2026-12-30, typical of five runs). Each strategy is compared with an ordinary function that recurses or loops in the same way, and multiplies in the same order:

| Strategy | Ordinary code | Generated code | Generate and compile | Calls to pay back |
| --- | --- | --- | --- | --- |
| `Linear` | loop, 92 ns | 26 ns | 1.0 ms | about 16,000 |
| `Squaring_duplicated` | halving, 57 ns | 27 ns | 1.1 ms | about 35,000 |
| `Squaring_shared` | halving, 57 ns | 12 ns | 0.7 ms | about 16,000 |

So the generated functions are about 2 to 5 times faster, and still a loss unless they are called many thousands of times. The trap is expensive too. The duplicated code multiplies 15 times where ordinary halving multiplies 4 times, so it gains least, and it takes longest to compile because there is most of it.

Generating while the program runs pays when stage 1 runs once and stage 2 runs often. If everything stage 1 needs is known before the program even starts, there is a better way.

## Lesson 4: ship the generated code

So far each program has generated code, compiled it and run it, all in one process. But a code value is a piece of OCaml, and OCaml can be written to a file. [`src/offline.ml`](src/offline.ml) does that:

```ocaml
let print_definition ppf name code =
  Format.fprintf ppf "@[<2>let %s =@ %a@]@." name Codelib.format_code
    (Codelib.close_code code)
```

`format_code` prints code without its brackets, and `close_code` is explained [below](#what-cannot-be-shipped). The `@` signs in the format only say where lines may break.

While the project is being *built*, [`standalone/generate.ml`](standalone/generate.ml) uses it to compile lesson 3's carol, and the result is [`standalone/song.ml`](standalone/song.ml):

```ocaml
let sing =
  fun name_1 ->
    Stdlib.print_endline ("Dear " ^ (name_1 ^ ","));
    Stdlib.print_endline ("Merry Christmas 3, " ^ (name_1 ^ "!"));
    Stdlib.print_endline ("Merry Christmas 2, " ^ (name_1 ^ "!"));
    Stdlib.print_endline ("Merry Christmas 1, " ^ (name_1 ^ "!"));
    ()
```

That is ordinary OCaml. No brackets are left, and any OCaml compiler accepts it, not only MetaOCaml's. [`standalone/main.ml`](standalone/main.ml) calls `Song.sing`, dune compiles the two to native code, and stage 2 is now a program of its own:

```console
$ dune exec merry-fxmas-standalone -- Bill
Dear Bill,
Merry Christmas 3, Bill!
Merry Christmas 2, Bill!
Merry Christmas 1, Bill!
```

It sings what `merry-fxmas-carol -- 3 Bill` sings, but it contains no carol, no interpreter and no compiler. From start to finish it takes about 3 ms where lesson 3's program takes about 25 ms, and its file is 0.5 MB instead of 24 MB. The price is that the song was fixed when the program was built. So choosing a stage means asking when each input is known: here the carol when the program is built, and the name when it runs.

### What cannot be shipped

Code can refer to a value of the process that generates it. That is fine while both stages share a process:

```ocaml
# let shout s = String.uppercase_ascii s ^ "!";;
val shout : string -> string = <fun>
# let greet = .< fun name -> print_endline (shout name) >.;;
The code built at Line 1, characters 15-53 has hardly serializable CSPs: shout at Line 1, characters 42-47

It may be allowed in the future: do tell if you need it.
val greet : (string -> unit) code = .<
  fun name_2 -> Stdlib.print_endline (csp_shout_3 name_2)>.
# Runcode.run greet "Bill";;
BILL!
- : unit = ()
```

MetaOCaml warns about it already. (A *CSP* is a stage-1 value that the code uses, by *cross-stage persistence*, like the string `s` in lesson 1.) A string can be written out as a literal; a function cannot. `print_endline` is a function too, but it belongs to a compiled library, so the code can refer to it by name, as `Stdlib.print_endline`. `shout` exists only in this session's memory, and no other program can find it there. This is what `close_code` in `print_definition` is for. It turns a `'a code` into a `'a closed_code`, and refuses if the code depends on such a value:

```ocaml
# Codelib.close_code greet;;
Exception:
Failure
 "The code built at Line 1, characters 15-53 has hardly serializable CSPs: shout at Line 1, characters 42-47\n\nIt may be allowed in the future: do tell if you need it.".
```

`format_code` accepts only a `closed_code`, so nobody can forget to call `close_code`.

### Was it worth it now?

The compile time has moved into the build, so there is nothing to pay back. The generated power functions can be compiled natively too, against the same ordinary functions compiled natively:

```console
$ dune exec ./bench/native.exe
```

For `x^16`, on the same machine and day, typical of five runs:

| Strategy | Ordinary code | Generated code |
| --- | --- | --- |
| `Linear` | loop, 16 ns | 15 ns |
| `Squaring_duplicated` | halving, 7.5 ns | 4.0 ns |
| `Squaring_shared` | halving, 7.5 ns | 4.0 ns |

Unrolling the loop now gains almost nothing: in native code its bookkeeping costs little beside sixteen multiplications. Removing halving's tests and recursive calls still makes it twice as fast.

GitHub's machines agree (2026-12-30): on an AMD EPYC 7763, an Intel Xeon 8573C and an Apple M1, unrolling changed the time by less than a tenth. The order of the multiplications can matter far more. This loop computes `x * !result`, like the generated code. With `!result * x` it seems to take about 17 ns on the Xeon instead of 30 (that run did not name its processor, but its other figures match). The answer is the same, but OCaml compiles the two orders differently. So when you compare generated code with ordinary code, let them differ in one thing only.

And lesson 2's trap seems to have gone. That is only because the native compiler merges repeated arithmetic. It cannot merge work that has side effects: compiled natively, `noisy` would still print twice.

## Exercises

Work in `metaocaml`, started from the project root. Begin with

```ocaml
# #mod_use "src/nat.ml";;
module Nat :
...
# let nat n = Result.get_ok (Nat.of_int n);;
val nat : int -> int = <fun>
```

and then load the lesson's file with `#use`: `src/power.ml` for exercises 2 and 3, `src/carol.ml` for 4 and 5, `src/offline.ml` for 6. If MetaOCaml says that a constructor cannot be used within brackets, match on it outside them.

1. **Warm up.** Write a countdown that counts *up* to `n`. Do it once by moving the escape and once by recursing upward. Does the generated code do any more work than before?
2. **Finish the optimization.** `linear` ends in a useless `* 1`. Remove it in stage 1. (The power 0 must still give 1.)
3. **Remove a useless `let`.** `square_shared` generates `let y_4 = x_3 in y_4 * y_4`, naming something that already has a name. Bind only what needs binding. (Hint: do not try to look inside the code. Have the generator return, with each piece of code, whether it is already just a variable.)
4. **Extend the language.** Define a larger language of carols that also has `Repeat`, which sings a whole carol several times, and translate it into `Carol.t`. Without a change to either, the interpreter and the compiler can both sing it. What happens to the size of the generated code, and when would a generated loop be better?
5. **Move the boundary.** Write lesson 1's generator with type `(int -> unit) Codelib.code`, so that the count is known only in stage 2. What must the generated code contain now that it did not before? (Harder: write a generator that takes the parts of one `Countdown` line and returns `(int -> string -> unit) Codelib.code`, a function of the count and the name. Why can `lines` no longer do the job?)
6. **Ship it.** Change `greet` from lesson 4 so that it can be written to a file. There are two ways: leave nothing in the code that refers to `shout`, or put `shout` in a library that the finished program uses too. To see the file's contents, call `print_definition Format.std_formatter "greet" greet`.

The answers are in [`solutions/solutions.ml`](solutions/solutions.ml), and the code they generate in [`test/answers.expected`](test/answers.expected). They are more useful once you have tried.

## How the tests keep this honest

Comparing a program's output cannot tell whether it is staged: a generator that returns `.< for i = 25 downto 1 do ... done >.` prints the same 25 lines. So `dune test` compares the *generated code* too, with [`test/generated_code.expected`](test/generated_code.expected).

The same command holds the generated code to laws on random inputs, and replays this page. [What each test guards](docs/ARCHITECTURE.md#what-each-test-guards) has the full list, and how the tests themselves are tested.

## Project layout

| Path | Contents |
| --- | --- |
| [`src/countdown.ml`](src/countdown.ml) | Lesson 1: the countdown generator. |
| [`src/power.ml`](src/power.ml) | Lesson 2: three ways to generate a power function. |
| [`src/carol.ml`](src/carol.ml) | Lesson 3: a carol interpreter, and the compiler made from it. |
| [`src/nat.ml`](src/nat.ml) | Natural numbers, and the cases a generator recurses on. |
| [`src/offline.ml`](src/offline.ml) | Lesson 4: writing generated code to a file. |
| [`bin/`](bin/) | The programs of lessons 1 to 3: `merry-fxmas`, `merry-fxmas-power`, `merry-fxmas-carol`. |
| [`standalone/`](standalone/) | Lesson 4's generator, the song it wrote, and the native program `merry-fxmas-standalone`. |
| [`solutions/`](solutions/) | Answers to the exercises. |
| [`test/`](test/) | The tests described above. |
| [`bench/`](bench/) | What staging costs and saves: in bytecode while running, and in native code. |
| [`dune-project`](dune-project) | Package metadata; `merry-fxmas.opam` is generated from it. |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | How the build is wired to the MetaOCaml compiler, and why. |
| [`AGENTS.md`](AGENTS.md) | Working rules for contributors and coding agents. |

`merry-fxmas.opam` is generated: edit `dune-project` instead, then run `dune build @opam` and `dune promote`. CI fails if the two disagree.

## Further reading

- [BER MetaOCaml home page](https://okmij.org/ftp/ML/MetaOCaml.html), especially its "Introduction to staging and MetaOCaml" and "Cross-stage persistence" sections.
- [Reconciling Abstraction with High Performance: A MetaOCaml approach](https://okmij.org/ftp/meta-programming/tutorial/), a full tutorial.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for why most of the programs are bytecode and how dune links MetaOCaml's runtime library.
