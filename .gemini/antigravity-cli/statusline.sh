#!/usr/bin/env bash
# Antigravity CLI statusline: Gemini 4 Hydrogen • High • CTX 84k(14%) • 99%(-1) 4h59m • 94%(+4) 6d11h
# Model, effort, last prompt tokens (context used %),
# and quota windows shown as
# "remaining(surplus vs even-burn pace) time-to-reset".
# One jq process per redraw; missing or wrongly typed fields are skipped.

exec jq -r --arg nc "${NO_COLOR:-}" '
  def esc($c): if $nc == "" then "\u001b[\($c)m" else "" end;
  def cap: (.[0:1] | ascii_upcase) + (.[1:] | ascii_downcase);
  def fmt_effort: if ascii_downcase == "xhigh" then "XHigh" else cap end;
  def dur: (. / 86400 | floor) as $d | (. % 86400 / 3600 | floor) as $h | (. % 3600 / 60 | floor) as $m
    | if $d > 0 then "\($d)d\($h)h" elif $h > 0 then "\($h)h\($m)m" else "\($m)m" end;

  # Strip trailing "(Low|Medium|High|XHigh|Max)" from display_name/id so effort
  # is shown once in its own segment, matching "Model • Effort".
  def model_parts:
    ((.model?.display_name? // .model?.id? | strings | select(length > 0)) // null) as $raw
    | if $raw == null then { name: null, effort: null }
      else
        (try ($raw | capture("^(?<name>.+?)\\s*\\((?<eff>low|medium|high|xhigh|max)\\)$"; "i")) catch null) as $m
        | {
            name: (if $m then $m.name else $raw end),
            effort: ((.model?.effort? | strings | select(length > 0)) // $m.eff? // null)
          }
      end;

  # Context: prompt tokens of the last request (uncached input + cache writes +
  # cache reads), and used_percentage across the active context window.
  def ctx:
    (.current_usage? | objects
      | [.input_tokens, .cache_creation_input_tokens, .cache_read_input_tokens]
      | map(numbers) | add // 0 | select(. > 0)) as $t
    | (.used_percentage? | numbers) as $p
    | "CTX \($t / 1000 | round)k(\($p | round)%)";

  # remaining% is what is left of the quota. $left * 100 / $len is the share
  # of the window still on the clock: what you would have left burning evenly.
  # Surplus is the difference; positive means ahead of budget. $left is clamped
  # to [0, $len] so a stale reset cannot push the pace outside 0-100.
  # Only the surplus is coloured, so the plain numbers are read first.
  def quota_len($k; $left):
    ($k | ascii_downcase) as $lk
    | if ($lk | test("5h|five[-_]?hour|session")) then 18000
      elif ($lk | test("weekly|7d|seven[-_]?day")) then 604800
      elif ($lk | test("daily|24h|1d")) then 86400
      elif $left <= 18000 then 18000
      elif $left <= 86400 then 86400
      else 604800
      end;

  def quota_items:
    (.quota? | objects | to_entries
      | map(
          select((.value | type == "object") and (.value.disabled? != true))
          | (.value.remaining_fraction? | numbers) as $rf
          | (if (.value.reset_in_seconds? | numbers) != null then .value.reset_in_seconds
             elif (.value.reset_time? | strings) != null then (try ((.value.reset_time | fromdateiso8601) - now) catch empty)
             else empty end) as $raw_left
          | quota_len(.key; $raw_left) as $len
          | { key: .key, len: $len, rf: $rf, raw_left: $raw_left }
        )
      | sort_by(.len, .key)
      | map(
          .len as $len
          | ([0, ([.raw_left, $len] | min)] | max | floor) as $left
          | (.rf * 100 | round) as $rem
          | ($rem - ($left * 100 / $len | round)) as $s
          | (if $s > 5 then "2;32" elif $s >= -5 then "2;33" else "2;31" end) as $c
          | "\($rem)%" + esc($c) + "(" + (if $s >= 0 then "+" else "" end) + "\($s))" + esc("0") + " " + ($left | dur)
        )
    );

  (try model_parts catch { name: null, effort: null }) as $mp
  | [
      ($mp.name | strings | select(length > 0)),
      ($mp.effort | strings | select(length > 0) | fmt_effort),
      (.context_window? | objects | ctx)
    ] + quota_items
  | join(" " + esc("1") + "•" + esc("0") + " ")
'