(** The markdown hilite library depends on {! Cmarkit}. It provides a
    convenience function {! transform} that maps over markdown documents
    converting code blocks into HTML with highlighted syntax. *)

module Options : sig
  (** These options change the behaviour of the markdown parser. *)

  type t
  (** Options for markdown transformation. *)

  val default : t
  (** The default options. *)

  val set_ocaml_mdx_syntax : bool -> t -> t
  (** Turn on or off the OCaml MDX syntax support. Turn this on if you are
      writing code blocks for OCaml like:

      {@markdown[
        ```ocaml
        # let f () = 1 + 1;;
        ```
      ]}

      It will try to strip out the [#] character for better highlighting. *)

  val set_ocaml_mdx_locations : bool -> t -> t
  (** Turn on or off the marking of locations in OCaml MDX syntax. The toplevel
      prints the location of an error, a warning or an alert as a line such as
      [Line 1, characters 4-7:]. This option wraps that line in an
      [ocaml-mdx-location] span, and the characters it locates in
      [ocaml-mdx-located] spans, so that a stylesheet can underline the
      characters and hide the line from view (but not from screen readers), as
      the toplevel does in a terminal. The text of the block does not change. A
      phrase with more than one location is left as it is.

      mdx up to 2.7.0 records columns one too high (realworldocaml/mdx#492): in
      sessions it recorded, the marks sit one character to the right.

      It has no effect unless {!set_ocaml_mdx_syntax} is on. *)
end

val transform :
  ?options:Options.t ->
  ?skip_unknown_languages:bool ->
  ?lookup_method:Hilite.tm_lookup_method ->
  ?tm:TmLanguage.t ->
  ?pre_class:string ->
  Cmarkit.Doc.t ->
  Cmarkit.Doc.t
(** [transform ?tm md] will extract code blocks from [md] and replace them with
    HTML code blocks with syntax highlighting spans.

    @param lookup_method
      How to lookup grammars using {! TmLanguage}, by default it will use
      [`Name].

    @param tm
      If no collection of textmate grammars is provided, then a default
      OCaml-centric on will be used. See {! Hilite.Syntax.langs} for details.

    @param pre_class See {! Hilite.src_code_to_html}. *)
