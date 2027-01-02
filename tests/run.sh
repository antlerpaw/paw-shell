#!/bin/sh
# Paw Shell tests - developed by Antler & Paw Labs.
# The harness is plain sh only to drive the binary; the shell
# under test is ./paw, fully original.
set -u
cd "$(dirname "$0")/.."
PAW=./paw
export PAW_HISTORY=/tmp/paw-test-history
rm -f "$PAW_HISTORY"
pass=0; fail=0
check() {
  name="$1"; expected="$2"; got="$3"
  if [ "$expected" = "$got" ]; then pass=$((pass+1)); echo "ok - $name";
  else fail=$((fail+1)); echo "FAIL - $name: expected [$expected] got [$got]"; fi
}

check "echo builtin" "hello paw" "$($PAW -c 'echo hello paw')"
check "quoting and variables" "hi puppy" "$($PAW -c 'NAME=puppy; echo "hi $NAME"')"
check "single quotes do not expand" 'hi $NAME' "$($PAW -c "NAME=puppy; echo 'hi \$NAME'")"
check "pipe" "one two" "$($PAW -c 'echo one two | cat')"
check "exit code in dollar-question" "1" "$($PAW -c 'false; echo $?')"
check "and-or" "yes" "$($PAW -c 'true && echo yes || echo no')"
check "or branch" "no" "$($PAW -c 'false && echo yes || echo no')"
check "command substitution" "woof" "$($PAW -c 'echo $(echo woof)')"
check "alias" "aliased" "$($PAW -c 'alias hi="echo aliased"; hi')"
printf 'first\nsecond\nthird\n' > "$PAW_HISTORY"
check "history lists all entries" "    1  first
    2  second
    3  third" "$($PAW -c 'history')"
check "history count keeps original numbers" "    2  second
    3  third" "$($PAW -c 'history 2')"
check "history count larger than list" "    1  first
    2  second
    3  third" "$($PAW -c 'history 99')"
