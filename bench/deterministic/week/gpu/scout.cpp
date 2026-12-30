// CUDA scouts through an existing resident worker. No direct kernel launch,
// server startup, or fallback to an unverified outcome.
#define ANTICHESS_COMBINE_LIBRARY
#include "../../combine/combine.cpp"
#include "search-key.hpp"

#include <chrono>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <numeric>
#include <thread>
#include <unordered_map>
#include <fcntl.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

namespace fs = std::filesystem;
using namespace std;
using Clock = chrono::steady_clock;
static long long elapsed(Clock::time_point t) {
    return chrono::duration_cast<chrono::microseconds>(Clock::now() - t).count();
}

static void require(bool ok, string_view reason) {
    if (!ok) throw runtime_error(string(reason));
}
static string setting(const char *name, const char *fallback) {
    const char *p = getenv(name);
    return p ? p : fallback;
}
static vector<string> split(const string& s, char sep) {
    istringstream in(s);
    vector<string> fields;
    for (string field; getline(in, field, sep);) fields.push_back(field);
    if (s.ends_with(sep)) fields.emplace_back();
    return fields;
}
static int number(const string& s) {
    size_t parsed;
    int n = stoi(s, &parsed);
    require(parsed == s.size(), "invalid integer");
    return n;
}
static int childStatus(pid_t child, const string& name) {
    require(child >= 0, "fork failed");
    int status;
    pid_t n;
    do n = waitpid(child, &status, 0); while (n < 0 && errno == EINTR);
    if (n < 0 || !WIFEXITED(status)) {
        throw runtime_error("request or verification failed: " + name);
    }
    return WEXITSTATUS(status);
}
static int request(const string& owner, const string& dir, const string& cap,
                    const string& policy) {
    auto child = fork();
    if (!child) {
        if (chdir(owner.c_str()) || unsetenv("FRONTIER_TT") ||
            setenv("PROOFS", dir.c_str(), 1) ||
            setenv("SCORES", (dir + "/scores").c_str(), 1)) _exit(126);
        execl("./request", "./request", cap.c_str(), "0", policy.c_str(), dir.c_str(), nullptr);
        _exit(127);
    }
    return childStatus(child, owner + "/request");
}
static void verify(const string& tool, const fs::path& book,
                   const fs::path& result, const fs::path& signs) {
    auto child = fork();
    if (!child) {
        int in = open(book.c_str(), O_RDONLY);
        int out = open(result.c_str(), O_CREAT | O_EXCL | O_WRONLY, 0600);
        if (in < 0 || out < 0 || dup2(in, 0) < 0 || dup2(out, 1) < 0) _exit(126);
        execl(tool.c_str(), tool.c_str(), nullptr);
        _exit(127);
    }
    require(childStatus(child, tool) == 0, "verification failed: " + tool);
    ifstream a(result), b(signs);
    string left, right;
    while (getline(a, left)) {
        require(getline(b, right) && left == right, "verifier disagreed");
    }
    require(a.eof() && !a.bad() && !getline(b, right) && b.eof() && !b.bad(),
            "incomplete verification");
    fs::remove(result);
}

// The request protocol uses an allowlist and short filenames. Synthetic
// labels avoid the 216-byte ceiling for histories with long forced lines.
static string label(size_t index) {
    string name{"x"};
    do {
        name += char('1' + index % 8);
        index /= 8;
    } while (index);
    return name;
}
struct Task {
    string key, position, parent;
    int desired = 1;
    double urgency = 1;
    int sign = 0;
    size_t group = 0;
    int rejected = 0;
};
struct Work {
    vector<size_t> members;
    size_t representative = 0;
    int clock = -1;
    int pn = 1, dn = 1, cap = 0, expanded = 0;
    int firstPn = 0, firstDn = 0, attempts = 0;
    long long total = 0;
};
struct Job {
    vector<Task> tasks;
    vector<Work> groups;
    bool emitParents = true;
    Store children;
    set<string> parents, won;
    void read() {
        const int share = number(setting("SCOUT_SHARE_BOARD", "0"));
        require(share == 0 || share == 1, "invalid board sharing flag");
        unordered_set<string> keys;
        unordered_map<string, size_t> positions;
        string row;
        while (getline(cin, row)) {
            auto cols = split(row, '\t');
            require(cols.size() >= 1 && cols.size() <= 5, "expected key [FEN [desired [urgency [parent]]]]");
            Task t;
            t.key = cols[0];
            require(keys.insert(t.key).second, "duplicate history");
            Replay replay{{}, {}};
            auto root = follow(t.key, replay);
            t.position = fen(root.board, root.clock, root.fullmove);
            if (cols.size() >= 2) require(cols[1] == t.position, "FEN disagrees with history");
            if (cols.size() >= 3) {
                t.desired = number(cols[2]);
                require(t.desired == 1 || t.desired == -1, "invalid desired sign");
            }
            if (cols.size() >= 4) {
                size_t used;
                t.urgency = stod(cols[3], &used);
                require(used == cols[3].size() && isfinite(t.urgency) && t.urgency >= 0,
                        "invalid urgency");
            }
            if (cols.size() >= 5) {
                t.parent = cols[4];
                size_t width = t.key.back() >= '1' && t.key.back() <= '8' ? 4 : 5;
                require(!t.parent.empty() && t.parent.size() + width == t.key.size() &&
                        t.key.starts_with(t.parent), "wrong immediate parent");
                parents.insert(t.parent);
            }
            auto [it, added] = positions.emplace(share ? searchKey(root.board) : t.position, groups.size());
            if (added) groups.emplace_back();
            t.group = it->second;
            auto& group = groups[t.group];
            if (root.clock > group.clock) {
                group.representative = tasks.size();
                group.clock = root.clock;
            }
            group.members.push_back(tasks.size());
            tasks.push_back(move(t));
        }
        require(cin.eof() && !cin.bad(), "input failed");
    }
};

