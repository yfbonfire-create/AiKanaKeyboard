#include "ios/aikana_mozc_bridge.h"
#include <algorithm>
#include <cstdlib>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

std::vector<std::string> Convert(void* engine, const std::string& reading) {
  std::vector<char> buffer(262144);
  const size_t bytes = aikana_mozc_candidates(engine, reading.c_str(), buffer.data(), buffer.size());
  if (!bytes) {
    std::cerr << "No candidates for " << reading << ": " << aikana_mozc_last_error() << '\n';
    std::exit(2);
  }
  std::istringstream stream(std::string(buffer.data(), bytes));
  std::vector<std::string> result;
  for (std::string line; std::getline(stream, line);) result.push_back(line);
  for (const auto& value : result) {
    if (value.find("そのほかの文字種") != std::string::npos) {
      std::cerr << "Navigation label exposed as input text\n";
      std::exit(6);
    }
  }
  std::cout << reading << ": " << result.size() << " candidates";
  for (size_t i = 0; i < std::min<size_t>(result.size(), 8); ++i) std::cout << " | " << result[i];
  std::cout << '\n';
  return result;
}

int main(int argc, char** argv) {
  if (argc != 3) return 1;
  if (void* invalid = aikana_mozc_create("/not-a-real-dictionary", argv[2])) {
    aikana_mozc_destroy(invalid);
    std::cerr << "Invalid dictionary silently accepted\n";
    return 2;
  }
  void* engine = aikana_mozc_create(argv[1], argv[2]);
  if (!engine) { std::cerr << aikana_mozc_last_error() << '\n'; return 2; }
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
  auto sentence = Convert(engine, "きょうはいいてんきです");
  if (std::none_of(sentence.begin(), sentence.end(), [](const std::string& s) {
        const std::string ending = "です";
        return s.size() >= ending.size() && s.compare(s.size()-ending.size(), ending.size(), ending) == 0;
      })) { std::cerr << "Sentence suffix lost\n"; return 5; }
  aikana_mozc_destroy(engine);
  std::cout << "REAL_MOZC_CONVERSION_PASS\n";
  return 0;
}
