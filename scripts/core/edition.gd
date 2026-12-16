class_name Edition
## Which version of the game this build is.
##
## The source code always says the demo. The GitHub build flips FULL to true
## (see .github/workflows/build.yml) to make the full game, which goes into a
## private draft release that only the repo owner can see. The demo goes on
## the public releases page as before.
const FULL := false
