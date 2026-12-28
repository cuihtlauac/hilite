(* Toplevel sessions in MDX mode whose output locates an error or a warning,
   with the toplevel's columns. Most are what OCaml 5.5 prints; the others have
   a location it could not print (outside the phrase, past the line, empty,
   after two phrases on one line) or a shortened message. *)

let mdx = Hilite_markdown.Options.(set_ocaml_mdx_syntax true default)
let options = Hilite_markdown.Options.set_ocaml_mdx_locations true mdx

let render ?(options = options) lines =
  Cmarkit.Doc.of_string ("```ocaml\n" ^ String.concat "\n" lines ^ "\n```\n")
  |> Hilite_markdown.transform ~options
  |> Cmarkit_html.of_doc ~safe:false

(* The text of [html], with [<<] and [>>] around located characters and [{{]
   and [}}] around location lines. *)
let marked html =
  let b = Buffer.create (String.length html) in
  let ends_with s =
    let n = Buffer.length b and k = String.length s in
    n >= k && Buffer.sub b (n - k) k = s
  in
  let closing = Stack.create () in
  (* [true] right after a [>>]: a located span that follows continues the
     run. *)
  let after_run = ref false in
  let add s =
    Buffer.add_string b s;
    after_run := false
  in
  let n = String.length html in
  let rec loop i =
    if i < n then
      match html.[i] with
      | '<' ->
          let j = String.index_from html i '>' + 1 in
          (match String.sub html i (j - i) with
          | "<span class='ocaml-mdx-located'>" ->
              if !after_run then Buffer.truncate b (Buffer.length b - 2)
              else add "<<";
              Stack.push ">>" closing
          | "<span class='ocaml-mdx-location'>" ->
              add "{{";
              Stack.push "}}" closing
          | "</span>" -> (
              match Stack.pop closing with
              | "}}" when ends_with "\n" ->
                  Buffer.truncate b (Buffer.length b - 1);
                  add "}}\n"
              | ">>" ->
                  add ">>";
                  after_run := true
              | "" -> ()
              | s -> add s)
          | tag when String.starts_with ~prefix:"<span" tag ->
              Stack.push "" closing
          | _ -> ());
          loop j
      | '&' ->
          let j = String.index_from html i ';' + 1 in
          add
            (match String.sub html i (j - i) with
            | "&lt;" -> "<"
            | "&gt;" -> ">"
            | "&quot;" -> "\""
            | "&amp;" -> "&"
            | entity -> entity);
          loop j
      | c ->
          add (String.make 1 c);
          loop (i + 1)
  in
  loop 0;
  Buffer.contents b

let show ?options name lines =
  Printf.printf "== %s\n%s" name (marked (render ?options lines))

let type_error =
  [
    "# 1 + \"a\";;";
    "Line 1, characters 4-7:";
    "Error: This constant has type string but an expression was expected of \
     type";
    "         int";
  ]

let () =
  print_string (render type_error);
  show "type error" type_error;
  show "warning, then a value"
    [
      "# let g ?(x = 0) = x;;";
      "Line 1, characters 8-9:";
      "Warning 16 [unerasable-optional-argument]: this optional argument \
       cannot be erased.";
      "";
      "val g : ?x:int -> int = <fun>";
    ];
  show "columns count bytes"
    [
      "# 1 + \"é\";;";
      "Line 1, characters 4-8:";
      "Error: This constant has type string but an expression was expected of \
       type";
      "         int";
    ];
  show "escaped characters in the range"
    [ "# 1 + \"<&>\";;"; "Line 1, characters 4-9:"; "Error: x" ];
  show "location on a continuation line"
    [
      "# if true then";
      "    print_endline \"A\";";
      "    print_endline \"C\"";
      "  else";
      "    print_endline \"B\";;";
      "Line 4, characters 2-6:";
      "Error: Syntax error";
    ];
  show "range over several lines"
    [
      "# let x : int =";
      "  \"a\" ^";
      "  \"b\";;";
      "Lines 2-3, characters 2-5:";
      "Error: This expression has type string but an expression was expected \
       of type";
      "         int";
    ];
  show "several phrases"
    [
      "# y;;";
      "Line 1, characters 0-1:";
      "Error: Unbound value y";
      "";
      "# let z = y;;";
      "Line 1, characters 8-9:";
      "Error: Unbound value y";
    ];
  show "two locations in a phrase"
    [
      "# let f ?(x = 0) ?(y = 0) = print_int (x + y);;";
      "Line 1, characters 17-18:";
      "Warning 16 [unerasable-optional-argument]: this optional argument \
       cannot be erased.";
      "";
      "Line 1, characters 8-9:";
      "Warning 16 [unerasable-optional-argument]: this optional argument \
       cannot be erased.";
      "";
      "val f : ?x:int -> ?y:int -> unit = <fun>";
    ];
  show "line outside the phrase"
    [ "# y;;"; "Line 2, characters 0-1:"; "Error: Unbound value y" ];
  show "columns past the line"
    [ "# y;;"; "Line 1, characters 0-9:"; "Error: Unbound value y" ];
  show "empty range"
    [ "# y;;"; "Line 1, characters 1-1:"; "Error: Unbound value y" ];
  show "not followed by a message"
    [
      "# print_endline \"Line 1, characters 0-1:\";;";
      "Line 1, characters 0-1:";
      "- : unit = ()";
    ];
  show "continuation line indented by a tab"
    [
      "# let f x =";
      "\tx + \"a\";;";
      "Line 2, characters 6-9:";
      "Error: This constant has type string but an expression was expected of \
       type";
      "         int";
    ];
  show "two phrases on one line"
    [ "# let a = 1;; y;;"; "Line 1, characters 0-1:"; "Error: Unbound value y" ];
  print_string (render ~options:mdx type_error);
  show ~options:mdx "option off" type_error;
  show
    ~options:
      Hilite_markdown.Options.(
        set_ocaml_mdx_locations true default |> set_ocaml_mdx_syntax true)
    "options set in either order" type_error