// Exact full-prefix replay. Rejected candidates may still have valid
// underlying FEN estimates, but a rejected zero is never usable guidance.
static size_t replayProof(const Task& t, const string& json, int sign) {
    Replay r{json, {}};
    auto root = follow(t.key, r);
    try {
        int actual = r.check(root.board, root.clock) ? 1 : -1;
        require(actual == sign && r.json.empty(), "certificate score mismatch");
    } catch (const runtime_error& e) {
        string_view why = e.what();
        if (why == "repetition" || why == "draw risk" || why == "certificate too deep")
            return 0;
        throw;
    }
    return r.nodes;
}

struct Files {
    ofstream proofs, signs, rounds, trace;
    explicit Files(const fs::path& out) {
        for (auto f : {&proofs, &signs, &rounds, &trace})
            f->exceptions(ios::failbit | ios::badbit);
        proofs.open(out/"pending");
        signs.open(out/"signs.tsv");
        rounds.open(out/"rounds.tsv");
        trace.open(out/"trace.tsv");
        rounds << "round\tbudget\tpositions\thistories\texpanded\tverified\tdesired"
                  "\trejected\trequests\tservice_ms\trequest_us\twall_us\n";
    }
};
struct Stats {
    long long expanded = 0, requestUs = 0;
    double serviceMs = 0;
    int paths = 0, verified = 0, desired = 0, rejected = 0, requests = 0;
};

static void chunk(const string& owner, const fs::path& base, const string& policy,
                  Job& job, Files& logs, Stats& stats, int cap,
                  const vector<size_t>& queue, size_t start, size_t end) {
    // The socket client reports connect/send/ack failures as 3/4/5. A
    // disconnected server might have written only part of a reply. Give
    // every retry a fresh path, even when a later chunk uses the same cap.
    static const int retries = number(setting("SCOUT_RETRIES", "10"));
    require(retries >= 0 && retries <= 10, "invalid SCOUT_RETRIES");
    auto t0 = Clock::now();
    fs::path dir;
    for (int attempt = 0;; ++attempt) {
        dir = base.string()+"."+to_string(cap)+"."+to_string(start)+"."+to_string(attempt);
        require(fs::create_directory(dir), "scratch directory exists");
        ofstream tasks(dir/"tasks");
        for (size_t i = start; i < end; ++i) {
            const auto& w = job.groups.at(queue[i]);
            tasks << label(i-start) << '\t' << job.tasks[w.representative].position << '\n';
        }
        tasks.close();
        require(bool(tasks), "writing request failed");
        ++stats.requests;
        int code = request(owner, dir, to_string(cap), policy);
        if (!code) break;
        require(code >= 3 && code <= 5 && attempt < retries,
                "resident request failed (status " + to_string(code) + ")");
        int seconds = min(60, 1 << attempt);
        cerr << "resident request status " << code << ", retry " << attempt+1
             << " in " << seconds << "s\n";
        this_thread::sleep_for(chrono::seconds(seconds));
    }
    stats.requestUs += elapsed(t0);
    string row, json;
    ifstream out(dir/"out"), scores(dir/"scores");
    require(getline(out, row) && getline(out, row), "missing service response");
    const auto fields = split(row, ',');
    require(fields.size() == 10 && number(fields[0]) == cap && fields[3] == policy &&
            number(fields[9]) == int(end-start) && fields[8].size() == end-start,
            "unexpected response shape");
    stats.serviceMs += stod(fields[5]);
    long long expansions = 0;
    int reported = 0;
    for (size_t i = start; i < end; ++i) {
        auto& w = job.groups[queue[i]];
        const string id = label(i-start);
        string got, trailing;
        int sign;
        require(bool(getline(scores, row)), "missing score");
        istringstream s(row);
        require((s >> got >> w.pn >> w.dn >> w.expanded >> sign) && !(s >> trailing) &&
                got == id && w.pn >= 0 && w.dn >= 0 && w.expanded >= 0 &&
                sign >= -1 && sign <= 1 && fields[8][i-start] == "L?W"[1+sign],
                "malformed score");
        if (sign) {
            ++reported;
            ifstream proof(dir / (id + ".json"));
            require(getline(proof, json) && proof.peek() == EOF && !proof.bad(),
                    "missing or malformed certificate");
        }
        w.cap = cap;
        expansions += w.expanded;
        w.total += w.expanded;
        if (!w.attempts++) { w.firstPn = w.pn; w.firstDn = w.dn; }
        for (size_t ix : w.members) {
            Task& task = job.tasks[ix];
            ++stats.paths;
            size_t nodes = sign ? replayProof(task, json, sign) : 0;
            if (nodes) {
                ++stats.verified;
                stats.desired += sign == task.desired;
                task.sign = sign;
                if (!task.parent.empty()) {
                    if (sign < 0) job.won.insert(task.parent);
                    if (job.emitParents)
                        retain(job.children, task.key, Proof{sign == 1, nodes, json});
                }
                logs.proofs << task.key << '\t' << json << '\n';
                logs.signs << task.key << '\t' << sign << '\t' << nodes << '\n';
            } else if (sign || !w.pn || !w.dn) {
                ++stats.rejected;
                ++task.rejected;
            }
            logs.trace << task.key << '\t' << w.pn << '\t' << w.dn << '\t'
                       << w.expanded << '\t' << task.sign << '\t' << cap << '\n';
        }
    }
    stats.expanded += expansions;
    require(!getline(scores, row) && scores.eof() && !scores.bad() &&
            reported == number(fields[4]) && expansions == stoll(fields[6]),
            "service totals mismatch");
    fs::remove_all(dir);
}

