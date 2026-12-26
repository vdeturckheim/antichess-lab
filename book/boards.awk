# Convert the placement field of each FEN into a labelled SVG board.
{
  out="figures/"$1".svg"
  print "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"880\" height=\"880\"><rect width=\"880\" height=\"880\" fill=\"#fffdf5\"/>" >out
  print "<g text-anchor=\"middle\" font-family=\"DejaVu Sans\" font-size=\"26\" fill=\"#102c3b\">" >out
  split($2,rows,"/")
  for(i=0;i<8;i++){
    f=substr("abcdefgh",i+1,1)
    printf "<text x=\"%d\" y=\"871\">%s</text><text x=\"19\" y=\"%d\">%d</text>\n",90+100*i,f,99+100*i,8-i >out
    a=rows[i+1];j=0
    for(k=1;k<=length(a);k++){
      c=substr(a,k,1); n=(c~/[1-8]/?c+0:1)
      for(q=0;q<n;q++){
        bg=((i+j)%2?"#77a89c":"#e2ede5")
        square=substr("abcdefgh",j+1,1) (8-i)
        for(h=3;h<=NF;h++)if($h==square)bg="#ffca78"
        printf "<rect x=\"%d\" y=\"%d\" width=\"100\" height=\"100\" fill=\"%s\"/>\n",40+100*j,40+100*i,bg >out
        if(c!~/[1-8]/){
          p=index("kqrbnp",tolower(c))-1
          if(p<0)exit 1
          printf "<text x=\"%d\" y=\"%d\" font-size=\"95\" fill=\"%s\" stroke=\"#102c3b\" stroke-width=\"1.5\">&#%d;</text>\n",90+100*j,123+100*i,(c==toupper(c)?"#fffdf5":"#102c3b"),9818+p >out
          if(c==toupper(c))printf "<text x=\"%d\" y=\"%d\" font-size=\"95\">&#%d;</text>\n",90+100*j,123+100*i,9812+p >out
        }
        j++
      }
    }
    if(j!=8)exit 1
  }
  print "</g></svg>" >out;close(out)
}
