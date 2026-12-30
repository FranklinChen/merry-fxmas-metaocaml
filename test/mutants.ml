(*
  Do the tests and the compiler notice a fault? Put faults into copies of the
  project, one in each. Each fault names what must notice it: a test, in a copy
  that still builds, or the compiler, which must refuse to build the copy.

    dune exec ./test/mutants.exe

  Not part of `dune test`: it runs the whole suite once for each fault.
*)

(* With words that must be in the complaint. *)
type guard =
  | Test of string
  | Compiler of string

type fault = {
  what : string;
  file : string;
  before : string;  (* must occur exactly once in the file *)
  after : string;
  noticed_by : guard;
}

let faults =
  [
    {
      what = "the greeting is built in stage 2";
      file = "src/countdown.ml";
      before =
        {|    let s = "Merry Christmas Bill " ^ string_of_int n ^ "!" in
    .<
      begin
        print_endline s;|};
      after =
        {|    .<
      begin
        print_endline ("Merry Christmas Bill " ^ string_of_int n ^ "!");|};
      noticed_by = Test "test/generated_code.expected";
    };
    {
      what = "the countdown stops at 2";
      file = "src/countdown.ml";
      before = "if n > 0";
      after = "if n > 1";
      noticed_by = Test "test/main.expected";
    };
    {
      what = "zero is refused";
      file = "src/nat.ml";
      before = "if n < 0";
      after = "if n <= 0";
      noticed_by = Test "a natural number is an int that is not negative";
    };
    {
      what = "halving forgets the odd factor";
      file = "src/power.ml";
      before = ".< .~x * .~(square (squaring square m x)) >.";
      after = "square (squaring square m x)";
      noticed_by = Test "every strategy computes the power";
    };
    {
      what = "the shared square is duplicated";
      file = "src/power.ml";
      before = ".< let y = .~c in y * y >.";
      after = ".< .~c * .~c >.";
      noticed_by = Test "every strategy multiplies as often as it should";
    };
    {
      (* The interpreter and the compiler share this code, so comparing them
         with each other would show nothing. *)
      what = "joined text is swapped";
      file = "src/carol.ml";
      before = "Known (a ^ b)";
      after = "Known (b ^ a)";
      noticed_by = Test "the interpreter sings the carol";
    };
    {
      what = "the compiler drops a line's last piece";
      file = "src/carol.ml";
      before = "| [ piece ] -> text piece";
      after = {|| [ _ ] -> .< "" >.|};
      noticed_by = Test "the compiled carol sings the same";
    };
    {
      what = "code that cannot work in a file is written anyway";
      file = "src/offline.ml";
      before = "Codelib.close_code code";
      after = "Codelib.close_code ~csp:Codelib.CSP_ok code";
      noticed_by = Test "code that needs a value from this process";
    };
    {
      what = "the shipped song counts from 4";
      file = "standalone/generate.ml";
      before = "Nat.of_int 3";
      after = "Nat.of_int 4";
      noticed_by = Test "README: this excerpt is not in standalone/song.ml";
    };
    {
      what = "an answer to an exercise stops early";
      file = "solutions/solutions.ml";
      before = "if i <= n";
      after = "if i < n";
      noticed_by = Test "FAILED: 1, recursing upward";
    };
    {
      what = "the README shows a false answer";
      file = "README.md";
      before = "- : int = 9";
      after = "- : int = 10";
      noticed_by = Test "README.md";
    };
    {
      what = "the README quotes old source";
      file = "README.md";
      before = "  | One -> x\n";
      after = "  | One -> .< .~x >.\n";
      noticed_by = Test "README: this excerpt is not in src/power.ml";
    };
    {
      what = "the README names the wrong file";
      file = "README.md";
      before = "From [`src/carol.ml`](src/carol.ml)";
      after = "From [`src/carol.ml`](src/nat.ml)";
      noticed_by = Test "README: this excerpt is not in src/nat.ml";
    };
    {
      what = "the README has a block that nothing checks";
      file = "README.md";
      before = "## Exercises\n";
      after = "```sh\nfalse\n```\n\n## Exercises\n";
      noticed_by = Test "README: a \"sh\" block";
    };
    {
      what = "the README has an indented block";
      file = "README.md";
      before = "## Exercises\n";
      after = "  ```ocaml\n  false\n  ```\n\n## Exercises\n";
      noticed_by = Test "README: write code blocks unindented";
    };
    {
      what = "the README shows false output of a program";
      file = "README.md";
      before = "result: 256\n\nsquaring, duplicated";
      after = "result: 255\n\nsquaring, duplicated";
      noticed_by = Test "README.md";
    };
    {
      what = "the README shows a false line after an elision";
      file = "README.md";
      before = "...\nMerry Christmas Bill 1!\n```";
      after = "...\nMerry Christmas Bill 2!\n```";
      noticed_by = Test "README.md";
    };
    {
      what = "the README shows output of a command that is not run";
      file = "README.md";
      before = "$ eval $(opam env)\n```";
      after = "$ eval $(opam env)\ndone\n```";
      noticed_by = Test "README: output is shown under `eval $(opam env)`";
    };
    {
      what = "the README quotes part of a line";
      file = "README.md";
      before = "```ocaml\nlet square_duplicated c";
      after = "```ocaml\nsquare_duplicated c";
      noticed_by = Test "README: this excerpt is not in src/power.ml";
    };
    {
      what = "the README runs a command that fails";
      file = "README.md";
      before = "merry-fxmas-power -- 8 2\nlinear";
      after = "merry-fxmas-power -- 8 two\nlinear";
      noticed_by = Test "README: `merry-fxmas-power 8 two` exited with 2";
    };
    {
      what = "a program ignores an argument";
      file = "bin/carol.ml";
      before = "      sing name";
      after = {|      ignore name; sing "Bill"|};
      noticed_by = Test "test/programs.expected";
    };
    {
      what = "a program shows compiled code but runs the interpreter";
      file = "bin/carol.ml";
      before = "      sing name";
      after = "      Carol.interpret (Carol.christmas count) name";
      noticed_by = Compiler "unused variable sing";
    };
    {
      what = "a program shows generated code but runs ordinary code";
      file = "bin/power.ml";
      before = "(power x)";
      after = "(Power.unstaged n x)";
      noticed_by = Compiler "unused variable power";
    };
    {
      what = "the standalone program is bytecode";
      file = "standalone/dune";
      before = "(modes exe)";
      after = "(modes byte)";
      noticed_by = Compiler {|"Song" referenced from|};
    };
    {
      what = "a count of -1 is greeted";
      file = "src/countdown.ml";
      before = "if n > 0";
      after = "if n > 0 || n = -1";
      noticed_by = Test "the countdown greets once for each count";
    };
  ]