static double priority(const Work& w, const Job& job) {
    if (!w.pn || !w.dn) return 0;
    const int need = min(w.pn, w.dn);
    const int other = max(w.pn, w.dn);
    double score = 0;
    for (auto i : w.members) {
        const auto& t = job.tasks[i];
        if (t.sign || t.rejected) return 0;
        const bool aligned = (t.desired > 0 ? w.pn : w.dn) == need;
        score += t.urgency * (aligned ? 1.5 : 1);
    }
    if (need > 64 || other < 2LL * need) return 0;
    return score / need;
}

// A loss for the child proves a win for its immediate parent. A win for
// every child proves a loss only if all legal moves are accounted for.
// The table here is a scheduling estimate. compose() checks exact coverage.
struct Siblings {
    long long pn = 0;
    int gaps = 0;
};
static vector<size_t> nextRound(const vector<size_t>& queue, const Job& job,
                                int limit, bool grouped) {
    unordered_map<string,Siblings> pending;
    for (const auto& t : job.tasks) {
        if (!t.parent.empty() && !t.sign) {
            auto& s = pending[t.parent];
            ++s.gaps;
            s.pn += t.rejected ? 1000000000 : job.groups[t.group].pn;
        }
    }
    vector<pair<double,size_t>> rank;
    for (size_t g : queue) {
        const auto& w = job.groups[g];
        double p = priority(w, job);
        if (p == 0) continue;
        bool active = false;
        for (size_t i : w.members) {
            const Task& t = job.tasks[i];
            if (!grouped || t.parent.empty()) { active = true; break; }
            if (job.won.contains(t.parent)) continue;
            const auto& s = pending.at(t.parent);
            if (s.gaps <= 2 || s.pn <= 64 || (w.dn < w.pn && w.dn <= limit)) {
                active = true;
                break;
            }
        }
        if (active) rank.emplace_back(-p, g);
    }
    sort(rank.begin(), rank.end());
    vector<size_t> out;
    for (auto [p,g] : rank) out.push_back(g);
    return out;
}

static void parents(const Job& job, const fs::path& out, char** argv) {
    if (job.parents.empty()) return;
    ofstream book(out/"composed"), signs(out/"parent-signs.tsv");
    size_t count = 0;
    for (const auto& parent : job.parents) {
        if (auto proof = compose(parent, job.children)) {
            book << parent << '\t' << proof->json << '\n';
            signs << parent << '\t' << (proof->win ? 1 : -1) << '\t' << proof->nodes << '\n';
            ++count;
        }
    }
    book.close();
    signs.close();
    require(book && signs, "parent output failed");
    if (count) {
        for (auto tool : {argv[2], argv[3]})
            verify(tool, out/"composed", out/"replay", out/"parent-signs.tsv");
    }
    fs::rename(out/"composed", out/"parents.tsv");
}

