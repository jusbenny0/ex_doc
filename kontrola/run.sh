set -u
R=$PWD; BASE=91bd982c; FIX=306e6853
git worktree add -q $R/../base $BASE; git worktree add -q $R/../fix $FIX; git worktree add -q $R/../mut $FIX
git -C $R/../mut checkout -q $BASE -- lib
for t in base fix mut; do (cd $R/../$t && mix deps.get >/dev/null 2>&1 && mix compile >/dev/null 2>&1); done
echo "=== autorovy testy proti lib z base"
(cd $R/../mut && mix test test/ex_doc/formatter/html_test.exs 2>&1 | grep -E '^ +[0-9]+\) |tests,|\*\* \(|^     (left|right|Assertion|Expected)' )
echo "=== jen uklid: oprava, ale vraci celou cestu"
(cd $R/../mut && git checkout -q $FIX -- lib && sed -i '/write!(config, filename, source_doc)/{n;s/filename/Path.join(config.output, filename)/}' lib/ex_doc/formatter/html.ex && git diff $FIX -- lib && mix test test/ex_doc/formatter/html_test.exs 2>&1 | grep -E '^ +[0-9]+\) |tests,')
for t in base fix; do cp $R/kontrola/probe.exs $R/../$t/; (cd $R/../$t && mix run probe.exs > $R/$t.txt 2>$R/$t.err); echo "=== PROBE $t"; cat $R/$t.txt; tail -5 $R/$t.err; done
echo "=== DIFF base/fix"; diff $R/base.txt $R/fix.txt
echo "=== mix docs: bezny projekt a umbrella"
for t in base fix; do
  W=$(mktemp -d); cd $W; mix new umb --umbrella >/dev/null; cd umb/apps; mix new my_app >/dev/null; cd my_app
  mkdir -p guides gen; printf '# Orig\n\nraw source\n' > guides/a.livemd; printf '# Orig\n\nprocessed\n' > gen/a.livemd
  export EXDOC=$(realpath $R/../$t)
  cat > mix.exs <<'M'
defmodule MyApp.MixProject do
  use Mix.Project
  def project, do: [app: :my_app, version: "0.1.0", source_url: "https://github.com/e/p", deps: [{:ex_doc, path: System.get_env("EXDOC")}],
    docs: [formatters: ["html","markdown","epub"], source_directory: "apps/my_app", extras: extras()]]
  def extras, do: if(System.get_env("NOEX"), do: [], else: [{"gen/a.livemd", source: System.get_env("SRC")}])
end
M
  for s in guides/a.livemd guides/missing.livemd guides/a.md; do
    rm -rf doc; echo "--- $t :source=$s"; SRC=$s MIX_ENV=dev mix do deps.get + docs > log 2>&1; echo "exit $?"; grep -E '\*\*' log | head -3; ls doc 2>/dev/null | grep '^a\.'; tail -1 doc/a.livemd 2>/dev/null; grep -o 'href="[^"]*" title="View Source"' doc/a.html; grep livemd doc/.build
  done
  SRC=guides/a.livemd MIX_ENV=dev mix docs >/dev/null 2>&1; NOEX=1 MIX_ENV=dev mix docs >/dev/null 2>&1; echo "--- $t po odebrani extras:"; ls doc | grep '^a\.'
  cd $R
done
exit 0