let sources =
  [
    "dune-project"; "merry-fxmas.opam"; "README.md"; "src"; "bin"; "test";
    "bench"; "standalone"; "solutions";
  ]

let read_file file = In_channel.with_open_bin file In_channel.input_all

let write_file file text =
  Out_channel.with_open_bin file (fun oc -> output_string oc text)

let split_at part text = Str.split_delim (Str.regexp_string part) text

let replace fault text =
  match split_at fault.before text with
  | [ left; right ] -> Ok (left ^ fault.after ^ right)
  | pieces ->
      Error
        (Printf.sprintf "%s contains %S %d times, not once" fault.file
           fault.before
           (List.length pieces - 1))

(* A whole build and test takes about 5 seconds when several run at once. *)
let seconds_allowed = 120.

(* Whether the command succeeds, in the time allowed: a fault can make a test
   run for ever. Not Sys.command, which runs one at a time. *)
let run command arguments ~log =
  let out =
    Unix.openfile log [ O_WRONLY; O_CREAT; O_TRUNC; O_CLOEXEC ] 0o600
  in
  let argv = Array.of_list (command :: arguments) in
  let pid = Unix.create_process command argv Unix.stdin out out in
  Unix.close out;
  let deadline = Unix.gettimeofday () +. seconds_allowed in
  let rec wait () =
    match Unix.waitpid [ WNOHANG ] pid with
    | 0, _ when Unix.gettimeofday () < deadline ->
        Unix.sleepf 0.02;
        wait ()
    | 0, _ ->
        (* dune stops what it has started. *)
        Unix.kill pid Sys.sigterm;
        ignore (Unix.waitpid [] pid);
        Out_channel.with_open_gen [ Open_append ] 0o600 log (fun oc ->
            Printf.fprintf oc "\nstopped after %.0f seconds\n" seconds_allowed);
        false
    | _, WEXITED 0 -> true
    | _, (WEXITED _ | WSIGNALED _ | WSTOPPED _) -> false
  in
  wait ()

