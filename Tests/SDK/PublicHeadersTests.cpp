// v0.0.21 (M134): the public header boundary (Tests/SDK/PublicHeaders.cmake).
// The check is that this executable built: every public header of the
// engine and the framework compiled alone, in a translation unit of its
// own, and the configure step found none including a private header.
#include <doctest/doctest.h>

TEST_CASE("every public header compiles on its own")
{
    MESSAGE("public headers compiled alone: " << ATOM_PUBLIC_HEADER_COUNT);
    CHECK(ATOM_PUBLIC_HEADER_COUNT >= 80);
}
