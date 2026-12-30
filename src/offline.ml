let print_definition ppf name code =
  Format.fprintf ppf "@[<2>let %s =@ %a@]@." name Codelib.format_code
    (Codelib.close_code code)
