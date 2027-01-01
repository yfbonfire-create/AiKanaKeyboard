#include "ios/aikana_mozc_bridge.h"
#include <algorithm>
#include <cstdint>
#include <cstring>
#include <memory>
#include <string>
#include <unordered_set>
#include <utility>
#include <vector>
#include "base/system_util.h"
#include "data_manager/data_manager.h"
#include "engine/engine.h"
#include "protocol/commands.pb.h"
#include "protocol/config.pb.h"
#include "session/session_handler.h"

namespace {
thread_local std::string last_error;
constexpr size_t kMaxCandidates = 240;
struct Handle {
  std::unique_ptr<mozc::SessionHandler> session;
  uint64_t id = 0;
  ~Handle() {
    if (session && id) {
      mozc::commands::Command command;
      command.mutable_input()->set_type(mozc::commands::Input::DELETE_SESSION);
      command.mutable_input()->set_id(id);
      session->EvalCommand(&command);
    }
  }
};

bool Evaluate(Handle* h, mozc::commands::Command* command) {
  if (h->id) command->mutable_input()->set_id(h->id);
  if (h->session->EvalCommand(command)) return true;
  last_error = "Mozc rejected a session command";
  return false;
}

void Append(const std::string& value, std::vector<std::string>* values,
            std::unordered_set<std::string>* seen) {
  if (values->size() >= kMaxCandidates || value.empty() ||
      value.find_first_of("\r\n") != std::string::npos) return;
  if (seen->insert(value).second) values->push_back(value);
}

// Conversion windows describe the focused segment, not necessarily the whole
// reading. Preserve BOTH surrounding segments when exporting alternatives.
void Collect(const mozc::commands::Output& output, bool conversion,
             std::vector<std::string>* values,
             std::unordered_set<std::string>* seen) {
  std::string prefix, suffix, full;
  bool found_focus = false;
  const auto& preedit = output.preedit();
  for (const auto& segment : preedit.segment()) {
    full += segment.value();
    if (segment.annotation() == mozc::commands::Preedit::Segment::HIGHLIGHT) {
      found_focus = true;
    } else if (found_focus) {
      suffix += segment.value();
    } else {
      prefix += segment.value();
    }
  }
  if (conversion) Append(full, values, seen);
  if (!conversion || preedit.segment_size() <= 1) {
    prefix.clear();
    suffix.clear();
  } else if (!found_focus) {
    return;
  }
  if (output.has_all_candidate_words() &&
      output.all_candidate_words().candidates_size() > 0) {
    for (const auto& candidate : output.all_candidate_words().candidates()) {
      if (candidate.has_id()) Append(prefix + candidate.value() + suffix, values, seen);
    }
    // Do not export CandidateWindow navigation/character-type menu labels.
    return;
  }
  if (output.has_candidate_window()) {
    for (const auto& candidate : output.candidate_window().candidate()) {
      if (candidate.has_id()) Append(prefix + candidate.value() + suffix, values, seen);
    }
  }
}

void CollectPrediction(const mozc::commands::Output& output,
                       const std::string& reading,
                       std::vector<std::string>* predictions,
                       std::unordered_set<std::string>* prediction_seen,
                       std::vector<std::string>* completions,
                       std::unordered_set<std::string>* completion_seen) {
  if (!output.has_all_candidate_words()) {
    Collect(output, false, predictions, prediction_seen);
    return;
  }
  for (const auto& candidate : output.all_candidate_words().candidates()) {
    if (!candidate.has_id()) continue;
    const auto& key = candidate.key();
    // Partial-submission candidates cannot replace the entire marked reading.
    if (!key.empty() && key.size() < reading.size()) continue;
    Append(candidate.value(), predictions, prediction_seen);
    if (key.size() > reading.size() && key.compare(0, reading.size(), reading) == 0) {
      Append(candidate.value(), completions, completion_seen);
    }
  }
}

bool SetReading(Handle* h, const char* reading, mozc::commands::Command* command) {
  command->Clear();
  auto* input = command->mutable_input();
  input->set_type(mozc::commands::Input::SEND_COMMAND);
  input->mutable_command()->set_type(mozc::commands::SessionCommand::RESET_CONTEXT);
  if (!Evaluate(h, command)) return false;
  command->Clear();
  input = command->mutable_input();
  // UPDATE_COMPOSITION is the handwriting path. Standard key_string input,
  // used by upstream TipQueryProvider, allows ordinary prefix completion.
  // The UI already supplies kana; do not feed twelve-key toggle keycodes.
  input->set_type(mozc::commands::Input::SEND_KEY);
  input->set_request_suggestion(true);
  auto* key = input->mutable_key();
  key->set_key_string(reading);
  key->set_activated(true);
  key->set_mode(mozc::commands::HIRAGANA);
  return Evaluate(h, command);
}

bool SendSpecial(Handle* h, mozc::commands::KeyEvent::SpecialKey key,
                 mozc::commands::Command* command) {
  command->Clear();
  command->mutable_input()->set_type(mozc::commands::Input::SEND_KEY);
  command->mutable_input()->mutable_key()->set_special_key(key);
  return Evaluate(h, command);
}
}  // namespace

