!  ------------------------------ ADByby custom filter syntax summary---------------------------------
!  --------------  Rules are based on ABP rules, extended with text replacement-----------------------------
!  For ABP rules see https://adblockplus.org/en/filters , a brief summary follows
!  "!" starts a comment line, used to describe rules
!  "*" is a wildcard matching a string of any length, including zero. It cannot be mixed with regex syntax.
!  "^" is a separator: any character except letters, digits or _ - . %
!  "|" marks the very beginning or end of an address
!  "||" is a subdomain wildcard matching all subdomains of a domain.
!  "~" is the exclusion marker. Wildcards catch most ads but also some false positives, which exclusions can correct.
!  "##" is the element selector, followed by the CSS selector of the element to hide, e.g. #ad_id  .ad_class
!!  Element hiding does not yet support global or exclusion rules
!! Text replacement extension
!  Text replacement selector, followed by the text to replace. Format: $s@pattern@replacement text@
!  Supports the wildcards * and ?
!  -------------------------------------------------------------------------------------------

