import Foundation

@main
struct SegmentationTests {
    static func main() {
        let dictionary: [String: [String]] = [
            "きょう": ["今日"],
            "てんき": ["天気"],
            "しごと": ["仕事"],
            "かいぎ": ["会議"]
        ]
        let result = MozcDictionarySegmenter.convert(
            "きょうはてんき", dictionary: dictionary, fallback: [:])
        precondition(result.contains("今日は天気"), "Expected segmented reading, got: \(result)")
        let empty = MozcDictionarySegmenter.convert(
            "、。", dictionary: dictionary, fallback: [:])
        precondition(empty.isEmpty, "Punctuation must not be segmented")
        print("Mozc dictionary segmentation smoke tests passed")
    }
}
