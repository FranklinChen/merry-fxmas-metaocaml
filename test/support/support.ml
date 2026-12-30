open Merry_fxmas
module Print = QCheck2.Print

let nat n =
  match Nat.of_int n with
  | Ok n -> n
  | Error e -> QCheck2.Test.fail_report (Nat.error_message e)

let printed f =
  let file = Filename.temp_file "merry" ".txt" in
  Fun.protect
    ~finally:(fun () -> Sys.remove file)
    (fun () ->
      let out = Unix.openfile file [ O_WRONLY; O_TRUNC ] 0o600 in
      flush stdout;
      let saved = Unix.dup Unix.stdout in
      Unix.dup2 out Unix.stdout;
      Fun.protect f ~finally:(fun () ->
          flush stdout;
          Unix.dup2 saved Unix.stdout;
          Unix.close saved;
          Unix.close out);
      In_channel.with_open_bin file In_channel.input_all)

let text code = Format.asprintf "%a" Codelib.print_code code

let multiplications code =
  let count = ref 0 in
  let expr (self : Ast_iterator.iterator) (e : Parsetree.expression) =
    (match e.pexp_desc with
    | Pexp_ident { txt; _ } when Longident.last txt = "*" -> incr count
    | _ -> ());
    Ast_iterator.default_iterator.expr self e
  in
  let iterator = { Ast_iterator.default_iterator with expr } in
  iterator.expr iterator (Codelib.ast_of_code (Codelib.close_code code));
  !count

let product n x = List.fold_left ( * ) 1 (List.init n (fun _ -> x))

let carol =
  let natural = nat in
  let open QCheck2.Gen in
  let anywhere () =
    [ map (fun s -> Carol.Text s) string_small; return Carol.Name ]
  in
  let parts part = list_size (int_bound 5) (oneof part) in
  let countdown n parts = Carol.Countdown (natural n, parts) in
  list_size (int_bound 4)
    (oneof
       [
         map (fun parts -> Carol.Sing parts) (parts (anywhere ()));
         map2 countdown
           (oneof_weighted [ (9, int_bound 5); (1, int_bound 120) ])
           (parts (return (Carol.Count ()) :: anywhere ()));
       ])

let show_part show_count = function
  | Carol.Text s -> Printf.sprintf "Text %S" s
  | Name -> "Name"
  | Count c -> show_count c

let show_carol carol =
  let verse = function
    | Carol.Sing parts ->
        "Sing "
        ^ Print.list (show_part (function (_ : Carol.no_count) -> .)) parts
    | Countdown (n, parts) ->
        Printf.sprintf "Countdown (%d, %s)" (n :> int)
          (Print.list (show_part (fun () -> "Count ()")) parts)
  in
  Print.list verse carol

let sing carol name =
  let song = Buffer.create 100 in
  let part count = function
    | Carol.Text s -> Buffer.add_string song s
    | Name -> Buffer.add_string song name
    | Count c -> Buffer.add_string song (count c)
  in
  let line count parts =
    List.iter (part count) parts;
    Buffer.add_char song '\n'
  in
  List.iter
    (function
      | Carol.Sing parts -> line (function (_ : Carol.no_count) -> .) parts
      | Countdown (n, parts) ->
          for i = (n :> int) downto 1 do
            line (fun () -> string_of_int i) parts
          done)
    carol;
  Buffer.contents song
