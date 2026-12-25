# Compare minima with the full set on the larger file. Reflect for the other order.
FILENAME==ARGV[1] {partner=$1=="NBRQK"?$2:$1;counts[partner]+=2;next}
FILENAME==ARGV[2] {if($3=="NBRQK") base[$2]=$4;next}
FNR==1 { print "partner,unrestricted_minimum,sheltered_minimum,sheltered_five_diagrams,example_code" }
$3=="NBRQK" {
    if(!base[$2] || $4!=(counts[$2]?5:6))exit 1
    print $2 "," base[$2] "," $4 "," (counts[$2]+0) "," $1
    n++
    total+=counts[$2]
}
END{if(n!=32||total!=2500)exit 1}
