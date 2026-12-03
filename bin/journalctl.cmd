@if (@X)==(@Y) @end /* batch part; the JScript part starts after this comment
@rem journalctl([OPTION]... [MATCH]...): N in env:ERRORLEVEL
@rem   showWindowsEventLogsLikeTheJournal(options, matches)
:journalctl
  @if NOT exist "%~f0" @if exist "%~f0.cmd" (@goto .jc.cmd)
  @if NOT exist "%~f0" @if exist "%~f0.bat" (@goto .jc.bat)
@"%SystemRoot%\System32\cscript.exe" //nologo //E:JScript "%~f0" %*
@goto :eof
  :.jc.cmd
@"%SystemRoot%\System32\cscript.exe" //nologo //E:JScript "%~f0.cmd" %*
@goto :eof
  :.jc.bat
@"%SystemRoot%\System32\cscript.exe" //nologo //E:JScript "%~f0.bat" %*
@goto :eof

@rem std.errOut(): N in env:ERRORLEVEL
@rem   returnFrozenErrorLevel()
:.std.err.out
  @set "ERRORLEVEL="&@call "%WinDir%\System32\cmd.exe" /D /K @exit /B %ERRORLEVEL%
@goto :eof
:.jc.script */

var NAME = "journalctl", VERSION = "0.1";
try { main(); } catch (e) { WScript.StdErr.WriteLine(NAME + ": " + (e.message || e.description || e)); WScript.Quit(1); }
function main() {
var sh = new ActiveXObject("WScript.Shell");
var fso = new ActiveXObject("Scripting.FileSystemObject");
var out = WScript.StdOut, err = WScript.StdErr;
var SYS = sh.ExpandEnvironmentStrings("%SystemRoot%") + "\\System32\\";
var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
var PRIOS = ["emerg", "alert", "crit", "err", "warning", "notice", "info", "debug"];
var LEVEL_PRIO = { "0": 6, "1": 2, "2": 3, "3": 4, "4": 6, "5": 7 };
var temps = [];

function quit(code) {
  for (var i = 0; i < temps.length; i++) { try { if (fso.FileExists(temps[i])) fso.DeleteFile(temps[i], true); } catch (e) {} }
  WScript.Quit(code);
}
function fail(msg) { say(msg, err); quit(1); }
function say(s, to) {
  to = to || out;
  try { to.WriteLine(s); return; } catch (e) {}
  for (var i = 0; i < s.length; i++) { try { to.Write(s.charAt(i)); } catch (e) { to.Write("?"); } }
  to.WriteLine("");
}
function pad(n, w) { var s = "" + n; while (s.length < w) s = "0" + s; return s; }
function trim(s) { return s.replace(/^\s+|\s+$/g, ""); }
function xmlEsc(s) { return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/'/g, "&apos;").replace(/"/g, "&quot;"); }
function xmlUnesc(s) {
  return s.replace(/&#x([0-9a-fA-F]+);/g, function (m, h) { return String.fromCharCode(parseInt(h, 16)); })
          .replace(/&#([0-9]+);/g, function (m, d) { return String.fromCharCode(parseInt(d, 10)); })
          .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&apos;/g, "'").replace(/&amp;/g, "&");
}
function jsonEsc(s) {
  return s.replace(/[\\"\u0000-\u001f]/g, function (c) {
    if (c == "\\") return "\\\\"; if (c == "\"") return "\\\""; if (c == "\n") return "\\n"; if (c == "\r") return "\\r"; if (c == "\t") return "\\t";
    return "\\u" + pad(c.charCodeAt(0).toString(16), 4);
  });
}
function tempFile(ext) { var p = fso.GetSpecialFolder(2).Path + "\\journalctl." + fso.GetTempName() + ext; temps.push(p); return p; }
function readAll(path, unicode) {
  if (!fso.FileExists(path) || fso.GetFile(path).Size == 0) return "";
  var f = fso.OpenTextFile(path, 1, false, unicode ? -1 : 0); var s = f.AtEndOfStream ? "" : f.ReadAll(); f.Close(); return s;
}
function run(cmd) { return sh.Run("%ComSpec% /d /c \"" + cmd + "\"", 0, true); }

function help() {
  var h = [
    NAME + " [OPTIONS...] [MATCHES...]",
    "",
    "Query the Windows event logs (System and Application) the way journalctl",
    "queries the journal.",
    "",
    "Options:",
    "  -n --lines[=INTEGER]     Number of entries to show (10 when no number)",
    "  -r --reverse             Show the newest entries first",
    "  -e --pager-end           Show the last 1000 entries",
    "  -u --unit=UNIT           Show entries of this service",
    "  -t --identifier=STRING   Show entries from this event source",
    "  -p --priority=RANGE      Show entries with this priority or a more important one",
    "  -g --grep=PATTERN        Show entries whose message matches PATTERN",
    "  -k --dmesg               Show the System log only",
    "     --system              Same as -k",
    "  -b --boot[=0]            Show entries since the last start of Windows",
    "  -S --since=DATE          Show entries not older than DATE",
    "  -U --until=DATE          Show entries not newer than DATE",
    "  -o --output=STRING       short, short-iso, short-precise, short-full, cat or json",
    "     --no-hostname         Do not show the host name",
    "     --no-pager            Accepted; there is no pager",
    "  -x -q -a -m              Accepted; no effect",
    "  -h --help                Show this help",
    "     --version             Show package version",
    "",
    "Matches: _SYSTEMD_UNIT=UNIT, SYSLOG_IDENTIFIER=SOURCE, PRIORITY=0..7.",
    "DATE: YYYY-MM-DD [HH:MM[:SS]], HH:MM[:SS], now, today, yesterday, tomorrow,",
    "-5min, +1h, \"2 days ago\". The number in brackets is the process id."
  ];
  for (var i = 0; i < h.length; i++) say(h[i]);
  quit(0);
}

// ---------- options ----------
var A = [];
for (var i = 0; i < WScript.Arguments.length; i++) A.push(WScript.Arguments(i));
var o = { n: null, r: false, units: [], ids: [], prio: null, sys: false, boot: false, since: null, until: null,
          out: "short", grep: null, nohost: false, end: false };
var LONG = { "lines": "n", "reverse": "r", "pager-end": "e", "unit": "u", "identifier": "t", "priority": "p", "grep": "g",
             "dmesg": "k", "system": "k", "boot": "b", "since": "S", "until": "U", "output": "o", "no-hostname": "H",
             "no-pager": "-", "catalog": "-", "quiet": "-", "all": "-", "merge": "-", "help": "h", "version": "V" };
var VALUE = "utpgSUo", OPTIONAL = "nb", FLAGS = "rekxqamhH-V";

function setOpt(c, v, label) {
  switch (c) {
    case "n":
      if (v == null) { o.n = 10; break; }
      if (v == "all") { o.n = null; break; }
      if (!/^\+?[0-9]+$/.test(v)) fail("Failed to parse lines '" + v + "'.");
      o.n = parseInt(v.replace("+", ""), 10); break;
    case "r": o.r = true; break;
    case "e": o.end = true; break;
    case "u": o.units.push(v); break;
    case "t": o.ids.push(v); break;
    case "p": o.prio = parsePrio(v); break;
    case "g": o.grep = v; break;
    case "k": o.sys = true; break;
    case "b": if (v != null && !/^-?0$/.test(v)) fail("Only the current boot (0) is known."); o.boot = true; break;
    case "S": o.since = parseTime(v); break;
    case "U": o.until = parseTime(v); break;
    case "o":
      if (!/^(short|short-iso|short-precise|short-full|cat|json)$/.test(v)) fail("Unknown output format '" + v + "'.");
      o.out = v; break;
    case "H": o.nohost = true; break;
    case "h": help(); break;
    case "V": say(NAME + " (banix) " + VERSION); quit(0); break;
  }
}
function badOpt(msg) { say(NAME + ": " + msg, err); quit(1); }

var matches = [];
for (var i = 0; i < A.length; i++) {
  var a = A[i];
  if (a == "--") { for (i++; i < A.length; i++) matches.push(A[i]); break; }
  if (a.substr(0, 2) == "--") {
    var eq = a.indexOf("="), name = eq < 0 ? a.substr(2) : a.substring(2, eq), val = eq < 0 ? null : a.substr(eq + 1);
    var c = LONG[name];
    if (!c) badOpt("unrecognized option '" + (eq < 0 ? a : a.substr(0, eq)) + "'");
    if (VALUE.indexOf(c) >= 0) {
      if (val == null) { if (i + 1 >= A.length) badOpt("option '--" + name + "' requires an argument"); val = A[++i]; }
    } else if (OPTIONAL.indexOf(c) >= 0) {
      if (val == null && i + 1 < A.length && /^[-+]?[0-9]+$/.test(A[i + 1]) && (c == "n" || /^-?0$/.test(A[i + 1]))) val = A[++i];
    } else if (val != null) badOpt("option '--" + name + "' doesn't allow an argument");
    setOpt(c, val);
  } else if (a.charAt(0) == "-" && a.length > 1) {
    for (var j = 1; j < a.length; j++) {
      var c = a.charAt(j);
      if (c == "-" || c == "H" || c == "V" || (VALUE + OPTIONAL + FLAGS).indexOf(c) < 0) badOpt("invalid option -- '" + c + "'");
      if (VALUE.indexOf(c) >= 0) {
        var v = a.substr(j + 1);
        if (v == "") { if (i + 1 >= A.length) badOpt("option requires an argument -- '" + c + "'"); v = A[++i]; }
        setOpt(c, v); break;
      }
      if (OPTIONAL.indexOf(c) >= 0) {
        var v = a.substr(j + 1);
        if (v == "") v = null;
        if (v == null && i + 1 < A.length && /^[-+]?[0-9]+$/.test(A[i + 1]) && (c == "n" || /^-?0$/.test(A[i + 1]))) v = A[++i];
        setOpt(c, v); break;
      }
      setOpt(c, null);
    }
  } else matches.push(a);
}
for (var i = 0; i < matches.length; i++) {
  var m = /^([A-Z_]+)=(.*)$/.exec(matches[i]);
  if (m && (m[1] == "_SYSTEMD_UNIT" || m[1] == "UNIT")) o.units.push(m[2]);
  else if (m && m[1] == "SYSLOG_IDENTIFIER") o.ids.push(m[2]);
  else if (m && m[1] == "PRIORITY" && /^[0-7]$/.test(m[2])) o.prio = [parseInt(m[2], 10), parseInt(m[2], 10)];
  else fail("Failed to add match '" + matches[i] + "': Invalid argument");
}
if (o.end && o.n == null) o.n = 1000;

function prioOf(s) {
  if (/^[0-7]$/.test(s)) return parseInt(s, 10);
  for (var i = 0; i < PRIOS.length; i++) if (PRIOS[i] == s.toLowerCase()) return i;
  fail("Unknown log level " + s);
}
function parsePrio(v) {
  var r = v.split("..");
  if (r.length == 2) return [r[0] == "" ? 0 : prioOf(r[0]), r[1] == "" ? 7 : prioOf(r[1])];
  return [0, prioOf(v)];
}

// ---------- time ----------
function parseTime(v) {
  var s = trim(v.toLowerCase()), now = new Date(), d, m;
  function day(off) { var t = new Date(now.getFullYear(), now.getMonth(), now.getDate() + off); return t; }
  if (s == "now") return now;
  if (s == "today") return day(0);
  if (s == "yesterday") return day(-1);
  if (s == "tomorrow") return day(1);
  var UNITS = { s: 1, sec: 1, secs: 1, second: 1, seconds: 1, m: 60, min: 60, mins: 60, minute: 60, minutes: 60,
                h: 3600, hr: 3600, hour: 3600, hours: 3600, d: 86400, day: 86400, days: 86400, w: 604800, week: 604800, weeks: 604800 };
  if ((m = /^([-+])\s*([0-9]+)\s*([a-z]+)$/.exec(s)) && UNITS[m[3]]) return new Date(now.getTime() + (m[1] == "-" ? -1 : 1) * parseInt(m[2], 10) * UNITS[m[3]] * 1000);
  if ((m = /^([0-9]+)\s*([a-z]+)\s+ago$/.exec(s)) && UNITS[m[2]]) return new Date(now.getTime() - parseInt(m[1], 10) * UNITS[m[2]] * 1000);
  if ((m = /^([0-9]{4})-([0-9]{2})-([0-9]{2})(?:[ t]([0-9]{1,2}):([0-9]{2})(?::([0-9]{2}))?)?$/.exec(s))) {
    d = new Date(+m[1], +m[2] - 1, +m[3], m[4] ? +m[4] : 0, m[5] ? +m[5] : 0, m[6] ? +m[6] : 0);
    if (d.getMonth() == +m[2] - 1) return d;
  }
  if ((m = /^([0-9]{1,2}):([0-9]{2})(?::([0-9]{2}))?$/.exec(s))) return new Date(now.getFullYear(), now.getMonth(), now.getDate(), +m[1], +m[2], m[3] ? +m[3] : 0);
  fail("Failed to parse timestamp: " + v);
}
function isoUtc(d) {
  return d.getUTCFullYear() + "-" + pad(d.getUTCMonth() + 1, 2) + "-" + pad(d.getUTCDate(), 2) + "T" +
         pad(d.getUTCHours(), 2) + ":" + pad(d.getUTCMinutes(), 2) + ":" + pad(d.getUTCSeconds(), 2) + "." + pad(d.getUTCMilliseconds(), 3) + "Z";
}
function parseSystemTime(t) {
  var m = /^([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2}):([0-9]{2})(?:\.([0-9]+))?/.exec(t);
  if (!m) return null;
  var frac = ((m[7] || "") + "000000").substr(0, 6);
  var ms = Date.UTC(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +m[6]) + Math.floor(parseInt(frac, 10) / 1000);
  return { date: new Date(ms), usec: pad(ms, 1).replace(/[0-9]{3}$/, "") + frac };
}
function fmtTime(t, mode) {
  var d = t.date, hms = pad(d.getHours(), 2) + ":" + pad(d.getMinutes(), 2) + ":" + pad(d.getSeconds(), 2);
  if (mode == "short-iso") {
    var off = -d.getTimezoneOffset(), sign = off < 0 ? "-" : "+"; off = Math.abs(off);
    return d.getFullYear() + "-" + pad(d.getMonth() + 1, 2) + "-" + pad(d.getDate(), 2) + "T" + hms + sign + pad(Math.floor(off / 60), 2) + ":" + pad(off % 60, 2);
  }
  if (mode == "short-full") {
    var off = -d.getTimezoneOffset(), sign = off < 0 ? "-" : "+"; off = Math.abs(off);
    var wd = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][d.getDay()];
    return wd + " " + d.getFullYear() + "-" + pad(d.getMonth() + 1, 2) + "-" + pad(d.getDate(), 2) + " " + hms + " UTC" + sign + pad(Math.floor(off / 60), 2) + ":" + pad(off % 60, 2);
  }
  var s = MONTHS[d.getMonth()] + " " + pad(d.getDate(), 2) + " " + hms;
  if (mode == "short-precise") s += "." + t.usec.substr(t.usec.length - 6);
  return s;
}

// ---------- query ----------
function serviceNames() {
  var ex = sh.Exec("\"" + SYS + "sc.exe\" query type= service state= all"), names = [], line, m;
  while (!ex.StdOut.AtEndOfStream) { line = ex.StdOut.ReadLine(); if ((m = /^SERVICE_NAME:\s*(.+?)\s*$/.exec(line))) names.push(m[1]); }
  return names;
}
function hexUtf16(s) {
  var h = "", hx = "0123456789ABCDEF";
  for (var i = 0; i < s.length; i++) { var c = s.charCodeAt(i); h += hx.charAt((c >> 4) & 15) + hx.charAt(c & 15) + hx.charAt((c >> 12) & 15) + hx.charAt((c >> 8) & 15); }
  return h;
}
function bootTime() {
  var ex = sh.Exec("\"" + SYS + "wevtutil.exe\" qe System \"/q:*[System[Provider[@Name='Microsoft-Windows-Kernel-General'] and EventID=12]]\" /c:1 /rd:true /f:xml");
  var s = ex.StdOut.ReadAll(), m = /SystemTime='([^']+)'/.exec(s);
  return m ? parseSystemTime(m[1]).date : null;
}

