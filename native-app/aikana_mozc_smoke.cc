#include "ios/aikana_mozc_bridge.h"
#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <iostream>
#include <sstream>
#include <string>
#include <unordered_set>
#include <vector>

std::vector<std::string> Convert(void* engine, const std::string& reading) {
  std::vector<char> buffer(262144);
  const auto start = std::chrono::steady_clock::now();
  const size_t bytes = aikana_mozc_candidates(engine, reading.c_str(), buffer.data(), buffer.size());
  const auto elapsed = std::chrono::duration_cast<std::chrono::milliseconds>(
      std::chrono::steady_clock::now() - start).count();
  if (!bytes) {
    std::cerr << "No candidates for " << reading << ": " << aikana_mozc_last_error() << '\n';
    std::exit(2);
  }
  std::istringstream stream(std::string(buffer.data(), bytes));
  std::vector<std::string> result;
  std::unordered_set<std::string> seen;
  for (std::string line; std::getline(stream, line);) {
    if (!seen.insert(line).second) { std::cerr << "Duplicate candidate\n"; std::exit(7); }
    result.push_back(line);
  }
  for (const auto& value : result) {
    if (value.find("そのほかの文字種") != std::string::npos) {
      std::cerr << "Navigation label exposed as input text\n";
      std::exit(6);
    }
  }
  if (result.size() > 240) std::exit(8);
  std::cout << reading << ": " << result.size() << " candidates, " << elapsed << " ms";
  for (size_t i = 0; i < std::min<size_t>(result.size(), 12); ++i) std::cout << " | " << result[i];
  std::cout << '\n';
  return result;
}

int main(int argc, char** argv) {
  if (argc != 3 && argc != 5) return 1;
  if (void* invalid = aikana_mozc_create("/not-a-real-dictionary", argv[2])) {
    aikana_mozc_destroy(invalid);
    std::cerr << "Invalid dictionary silently accepted\n";
    return 2;
  }
  void* engine = aikana_mozc_create(argv[1], argv[2]);
  if (!engine) { std::cerr << aikana_mozc_last_error() << '\n'; return 2; }
  if (argc == 5 && (std::string(argv[3]) == "convert" || std::string(argv[3]) == "convert-utf8-hex")) {
    std::string reading = argv[4];
    if (std::string(argv[3]) == "convert-utf8-hex") {
      const std::string hex = reading;
      if (hex.empty() || hex.size() > 4096 || hex.size() % 2) return 12;
      auto digit = [](char c) -> int { if (c >= '0' && c <= '9') return c-'0'; if (c >= 'a' && c <= 'f') return c-'a'+10; return -1; };
      reading.clear();
      for (size_t i = 0; i < hex.size(); i += 2) {
        const int high = digit(hex[i]), low = digit(hex[i+1]);
        if (high < 0 || low < 0 || (high == 0 && low == 0)) return 12;
        reading.push_back(static_cast<char>(high * 16 + low));
      }
      std::cout << "AIKANA_INPUT_HEX=" << hex << '\n';
    }
    const auto values = Convert(engine, reading);
    std::cout << "AIKANA_TOP=" << values.front() << '\n';
    aikana_mozc_destroy(engine);
    return 0;
  }
  const std::vector<std::pair<std::string, std::string>> cases = {
    {"きょう", "今日"}, {"かんじ", "漢字"}, {"にほんご", "日本語"},
    {"がっこう", "学校"}, {"きょう", "今日"}
  };
  for (const auto& item : cases) {
    auto values = Convert(engine, item.first);
    if (std::find(values.begin(), values.end(), item.second) == values.end()) {
      std::cerr << "Missing expected conversion: " << item.second << '\n';
      return 3;
    }
    if (item.first == "かんじ" && values.size() < 5) return 4;
  }
  // Test genuine extensions of the reading, not just homonyms. The pinned
  // OSS dictionary returns お話 for おは; a particular greeting is not an API
  // guarantee. No candidates are hard-coded into the production engine.
  const std::vector<std::pair<std::string, std::string>> prefixes = {
    {"ありが", "ありがとう"}, {"よろし", "よろしく"}, {"おは", "お話"},
    {"がっこう", "学校生活"}, {"にほんご", "日本語版"}
  };
  for (const auto& item : prefixes) {
    const auto values = Convert(engine, item.first);
    auto match = std::find_if(values.begin(), values.end(), [&](const std::string& value) {
      return value.find(item.second) == 0;
    });
    if (match == values.end()) {
      std::cerr << "No real forward completion for " << item.first << '\n'; return 9;
    }
    const auto rank = std::distance(values.begin(), match);
    std::cout << "PREFIX_COMPLETION " << item.first << " -> " << *match << " rank=" << rank << '\n';
    if (rank >= 16) { std::cerr << "Completion buried behind conversions\n"; return 10; }
  }
  auto sentence = Convert(engine, "きょうはいいてんきです");
  const std::string ending = "です";
  if (sentence.empty() || sentence.front().size() < ending.size() ||
      sentence.front().compare(sentence.front().size()-ending.size(), ending.size(), ending) != 0) {
    std::cerr << "Top exact conversion lost sentence suffix\n"; return 5;
  }
  for (const std::string reading : {"かんじ、", "がっこう。"}) {
    const auto values = Convert(engine, reading);
    const std::string punctuation = reading.substr(reading.size()-3);
    if (values.front().size() < 3 || values.front().substr(values.front().size()-3) != punctuation) {
      std::cerr << "Punctuation lost from exact conversion\n"; return 11;
    }
  }
  aikana_mozc_destroy(engine);
  std::cout << "REAL_MOZC_CONVERSION_PASS\nREAL_MOZC_PREFIX_PREDICTION_PASS\n";
  return 0;
}
