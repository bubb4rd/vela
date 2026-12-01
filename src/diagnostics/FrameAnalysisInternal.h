// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "MiniJson.h"
#include <cmath>
#include <cstdint>
#include <filesystem>
#include <string>
#include <vector>

namespace veyra::diagnostics::analysis::detail {

// Where a hitch spent its extra time (see FrameAnalysis.cpp, attribute()).
enum Cause : int16_t { CauseNone = -1, CauseInput, CauseEngine, CauseGpu, CausePresent, CausePacing, CauseDiscard, CauseReset, CauseUnknown, CauseCount };
inline const char* causeId(int cause) {
    static const char* ids[] = {"input", "engine", "gpu", "present", "pacing", "discard", "reset", "unknown"};
    return cause >= 0 && cause < CauseCount ? ids[cause] : "";
}
inline const char* causeZh(int cause) {
    static const char* names[] = {"Input gap (capture or decoding didn't deliver a new picture in time)", "Engine queue (CPU-side processing late)", "GPU processing ran late", "Present call blocked (driver, system or overlay)",
                                  "Pacing wait", "Generated frames skipped or discarded (frame generation fell behind)", "Rebuild (settings change, switch or jump)", "Not attributed"};
    return cause >= 0 && cause < CauseCount ? names[cause] : "";
}

struct FrameRow {
    double t = 0, dt = 0;            // ms from the recording start; interval to the previous present
    double target = 0;               // expected interval of the frame's settings revision
    uint8_t kind = 0;                // 0 unknown, 1 real, 2 generated
    uint64_t session = 0, revision = 0, source = 0;
    uint32_t subframe = 0;
    double callMs = -1, waitInMs = -1, gpuMs = -1, pacingMs = -1, lateMs = NAN, latencyMs = -1;
    bool hitch = false, steady = true;
    int16_t cause = CauseNone;
    std::string stage;               // GPU or CPU stage named by the attribution
    int event = -1;                  // index into report.events
};

struct Analysis {
    json::Value report;
    std::vector<FrameRow> frames;
};

std::string readText(const std::filesystem::path& path);
bool writeText(const std::filesystem::path& path, const std::string& text);
void writeFramesCsv(const Analysis& analysis, const std::filesystem::path& path);
void writeSummary(const Analysis& analysis, const std::filesystem::path& path);
void writeHtml(const Analysis& analysis, const std::filesystem::path& path);
void writeCompare(const json::Value& comparison, const std::filesystem::path& outDir);

}