int main(int argc, char **argv) try {
    auto t0 = Clock::now();
    umask(0077);
    ios::sync_with_stdio(false);
    cin.tie(nullptr);
    require(argc == 5 || argc == 6, "usage: scout OWNER CHECK AUDIT NEW_DIR [64000[,256000,...]]");
    const string owner = fs::canonical(argv[1]);
    const string policy = setting("SCOUT_POLICY", "counter128");
    require(policy == "counter128" || policy == "material128" ||
            policy == "bands128" || policy == "negamax128", "bad SCOUT_POLICY");
    int emitParents = number(setting("SCOUT_PARENTS", "1"));
    require(emitParents == 0 || emitParents == 1, "invalid SCOUT_PARENTS");
    int limit = number(setting("SCOUT_DN", "32"));
    int grouped = number(setting("SCOUT_GROUP", "1"));
    require((grouped == 0 || grouped == 1) && limit >= 0, "invalid grouping option");
    int slots = number(setting("RESIDENT_SLOTS", "480000000"));
    int width = number(setting("SCOUT_WIDTH", "480"));
    require(slots > 0 && slots <= 1800000000 && width > 0 && width <= 480, "invalid arena");
    vector<int> budgets;
    for (auto& x : split(argc == 6 ? argv[5] : "64000", ',')) {
        auto n = number(x);
        require(n >= 256 && n <= slots && (budgets.empty() || n > budgets.back()),
                "expected increasing positive slot budgets");
        budgets.push_back(n);
    }
    require(!budgets.empty(), "missing budget");
    Job job;
    job.emitParents = emitParents;
    job.read();
    require(fs::create_directory(argv[4]), "output directory must be new");
    const fs::path out = fs::canonical(argv[4]);
    require(out.string().find_first_of(" \t\r\n\v\f") == string::npos &&
            out.string().size() < 2000, "unsupported socket scratch path");
    Files logs(out);
    vector<size_t> queue(job.groups.size());
    iota(queue.begin(), queue.end(), 0);
    long long verified = 0;
    for (size_t level = 0; level < budgets.size() && !queue.empty(); ++level) {
        int cap = budgets[level];
        auto start = Clock::now();
        Stats s;
        size_t batch = min(width, slots / cap);
        vector<size_t> sent;
        for (auto g : queue) {
            const auto& v = job.groups[g].members;
            if (grouped && level && all_of(v.begin(), v.end(), [&](size_t i) {
                    return job.won.contains(job.tasks[i].parent);
                })) continue;
            sent.push_back(g);
            if (sent.size() % batch == 0)
                chunk(owner, out/"request", policy, job, logs, s, cap, sent,
                      sent.size() - batch, sent.size());
        }
        if (sent.size() % batch)
            chunk(owner, out/"request", policy, job, logs, s, cap, sent,
                  sent.size() - sent.size()%batch, sent.size());
        logs.rounds << level+1 << '\t' << cap << '\t' << sent.size() << '\t' << s.paths
                    << '\t' << s.expanded << '\t' << s.verified << '\t' << s.desired
                    << '\t' << s.rejected << '\t' << s.requests << '\t' << s.serviceMs
                    << '\t' << s.requestUs << '\t' << elapsed(start) << '\n';
        verified += s.verified;
        if (level+1 == budgets.size()) break;
        queue = nextRound(sent, job, limit, grouped);
    }
    logs.proofs.close();
    logs.signs.close();
    logs.rounds.close();
    logs.trace.close();
    auto auditStart = Clock::now();
    if (verified) {
        for (auto tool : {argv[2], argv[3]})
            verify(tool, out/"pending", out/"replay", out/"signs.tsv");
    }
    if (job.emitParents) parents(job, out, argv);
    ofstream scores(out/"scores.tsv");
    for (const auto& t : job.tasks) {
        const auto& w = job.groups.at(t.group);
        scores << t.key << '\t' << (t.rejected ? 1 : w.pn) << '\t' << (t.rejected ? 1 : w.dn)
               << '\t' << w.expanded << '\t' << t.sign << '\t' << w.cap << '\t'
               << w.attempts << '\t' << w.total << '\t' << w.firstPn << '\t'
               << w.firstDn << '\t' << t.rejected << '\n';
    }
    scores.close();
    require(bool(scores), "scores write failed");
    fs::rename(out/"pending", out/"proofs.tsv");
    ofstream done(out/"COMPLETE");
    done << "histories\tpositions\tverified\tfinalize_us\twall_us\n" << job.tasks.size()
         << '\t' << job.groups.size() << '\t' << verified << '\t' << elapsed(auditStart)
         << '\t' << elapsed(t0) << '\n';
    done.close();
    require(bool(done), "completion marker failed");
    return 0;
} catch (const exception& e) {
    cerr << "scout: " << e.what() << '\n';
    return 1;
}
