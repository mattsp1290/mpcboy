// Master volume robustness: a non-finite Volume must never leave the output non-finite.
#include <algorithm>
#include <cmath>
#include <limits>
#include <vector>

#include "doctest/doctest.h"
#include "MpcBoyPlugin.h"
#include "plugin_test_support.h"

using namespace mpcboy;
using namespace mpcboy_test;

namespace {
mpc::MidiEvent on(long long f, int note, int vel = 100) { return mpc::MidiEvent::noteOn(0, note, vel, static_cast<int>(f)); }
}
TEST_CASE("plugin: a NaN Volume from a damaged project never makes the output non-finite")
{
    PluginRig r;
    r.p->set(P_Volume, std::numeric_limits<float>::quiet_NaN());
    r.block(256, {on(0, 60)});
    for (int b = 0; b < 40; ++b) r.block(256);
    r.p->set(P_Volume, -6.0f);
    for (int b = 0; b < 40; ++b) r.block(256);
    bool allFinite = true;
    float peak = 0.0f;
    for (size_t i = 0; i < r.L.size(); ++i)
    {
        if (!std::isfinite(r.L[i]) || !std::isfinite(r.R[i])) allFinite = false;
        else peak = std::max(peak, std::fabs(r.L[i]));
    }
    CHECK(allFinite);
    CHECK(peak > 0.0f);   // the note is still audible at the default level
}