check "history zero count" "" "$($PAW -c 'history 0')"
check "history rejects negative count" "2" "$($PAW -c 'history -1 2>/dev/null; echo $?')"
check "history rejects nonnumeric count" "2" "$($PAW -c 'history 2x 2>/dev/null; echo $?')"
check "history rejects overflow" "2" "$($PAW -c 'history 999999999999999999999999999999999 2>/dev/null; echo $?')"
check "history rejects extra arguments" "2" "$($PAW -c 'history 1 2 2>/dev/null; echo $?')"
rm -f "$PAW_HISTORY"
check "unalias usuwa wszystkie aliasy" "1" "$($PAW -c 'alias jeden="echo a" dwa="echo b"; unalias -a; alias jeden >/dev/null 2>&1; echo $?')"
check "unalias -a usuwa także drugi alias" "1" "$($PAW -c 'alias jeden="echo a" dwa="echo b"; unalias -a; alias dwa >/dev/null 2>&1; echo $?')"
check "unalias -a działa bez aliasów" "0" "$($PAW -c 'unalias -a; echo $?')"
check "unalias usuwa wybrane nazwy mimo błędu" "1
1" "$($PAW -c 'alias jeden="echo a"; unalias brak jeden 2>/dev/null; echo $?; alias jeden >/dev/null 2>&1; echo $?')"
check "unalias zgłasza brak aliasu po polsku" "paw: unalias: brak: nie znaleziono aliasu" "$($PAW -c 'unalias brak' 2>&1)"
check "unalias wymaga argumentu" "2" "$($PAW -c 'unalias 2>/dev/null; echo $?')"
check "unalias -a odrzuca dodatkowe nazwy bez zmian" "2
alias jeden='echo a'" "$($PAW -c 'alias jeden="echo a"; unalias -a jeden 2>/dev/null; echo $?; alias jeden')"
check "export" "exported" "$($PAW -c 'export X=exported; echo $X')"
check "export valid identifier" "value" "$($PAW -c 'export _Paw9=value; echo $_Paw9')"
check "export invalid identifier status" "2" "$($PAW -c 'export 9BAD=value >/dev/null 2>&1; echo $?')"
check "export keeps valid argument when another is invalid" "kept" "$($PAW -c 'export GOOD=kept 9BAD=value >/dev/null 2>&1; echo $GOOD')"
check "export rejects invalid name before equals" "2" "$($PAW -c 'export BAD-NAME >/dev/null 2>&1; echo $?')"
check "unset valid identifier" "" "$($PAW -c 'export PAW_REMOVE=value; unset PAW_REMOVE; echo $PAW_REMOVE')"
check "unset invalid identifier status" "2" "$($PAW -c 'unset BAD-NAME >/dev/null 2>&1; echo $?')"
check "unset continues after invalid identifier" "" "$($PAW -c 'export PAW_KEEP=value; unset BAD-NAME PAW_KEEP >/dev/null 2>&1; echo $PAW_KEEP')"
check "parser rejects invalid assignment name" "2" "$($PAW -c '9BAD=value echo should-not-run' >/dev/null 2>&1; echo $?)"
check "parser accepts underscore assignment name" "value" "$($PAW -c '_Paw9=value; echo $_Paw9')"
check "glob" "src/paw.c" "$($PAW -c 'echo src/paw.c' )"
check "glob expands" "examples/hello.pawsh" "$($PAW -c 'echo examples/*.pawsh')"
check "unquoted variable glob expands" "examples/hello.pawsh" "$($PAW -c 'X=examples/*.pawsh; echo $X')"
check "quoted variable glob stays literal" "examples/*.pawsh" "$($PAW -c 'X=examples/*.pawsh; echo "$X"')"
check "unquoted substitution glob expands" "examples/hello.pawsh" "$($PAW -c 'echo $(echo examples/*.pawsh)')"
check "script file" "hello puppy from paw shell" "$($PAW examples/hello.pawsh | head -1)"
check_script_file=$(mktemp)
printf 'echo should-not-run > %s\ntrue &&\n' "$check_script_file.out" > "$check_script_file"
check "syntax check rejects later invalid line" "2" "$($PAW --check "$check_script_file" >/dev/null 2>&1; echo $?)"
check "syntax check does not execute commands" "absent" "$(test -e "$check_script_file.out" && echo present || echo absent)"
printf 'echo safe\ntrue || echo valid\n' > "$check_script_file"
check "syntax check accepts valid script" "paw: $check_script_file: syntax ok" "$($PAW --check "$check_script_file")"
rm -f "$check_script_file" "$check_script_file.out"
check "version" "paw shell 0.1.0 - developed by Antler & Paw Labs" "$($PAW --version)"

tmp=$(mktemp -d)
$PAW -c "echo redirected > $tmp/out.txt; echo appended >> $tmp/out.txt"
check "redirect and append" "redirected
appended" "$(cat "$tmp/out.txt")"
printf 'keep\n' > "$tmp/append.txt"
$PAW -c "echo add >> $tmp/append.txt"
check "append preserves existing contents" "keep
add" "$(cat "$tmp/append.txt")"
$PAW -c "sh -c 'echo err >&2' 2>> $tmp/err-append.txt"
check "stderr append writes error output" "err" "$(cat "$tmp/err-append.txt")"
printf 'first\n' > "$tmp/err-append.txt"
$PAW -c "sh -c 'echo second >&2' 2>> $tmp/err-append.txt"
check "stderr append preserves existing contents" "first
second" "$(cat "$tmp/err-append.txt")"
bad_redirect=$($PAW -c "echo should-not-run > $tmp/missing-dir/out.txt" 2>&1; echo "|$?")
case "$bad_redirect" in *"paw: nie można otworzyć '$tmp/missing-dir/out.txt':"*"|1") check "output redirect open error is Polish and nonzero" ok ok ;; *) check "output redirect open error is Polish and nonzero" ok "$bad_redirect" ;; esac
check "failed redirect prevents command execution" "absent" "$(test -e "$tmp/should-not-run" && echo present || echo absent)"
$PAW -c "echo pipe-first | sh -c 'cat; echo pipe-err >&2' >> $tmp/pipe-append.txt 2>> $tmp/pipe-err.txt"
check "pipeline stdout append" "pipe-first" "$(cat "$tmp/pipe-append.txt")"
check "pipeline stderr append" "pipe-err" "$(cat "$tmp/pipe-err.txt")"
check "input redirect" "redirected" "$($PAW -c "cat < $tmp/out.txt" | head -1)"
check "stderr to stdout redirect" "paw: definitely-not-a-command-xyz: command not found" "$($PAW -c 'definitely-not-a-command-xyz 2>&1')"
 $PAW -c "sh -c 'echo out; echo err >&2' > $tmp/combined.txt 2>&1"