(* [Ok ()] if the fault was noticed, or why it does not count. *)
let try_fault directory fault =
  let ( let* ) = Result.bind in
  let log = Filename.concat directory "log" in
  let dune arguments = run "dune" (arguments @ [ "--root"; directory ]) ~log in
  let* () =
    if run "cp" (("-R" :: sources) @ [ directory ]) ~log then Ok ()
    else Error ("cannot copy the project: " ^ read_file log)
  in
  let file = Filename.concat directory fault.file in
  let* text = replace fault (read_file file) in
  write_file file text;
  let complains words =
    if List.length (split_at words (read_file log)) > 1 then Ok ()
    else
      Error (Printf.sprintf "noticed, but not by %S:\n%s" words (read_file log))
  in
  match (fault.noticed_by, dune [ "build" ]) with
  | Compiler words, false -> complains words
  | Compiler _, true -> Error "NOT NOTICED: it builds"
  | Test _, false ->
      Error ("does not build, so it tests nothing:\n" ^ read_file log)
  | Test words, true ->
      if dune [ "test" ] then Error "NOT NOTICED: every test passed"
      else complains words

(* Inside _build, so that what an interrupted run leaves behind is overwritten
   by the next one, is ignored by git, and goes away with `dune clean`. *)
let copies = Filename.concat "_build" "mutants"

let remove directory =
  if not (run "rm" [ "-rf"; directory ] ~log:Filename.null) then
    failwith ("cannot remove " ^ directory)

let try_in_copy i fault =
  let directory =
    Filename.concat (Sys.getcwd ()) (Filename.concat copies (string_of_int i))
  in
  Sys.mkdir directory 0o700;
  Fun.protect
    ~finally:(fun () -> remove directory)
    (fun () -> try_fault directory fault)

(* Several at a time, but not one for each core: every dune starts processes of
   its own. *)
let try_all faults =
  let faults = Array.of_list faults in
  let results = Array.map (fun _ -> Error "not tried") faults in
  let next = Atomic.make 0 in
  let rec worker () =
    let i = Atomic.fetch_and_add next 1 in
    if i < Array.length faults then (
      results.(i) <- try_in_copy i faults.(i);
      worker ())
  in
  let workers = max 1 (Domain.recommended_domain_count () / 4) in
  List.init workers (fun _ -> Domain.spawn worker) |> List.iter Domain.join;
  Array.to_list results

let rec go_to_project_root () =
  if not (Sys.file_exists "dune-project") then
    if Sys.getcwd () = Filename.dirname (Sys.getcwd ()) then
      failwith "run this inside the project"
    else (
      Sys.chdir Filename.parent_dir_name;
      go_to_project_root ())

let () =
  go_to_project_root ();
  remove copies;
  Sys.mkdir copies 0o700;
  let log = Filename.concat copies "log" in
  if not (run "dune" [ "test"; "--root"; "." ] ~log) then (
    prerr_endline ("`dune test` fails already; fix that first:\n" ^ read_file log);
    exit 1);
  let report fault = function
    | Ok () -> Printf.printf "noticed: %s\n" fault.what
    | Error problem -> Printf.printf "PROBLEM: %s: %s\n" fault.what problem
  in
  let results = try_all faults in
  List.iter2 report faults results;
  if not (List.for_all Result.is_ok results) then exit 1
