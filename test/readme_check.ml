(*
  Write a copy of the README with every example corrected to what really happens,
  so that dune can diff the two. Arguments: the README, and the file to write.

  Guards: that the tutorial tells the truth. Its examples are text, which no
  type reaches. Three kinds of fenced block are checked:

  - ocaml, starting with "# ": a toplevel session. The phrases of all sessions
    are fed, in order, to one `metaocaml`, and its answers replace those shown.
  - ocaml, otherwise: an excerpt, which must occur as whole lines in the source
    file most recently linked to in the text above it.
  - console: the output shown under `$ dune exec PROGRAM` is replaced by what
    PROGRAM prints. Commands shown without output are left alone; output shown
    under any other command is an error, since nothing would be checking it.

  Any other kind of block is an error too, except a mermaid diagram.

  In expected output a line "..." stands for any number of lines.
*)

let fail fmt =
  Printf.ksprintf
    (fun message ->
      prerr_endline ("README: " ^ message);
      exit 1)
    fmt

let starts prefix s = String.starts_with ~prefix s
let ends suffix s = String.ends_with ~suffix s

let drop_prefix prefix s =
  let n = String.length prefix in
  String.sub s n (String.length s - n)

let read_file file = In_channel.with_open_bin file In_channel.input_all

(* A program's output as lines, without trailing blanks or outer blank lines. *)
let output_lines text =
  let drop_blank = List.drop_while (( = ) "") in
  let right_trim line = drop_prefix "|" (String.trim ("|" ^ line)) in
  String.split_on_char '\n' text
  |> List.map right_trim |> drop_blank |> List.rev |> drop_blank |> List.rev

let shell command =
  let file = Filename.temp_file "readme" ".out" in
  let status = Sys.command (command ^ " > " ^ Filename.quote file ^ " 2>&1") in
  let text = read_file file in
  Sys.remove file;
  if status <> 0 then fail "`%s` exited with %d:\n%s" command status text;
  text

let rec matches expected actual =
  match (expected, actual) with
  | [], [] -> true
  | "..." :: expected', _ -> (
      matches expected' actual
      ||
      match actual with
      | [] -> false
      | _ :: actual' -> matches expected actual')
  | e :: expected', a :: actual' -> e = a && matches expected' actual'
  | [], _ :: _ | _ :: _, [] -> false

(* Keep what the README shows if it is right, elisions included. *)
let correct expected actual = if matches expected actual then expected else actual

(* Something typed, and the output shown under it. *)
type exchange = {
  typed : string list;
  shown : string list;
}

type block =
  | Prose of string
  | Session of exchange list
  | Excerpt of string list
  | Console of exchange list
  | Diagram of string list

(* Split a block into exchanges. [typed] takes the input off the front. *)
let rec exchanges ~prompt ~typed = function
  | [] -> []
  | lines ->
      let input, rest = typed lines in
      let is_output line = not (starts prompt line) in
      { typed = input; shown = List.take_while is_output rest }
      :: exchanges ~prompt ~typed (List.drop_while is_output rest)

let rec phrase = function
  | [] -> fail "a toplevel phrase does not end in ;;"
  | line :: rest when ends ";;" line -> ([ line ], rest)
  | line :: rest ->
      let lines, rest = phrase rest in
      (line :: lines, rest)

let command = function
  | line :: rest when starts "$ " line -> ([ line ], rest)
  | _ -> fail "a console block does not start with a $ command"

let block language body =
  match (language, body) with
  | "ocaml", first :: _ when starts "# " first ->
      Session (exchanges ~prompt:"# " ~typed:phrase body)
  | "ocaml", _ -> Excerpt body
  | "console", _ -> Console (exchanges ~prompt:"$ " ~typed:command body)
  | "mermaid", _ -> Diagram body
  | _ -> fail "a %S block, which nothing would check" language

let rec parse = function
  | [] -> []
  | line :: rest when starts "```" line ->
      let rec body acc = function
        | "```" :: rest -> (List.rev acc, rest)
        | line :: rest -> body (line :: acc) rest
        | [] -> fail "unclosed %s block" line
      in
      let lines, rest = body [] rest in
      block (drop_prefix "```" line) lines :: parse rest
  | line :: _ when starts "```" (String.trim line) || starts "~~~" (String.trim line) ->
      fail "write code blocks unindented, with backquotes: %s" line
  | line :: rest -> Prose line :: parse rest

