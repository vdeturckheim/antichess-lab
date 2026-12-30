# Input is the four whitespace-separated rows output by measure.sh.
BEGIN {
    OFS="\t"
    print "run","donor","finish_s","array_s","bits_s","verified_s","finish_KiB","peak_KiB","steps","states","choices"
    split("cold warm warm cold",expected)
}
{
    if (NF!=21 || $1!=NR || $2!=expected[NR] || $6 || $10 || $14 || length($20)!=64 || $21!="-") exit 1
    if ($2 in digest && digest[$2]!=$20) exit 1
    digest[$2]=$20
    total=$3+$7+$11
    peak=$5
    if ($9>peak) peak=$9
    if ($13>peak) peak=$13
    print $1,$2,$3,$7,$11,sprintf("%.2f",total),$5,peak,$15,$17,$18
}
END { if(NR!=4) exit 1 }
