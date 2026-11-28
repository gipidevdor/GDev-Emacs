# Moduli Perl usati da GDev-Emacs, installati nel perl attivo
# (perlbrew, plenv o di sistema) con: cpanm --installdeps --notest .

requires 'Perl::LanguageServer', '== 2.6.2'; # server di linguaggio e adattatore di debug
requires 'Perl::Tidy', '== 20260826';         # formattatore
requires 'Perl::Critic', '== 1.156';          # controllo dello stile (linter)
requires 'Devel::NYTProf', '== 6.16';         # profilatore (profiler)
requires 'Devel::Cover', '== 1.52';           # copertura dei test (coverage)

recommends 'Reply';                 # un REPL più comodo di perl -de0
