#!/bin/bash
#
# Comparison 10.3 < 9 yields a syntax error
#
# noFloatOpsiInBash.sh: Zeile 8: 10.3 < 9: 
# Syntaxfehler: Ungültiger arithmetischer Operator.
# (fehlerverursachendes Zeichen ist ".3 < 9")
#

if [[ ($(("10.3 < 9")) -eq 1) ]]
then
  echo "Bla"
else
  echo "Didl"
fi

