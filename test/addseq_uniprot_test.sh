#!/bin/bash
# Ajout de séquences depuis UniProt : voir addseq_uniprot_test.tcl (verdict, NONTESTE si UniProt ne répond pas).
exec /home/moumou/tcl/bin/tclsh8.6 "$(dirname "$(readlink -f "$0")")/addseq_uniprot_test.tcl" "${1:-7}"