check "ordered stderr and stdout redirect" "out
err" "$(cat "$tmp/combined.txt")"
$PAW -c "echo bgjob > $tmp/bg.txt & wait"
check "background and wait" "bgjob" "$(cat "$tmp/bg.txt")"
multi_wait=$("$PAW" -c "sh -c 'sleep 0.1; echo first' > $tmp/first.txt & sh -c 'sleep 0.2; echo second' > $tmp/second.txt & wait; cat $tmp/first.txt $tmp/second.txt")
expected_multi=$(printf 'first\nsecond')
check "wait waits for every background job" "$expected_multi" "$multi_wait"
check "wait for selected job returns its status" "1" "$($PAW -c 'false & wait %1; echo $?')"
check "wait rejects malformed job id" "2" "$($PAW -c 'wait %abc >/dev/null 2>&1; echo $?')"
check "wait rejects extra job ids" "2" "$($PAW -c 'wait %1 %2 >/dev/null 2>&1; echo $?')"
check "jobs builtin runs" "0" "$($PAW -c 'jobs >/dev/null; echo $?')"
check "cd and pwd" "$tmp" "$($PAW -c "cd $tmp; pwd")"
check "unknown command code" "127" "$($PAW -c 'definitely-not-a-command-xyz 2>/dev/null; echo $?')"
check "empty command is harmless" "" "$($PAW -c '')"
check "empty input line between commands" "ok" "$(printf '\necho ok\n\n' | $PAW)"
check "unterminated quote fails cleanly" "2" "$($PAW -c 'echo "unfinished' >/dev/null 2>&1; echo $? )"
check "unterminated substitution fails cleanly" "2" "$($PAW -c 'echo $(echo unfinished' >/dev/null 2>&1; echo $? )"
check "missing redirect target fails" "2" "$($PAW -c 'echo should-not-run >' >/dev/null 2>&1; echo $? )"
check "empty pipe stage fails" "2" "$($PAW -c 'echo should-not-run |' >/dev/null 2>&1; echo $? )"
check "leading pipe fails" "2" "$($PAW -c '| echo should-not-run' >/dev/null 2>&1; echo $? )"
check "missing and command fails" "2" "$($PAW -c 'true &&' >/dev/null 2>&1; echo $? )"
check "explicit exit status" "7" "$($PAW -c 'exit 7'; echo $? )"
long_line=$(awk 'BEGIN { for (i=0;i<1048577;i++) printf "x" }')
long_status=$(printf '%s\necho recovered\n' "$long_line" | $PAW 2>/dev/null | tail -1)
check "long line is rejected and shell continues" "recovered" "$long_status"

