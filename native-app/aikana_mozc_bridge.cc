#include "ios/aikana_mozc_bridge.h"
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
constexpr size_t kMaxCandidates = 160;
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
// reading. Keep the other segments on BOTH sides when exporting alternatives.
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
    // Do not replace a full sentence with an unidentified segment.
    return;
  }
  if (output.has_all_candidate_words() &&
      output.all_candidate_words().candidates_size() > 0) {
    for (const auto& candidate : output.all_candidate_words().candidates()) {
      if (candidate.has_id()) Append(prefix + candidate.value() + suffix, values, seen);
    }
    // CandidateWindow also contains navigation/menu items (e.g. additional
    // character types). Do not mix its labels into the actual candidate list.
    return;
  }
  if (output.has_candidate_window()) {
    for (const auto& candidate : output.candidate_window().candidate()) {
      if (candidate.has_id()) Append(prefix + candidate.value() + suffix, values, seen);
    }
  }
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
  if (!data.ok()) {
    last_error = data.status().ToString();
    return nullptr;
  }
  auto engine = mozc::Engine::CreateEngine(*std::move(data));
  if (!engine.ok()) {
    last_error = engine.status().ToString();
    return nullptr;
  }
  auto h = std::make_unique<Handle>();
  h->session = std::make_unique<mozc::SessionHandler>(*std::move(engine));
  mozc::commands::Command command;
  auto* input = command.mutable_input();
  input->set_type(mozc::commands::Input::SET_CONFIG);
  auto* config = input->mutable_config();
  config->set_session_keymap(mozc::config::Config::MOBILE);
  config->set_use_kana_modifier_insensitive_conversion(true);
  config->set_space_character_form(mozc::config::Config::FUNDAMENTAL_HALF_WIDTH);
  if (!Evaluate(h.get(), &command)) return nullptr;
  command.Clear();
  input = command.mutable_input();
  input->set_type(mozc::commands::Input::SET_REQUEST);
  auto* request = input->mutable_request();
  request->set_mixed_conversion(true);
  request->set_zero_query_suggestion(false);
  request->set_auto_partial_suggestion(false);
  request->set_kana_modifier_insensitive_conversion(true);
  request->set_special_romanji_table(
      mozc::commands::Request::FLICK_TO_HIRAGANA_INTUITIVE);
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
  if (!length || length > 1024) return 0;
  auto* h = static_cast<Handle*>(raw);
  mozc::commands::Command command;
  auto* input = command.mutable_input();
  input->set_type(mozc::commands::Input::SEND_COMMAND);
  input->mutable_command()->set_type(mozc::commands::SessionCommand::RESET_CONTEXT);
  if (!Evaluate(h, &command)) return 0;
  command.Clear();
  input = command.mutable_input();
  input->set_type(mozc::commands::Input::SEND_COMMAND);
  auto* update = input->mutable_command();
  update->set_type(mozc::commands::SessionCommand::UPDATE_COMPOSITION);
  auto* event = update->add_composition_events();
  event->set_composition_string(reading);
  event->set_probability(1.0);
  if (!Evaluate(h, &command)) return 0;
  const mozc::commands::Output prediction = command.output();
  command.Clear();
  input = command.mutable_input();
  input->set_type(mozc::commands::Input::SEND_KEY);
  input->mutable_key()->set_special_key(mozc::commands::KeyEvent::SPACE);
  if (!Evaluate(h, &command)) return 0;
  std::vector<std::string> values;
  std::unordered_set<std::string> seen;
  Collect(command.output(), true, &values, &seen);
  Collect(prediction, false, &values, &seen);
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
