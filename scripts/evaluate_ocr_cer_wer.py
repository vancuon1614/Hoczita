"""
Script tính CER (Character Error Rate) và WER (Word Error Rate)
bằng khoảng cách Levenshtein để đánh giá chất lượng OCR (ảnh gốc vs ảnh tiền xử lý).

Cách dùng:
    python scripts/evaluate_ocr_cer_wer.py
"""

def levenshtein(seq1, seq2):
    m, n = len(seq1), len(seq2)
    dp = [[0] * (n + 1) for _ in range(m + 1)]
    for i in range(m + 1):
        dp[i][0] = i
    for j in range(n + 1):
        dp[0][j] = j
    for i in range(1, m + 1):
        for j in range(1, n + 1):
            cost = 0 if seq1[i - 1] == seq2[j - 1] else 1
            dp[i][j] = min(
                dp[i - 1][j] + 1,      # delete
                dp[i][j - 1] + 1,      # insert
                dp[i - 1][j - 1] + cost # substitute
            )
    return dp[m][n]

def compute_cer(ground_truth: str, hypothesis: str) -> float:
    gt = ground_truth.strip()
    hyp = hypothesis.strip()
    if not gt:
        return 0.0 if not hyp else 1.0
    return levenshtein(list(gt), list(hyp)) / len(gt)

def compute_wer(ground_truth: str, hypothesis: str) -> float:
    gt_words = ground_truth.strip().split()
    hyp_words = hypothesis.strip().split()
    if not gt_words:
        return 0.0 if not hyp_words else 1.0
    return levenshtein(gt_words, hyp_words) / len(gt_words)

if __name__ == "__main__":
    # Ví dụ mẫu (thay bằng dữ liệu 40-60 ảnh thực nghiệm của bạn)
    samples = [
        {
            "group": "In tiếng Anh",
            "gt": "The quick brown fox jumps over the lazy dog",
            "raw_ocr": "The quick brown fox jump over the lazy dog",
            "pre_ocr": "The quick brown fox jumps over the lazy dog",
        },
        {
            "group": "In tiếng Việt",
            "gt": "Hôm nay trời nắng đẹp",
            "raw_ocr": "Hom nay troi nang dep",
            "pre_ocr": "Hôm nay trời nắng đẹp",
        },
    ]

    print(f"{'Nhóm':<18} | {'CER Gốc':<10} | {'CER Tiền XL':<12} | {'WER Gốc':<10} | {'WER Tiền XL':<12}")
    print("-" * 72)
    for s in samples:
        cer_raw = compute_cer(s["gt"], s["raw_ocr"]) * 100
        cer_pre = compute_cer(s["gt"], s["pre_ocr"]) * 100
        wer_raw = compute_wer(s["gt"], s["raw_ocr"]) * 100
        wer_pre = compute_wer(s["gt"], s["pre_ocr"]) * 100
        print(f"{s['group']:<18} | {cer_raw:>7.2f}%  | {cer_pre:>9.2f}%  | {wer_raw:>7.2f}%  | {wer_pre:>9.2f}%")
