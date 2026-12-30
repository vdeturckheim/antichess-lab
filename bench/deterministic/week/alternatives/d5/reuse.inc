    // Reuse incomplete work immediately after an irreversible move.
    // No ancestor can recur because a lost piece or pawn step cannot be undone.
    const bool reset = share && cutoff && depth &&
        (path[depth-1]->pieces[Pawn]!=b.pieces[Pawn] ||
         __builtin_popcountll(path[depth-1]->side[0]|path[depth-1]->side[1])
            != __builtin_popcountll(b.side[0]|b.side[1]));
    // Bound repeated visits independently of the allocation limit.
    if(++entries>100ull*cap){ stopped=true; return; }
    U peer=0;
    if(n.pending==ref) peer=n.first;
    else if(reset && !n.first && !n.pending && entry.id && entry.id!=id && entry.generation>=2 &&
            !tree[entry.id].excluded() && !std::memcmp(&entry.board,&b,sizeof b)) {
      if(entry.generation==3)peer=entry.id;
      else if(used<cap){
        // Store one independent owner. Pointing at the original incoming
        // slot would change the old parent's numbers behind its back.
        auto &old=tree[entry.id];
        peer=++used;
        tree[peer]=old;
        tree[peer].next=~0u; // Owner has no siblings.
        old.pending=ref;
        old.first=peer;
        entry.id=peer;
        entry.generation=3;
      }
    }
    if(peer) {
      // The incoming edge caches its last answer. Its local parent always
      // sees the same value until that edge is explicitly visited again.
      Slot &other=tree[peer];
      if(!other.solved())visit(peer,b,phi,delta,depth);
      ++reused;
      n.pn=other.pn; n.dn=other.dn;
      if(other.solved()){
        n.first=other.first; n.pending=other.pending;
        if(other.excluded())n.move|=0x8000;
      }else{
        n.first=peer; n.pending=ref;
      }
      return;
    }