var common = [];
if (o.prio) {
  var lv = [];
  for (var l in LEVEL_PRIO) if (LEVEL_PRIO[l] >= o.prio[0] && LEVEL_PRIO[l] <= o.prio[1]) lv.push("Level=" + l);
  common.push(lv.length ? "(" + lv.join(" or ") + ")" : "Level=99");
}
var since = o.since;
if (o.boot) { var bt = bootTime(); if (bt && (!since || bt > since)) since = bt; }
if (since) common.push("TimeCreated[@SystemTime&gt;='" + isoUtc(since) + "']");
if (o.until) common.push("TimeCreated[@SystemTime&lt;='" + isoUtc(o.until) + "']");

function sel(path, sys, extra) {
  var c = common.slice(0);
  if (sys) c.unshift(sys);
  var x = c.length ? "*[System[" + c.join(" and ") + "]]" : "*";
  if (extra) x = c.length ? "*[System[" + c.join(" and ") + "] and " + extra + "]" : "*[" + extra + "]";
  return "<Select Path=\"" + path + "\">" + x + "</Select>";
}
var paths = o.sys ? ["System"] : ["System", "Application"], sels = [];
if (o.units.length || o.ids.length) {
  var known = o.units.length ? serviceNames() : [];
  for (var i = 0; i < o.units.length; i++) {
    var u = o.units[i].replace(/\.service$/i, ""), real = u;
    for (var k = 0; k < known.length; k++) if (known[k].toLowerCase() == u.toLowerCase()) real = known[k];
    var hx = hexUtf16(real), bins = ["EventData[Binary='" + hx + "0000']", "EventData[Data='" + xmlEsc(real) + "']"];
    for (var st = 1; st <= 7; st++) { var tail = hexUtf16("/" + st); bins.push("EventData[Binary='" + hx + tail + "0000']"); bins.push("EventData[Binary='" + hx + tail + "']"); }
    for (var p = 0; p < paths.length; p++) sels.push(sel(paths[p], "Provider[@Name='" + xmlEsc(real) + "']"));
    sels.push(sel("System", "Provider[@Name='Service Control Manager']", "(" + bins.join(" or ") + ")"));
  }
  for (var i = 0; i < o.ids.length; i++)
    for (var p = 0; p < paths.length; p++) sels.push(sel(paths[p], "Provider[@Name='" + xmlEsc(o.ids[i]) + "']"));
} else {
  for (var p = 0; p < paths.length; p++) sels.push(sel(paths[p]));
}

