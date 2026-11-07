#include "ios/aikana_mozc_bridge.h"

#include <algorithm>
#include <cstring>
#include <memory>
#include <string>
#include <unordered_set>
#include <vector>

#include "ios/ios_engine.h"
#include "protocol/commands.pb.h"

namespace {

struct Handle {
  std::unique_ptr<mozc::ios::IosEngine> engine;
};

// Split the UTF-8 reading into complete characters for IosEngine::SendKey.
std::vector<std::string> SplitUtf8(const char* utf8) {
  std::vector<std::string> result;
  if (!utf8) return result;
  const std::string text(utf8);
  for (size_t i = 0; i < text.size();) {
    const unsigned char c = static_cast<unsigned char>(text[i]);
    size_t count = 0;
    if (c < 0x80) count = 1;
    else if ((c & 0xE0) == 0xC0) count = 2;
    else if ((c & 0xF0) == 0xE0) count = 3;
    else if ((c & 0xF8) == 0xF0) count = 4;
    else return {};
    if (i + count > text.size()) return {};
    result.push_back(text.substr(i, count));
    i += count;
  }
  return result;
}

}  // namespace

extern "C" void* aikana_mozc_create(const char* data_path) {
  if (!data_path || !*data_path) return nullptr;
  std::unique_ptr<Handle> handle(new Handle);
  handle->engine = std::make_unique<mozc::ios::IosEngine>(data_path);
  mozc::commands::Command command;
  if (!handle->engine->SetMobileRequest("12KEYS", &command)) return nullptr;
  command.Clear();
  if (!handle->engine->CreateSession(&command)) return nullptr;
  return handle.release();
}

extern "C" void aikana_mozc_destroy(void* raw) {
  delete static_cast<Handle*>(raw);
}

extern "C" size_t aikana_mozc_candidates(
    void* raw, const char* reading, char* output, size_t capacity) {
  if (output && capacity > 0) output[0] = '\0';
  if (!raw || !reading || !output || capacity < 2) return 0;
  const auto chars = SplitUtf8(reading);
  if (chars.empty() || chars.size() > 64) return 0;

  Handle* handle = static_cast<Handle*>(raw);
  mozc::commands::Command command;
  handle->engine->ResetContext(&command);
  for (const auto& value : chars) {
    command.Clear();
    if (!handle->engine->SendKey(value, &command)) return 0;
  }
  command.Clear();
  if (!handle->engine->SendSpecialKey(
          mozc::commands::KeyEvent::SPACE, &command)) return 0;
  const auto& converted = command.output();

  std::vector<std::string> words;
  std::unordered_set<std::string> unique;
  if (converted.has_all_candidate_words()) {
    for (const auto& candidate : converted.all_candidate_words().candidates()) {
      if (!candidate.value().empty() && unique.insert(candidate.value()).second) {
        words.push_back(candidate.value());
      }
      if (words.size() >= 100) break;
    }
  }
  if (words.empty() && converted.has_candidate_window()) {
    for (const auto& candidate : converted.candidate_window().candidate()) {
      if (!candidate.value().empty() && unique.insert(candidate.value()).second) {
        words.push_back(candidate.value());
      }
      if (words.size() >= 100) break;
    }
  }
  size_t written = 0;
  for (const auto& value : words) {
    const size_t additional = value.size() + (written > 0 ? 1 : 0);
    if (written + additional >= capacity) break;
    if (written > 0) output[written++] = '\n';
    memcpy(output + written, value.data(), value.size());
    written += value.size();
  }
  output[written] = '\0';
  return written;
}
