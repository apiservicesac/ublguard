# Changes made by ublguard

This is sxd-xpath 0.4.2 (MIT or Apache-2.0, see the license files), whose last release was in 2018.
ublguard keeps it here with these fixes to follow XPath 1.0 section 3.4:

- `!=` is true when some pair of values differs, not the negation of `=`; with an empty node-set it is false.
- `<`, `<=`, `>` and `>=` compare every node of a node-set, not only the first one.
