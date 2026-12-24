root = Path.join(File.cwd!(), "probe_tmp"); File.rm_rf!(root); File.mkdir_p!(root <> "/x/one"); File.mkdir_p!(root <> "/x/two")
File.cd!(root)
File.write!("x/n.livemd", "# N\r\n\r\ninput á bytes\r\n"); File.write!("x/orig.livemd", "# O\n\norig\n")
File.write!("x/one/s.livemd", "# One\n\n1\n"); File.write!("x/two/s.livemd", "# Two\n\n2\n")
File.write!("x/U.LIVEMD", "# U\n\nupper\n"); File.write!("x/p.md", "# P\n\nmd\n"); File.write!("x/c.cheatmd", "# C\n\n## a\n\n### b\n\nc\n"); File.write!("x/LICENSE", "lic\n")
File.write!("x/empty.livemd", ""); File.write!("x/bom.livemd", <<0xEF,0xBB,0xBF>> <> "# B\n\nb")
abs = File.cwd!() <> "/x/n.livemd"; out = Path.join(System.tmp_dir!(), "outside.livemd"); File.write!(out, "# Out\n\nout\n")
gen = fn extras, o, f -> ExDoc.generate("P", "1", ["unknown"], [apps: [], output: o, formatters: f, source_url: "https://github.com/e/p", proglang: ExDoc.Language.Elixir, extras: extras]) end
all = ["html", "markdown", "epub"]
dump = fn o -> for p <- Path.wildcard(o <> "/**", match_dot: true) |> Enum.sort(), File.regular?(p), not (p =~ "/dist/" and not (p =~ "sidebar_items" or p =~ "search_data")), not String.ends_with?(p, ".epub") do
  c = File.read!(p); IO.puts("  #{Path.relative_to(p, o)} #{:erlang.phash2(c)}#{if p =~ ~r/livemd$/, do: " " <> inspect(c)}") end end
cases = [
  plain: ["x/n.livemd", "x/p.md", "x/c.cheatmd", "x/LICENSE", "x/orig.livemd"], filename: [{"x/n.livemd", filename: "book", title: "T"}],
  same_names: ["x/one/s.livemd", "x/two/s.livemd"], upper: ["x/U.LIVEMD"], absolute: [abs], outside: [out], url: ["x/n.livemd", {"Ext", url: "https://a.b/z.livemd"}],
  empty: ["x/empty.livemd"], bom: ["x/bom.livemd"], dot_slash: ["./x/n.livemd"], source_same: [{"x/n.livemd", source: "x/n.livemd"}], source_same_dot: [{"x/n.livemd", source: "./x/n.livemd"}],
  md_source_md: [{"x/p.md", source: "x/p.mdx"}], missing_input: ["x/none.livemd"],
  src_other_livemd: [{"x/n.livemd", source: "x/orig.livemd"}], src_missing_livemd: [{"x/n.livemd", source: "x/nope.livemd"}], src_md: [{"x/n.livemd", source: "x/n.md"}],
  md_src_livemd: [{"x/p.md", source: "x/orig.livemd"}], md_src_missing_livemd: [{"x/p.md", source: "x/nope.livemd"}],
  same_names_src: [{"x/one/s.livemd", source: "a/s.livemd"}, {"x/two/s.livemd", source: "b/s.livemd"}]]
for {n, ex} <- cases do
  IO.puts("## #{n}"); o = "out/#{n}"
  try do gen.(ex, o, all); dump.(o) rescue e -> IO.puts("  RAISE #{Exception.message(e)}") end
end
IO.puts("## regenerate, cizi soubor, abs output")
o = File.cwd!() <> "/out/re"; gen.(["x/n.livemd", "x/orig.livemd"], o, all); File.write!(o <> "/mine.livemd", "mine"); File.mkdir_p!(o <> "/sub"); File.write!(o <> "/sub/n.livemd", "sub")
gen.(["x/orig.livemd"], o, all); IO.inspect(Path.wildcard(o <> "/**/*.livemd") |> Enum.map(&Path.relative_to(&1, o)))
IO.puts("## assets kopiruje notebook do korene")
File.mkdir_p!("nb"); File.cp!("x/n.livemd", "nb/n.livemd")
try do ExDoc.generate("P", "1", ["unknown"], apps: [], output: "out/as", formatters: ["html"], assets: %{"nb" => "."}, extras: [{"x/n.livemd", source: "x/n.md"}]); IO.inspect(File.read("out/as/n.livemd")) rescue e -> IO.puts("  RAISE #{Exception.message(e)}") end
IO.puts("## vstup lezi primo ve vystupu"); File.mkdir_p!("out/in"); File.write!("out/in/z.livemd", "# Z\n\nz\n")
gen.(["out/in/z.livemd"], "out/in", ["html"]); IO.inspect(File.read("out/in/z.livemd"))
gen.([], "out/in", ["html"]); IO.inspect(File.read("out/in/z.livemd"))
