# Extract the eleven teaching scores from the November Lichess variant PGN.
/^\[Site / {
  sub(/^.*\//,"")
  id=substr($0,1,8)
}
/^1\. / && id ~ /^(0WP5L7CK|yqEveySb|9q0Y0wY3|7fEbMXLW|4WwGJMUo|udpknRWV|z7NRRCjV|lY9L36vI|C3a6Awp0|GDWs3IKO|wuWX5UQW)$/ {
  gsub(/\{[^}]*\}/,"")
  gsub(/[0-9]+\.+ /,"")
  gsub(/ +/," ")
  sub(/ +$/,"")
  print id,$0
}