extern "C" const char* aikana_mozc_last_error(void) {
  return last_error.c_str();
}

extern "C" void* aikana_mozc_create(const char* data_path,
                                    const char* profile_path) {
  last_error.clear();
  if (!data_path || !*data_path || !profile_path || !*profile_path) {
    last_error = "Dictionary or writable profile path is missing";
    return nullptr;
  }
  mozc::SystemUtil::SetUserProfileDirectory(profile_path);
  auto data = mozc::DataManager::CreateFromFile(data_path);
  if (!data.ok()) { last_error = data.status().ToString(); return nullptr; }
  auto engine = mozc::Engine::CreateEngine(*std::move(data));
  if (!engine.ok()) { last_error = engine.status().ToString(); return nullptr; }
  auto h = std::make_unique<Handle>();
  h->session = std::make_unique<mozc::SessionHandler>(*std::move(engine));
  mozc::commands::Command command;
  auto* input = command.mutable_input();
  input->set_type(mozc::commands::Input::SET_CONFIG);
  auto* config = input->mutable_config();
  config->set_session_keymap(mozc::config::Config::MOBILE);
  config->set_use_kana_modifier_insensitive_conversion(true);
  config->set_space_character_form(mozc::config::Config::FUNDAMENTAL_HALF_WIDTH);
  config->set_suggestions_size(9);
  config->set_use_realtime_conversion(true);
  if (!Evaluate(h.get(), &command)) return nullptr;
  command.Clear();
  input = command.mutable_input();
  input->set_type(mozc::commands::Input::SET_REQUEST);
  auto* request = input->mutable_request();
  request->set_mixed_conversion(true);
  request->set_zero_query_suggestion(false);
  request->set_auto_partial_suggestion(false);
  request->set_kana_modifier_insensitive_conversion(true);
  request->set_special_romanji_table(mozc::commands::Request::FLICK_TO_HIRAGANA_INTUITIVE);
  if (!Evaluate(h.get(), &command)) return nullptr;
  command.Clear();
  command.mutable_input()->set_type(mozc::commands::Input::CREATE_SESSION);
  if (!Evaluate(h.get(), &command) || !command.output().id()) return nullptr;
  h->id = command.output().id();
  return h.release();
}

extern "C" void aikana_mozc_destroy(void* handle) {
  delete static_cast<Handle*>(handle);
}

extern "C" size_t aikana_mozc_candidates(void* raw, const char* reading,
                                         char* output, size_t capacity) {
  if (output && capacity) output[0] = '\0';
  last_error.clear();
  if (!raw || !reading || !output || capacity < 2) return 0;
  const size_t length = std::strlen(reading);
  if (!length || length > 2048) return 0;
  auto* h = static_cast<Handle*>(raw);
  mozc::commands::Command command;
  if (!SetReading(h, reading, &command)) return 0;
  const mozc::commands::Output suggestion = command.output();

  // Mobile TAB is PredictAndConvert. Explicitly request the full prediction
  // operation instead of relying only on the small passive suggestion list.
  if (!SendSpecial(h, mozc::commands::KeyEvent::TAB, &command)) return 0;
  const mozc::commands::Output prediction = command.output();
  // Start again for exact conversion; SPACE after prediction would cycle it.
  if (!SetReading(h, reading, &command) ||
      !SendSpecial(h, mozc::commands::KeyEvent::SPACE, &command)) return 0;
  const mozc::commands::Output conversion = command.output();

  std::vector<std::string> exact, predicted, completions;
  std::unordered_set<std::string> exact_seen, predicted_seen, completion_seen;
  Collect(conversion, true, &exact, &exact_seen);
  CollectPrediction(prediction, reading, &predicted, &predicted_seen,
                    &completions, &completion_seen);
  CollectPrediction(suggestion, reading, &predicted, &predicted_seen,
                    &completions, &completion_seen);
  std::vector<std::string> values;
  std::unordered_set<std::string> seen;
  // Confirm still defaults to the best exact conversion. Continuations remain
  // easy to tap near the front, rather than being starved by hundreds of homonyms.
  // Exact alternatives come first. Prefixes must not displace common homonyms.
  for (size_t i = 0; i < std::min<size_t>(8, exact.size()); ++i)
    Append(exact[i], &values, &seen);
  for (size_t i = 0; i < std::min<size_t>(8, completions.size()); ++i)
    Append(completions[i], &values, &seen);
  for (size_t i = 0; i < std::min<size_t>(6, predicted.size()); ++i)
    Append(predicted[i], &values, &seen);
  for (size_t i = 0; i < std::max(exact.size(), predicted.size()); ++i) {
    if (i < exact.size()) Append(exact[i], &values, &seen);
    if (i < predicted.size()) Append(predicted[i], &values, &seen);
  }
  size_t written = 0;
  for (const auto& value : values) {
    const size_t needed = value.size() + (written ? 1 : 0);
    if (written + needed >= capacity) break;
    if (written) output[written++] = '\n';
    std::memcpy(output + written, value.data(), value.size());
    written += value.size();
  }
  output[written] = '\0';
  return written;
}

