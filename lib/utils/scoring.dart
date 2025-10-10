import 'dart:math';

class ScoringUtils {
  // Calculate similarity between two strings using Levenshtein distance
  static double calculateSimilarity(String expected, String actual) {
    if (expected.isEmpty && actual.isEmpty) return 1.0;
    if (expected.isEmpty || actual.isEmpty) return 0.0;

    // Normalize strings (lowercase, remove extra spaces)
    String normalizedExpected = _normalizeString(expected);
    String normalizedActual = _normalizeString(actual);

    // Calculate Levenshtein distance
    int distance = _levenshteinDistance(normalizedExpected, normalizedActual);
    int maxLength = max(normalizedExpected.length, normalizedActual.length);
    
    // Convert to similarity score (0.0 to 1.0)
    double similarity = 1.0 - (distance / maxLength);
    return similarity.clamp(0.0, 1.0);
  }

  // Calculate pronunciation score (simplified)
  static int calculatePronunciationScore(String expected, String actual) {
    double similarity = calculateSimilarity(expected, actual);
    
    if (similarity >= 0.9) return 100; // Excellent
    if (similarity >= 0.8) return 85;  // Very Good
    if (similarity >= 0.7) return 70;  // Good
    if (similarity >= 0.6) return 55;  // Fair
    if (similarity >= 0.5) return 40;  // Poor
    return 25; // Very Poor
  }

  // Check if answer is acceptable (threshold-based)
  static bool isAcceptableAnswer(String expected, String actual, {double threshold = 0.7}) {
    return calculateSimilarity(expected, actual) >= threshold;
  }

  // Normalize string for comparison
  static String _normalizeString(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '') // Remove punctuation
        .replaceAll(RegExp(r'\s+'), ' ')    // Normalize whitespace
        .trim();
  }

  // Calculate Levenshtein distance between two strings
  static int _levenshteinDistance(String s1, String s2) {
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    List<List<int>> matrix = List.generate(
      s1.length + 1,
      (i) => List.generate(s2.length + 1, (j) => 0),
    );

    // Initialize first row and column
    for (int i = 0; i <= s1.length; i++) {
      matrix[i][0] = i;
    }
    for (int j = 0; j <= s2.length; j++) {
      matrix[0][j] = j;
    }

    // Fill the matrix
    for (int i = 1; i <= s1.length; i++) {
      for (int j = 1; j <= s2.length; j++) {
        int cost = (s1[i - 1] == s2[j - 1]) ? 0 : 1;
        matrix[i][j] = min(
          min(matrix[i - 1][j] + 1, matrix[i][j - 1] + 1),
          matrix[i - 1][j - 1] + cost,
        );
      }
    }

    return matrix[s1.length][s2.length];
  }

  // Calculate word-level similarity (for better phrase matching)
  static double calculateWordSimilarity(String expected, String actual) {
    List<String> expectedWords = _normalizeString(expected).split(' ');
    List<String> actualWords = _normalizeString(actual).split(' ');

    if (expectedWords.isEmpty && actualWords.isEmpty) return 1.0;
    if (expectedWords.isEmpty || actualWords.isEmpty) return 0.0;

    int matches = 0;
    List<String> actualWordsCopy = List.from(actualWords);

    for (String expectedWord in expectedWords) {
      String? bestMatch;
      double bestSimilarity = 0.0;

      for (String actualWord in actualWordsCopy) {
        double similarity = calculateSimilarity(expectedWord, actualWord);
        if (similarity > bestSimilarity && similarity > 0.6) {
          bestSimilarity = similarity;
          bestMatch = actualWord;
        }
      }

      if (bestMatch != null) {
        matches++;
        actualWordsCopy.remove(bestMatch);
      }
    }

    return matches / expectedWords.length;
  }

  // Get feedback message based on similarity score
  static String getFeedbackMessage(double similarity) {
    if (similarity >= 0.9) return "Excellent pronunciation! 🌟";
    if (similarity >= 0.8) return "Very good! Keep it up! 👏";
    if (similarity >= 0.7) return "Good job! Try again for better accuracy. 👍";
    if (similarity >= 0.6) return "Not bad! Practice makes perfect. 💪";
    if (similarity >= 0.5) return "Keep practicing! You're getting there. 🎯";
    return "Try again! Listen carefully and repeat. 🎧";
  }

  // Calculate XP bonus based on accuracy
  static int calculateXPBonus(double similarity, int baseXP) {
    if (similarity >= 0.9) return (baseXP * 0.5).round(); // 50% bonus
    if (similarity >= 0.8) return (baseXP * 0.3).round(); // 30% bonus
    if (similarity >= 0.7) return (baseXP * 0.1).round(); // 10% bonus
    return 0; // No bonus
  }
}