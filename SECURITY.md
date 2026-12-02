# Security policy

## Supported versions

Security fixes go into the latest release.

## Report a vulnerability

Do not open a public issue. Report it privately through
[GitHub's private vulnerability reporting](https://github.com/apiservicesac/ublguard/security/advisories/new)
or by email to soporte@apiservicesac.com or josuesp1620@gmail.com.

Please include what is affected, how to reproduce it and the ublguard version (`ublguard --version`).
You will get an answer within a week; once a fix is released, the report is credited unless you
prefer not.

ublguard reads untrusted XML. A document that makes it crash, hang or read files outside the rule
pack is a security problem; a document it judges differently from SUNAT is a bug, reported as an
ordinary issue.