(* metaocaml's answer to each phrase. A marker printed between phrases says
   where one answer ends. *)
let marker = "@@readme_check@@"

let toplevel phrases =
  let file = Filename.temp_file "readme" ".ml" in
  let mark = Printf.sprintf "let () = print_endline %S;;\n" marker in
  Out_channel.with_open_bin file (fun oc ->
      List.iter
        (fun lines ->
          output_string oc mark;
          output_string oc (drop_prefix "# " (String.concat "\n" lines) ^ "\n"))
        phrases);
  let text = shell ("metaocaml -noinit -noprompt < " ^ Filename.quote file) in
  Sys.remove file;
  match Str.split_delim (Str.regexp_string (marker ^ "\n")) text with
  | [] -> []
  | _banner :: answers -> List.map output_lines answers

let run_command { typed; shown } =
  let line = drop_prefix "$ " (String.concat "" typed) in
  match (shown, String.split_on_char ' ' line) with
  | [], _ -> { typed; shown }
  | _, "dune" :: "exec" :: program :: arguments ->
      let arguments = List.filter (( <> ) "--") arguments in
      let actual = output_lines (shell (String.concat " " (program :: arguments))) in
      { typed; shown = correct shown actual }
  | _ -> fail "output is shown under `%s`, which is not checked" line

let contains text excerpt =
  match Str.search_forward (Str.regexp_string excerpt) text 0 with
  | (_ : int) -> true
  | exception Not_found -> false

(* The last source file a line of prose links to, as in "](src/nat.ml)". *)
let linked_source line =
  let target after =
    match String.split_on_char ')' after with
    | target :: _ :: _ when ends ".ml" target || ends ".mli" target ->
        Some target
    | _ -> None
  in
  String.split_on_char '(' line |> List.rev |> List.find_map target

let check_excerpt source lines =
  let excerpt = String.concat "\n" lines ^ "\n" in
  match source with
  | None -> fail "no source file is linked to before this excerpt:\n%s" excerpt
  | Some file ->
      if not (contains ("\n" ^ read_file file) ("\n" ^ excerpt)) then
        fail "this excerpt is not in %s:\n%s" file excerpt

let () =
  let text = read_file Sys.argv.(1) in
  let lines =
    match List.rev (String.split_on_char '\n' text) with
    | "" :: lines -> List.rev lines
    | _ -> fail "no newline at end of file"
  in
  let blocks = parse lines in
  let phrases =
    List.concat_map
      (function
        | Session exchanges -> List.map (fun e -> e.typed) exchanges
        | Prose _ | Excerpt _ | Console _ | Diagram _ -> [])
      blocks
  in
  (* Answers are consumed in the order the phrases were collected. *)
  let answer exchange answers =
    match Seq.uncons !answers with
    | Some (actual, rest) ->
        answers := rest;
        { exchange with shown = correct exchange.shown actual }
    | None -> fail "metaocaml stopped before answering every phrase"
  in
  let answers = ref (List.to_seq (toplevel phrases)) in
  let session exchanges = List.map (fun e -> answer e answers) exchanges in
  let flatten = List.concat_map (fun { typed; shown } -> typed @ shown) in
  Out_channel.with_open_bin Sys.argv.(2) (fun oc ->
      let write line = output_string oc (line ^ "\n") in
      let fenced language lines =
        write ("```" ^ language);
        List.iter write lines;
        write "```"
      in
      let correct_block source = function
        | Prose line ->
            write line;
            (match linked_source line with None -> source | linked -> linked)
        | Session exchanges ->
            fenced "ocaml" (flatten (session exchanges));
            source
        | Excerpt lines ->
            check_excerpt source lines;
            fenced "ocaml" lines;
            source
        | Console exchanges ->
            fenced "console" (flatten (List.map run_command exchanges));
            source
        | Diagram lines ->
            fenced "mermaid" lines;
            source
      in
      ignore (List.fold_left correct_block None blocks))
