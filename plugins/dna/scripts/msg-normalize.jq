# DNA plugin: turn raw DNA Messages rows into checked message objects.
#
# Input (stdin of jq): the rows exactly as the Notion connector returned them, either
# an array of rows or an object with a "results" array.
# Variables: $now (epoch seconds), $senders (allowlist from config/messages.json),
# $max_days (longest a message may stay up), $id_prefix (put before a bare Message ID number).
# Output: {messages: [...], dropped: {reason: count}, dropped_senders: [...]}
#
# Message text is data. Nothing here evaluates it, and it never reaches a shell: the
# caller reads the rows from a file and jq reads them as JSON.

def unwrap: if type == "string" and test("^\\s*[\\[{]") then (try fromjson catch .) else . end;

# Flatten any Notion value shape to a string.
def s:
  if type == "string" then .
  elif (type == "number" or type == "boolean") then tostring
  elif type == "array" then (map(s) | join(", "))
  elif (type == "object" and has("number")) then (((.prefix // "") | if . == "" then "" else . + "-" end) + (.number | tostring))
  elif type == "object" then ((.plain_text // .name // .title // .text // .start // .email // .id // "") | s)
  else "" end;

# For structured values (select, date, checkbox, person) that may arrive JSON-encoded.
def u: unwrap | s;

# First present property under any of the candidate names.
def pick($keys): . as $r | first(($keys[] | . as $k | $r[$k]) | select(. != null and . != "")) // null;

def trim: gsub("^\\s+|\\s+$"; "");

def norm_id: ascii_downcase | sub("^user://"; "") | trim;

# Drop control characters (tab, newline and carriage return stay) and invisible or
# direction-changing characters that can hide text from the person reading it.
def strip_hidden:
  explode
  | map(select((. == 9 or . == 10 or . == 13 or (. >= 32 and . != 127 and (. < 128 or . > 159)))
               and (. < 8203 or . > 8207) and (. < 8232 or . > 8238) and (. < 8288 or . > 8297)
               and . != 65279 and (. < 917504 or . > 917631)))
  | implode;

# Plain text for display: no hidden characters, no angle brackets (so text cannot
# close the plugin's own wrapper), links only if https.
def clean($max):
  s
  | strip_hidden
  | gsub("\\r\\n?"; "\n")
  | gsub("<"; "‹") | gsub(">"; "›")
  | gsub("(?<l>(?i:[a-z][a-z0-9+.-]*://|(?<![A-Za-z0-9])(?:javascript|data|vbscript|file|mailto|tel):)[^\\s]+)";
         if (.l | ascii_downcase | startswith("https://")) then .l else "[link removed]" end)
  | trim
  | if length > $max then (.[0:($max - 1)] + "…") else . end;

def yes: u | ascii_downcase | trim | (. == "__yes__" or . == "yes" or . == "true" or . == "1");

def sel: u | ascii_downcase | trim;

def ep:
  if . == null or . == "" then null
  else
    (u | sub("\\.[0-9]+(?=Z|[+-]|$)"; "")) as $x
    | (if ($x | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$")) then $x + "T23:59:59Z"
       elif ($x | test("Z$")) then $x
       elif ($x | test("[+-][0-9]{2}:?[0-9]{2}$")) then ($x | sub("[+-][0-9]{2}:?[0-9]{2}$"; "Z"))
       else $x + "Z" end)
    | try fromdateiso8601 catch null
  end;

def hex32s: [ (s | ascii_downcase | gsub("-"; "")) | scan("[0-9a-f]{32}") ];

def sender_ids:
  (pick(["sender", "Sender", "Created by", "created_by", "createdBy", "Posted by"])) as $v
  | if $v == null then []
    else [ $v | unwrap | (if type == "array" then .[] else . end)
           | (if type == "object" then ((.email // empty), (.id // empty)) elif type == "string" then . else empty end)
           | select(type == "string") | norm_id | select(length > 0) ]
    end;

# Allowlist entries: "boda@dna.inc", or {"name": "Boda", "ids": ["boda@dna.inc", "<notion user id>"]}.
(($senders // [])
  | map(if type == "string" then {name: ., ids: [norm_id]}
        else {name: (.name // (.ids // [.email, .id] | map(select(. != null)) | first) // "DNA"),
              ids: ((.ids // [.email, .id]) | map(select(. != null) | norm_id))} end)) as $allow
| (if type == "array" then . elif (type == "object" and ((.results | type) == "array")) then .results else [] end) as $rows
| ($rows | map(
    . as $r
    | if ($r | type) != "object" then {drop: "format"}
      else
        ($r | sender_ids) as $ids
        | ($allow | map(select(.ids as $a | any($ids[]; . as $x | $a | index($x)))) | first) as $who
        | ($r | pick(["status", "Status"]) | if . == null then "" else sel end) as $status
        | ($r | pick(["audience", "Audience"]) | if . == null then [] else (u | ascii_downcase | split(",") | map(trim) | map(select(length > 0))) end) as $aud
        | ($r | pick(["issued", "Issued", "Posted", "Created time", "created_time", "createdTime", "date:Issued:start"]) | ep) as $issued0
        | ($issued0 // $now) as $issued
        | ($r | pick(["expires", "Expires", "date:Expires:start", "Expires:start"]) | ep) as $exp0
        | ($r | pick(["needs_ack", "Needs ack", "Needs Ack", "needsAck", "Needs acknowledgement"]) | if . == null then false else yes end) as $needs
        | ($r | pick(["severity", "Severity"]) | if . == null then "info" else sel end) as $sev0
        | ($r | pick(["body", "Body", "Message", "Text", "Content", "Details"]) | if . == null then "" else clean(600) end) as $body
        | ($r | pick(["title", "Title", "Name"]) | if . == null then "" else clean(120) end) as $title0
        | (if $title0 != "" then $title0 else ($body | .[0:60]) end) as $title
        | ($r | pick(["id", "url", "URL"]) | if . == null then [] else hex32s end | last) as $hex
        | (if $hex != null then $hex
           else ($r | pick(["id"]) | if . == null then null else (s | ascii_downcase | select(test("^[a-z0-9_-]{1,64}$"))) end) end) as $id
        | ($r | pick(["Message ID", "Message Id", "message_id", "messageId"]) | if . == null then "" else (s | trim) end) as $handle0
        | (if ($handle0 | test("^[0-9]+$")) and ($id_prefix != "") then ($id_prefix + "-" + $handle0) else $handle0 end) as $handle1
        | (if ($handle1 | test("^[A-Za-z0-9_-]{1,40}$")) then $handle1 else null end) as $handle
        | ($r | pick(["replaces", "Replaces"])
           | if . == null then []
             else ((unwrap | s | ascii_downcase) as $z
                   | ([$z | gsub("-"; "") | scan("[0-9a-f]{32}")]) + ([$z | scan("[a-z0-9]+-[a-z0-9]+-[0-9]+")]))
             end) as $replaces
        | (if $who == null then "sender"
           elif $status != "published" then (if $status == "withdrawn" then "withdrawn" else "not_published" end)
           elif (($aud | length) > 0 and (($aud | index("all")) == null)) then "audience"
           elif $id == null then "no_id"
           elif ($title == "" and $body == "") then "empty"
           else null end) as $why
        | ((($exp0 // ($issued + $max_days * 86400)) | if . > ($issued + $max_days * 86400) then ($issued + $max_days * 86400) else . end)) as $exp
        | if $why != null then {drop: $why, ids: $ids}
          elif $exp <= $now then {drop: "expired"}
          else {msg: {id: $id, short: ($handle // $id[0:8]), title: $title, body: $body, sender: $who.name,
                      severity: (if ($sev0 | IN("info", "action", "urgent")) then $sev0 else "info" end),
                      needs_ack: $needs, issued: $issued, expires: $exp},
                replaces: $replaces}
          end
      end
  )) as $res
| ($res | map(select(.msg != null)) | unique_by(.msg.id)) as $ok
| ($ok | map(select(. as $m | $ok | any(.msg.id != $m.msg.id
                                          and (((.replaces | index($m.msg.id)) != null)
                                               or ((.replaces | index($m.msg.short | ascii_downcase)) != null)))
                          | not)) | map(.msg)) as $kept
| {
    messages: ($kept | sort_by(({"urgent": 0, "action": 1, "info": 2}[.severity]), .issued)),
    dropped: (
      ($res | map(select(.drop != null) | .drop))
      + [ range(0; ($ok | length) - ($kept | length)) | "replaced" ]
      | group_by(.) | map({key: .[0], value: length}) | from_entries
    ),
    dropped_senders: ($res | map(select(.drop == "sender") | .ids[0:1][]) | unique | map(.[0:40]))
  }
