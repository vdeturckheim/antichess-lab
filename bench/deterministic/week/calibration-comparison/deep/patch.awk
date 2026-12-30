# Observe the existing selector at deeper slots, without modifying search.
{print}
/^        if\(!out.flush/ {
    found++
    print "        std::cerr<<k<<' '<<cap<<' '<<profile<<' '<<side;"
    print "        for(unsigned j=0; j<10 && i; ++j) {"
    print "            const auto &v=s.tree[i];"
    print "            std::cerr<<' '<<uci(v.get())<<'/'<<v.pn<<'/'<<v.dn<<'/'<<v.pending;"
    print "            if (v.solved())break;"
    print "            i=fr.select(v);"
    print "        }"
    print "        std::cerr<<'\\n';"
}
END{if(found!=1)exit 1}
