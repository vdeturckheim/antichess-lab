# First strict Black win per held-out five-piece material class.
BEGIN {FS="\t"}
$1==3 && (($2==0 && $4~/ b /) || ($2==2 && $4~/ w /)) && !seen[$3]++ {
  print ++id,$4
}
END {if (!id) exit 1}