# PawLang REPL: expressions, let, fn, multiline, errors, :help :quit
repl_out=$(printf 'let x: int = 40;\nx + 2\nfn f(n: int) -> int {\n return n * 2;\n}\nf(21)\nprint("hi " + "paw")\nif (x > 10) { print("big"); } else { print("small"); }\nlet i: int = 0;\nwhile (i < 3) { i = i + 1; }\ni\n:vars\n:help\n:quit\n' | $PAW -c 'pawlang repl')
echo "$repl_out" | grep -qx '42' && check "pawlang repl expression" ok ok || check "pawlang repl expression" ok "$repl_out"
echo "$repl_out" | grep -qx 'fn defined' && check "pawlang repl fn multiline" ok ok || check "pawlang repl fn multiline" ok "$repl_out"
echo "$repl_out" | grep -qx 'hi paw' && check "pawlang repl print string concat" ok ok || check "pawlang repl print string concat" ok "$repl_out"
echo "$repl_out" | grep -qx 'big' && check "pawlang repl if" ok ok || check "pawlang repl if" ok "$repl_out"
echo "$repl_out" | grep -qx '3' && check "pawlang repl while" ok ok || check "pawlang repl while" ok "$repl_out"
check "pawlang eval once" "42" "$($PAW -c 'pawlang eval "6 * 7"')"
err_out=$(printf 'nope + 1\n:quit\n' | $PAW -c 'pawlang repl' 2>&1)
echo "$err_out" | grep -q "pawlang error" && check "pawlang repl error reported" ok ok || check "pawlang repl error reported" ok "$err_out"
eof_out=$(printf 'let x: int = 9;\n' | $PAW -c 'pawlang repl')
check "pawlang repl EOF exits cleanly" "" "$eof_out"
check "pex i senis syntax check regression" "127" "$($PAW --check /definitely/missing/paw-script >/dev/null 2>&1; echo $?)"

check "pawnu catalog fallback" "grep" "$($PAW -c 'pawnu' | grep -o grep | head -1)"
check "help lists pawnu tools" "awk" "$($PAW -c 'help' | grep -o awk | head -1)"
check "type pawnu builtin" "pawnu is a paw shell builtin" "$($PAW -c 'type pawnu')"

