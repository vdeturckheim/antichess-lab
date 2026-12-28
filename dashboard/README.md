# Local antichess observatory

A read-only dashboard for the 1.c4 campaign. Node.js 24 serves the dashboard at http://127.0.0.1:48761/ and requests a summary over SSH every ten seconds while a viewer is connected. Polling idles after a minute without requests. The search continues independently of the dashboard. No external analytics, scripts or streaming providers are used.

## Setup

On each Linux worker, from the repository root, compile the sampler into the worker's focus directory. Set WORKER to the build directory name.

```bash
g++ -std=c++20 -O2 -I. dashboard/sample.cpp -o "build/$WORKER/focus/live-sample"
```

On the viewing machine, create the ignored file build/observatory.json containing four objects in worker order. Each has a host string for SSH and a worker directory name. The remote repository is expected at ~/antichess-lab. Use existing SSH keys. Keep this file private.

```json
[
  {"host":"node-a","worker":"worker_a"},
  {"host":"node-b","worker":"worker_b"},
  {"host":"node-c","worker":"worker_c"},
  {"host":"node-d","worker":"worker_d"}
]
```

Run `node dashboard/server.mjs` or use a macOS login-session job from the repository root.

```bash
launchctl submit -l local.antichess.observatory -o "$PWD/build/observatory.log" -e "$PWD/build/observatory.err" -- "$(which node)" "$PWD/dashboard/server.mjs"
open -a 'Google Chrome' http://127.0.0.1:48761/
```

Stop that job with `launchctl remove local.antichess.observatory`. The job is session-local. The page uses the campaign's December 29, 2026 deadline.

## Reading the display

* The chart sums expanded nodes in five-minute windows using logged batch start times. Samples are a minute apart and the end is delayed 15 seconds. In-flight batches can revise the tail. Only focus/lane and focus/d6-48 contribute. Missing hosts reduce totals and are flagged.
* GPU utilization, temperature and reported device power come from nvidia-smi. RAM is Linux MemTotal minus MemAvailable. CPU uses successive /proc/stat observations. Share and Queue report the last exchange and work-pool rounds.
* The board video tracks come from canvas capture in Chrome. The worker selects a high-expansion path from the tail of each estimates file and reconstructs its legal moves. Kd8 playback starts after 11...Kd8. These are sampled lines, not per-thread camera feeds or verified solutions. A clip can repeat until the next batch finishes.
* Verification counts and joined parents are current graph records that can overlap. The d6 panel reports legal replies minus unresolved replies for ten open seeds. Review changed seed verdicts with independent prefix replay. The unresolved opening label is editorial and requires a verified opening proof to change.

## Optional phone access

The server accepts an optional private build/dashboard-tailnet.json with two strings. Set `authority` to the Mac's exact MagicDNS hostname with port 8443 and `login` to your Tailscale account login. Restart the dashboard after changing this file. Keep it outside version control. With an unused HTTPS port, run `tailscale serve --bg --https=8443 http://127.0.0.1:48761`. Use the printed HTTPS link on a phone connected to the same tailnet under that login. The Mac must remain awake and connected.

The app checks the identity header supplied by Tailscale Serve. Keep the listener bound to loopback and do not forward it using an untrusted proxy. To stop remote access, run `tailscale serve --https=8443 off`.

### Direct phone access without DNS

When MagicDNS is unavailable, run `node dashboard/phone.mjs` on the Mac with the dashboard service and Tailscale running. Use `http://<Mac Tailscale IPv4>:48762/` in the phone browser. The HTTP connection travels inside Tailscale. The listener binds only the Tailscale address and checks the peer against the configured login with Tailscale whois. It rejects tagged peers. The script expects the CLI at /usr/local/bin/tailscale. Stop a session job named local.antichess.phone with `launchctl remove local.antichess.phone`.