var grep = null;
if (o.grep != null) {
  try { grep = new RegExp(o.grep, /[A-Z]/.test(o.grep) ? "" : "i"); } catch (e) { fail("Bad pattern '" + o.grep + "'."); }
}
var newest = o.r || o.n != null, count = (o.n != null && !grep) ? o.n : null;
var qf = tempFile(".xml"), rf = tempFile(".txt"), ef = tempFile(".err");
var q = fso.CreateTextFile(qf, true, true);
q.Write("<QueryList><Query Id=\"0\">" + sels.join("") + "</Query></QueryList>");
q.Close();
if (o.n === 0) { quit(0); }
var rc = run("\"" + SYS + "wevtutil.exe\" qe \"" + qf + "\" /sq:true /f:RenderedXml /uni:true" + (newest ? " /rd:true" : "") +
             (count != null ? " /c:" + count : "") + " >\"" + rf + "\" 2>\"" + ef + "\"");
if (rc != 0) {
  var e = trim(readAll(ef, false));
  fail(NAME + ": " + (e || "wevtutil failed with exit code " + rc));
}

// ---------- events ----------
var text = readAll(rf, true), re = /<Event[ >][\s\S]*?<\/Event>/g, m, shown = [];
function field(x, r) { var k = r.exec(x); return k ? k[1] : ""; }
while ((m = re.exec(text))) {
  var x = m[0];
  var t = parseSystemTime(field(x, /<TimeCreated SystemTime='([^']*)'/));
  if (!t) continue;
  var msg = field(x, /<Message>([\s\S]*?)<\/Message>/);
  if (msg == "") {
    var dv = [], dr = /<Data(?: Name='[^']*')?>([\s\S]*?)<\/Data>/g, dm;
    while ((dm = dr.exec(x))) dv.push(dm[1]);
    msg = dv.join(" ");
  }
  var ev = {
    t: t, host: field(x, /<Computer>([^<]*)<\/Computer>/).split(".")[0], src: xmlUnesc(field(x, /<Provider Name='([^']*)'/)),
    pid: field(x, /<Execution ProcessID='([0-9]*)'/), id: field(x, /<EventID[^>]*>([0-9]*)<\/EventID>/),
    log: xmlUnesc(field(x, /<Channel>([^<]*)<\/Channel>/)), prio: LEVEL_PRIO[field(x, /<Level>([0-9]*)<\/Level>/)],
    msg: xmlUnesc(msg).replace(/\r\n?/g, "\n").replace(/\s+$/, "")
  };
  if (ev.prio == null) ev.prio = 6;
  if (grep && !grep.test(ev.msg)) continue;
  shown.push(ev);
  if (o.n != null && shown.length >= o.n) break;
}
if (o.n != null && !o.r) shown.reverse();