check "colon builtin" "ok" "$($PAW -c ': ignored; echo ok')"
check "test string equal" "yes" "$($PAW -c 'test paw = paw && echo yes || echo no')"
check "bracket integer compare" "yes" "$($PAW -c '[ 3 -gt 2 ] && echo yes || echo no')"
check "test file and dir" "yes" "$($PAW -c 'test -f src/paw.c && test -d src && echo yes || echo no')"
check "test empty string" "yes" "$($PAW -c 'X=; test -z "$X" && echo yes || echo no')"
check "test bad operator" "2" "$($PAW -c 'test 1 -zz 2 >/dev/null 2>&1; echo $?')"
check "bracket missing close" "2" "$($PAW -c '[ 1 = 1 >/dev/null 2>&1; echo $?')"
# Wczytywanie skryptów w bieżącej sesji i w procesach potoku.
printf 'PAW_SOURCE_VALUE=gotowe\nalias powitanie="echo witaj"\ncd %s\n' "$tmp" > "$tmp/ustawienia.pawsh"
check "source zachowuje zmienne i katalog" "gotowe $tmp" "$($PAW -c "source $tmp/ustawienia.pawsh; echo \$PAW_SOURCE_VALUE \$PWD")"
check "source zachowuje alias" "witaj" "$($PAW -c "source $tmp/ustawienia.pawsh; powitanie")"
check "kropka jest aliasem source" "gotowe" "$($PAW -c ". $tmp/ustawienia.pawsh; echo \$PAW_SOURCE_VALUE")"
printf 'source %s/ustawienia.pawsh\necho zagniezdzony\n' "$tmp" > "$tmp/zewnetrzny.pawsh"
check "source zagnieżdżony" "zagniezdzony
gotowe" "$($PAW -c "source $tmp/zewnetrzny.pawsh; echo \$PAW_SOURCE_VALUE")"
printf 'echo zawartosc\nfalse\n' > "$tmp/status.pawsh"
printf 'false\n\n  # komentarz\n' > "$tmp/pusty-koniec.pawsh"
check "puste linie i komentarze nie zmieniają statusu" "1" "$($PAW -c "source $tmp/pusty-koniec.pawsh; echo \$?")"
check "source przekazuje kod ostatniego polecenia" "zawartosc
1" "$($PAW -c "source $tmp/status.pawsh; echo \$?")"
check "source obsługuje przekierowanie" "zawartosc" "$($PAW -c "source $tmp/status.pawsh > $tmp/source-out; cat $tmp/source-out")"
check "source w potoku działa w procesie potomnym" "" "$($PAW -c "source $tmp/ustawienia.pawsh | cat; echo \$PAW_SOURCE_VALUE")"
check "source bez ścieżki" "2" "$($PAW -c 'source >/dev/null 2>&1; echo $?')"
check "source odrzuca dodatkowe argumenty" "2" "$($PAW -c "source $tmp/status.pawsh dodatkowy >/dev/null 2>&1; echo \$?")"
check "source brakujący plik" "127" "$($PAW -c "source $tmp/brak >/dev/null 2>&1; echo \$?")"
check "source błąd odczytu katalogu" "1" "$($PAW -c "source $tmp >/dev/null 2>&1; echo \$?")"
printf 'source %s/petla.pawsh\n' "$tmp" > "$tmp/petla.pawsh"
check "source ogranicza rekurencję" "1" "$($PAW -c "source $tmp/petla.pawsh >/dev/null 2>&1; echo \$?")"
printf 'exit 7\necho nie\n' > "$tmp/koniec.pawsh"
check "exit we wczytanym skrypcie kończy powłokę" "7" "$($PAW -c "source $tmp/koniec.pawsh; echo nie" >/dev/null; echo $?)"
check "type rozpoznaje source" "source is a paw shell builtin" "$($PAW -c 'type source')"
# Odczyt linii, statusy i izolacja procesu potomnego.
printf '  ala\\kot  \n' > "$tmp/read.txt"
check "read zachowuje spacje i backslash" '  ala\kot  ' "$($PAW -c "read wynik < $tmp/read.txt; echo \"\$wynik\"")"
check "read domyślnie zapisuje REPLY" '  ala\kot  ' "$($PAW -c "read < $tmp/read.txt; echo \"\$REPLY\"")"
check "read zwraca zero po nowej linii" "0" "$($PAW -c "read x < $tmp/read.txt; echo \$?")"
printf 'fragment' > "$tmp/read-eof.txt"
check "read zapisuje fragment i zwraca błąd na EOF" "1 fragment" "$($PAW -c "read x < $tmp/read-eof.txt; echo \$? \$x")"
check "read czyści zmienną na pustym EOF" "1:" "$($PAW -c 'x=stare; read x < /dev/null; echo "$?:$x"')"
check "read odrzuca złą nazwę przed odczytem" "2" "$($PAW -c 'read zla-nazwa 2>/dev/null; echo $?')"
check "read odrzuca nadmiar argumentów" "2" "$($PAW -c 'read x y 2>/dev/null; echo $?')"
check "read w potoku nie zmienia zmiennej rodzica" "stare" "$($PAW -c 'x=stare; echo nowe | read x; echo $x')"
check "read rozpoznawany przez type" "read is a paw shell builtin" "$($PAW -c 'type read')"
check "read i polecenia ze wspólnego wejścia" "wczytane
kolejne" "$(printf 'read x\nwczytane\necho $x\necho kolejne\n' | $PAW)"
printf 'abc\000def\n' > "$tmp/read-nul.txt"
check "read odrzuca bajt zerowy" "1 stare" "$($PAW -c "x=stare; read x < $tmp/read-nul.txt 2>/dev/null; echo \$? \$x")"
rm -rf "$tmp"
echo "passed $pass, failed $fail"
[ "$fail" -eq 0 ]
