let run code =
  Format.printf "%a@?" Codelib.print_code code;
  Runcode.run code