if (!shown.length) { say("-- No entries --"); quit(0); }
for (var i = 0; i < shown.length; i++) {
  var ev = shown[i];
  if (o.out == "json") {
    say("{\"__REALTIME_TIMESTAMP\":\"" + ev.t.usec + "\",\"_HOSTNAME\":\"" + jsonEsc(ev.host) + "\",\"SYSLOG_IDENTIFIER\":\"" + jsonEsc(ev.src) +
      "\",\"_PID\":\"" + ev.pid + "\",\"PRIORITY\":\"" + ev.prio + "\",\"MESSAGE\":\"" + jsonEsc(ev.msg) +
      "\",\"WINDOWS_EVENT_ID\":\"" + ev.id + "\",\"WINDOWS_LOG\":\"" + jsonEsc(ev.log) + "\"}");
    continue;
  }
  var lines = ev.msg.split("\n");
  if (o.out == "cat") { for (var k = 0; k < lines.length; k++) say(lines[k]); continue; }
  var pre = fmtTime(ev.t, o.out) + " " + (o.nohost ? "" : ev.host + " ") + ev.src + (ev.pid != "" ? "[" + ev.pid + "]" : "") + ": ";
  say(pre + lines[0]);
  var ind = pre.replace(/./g, " ");
  for (var k = 1; k < lines.length; k++) say(ind + lines[k]);
}
quit(0);
}
